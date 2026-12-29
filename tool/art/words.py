"""Draws the picture of each word from words.js into assets/words/.

Usage: python tool/art/words.py <chrome-or-edge.exe>
Needs Pillow. Also writes the list of drawn words the app reads. The drawings
live in words.js; never edit the pictures or the list by hand.
"""

import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

from export import ART, ASSETS, cells, save

COLUMNS, CELL, SIZE, MARGIN = 8, 480, 360, 6
LIST = ART.parent.parent / "lib/shared/design/word_picture_ids.dart"


def main() -> None:
    ids = re.findall(r"\['([0-9a-f-]{36})'", (ART / "words.js").read_text(encoding="utf-8"))
    if len(ids) != len(set(ids)):
        sys.exit("A word is drawn twice")
    width, height = COLUMNS * CELL, -(-len(ids) // COLUMNS) * CELL
    with tempfile.TemporaryDirectory() as folder:
        target = Path(folder) / "shot.png"
        subprocess.run(
            [
                sys.argv[1], "--headless=new", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--default-background-color=00000000",
                f"--window-size={width},{height}", "--virtual-time-budget=3000",
                f"--screenshot={target}", (ART / "words.html").as_uri() + f"?{len(ids)}",
            ],
            check=True, capture_output=True, timeout=120,
        )
        sheet = Image.open(target).convert("RGBA")
        sheet.load()
    for word, cell in cells(sheet, ids, COLUMNS, CELL, CELL):
        box = cell.getchannel("A").getbbox()
        if box is None:
            sys.exit(f"Nothing drawn for {word}: does every word have its id, once?")
        left, top, right, bottom = box
        if min(left, top) == 0 or max(right, bottom) == CELL:
            sys.exit(f"The drawing of {word} is cut off")
        # Centre each drawing and let it fill its picture.
        side = max(right - left, bottom - top) + 2 * MARGIN
        square = Image.new("RGBA", (side, side))
        square.paste(cell.crop((left, top, right, bottom)), ((side - right + left) // 2, (side - bottom + top) // 2))
        save(square.resize((SIZE, SIZE), Image.Resampling.LANCZOS), ASSETS / "words" / f"{word}.png")
    # The list the app reads.
    lines = "".join(f"  '{word}',\n" for word in sorted(ids))
    LIST.write_text(
        "// Written by tool/art/words.py; do not edit by hand.\n\n"
        "/// Ids of the words (public.characters) that have a drawn picture.\n"
        f"const wordPictureIds = {{\n{lines}}};\n",
        encoding="utf-8", newline="\n",
    )


if __name__ == "__main__":
    main()
