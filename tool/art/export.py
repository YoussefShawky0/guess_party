"""Draws the game art from crew.js, icons.js and categories.js into assets/.

Usage: python tool/art/export.py <chrome-or-edge.exe>
Needs Pillow. After a change to the app icon or the splash also run
`dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.
 The drawings live in the .js files; never edit the PNGs by hand.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ART = Path(__file__).resolve().parent
ASSETS = ART.parent.parent / "assets"
POSES = [
    *(f"{who}_{pose}" for who in ("tall", "box", "round", "pear") for pose in ("calm", "look", "shock")),
    *(f"imposter_{pose}" for pose in ("calm", "watched", "panic", "hide")),
]
ICONS = (
    "stats cup target friends store words medal shield clock mask settings door "
    "sound vibration moon globe gamepad lock noads flag search update"
).split()
# The names public.categories.icon may hold, plus "surprise"; same order as CAT.
CATEGORIES = (
    "surprise football_players animals foods places clothes islamic_figures daily_products "
    "professions sports transport fruits_vegetables countries other"
).split()


def shoot(browser: str, name: str, width: int, height: int, scale: int) -> Image.Image:
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder) / "shot.png"
        subprocess.run(
            [
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--default-background-color=00000000",
                f"--force-device-scale-factor={scale}", f"--window-size={max(width, 600)},{max(height, 500)}",
                "--virtual-time-budget=3000", f"--screenshot={target}", (ART / "sheet.html").as_uri() + "?" + name,
            ],
            check=True, capture_output=True, timeout=60,
        )
        image = Image.open(target).convert("RGBA")
        image.load()
    return image.crop((0, 0, width * scale, height * scale))


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.quantize(128, method=Image.Quantize.FASTOCTREE).save(path, optimize=True)


def cells(image: Image.Image, names, columns: int, width: int, height: int):
    for index, name in enumerate(names):
        x, y = index % columns * width, index // columns * height
        yield name, image.crop((x, y, x + width, y + height))


def main() -> None:
    browser = sys.argv[1]
    for name, cell in cells(shoot(browser, "crew", 600, 760, 3), POSES, 4, 450, 570):
        save(cell, ASSETS / "images/crew" / f"{name}.png")
    for name, cell in cells(shoot(browser, "dancers", 300, 190, 3), ("tall_grin", "round_grin"), 2, 450, 570):
        save(cell, ASSETS / "images/crew" / f"{name}.png")
    for name, cell in cells(shoot(browser, "cards", 300, 120, 3), ("card_word", "card_imposter"), 2, 360, 360):
        save(cell, ASSETS / "images/crew" / f"{name}.png")
    save(shoot(browser, "group", 625, 311, 2), ASSETS / "images/crew/group.png")
    for name, cell in cells(shoot(browser, "icons", 1152, 768, 1), ICONS, 6, 192, 192):
        save(cell, ASSETS / "icons/feature" / f"{name}.png")
    for name, cell in cells(shoot(browser, "categories", 1920, 1152, 1), CATEGORIES, 5, 384, 384):
        save(cell, ASSETS / "icons/category" / f"{name}.png")
    for name, target in {
        "icon": "icons/app_icon.png",
        "icon_back": "icons/app_icon_background.png",
        "icon_front": "icons/app_icon_foreground.png",
        "start": "icons/splash_logo.png",
    }.items():
        # Full colour: the icon generator cannot read indexed PNGs.
        shoot(browser, name, 1024, 1024, 1).save(ASSETS / target, optimize=True)
    save(shoot(browser, "splash", 1080, 2340, 1), ASSETS / "images/splash_fullscreen_v1.png")


if __name__ == "__main__":
    main()
