#!/usr/bin/env python3
"""Paper-puppet rat sheets (experimental papercraft branch).

Draws every class as an articulated paper cut-out - tail, legs, arms, body,
a big round head with round pink ears, overalls and a bandana, class gear - posed per animation
frame, then finishes each frame as layered paper: every piece drops a soft shadow on
the one beneath and has a darker cut rim of its own colour; the figure
gets a crisp thin edge and a sliver of card thickness. Output is the layout RatSprite reads (tools/rat_sheets.py):
144x144 cells, one row per animation, side / front / back sheets per class.

Team colour: clothing is painted MAGENTA; the game swaps that hue for the
team's (Blue or Red), so one drawing serves both teams.

Everything is drawn at 2x and scaled down, so lines come out smooth.

    python3 tools/paper_rats.py              # all classes
    python3 tools/paper_rats.py digger       # one class
"""
import math
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RATS = os.path.join(ROOT, "assets", "rats")
CELL = 144
S = 2                     # supersampling
C = CELL * S
COLS = 4
ANIMS = ["idle", "run", "jump", "dig", "attack", "hurt", "build", "use", "down"]
FRAMES = {"idle": 2, "run": 4, "jump": 3, "dig": 3, "attack": 2, "hurt": 2, "build": 3, "use": 3, "down": 4}
SIDE_ONLY = {"dig", "attack", "build", "use"}   # front / back sheets leave these empty (the side view shows)

INK = (52, 36, 34, 255)
FUR = (158, 134, 116, 255)       # warm taupe felt
FUR_D = (124, 102, 88, 255)
FUR_L = (236, 224, 206, 255)     # the cream muzzle
BELLY = (226, 212, 192, 255)
BOOT = (112, 74, 46, 255)
BOOT_D = (80, 52, 32, 255)
BRASS = (222, 170, 64, 255)
PINK = (238, 150, 160, 255)
PINK_D = (206, 112, 128, 255)
NOSE = (214, 72, 92, 255)
TEAM = (196, 58, 186, 255)        # magenta: swapped for Blue / Red in the game
TEAM_D = (150, 40, 142, 255)
TEAM_L = (236, 104, 222, 255)    # the bandana: a lighter shade of the team colour
WOOD = (176, 120, 66, 255)
WOOD_D = (128, 84, 44, 255)
STEEL = (170, 176, 186, 255)
STEEL_D = (110, 116, 128, 255)
YELLOW = (246, 196, 52, 255)
YELLOW_D = (206, 150, 34, 255)
ORANGE = (240, 140, 40, 255)
ORANGE_D = (196, 100, 26, 255)
LEATHER = (130, 86, 52, 255)
LEATHER_D = (92, 58, 34, 255)
GLASS = (150, 210, 236, 255)
DARK_GLASS = (60, 70, 90, 255)
RED = (214, 52, 44, 255)
RED_D = (156, 32, 28, 255)
KHAKI = (176, 160, 104, 255)
KHAKI_D = (132, 118, 72, 255)
CREAM = (252, 250, 244, 255)
STITCH = (222, 210, 190, 255)
WHITE = (255, 255, 255, 255)
BLACK = (24, 20, 22, 255)
LW = 4                     # edge line width at 2x


def ellipse_pts(cx, cy, rx, ry, ang=0.0, n=40):
    ca, sa = math.cos(ang), math.sin(ang)
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = rx * math.cos(t), ry * math.sin(t)
        out.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return out


def rot(pts, cx, cy, ang):
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + (x - cx) * ca - (y - cy) * sa, cy + (x - cx) * sa + (y - cy) * ca) for x, y in pts]


class Pen:
    def __init__(self):
        self.img = Image.new("RGBA", (C, C), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def shape(self, pts, fill, line=True):
        # layered paper: every piece drops a soft shadow on what's under it,
        # and its cut edge reads as a darker rim of its own colour (no black ink)
        if line:
            sh = Image.new("RGBA", (C, C), (0, 0, 0, 0))
            ImageDraw.Draw(sh).polygon([(x + 3, y + 4) for x, y in pts], fill=(40, 24, 20, 70))
            self.img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2.2)))
        self.d.polygon(pts, fill=fill)
        if line:
            rim = tuple(int(c * 0.62) for c in fill[:3]) + (255,)
            self.d.line(pts + [pts[0]], fill=rim, width=LW, joint="curve")

    def blob(self, cx, cy, rx, ry, fill, ang=0.0, line=True):
        self.shape(ellipse_pts(cx, cy, rx, ry, ang), fill, line)

    def limb(self, x0, y0, length, width, ang, fill, end=None, end_r=0):
        """A rounded paper strip from (x0,y0) pointing along `ang` (0 = down)."""
        dx, dy = -math.sin(ang) * length, math.cos(ang) * length
        x1, y1 = x0 + dx, y0 + dy
        nx, ny = math.cos(ang) * width / 2, math.sin(ang) * width / 2
        pts = [(x0 - nx, y0 - ny), (x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny)]
        self.shape(pts, fill)
        self.blob(x0, y0, width / 2, width / 2, fill)
        if end:
            self.blob(x1, y1, end_r, end_r * 0.85, end)
        return x1, y1

    def line(self, pts, fill=INK, w=LW):
        self.d.line(pts, fill=fill, width=w, joint="curve")

    def dot(self, x, y, r, fill):
        self.d.ellipse((x - r, y - r, x + r, y + r), fill=fill)


# ---------------------------------------------------------------- poses

def pose(anim, f):
    """Angles (radians) and offsets for one frame. 0 = limb straight down."""
    p = dict(bob=0, tilt=0.0, lf=0.0, lb=0.0, af=0.0, ab=0.0, head=0.0, tail=0.0, tool=0.0, squash=1.0, eyes="open", mouth="smile", roll=0.0)
    if anim == "idle":
        p.update(bob=(0 if f == 0 else 4), tail=(0.1 if f == 0 else -0.1), af=0.15, ab=-0.1)
    elif anim == "run":
        sw = [0.65, 0.0, -0.65, 0.0][f]
        p.update(bob=[0, -8, 0, -8][f], tilt=0.12, lf=sw, lb=-sw, af=-sw * 0.9, ab=sw * 0.9, tail=0.25 * (1 if f % 2 else -1), mouth="grin")
    elif anim == "jump":
        p.update(bob=[-4, -14, -6][f], lf=[-0.5, -0.9, -0.3][f], lb=[0.6, 0.9, 0.4][f], af=[-2.2, -2.6, -1.6][f], ab=[-1.8, -2.4, -1.2][f],
                 squash=[0.9, 1.08, 1.0][f], tail=-0.4, mouth="open")
    elif anim == "dig":
        p.update(tool=[-1.0, -0.4, 0.0][f], af=[-2.8, -1.7, -0.7][f], ab=[-2.4, -1.5, -0.6][f], tilt=[-0.06, 0.04, 0.14][f], bob=[0, 0, 3][f])
    elif anim == "attack":
        p.update(tool=[-0.6, 0.0][f], af=[-2.8, -1.1][f], ab=[-2.2, -0.9][f], tilt=[-0.08, 0.16][f], lf=[0.2, 0.5][f], lb=[-0.2, -0.4][f], mouth="open")
    elif anim == "hurt":
        p.update(tilt=[-0.25, -0.35][f], bob=[0, -3][f], af=[-1.2, -1.6][f], ab=[-1.0, -1.4][f], eyes="shut", mouth="o", lf=0.3, lb=-0.3)
    elif anim == "build":
        p.update(tool=[-1.6, -0.6, -1.2][f], af=[-1.8, -0.7, -1.4][f], ab=[0.3, 0.2, 0.3][f], bob=[0, 2, 0][f], tilt=0.05)
    elif anim == "use":
        p.update(af=[-1.0, -1.6, -1.2][f], ab=[-0.8, -1.4, -1.0][f], bob=[0, -3, 0][f], mouth="grin")
    elif anim == "down":
        p.update(roll=[0.35, 0.75, 1.15, 1.45][f], eyes="shut", mouth="o", af=-0.8, ab=-0.6, lf=-0.5, lb=0.3, tail=0.6)
    return p


# ---------------------------------------------------------------- gear

def tool_for(cls):
    return {"digger": "pickaxe", "scout": "spyglass", "builder": "wrench", "saboteur": "dynamite"}[cls]


def draw_tool(pen, kind, x, y, ang):
    """The class tool held at (x, y), pointing along ang (0 = down)."""
    if kind == "pickaxe":
        hx, hy = x - math.sin(ang) * 70, y + math.cos(ang) * 70
        pen.limb(x + math.sin(ang) * 18, y - math.cos(ang) * 18, 88, 11, ang, WOOD)
        head = [(hx - 40, hy - 6), (hx - 10, hy - 18), (hx + 10, hy - 18), (hx + 40, hy - 6), (hx + 10, hy - 8), (hx - 10, hy - 8)]
        pen.shape(rot(head, hx, hy, ang + math.pi), STEEL)
        pen.line(rot([(hx - 30, hy - 10), (hx + 30, hy - 10)], hx, hy, ang + math.pi), STEEL_D, 3)
    elif kind == "hammer":
        hx, hy = x - math.sin(ang) * 54, y + math.cos(ang) * 54
        pen.limb(x + math.sin(ang) * 14, y - math.cos(ang) * 14, 66, 10, ang, WOOD)
        head = [(hx - 26, hy - 14), (hx + 22, hy - 14), (hx + 22, hy + 6), (hx - 26, hy + 6)]
        pen.shape(rot(head, hx, hy, ang + math.pi), STEEL)
    elif kind == "wrench":
        hx, hy = x - math.sin(ang) * 50, y + math.cos(ang) * 50
        pen.limb(x + math.sin(ang) * 10, y - math.cos(ang) * 10, 56, 12, ang, STEEL)
        jaw = [(hx - 18, hy - 4), (hx - 18, hy + 18), (hx - 6, hy + 22), (hx - 4, hy + 8), (hx + 4, hy + 8), (hx + 6, hy + 22), (hx + 18, hy + 18), (hx + 18, hy - 4), (hx, hy - 12)]
        pen.shape(rot(jaw, hx, hy, ang), STEEL)
    elif kind == "spyglass":
        pen.limb(x, y, 50, 16, ang + 1.4, LEATHER, end=STEEL, end_r=10)
        pen.limb(x, y, 26, 20, ang + 1.4, STEEL)
    elif kind == "dynamite":
        for i in range(3):
            pen.shape(rot([(x - 22 + i * 15, y - 10), (x - 9 + i * 15, y - 10), (x - 9 + i * 15, y + 34), (x - 22 + i * 15, y + 34)], x, y, ang * 0.3), RED)
        pen.shape(rot([(x - 24, y + 4), (x + 24, y + 4), (x + 24, y + 14), (x - 24, y + 14)], x, y, ang * 0.3), CREAM)
        fx, fy = rot([(x - 2, y - 10)], x, y, ang * 0.3)[0]
        pen.line([(fx, fy), (fx + 6, fy - 16), (fx + 14, fy - 20)], INK, 3)
        pen.dot(fx + 15, fy - 22, 5, YELLOW)



def dome(hx, hy, rx, ry, base_y):
    return [(hx - rx, base_y)] + [(hx + math.cos(a) * rx, base_y - math.sin(a) * ry) for a in [i * math.pi / 20 for i in range(21)]][::-1] + [(hx + rx, base_y)]


def goggles(pen, pts, r, glass=GLASS):
    for gx, gy in pts:
        pen.blob(gx, gy, r, r * 0.92, STEEL)
        pen.blob(gx, gy, r * 0.64, r * 0.6, glass)
        pen.dot(gx + r * 0.2, gy - r * 0.25, max(2, r * 0.16), WHITE)


def draw_hat(pen, cls, hx, hy, r, facing):
    """Class headwear on a head centred (hx, hy) of radius r. facing: 1 side-right, 0 front, -1 back."""
    fx = r * 0.18 if facing == 1 else 0.0          # side view: the hat sits a little forward
    if cls == "digger":      # a dusty orange miner's helmet with a big headlamp
        pen.shape(dome(hx + fx, hy, r * 1.0, r * 0.95, hy - r * 0.2), ORANGE)
        pen.shape([(hx + fx - r * 1.08, hy - r * 0.28), (hx + fx + r * 1.12, hy - r * 0.28), (hx + fx + r * 1.12, hy - r * 0.1), (hx + fx - r * 1.08, hy - r * 0.1)], ORANGE_D)
        pen.line([(hx + fx - r * 0.15, hy - r * 1.12), (hx + fx - r * 0.15, hy - r * 0.32)], ORANGE_D, 5)
        if facing != -1:
            lx = hx + fx + (r * 0.72 if facing == 1 else 0)
            pen.blob(lx, hy - r * 0.6, r * 0.3, r * 0.28, STEEL)
            pen.blob(lx + (r * 0.06 if facing == 1 else 0), hy - r * 0.6, r * 0.19, r * 0.18, (255, 246, 176, 255))
    elif cls == "builder":   # a yellow hard hat with goggles strapped round it
        pen.shape([(hx + fx - r * 1.3, hy - r * 0.26), (hx + fx + r * 1.3, hy - r * 0.26), (hx + fx + r * 1.16, hy - r * 0.08), (hx + fx - r * 1.16, hy - r * 0.08)], YELLOW_D)
        pen.shape(dome(hx + fx, hy, r * 0.96, r * 0.92, hy - r * 0.26), YELLOW)
        pen.line([(hx + fx, hy - r * 1.16), (hx + fx, hy - r * 0.3)], YELLOW_D, 6)
        pen.line([(hx + fx - r * 0.95, hy - r * 0.55), (hx + fx + r * 0.95, hy - r * 0.55)], LEATHER, 9)
        if facing == 1:
            goggles(pen, [(hx + fx + r * 0.62, hy - r * 0.62)], r * 0.26)
        elif facing == 0:
            goggles(pen, [(hx - r * 0.34, hy - r * 0.62), (hx + r * 0.34, hy - r * 0.62)], r * 0.26)
    elif cls == "scout":     # a leather flying cap, goggles up on the forehead
        pen.shape(dome(hx + fx * 0.5, hy, r * 0.98, r * 0.9, hy - r * 0.2), LEATHER)
        pen.line([(hx - r * 0.2, hy - r * 1.05), (hx - r * 0.2, hy - r * 0.3)], LEATHER_D, 4)
        if facing == 1:
            pen.shape([(hx - r * 0.55, hy - r * 0.25), (hx - r * 0.2, hy - r * 0.25), (hx - r * 0.3, hy + r * 0.35), (hx - r * 0.55, hy + r * 0.3)], LEATHER)   # ear flap
            goggles(pen, [(hx + r * 0.55, hy - r * 0.5)], r * 0.28)
        elif facing == 0:
            goggles(pen, [(hx - r * 0.36, hy - r * 0.5), (hx + r * 0.36, hy - r * 0.5)], r * 0.28)
    elif cls == "saboteur":  # a dark knitted beanie
        pen.shape(dome(hx + fx * 0.5, hy, r * 0.98, r * 0.86, hy - r * 0.3), (70, 66, 76, 255))
        pen.shape([(hx - r * 1.02, hy - r * 0.38), (hx + r * 1.02, hy - r * 0.38), (hx + r * 1.02, hy - r * 0.18), (hx - r * 1.02, hy - r * 0.18)], (54, 50, 60, 255))
        for i in range(-3, 4):
            pen.line([(hx + i * r * 0.26, hy - r * 0.38), (hx + i * r * 0.26, hy - r * 0.2)], (40, 36, 46, 255), 3)
        pen.blob(hx, hy - r * 1.16, r * 0.2, r * 0.18, TEAM)    # bobble


def body_parts(pen, cls, cx, hip_y, rx, ry, tilt, front, back=False):
    """Body, overalls (team colour), tool belt. Returns the shoulder height."""
    cy = hip_y - ry * 0.9
    pen.blob(cx, cy, rx, ry, FUR, tilt)
    # overalls: everything below the bib line, plus the bib
    clo = [pt for pt in ellipse_pts(cx, cy, rx, ry, tilt) if pt[1] > cy - ry * 0.05]
    pen.shape(clo, TEAM)
    if not back:
        bib_w = rx * (0.55 if front else 0.4)
        bx = cx + (0 if front else rx * 0.25)
        pen.shape(rot([(bx - bib_w, cy + 2), (bx + bib_w, cy + 2), (bx + bib_w * 0.9, cy - ry * 0.55), (bx - bib_w * 0.9, cy - ry * 0.55)], cx, hip_y, tilt), TEAM)
        if front:
            for sx in (-1, 1):
                pen.dot(*rot([(bx + sx * bib_w * 0.65, cy - ry * 0.42)], cx, hip_y, tilt)[0], 4, BRASS)
    else:
        pen.line(rot([(cx - rx * 0.5, cy - ry * 0.55), (cx + rx * 0.5, cy + 2)], cx, hip_y, tilt), TEAM_D, 7)
        pen.line(rot([(cx + rx * 0.5, cy - ry * 0.55), (cx - rx * 0.5, cy + 2)], cx, hip_y, tilt), TEAM_D, 7)
    # a seam and a patch pocket
    pen.line(rot([(cx - rx * 0.85, cy + ry * 0.55), (cx + rx * 0.85, cy + ry * 0.55)], cx, hip_y, tilt), TEAM_D, 3)
    # the belt
    belt_y = cy + ry * 0.22
    pen.shape(rot([(cx - rx * 0.98, belt_y - 7), (cx + rx * 0.98, belt_y - 7), (cx + rx * 0.98, belt_y + 7), (cx - rx * 0.98, belt_y + 7)], cx, hip_y, tilt), LEATHER)
    if cls == "builder":     # a tool belt: pouches and a brass buckle
        for px in ((-0.55, 0.5) if front else (0.1,)):
            pen.shape(rot([(cx + rx * px - 13, belt_y - 4), (cx + rx * px + 13, belt_y - 4), (cx + rx * px + 11, belt_y + 22), (cx + rx * px - 11, belt_y + 22)], cx, hip_y, tilt), LEATHER_D)
        if front and not back:
            pen.shape([(cx - 10, belt_y - 9), (cx + 10, belt_y - 9), (cx + 10, belt_y + 9), (cx - 10, belt_y + 9)], BRASS)
        elif not front:
            pen.shape(rot([(cx + rx * 0.62, belt_y - 6), (cx + rx * 0.62 + 14, belt_y - 6), (cx + rx * 0.62 + 12, belt_y + 14), (cx + rx * 0.62 + 2, belt_y + 14)], cx, hip_y, tilt), YELLOW)   # tape measure
    elif cls == "saboteur":  # dynamite tucked in the belt
        if not back:
            for i in range(2):
                ox = (-rx * 0.5 + i * 14) if front else (rx * 0.1 + i * 14)
                pen.shape(rot([(cx + ox, belt_y - 18), (cx + ox + 11, belt_y - 18), (cx + ox + 11, belt_y + 14), (cx + ox, belt_y + 14)], cx, hip_y, tilt), RED)
    elif front and not back:
        pen.shape([(cx - 9, belt_y - 8), (cx + 9, belt_y - 8), (cx + 9, belt_y + 8), (cx - 9, belt_y + 8)], BRASS)
    return cy - ry * 0.62


def bandana(pen, hx, hy, r, ht, facing, anim, f):
    """A neckerchief in a lighter team colour, its point hanging forward / down."""
    y = hy + r * 0.82
    if facing == 0:
        pen.shape([(hx - r * 0.72, y - 8), (hx + r * 0.72, y - 8), (hx + r * 0.6, y + 8), (hx, y + r * 0.5), (hx - r * 0.6, y + 8)], TEAM_L)
        pen.line([(hx - r * 0.3, y + 4), (hx, y + r * 0.36)], TEAM, 3)
    elif facing == -1:
        pen.shape([(hx - r * 0.72, y - 8), (hx + r * 0.72, y - 8), (hx + r * 0.66, y + 8), (hx - r * 0.66, y + 8)], TEAM_L)
        pen.shape([(hx - 6, y), (hx + 8, y), (hx + 14, y + 24), (hx - 12, y + 22)], TEAM)    # the knot's ends
    else:
        pen.shape(rot([(hx - r * 0.6, y - 8), (hx + r * 0.62, y - 8), (hx + r * 0.58, y + 10), (hx - r * 0.6, y + 10)], hx, hy, ht), TEAM_L)
        pen.shape(rot([(hx + r * 0.2, y + 4), (hx + r * 0.62, y + 4), (hx + r * 0.44, y + r * 0.42)], hx, hy, ht), TEAM_L)
        wave = (8 if f % 2 else -6) if anim == "run" else 0
        pen.shape(rot([(hx - r * 0.55, y - 4), (hx - r * 1.05, y + 2 + wave), (hx - r * 1.0, y + 16 + wave), (hx - r * 0.55, y + 10)], hx, hy, ht), TEAM)


def draw_side(cls, anim, f):
    p = pose(anim, f)
    pen = Pen()
    gy = C - 22                                   # ground line
    leg = 26
    hip_y = gy - leg - 8 + p["bob"] * 0.7
    cx = C * 0.44
    tilt = p["tilt"]
    rx, ry = 40, 40 * p["squash"]
    glove = BOOT_D if cls == "saboteur" else BOOT
    glove_r = 15 if cls == "saboteur" else 12
    # tail: a thin pink strip curling behind
    tx, ty = cx - 30, hip_y - 10
    tail = [(tx, ty)] + [(tx - i * 8, ty + 8 - math.sin(i * 0.6 + p["tail"] * 2) * 12 - i * 3) for i in range(1, 9)]
    pen.line(tail, INK, 11)
    pen.line(tail, PINK_D, 6)
    # back leg, back arm
    pen.limb(cx - 12, hip_y - 4, leg, 20, p["lb"] * 0.8, TEAM_D, end=BOOT_D, end_r=14)
    sh_y = hip_y - ry * 1.5
    if cls == "scout":   # a backpack
        pen.shape(rot([(cx - 58, hip_y - 74), (cx - 26, hip_y - 74), (cx - 26, hip_y - 14), (cx - 58, hip_y - 14)], cx, hip_y, tilt), KHAKI)
        pen.line(rot([(cx - 58, hip_y - 50), (cx - 26, hip_y - 50)], cx, hip_y, tilt), KHAKI_D, 4)
    pen.limb(cx - 4, sh_y, 30, 17, p["ab"], FUR_D, end=glove, end_r=glove_r - 1)
    body_parts(pen, cls, cx, hip_y, rx, ry, tilt, False)
    # head: big and round (chibi), a short snout to the right
    hx, hy = rot([(cx + 8, hip_y - ry * 1.8 - 44)], cx, hip_y, tilt)[0]
    hr = 56
    ht = tilt + p["head"]
    ex0, ey0 = rot([(hx - 20, hy - 46)], hx, hy, ht)[0]
    pen.blob(ex0, ey0, 34, 36, FUR, ht)                    # ear (round, big)
    pen.blob(ex0 + 3, ey0 + 1, 24, 26, PINK, ht, line=False)
    bandana(pen, hx, hy, hr, ht, 1, anim, f)
    pen.shape(ellipse_pts(hx, hy, hr, hr * 0.9, ht), FUR)
    snout = ellipse_pts(*rot([(hx + 44, hy + 14)], hx, hy, ht)[0], 26, 22, ht)
    pen.shape(snout, FUR_L)
    pen.blob(*rot([(hx + 4, hy + 4)], hx, hy, ht)[0], hr - 6, hr * 0.9 - 6, FUR, ht, line=False)
    pen.blob(*rot([(hx + 40, hy + 16)], hx, hy, ht)[0], 24, 19, FUR_L, ht, line=False)
    nx, ny = rot([(hx + 66, hy + 8)], hx, hy, ht)[0]
    pen.blob(nx, ny, 9, 8, NOSE)
    ex, ey = rot([(hx + 26, hy - 6)], hx, hy, ht)[0]
    if p["eyes"] == "shut":
        pen.line([(ex - 10, ey), (ex, ey + 6), (ex + 10, ey)], INK, 5)
    else:
        pen.blob(ex, ey, 9, 13, BLACK, line=False)
        pen.dot(ex + 3, ey - 5, 4, WHITE)
    if cls == "saboteur":   # dark goggles over the eyes
        pen.line(rot([(hx - hr * 0.9, hy - 14), (ex - 14, ey - 4)], hx, hy, 0), LEATHER_D, 7)
        goggles(pen, [(ex, ey)], 17, DARK_GLASS)
    cx2, cy2 = rot([(hx + 12, hy + 18)], hx, hy, ht)[0]
    pen.blob(cx2, cy2, 11, 7, (240, 160, 160, 255), line=False)
    mx, my = rot([(hx + 46, hy + 28)], hx, hy, ht)[0]
    if p["mouth"] in ("open", "o"):
        pen.blob(mx, my, 7, 7, (120, 40, 50, 255))
    else:
        pen.line([(mx - 9, my - 2), (mx - 2, my + 4), (mx + 5, my - 1)], INK, 4)
    for dy in (-5, 5):
        pen.line(rot([(hx + 52, hy + 16 + dy), (hx + 84, hy + 10 + dy * 2.4)], hx, hy, ht), INK, 2)
    draw_hat(pen, cls, hx, hy, hr, 1)
    # front leg, front arm and the tool
    pen.limb(cx + 10, hip_y - 4, leg, 20, p["lf"] * 0.8, TEAM, end=BOOT, end_r=15)
    ax, ay = pen.limb(cx + 10, sh_y, 30, 17, p["af"], FUR, end=glove, end_r=glove_r)
    if anim in ("dig", "attack", "build") or cls in ("digger", "builder", "saboteur") and anim in ("idle", "run", "hurt", "use", "jump"):
        ang = p["af"] + p["tool"] * 0.4 + (0.0 if anim in ("dig", "attack", "build") else -0.3)
        draw_tool(pen, tool_for(cls), ax, ay, ang)
    return finish(rolled(pen.img, p["roll"]))


def draw_front(cls, anim, f, back=False):
    p = pose(anim, f)
    pen = Pen()
    gy = C - 22
    leg = 26
    cx = C * 0.5
    hip_y = gy - leg - 8 + p["bob"] * 0.7
    rx, ry = 44, 40 * p["squash"]
    sway = p["tilt"] * 0.5
    glove = BOOT_D if cls == "saboteur" else BOOT
    glove_r = 15 if cls == "saboteur" else 12
    if back:
        tail = [(cx + 4, hip_y - 14)] + [(cx + 8 + math.sin(i * 0.7 + p["tail"] * 2) * 14, hip_y - 14 + i * 3 - (i * i) * 1.6) for i in range(1, 8)]
        pen.line(tail, INK, 11)
        pen.line(tail, PINK_D, 6)
    for side in (-1, 1):
        pen.limb(cx + side * 18, hip_y - 4, leg, 22, side * 0.08, TEAM_D if back else TEAM, end=BOOT, end_r=15)
    if cls == "scout" and back:
        pass
    sh_y = body_parts(pen, cls, cx, hip_y, rx, ry, sway, True, back)
    if cls == "scout" and back:
        pen.shape([(cx - 32, hip_y - 80), (cx + 32, hip_y - 80), (cx + 32, hip_y - 18), (cx - 32, hip_y - 18)], KHAKI)
        pen.line([(cx - 32, hip_y - 56), (cx + 32, hip_y - 56)], KHAKI_D, 4)
    for side, a in ((-1, p["ab"]), (1, p["af"])):
        pen.limb(cx + side * (rx - 4), sh_y + 6, 30, 17, side * 0.4 + a * 0.2 * side, FUR, end=glove, end_r=glove_r)
    hx, hy = cx, hip_y - ry * 1.8 - 44
    hr = 58
    for side in (-1, 1):
        pen.blob(hx + side * 50, hy - 36, 34, 36, FUR)
        if not back:
            pen.blob(hx + side * 50, hy - 35, 24, 26, PINK, line=False)
    bandana(pen, hx, hy, hr, 0.0, -1 if back else 0, anim, f)
    pen.blob(hx, hy, hr, hr * 0.88, FUR)
    if not back:
        pen.blob(hx, hy + 22, 28, 20, FUR_L, line=False)
        pen.blob(hx, hy + 12, 9, 8, NOSE)
        if p["eyes"] == "shut":
            for ex in (hx - 22, hx + 22):
                pen.line([(ex - 9, hy - 4), (ex, hy + 2), (ex + 9, hy - 4)], INK, 5)
        else:
            for ex in (hx - 22, hx + 22):
                pen.blob(ex, hy - 4, 8, 12, BLACK, line=False)
                pen.dot(ex + 3, hy - 9, 4, WHITE)
        if cls == "saboteur":
            goggles(pen, [(hx - 22, hy - 4), (hx + 22, hy - 4)], 16, DARK_GLASS)
            pen.line([(hx - 6, hy - 4), (hx + 6, hy - 4)], STEEL_D, 5)
        for ex in (hx - 34, hx + 34):
            pen.blob(ex, hy + 18, 10, 6, (240, 160, 160, 255), line=False)
        if p["mouth"] in ("open", "o"):
            pen.blob(hx, hy + 30, 6, 6, (120, 40, 50, 255))
        else:
            pen.line([(hx - 8, hy + 27), (hx, hy + 32), (hx + 8, hy + 27)], INK, 4)
        for side in (-1, 1):
            for dy in (-4, 5):
                pen.line([(hx + side * 22, hy + 20 + dy), (hx + side * 56, hy + 15 + dy * 2)], INK, 2)
    draw_hat(pen, cls, hx, hy, hr, -1 if back else 0)
    return finish(rolled(pen.img, p["roll"] * (1 if back else -1)))


def rolled(big, ang):
    """Tip the whole figure over by ang radians (falling backwards) and set it back on the ground."""
    if ang == 0:
        return big
    r = big.rotate(math.degrees(ang), resample=Image.BICUBIC, expand=True)
    box = r.getbbox()
    out = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    r = r.crop(box)
    out.alpha_composite(r, ((C - r.width) // 2, C - 26 - r.height + 6))
    return out



def grain(big):
    """A fine paper tooth: faint light and shade fibres."""
    rnd = Image.frombytes("L", big.size, os.urandom(big.width * big.height)).filter(ImageFilter.GaussianBlur(0.7))
    rnd = rnd.point(lambda v: int(max(0, min(255, 250 + (v - 128) * 0.22))))
    rgb = ImageChops.multiply(big.convert("RGB"), Image.merge("RGB", (rnd, rnd, rnd)))
    out = rgb.convert("RGBA")
    out.putalpha(big.getchannel("A"))
    return out


def finish(big):
    """Scale down; a crisp thin edge round the cut-out and a sliver of card thickness under it."""
    img = grain(big).resize((CELL, CELL), Image.LANCZOS)
    a = img.getchannel("A")
    if a.getbbox() is None:
        return img
    solid = a.point(lambda v: 255 if v > 90 else 0)                  # crisp cut: no soft fringe
    img.putalpha(solid)
    white = solid.filter(ImageFilter.MaxFilter(5))                   # a thin white sticker edge (2 px)
    rim = white.filter(ImageFilter.MaxFilter(3))                     # and a faint grey cut line round it
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    thick = Image.new("L", (CELL, CELL), 0)
    thick.paste(rim, (1, 2))
    out.paste(Image.new("RGBA", (CELL, CELL), (110, 92, 80, 255)), (0, 0), thick)    # the card's edge below
    out.paste(Image.new("RGBA", (CELL, CELL), (150, 138, 130, 255)), (0, 0), rim)
    out.paste(Image.new("RGBA", (CELL, CELL), (252, 250, 245, 255)), (0, 0), white)
    out.paste(Image.new("RGBA", (CELL, CELL), (70, 52, 46, 255)), (0, 0), solid.filter(ImageFilter.MaxFilter(3)).point(lambda v: v // 2))
    out.alpha_composite(img)
    return out


def sheet(cls, view):
    out = Image.new("RGBA", (CELL * COLS, CELL * len(ANIMS)), (0, 0, 0, 0))
    for row, anim in enumerate(ANIMS):
        if view != "side" and anim in SIDE_ONLY:
            continue
        for f in range(FRAMES[anim]):
            if view == "side":
                cell = draw_side(cls, anim, f)
            else:
                cell = draw_front(cls, anim, f, back=(view == "back"))
            out.alpha_composite(cell, (f * CELL, row * CELL))
    return out


def main(args):
    classes = args or ["digger", "scout", "builder", "saboteur"]
    os.makedirs(RATS, exist_ok=True)
    for cls in classes:
        for view in ("side", "front", "back"):
            name = cls if view == "side" else "%s_%s" % (cls, view)
            sheet(cls, view).save(os.path.join(RATS, name + ".png"))
        print("drew", cls)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
