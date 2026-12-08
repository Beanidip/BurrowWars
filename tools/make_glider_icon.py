#!/usr/bin/env python3
"""The Paper Airplane gear icon (16x16, like the rest of assets/icons):
a folded paper plane with a crease and a little map print on the wing.

    python3 tools/make_glider_icon.py
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icons")
PAL = {".": None, "k": (52, 44, 40), "w": (246, 240, 226), "p": (214, 204, 184), "c": (160, 148, 128),
       "b": (110, 160, 210), "g": (120, 170, 96)}
ROWS = [
    "................",
    "..............k.",
    "............kkwk",
    "..........kkwwwk",
    "........kkwwwwk.",
    "......kkwbwwwck.",
    "....kkwwwgbwcpk.",
    "..kkwwwwwwwcppk.",
    ".kccccccccccpk..",
    "..kkppppppcpk...",
    "....kkpppcpk....",
    "......kkcppk....",
    "........kkpk....",
    "..........kk....",
    "................",
    "................",
]


def main():
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(ROWS):
        for x, ch in enumerate(row[:16]):
            c = PAL.get(ch)
            if c:
                img.putpixel((x, y), c + (255,))
    img.save(os.path.join(OUT, "glider.png"))
    print("wrote glider")


if __name__ == "__main__":
    main()
