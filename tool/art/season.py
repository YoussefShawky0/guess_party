"""Draws the season art from season.js into assets/.

Usage: python tool/art/season.py <chrome-or-edge.exe>
Needs Pillow. The drawings live in season.js; never edit the pictures by hand.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

from export import ART, ASSETS, save

FRAMES = 24


def shoot(browser: str, name: str, width: int, height: int) -> Image.Image:
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder) / "shot.png"
        subprocess.run(
            [
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--default-background-color=00000000",
                f"--window-size={max(width, 600)},{max(height, 500)}", "--virtual-time-budget=3000",
                f"--screenshot={target}", (ART / "season.html").as_uri() + "?" + name,
            ],
            check=True, capture_output=True, timeout=60,
        )
        image = Image.open(target).convert("RGBA")
        image.load()
    return image.crop((0, 0, width, height))


def main() -> None:
    browser = sys.argv[1]
    avatars = shoot(browser, "avatars", 1536, 384)
    for index in range(4):
        save(avatars.crop((index * 384, 0, index * 384 + 384, 384)), ASSETS / "avatars" / f"a{50 + index}.png")
    save(shoot(browser, "royal", 640, 640), ASSETS / "frames/royal.png")
    season = ASSETS / "images/season"
    for name, width, height in (("pyramid", 384, 384), ("bag", 288, 288), ("coin", 144, 144), ("pharaohs", 1170, 786)):
        save(shoot(browser, name, width, height), season / f"{name}.png")
    strip = shoot(browser, "cat", 400, 400 * FRAMES)
    frames = [strip.crop((0, i * 400, 400, i * 400 + 400)) for i in range(FRAMES)]
    frames[0].save(
        season / "cat.webp", save_all=True, append_images=frames[1:], duration=90, loop=0, quality=80, method=6,
    )


if __name__ == "__main__":
    main()
