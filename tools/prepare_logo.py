#!/usr/bin/env python3
"""Turns a logo picture into assets/ui/logo.png for the title screen.

The white (or near-white) background around the logo is made see-through:
only white that touches the picture's edge, so white inside the logo stays.
The empty border is trimmed and the result is at most MAX_W pixels wide.

    python3 tools/prepare_logo.py path/to/logo.png
"""
import os
import sys
from collections import deque
from PIL import Image

MAX_W = 1600
TOLERANCE = 34          # how far from pure white still counts as background
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui", "logo.png")


def is_bg(px):
    r, g, b, a = px
    return a < 16 or (255 - r < TOLERANCE and 255 - g < TOLERANCE and 255 - b < TOLERANCE)


def main(path: str) -> int:
    img = Image.open(path).convert("RGBA")
    w, h = img.size
    px = img.load()
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        if not is_bg(px[x, y]):
            continue
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                q.append((nx, ny))
    box = img.getbbox()
    if box:
        img = img.crop(box)
    if img.width > MAX_W:
        img = img.resize((MAX_W, round(img.height * MAX_W / img.width)), Image.LANCZOS)
    img.save(OUT)
    print("wrote %s (%d x %d)" % (os.path.normpath(OUT), img.width, img.height))
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    sys.exit(main(sys.argv[1]))
