#!/usr/bin/env python3
"""Redraw the cheatsheet wallpapers: python3 tools/cheatsheets.py [OUTPUT_DIR]
ol-wall get runs it as: cheatsheets.py add PICTURES_DIR OUTPUT_DIR, which saves each
theme's pictures as JPG, with a second copy showing the keys if there is a calm spot for them.

Sumi Night's are drawn on its artwork, every other theme's on its background colour.

The keys come from config/dms/cheatsheets/desktop.json, which is also the pop-up
on Super+Alt+/. A bind's "wall" is its wallpaper text, if that isn't just "desc"
in lower case; null leaves it off the wallpaper. After an edit: run this, then ./config.sh --replace-config.
Needs ImageMagick (magick), and looks best with JetBrains Mono.
"""
import json
import os
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from itertools import accumulate
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CONF = REPO / "config"
if not CONF.is_dir():  # installed by config.sh, next to the themes
    REPO = Path(__file__).resolve().parent
    CONF = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
SHEET = CONF / "dms" / "cheatsheets" / "desktop.json"
WALLS = REPO / "wallpapers"
ART = "sumi-night"
FONT = {w: subprocess.run(["fc-match", "-f", "%{file}", f"JetBrainsMono Nerd Font,JetBrains Mono,monospace:style={w}"],
                          check=True, capture_output=True, text=True).stdout for w in ("Bold", "SemiBold", "Regular")}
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
    args += ["-font", FONT[weight], "-fill", colour, "-annotate", f"+{x}+{y}", s]


def height(sections, row=50):
    return sum(88 + row * len(KEYS.get(s, [])) for s in sections) - 80


def draw(args, layout, colours, target):
    top, row, columns = layout
    head, key, muted = colours
    args = ["magick", *args, "-pointsize", str(SIZE)]
    for x, sections in columns:
        y = top
        wide = any(len(k) > 16 for s in sections for k, _ in KEYS.get(s, []))
        desc_x = x + (WIDE_X if wide else DESC_X)
        for section in sections:
            text(args, "Bold", head, x, y, section)
            y += 48 if row == 50 else row
            for keys, desc in KEYS.get(section, []):
                text(args, "SemiBold", key, x, y, keys)
                text(args, "Regular", muted, desc_x, y, desc)
                y += row
            y += 40 if row == 50 else 42
    target.parent.mkdir(parents=True, exist_ok=True)
    # Plain ones only have a few shades, so a small palette keeps them tiny
    end = ["-quality", "94", str(target)] if target.suffix == ".jpg" else ["-strip", "-colors", "64", f"PNG8:{target}"]
    subprocess.run(args + end, check=True)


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


# Fitting the keys on any picture. The picture is read as small cells, 16 pixels wide in
# the 3840x2160 wallpaper, each with its darkest and lightest grey
FILL = ["-resize", "3840x2160^", "-gravity", "center", "-extent", "3840x2160", "+gravity"]
CELL, CW, CH = 16, 240, 135
WIDTH = 720  # of a column
SPLITS = [
    [["move", "carry", "help"], ["window", "session"], ["open"], ["desktop", "shell"]],
    [["move", "carry", "window"], ["open", "session"], ["desktop", "shell", "help"]],
    [LEFT, RIGHT],
    [["move", "carry", "window", "session", "help"], ["open", "desktop", "shell"]],
]
LIGHT, DARK = ("#ffffff", "#f2f2f2", "#e0e0e0"), ("#000000", "#141414", "#2a2a2a")
BUSY = 45  # most grey levels between the darkest and lightest part of a calm cell
SOFT = 14  # the same, for shapes that are fine to write on but better avoided
MESSY = 0.05  # most of a column that may sit on cells that aren't calm


def light(grey):
    grey /= 255
    return grey / 12.92 if grey <= 0.04045 else ((grey + 0.055) / 1.055) ** 2.4


def contrast(a, b):
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)


def cells(picture):
    grey = subprocess.run(["magick", str(picture), *FILL, "-colorspace", "Gray", "-resize", "960x540!", "-depth", "8", "gray:-"],
                          check=True, capture_output=True).stdout
    for y in range(0, 540, 4):
        rows = [grey[(y + i) * 960:(y + i + 1) * 960] for i in range(4)]
        for x in range(0, 960, 4):
            block = b"".join(r[x:x + 4] for r in rows)
            yield min(block), max(block)


def starts(count):
    """Where the columns can go: next to each other, or half on each side"""
    for x in range(160, 3840 - 160 - WIDTH * count - 40 * (count - 1) + 1, 80):
        yield [x + i * (WIDTH + 40) for i in range(count)]
    if count % 2 == 0:
        half = count // 2
        for x in range(160, 1920 - half * (WIDTH + 40), 80):
            left = [x + i * (WIDTH + 40) for i in range(half)]
            yield left + [3840 - WIDTH - v for v in reversed(left)]


def share(marks):
    """A function for the share of marked cells behind a column at x, y of height h"""
    marks = list(marks)
    sums = [[0] * (CW + 1)]  # sums[y][x]: how many marked cells are above and left of here
    for y in range(CH):
        row = accumulate(marks[y * CW:(y + 1) * CW], initial=0)
        sums.append([a + b for a, b in zip(sums[-1], row)])

    def of(x, y, h):
        x1, y1, x2, y2 = (x - 24) // CELL, (y - 48) // CELL, (x + WIDTH) // CELL, (y + h + 24) // CELL
        return (sums[y2][x2] - sums[y1][x2] - sums[y2][x1] + sums[y1][x1]) / ((x2 - x1) * (y2 - y1))
    return of


def fit(picture, theme):
    """The calmest place for the keys, as (layout, colours), or None"""
    c = theme[theme["mode"]]
    spots = list(cells(picture))
    shapes = share(hi - lo > SOFT for lo, hi in spots)
    best = None
    for colours in ((c["primary"], c["surfaceText"], c["surfaceVariantText"]),
                    (c["primary"], c["surfaceText"], c["surfaceText"]), LIGHT, DARK):
        lums = []
        for colour in colours:
            rgb = [light(int(colour[i:i + 2], 16)) for i in (1, 3, 5)]
            lums.append(0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2])
        ok = [all(contrast(t, light(g)) >= need for t, need in zip(lums, (3, 4.5, 4.5))) for g in range(256)]
        messy = share(not (hi - lo <= BUSY and ok[lo] and ok[hi]) for lo, hi in spots)

        for order, split in enumerate(SPLITS):
            tall = [height(s) for s in split]
            for y in range(200, 1980 - max(tall) + 1, 40):  # clear of the bar and the dock
                for xs in starts(len(split)):
                    worst = 0
                    for x, h in zip(xs, tall):
                        worst = max(worst, messy(x, y, h))
                        if worst > MESSY:
                            break
                    else:
                        # Near ties go to the first in SPLITS, then to the most centred
                        off = abs(y + max(tall) / 2 - 1080) + abs((xs[0] + xs[-1] + WIDTH) / 2 - 1920)
                        over = sum((messy(x, y, h) * 2 + shapes(x, y, h)) * h for x, h in zip(xs, tall))
                        score = round(over / 10), order, off
                        if best is None or score < best[0]:
                            best = score, (y, 50, list(zip(xs, split))), colours
        if best:
            return best[1:]
    return None


def add(picture, theme, out):
    out.mkdir(parents=True, exist_ok=True)
    plain = out / f"{picture.stem}.jpg"
    if picture.suffix == ".jpg":
        shutil.copyfile(picture, plain)
    else:  # DMS can't always show WebP
        subprocess.run(["magick", str(picture), "-quality", "94", str(plain)], check=True)
    spot = fit(picture, theme)
    if spot:
        draw([str(picture), *FILL], *spot, out / f"{picture.stem}-cheatsheet.jpg")
    return bool(spot)


def add_all(pictures, out):
    todo = []
    for path in sorted((REPO / "themes").glob("*.json")):
        theme = json.loads(path.read_text())
        todo += [(p, theme, out / path.stem) for p in sorted((pictures / path.stem).glob("*"))
                 if p.suffix in (".jpg", ".png", ".webp")]
    if not todo:
        sys.exit("No pictures found for these themes")
    # Processes, as finding a spot is all Python. Four, as each picture takes a lot of memory
    with ProcessPoolExecutor(4) as pool:
        done = list(pool.map(add, *zip(*todo)))
    print(f"{len(done)} pictures, {sum(done)} of them also with the shortcuts on")


if __name__ == "__main__":
    if sys.argv[1:2] == ["add"]:
        add_all(Path(sys.argv[2]), Path(sys.argv[3]))
        sys.exit()
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else WALLS
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda job: draw(*job), jobs(out)))
    print(f"Saved to {out}")
