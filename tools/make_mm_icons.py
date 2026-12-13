#!/usr/bin/env python3
"""Pixel-art icons for the Mechanical Menagerie (16x16, like the rest of
assets/icons): the Tinker Wrench, the Pump Gun, the Scrap and Glue Sentries
and a nest. Drawn from character maps so they're easy to tweak.

    python3 tools/make_mm_icons.py
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icons")
PAL = {
    ".": None, "k": (40, 30, 30), "g": (150, 154, 162), "G": (205, 208, 214), "d": (96, 98, 108),
    "r": (196, 52, 40), "R": (236, 96, 72), "w": (150, 102, 58), "W": (190, 140, 84), "y": (240, 196, 60),
    "Y": (255, 230, 120), "b": (80, 170, 240), "B": (150, 210, 255), "e": (255, 40, 30),
    "t": (236, 222, 170), "T": (196, 178, 120), "c": (246, 244, 236), "o": (240, 136, 44),
}
ICONS = {
    "wrench": [
        "................",
        "..........kk....",
        ".........kGGk...",
        "........kGgk....",
        "........kGgk.kk.",
        ".........kgkkGk.",
        "........kggggGk.",
        ".......kgggdkk..",
        "......kgggdk....",
        ".....krrrdk.....",
        "....krRrrk......",
        "...krRrrk.......",
        "..krRrrk........",
        "..krrrk.........",
        "...kkk..........",
        "................",
    ],
    "pumpgun": [
        "................",
        "................",
        "..kkkkkkkkk.....",
        ".kRRRRrrrrrkkkk.",
        ".krrrrrrrrrkGGGk",
        ".kdddkbbbkdkgggk",
        ".kdddkBbbkdkkkk.",
        "..kkkkbbbkkk....",
        "....kwwkkk......",
        "....kWwk........",
        "...kWwwk........",
        "...kwwk.........",
        "...kkk..........",
        "................",
        "................",
        "................",
    ],
    "scrap_sentry": [
        # a desk tape dispenser as a turret: dark body, a roll of masking
        # tape with its card core, steel cutter teeth at the front
        "................",
        "......kkkk......",
        ".....kttttk.....",
        "....kttwwttk....",
        "....ktwkkwtk....",
        "....kttwwttkkkk.",
        "..kkkkkkkkkkGGGk",
        "..kddddddddkkkk.",
        "..kddddddddk....",
        "...kkkggkkk.....",
        ".....kggk.......",
        "..kkkkkkkkkkk...",
        "..kWWWWWWWWWk...",
        "..kwwkwwwkwwk...",
        "..kkkkkkkkkkk...",
        "................",
    ],
    "glue_sentry": [
        # a school glue bottle lying on its side, red label, orange nozzle
        "................",
        "................",
        "....kkkkkkk.....",
        "...kcccccccokk..",
        "...kcrrrrrcoook.",
        "...kcrRRrrcoook.",
        "...kcccccccokk..",
        "....kkkkkkk.....",
        ".....kggk.......",
        ".....kggk.......",
        "..kkkkkkkkkkk...",
        "..kWWWWWWWWWk...",
        "..kwwkwwwkwwk...",
        "..kkkkkkkkkkk...",
        "................",
        "................",
    ],
    "gloves": [
        # a yellow rubber dish glove, paperclip hooks taped to the fingertips,
        # twine wound round the cuff
        "...G.G.G.G......",
        "...G.G.G.G......",
        "..ktktktktk.....",
        "..kykykykyk.....",
        "..kykykykyk.....",
        "..kYyyyyyyk.kk..",
        "..kYyyyyyykkyk..",
        "..kYyyyyyyyyyk..",
        "..kYyyyyyyyykk..",
        "..kYyyyyyyyk....",
        "...kyyyyyyk.....",
        "...kTwTwTwk.....",
        "...kwTwTwTk.....",
        "...kyyyyyyk.....",
        "....kkkkkk......",
        "................",
    ],
    "nest": [
        "................",
        "......kkkk......",
        ".....kggggk.....",
        "...kkkkkkkkkk...",
        "..krrrrrrrrrrk..",
        ".krrrrrrrrrrrrk.",
        ".kddddddddddddk.",
        ".kdkeeeeeeeekdk.",
        ".kddddddddddddk.",
        ".kdkkkkkkkkkkdk.",
        ".kdk........kdk.",
        ".kdk........kdk.",
        ".kkkkkkkkkkkkkk.",
        "................",
        "................",
        "................",
    ],
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, rows in ICONS.items():
        img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        for y, row in enumerate(rows):
            for x, ch in enumerate(row[:16]):
                c = PAL.get(ch)
                if c:
                    img.putpixel((x, y), c + (255,))
        img.save(os.path.join(OUT, name + ".png"))
        print("wrote", name)


if __name__ == "__main__":
    main()
