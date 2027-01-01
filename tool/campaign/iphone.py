"""Frame Guess Party screenshots for the campaign.

Usage: python tool/campaign/iphone.py <chrome.exe> <shots-dir> <out-dir>
Needs Pillow and local Chrome. Reads ar/en folders of 1206x2622 PNGs from
test/tools/iphone_shots_test.dart.
"""

import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from html import escape
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
SCREEN = (1206, 2622)
CANVAS = (1330, 2750)
ORIGIN = (62, 64)
WALL = (1080, 1920)
WALL_PHONE = (798, 1650)  # 60% on both axes
AA = 3
RESAMPLE = Image.Resampling.LANCZOS


def wall(browser):
    """Render only the existing brick wall and one campaign light."""
    script = escape((HERE / "campaign.js").as_uri(), quote=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        page, shot = Path(temp) / "wall.html", Path(temp) / "wall.png"
        page.write_text(
            f'<!doctype html><meta charset="utf-8"><style>body{{margin:0}}</style>'
            f'<body><script src="{script}"></script>'
            f'<script>document.body.innerHTML = svg({WALL[0]}, {WALL[1]}, '
            f'wall({WALL[0]}, {WALL[1]}, [[540, 930, 880]]))</script>',
            encoding="utf-8",
        )
        subprocess.run(
            [
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--force-device-scale-factor=1",
                "--no-first-run", "--disable-background-networking",
                "--disable-component-update", "--disable-sync", "--no-proxy-server",
                "--host-resolver-rules=MAP * ~NOTFOUND",
                f"--user-data-dir={Path(temp) / 'profile'}",
                f"--window-size={WALL[0]},{WALL[1] + 100}", f"--screenshot={shot}",
                page.as_uri(),
            ],
            check=True, capture_output=True, timeout=60,
        )
        with Image.open(shot) as image:
            return image.convert("RGB").crop((0, 0, *WALL))


def rounded_mask(size, shapes):
    mask = Image.new("L", tuple(n * AA for n in size))
    draw = ImageDraw.Draw(mask)
    for (left, top, right, bottom), radius in shapes:
        box = (round(left * AA), round(top * AA),
               round(right * AA) - 1, round(bottom * AA) - 1)
        draw.rounded_rectangle(box, round(radius * AA), fill=255)
    return mask.resize(size, RESAMPLE)


def chassis():
    x, y = ORIGIN
    w, h = SCREEN
    left, top, right, bottom = x - 21, y - 21, x + w + 21, y + h + 21

    def contour(inset):
        return (left + inset, top + inset, right - inset, bottom - inset), 207 - inset

    buttons = [
        ((left - 4, y + 201, left + 4, y + 286), 3),
        ((left - 5, y + 343, left + 4, y + 488), 3),
        ((left - 5, y + 522, left + 4, y + 667), 3),
        ((right - 4, y + 409, right + 5, y + 599), 3),
    ]
    silhouette = rounded_mask(CANVAS, [contour(0), *buttons])
    shadow = Image.new("L", CANVAS)
    shadow.paste(silhouette, (0, 7))
    base = Image.new("RGBA", CANVAS, (5, 8, 13))
    base.putalpha(shadow.filter(ImageFilter.GaussianBlur(10)).point(lambda a: a * 0.34))

    # Fine specular edges around the brushed titanium rail.
    ramp = Image.new("L", (1, 9))
    ramp.putdata([104, 213, 172, 119, 146, 179, 111, 154, 82])
    metal = ramp.resize(CANVAS, Image.Resampling.BICUBIC).convert("RGB")
    metal = metal.point([max(0, v - shift) for shift in (0, 3, 7) for v in range(256)])
    layers = [
        (metal, buttons),
        ((57, 55, 54), [contour(0)]),
        (metal, [contour(1)]),
        ((41, 40, 41), [contour(7)]),
        ((7, 7, 9), [contour(8)]),
    ]
    for paint, shapes in layers:
        layer = paint.copy() if isinstance(paint, Image.Image) else Image.new("RGB", CANVAS, paint)
        layer.putalpha(rounded_mask(CANVAS, shapes))
        base.alpha_composite(layer)
    return base, rounded_mask(SCREEN, [((0, 0, w, h), 186)])


def status_masks():
    # Draw at 9 pixels per point and reduce only the system overlays.
    unit = 3 * AA

    def coords(*values):
        return tuple(round(value * unit) for value in values)

    def mask(width, height):
        return Image.new("L", coords(width, height))

    time = mask(52, 24)
    windows = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
    font_path = windows / "seguisb.ttf"
    if not font_path.is_file():
        font_path = HERE.parent.parent / "assets/fonts/BalooBhaijaan2-Variable.ttf"
    font = ImageFont.truetype(str(font_path), 17 * unit)
    if font_path.suffix == ".ttf" and font_path.name.endswith("-Variable.ttf"):
        font.set_variation_by_axes([600])
    ImageDraw.Draw(time).text(coords(26, 12), "9:41", font=font, fill=255, anchor="mm")

    icons = mask(81, 18)
    draw = ImageDraw.Draw(icons)

    def pill(box, radius, fill=255):
        draw.rounded_rectangle(coords(*box), round(radius * unit), fill=fill)

    for i, height in enumerate((4, 6.5, 9.5, 12.5)):
        x = 1 + i * 5.3
        pill((x, 15.5 - height, x + 3.4, 15.5), 1.1)
    for radius in (5, 9, 13):
        draw.arc(coords(37 - radius, 15.6 - radius, 37 + radius, 15.6 + radius),
                 225, 315, fill=255, width=round(2.1 * unit))
    draw.ellipse(coords(35.4, 12.8, 38.6, 16), fill=255)
    draw.rounded_rectangle(coords(52, 2.8, 77, 15.7), round(3.8 * unit),
                           outline=155, width=unit)
    pill((54, 4.8, 75, 13.7), 2)
    pill((78.2, 7, 79.6, 11.5), 0.65, 155)

    home = mask(139, 5)
    ImageDraw.Draw(home).rounded_rectangle(
        (0, 0, home.width - 1, home.height - 1), round(2.5 * unit), fill=255)
    # The screen width is 402pt and both languages share these positions.
    overlays = [(time, (153, 60)), (icons, (831, 72)), (home, (394, 2583))]
    return [(m.resize((m.width // AA, m.height // AA), RESAMPLE), xy) for m, xy in overlays]


def island():
    size = (378, 111)
    pill = rounded_mask(size, [((0, 0, *size), 55.5)])
    image = Image.new("RGB", size)
    draw = ImageDraw.Draw(image)
    draw.ellipse((318, 42, 344, 68), fill=(9, 10, 14))
    draw.ellipse((323, 47, 339, 63), fill=(14, 17, 24))
    draw.ellipse((327, 49, 332, 54), fill=(23, 29, 40))
    return image, pill


LINEAR_RGB = [
    ((v / 255 + 0.055) / 1.055) ** 2.4 if v > 10 else v / 255 / 12.92
    for v in range(256)
]


def contrast(screen, mask, xy):
    x, y = xy
    hist = screen.crop((x, y, x + mask.width, y + mask.height)).histogram(mask)
    luminance = 0
    for channel, weight in enumerate((0.2126, 0.7152, 0.0722)):
        counts = hist[channel * 256:(channel + 1) * 256]
        luminance += weight * sum(count * value for count, value in zip(counts, LINEAR_RGB)) / sum(counts)
    return (18, 18, 21) if luminance >= 0.20 else (255, 255, 255)


def render(source, target, background, frame, status, camera):
    with Image.open(source) as shot:
        if shot.size != SCREEN:
            raise ValueError(f"{source}: expected a 1206x2622 PNG")
        screen = shot.convert("RGB")  # Flutter writes an opaque alpha channel
    *top, (home, spot) = status
    under = screen.crop((*spot, spot[0] + home.width, spot[1] + home.height))
    if max(high - low for low, high in under.getextrema()) < 60:
        top.append((home, spot))  # else a line of text runs there: leave it readable
    for mask, xy in top:
        screen.paste(contrast(screen, mask, xy), xy, mask)
    screen.paste(camera[0], (414, 42), camera[1])
    phone, clip = frame
    clear = phone.copy()
    clear.paste(screen, ORIGIN, clip)

    story = background.copy()
    story.alpha_composite(clear.resize(WALL_PHONE, RESAMPLE),
                          tuple((outer - inner) // 2 for outer, inner in zip(WALL, WALL_PHONE)))
    for kind, image in (("clear", clear), ("wall", story.convert("RGB"))):
        folder = target / kind
        folder.mkdir(parents=True, exist_ok=True)
        image.save(folder / source.name, compress_level=3)


def main(browser, shots, out):
    sources = [file for lang in ("ar", "en") for file in sorted(shots.joinpath(lang).glob("*.png"))]
    if not sources:
        raise SystemExit(f"No ar/en PNGs found in {shots}")
    background = wall(browser).convert("RGBA")
    frame, status, camera = chassis(), status_masks(), island()
    with ThreadPoolExecutor(max_workers=3) as pool:
        jobs = [pool.submit(render, source, out / source.parent.name, background, frame, status, camera)
                for source in sources]
        for job in jobs:
            job.result()


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    main(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
