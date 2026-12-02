#!/usr/bin/env python3
"""Draws the menu skin: pixel-art pieces the UI theme (scripts/ui/ui_kit.gd)
builds every menu, dialog and the Esc menu from. Each is drawn at one "art
pixel" = SCALE screen pixels, so edges stay chunky at any size.

    assets/ui/panel_frame.png    the big wood panel: plank border, brass corner brackets
                                 (9-slice, PANEL_EDGE px each side; the middle tiles)
    assets/ui/btn_normal.png     buttons: normal / hover / selected (pressed) / disabled
    assets/ui/btn_hover.png      (9-slice, BTN_EDGE px; "selected" has a glow outside
    assets/ui/btn_selected.png    the frame, GLOW px wide, drawn past the button's edge)
    assets/ui/btn_disabled.png
    assets/ui/btn_gold*.png      the big gold "go" button: normal / hover / pressed
    assets/ui/chip.png           the dark tag a settings row is labelled with
    assets/ui/plaque.png         the title plate at the top of a page
    assets/ui/pennant.png        a red cheese banner hung beside the title
    assets/ui/divider.png        a brass rule with diamond ends (9-slice, horizontal)
    assets/ui/slider_track.png   slider groove, its filled part, and the cheese knob
    assets/ui/slider_fill.png
    assets/ui/slider_knob.png
    assets/ui/check_on.png       tick boxes
    assets/ui/check_off.png
    assets/ui/arrow_down.png     the little arrow on drop-down lists
    assets/ui/field.png          text boxes (9-slice)
    assets/ui/hud_plate.png      in-game: the plate behind the score bar and corner panels
    assets/ui/slot.png           in-game: a hotbar slot, and the selected one (with glow)
    assets/ui/slot_on.png
    assets/ui/keycap.png         in-game: a key, for the key hints
    assets/ui/focus.png          the controller / keyboard focus: corner brackets around a control
    assets/ui/hud_tab.png        in-game: the raised tab the stamina bar sits on
    assets/ui/portrait_ring.png  in-game: the round frame around your class portrait
    assets/icons/<id>.png        a few extra 16x16 icons for the setup rows (dice, map...)

Paint over any of them to restyle the menus: keep each file's size and the
border widths (the 9-slice margins in ui_kit.gd). Rerunning this redraws them.

    python3 tools/make_ui.py
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons  # noqa: E402  (the 16x16 icon helper and palette)

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
UI = os.path.join(ROOT, "assets", "ui")
ICONS = os.path.join(ROOT, "assets", "icons")
SCALE = 2

OUT = (24, 15, 9)
WOOD_DD = (40, 25, 15)
WOOD_D = (58, 37, 22)
WOOD = (82, 53, 31)
WOOD_L = (110, 72, 42)
WOOD_HL = (138, 94, 56)
PLANK_A = (62, 39, 23)
PLANK_B = (69, 44, 26)
SEAM = (46, 29, 17)
BRASS_D = (138, 88, 30)
BRASS = (204, 146, 50)
BRASS_L = (246, 200, 92)
BRASS_HL = (255, 234, 158)
GOLD_D = (172, 104, 24)
GOLD = (232, 166, 44)
GOLD_L = (255, 206, 92)
GOLD_HL = (255, 234, 150)
RED_D = (118, 24, 22)
RED = (174, 40, 34)
RED_L = (214, 64, 50)
CHEESE = (250, 198, 62)
CHEESE_D = (206, 146, 38)
GREY = (96, 84, 74)
GREY_D = (66, 58, 52)


class Art:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    def put(self, x, y, c, a=255):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), tuple(c[:3]) + (a,))

    def rect(self, x0, y0, x1, y1, c, a=255):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c, a)

    def frame(self, x0, y0, x1, y1, c, a=255):
        self.rect(x0, y0, x1, y0, c, a)
        self.rect(x0, y1, x1, y1, c, a)
        self.rect(x0, y0, x0, y1, c, a)
        self.rect(x1, y0, x1, y1, c, a)

    def save(self, name, folder=UI, scale=SCALE):
        out = self.img.resize((self.w * scale, self.h * scale), Image.NEAREST)
        out.save(os.path.join(folder, name))


def grain(x, y):
    """A cheap, repeatable wood-grain wobble (0..1) for pixel (x, y)."""
    h = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    return (h & 0xFF) / 255.0


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


# ---------------------------------------------------------------- the big panel

PANEL_ART = 88
PANEL_EDGE_ART = 20      # x SCALE = the 9-slice margin in ui_kit.gd (PANEL_EDGE)
TILE = 48                # the middle tiles every 48 art px (plank rows of 8, long planks)


def planks(a, x, y):
    """The panel's inside: horizontal planks, staggered seams, a little grain."""
    lx = (x - PANEL_EDGE_ART) % TILE
    ly = (y - PANEL_EDGE_ART) % TILE
    row = ly // 8
    if ly % 8 == 7:
        return SEAM
    if (lx + row * 19) % TILE == 0:
        return SEAM
    base = PLANK_A if row % 2 == 0 else PLANK_B
    g = grain(lx // 3, ly)             # (grain runs along the plank)
    k = 0.95 + 0.08 * g
    if ly % 8 == 0:
        k += 0.08          # a lit top edge on each plank
    return shade(base, k)


def bracket(a, flip_x, flip_y):
    """A brass L-shaped corner bracket with rivets, in one corner."""
    n = PANEL_ART

    def P(x, y, c):
        a.put(n - 1 - x if flip_x else x, n - 1 - y if flip_y else y, c)

    arm, th = 18, 5
    for y in range(arm):
        for x in range(arm):
            if x < th or y < th:
                edge = x == 0 or y == 0 or x == arm - 1 or y == arm - 1 or (x == th - 1 and y >= th) or (y == th - 1 and x >= th)
                if edge:
                    P(x, y, OUT)
                elif x == 1 or y == 1:
                    P(x, y, BRASS_L)
                elif x == th - 2 or y == th - 2:
                    P(x, y, BRASS_D)
                else:
                    P(x, y, BRASS)
    for rx, ry in ((2, 2), (2, 13), (13, 2)):
        P(rx, ry, BRASS_HL)
        P(rx + 1, ry, BRASS_L)
        P(rx, ry + 1, BRASS_D)


def panel():
    n = PANEL_ART
    a = Art(n, n)
    for y in range(n):
        for x in range(n):
            d = min(x, y, n - 1 - x, n - 1 - y)
            if d == 0:
                a.put(x, y, OUT)
            elif d <= 6:
                # the plank border: lighter wood, lit on the outside, dark inside
                g = grain(x % TILE, y % TILE)
                c = shade(WOOD_L, 0.9 + 0.15 * g)
                if d == 1:
                    c = WOOD_HL
                elif d == 6:
                    c = WOOD_D
                a.put(x, y, c)
            elif d == 7:
                a.put(x, y, OUT)
            else:
                # a plain dark interior behind the text and buttons (the wood
                # stays in the frame), with a soft shadow under the border
                c = (42, 29, 19)
                if d == 8:
                    c = (24, 16, 10)
                elif d <= 11:
                    c = shade(c, 0.78 + 0.07 * (d - 8))
                a.put(x, y, c)
    for fx in (False, True):
        for fy in (False, True):
            bracket(a, fx, fy)
    a.save("panel_frame.png")


# ---------------------------------------------------------------- buttons

BTN_W, BTN_H, BTN_EDGE_ART = 24, 18, 6
GLOW = 3                 # art px of glow around a selected button


def button(name, body, top, bottom, border, border_in=None, glow=None, thick=1):
    g = GLOW if glow else 0
    w, h = BTN_W + 2 * g, BTN_H + 2 * g
    a = Art(w, h)
    if glow:
        for i in range(g):
            alpha = int(110 * (i + 1) / g)
            a.frame(i, i, w - 1 - i, h - 1 - i, glow, alpha)
    x0, y0, x1, y1 = g, g, w - 1 - g, h - 1 - g
    a.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, body)
    # vertical shading on the body
    for y in range(y0 + 1, y1):
        t = (y - y0) / max(1, (y1 - y0))
        a.rect(x0 + 1, y, x1 - 1, y, shade(body, 1.08 - 0.22 * t))
    a.rect(x0 + 1, y0 + 1, x1 - 1, y0 + thick, top)
    a.rect(x0 + 1, y1 - thick, x1 - 1, y1 - 1, bottom)
    for i in range(thick):
        a.frame(x0 + 1 + i, y0 + 1 + i, x1 - 1 - i, y1 - 1 - i, border)
    if border_in:
        a.frame(x0 + 1 + thick, y0 + 1 + thick, x1 - 1 - thick, y1 - 1 - thick, border_in)
    a.frame(x0, y0, x1, y1, OUT)
    # rounded corners: knock the outline's corner pixels out
    for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        a.put(cx, cy, (0, 0, 0), 0)
    a.save(name)


def buttons():
    button("btn_normal.png", WOOD, WOOD_HL, WOOD_DD, BRASS_D)
    button("btn_hover.png", WOOD_L, (160, 112, 68), WOOD_D, BRASS)
    button("btn_selected.png", (92, 58, 30), (120, 80, 44), WOOD_DD, BRASS_L, border_in=BRASS_D, glow=GOLD_L, thick=1)
    button("btn_disabled.png", GREY_D, GREY, (44, 38, 34), (90, 78, 66))
    button("btn_gold.png", GOLD, GOLD_HL, GOLD_D, (110, 62, 16), border_in=GOLD_L)
    button("btn_gold_hover.png", GOLD_L, (255, 246, 196), GOLD, (120, 70, 18), border_in=GOLD_HL, glow=GOLD_L)
    button("btn_gold_pressed.png", GOLD_D, GOLD, (130, 74, 14), (100, 56, 14), border_in=GOLD)
    button("chip.png", (54, 34, 20), (80, 52, 30), (34, 21, 12), (112, 76, 34))


# ---------------------------------------------------------------- title plate, pennant, divider

def plaque():
    w, h = 40, 22
    a = Art(w, h)
    a.rect(1, 1, w - 2, h - 2, (46, 29, 17))
    for y in range(3, h - 3):
        for x in range(3, w - 3):
            a.put(x, y, shade((52, 33, 19), 0.9 + 0.15 * grain(x % 16, y)))
    a.frame(0, 0, w - 1, h - 1, OUT)
    a.frame(1, 1, w - 2, h - 2, BRASS_L)
    a.frame(2, 2, w - 3, h - 3, BRASS)
    a.frame(3, 3, w - 4, h - 4, BRASS_D)
    a.frame(4, 4, w - 5, h - 5, OUT)
    for x, y in ((6, 6), (w - 7, 6), (6, h - 7), (w - 7, h - 7)):
        a.put(x, y, BRASS_HL)
        a.put(x + 1, y, BRASS)
        a.put(x, y + 1, BRASS_D)
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        a.put(x, y, (0, 0, 0), 0)
    a.save("plaque.png")


def pennant():
    w, h = 18, 26
    a = Art(w, h)
    a.rect(0, 0, w - 1, 2, BRASS)                # the rod
    a.rect(0, 0, w - 1, 0, BRASS_L)
    a.rect(0, 2, w - 1, 2, BRASS_D)
    a.put(0, 1, BRASS_HL)
    a.put(w - 1, 1, BRASS_HL)
    for y in range(3, h):
        for x in range(2, w - 2):
            # the cloth, with a V cut out of the bottom
            notch = y - (h - 6)
            mid = (w - 1) / 2.0
            if notch > 0 and abs(x - mid) < notch * 1.4:
                continue
            c = RED
            if x == 2 or x == w - 3:
                c = BRASS
            elif x == 3:
                c = RED_L
            elif x == w - 4:
                c = RED_D
            a.put(x, y, c)
    # a wedge of cheese on it
    for y in range(9, 15):
        for x in range(5, 13):
            if x - 5 >= (14 - y) - 1:
                a.put(x, y, CHEESE if y > 9 else (255, 230, 120))
    a.rect(5, 14, 12, 15, CHEESE_D)
    for x, y in ((8, 12), (10, 11), (11, 13)):
        a.put(x, y, CHEESE_D)
    # outline what's drawn
    src = a.img.copy()
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < w and 0 <= y + dy < h and src.getpixel((x + dx, y + dy))[3] > 0
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                a.put(x, y, OUT)
    a.save("pennant.png")


def divider():
    w, h = 24, 7
    a = Art(w, h)
    a.rect(4, 3, w - 5, 3, BRASS)
    a.rect(4, 2, w - 5, 2, BRASS_D)
    a.rect(4, 4, w - 5, 4, (70, 46, 20))
    for cx in (3, w - 4):
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                if abs(dx) + abs(dy) <= 3:
                    c = BRASS_L if abs(dx) + abs(dy) <= 1 else (BRASS if abs(dx) + abs(dy) == 2 else OUT)
                    a.put(cx + dx, 3 + dy, c)
    a.save("divider.png")


# ---------------------------------------------------------------- slider, checks, arrow, field

def slider():
    w, h = 12, 7
    t = Art(w, h)
    t.rect(1, 1, w - 2, h - 2, (30, 19, 11))
    t.rect(1, 1, w - 2, 1, (18, 11, 6))
    t.frame(0, 0, w - 1, h - 1, BRASS_D)
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        t.put(x, y, (0, 0, 0), 0)
    t.save("slider_track.png")
    f = Art(w, h)
    f.rect(1, 1, w - 2, h - 2, GOLD)
    f.rect(1, 1, w - 2, 1, GOLD_HL)
    f.rect(1, 2, w - 2, 2, GOLD_L)
    f.rect(1, h - 2, w - 2, h - 2, GOLD_D)
    f.frame(0, 0, w - 1, h - 1, (110, 62, 16))
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        f.put(x, y, (0, 0, 0), 0)
    f.save("slider_fill.png")
    # the knob: a chunky wedge of cheese
    k = Art(12, 12)
    for y in range(1, 11):
        for x in range(1, 11):
            if y >= 4 or x >= 11 - y * 2:
                k.put(x, y, CHEESE)
    k.rect(1, 4, 10, 4, (255, 232, 130))
    k.rect(1, 9, 10, 10, CHEESE_D)
    k.rect(10, 4, 10, 10, CHEESE_D)
    for x, y in ((3, 6), (6, 7), (8, 5), (4, 8)):
        k.put(x, y, CHEESE_D)
    src = k.img.copy()
    for y in range(12):
        for x in range(12):
            if src.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < 12 and 0 <= y + dy < 12 and src.getpixel((x + dx, y + dy))[3] > 0
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                k.put(x, y, OUT)
    k.save("slider_knob.png")


def checks():
    for name, on in (("check_off.png", False), ("check_on.png", True)):
        a = Art(10, 10)
        a.rect(1, 1, 8, 8, (30, 19, 11))
        a.frame(0, 0, 9, 9, OUT)
        a.frame(1, 1, 8, 8, BRASS_D if not on else BRASS)
        if on:
            for x, y in ((2, 5), (3, 6), (4, 7), (5, 6), (6, 5), (7, 4), (7, 3), (3, 5), (4, 6), (5, 5), (6, 4)):
                a.put(x, y, GOLD_L)
        a.save(name)


def arrow():
    a = Art(8, 6)
    for y in range(4):
        a.rect(y + 1, y + 1, 6 - y, y + 1, BRASS_L if y == 0 else BRASS)
    src = a.img.copy()
    for y in range(6):
        for x in range(8):
            if src.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < 8 and 0 <= y + dy < 6 and src.getpixel((x + dx, y + dy))[3] > 0
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                a.put(x, y, OUT)
    a.save("arrow_down.png")


def field():
    w, h = 12, 10
    a = Art(w, h)
    a.rect(1, 1, w - 2, h - 2, (32, 20, 12))
    a.rect(2, 2, w - 3, 2, (20, 12, 7))
    a.frame(0, 0, w - 1, h - 1, OUT)
    a.frame(1, 1, w - 2, h - 2, BRASS_D)
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        a.put(x, y, (0, 0, 0), 0)
    a.save("field.png")


# ---------------------------------------------------------------- in-game HUD

def rounded(a, x0, y0, x1, y1, c, alpha=255):
    a.rect(x0, y0, x1, y1, c, alpha)
    for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        a.put(cx, cy, (0, 0, 0), 0)


def hud_plate():
    """The dark plate behind the score bar and the corner panels (6 art px frame)."""
    w, h = 20, 16
    a = Art(w, h)
    rounded(a, 0, 0, w - 1, h - 1, OUT, 235)
    rounded(a, 1, 1, w - 2, h - 2, (92, 66, 34), 235)
    a.rect(2, 2, w - 3, h - 3, (30, 23, 19), 225)
    a.rect(2, 2, w - 3, 2, (48, 37, 30), 225)
    a.save("hud_plate.png")


def slots():
    """Hotbar slots: a dark box, and a gold-framed glowing one for the selected slot."""
    w, h = 16, 16
    a = Art(w, h)
    rounded(a, 0, 0, w - 1, h - 1, OUT, 235)
    rounded(a, 1, 1, w - 2, h - 2, (78, 58, 36), 235)
    a.rect(2, 2, w - 3, h - 3, (36, 28, 23), 225)
    a.rect(2, 2, w - 3, 3, (54, 42, 34), 225)
    a.save("slot.png")
    g = GLOW
    b = Art(w + 2 * g, h + 2 * g)
    for i in range(g):
        b.frame(i, i, w + 2 * g - 1 - i, h + 2 * g - 1 - i, GOLD_L, int(110 * (i + 1) / g))
    rounded(b, g, g, g + w - 1, g + h - 1, OUT)
    rounded(b, g + 1, g + 1, g + w - 2, g + h - 2, GOLD_L)
    b.frame(g + 2, g + 2, g + w - 3, g + h - 3, GOLD)
    b.rect(g + 3, g + 3, g + w - 4, g + h - 4, (58, 42, 26), 235)
    b.rect(g + 3, g + 3, g + w - 4, g + 4, (84, 62, 36), 235)
    b.save("slot_on.png")


def focus():
    """Where a controller or keyboard's focus is: cream corner brackets
    around the control, drawn just outside it (4 art px each side)."""
    n = 16
    a = Art(n, n)
    arm = 5
    CREAM = (255, 246, 214)
    for i in range(arm):
        for (x, y) in ((i, 0), (0, i), (n - 1 - i, 0), (n - 1, i), (i, n - 1), (0, n - 1 - i), (n - 1 - i, n - 1), (n - 1, n - 1 - i)):
            a.put(x, y, CREAM)
        for (x, y) in ((i, 1), (1, i), (n - 1 - i, 1), (n - 2, i), (i, n - 2), (1, n - 1 - i), (n - 1 - i, n - 2), (n - 2, n - 1 - i)):
            a.put(x, y, OUT, 200)
    a.save("focus.png")


def keycap():
    """A key on the keyboard, for the key hints (4 art px frame)."""
    w, h = 10, 10
    a = Art(w, h)
    rounded(a, 0, 0, w - 1, h - 1, OUT)
    a.rect(1, 1, w - 2, h - 2, (214, 206, 190))
    a.rect(1, h - 3, w - 2, h - 2, (150, 140, 124))
    a.rect(1, 1, w - 2, 1, (244, 240, 230))
    a.save("keycap.png")


def hud_tab():
    """The raised tab the stamina bar sits on, on top of the bottom bar
    (12 art px slanted sides; the bottom edge is open, to join the bar)."""
    w, h = 36, 10
    a = Art(w, h)
    for y in range(h):
        inset = max(0, 5 - y)          # slanted sides
        for x in range(inset, w - inset):
            edge = x == inset or x == w - 1 - inset or y == 0
            trim = (x == inset + 1 or x == w - 2 - inset or y == 1) and not edge
            if edge:
                a.put(x, y, OUT, 240)
            elif trim:
                a.put(x, y, (92, 66, 34), 240)
            else:
                a.put(x, y, (30, 23, 19), 230)
    a.save("hud_tab.png")


def portrait_ring():
    """The round brass frame around your class portrait."""
    n = 30
    a = Art(n, n)
    c = (n - 1) / 2.0
    for y in range(n):
        for x in range(n):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            if d <= c - 3.5:
                a.put(x, y, (40, 30, 24), 235)
            elif d <= c - 2.2:
                a.put(x, y, BRASS_D)
            elif d <= c - 1.0:
                a.put(x, y, BRASS if y > c else BRASS_L)
            elif d <= c + 0.2:
                a.put(x, y, OUT)
    a.save("portrait_ring.png")


# ---------------------------------------------------------------- row icons

C = make_icons
EXTRA = {}


def extra(name):
    def wrap(fn):
        EXTRA[name] = fn
        return fn
    return wrap


@extra("dice")
def _(i):
    i.rect(2, 2, 13, 13, C.WHITE)
    i.rect(2, 12, 13, 13, C.STONE_L)
    i.rect(12, 2, 13, 13, C.STONE_L)
    for x, y in ((4, 4), (7, 7), (10, 10), (10, 4), (4, 10)):
        i.rect(x, y, x + 1, y + 1, C.RED)


@extra("map")
def _(i):
    i.rect(1, 3, 14, 12, (222, 196, 140))
    i.rect(5, 3, 5, 12, (196, 168, 112))
    i.rect(10, 3, 10, 12, (196, 168, 112))
    i.line(2, 10, 6, 6, C.RED)
    i.line(6, 6, 9, 9, C.RED)
    i.line(9, 9, 13, 5, C.RED)
    i.rect(12, 4, 13, 5, C.RED_D)


@extra("star")
def _(i):
    pts = [(7, 1), (8, 1)]
    for y in range(2, 6):
        pts += [(x, y) for x in range(7 - (y - 1) // 2, 9 + (y - 1) // 2)]
    for y in range(6, 9):
        pts += [(x, y) for x in range(1 + (y - 6), 15 - (y - 6))]
    for y in range(9, 14):
        pts += [(x, y) for x in range(3 + (y - 9) // 2, 7)] + [(x, y) for x in range(9, 13 - (y - 9) // 2)]
    pts += [(7, 9), (8, 9), (7, 10), (8, 10)]
    i.pts(pts, C.YEL)
    i.pts([(7, 3), (6, 5), (5, 7)], (255, 236, 150))
    i.pts([(x, 8) for x in range(4, 12)], C.YEL_D)


@extra("team")
def _(i):
    for cx, c, d in ((5, C.BLUE, C.BLUE_D), (11, C.REDT, C.RED_D)):
        i.disc(cx, 6, 3.2, c)
        i.rect(cx - 3, 10, cx + 2, 14, c)
        i.rect(cx - 3, 13, cx + 2, 14, d)
        i.put(cx - 1, 5, C.WHITE)


@extra("bot")
def _(i):
    i.rect(7, 1, 8, 2, C.STONE_L)
    i.rect(2, 3, 13, 12, C.BLUE_L)
    i.rect(2, 11, 13, 12, C.BLUE)
    i.rect(4, 5, 6, 7, C.WHITE)
    i.rect(9, 5, 11, 7, C.WHITE)
    i.put(5, 6, C.BLUE_D)
    i.put(10, 6, C.BLUE_D)
    i.rect(5, 9, 10, 9, C.BLUE_D)
    i.rect(0, 6, 1, 8, C.STONE)
    i.rect(14, 6, 15, 8, C.STONE)


@extra("pad")
def _(i):
    i.rect(1, 5, 14, 11, C.STONE)
    i.rect(1, 10, 4, 13, C.STONE)
    i.rect(11, 10, 14, 13, C.STONE)
    i.rect(1, 5, 14, 5, C.STONE_L)
    i.rect(3, 7, 5, 7, C.BLACK)
    i.rect(4, 6, 4, 8, C.BLACK)
    i.put(10, 7, C.RED)
    i.put(12, 7, C.GREEN)
    i.put(11, 6, C.YEL)
    i.put(11, 8, C.BLUE)


@extra("pickaxe")
def _(i):
    i.line(3, 13, 11, 5, C.WOOD)
    i.line(4, 13, 12, 5, C.WOOD_D)
    for x, y in ((6, 2), (7, 2), (8, 2), (9, 3), (10, 3), (11, 4), (12, 5), (12, 6), (13, 7), (13, 8), (13, 9)):
        i.put(x, y, C.STEEL)
    i.pts([(5, 3), (4, 4), (11, 5), (12, 7)], C.STEEL_L)
    i.pts([(10, 4), (11, 6)], C.STEEL_D)


@extra("helmet")
def _(i):
    i.disc(8, 9, 6.2, C.YEL)
    i.rect(0, 9, 15, 15, (0, 0, 0))
    for y in range(9, 16):
        for x in range(16):
            i.px[y][x] = None
    i.rect(1, 9, 14, 10, C.YEL_D)
    i.rect(6, 4, 9, 7, C.WHITE)
    i.rect(7, 5, 8, 6, (255, 246, 190))


@extra("home")
def _(i):
    for y in range(1, 7):
        i.rect(7 - y, y, 8 + y, y, C.RED if y < 6 else C.RED_D)
    i.rect(2, 7, 13, 14, (222, 196, 140))
    i.rect(2, 13, 13, 14, (180, 150, 100))
    i.rect(6, 9, 9, 14, C.WOOD)
    i.put(8, 12, C.YEL)
    i.rect(10, 8, 12, 10, C.BLUE_L)
    i.rect(11, 0, 12, 3, C.STONE)


@extra("shroombag")
def _(i):
    # a cloth sack, tied at the top, with a red mushroom cap peeking out
    i.rect(3, 7, 12, 14, (176, 140, 92))
    i.rect(2, 9, 13, 13, (176, 140, 92))
    i.rect(3, 13, 12, 14, (140, 108, 68))
    i.rect(5, 6, 10, 6, C.WOOD_D)
    i.disc(8, 4.2, 3.4, C.RED)
    i.rect(4, 4, 12, 5, C.RED)
    i.pts([(6, 3), (9, 2), (10, 4)], C.WHITE)
    i.pts([(5, 10), (9, 11)], (200, 166, 116))


@extra("raid")
def _(i):
    # a red alarm light, flashing
    i.rect(4, 12, 11, 14, C.STONE_D)
    i.rect(3, 13, 12, 14, C.STONE)
    i.disc(7.5, 10, 4.2, C.RED)
    i.rect(3, 10, 12, 12, C.RED)
    i.rect(5, 7, 6, 9, C.REDT)
    i.put(5, 6, C.WHITE)
    for x, y in ((1, 3), (2, 4), (13, 4), (14, 3), (7, 1), (8, 1), (0, 8), (15, 8)):
        i.put(x, y, C.YEL)


@extra("drop")
def _(i):
    # a cheese with an arrow down
    for y in range(2, 9):
        for x in range(1, 11):
            if y >= 4 or x >= 10 - (y - 2) * 3:
                i.put(x, y, C.YEL)
    i.rect(1, 8, 10, 8, C.YEL_D)
    i.pts([(3, 5), (6, 6), (8, 4)], C.YEL_D)
    i.rect(11, 6, 13, 11, C.RED)
    i.rect(10, 11, 14, 11, C.RED)
    i.rect(11, 12, 13, 12, C.RED)
    i.put(12, 13, C.RED)


@extra("camera")
def _(i):
    i.rect(1, 5, 14, 13, C.STONE_D)
    i.rect(1, 5, 14, 6, C.STONE)
    i.rect(4, 3, 7, 4, C.STONE)
    i.disc(8, 9.5, 3.4, C.BLACK)
    i.disc(8, 9.5, 2.2, C.BLUE_L)
    i.put(7, 8, C.WHITE)
    i.rect(12, 7, 13, 7, C.YEL)


@extra("menu")
def _(i):
    for y in (4, 8, 12):
        i.rect(2, y, 13, y + 1, C.WHITE)


def icons():
    for name, fn in EXTRA.items():
        i = make_icons.Icon()
        fn(i)
        i.image().save(os.path.join(ICONS, name + ".png"))


def main() -> int:
    os.makedirs(UI, exist_ok=True)
    panel()
    buttons()
    plaque()
    pennant()
    divider()
    slider()
    checks()
    arrow()
    field()
    hud_plate()
    slots()
    keycap()
    focus()
    hud_tab()
    portrait_ring()
    icons()
    print("wrote the menu skin to assets/ui/ and %d row icons to assets/icons/" % len(EXTRA))
    return 0


if __name__ == "__main__":
    sys.exit(main())
