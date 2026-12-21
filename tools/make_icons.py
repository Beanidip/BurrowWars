#!/usr/bin/env python3
"""Draws the 16x16 pixel-art icons (gadgets, traps, siege, gear, materials,
tools, abilities, menu buttons) into ONE sprite sheet:

    assets/icons/icons.png      8 columns of 16x16 cells, in ICONS order
    scripts/ui/icon_sheet.gd    the id of each cell (read by the game)
    docs/icon_sheet_layout.png  an enlarged, labelled picture of the sheet

Every icon is built from simple shapes; a dark outline is then added around
whatever was drawn, so all icons share one look.

To use your own art, paint over the cells in icons.png (keep the grid). To
replace a single icon without touching the sheet, drop assets/icons/<id>.png
next to it; a separate file wins. Rerunning this script redraws the whole
sheet, so only rerun it to add new icons (new ids go at the end of ICONS).

    python3 tools/make_icons.py
"""
import os
import sys
from PIL import Image

N = 16
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icons")

# palette (muted, matching the existing burrow_* UI art)
O = (34, 24, 20)          # outline
WOOD = (150, 98, 52); WOOD_L = (190, 132, 74); WOOD_D = (104, 66, 34)
STEEL = (170, 180, 188); STEEL_D = (110, 118, 128); STEEL_L = (214, 222, 228)
GREEN = (120, 190, 84); GREEN_D = (76, 132, 52)
RED = (206, 58, 46); RED_D = (146, 36, 30)
YEL = (246, 196, 64); YEL_D = (196, 140, 34); ORANGE = (240, 132, 44)
WHITE = (244, 240, 228); BLUE = (82, 128, 232); BLUE_L = (150, 186, 250); BLUE_D = (52, 86, 170)
REDT = (232, 96, 84)
DIRT = (122, 82, 52); DIRT_D = (90, 58, 36); DIRT_L = (150, 104, 68)
STONE = (128, 128, 138); STONE_D = (92, 92, 102); STONE_L = (164, 164, 174)
ICE = (176, 222, 244); ICE_L = (236, 250, 255); ICE_D = (120, 176, 210)
OBS = (60, 40, 82); OBS_L = (118, 86, 160); OBS_D = (36, 24, 50)
SCRAP = (196, 120, 56); SCRAP_D = (140, 82, 36)
BLACK = (24, 20, 22); GOO = (150, 196, 60); GOO_L = (196, 230, 110)
PINK = (232, 154, 168); GREY = (120, 120, 130)


class Icon:
    def __init__(self):
        self.px = [[None] * N for _ in range(N)]

    def put(self, x, y, c):
        if 0 <= x < N and 0 <= y < N:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(steps + 1):
            self.put(round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps), c)

    def disc(self, cx, cy, r, c):
        for y in range(N):
            for x in range(N):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.put(x, y, c)

    def pts(self, points, c):
        for x, y in points:
            self.put(x, y, c)

    def image(self, outline=True):
        img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        filled = [[self.px[y][x] is not None for x in range(N)] for y in range(N)]
        for y in range(N):
            for x in range(N):
                c = self.px[y][x]
                if c is not None:
                    img.putpixel((x, y), c + (255,))
                elif outline and any(0 <= x + dx < N and 0 <= y + dy < N and filled[y + dy][x + dx]
                                     for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    img.putpixel((x, y), O + (255,))
        return img


def block(i, base, dark, light, specks=()):
    """A little isometric-ish cube face used by the material icons."""
    i.rect(2, 3, 13, 13, base)
    i.rect(2, 3, 13, 4, light)
    i.rect(12, 5, 13, 13, dark)
    i.rect(2, 13, 13, 13, dark)
    for x, y, c in specks:
        i.put(x, y, c)


ICONS = {}


def icon(name):
    def wrap(fn):
        ICONS[name] = fn
        return fn
    return wrap


# ---------------------------------------------------------------- materials
@icon("dirt")
def _(i):
    block(i, DIRT, DIRT_D, GREEN, [(4, 7, DIRT_D), (8, 9, DIRT_D), (6, 11, DIRT_L), (10, 6, DIRT_L), (5, 5, GREEN_D)])

@icon("stone")
def _(i):
    block(i, STONE, STONE_D, STONE_L, [(4, 7, STONE_D), (5, 8, STONE_D), (6, 8, STONE_D), (9, 10, STONE_D), (10, 11, STONE_D), (8, 6, STONE_L)])

@icon("ice")
def _(i):
    block(i, ICE, ICE_D, ICE_L, [(4, 6, ICE_L), (5, 7, ICE_L), (6, 8, ICE_L), (9, 9, ICE_L), (10, 10, WHITE)])

@icon("obsidian")
def _(i):
    block(i, OBS, OBS_D, OBS_L, [(5, 6, OBS_L), (6, 7, OBS_L), (9, 10, OBS_L), (4, 11, OBS_D)])

@icon("scrap")
def _(i):
    i.disc(8, 8, 5.6, SCRAP)
    for x, y in ((8, 1), (8, 14), (1, 8), (14, 8), (3, 3), (12, 3), (3, 12), (12, 12)):
        i.rect(x - 1 if x > 8 else x, y - 1 if y > 8 else y, (x - 1 if x > 8 else x) + 1, (y - 1 if y > 8 else y) + 1, SCRAP)
    i.disc(8, 8, 2.2, SCRAP_D)
    i.put(6, 5, YEL)

@icon("paint")
def _(i):
    i.line(3, 13, 9, 7, WOOD)            # brush handle
    i.line(4, 13, 10, 7, WOOD_D)
    i.rect(9, 4, 11, 6, STEEL)           # ferrule
    i.rect(10, 1, 13, 4, RED)            # bristles dipped in paint
    i.put(13, 1, REDT)
    i.pts([(2, 9), (3, 10)], BLUE)       # a few drops
    i.put(12, 9, YEL)

@icon("cheese")
def _(i):
    i.rect(2, 7, 13, 12, YEL)
    i.line(2, 6, 9, 2, YEL); i.rect(3, 4, 9, 6, YEL); i.rect(9, 3, 13, 6, YEL)
    i.rect(2, 11, 13, 12, YEL_D)
    i.disc(5.5, 9, 1.2, YEL_D); i.disc(10, 8.5, 1.0, YEL_D); i.put(8, 11, YEL_D)

# ---------------------------------------------------------------- mobility
@icon("ladder")
def _(i):
    i.rect(4, 1, 5, 14, WOOD_D)
    i.rect(10, 1, 11, 14, WOOD_D)
    for y in (3, 6, 9, 12):
        i.rect(6, y, 9, y, WOOD_L)

@icon("spring")
def _(i):
    i.rect(2, 13, 13, 14, STEEL_D)
    for k, y in enumerate(range(5, 13)):
        x = 5 if k % 2 == 0 else 9
        i.rect(x, y, x + 2, y, STEEL)
    i.line(5, 6, 11, 5, STEEL_L)
    i.rect(3, 2, 12, 3, GREEN)
    i.rect(3, 4, 12, 4, GREEN_D)

@icon("highway")
def _(i):
    for y in (3, 7, 11):
        i.rect(1, y, 14, y + 2, WOOD_L)
        i.rect(1, y + 2, 14, y + 2, WOOD)
    i.pts([(4, 4), (11, 8), (7, 12)], WOOD_D)
    i.pts([(15, 5), (15, 9)], YEL)

@icon("conveyor")
def _(i):
    i.rect(1, 6, 14, 11, STEEL_D)
    i.rect(1, 6, 14, 6, STEEL)
    i.disc(2.5, 8.5, 2.2, GREY); i.disc(13.5, 8.5, 2.2, GREY)
    i.rect(5, 8, 9, 9, YEL)
    i.pts([(10, 7), (10, 10), (11, 8), (11, 9)], YEL)

# ---------------------------------------------------------------- construction
@icon("gate")
def _(i):
    i.rect(2, 1, 13, 14, BLUE_L)
    i.rect(2, 1, 13, 2, BLUE)
    for x in (4, 7, 10):
        i.rect(x, 3, x, 14, BLUE)
    i.rect(2, 8, 13, 8, BLUE_D)
    i.pts([(12, 3), (12, 4)], WHITE)

@icon("teamblock")
def _(i):
    i.rect(2, 3, 13, 13, BLUE)
    i.rect(2, 3, 13, 4, BLUE_L)
    i.rect(12, 5, 13, 13, BLUE_D)
    i.rect(2, 13, 13, 13, BLUE_D)
    i.rect(6, 7, 9, 10, BLUE_L)      # a team crest
    i.pts([(7, 8), (8, 9)], WHITE)

@icon("stash")
def _(i):
    i.rect(1, 6, 14, 14, WOOD)
    i.rect(1, 3, 14, 6, WOOD_L)
    i.rect(1, 3, 7, 4, BLUE); i.rect(8, 3, 14, 4, REDT)     # half blue, half red lid trim
    i.rect(1, 10, 14, 10, WOOD_D)
    i.rect(6, 7, 9, 11, YEL); i.rect(7, 9, 8, 10, YEL_D)    # brass lock
    i.rect(1, 14, 14, 14, WOOD_D)

# ---------------------------------------------------------------- traps
@icon("trap")
def _(i):
    i.rect(1, 11, 14, 13, WOOD_L)
    i.rect(1, 13, 14, 13, WOOD_D)
    i.line(3, 10, 3, 5, STEEL); i.line(3, 5, 9, 5, STEEL); i.line(9, 5, 9, 10, STEEL)   # the snap bar
    i.rect(11, 8, 13, 10, YEL)           # bait
    i.put(12, 8, YEL_D)

@icon("tnt")
def _(i):
    i.rect(4, 5, 11, 14, RED)
    i.rect(4, 5, 5, 14, RED_D)
    i.rect(4, 9, 11, 10, WHITE)
    i.line(8, 4, 9, 1, BLACK)
    i.pts([(10, 0), (10, 1), (11, 1)], YEL); i.put(11, 0, ORANGE)

@icon("dynamite")
def _(i):
    for x in (3, 6, 9):
        i.rect(x, 6, x + 2, 14, RED)
        i.rect(x, 6, x, 14, RED_D)
    i.rect(3, 10, 11, 10, BLACK)
    i.line(7, 5, 10, 2, BLACK); i.line(10, 2, 12, 3, BLACK)
    i.pts([(13, 2), (13, 3), (14, 2)], YEL); i.put(14, 1, ORANGE)

@icon("impulse")
def _(i):
    # a blue rubber bouncy ball with a band of tape and a paperclip pull ring, push rings off it
    i.disc(8, 9.5, 4.4, BLUE); i.disc(7, 8.5, 1.6, BLUE_L)
    i.rect(4, 9, 12, 10, (236, 222, 170))
    i.rect(8, 4, 8, 5, STEEL); i.pts([(7, 2), (8, 2), (9, 2), (7, 3), (9, 3)], STEEL_L)
    i.pts([(1, 6), (0, 8), (0, 10), (1, 12)], BLUE_L)
    i.pts([(14, 6), (15, 8), (15, 10), (14, 12)], BLUE_L)


@icon("sticky")
def _(i):
    i.rect(2, 10, 13, 13, GOO)
    i.rect(4, 8, 11, 9, GOO)
    i.rect(6, 6, 8, 7, GOO)
    i.pts([(3, 14), (9, 14), (12, 14)], GOO)
    i.pts([(5, 9), (9, 11), (7, 7)], GOO_L)
    i.rect(2, 13, 13, 13, GREEN_D)

@icon("pitfall")
def _(i):
    i.rect(1, 3, 14, 5, GREEN)
    i.rect(1, 3, 14, 3, GOO_L)
    i.rect(1, 6, 14, 14, DIRT)
    i.rect(4, 6, 11, 14, BLACK)
    i.pts([(4, 6), (11, 6)], DIRT_D)
    i.pts([(7, 4), (8, 4)], GREEN_D)

@icon("wallspring")
def _(i):
    i.rect(1, 2, 5, 13, STONE)
    i.rect(1, 2, 5, 2, STONE_L)
    for k, x in enumerate(range(6, 11)):
        y = 5 if k % 2 == 0 else 9
        i.rect(x, y, x, y + 2, STEEL)
    i.rect(11, 3, 12, 12, GREEN)
    i.rect(13, 3, 13, 12, GREEN_D)

@icon("decoy")
def _(i):
    # a cheese wedge that isn't: green stink curling off it
    i.rect(2, 8, 12, 13, YEL)
    i.line(2, 7, 8, 4, YEL); i.rect(3, 5, 8, 7, YEL); i.rect(8, 4, 12, 7, YEL)
    i.rect(2, 12, 12, 13, YEL_D)
    i.disc(5.5, 10, 1.1, YEL_D); i.disc(9.5, 9.5, 0.9, YEL_D)
    i.pts([(12, 3), (13, 2), (14, 3), (13, 1), (14, 0)], GOO)
    i.pts([(10, 2), (11, 1), (10, 0)], GOO_L)

@icon("teleporter")
def _(i):
    # a little cardboard office printer: scanner lid propped open, dark glass,
    # a green scan bar, a cyan LED and a sheet of paper in its tray
    KR = (208, 178, 132); KR_D = (160, 128, 90); KR_L = (230, 208, 166)
    i.rect(3, 2, 12, 6, KR)            # the lid, standing up at the back
    i.rect(4, 3, 11, 5, KR_D)
    i.rect(2, 7, 13, 9, (38, 48, 58))  # the glass bed
    i.rect(2, 8, 13, 8, (120, 230, 120))   # the scan bar
    i.rect(1, 10, 14, 14, KR)          # the body
    i.rect(1, 10, 14, 10, KR_L)
    i.rect(2, 13, 13, 13, KR_D)        # the drawer line
    i.rect(6, 11, 9, 11, (118, 184, 178))  # the little screen
    i.put(3, 11, (110, 240, 250))      # the LED
    i.rect(11, 11, 13, 11, (110, 92, 72))  # the keys
    i.rect(14, 12, 15, 12, WHITE)      # paper in the feed tray
    i.rect(14, 13, 15, 13, KR_D)

@icon("zipline")
def _(i):
    # a line of twine between two red pushpins, a clothespin hanging a cheese from it
    i.line(2, 4, 13, 8, WOOD_L)
    i.rect(1, 2, 3, 4, RED)
    i.rect(12, 6, 14, 8, RED)
    i.rect(7, 5, 8, 9, WOOD)
    i.rect(6, 10, 9, 13, YEL)
    i.pts([(7, 11), (9, 12)], YEL_D)

@icon("windup")
def _(i):
    # a clockwork mouse with a brass key in its back
    i.disc(7.0, 10.5, 4.0, STEEL)
    i.rect(3, 12, 11, 13, STEEL_D)
    i.pts([(5, 8), (6, 7), (7, 7)], STEEL_L)
    i.disc(10.5, 7.5, 1.7, PINK)
    i.pts([(11, 9), (12, 10), (12, 11), (13, 11)], STEEL)
    i.put(14, 11, PINK)
    i.put(11, 10, BLACK)
    i.pts([(2, 11), (1, 10), (1, 9), (2, 8)], PINK)
    i.disc(4.5, 14.5, 1.0, BLACK); i.disc(9.5, 14.5, 1.0, BLACK)
    i.rect(6, 4, 6, 6, YEL_D)
    i.rect(3, 2, 5, 3, YEL); i.rect(7, 2, 9, 3, YEL)
    i.pts([(4, 2), (8, 2)], YEL_D)

@icon("squeaker")
def _(i):
    # a rubber pad with a squeaky bulb, and the squeak
    i.rect(1, 11, 14, 13, BLUE_D)
    i.rect(2, 11, 13, 11, BLUE)
    i.rect(5, 8, 10, 10, YEL)
    i.rect(6, 7, 9, 7, YEL)
    i.pts([(6, 8), (7, 7)], WHITE)
    i.pts([(3, 4), (2, 5), (3, 6)], WHITE)      # sound arcs
    i.pts([(12, 4), (13, 5), (12, 6)], WHITE)
    i.pts([(1, 3), (0, 5), (1, 7)], STEEL_L)
    i.pts([(14, 3), (15, 5), (14, 7)], STEEL_L)

# ---------------------------------------------------------------- siege
@icon("cannon")
def _(i):
    # a paper-towel-tube barrel with rubber bands, on a red matchbox with bottle-cap wheels
    TUBE = (204, 164, 112); TUBE_D = (164, 122, 76); BAND = (210, 106, 86)
    i.line(4, 8, 12, 3, TUBE_D); i.line(4, 7, 12, 2, TUBE); i.line(5, 8, 13, 3, TUBE_D); i.line(5, 7, 13, 2, TUBE)
    i.rect(12, 1, 14, 3, (236, 222, 170)); i.put(13, 2, O)
    i.pts([(7, 5), (7, 6), (8, 5), (10, 3), (10, 4), (11, 3)], BAND)
    i.pts([(3, 8), (3, 7), (2, 6)], WHITE); i.put(2, 5, RED)
    i.rect(2, 9, 12, 11, RED); i.rect(4, 10, 10, 10, WHITE)
    i.disc(4.5, 12.8, 2.2, STEEL_L); i.disc(4.5, 12.8, 1.4, GREEN_D)
    i.disc(10.5, 12.8, 2.2, STEEL_L); i.disc(10.5, 12.8, 1.4, GREEN_D)


@icon("crane")
def _(i):
    # a popsicle-stick crane on a cereal box, a binder clip at the tip, a foil ball
    STICK = (230, 200, 134)
    i.rect(3, 2, 4, 12, STICK)
    i.pts([(5, 5), (5, 8), (5, 11)], RED)
    i.line(3, 2, 12, 2, STICK); i.rect(1, 1, 2, 3, PINK)
    i.rect(11, 2, 13, 4, BLACK); i.put(12, 1, STEEL_L)
    i.line(12, 5, 12, 8, (200, 172, 118))
    i.disc(12, 10.5, 2.4, STEEL); i.put(11, 9, STEEL_L)
    i.rect(1, 12, 7, 14, YEL); i.rect(1, 13, 7, 13, RED)


@icon("dozer")
def _(i):
    # a matchbox dozer with an eraser cab on rubber-band tracks, pushing a tin lid
    i.rect(3, 6, 11, 10, RED); i.rect(5, 7, 9, 9, WHITE)
    i.rect(5, 2, 9, 6, PINK); i.rect(6, 3, 8, 4, ICE)
    i.rect(10, 1, 10, 5, WHITE); i.put(10, 3, RED)
    i.rect(2, 10, 12, 13, (210, 106, 86))
    i.pts([(4, 11), (7, 11), (10, 11)], STEEL_L)
    i.rect(12, 4, 14, 13, STEEL); i.rect(14, 4, 14, 13, STEEL_D); i.rect(12, 4, 14, 4, (236, 222, 170))


# ---------------------------------------------------------------- gear
@icon("jetpack")
def _(i):
    # two purple glue sticks banded to a card scrap, tissue-paper flames
    GLUE = (150, 112, 200); GLUE_D = (110, 80, 160); KR = (190, 146, 96)
    i.rect(2, 2, 13, 11, KR)
    i.rect(3, 3, 6, 10, GLUE); i.rect(9, 3, 12, 10, GLUE); i.rect(6, 3, 6, 10, GLUE_D); i.rect(12, 3, 12, 10, GLUE_D)
    i.rect(3, 2, 6, 3, WHITE); i.rect(9, 2, 12, 3, WHITE)
    i.line(2, 5, 13, 9, (210, 150, 110)); i.line(2, 9, 13, 5, (210, 150, 110))
    i.rect(4, 11, 5, 12, WHITE); i.rect(10, 11, 11, 12, WHITE)
    i.pts([(4, 13), (5, 13), (4, 14), (10, 13), (11, 13), (11, 14)], ORANGE); i.pts([(5, 14), (10, 14)], YEL)


@icon("shield")
def _(i):
    # a paper plate shield: fluted rim, a marker stripe, a brass fastener, tape patches
    PLATE = (246, 244, 236); RIM = (214, 208, 192)
    i.disc(8, 8, 7, RIM); i.disc(8, 8, 5.6, PLATE)
    i.line(3, 6, 13, 5, BLUE); i.line(3, 7, 13, 6, BLUE)
    i.disc(8, 8.5, 1.3, YEL_D)
    i.pts([(4, 11), (5, 11), (11, 3), (12, 3)], (236, 222, 170))


@icon("bubbles")
def _(i):
    # pink eraser soles with rubber bands, a pipe-cleaner wand and a bubble
    i.rect(1, 11, 6, 14, PINK); i.rect(9, 11, 14, 14, PINK)
    i.rect(2, 11, 2, 14, (210, 150, 110)); i.rect(5, 11, 5, 14, (210, 150, 110))
    i.rect(10, 11, 10, 14, (210, 150, 110)); i.rect(13, 11, 13, 14, (210, 150, 110))
    i.pts([(7, 9), (7, 8), (8, 7), (8, 6)], BLUE_L)
    i.pts([(7, 3), (8, 2), (9, 3), (9, 4), (8, 5), (7, 4)], BLUE_L)
    i.disc(12.5, 3.5, 2.2, ICE); i.put(12, 2, ICE_L)


# ---------------------------------------------------------------- tools
@icon("chisel")
def _(i):
    i.line(3, 13, 8, 8, WOOD)
    i.line(4, 13, 9, 8, WOOD_D)
    i.rect(8, 6, 9, 7, STEEL_D)
    i.line(9, 6, 13, 2, STEEL); i.line(10, 6, 13, 3, STEEL_L)
    i.pts([(13, 7), (14, 9), (12, 9)], STONE_L)   # chips

@icon("pantograph")
def _(i):
    i.rect(1, 6, 7, 12, BLUE_L)              # original
    i.rect(1, 6, 7, 6, BLUE)
    i.rect(8, 2, 14, 8, YEL)                 # its copy
    i.rect(8, 2, 14, 2, YEL_D)
    i.line(5, 4, 9, 4, WHITE); i.pts([(8, 3), (8, 5)], WHITE)    # copy arrow
    i.line(10, 10, 13, 13, STEEL)            # a little drafting arm
    i.line(12, 10, 10, 12, STEEL)

# ---------------------------------------------------------------- abilities
@icon("superdig")
def _(i):
    i.line(3, 13, 10, 6, WOOD)
    i.line(4, 13, 11, 6, WOOD_D)
    i.line(6, 3, 14, 7, STEEL); i.line(7, 2, 14, 6, STEEL_L)
    i.pts([(1, 4), (2, 5), (3, 3), (2, 2), (4, 6)], YEL)      # impact sparks

@icon("sniff")
def _(i):
    i.disc(5, 10, 3.6, GREY)
    i.rect(7, 9, 9, 11, GREY)
    i.put(10, 10, PINK); i.put(9, 9, GREY)
    i.put(4, 9, BLACK)
    for x, y in ((11, 6), (12, 5), (13, 6), (14, 5), (11, 3), (12, 2), (13, 3)):
        i.put(x, y, YEL)

@icon("beacon")
def _(i):
    i.rect(4, 1, 4, 14, WOOD_D)
    i.rect(5, 2, 12, 7, BLUE)
    i.rect(5, 2, 12, 2, BLUE_L)
    i.pts([(8, 4), (9, 4), (8, 5)], WHITE)
    i.rect(2, 14, 7, 14, STONE)

@icon("patch")
def _(i):
    for gx in range(3):
        for gy in range(3):
            i.rect(1 + gx * 5, 1 + gy * 5, 4 + gx * 5, 4 + gy * 5, DIRT if (gx + gy) % 2 else DIRT_L)
    i.rect(7, 5, 8, 10, WHITE); i.rect(5, 7, 10, 8, WHITE)

@icon("detonate")
def _(i):
    i.rect(3, 8, 12, 14, WOOD)
    i.rect(3, 8, 12, 8, WOOD_L)
    i.rect(7, 3, 8, 7, STEEL)
    i.rect(4, 2, 11, 3, STEEL_D)
    i.pts([(13, 10), (14, 9), (15, 10)], RED)   # wire

@icon("plant")
def _(i):
    i.rect(5, 7, 10, 14, RED)
    i.rect(5, 10, 10, 10, WHITE)
    i.rect(7, 0, 8, 4, YEL)
    i.pts([(5, 3), (6, 4), (9, 4), (10, 3)], YEL)   # "place it here" arrow

# ---------------------------------------------------------------- the office gizmos
@icon("paperweight")
def _(i):
    # a glass dome on a stone disc, hung by a string
    i.rect(7, 0, 8, 4, WOOD_L)
    i.rect(6, 4, 9, 5, YEL_D)                    # the hook
    i.disc(8, 10, 4.2, ICE)
    i.disc(8, 10, 2.8, ICE_L)
    i.pts([(6, 7), (7, 7)], WHITE)               # the glint
    i.rect(3, 13, 12, 15, STONE)
    i.rect(3, 13, 12, 13, STONE_L)

@icon("whiteout")
def _(i):
    # a squat white bottle, black cap, blue label with a red stripe
    i.rect(6, 1, 9, 3, BLACK)
    i.rect(4, 4, 11, 14, WHITE)
    i.rect(4, 4, 4, 14, STONE_L); i.rect(11, 4, 11, 14, STONE_L)
    i.rect(5, 7, 10, 11, BLUE_L)
    i.rect(5, 9, 10, 9, RED)
    i.pts([(6, 5), (6, 6)], ICE_L)

@icon("stapler_sentry")
def _(i):
    # a desk stapler on a turret base
    i.rect(2, 12, 13, 14, WOOD)
    i.rect(7, 10, 8, 11, STEEL_D)
    i.rect(2, 8, 13, 10, BLACK)                  # the base
    i.rect(3, 5, 12, 7, STEEL)                   # the arm
    i.rect(3, 5, 12, 5, STEEL_L)
    i.rect(10, 3, 12, 4, RED)                    # the button
    i.rect(2, 8, 4, 8, STEEL_L)                  # a staple at the mouth
    i.pts([(0, 9), (1, 9)], STEEL_L)

@icon("magnet")
def _(i):
    # a red horseshoe magnet taped to a pencil, paperclips stuck to its tips
    i.rect(3, 2, 5, 9, RED); i.rect(10, 2, 12, 9, RED); i.rect(3, 8, 12, 10, RED)
    i.rect(3, 1, 5, 2, STEEL_L); i.rect(10, 1, 12, 2, STEEL_L)
    i.rect(7, 10, 8, 14, YEL); i.rect(7, 15, 8, 15, PINK)
    i.rect(6, 10, 9, 11, (236, 222, 170))
    i.pts([(1, 0), (2, 0), (1, 1), (13, 0), (14, 0), (14, 1)], STEEL)


# ---------------------------------------------------------------- menu buttons
@icon("online")
def _(i):
    i.disc(8, 8, 6.4, BLUE)
    i.rect(3, 5, 7, 8, GREEN); i.rect(9, 8, 12, 11, GREEN); i.rect(6, 11, 8, 12, GREEN)
    i.pts([(5, 4), (11, 4)], BLUE_L)

@icon("book")
def _(i):
    i.rect(2, 2, 13, 13, RED)
    i.rect(2, 2, 3, 13, RED_D)
    i.rect(5, 4, 12, 11, WHITE)
    for y in (6, 8, 10):
        i.rect(6, y, 11, y, STONE)

@icon("door")
def _(i):
    i.rect(3, 1, 12, 14, WOOD)
    i.rect(3, 1, 12, 2, WOOD_L)
    i.rect(5, 4, 10, 7, WOOD_D)
    i.rect(5, 9, 10, 12, WOOD_D)
    i.put(10, 8, YEL)


COLS = 8
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


@icon("aspring")
def _(i):
    # a launch ramp: a tilted green pad on a tall and a short coil, an arrow up and out
    i.rect(2, 13, 13, 14, STEEL_D)
    for k, y in enumerate(range(7, 13)):
        i.rect(3 if k % 2 == 0 else 5, y, (3 if k % 2 == 0 else 5) + 1, y, STEEL)
    for k, y in enumerate(range(10, 13)):
        i.rect(10 if k % 2 == 0 else 12, y, (10 if k % 2 == 0 else 12) + 1, y, STEEL)
    i.line(2, 5, 13, 9, GREEN); i.line(2, 6, 13, 10, GREEN); i.line(2, 7, 13, 11, GREEN_D)
    i.line(8, 5, 13, 1, YEL); i.pts([(11, 1), (12, 1), (13, 2), (13, 3)], YEL)


@icon("fan")
def _(i):
    # a desk fan: a wire cage, three blades on a brass hub, a mint foot, puffs of air
    MINT = (140, 200, 184); MINT_D = (96, 150, 136)
    i.rect(4, 13, 10, 14, MINT_D); i.rect(6, 11, 8, 12, MINT_D)
    i.rect(3, 3, 11, 9, MINT)
    i.rect(3, 2, 11, 2, STEEL); i.rect(3, 10, 11, 10, STEEL); i.rect(2, 3, 2, 9, STEEL); i.rect(12, 3, 12, 9, STEEL)
    i.line(7, 6, 4, 3, WHITE); i.line(7, 6, 11, 5, WHITE); i.line(7, 6, 6, 9, WHITE)
    i.put(7, 6, YEL)
    i.pts([(14, 3), (15, 4), (14, 6), (15, 7), (14, 9)], WHITE)


@icon("grabber")
def _(i):
    # a popsicle-stick accordion arm out of a cardboard box, a claw on a piece of cheese
    i.rect(0, 9, 3, 14, WOOD); i.rect(0, 9, 3, 9, WOOD_L)
    for x in (3, 6, 9):
        i.line(x, 5, x + 3, 9, WOOD_L); i.line(x, 9, x + 3, 5, WOOD_D)
    i.line(12, 5, 15, 4, STEEL); i.line(12, 9, 15, 10, STEEL)
    i.rect(13, 6, 14, 8, YEL); i.put(14, 7, YEL_D)


@icon("stickyhand")
def _(i):
    # a rubbery green hand on its tether, out of a tape spool
    i.rect(0, 10, 6, 14, WOOD); i.rect(0, 10, 6, 10, WOOD_L)
    i.rect(2, 7, 5, 10, WHITE); i.put(3, 8, O); i.put(4, 9, O)
    i.line(5, 8, 10, 6, GOO)
    i.rect(10, 4, 12, 8, GOO_L)
    i.rect(13, 3, 14, 3, GOO_L); i.rect(13, 5, 15, 5, GOO_L); i.rect(13, 7, 15, 7, GOO_L); i.rect(13, 9, 14, 9, GOO)
    i.pts([(10, 3), (11, 2)], GOO)


@icon("catapult")
def _(i):
    # a big matte-black binder clip on a card plinth, its silver handles flipped up, an arc out of it
    i.rect(1, 12, 12, 14, WOOD); i.rect(1, 12, 12, 12, WOOD_L)
    i.rect(2, 9, 11, 11, BLACK); i.rect(2, 8, 5, 8, BLACK)
    i.line(3, 8, 6, 2, STEEL_L); i.line(8, 8, 10, 2, STEEL_L); i.line(6, 2, 10, 2, STEEL)
    i.rect(6, 10, 7, 10, WHITE)
    i.pts([(12, 6), (13, 4), (14, 3), (15, 3)], YEL)


@icon("tape")
def _(i):
    # a roll of cream masking tape, its torn tail curling off
    CR = (236, 222, 170); CR_D = (196, 178, 120)
    i.disc(7.5, 7.5, 6.2, CR_D); i.disc(7.5, 7.2, 5.6, CR)
    i.disc(7.5, 7.5, 2.8, WOOD_L); i.disc(7.5, 7.5, 1.6, None)
    i.rect(11, 10, 14, 13, CR); i.pts([(14, 14), (12, 14)], CR_D)



@icon("elbow")
def _(i):
    # half a paper-towel tube bent round a corner, a red arrow out of the bend
    CR = (236, 228, 206); CR_D = (196, 184, 150)
    i.rect(1, 9, 9, 13, WOOD); i.rect(1, 10, 8, 12, CR)
    i.rect(5, 2, 9, 12, WOOD); i.rect(6, 2, 8, 11, CR)
    i.line(2, 10, 2, 12, CR_D); i.line(6, 4, 8, 4, CR_D); i.line(6, 7, 8, 7, CR_D)
    i.rect(10, 10, 13, 12, RED); i.pts([(14, 11), (13, 9), (13, 13)], RED)


@icon("pinwheel")
def _(i):
    # a four-colour paper pinwheel lying flat, a brass pin in the middle
    i.rect(2, 2, 7, 7, RED); i.rect(8, 2, 13, 7, YEL)
    i.rect(8, 8, 13, 13, BLUE); i.rect(2, 8, 7, 13, GREEN)
    i.line(2, 2, 7, 7, RED_D); i.line(13, 2, 8, 7, YEL_D); i.line(13, 13, 8, 8, BLUE_L); i.line(2, 13, 7, 8, GREEN_D)
    i.rect(7, 7, 8, 8, YEL_D); i.put(7, 7, O)


@icon("longhand")
def _(i):
    # a big green sticky hand at the end of a long band, out of a wooden reel
    i.rect(0, 11, 5, 15, WOOD); i.rect(0, 11, 5, 11, WOOD_L)
    i.disc(2.5, 12.5, 1.6, GOO)
    i.line(4, 11, 10, 5, GOO); i.line(5, 11, 10, 6, GOO_L)
    i.rect(10, 2, 13, 6, GOO_L)
    i.pts([(14, 1), (14, 3), (15, 5), (14, 7)], GOO_L); i.pts([(10, 1), (11, 0)], GOO)

@icon("jam")
def _(i):
    # a mason jar of grape jam: red gingham lid, twine, purple jelly, a crooked label
    JAM = (140, 52, 192); JAM_L = (198, 150, 236); JAM_D = (98, 34, 150)
    i.rect(4, 1, 11, 3, RED); i.pts([(5, 1), (7, 1), (9, 1), (11, 1), (4, 2), (6, 2), (8, 2), (10, 2)], WHITE)
    i.rect(4, 4, 11, 4, WOOD_L)                  # the twine
    i.rect(3, 5, 12, 14, JAM)
    i.rect(3, 5, 3, 14, JAM_D); i.rect(12, 5, 12, 14, JAM_D); i.rect(4, 14, 11, 14, JAM_D)
    i.rect(4, 5, 11, 5, JAM_L)                   # the glass shoulder
    i.pts([(5, 7), (6, 7), (7, 8), (8, 8), (9, 9), (10, 9), (5, 8), (6, 8), (7, 9), (8, 9), (9, 10), (10, 10), (5, 9), (6, 9), (7, 10), (8, 10)], WHITE)   # the label, stuck on crooked
    i.pts([(6, 8), (8, 9)], BLACK)
    i.pts([(4, 12), (5, 13)], JAM_L)             # a glint


@icon("crystal")
def _(i):
    # a white glow crystal (the Colour Brush dyes it once placed): a cut gem with a glint
    CRY = (236, 240, 250); CRY_D = (178, 190, 214); CRY_L = (255, 255, 255)
    for y in range(2, 14):
        w = min(y - 1, 14 - y, 5)
        i.rect(8 - w, y, 7 + w, y, CRY)
    for y in range(2, 14):
        w = min(y - 1, 14 - y, 5)
        i.rect(8, y, 7 + w, y, CRY_D)
    i.line(8, 2, 8, 13, CRY_L)
    i.pts([(5, 6), (6, 5), (5, 7)], CRY_L)


def main() -> int:
    from PIL import ImageDraw
    os.makedirs(OUT, exist_ok=True)
    ids = list(ICONS.keys())
    rows = (len(ids) + COLS - 1) // COLS
    sheet = Image.new("RGBA", (COLS * N, rows * N), (0, 0, 0, 0))
    for k, name in enumerate(ids):
        i = Icon()
        ICONS[name](i)
        sheet.alpha_composite(i.image(), ((k % COLS) * N, (k // COLS) * N))
    sheet.save(os.path.join(OUT, "icons.png"))
    with open(os.path.join(ROOT, "scripts", "ui", "icon_sheet.gd"), "w") as f:
        f.write("class_name IconSheet\n")
        f.write("## Generated by tools/make_icons.py: which icon is in which cell of\n")
        f.write("## res://assets/icons/icons.png (left to right, top to bottom).\n\n")
        f.write("const CELL := %d\n" % N)
        f.write("const COLS := %d\n" % COLS)
        f.write("const IDS := [%s]\n" % ", ".join('"%s"' % n for n in ids))
    # a labelled guide, 6x
    s = 6
    guide = Image.new("RGBA", (COLS * (N * s + 12) + 12, rows * (N * s + 28) + 12), (36, 28, 22, 255))
    d = ImageDraw.Draw(guide)
    for k, name in enumerate(ids):
        x = 12 + (k % COLS) * (N * s + 12)
        y = 12 + (k // COLS) * (N * s + 28)
        cell = sheet.crop(((k % COLS) * N, (k // COLS) * N, (k % COLS + 1) * N, (k // COLS + 1) * N))
        guide.alpha_composite(cell.resize((N * s, N * s), Image.NEAREST), (x, y))
        d.rectangle((x - 1, y - 1, x + N * s, y + N * s), outline=(90, 80, 70, 255))
        d.text((x, y + N * s + 4), "%d %s" % (k, name), fill=(240, 228, 200, 255))
    guide.save(os.path.join(ROOT, "docs", "icon_sheet_layout.png"))
    print("wrote %d icons into assets/icons/icons.png (+ scripts/ui/icon_sheet.gd, docs/icon_sheet_layout.png)" % len(ids))
    return 0


if __name__ == "__main__":
    sys.exit(main())
