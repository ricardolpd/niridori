#!/usr/bin/env python3
"""Redraw the cheatsheet wallpapers: python3 tools/cheatsheets.py [OUTPUT_DIR]

Sumi Night's are drawn on its artwork, every other theme's on its background colour.

The keys come from config/dms/cheatsheets/desktop.json, which is also the pop-up
on Super+Alt+/. A bind's "wall" is its wallpaper text, if that isn't just "desc"
in lower case; null leaves it off the wallpaper. After an edit: run this, then ./config.sh --replace-config.
Needs ImageMagick (magick) and ttf-jetbrains-mono-nerd.
"""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SHEET = REPO / "config" / "dms" / "cheatsheets" / "desktop.json"
WALLS = REPO / "wallpapers"
ART = "sumi-night"
FONT = "/usr/share/fonts/TTF/JetBrainsMonoNerdFont-{}.ttf"
SIZE = 28
DESC_X = 296  # from the keys to their description
WIDE_X = 316  # the same, in columns with a shortcut over 16 characters
HEAD, KEY, DESC = "#d85340", "#e8e1d5", "#9c9990"

# {"open": [("Super Shift B", "browser"), ...], ...} from "4 Open": Super+Shift+B, Browser
KEYS = {
    section.split(" ", 1)[1].lower(): [
        (b["key"].replace("+", " "), b.get("wall", b["desc"].lower())) for b in binds
        if b.get("wall", "") is not None
    ]
    for section, binds in json.loads(SHEET.read_text())["binds"].items()
}

# image: (first baseline, row height, [(x, sections), ...])
LEFT = ["move", "carry", "window", "shell", "help"]
RIGHT = ["open", "desktop", "session"]
PLAIN = (690, 50, [(495, ["move", "carry", "help"]), (1255, ["window", "session"]),
                   (2015, ["open"]), (2775, ["desktop", "shell"])])
LAYOUT = {
    "1-plum-branch": (218, 50, [(2260, ["move", "carry", "window", "session", "help"]),
                                (3000, ["open", "desktop", "shell"])]),
    "2-enso": (294, 50, [(300, LEFT), (2960, RIGHT)]),
    "3-ridges": (178, 46, [(180, ["move", "carry", "help"]), (940, ["window", "session"]),
                           (1700, ["open"]), (3080, ["desktop", "shell"])]),
    "4-koi": (294, 50, [(380, LEFT), (2960, RIGHT)]),
}


def text(args, weight, colour, x, y, s):
    args += ["-font", FONT.format(weight), "-fill", colour, "-annotate", f"+{x}+{y}", s]


def draw(args, layout, colours, target):
    top, row, columns = layout
    head, key, muted = colours
    args = ["magick", *args, "-pointsize", str(SIZE)]
    for x, sections in columns:
        y = top
        wide = any(len(k) > 16 for s in sections for k, _ in KEYS[s])
        desc_x = x + (WIDE_X if wide else DESC_X)
        for section in sections:
            text(args, "Bold", head, x, y, section)
            y += 48 if row == 50 else row
            for keys, desc in KEYS[section]:
                text(args, "SemiBold", key, x, y, keys)
                text(args, "Regular", muted, desc_x, y, desc)
                y += row
            y += 40 if row == 50 else 42
    target.parent.mkdir(parents=True, exist_ok=True)
    # Plain ones only have a few shades, so a small palette keeps them tiny
    end = ["-quality", "94", str(target)] if target.suffix == ".jpg" else ["-strip", "-colors", "64", f"PNG8:{target}"]
    subprocess.run(args + end, check=True)
    print(target)


def jobs(out):
    for name, layout in LAYOUT.items():
        yield [str(WALLS / ART / f"{name}.jpg")], layout, (HEAD, KEY, DESC), out / ART / f"{name}-cheatsheet.jpg"
    for path in sorted((REPO / "themes").glob("*.json")):
        if path.stem == ART:
            continue
        theme = json.loads(path.read_text())
        c = theme[theme["mode"]]
        yield (["-size", "3840x2160", f"xc:{c['background']}"], PLAIN,
               (c["primary"], c["surfaceText"], c["surfaceVariantText"]), out / path.stem / "1-plain-cheatsheet.png")


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else WALLS
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda job: draw(*job), jobs(out)))
