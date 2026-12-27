#!/usr/bin/env python3
"""Draws the 16x16 icons of the items that are Beani's picoCAD models, in the
models' own colours, each into its own file:

    assets/icons/<id>.png    (Icons.tex: a separate file wins over icons.png)

To go back to an old icon, delete its file (and its .import); the old art is
still in the sheet (assets/ui/burrow_hammer_small.png for the hammer).

    python3 tools/make_model_icons.py
"""
from pathlib import Path
from PIL import Image

N = 16
OUT = Path(__file__).resolve().parent.parent / "assets" / "icons"
OUTLINE = (34, 24, 20)
COLOURS = {
    "o": (255, 160, 0), "d": (207, 130, 0),                             # cheese rind, its shaded side
    "y": (232, 216, 32), "l": (255, 240, 60), "b": (153, 75, 48),       # cheese, its lit edge, holes
    "g": (190, 232, 110), "k": (120, 190, 84),                          # the decoy's squeak
    "p": (139, 125, 163), "s": (174, 168, 178), "t": (98, 90, 92),      # can lid, rim, ring pull
    "r": (229, 0, 60), "R": (184, 0, 48),                               # Rat Cola, its shaded side
    "e": (0, 208, 52), "E": (0, 160, 40),                               # Spit, its shaded side
    "w": (240, 228, 214),                                               # lettering
    "u": (52, 100, 172), "U": (34, 70, 126),                            # shield border (blue, like the gate and Team Block icons)
    "m": (182, 176, 182), "x": (229, 0, 60),                            # shield face and cross
    "h": (212, 164, 92), "H": (166, 112, 44), "n": (198, 144, 60),      # mallet head, grain, handle
}

CHEESE = """
................
................
................
................
.....oo.........
....ooool.......
...oooooyll.....
..ooooooybbl....
..ddoooybbbyll..
..dddoyyyyyyybl.
..dddybbyyybbyy.
..dddybbyybbbyy.
..dddyyyyyybyyy.
...ddyyyyyyyyyy.
................
................
"""

ART = {
    "cheese": CHEESE,
    "whiteout": """
................
....pppppppp....
...ppppsstppp...
...ppppttpppp...
..sppppppppppss.
..Rssssssssssrr.
..Rrrrrrrrrrrrr.
..Rwwrrwwrwwwrr.
..Rwrwwrwrwrrrr.
..Rwwrwwwrwrrrr.
..Rwrwwrwrwrrrr.
..Rwrwwrwrwrrrr.
..Rrrrrrrrrrrrr.
..sssssssssssss.
...sssssssssss..
................
""",
    "jam": """
................
................
.....pppppp.....
....ppppstpp....
...sppppttpps...
...Essssssssse..
...Eeeeeeeeeee..
...Ewwwewwwewe..
...Eweeewewewe..
...Ewwwewwwewe..
...Eeeweweeewe..
...Ewwweweeewe..
...Eeeeeeeeeee..
...sssssssssss..
....sssssssss...
................
""",
    "shield": """
................
.....uuuuuu.....
....uummmmuu....
...UummxxmmuU...
..UummmxxmmmuU..
..UumxxxxxxmuU..
..UumxxxxxxmuU..
...UummxxmmuU...
...UummxxmmuU...
...UummxxmmuU...
....UumxxmuU....
....UumxxmuU....
....UuummuuU....
.....UummuU.....
.....UuuuuU.....
................
""",
}


def grid(text: str) -> list:
    rows = [r.ljust(N, ".") for r in text.strip("\n").split("\n")]
    assert len(rows) == N and all(len(r) == N for r in rows), rows
    return [[COLOURS.get(c) for c in r] for r in rows]


def mallet() -> list:
    """Leaning like the old hammer icon: (a, c) are diagonal steps along the handle and across it."""
    px = [[None] * N for _ in range(N)]
    for y in range(1, N - 1):
        for x in range(1, N - 1):
            a, c = x - y, x + y - 15   # up and to the right is +a
            if 1 <= a <= 8 and abs(c) <= 7:
                px[y][x] = COLOURS["H" if a in (3, 6) and c not in (-7, -1, 0, 7) else "h"]
            elif 9 <= a <= 10 and abs(c) <= 1 or -12 <= a < 1 and abs(c) <= 2:
                px[y][x] = COLOURS["H" if c >= 1 else "n"]
    return px


def save(name: str, px: list) -> None:
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    for y in range(N):
        for x in range(N):
            near = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
            if px[y][x]:
                img.putpixel((x, y), px[y][x] + (255,))
            elif any(0 <= i < N and 0 <= j < N and px[j][i] for i, j in near):
                img.putpixel((x, y), OUTLINE + (255,))
    img.save(OUT / f"{name}.png")


def main() -> None:
    for name, text in ART.items():
        save(name, grid(text))
    decoy = grid(CHEESE)
    for x, y, c in [(10, 3, "k"), (11, 2, "g"), (13, 4, "k"), (14, 3, "g")]:   # it squeaks
        decoy[y][x] = COLOURS[c]
    save("decoy", decoy)
    save("hammer", mallet())


if __name__ == "__main__":
    main()
