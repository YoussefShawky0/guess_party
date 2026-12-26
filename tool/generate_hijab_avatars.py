"""Redraws the girl avatars with hijab, keeping each one's own face.

    python tool/generate_hijab_avatars.py <browser.exe> <source_dir> <out_dir>

<source_dir> holds the original Lorelei PNGs (CC0, see assets/avatars/CREDITS.md):
take them from git before commit "girls wear hijab". The hijab is original
artwork made for Guess Party. Needs Pillow.
"""
import base64
import io
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import NamedTuple, Optional

from PIL import Image, ImageChops

SIZE = 384
L = 'stroke="#000" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" fill="none"'

# Drawn on a 400 grid. All source faces share the same position.
OUTER = ("M214 42C140 40 97 94 96 172C96 226 110 258 92 292C70 326 48 352 42 410H374"
         "C368 354 344 326 326 298C310 268 330 226 326 166C321 90 284 44 214 42Z")
FACE = ("M174 124Q226 100 281 122Q{r0} 150 {r1} 200Q{r1} 258 272 278Q246 294 220 290"
        "Q176 284 163 234Q154 178 174 124Z")
SHADE = "M286 74C330 130 316 210 306 262C300 300 340 330 346 410H380V40Z"

DRAPES = {
    # one end wrapped under the chin and thrown over the shoulder
    "wrap": f'<path d="M106 252C124 316 196 342 248 330C290 320 314 292 320 262" {L}/>'
            f'<path d="M248 330C200 350 150 372 134 410M292 312C302 344 302 380 298 410" {L}/>'
            f'<path d="M132 118C118 158 120 200 130 236M176 330C150 344 112 366 98 392" {L} stroke-width="4"/>',
    # two crossed layers
    "cross": f'<path d="M104 262C150 300 230 352 344 350M318 268C290 306 210 350 78 352" {L}/>'
             f'<path d="M150 82C122 116 116 160 124 206M210 352C206 372 208 392 212 410" {L} stroke-width="4"/>',
    # soft, wide folds around the neck
    "soft": f'<path d="M110 240C120 296 176 318 222 316C270 314 308 290 318 250" {L}/>'
            f'<path d="M94 292C130 346 200 362 246 356C290 350 322 328 330 306" {L}/>'
            f'<path d="M126 136C116 170 118 196 124 220M72 344C110 390 170 402 214 402" {L} stroke-width="4"/>',
}


def dots(color):
    spots = [(120, 90), (160, 66), (208, 72), (252, 62), (110, 140), (308, 150),
             (112, 196), (312, 206), (116, 306), (84, 360), (150, 372), (214, 384), (270, 366), (330, 372)]
    return "".join(f'<circle cx="{x}" cy="{y}" r="7" fill="{color}"/>' for x, y in spots)


def stripes(color):
    return "".join(f'<path d="M{x} 20C{x-60} 120 {x-70} 280 {x-90} 420" stroke="{color}" stroke-width="9" fill="none"/>'
                   for x in range(120, 480, 44))


def at(art, x, y, rot=0, scale=1):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({scale})">{art}</g>'


def ink(fill, width=4):
    return f'fill="{fill}" stroke="#000" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"'


def flower(x, y):
    petals = "".join(f'<circle cx="{x}" cy="{y-12}" r="9" fill="#fff" stroke="#000" stroke-width="4" '
                     f'transform="rotate({a} {x} {y})"/>' for a in range(0, 360, 72))
    return petals + f'<circle cx="{x}" cy="{y}" r="7" fill="#fbbf24" stroke="#000" stroke-width="4"/>'


def mini_flower(petal, x, y):
    petals = "".join(f'<circle cx="0" cy="-8" r="6" {ink(petal, 3.5)} transform="rotate({a})"/>' for a in range(0, 360, 90))
    return at(petals + f'<circle r="4.5" {ink("#fbbf24", 3.5)}/>', x, y)


# Ornaments are drawn around (0, 0), about 44 units wide; at() puts them on the cloth.
BUTTERFLY = (f'<path d="M0 -2C-8 -22 -26 -18 -22 -4C-20 4 -8 4 0 -2Z" {ink("#fbbf24")}/>'
             f'<path d="M0 -2C8 -22 26 -18 22 -4C20 4 8 4 0 -2Z" {ink("#fbbf24")}/>'
             f'<path d="M0 0C-12 4 -16 18 -8 18C-2 18 0 8 0 0ZM0 0C12 4 16 18 8 18C2 18 0 8 0 0Z" {ink("#f472b6")}/>'
             f'<path d="M0 -10V12" {ink("none", 5)}/>')
SPRIG = (f'<path d="M-20 16C-6 8 8 -2 20 -16" {ink("none")}/>'
         f'<path d="M-4 6C-12 -4 -4 -16 6 -14C8 -4 4 4 -4 6ZM8 -4C14 4 24 2 26 -6C20 -14 10 -12 8 -4Z" {ink("#22c55e")}/>'
         f'<circle cx="-14" cy="14" r="5" {ink("#ef4444", 3.5)}/>')
STAR = (f'<path d="M0 -22L6 -8L22 -7L10 4L14 20L0 11L-14 20L-10 4L-22 -7L-6 -8Z" {ink("#fbbf24")}/>')
HEART = f'<path d="M0 18C-30 -2 -14 -24 0 -9C14 -24 30 -2 0 18Z" {ink("#ef4444")}/>'
ROSE = (f'<path d="M-4 10C-14 14 -22 12 -24 6C-16 2 -8 4 -4 10ZM4 10C14 14 22 12 24 6C16 2 8 4 4 10Z" {ink("#22c55e", 3.5)}/>'
        f'<circle r="15" {ink("#fda4af")}/>'
        f'<path d="M-1 -2C4 -4 6 3 1 5C-6 7 -9 -3 -3 -8C4 -12 11 -6 9 2" {ink("none", 3.5)}/>')
BOW = (f'<path d="M0 0L-24 -14Q-30 0 -24 14Z" {ink("#f9a8d4")}/>'
       f'<path d="M0 0L24 -14Q30 0 24 14Z" {ink("#f9a8d4")}/>'
       f'<circle r="7" {ink("#f472b6")}/>')
PEARLS = "".join(f'<circle cx="{x}" cy="{y}" r="8" {ink("#fff")}/><circle cx="{x-3}" cy="{y-3}" r="2" fill="#cbd5e1"/>'
                 for x, y in [(-14, 10), (6, 4), (-2, -14)])
MOON = (f'<path d="M-6 -19A20 20 0 1 0 19 8A16 16 0 0 1 -6 -19Z" {ink("#fbbf24")}/>'
        f'<path d="M14 -16L16 -10L22 -10L17 -6L19 0L14 -4L9 0L11 -6L6 -10L12 -10Z" fill="#fbbf24" stroke="#000" stroke-width="2.5" stroke-linejoin="round"/>')
BEE = (f'<ellipse cx="-6" cy="-12" rx="8" ry="10" transform="rotate(-25 -6 -12)" {ink("#fff", 3.5)}/>'
       f'<ellipse cx="8" cy="-12" rx="8" ry="10" transform="rotate(25 8 -12)" {ink("#fff", 3.5)}/>'
       f'<ellipse cy="4" rx="18" ry="13" {ink("#fbbf24")}/><path d="M-5 -8V16M6 -8V16" {ink("none", 5)}/>')
CLOUD = f'<path d="M-20 12A10 10 0 0 1 -14 -6A13 13 0 0 1 10 -10A11 11 0 0 1 20 12Z" {ink("#fff")}/>'
CHERRIES = (f'<path d="M-9 8C-8 -4 -2 -14 4 -20C8 -8 10 0 10 10M4 -20C12 -26 20 -22 22 -16C14 -12 8 -14 4 -20Z" {ink("none", 3.5)}/>'
            f'<circle cx="-9" cy="12" r="10" {ink("#dc2626")}/><circle cx="10" cy="14" r="10" {ink("#dc2626")}/>')
TWO_FLOWERS = mini_flower("#f9a8d4", -12, 8) + mini_flower("#fff", 12, -8)


class Girl(NamedTuple):
    bg: str
    cloth: str
    under: Optional[str]
    drape: str
    pattern: str    # clipped inside the cloth, under the folds
    ornament: str   # drawn on top of everything
    right: int      # right edge of the face
    brow: int = 0   # lowers the forehead band to hide a longer fringe


# Backgrounds follow lib/shared/design/avatar_catalog.dart.
GIRLS = {
    "a10": Girl("#4988C4", "#fda4af", None, "wrap", "", at(BUTTERFLY, 288, 96, 15, 1.35), 288),
    "a12": Girl("#22c55e", "#fde68a", "#f5c542", "wrap", "", at(SPRIG, 138, 98, -20, 1.4), 288),
    "a13": Girl("#f59e0b", "#1d4e89", None, "soft", dots("#7fb2e5"), at(STAR, 286, 100, 12, 1.25), 288),
    "a14": Girl("#8b5cf6", "#fbcfe8", None, "cross", "", at(HEART, 138, 98, -14, 1.25), 291),
    "a15": Girl("#14b8a6", "#be185d", "#fbcfe8", "wrap", "", at(ROSE, 290, 96, 10, 1.3), 291),
    "a16": Girl("#f472b6", "#5eead4", None, "soft", "", flower(292, 92), 288),
    "a17": Girl("#3f72af", "#fb923c", None, "cross", "", at(BOW, 142, 98, -22, 1.3), 288),
    "a18": Girl("#4988C4", "#a3e635", "#a3e635", "soft", "", at(PEARLS, 292, 98, 0, 1.3), 297, 36),
    "a20": Girl("#22c55e", "#6d28d9", "#c4b5fd", "soft", "", at(MOON, 138, 98, -18, 1.35), 288),
    "a21": Girl("#f59e0b", "#bae6fd", None, "cross", "", at(TWO_FLOWERS, 290, 98, 0, 1.5), 302),
    "a22": Girl("#8b5cf6", "#fef3c7", None, "wrap", stripes("#f5b83d"), at(BEE, 292, 96, 18, 1.3), 302),
    "a23": Girl("#14b8a6", "#ef4444", None, "soft", "", at(CLOUD, 138, 100, -8, 1.3), 291),
    "a24": Girl("#f472b6", "#26313f", "#94a3b8", "cross", "", at(CHERRIES, 290, 100, 12, 1.3), 288),
}


NO_STRAND = ('a14', 'a15', 'a22', 'a23')
GLASSES = ('a18', 'a21', 'a22')


def face_png(path):
    """The face PNG with its flat background made transparent, so a wider face edge shows no stripe."""
    with Image.open(path) as img:
        rgb = img.convert("RGB")
    # The faces are only black and white, so anything coloured is background or its blend.
    r, g, b = rgb.split()
    colour = ImageChops.subtract(ImageChops.lighter(ImageChops.lighter(r, g), b),
                                 ImageChops.darker(ImageChops.darker(r, g), b))
    rgb.putalpha(colour.point(lambda v: 0 if v > 12 else 255))
    buf = io.BytesIO()
    rgb.save(buf, "PNG")
    return base64.b64encode(buf.getvalue()).decode()


def svg(name, source):
    g = GIRLS[name]
    face = FACE.format(r0=g.right - 1, r1=g.right)
    data = face_png(Path(source) / f"{name}.png")
    band = (f'<g clip-path="url(#f{name})"><path d="M150 60H310V{140+g.brow}Q226 {112+g.brow} 150 {146+g.brow}Z" fill="{g.under}" '
            f'stroke="#000" stroke-width="5"/></g>' if g.under else "")
    # The loose strand and the temples of some faces are hair too: paint them out.
    # Glasses faces keep their temple, it is the arm of the glasses.
    strand = "" if name in NO_STRAND else (
        '<g fill="#fff" stroke="#fff" stroke-width="5"><path d="M150 88H206L197 128L184 133L160 154H140Z"/>'
        '<path d="M158 142L178 141L172 160L158 180Z"/>'
        + ("" if name in GLASSES else '<path d="M279 119L277 144L283 170H294V119Z"/>') + '</g>')
    # Beside and below the glasses the source head outline sits inside the wider face edge: hide it, one line is enough.
    edge = '<path d="M272 218H312V300H272ZM289 178H312V218H289Z" fill="#fff"/>' if name in GLASSES else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="{SIZE}" height="{SIZE}">'
            f'<defs><clipPath id="f{name}"><path d="{face}"/></clipPath>'
            f'<clipPath id="o{name}"><path d="{OUTER}"/></clipPath></defs>'
            f'<rect width="400" height="400" fill="{g.bg}"/>'
            f'<path d="{OUTER}" fill="{g.cloth}"/><g clip-path="url(#o{name})">{g.pattern}'
            f'<path d="{SHADE}" fill="#000" opacity=".16"/></g>{DRAPES[g.drape]}<path d="{OUTER}" {L}/>'
            f'<g clip-path="url(#f{name})"><rect width="400" height="400" fill="#fff"/>'
            f'<image href="data:image/png;base64,{data}" width="400" height="400"/>{strand}{edge}</g>{band}'
            f'<path d="{face}" {L}/>{g.ornament}</svg>')

def main(browser, source, out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    names = list(GIRLS)
    html = (f'<style>*{{margin:0;padding:0}}body{{width:{SIZE*5}px;font-size:0;line-height:0}}'
            f'svg{{display:inline-block;vertical-align:top}}</style>' + "".join(svg(n, source) for n in names))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = Path(tmp) / "sheet.html", Path(tmp) / "sheet.png"
        page.write_text(html, encoding="utf-8")
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        f"--user-data-dir={tmp}/profile", f"--window-size={SIZE*5},{SIZE*((len(names)+4)//5)}",
                        f"--screenshot={shot}", page.as_uri()], check=True, timeout=50,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with Image.open(shot) as sheet:
            sheet = sheet.convert("RGB")
            for i, name in enumerate(names):
                x, y = (i % 5) * SIZE, (i // 5) * SIZE
                sheet.crop((x, y, x + SIZE, y + SIZE)).quantize(128).save(out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:4])
