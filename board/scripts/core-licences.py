#!/usr/bin/env python3
"""Libretro core licence classes.

REG-Station runs libretro cores in its own process (Libra) only when their
licence allows it; regmsgd sends every other core to RetroArch. This script
turns each package's Buildroot <PKG>_LICENSE string into one of three classes:

  permissive  MIT, BSD, zlib, MPL, LGPL, public domain, ...   -> Libra
  nc          non-commercial (incl. the old MAME licence)      -> Libra
  gpl         any GPL part                                      -> RetroArch

Rules: "A, B", "A and B", "A/B" = every part applies (the strictest wins);
"A | B" = a choice (the least strict wins). A string it does not know fails,
so a new or reworded licence is classified on purpose, never by accident.

  core-licences.py build <packages-licences.txt> <packages-file-list.txt> <target dir>
      writes <target dir>/usr/share/reglinux/core-licences: one
      "<core>_libretro.so <class>" line per core in /usr/lib/libretro.
      Cores no package owns are left out (regmsgd treats them as gpl).
  core-licences.py check <package dir>...
      checks every libretro-*.mk under the given dirs: a licence is set and
      classifies. For CI.
"""
import os
import re
import sys

RANK = {"permissive": 0, "nc": 1, "gpl": 2}

PERMISSIVE = re.compile(
    r"\b(mit|expat|bsd|zlib|isc|mpl|artistic|unlicense|public[ -]?domain|"
    r"apache|cc0|wtfpl|bsl|boost|libpng)\b", re.I)
NONCOMMERCIAL = re.compile(r"non[- ]?commercial|\bmame\b", re.I)


class Unknown(ValueError):
    pass


def term_class(term):
    t = term.strip()
    if not t:
        raise Unknown("empty licence")
    if re.search(r"\blgpl", t, re.I):
        return "permissive"   # a separate, replaceable library
    if re.search(r"gpl", t, re.I):
        return "gpl"
    if NONCOMMERCIAL.search(t):
        return "nc"
    if PERMISSIVE.search(t):
        return "permissive"
    raise Unknown(f"unknown licence {t!r}")


# Buildroot's cargo and golang infrastructures append this note to every
# <PKG>_LICENSE; it says nothing about the package's own licence.
VENDORED_NOTE = re.compile(r"\s*,?\s*vendored dependencies licenses probably not listed\s*", re.I)


def classify(licence):
    """The class of a Buildroot licence string; Unknown when it can't tell."""
    licence = VENDORED_NOTE.sub("", licence)
    best = None
    for alt in re.split(r"\s*\|\s*|\s+or\s+", licence.strip(), flags=re.I):
        # "(DrZ80)"-style notes don't change the class
        parts = re.split(r"\s*,\s*|\s+and\s+|\s*/\s*", re.sub(r"\([^)]*\)", "", alt), flags=re.I)
        parts = [p for p in parts if p.strip()]
        if not parts:
            raise Unknown(f"empty licence {licence!r}")
        cls = max((term_class(p) for p in parts), key=RANK.get)
        if best is None or RANK[cls] < RANK[best]:
            best = cls
    if best is None:
        raise Unknown(f"empty licence {licence!r}")
    return best


def build(licences_txt, file_list, target_dir):
    licences = {}
    with open(licences_txt) as f:
        for line in f:   # "<package> <licence>"
            pkg, _, lic = line.strip().partition(" ")
            if pkg:
                licences[pkg] = lic.strip()
    owner = {}
    with open(file_list) as f:
        for line in f:
            pkg, _, path = line.rstrip("\n").partition(",")
            owner[os.path.normpath(path.lstrip("."))] = pkg
    cores_dir = os.path.join(target_dir, "usr/lib/libretro")
    out, errors = [], []
    for so in sorted(os.listdir(cores_dir)) if os.path.isdir(cores_dir) else []:
        if not so.endswith(".so"):
            continue
        pkg = owner.get(os.path.join("/usr/lib/libretro", so))
        if pkg is None:
            print(f"core-licences: {so}: no package owns it, left out (gpl at launch)", file=sys.stderr)
            continue
        try:
            out.append(f"{so} {classify(licences.get(pkg, ''))}")
        except Unknown as e:
            errors.append(f"{so} ({pkg}): {e}")
    if errors:
        for e in errors:
            print(f"core-licences: {e}", file=sys.stderr)
        print("core-licences: set or fix <PKG>_LICENSE (see board/scripts/core-licences.py)", file=sys.stderr)
        return 1
    dest = os.path.join(target_dir, "usr/share/reglinux/core-licences")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "w") as f:
        f.write("# <core> <permissive|nc|gpl>: gpl and unlisted cores never run in Libra\n")
        f.write("".join(l + "\n" for l in out))
    return 0


LICENSE_LINE = re.compile(r"^([A-Z0-9_]+)_LICENSE\s*(\+?=|:=)\s*(.*)$")


def check(dirs):
    errors, seen = [], 0
    for top in dirs:
        for dp, _, files in os.walk(top):
            for fn in files:
                if not (fn.startswith("libretro-") and fn.endswith(".mk")) or fn == "libretro-core-info.mk":
                    continue
                seen += 1
                path = os.path.join(dp, fn)
                lics = []
                with open(path) as f:
                    for line in f:
                        m = LICENSE_LINE.match(line.strip())
                        if m:
                            lics.append(m.group(3))
                if not lics:
                    errors.append(f"{path}: no _LICENSE")
                for lic in lics:
                    try:
                        classify(lic)
                    except Unknown as e:
                        errors.append(f"{path}: {e}")
    for e in errors:
        print(f"core-licences: {e}", file=sys.stderr)
    print(f"core-licences: {seen} libretro packages, {len(errors)} problem(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    if len(sys.argv) == 5 and sys.argv[1] == "build":
        sys.exit(build(*sys.argv[2:]))
    if len(sys.argv) >= 3 and sys.argv[1] == "check":
        sys.exit(check(sys.argv[2:]))
    print(__doc__, file=sys.stderr)
    sys.exit(2)
