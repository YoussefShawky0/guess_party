"""Draws the avatar frames (assets/frames/*.png) and the flame avatar
(assets/avatars/a49.png) as SVG and renders them with a headless Chromium.

    python tool/generate_avatar_frames.py <browser.exe> <assets_dir>

A frame is 640x640 and transparent. The avatar circle sits in the centre with
a diameter of 384, so the overlay is 1.667 x the avatar. Original artwork made
for Guess Party. Needs Pillow.
"""
import math
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

from generate_pack_avatars import INK, S, T, bean, eyes

FRAME_PX = 640
AVATAR_PX = 384
HALF = FRAME_PX / AVATAR_PX * 96  # frame half-width in avatar units (160)
COLORS = 128  # the avatars use the same palette size


def k(w=4):
    return f'stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"'


def ring(r, w, c):
    return f'<circle r="{r}" fill="none" stroke="{c}" stroke-width="{w}"/>'


def band(r, w, c):
    return ring(r, w + 8, INK) + ring(r, w, c)


def at(a, r, art, rot=0, s=1):
    t = math.radians(a)
    return (f'<g transform="translate({r*math.cos(t):.1f} {r*math.sin(t):.1f}) '
            f'rotate({rot}) scale({s})">{art}</g>')


def mir(a):
    return a + f'<g transform="scale(-1 1)">{a}</g>'


def hl(d, w=5, c='#fff', o=.85):
    return (f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" '
            f'stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>')


def gems(angs, cols, r=99, s=5.5):
    return ''.join(at(a, r, f'<circle r="{s}" fill="{cols[i % len(cols)]}" {k(3)}/>')
                   for i, a in enumerate(angs))


def star(c='#fbbf24', w=4):
    return (f'<path d="M0 -20L6 -7L20 -6L9 3L13 17L0 9L-13 17L-9 3L-20 -6L-6 -7Z" '
            f'fill="{c}" {k(w)}/>')


def bow(c, sh, hi):
    loop = 'M0 0C-12 -26 -46 -24 -44 0C-46 24 -12 26 0 0Z'
    half = (f'<path d="M-3 4L-30 40L-17 42L-12 56L5 12Z" fill="{sh}" {k(4.5)}/>'
            f'<path d="{loop}" fill="{c}" {k(5)}/>'
            f'<path d="M0 0C-12 26 -46 24 -44 0C-30 11 -12 9 0 0Z" fill="{sh}"/>'
            + hl('M-14 -11C-24 -17 -33 -13 -37 -5', 4, hi))
    return mir(half) + f'<circle r="8.5" fill="{c}" {k(4.5)}/>'


# Laurel: five fat leaves a side, a blue star shield on top, a blue bow below.
def laurel():
    def fat(c):
        return (f'<path d="M0 0Q22 -30 56 0Q22 30 0 0Z" fill="{c}" {k(4.5)}/>'
                f'<path d="M8 0H36" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>')

    side = ''.join(
        at(th, 101, fat('#f59e0b' if i % 2 else '#fcd34d'), th - 90 + 26)
        for i, th in enumerate((62, 34, 6, -22, -50)))
    shield = (
        f'<g transform="translate(0 -118)">'
        f'<path d="M-36 -32H36V4Q36 36 0 52Q-36 36 -36 4Z" fill="#fbbf24" {k(6.5)}/>'
        f'<path d="M-27 -23H27V3Q27 28 0 41Q-27 28 -27 3Z" fill="#2563eb" {k(3.5)}/>'
        + hl('M-20 -15V0', 4.5, '#93c5fd')
        + f'<g transform="translate(0 -1) scale(.95)">{star("#fde68a", 4.5)}</g></g>')
    return (band(99, 16, '#fbbf24') + ring(92, 3, '#fef3c7') + mir(side) + shield
            + f'<g transform="translate(0 104) scale(1.08 .92)">'
              f'{bow("#2563eb", "#1e3a8a", "#93c5fd")}</g>')


# Night: a dark blue ring with stars, a moon and two clouds.
def moon():
    out = band(100, 16, '#26357a')
    for a in range(0, 360, 24):
        if not -100 < ((a + 180) % 360 - 180) < -10:
            out += at(a, 100, '<circle r="2.6" fill="#fde68a"/>' if a % 48 else
                      '<path d="M0 -6L1.8 -1.8L6 0L1.8 1.8L0 6L-1.8 1.8L-6 0L-1.8 -1.8Z" fill="#fff"/>')
    crescent = (f'<path d="M8 -34A36 36 0 1 0 34 14A28 28 0 0 1 8 -34Z" fill="#fbbf24" {k(5)}/>'
                '<circle cx="-14" cy="6" r="4" fill="#f59e0b"/><circle cx="-2" cy="20" r="3" fill="#f59e0b"/>')
    cloud = ('<path d="M-32 14A14 14 0 0 1 -24 -11A19 19 0 0 1 10 -16A16 16 0 0 1 32 -2A9 9 0 0 1 30 14Z" '
             f'fill="#dbeafe" {k(4.5)}/>')
    return (out + at(-52, 106, crescent, 8) + at(-122, 112, star('#fff'), -12, .95)
            + at(-146, 112, star('#fde68a'), 8, .6) + at(128, 104, cloud, 0, 1.05)
            + at(52, 108, cloud, 0, .72))


def crown():
    out = band(99, 14, '#fbbf24') + ring(93.5, 3, '#fde68a')
    for a in range(20, 170, 25):
        out += at(a, 99, f'<circle r="5.5" fill="{"#38bdf8" if (a // 25) % 2 else "#a855f7"}" {k(3)}/>')
    return out + (
        # Slightly smaller and lower than the drawing so the top pearl stays
        # inside the 640 px canvas.
        f'<g transform="translate(0 -86) scale(.95)">'
        f'<path d="M-56 12L-66 -44L-32 -20L0 -62L32 -20L66 -44L56 12Q0 30 -56 12Z" fill="#fbbf24" {k(6)}/>'
        '<path d="M-54 2Q0 20 54 2L52 9Q0 27 -52 9Z" fill="#d97706"/>'
        '<path d="M-50 -20L-32 -6L0 -42" stroke="#fef3c7" stroke-width="5" fill="none" '
        'stroke-linecap="round" stroke-linejoin="round" opacity=".8"/>'
        f'<path d="M0 -16L12 -2L0 12L-12 -2Z" fill="#a855f7" {k(4)}/>'
        f'<circle cx="-34" cy="2" r="6" fill="#38bdf8" {k(3.5)}/><circle cx="34" cy="2" r="6" fill="#38bdf8" {k(3.5)}/>'
        f'<circle cx="-66" cy="-46" r="8" fill="#fde68a" {k(4.5)}/>'
        f'<circle cy="-64" r="9" fill="#fde68a" {k(4.5)}/>'
        f'<circle cx="66" cy="-46" r="8" fill="#fde68a" {k(4.5)}/></g>')


# Ice crown: icicles below, crystals on top.
def ice():
    def crystal(w, h):
        a = w / 2
        return (f'<polygon points="{-a},8 {-a},{-h*.6:.0f} 0,{-h} {a},{-h*.6:.0f} {a},8" fill="#7dd3fc"/>'
                f'<polygon points="{-a},8 {-a},{-h*.6:.0f} 0,{-h} 0,8" fill="#e0f2fe"/>'
                f'<polygon points="{a},{-h*.25:.0f} {a},8 {a*.25:.1f},8" fill="#38bdf8"/>'
                f'<path d="M0 {-h} V8" stroke="{INK}" stroke-width="3" opacity=".55"/>'
                f'<polygon points="{-a},8 {-a},{-h*.6:.0f} 0,{-h} {a},{-h*.6:.0f} {a},8" fill="none" {k(5.5)}/>'
                + hl(f'M{-a+6} {-h*.55:.0f}V{-h*.2:.0f}', 4.5))

    def icicle(h):
        shape = f'M-12 -6H12L4 {h-8}Q0 {h+3} -4 {h-8}Z'
        return (f'<path d="{shape}" fill="#7dd3fc"/>'
                f'<path d="M-12 -6H0L-1 {h+1}Q-4 {h} -4 {h-8}Z" fill="#e0f2fe"/>'
                f'<path d="{shape}" fill="none" {k(5)}/>')

    out = ''.join(at(90 + d, 97, f'<g transform="scale(1.35 1)">{icicle(h)}</g>', d * .4)
                  for d, h in ((-27, 40), (27, 40), (0, 56)))
    out += band(99, 14, '#bae6fd') + ring(93.5, 3, '#f0f9ff')
    out += gems(range(20, 170, 25), ['#ffffff', '#0ea5e9'])
    for d, w, h in ((-37, 36, 44), (37, 36, 44), (-19, 42, 58), (19, 42, 58), (0, 50, 66)):
        out += at(-90 + d, 95, crystal(w, h), d, .91)  # keeps the tip inside the canvas
    return out


def flowers():
    def flower(r, c, ce):
        petals = ''.join(
            f'<circle cx="{.58*r*math.cos(math.radians(i*72-90)):.1f}" '
            f'cy="{.58*r*math.sin(math.radians(i*72-90)):.1f}" r="{.5*r:.1f}" fill="{c}" {k(3.5)}/>'
            for i in range(5))
        return petals + f'<circle r="{.36*r:.1f}" fill="{ce}" {k(3)}/>'

    def leaf(c):
        return (f'<path d="M0 0Q18 -16 42 0Q18 16 0 0Z" fill="{c}" {k(3.5)}/>'
                f'<path d="M7 0H26" stroke="{INK}" stroke-width="2.5" stroke-linecap="round"/>')

    out = band(99, 14, '#fef3c7') + ring(93.5, 3, '#ffffff')
    out += gems(range(25, 166, 28), ['#f9a8d4', '#c4b5fd', '#fde047'])
    for g in (-182, -155, -129, -103, -77, -51, -25, 2):
        for s in (-1, 1):
            out += at(g, 100, leaf('#22c55e' if s > 0 else '#15803d'), g + s * 34)
    for a, r, c, ce in ((-170, 20, '#c4b5fd', '#fbbf24'), (-10, 20, '#c4b5fd', '#fbbf24'),
                        (-143, 23, '#fde047', '#f97316'), (-37, 23, '#fde047', '#f97316'),
                        (-115, 26, '#f9a8d4', '#fbbf24'), (-65, 26, '#f9a8d4', '#fbbf24'),
                        (-90, 31, '#ffffff', '#fbbf24')):
        out += at(a, 104, flower(r, c, ce))
    return out


FRAMES = dict(laurel=laurel, moon=moon, crown=crown, ice=ice, flowers=flowers)


# The streak reward avatar, drawn on the same 200x200 sheet as the packs.
def flame():
    mouth = T.replace('fill="none"', '')
    art = (
        f'<path d="M100 14C112 30 140 34 146 66C158 58 158 46 156 38C176 66 170 96 160 118H40C28 92 34 66 50 46C50 58 56 64 62 66C62 42 84 34 100 14Z" fill="#f97316" {S}/>'
        '<path d="M100 40C108 56 126 62 128 84H72C70 66 90 60 100 40Z" fill="#fcd34d"/>'
        + bean("#fb923c", 64)
        + '<path d="M58 86C66 70 82 64 100 64C80 76 74 90 76 104Z" fill="#fdba74"/>'
        + eyes(108)
        + f'<path d="M84 134Q100 150 116 134Z" fill="{INK}" {mouth}/>'
        f'<path d="M100 160C104 170 116 174 114 188C112 200 88 200 86 188C85 178 96 174 100 160Z" fill="#fcd34d" {S}/>'
        '<circle cx="26" cy="60" r="4" fill="#fcd34d"/><circle cx="178" cy="120" r="4" fill="#fcd34d"/>'
        '<circle cx="22" cy="140" r="3" fill="#fb923c"/><circle cx="182" cy="44" r="3" fill="#fb923c"/>')
    return "#312e81", art


def render(browser, svgs, cols, size, background="00000000"):
    """Renders each svg string in a [size] cell and returns the cells as RGBA."""
    rows = -(-len(svgs) // cols)
    html = (f'<style>*{{margin:0;padding:0}}body{{width:{size*cols}px;font-size:0;line-height:0}}'
            f'svg{{display:inline-block;vertical-align:top}}</style>' + ''.join(svgs))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        page, shot = Path(tmp) / "sheet.html", Path(tmp) / "sheet.png"
        page.write_text(html, encoding="utf-8")
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        f"--default-background-color={background}",
                        f"--user-data-dir={tmp}/profile", f"--window-size={size*cols},{size*rows}",
                        f"--screenshot={shot}", page.as_uri()], check=True, timeout=50,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with Image.open(shot) as sheet:
            sheet = sheet.convert("RGBA")
            return [sheet.crop(((i % cols) * size, (i // cols) * size,
                                (i % cols) * size + size, (i // cols) * size + size))
                    for i in range(len(svgs))]


def frame_svg(art, half=HALF):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{-half} {-half} {2*half} {2*half}" '
            f'width="{FRAME_PX}" height="{FRAME_PX}">{art}</svg>')


def main(browser, assets):
    assets = Path(assets)
    (assets / "frames").mkdir(parents=True, exist_ok=True)
    names = list(FRAMES)
    for name, cell in zip(names, render(browser, [frame_svg(f()) for f in FRAMES.values()], 3, FRAME_PX)):
        cell.quantize(COLORS, method=Image.Quantize.FASTOCTREE).save(
            assets / "frames" / f"{name}.png", optimize=True)

    bg, art = flame()
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="{AVATAR_PX}" '
           f'height="{AVATAR_PX}"><rect width="200" height="200" fill="{bg}"/>{art}</svg>')
    render(browser, [svg], 1, AVATAR_PX, "ffffffff")[0].convert("RGB").quantize(COLORS).save(
        assets / "avatars" / "a49.png", optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
