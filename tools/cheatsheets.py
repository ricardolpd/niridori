#!/usr/bin/env python3
"""Redraw the cheatsheet wallpapers: python3 tools/cheatsheets.py [OUTPUT_DIR]

The keys come from config/dms/cheatsheets/desktop.json, which is also the pop-up
on Super+Alt+/. A bind's "wall" is its wallpaper text, if that isn't just "desc"
in lower case; null leaves it off the wallpaper. After an edit: run this, then ./config.sh --replace-config.
Needs ImageMagick (magick) and ttf-jetbrains-mono-nerd.
"""
import json
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SHEET = REPO / "config" / "dms" / "cheatsheets" / "desktop.json"
WALLS = REPO / "wallpapers" / "sumi-night"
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


def draw(name, out):
    top, row, columns = LAYOUT[name]
    args = ["magick", str(WALLS / f"{name}.jpg"), "-pointsize", str(SIZE)]
    for x, sections in columns:
        y = top
        wide = any(len(k) > 16 for s in sections for k, _ in KEYS[s])
        desc_x = x + (WIDE_X if wide else DESC_X)
        for section in sections:
            text(args, "Bold", HEAD, x, y, section)
            y += 48 if row == 50 else row
            for keys, desc in KEYS[section]:
                text(args, "SemiBold", KEY, x, y, keys)
                text(args, "Regular", DESC, desc_x, y, desc)
                y += row
            y += 40 if row == 50 else 42
    target = out / f"{name}-cheatsheet.jpg"
    subprocess.run(args + ["-quality", "94", str(target)], check=True)
    print(target)


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else WALLS
    for name in LAYOUT:
        draw(name, out)
