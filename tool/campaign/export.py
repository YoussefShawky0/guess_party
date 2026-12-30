"""Draws the store, LinkedIn and social pictures into release-kit/.

Usage: python tool/campaign/export.py <chrome-or-edge.exe> [ar|en] [scene ...]
Needs Pillow, and the app screens from test/tools/store_shots_test.dart.
Pictures that continue each other are cut from one wide drawing.
"""

import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
KIT = HERE.parent.parent / "release-kit"
POST, STORY = (1080, 1350), (1080, 1920)
# scene: size of one picture, how many continue each other, folder in the kit
SCENES = {
    "store": (STORY, 8, "store"),
    "feature": ((1024, 500), 1, "store"),
    "linkedin": (POST, 5, "linkedin"),
    "cover": ((1200, 627), 1, "linkedin"),
    "how": (POST, 4, "social"),
    **{name: (POST, 1, "social") for name in ("puzzle", "puzzle2", "modes", "testers", "crew", "teaser")},
    **{name: (STORY, 1, "social") for name in ("story_puzzle", "story_testers", "story_teaser")},
}
ARABIC_ONLY = {"puzzle2"}  # a joke about an Egyptian dish


def draw(browser: str, lang: str, scene: str) -> None:
    (width, height), count, folder = SCENES[scene]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        shot = Path(temp) / "shot.png"
        subprocess.run(
            [
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", f"--user-data-dir={temp}/profile",
                f"--window-size={max(width * count, 600)},{height + 100}", "--virtual-time-budget=6000",
                f"--screenshot={shot}", (HERE / "campaign.html").as_uri() + f"?scene={scene}&lang={lang}",
            ],
            check=True, capture_output=True, timeout=110,
        )
        # No alpha channel: Google Play refuses it for these pictures.
        whole = Image.open(shot).convert("RGB").crop((0, 0, width * count, height))
    if scene == "feature":
        target = KIT / folder / "graphics"
        target.mkdir(parents=True, exist_ok=True)
        whole.save(target / f"feature-{lang}.png")
        return
    target = KIT / folder / lang
    target.mkdir(parents=True, exist_ok=True)
    if count == 1:
        whole.save(target / f"{scene}.png")
        return
    pages = []
    for index in range(count):
        # Google Play lays an Arabic listing out from the right. Social apps
        # follow the viewer's own language, so those always run left to right.
        from_right = lang == "ar" and scene == "store"
        left = (count - 1 - index if from_right else index) * width
        pages.append(whole.crop((left, 0, left + width, height)))
        pages[-1].save(target / f"{scene}-{index + 1}.png")
    if scene == "linkedin":
        pages[0].save(target / "linkedin.pdf", save_all=True, append_images=pages[1:], resolution=150)


if __name__ == "__main__":
    chrome, *rest = sys.argv[1:]
    langs = [a for a in rest if a in ("ar", "en")] or ["ar", "en"]
    scenes = [a for a in rest if a not in ("ar", "en")] or list(SCENES)
    jobs = [(lang, scene) for lang in langs for scene in scenes if lang == "ar" or scene not in ARABIC_ONLY]
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(lambda job: draw(chrome, *job), jobs))
