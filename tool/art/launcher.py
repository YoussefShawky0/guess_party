"""Draws the launcher icons a player can pick from launcher.js.

Usage: python tool/art/launcher.py <chrome-or-edge.exe>
Needs Pillow. The classic icon keeps its own Android files (see export.py);
only its picture for the picker page is drawn here.
"""

import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

from export import ART, ASSETS, save

RES = ART.parent.parent / "android/app/src/main/res"
ICONS = "classic sunset night door face shadow lens".split()
SIZE = 432  # 108dp at xxxhdpi; Android scales it down for the other screens.
ADAPTIVE = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_icon_{0}_background" />
    <foreground android:drawable="@drawable/ic_icon_{0}_foreground" />
</adaptive-icon>
"""


def shoot(browser: str, name: str) -> Image.Image:
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder) / "shot.png"
        subprocess.run(
            [
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--default-background-color=00000000",
                f"--user-data-dir={folder}/profile", "--window-size=600,500", "--virtual-time-budget=3000",
                f"--screenshot={target}", (ART / "launcher.html").as_uri() + "?" + name,
            ],
            check=True, capture_output=True, timeout=60,
        )
        image = Image.open(target).convert("RGBA")
        image.load()
    return image.crop((0, 0, SIZE, SIZE))


def rounded(image: Image.Image, size: int) -> Image.Image:
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), SIZE * 0.27, fill=255)
    image = image.copy()
    image.putalpha(mask)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def webp(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, lossless=True, method=6)


def draw(browser: str, icon: str) -> None:
    whole = shoot(browser, f"{icon}_whole")
    save(whole, ASSETS / "icons/launcher" / f"{icon}.png")
    if icon == "classic":
        return
    webp(shoot(browser, f"{icon}_back").convert("RGB"), RES / f"drawable-xxxhdpi/ic_icon_{icon}_background.webp")
    webp(shoot(browser, f"{icon}_front"), RES / f"drawable-xxxhdpi/ic_icon_{icon}_foreground.webp")
    webp(rounded(whole, 192), RES / f"mipmap-xxxhdpi/ic_icon_{icon}.webp")
    (RES / f"mipmap-anydpi-v26/ic_icon_{icon}.xml").write_text(ADAPTIVE.format(icon), encoding="utf-8", newline="\n")


def main() -> None:
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda icon: draw(sys.argv[1], icon), ICONS))


if __name__ == "__main__":
    main()
