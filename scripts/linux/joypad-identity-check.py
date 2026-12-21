#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""
Behaviour model of the adc-gamepad driver, used to prove that device tree
changes do not change what a handheld's gamepad looks like to userspace.

For every adc-gamepad node of a decompiled DTB (dtc -I dtb -O dts) it computes:

  * identity   - input name, bus/vendor/product/version, EV_* bits, key codes,
                 axis codes + absinfo, force feedback.  SDL builds its GUID and
                 its button/axis numbering from exactly this, so any change
                 breaks the gamecontrollerdb mappings of that device.
  * behaviour  - per axis: ADC input, raw vs processed read, scale, deadzone
                 (per axis / radial pairs), tuning, clamp range, inversion,
                 and the physical multiplexer select/enable levels.

joypad-identity-reference.json holds the behaviour of every handheld as it was
with the vendor joypad drivers the adc-gamepad driver replaced (2026-09), and of
the AYN Odin as it was with its own odin-gamepad driver (2026-10).

  joypad-identity-check.py dump  <dir-of-dts>
  joypad-identity-check.py check joypad-identity-reference.json <dir-of-dts>

DTS files are named <board>--<dtb name>.dts; "check" fails on any difference.
"""
import json
import re
import sys
from pathlib import Path

BUS_USB, BUS_HOST = 0x03, 0x19
EV_KEY, EV_ABS = 0x01, 0x03
ABS = {"x": 0x00, "y": 0x01, "z": 0x02, "rx": 0x03, "ry": 0x04, "rz": 0x05}

# ---------------------------------------------------------------- DTS parsing


def _blocks(txt):
    for m in re.finditer(r"\n(\t*)([^\n{}]+?) \{\n", txt):
        i, depth = m.end(), 1
        while depth:
            depth += (txt[i] == "{") - (txt[i] == "}")
            i += 1
        yield m.group(2).strip(), txt[m.end():i - 1]


def _props(body):
    own = re.split(r"\n\t+[^\n]*\{", "\n" + body)[0]
    out = {}
    for k, v in re.findall(r"\n\t+([a-z0-9,#_-]+)(?: = ([^;]+))?;", own):
        out[k] = v if v else True
    return out


def _cells(v):
    return [int(x, 0) for x in re.findall(r"0x[0-9a-f]+|\d+", v.split(">")[0])]


def _u32(p, k, default=None):
    if k not in p or p[k] is True:
        return default
    return _cells(p[k])[0]


def _s32(x):
    return x - (1 << 32) if x & 0x80000000 else x


def _strings(v):
    return re.findall(r'"([^"]*)"', v.replace("\\0", '""'))


def _string(p, k, default=None):
    return _strings(p[k])[0] if k in p else default


def _children(body):
    kids = []
    for name, cb in _blocks("\n" + body):
        cp = _props(cb)
        if "linux,code" in cp:
            kids.append((name, cp))
    return kids


def gamepad_nodes(txt):
    for name, body in _blocks(txt):
        p = _props(body)
        if "compatible" not in p:
            continue
        compat = _strings(p["compatible"])[0]
        if compat in ("adc-gamepad", "ayntec,odin-gamepad"):
            if p.get("status", '"okay"').strip('"') in ("okay", "ok"):
                yield name, compat, p, _children(body), body


# ------------------------------------------------------------- common pieces


def _buttons(kids):
    keys = []
    for _, cp in kids:
        typ = _u32(cp, "linux,input-type", EV_KEY)
        keys.append([typ, _u32(cp, "linux,code")])
    # evdev capabilities are bitmaps: buttons sharing a code (a GPIO and an
    # ADC button wired to the same function) are one key for SDL
    return sorted(list(k) for k in set(map(tuple, keys)))


def _gpio_flags(p, k, idx=0):
    """active-low flag of the idx-th gpio in a gpio list (phandle, pin(s)..., flags)."""
    c = _cells(p[k])
    per = len(c) // max(1, p[k].count("<")) if p[k].count("<") > 1 else len(c)
    # all our controllers use either 2 or 3 specifier cells; the flag is last
    return c[(idx + 1) * per - 1] & 1 if p[k].count("<") > 1 else c[-1] & 1


def _identity(name, bus, vendor, product, version, keys, axes, autorepeat, ff):
    ev = {EV_KEY}
    if axes:
        ev.add(EV_ABS)
    if autorepeat:
        ev.add(0x14)
    if ff:
        ev.add(0x15)
    return {
        "name": name,
        "id": [bus & 0xffff, vendor & 0xffff, product & 0xffff, version & 0xffff],
        "ev": sorted(ev),
        "keys": keys,
        "abs": {str(a["code"]): [a["min"], a["max"], a["fuzz"], a["flat"]] for a in axes},
        "ff_rumble": bool(ff),
    }


def _axis(code, src, invert, tp, tn, lo, hi, fuzz, flat, trigger=False):
    a = {"code": code, "src": src, "invert": bool(invert), "tuning": [tp, tn],
         "min": lo, "max": hi, "fuzz": fuzz, "flat": flat}
    if trigger:     # rests at its minimum, reports 0..max
        a["trigger"] = True
    return a


def _extras(beh, enable, cal_keys):
    """optional behaviour, only recorded when used so older entries keep their shape"""
    if enable is not None:
        beh["enable"] = enable
    if cal_keys:
        beh["cal_keys"] = sorted(cal_keys)
    return beh


# ----------------------------------------------------------- adc-gamepad model


def adc_gamepad(p, kids):
    scale = _u32(p, "adc-scale", 1)
    fuzz, flat = _u32(p, "abs-fuzz", 0), _u32(p, "abs-flat", 0)
    codes = _cells(p["axis-codes"]) if "axis-codes" in p else []
    n = len(codes)
    inv = set(_cells(p["axis-inverted"])) if "axis-inverted" in p else set()
    tpos = _cells(p["axis-tuning-positive"]) if "axis-tuning-positive" in p else [100] * n
    tneg = _cells(p["axis-tuning-negative"]) if "axis-tuning-negative" in p else [100] * n
    if "abs-range" in p:
        lo, hi = (_s32(x) for x in _cells(p["abs-range"]))
    else:
        lo, hi = -900 * scale, 900 * scale
    trig = set(_cells(p["axis-trigger"])) if "axis-trigger" in p else set()
    amax = _cells(p["axis-abs-max"]) if "axis-abs-max" in p else None
    afuzz = _cells(p["axis-abs-fuzz"]) if "axis-abs-fuzz" in p else [fuzz] * n
    aflat = _cells(p["axis-abs-flat"]) if "axis-abs-flat" in p else [flat] * n
    mux = "amux-select-gpios" in p
    names = _strings(p["io-channel-names"]) if "io-channel-names" in p else []
    axes = []
    for i, c in enumerate(codes):
        a_lo, a_hi = (-amax[i], amax[i]) if amax else (lo, hi)
        if c in trig:
            a_lo = 0
        axes.append(_axis(c, i if mux else names[i], c in inv, tpos[i], tneg[i],
                          a_lo, a_hi, afuzz[i], aflat[i], c in trig))
    ff = "pwms" in p or "rumble-device" in p
    ident = _identity(_string(p, "gamepad-name", "adc-gamepad"), _u32(p, "gamepad-bustype", BUS_HOST),
                      _u32(p, "gamepad-vendor", 0), _u32(p, "gamepad-product", 0),
                      _u32(p, "gamepad-version", 0), _buttons(kids), axes, "autorepeat" in p, ff)
    muxd = None
    if mux and n:   # the driver only sets up the ADC side when there are axes
        a_low = _gpio_flags(p, "amux-select-gpios", 0)
        b_low = _gpio_flags(p, "amux-select-gpios", 1)
        muxd = {"select": [[((ch >> 1) & 1) ^ a_low, (ch & 1) ^ b_low] for ch in range(n)],
                "enable": (1 ^ _gpio_flags(p, "amux-enable-gpios")) if "amux-enable-gpios" in p else None}
    # legacy scale 0 meant "no scaling" for the range but multiplied reads by 0;
    # adc-gamepad treats a missing adc-scale as 1.
    beh = {"read": "processed" if "adc-processed" in p else "raw", "scale": scale,
           "deadzone": ["radial" if "deadzone-radial" in p else "axis", _u32(p, "deadzone", 0)],
           "mux": muxd, "poll_ms": _u32(p, "poll-interval", 0),
           "rumble": [_u32(p, "rumble-boost-weak", 0), _u32(p, "rumble-boost-strong", 0)] if ff else None,
           # 2 = a strong and a weak motor (pwm-names "strong", "weak")
           "rumble_motors": (2 if "weak" in p.get("pwm-names", "") else 1) if ff else None,
           "axes": axes}
    if "rumble-device" in p:    # effects forwarded to another input device
        beh["rumble_motors"] = "device"
    enable = None
    if "enable-gpios" in p:
        enable = [_gpio_flags(p, "enable-gpios"), _u32(p, "enable-delay-ms", 0)]
    cal = _cells(p["calibrate-keys"]) if "calibrate-keys" in p else []
    return ident, _extras(beh, enable, cal)


# ------------------------------------------------- AYN Odin odin-gamepad model

ODIN_KEYS = {"north-btn": 0x133, "east-btn": 0x131, "south-btn": 0x130, "west-btn": 0x134,
             "l1-btn": 0x136, "r1-btn": 0x137, "rear-l-btn": 0x138, "rear-r-btn": 0x139,
             "thumb-l-btn": 0x13d, "thumb-r-rtn": 0x13e, "start-btn": 0x13b,
             "select-btn": 0x13a, "home-btn": 0x13c,
             "dpad-up": 0x220, "dpad-down": 0x221, "dpad-left": 0x222, "dpad-right": 0x223}
# rear-l/rear-r/start/select held together re-centre the axes
ODIN_COMBO = [0x138, 0x139, 0x13b, 0x13a]
ODIN_AXES = {"x-axis": (0x00, False), "y-axis": (0x01, False), "rx-axis": (0x03, False),
             "ry-axis": (0x04, False), "r2-trigger": (0x05, True), "l2-trigger": (0x02, True)}


def odin_gamepad(p, txt_children):
    """odin-gamepad (Teguh Sobirin, 2022): fixed key table, axes from named children,
    ranges +-abs-range/2 (triggers 0..abs-range), processed reads minus the
    position read once at probe with the pad powered for 100 ms."""
    axes = []
    # the adc-gamepad equivalent lists its axes in io-channels order
    for name in _strings(p["io-channel-names"]):
        code, trig = ODIN_AXES[name]
        cp = txt_children[name]
        r = _u32(cp, "abs-range")
        lo, hi = (0, r) if trig else (-(r // 2), r // 2)
        axes.append(_axis(code, name, "inverted" in cp, 100, 100, lo, hi,
                          _u32(cp, "abs-fuzz", 0), _u32(cp, "abs-flat", 0), trig))
    keys = sorted([EV_KEY, c] for c in ODIN_KEYS.values())
    ident = _identity("AYN Odin Gamepad", BUS_HOST, 0, 0, 0, keys, axes, False, False)
    beh = {"read": "processed", "scale": 1, "deadzone": ["axis", 0], "mux": None,
           "poll_ms": _u32(p, "poll-interval", 0), "rumble": None, "rumble_motors": None,
           "axes": axes}
    return ident, _extras(beh, [_gpio_flags(p, "enable-gpio"), 100], ODIN_COMBO)

# ------------------------------------------------------------------- driver


def model(board, compat, p, kids, body):
    if compat == "ayntec,odin-gamepad":
        return odin_gamepad(p, {n: _props(b) for n, b in _blocks("\n" + body)})
    return adc_gamepad(p, kids)


def dump(dts_dir):
    out = {}
    for f in sorted(Path(dts_dir).glob("*.dts")):
        board, dev = f.stem.split("--", 1)
        for node, compat, p, kids, body in gamepad_nodes(f.read_text()):
            ident, beh = model(board, compat, p, kids, body)
            out[f"{board}/{dev}"] = {"identity": ident, "behaviour": beh}
    return out


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "dump":
        json.dump(dump(sys.argv[2]), sys.stdout, indent=1, sort_keys=True)
        print()
        return 0
    if len(sys.argv) == 4 and sys.argv[1] == "check":
        ref = json.loads(Path(sys.argv[2]).read_text())
        new = dump(sys.argv[3])
        bad = 0
        for dev in sorted(set(ref) | set(new)):
            if dev not in new:
                print(f"MISSING  {dev}")
                bad += 1
                continue
            if dev not in ref:
                print(f"EXTRA    {dev}")
                bad += 1
                continue
            for part in ("identity", "behaviour"):
                if ref[dev][part] != new[dev][part]:
                    bad += 1
                    print(f"DIFF     {dev} [{part}]")
                    for k in sorted(set(ref[dev][part]) | set(new[dev][part])):
                        a, b = ref[dev][part].get(k), new[dev][part].get(k)
                        if a != b:
                            print(f"   {k}:\n     old {json.dumps(a)}\n     new {json.dumps(b)}")
        print(f"{len(ref)} devices, {bad} differences")
        return 1 if bad else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
