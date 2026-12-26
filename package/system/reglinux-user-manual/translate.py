#!/usr/bin/env python3
"""Translate user-manual.odp without keeping one .odp per language.

  ./translate.py extract          write translations/user-manual.pot from the deck
  ./translate.py check            list what each .po is missing or carries stale
  ./translate.py build [LANG...]  write translations/user-manual.LANG.pdf

Edit the English deck, run extract and update the .po files (msgmerge works),
then build. Needs LibreOffice, poppler's pdftotext and the fonts in FONTS. In a
msgid, <1>..</1> marks text with its own formatting (bold, say) and <br/> a line
break: keep them. Missing strings stay in English.

Translations run longer than the English, so build shrinks a language's text
until nothing in the PDF collides, and reports whatever still does at the
smallest size.
"""
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
DECK = HERE / "user-manual.odp"
DIR = HERE / "translations"
POT = DIR / "user-manual.pot"

# Scripts FreeMono has no glyphs for
FONTS = {
    "ar": "Noto Sans Arabic",
    "ja": "Noto Sans Mono CJK JP",
    "ko": "Noto Sans Mono CJK KR",
    "zh_CN": "Noto Sans Mono CJK SC",
    "zh_TW": "Noto Sans Mono CJK TC",
}
RTL = {"ar"}
SCALES = (1.0, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7)
PT_PER_CM = 72 / 2.54

PARA = re.compile(r"(<text:p(?: [^>]*)?>)(.*?)(</text:p>)", re.S)
PAGE = re.compile(r"<draw:page .*?</draw:page>", re.S)
NOTES = re.compile(r"<presentation:notes.*?</presentation:notes>", re.S)
TOKEN = re.compile(r"<text:span(?: [^>]*?text:style-name=\"([^\"]*)\"[^>]*)?>|</text:span>|<text:line-break/>"
                   r"|<text:s(?: text:c=\"(\d+)\")?/>|<text:tab/>|<[^>]+>|[^<]+")
PIECE = re.compile(r"<(\d+)>(.*?)</\1>|<br/>|[^<]+|<", re.S)


def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def unesc(text):
    return (text.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"')
            .replace("&apos;", "'").replace("&amp;", "&"))


def runs_of(inner):
    """The paragraph as (style, text) runs; text None is a line break."""
    runs, stack = [], [None]
    for m in TOKEN.finditer(inner):
        tok = m.group(0)
        if tok.startswith("<text:span"):
            stack.append(m.group(1))
        elif tok == "</text:span>":
            stack.pop()
        elif tok == "<text:line-break/>":
            runs.append((stack[-1], None))
        elif tok.startswith("<text:s"):
            runs.append((stack[-1], " " * int(m.group(2) or 1)))
        elif tok == "<text:tab/>":
            runs.append((stack[-1], " "))
        elif not tok.startswith("<"):
            runs.append((stack[-1], unesc(tok)))
    merged = []
    for style, text in runs:
        if merged and text is not None and merged[-1][1] is not None and merged[-1][0] == style:
            merged[-1] = (style, merged[-1][1] + text)
        else:
            merged.append((style, text))
    return merged


def main_style(runs):
    """The style of most of the text is unmarked; the others are numbered."""
    size = {}
    for style, text in runs:
        if text:
            size[style] = size.get(style, 0) + len(text.strip())
    main = max(size, key=size.get) if size else None
    others = []
    for style, text in runs:
        if text is not None and text.strip() and style != main and style not in others:
            others.append(style)
    return main, others


def to_msgid(runs):
    main, others = main_style(runs)
    out = ""
    for style, text in runs:
        if text is None:
            out += "<br/>"
        elif style == main or style not in others:
            out += text
        else:
            n = others.index(style) + 1
            out += f"<{n}>{text}</{n}>"
    return re.sub(r"</(\d+)>(\s*)<\1>", r"\2", out).strip()


def to_inner(runs, translated):
    main, others = main_style(runs)

    def span(style, text):
        return f'<text:span text:style-name="{style}">{esc(text)}</text:span>' if style else esc(text)

    out = ""
    for m in PIECE.finditer(translated):
        if m.group(1):
            out += span(others[int(m.group(1)) - 1], m.group(2))
        elif m.group(0) == "<br/>":
            out += f'<text:span text:style-name="{main}"><text:line-break/></text:span>' if main else "<text:line-break/>"
        else:
            out += span(main, m.group(0))
    return out


def strings(content):
    seen = {}
    for page in PAGE.findall(content):
        for _, inner, _ in PARA.findall(NOTES.sub("", page)):
            msgid = to_msgid(runs_of(inner))
            if re.search(r"[^\W\d_]", msgid):
                seen.setdefault(msgid, None)
    return list(seen)


def po_quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def po_unquote(text):
    return re.sub(r"\\(.)", lambda m: {"n": "\n"}.get(m.group(1), m.group(1)), text[1:-1])


def read_po(path):
    entries, cur, field = {}, None, None
    for line in path.read_text(encoding="utf8").splitlines() + [""]:
        line = line.strip()
        if line.startswith("msgid "):
            if cur and cur["msgid"]:
                entries[cur["msgid"]] = cur["msgstr"]
            cur, field = {"msgid": po_unquote(line[6:]), "msgstr": ""}, "msgid"
        elif line.startswith("msgstr "):
            cur["msgstr"], field = po_unquote(line[7:]), "msgstr"
        elif line.startswith('"') and field:
            cur[field] += po_unquote(line)
    if cur and cur["msgid"]:
        entries[cur["msgid"]] = cur["msgstr"]
    return entries


def write_po(path, ids, trans=None, lang=""):
    head = f'msgid ""\nmsgstr ""\n"Language: {lang}\\n"\n"Content-Type: text/plain; charset=UTF-8\\n"\n\n'
    body = "".join(f"msgid {po_quote(i)}\nmsgstr {po_quote((trans or {}).get(i, ''))}\n\n" for i in ids)
    path.write_text(head + body, encoding="utf8")


def deck_files():
    with zipfile.ZipFile(DECK) as z:
        return [(i, z.read(i.filename)) for i in z.infolist()]


def localize_styles(xml, lang, scale=1.0):
    font = FONTS.get(lang)
    if scale != 1.0:
        xml = re.sub(r'(fo:font-size|style:font-size-asian|style:font-size-complex)="([\d.]+)pt"',
                     lambda m: f'{m.group(1)}="{float(m.group(2)) * scale:.1f}pt"', xml)
    if font:
        face = f'<style:font-face style:name="ManualFont" svg:font-family="&apos;{font}&apos;"/>'
        xml = xml.replace("</office:font-face-decls>", face + "</office:font-face-decls>", 1)
        xml = re.sub(r' style:font-name(?:-asian|-complex)?="[^"]*"', "", xml)
        names = ' style:font-name="ManualFont" style:font-name-asian="ManualFont" style:font-name-complex="ManualFont"'
        xml = re.sub(r"<style:text-properties(?=[ />])", lambda m: m.group(0) + names, xml)
    if lang in RTL:
        # (Noto Sans Arabic's lines are far taller than FreeMono's)
        xml = xml.replace('fo:line-height="100%"', 'fo:line-height="80%"')
        xml = re.sub(r' style:writing-mode="[^"]*"', "", xml)
        xml = re.sub(r"<style:paragraph-properties(?=[ />])", lambda m: m.group(0) + ' style:writing-mode="rl-tb"', xml)
    return xml


def cm(tag, attr):
    m = re.search(rf'svg:{attr}="(-?[\d.]+)cm"', tag)
    return float(m.group(1)) * PT_PER_CM if m else 0.0


def obstacles(page):
    """What text must stay clear of: (images, lines) of a slide, in points."""
    images, lines = [], []
    for tag in re.findall(r"<draw:frame [^>]*>(?=<draw:image )", page):
        box = (cm(tag, "x"), cm(tag, "y"), cm(tag, "width"), cm(tag, "height"))
        images.append(box)
    for tag in re.findall(r"<draw:line [^>]*>", page):
        lines.append((cm(tag, "x1"), cm(tag, "y1"), cm(tag, "x2"), cm(tag, "y2")))
    return images, lines


def hits_line(word, line):
    """Liang-Barsky: does the segment cross the middle of the word's box?"""
    x0, y0, x1, y1 = word
    pad = (y1 - y0) * 0.25
    x0, y0, x1, y1 = x0 + 1, y0 + pad, x1 - 1, y1 - pad
    ax, ay, bx, by = line
    dx, dy = bx - ax, by - ay
    lo, hi = 0.0, 1.0
    for p, q in ((-dx, ax - x0), (dx, x1 - ax), (-dy, ay - y0), (dy, y1 - ay)):
        if p == 0:
            if q < 0:
                return False
        elif p < 0:
            lo = max(lo, q / p)
        else:
            hi = min(hi, q / p)
    return lo <= hi


def touches(word, image):
    """Word box against an image; the handheld's rounded corners are transparent."""
    x, y, w, h = image
    if not (word[0] < x + w and word[2] > x and word[1] < y + h and word[3] > y):
        return False
    if w <= 300:
        return True
    r = 0.12 * w
    dx = max(x + r - word[2], word[0] - (x + w - r), 0)
    dy = max(y + r - word[3], word[1] - (y + h - r), 0)
    return dx == 0 or dy == 0 or dx * dx + dy * dy < r * r


def collisions(pdf, content):
    """Words off the page, on each other, on an image or crossed by a line."""
    out = subprocess.run(["pdftotext", "-bbox", str(pdf), "-"], check=True, capture_output=True, text=True).stdout
    found = []
    slides = PAGE.findall(content)
    for n, page in enumerate(re.findall(r"<page (.*?)</page>", out, re.S)):
        width = float(re.search(r'width="([\d.]+)"', page).group(1))
        height = float(re.search(r'height="([\d.]+)"', page).group(1))
        words = [(tuple(float(v) for v in m[:4]), m[4]) for m in
                 re.findall(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">(.*?)</word>', page)]
        images, lines = obstacles(NOTES.sub("", slides[n]))
        for i, (a, text) in enumerate(words):
            if a[0] < 0 or a[1] < 0 or a[2] > width or a[3] > height:
                found.append(f"p{n + 1} off the page: {text}")
            for b, other in words[i + 1:]:
                wide = min(a[2], b[2]) - max(a[0], b[0])
                tall = min(a[3], b[3]) - max(a[1], b[1])
                if wide > 1 and tall > 0.45 * min(a[3] - a[1], b[3] - b[1]):
                    found.append(f"p{n + 1} on each other: {text} / {other}")
            for x, y, w, h in images:
                # the handheld's screen takes text
                on_screen = (w > 300 and a[0] >= x + 0.246 * w and a[2] <= x + 0.753 * w
                             and a[1] >= y + 0.15 * h and a[3] <= y + 0.883 * h)
                if not on_screen and touches(a, (x, y, w, h)):
                    found.append(f"p{n + 1} on an image: {text}")
            for line in lines:
                if hits_line(a, line):
                    found.append(f"p{n + 1} crossed by a line: {text}")
    return found


def render(lang, scale, trans, tmp):
    def para(m):
        runs = runs_of(m.group(2))
        text = trans.get(to_msgid(runs))
        return m.group(1) + to_inner(runs, text) + m.group(3) if text else m.group(0)

    def page(m):
        kept = NOTES.findall(m.group(0))
        return PARA.sub(para, NOTES.sub("\0", m.group(0))).replace("\0", kept[0] if kept else "")

    odp = Path(tmp) / f"user-manual.{lang}.odp"
    content = ""
    with zipfile.ZipFile(odp, "w", zipfile.ZIP_DEFLATED) as out:
        for info, data in deck_files():
            if info.filename in ("content.xml", "styles.xml"):
                xml = data.decode()
                if info.filename == "content.xml":
                    xml = PAGE.sub(page, xml)
                xml = localize_styles(xml, lang, scale)
                content = xml if info.filename == "content.xml" else content
                data = xml.encode()
            out.writestr(info, data, zipfile.ZIP_STORED if info.filename == "mimetype" else zipfile.ZIP_DEFLATED)
    subprocess.run(["soffice", f"-env:UserInstallation=file://{tmp}/profile", "--headless", "--convert-to", "pdf",
                    "--outdir", tmp, str(odp)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return odp.with_suffix(".pdf"), content


def build(lang):
    trans = read_po(DIR / f"{lang}.po") if lang != "en" else {}
    with tempfile.TemporaryDirectory() as tmp:
        for scale in SCALES:
            pdf, content = render(lang, scale, trans, tmp)
            found = collisions(pdf, content)
            if not found or lang == "en":
                break
        if lang != "en":
            shutil.copy(pdf, DIR / f"user-manual.{lang}.pdf")
    print(f"{lang}: text at {scale:.0%}, {len(found)} collisions")
    for item in found:
        print("  -", item)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "extract":
        with zipfile.ZipFile(DECK) as z:
            write_po(POT, strings(z.read("content.xml").decode()))
    elif cmd == "check":
        ids = set(read_po(POT))
        for po in sorted(DIR.glob("*.po")):
            have = read_po(po)
            missing = [i for i in ids if not have.get(i)]
            stale = [i for i in have if i not in ids]
            print(f"{po.stem}: {len(missing)} missing, {len(stale)} stale")
            for i in missing:
                print("  -", i)
    elif cmd == "build":
        for lang in sys.argv[2:] or sorted(p.stem for p in DIR.glob("*.po")):
            build(lang)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
