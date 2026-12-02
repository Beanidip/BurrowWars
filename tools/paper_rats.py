#!/usr/bin/env python3
"""Paper-puppet rat sheets (experimental papercraft branch).

Draws every class as an articulated paper cut-out - tail, legs, arms, body,
a big round head with round pink ears, class gear - posed per animation
frame, then finishes each frame like a sticker cut from a sheet: a dark ink
line round the figure, a cream paper border, and a dashed stitch running
round the border. Output is the layout RatSprite reads (tools/rat_sheets.py):
72x72 cells, one row per animation, side / front / back sheets per class.

Team colour: clothing is painted MAGENTA; the game swaps that hue for the
team's (Blue or Red), so one drawing serves both teams.

Everything is drawn at 4x and scaled down, so lines come out smooth.

    python3 tools/paper_rats.py              # all classes
    python3 tools/paper_rats.py digger       # one class
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RATS = os.path.join(ROOT, "assets", "rats")
CELL = 72
S = 4                     # supersampling
C = CELL * S
COLS = 4
ANIMS = ["idle", "run", "jump", "dig", "attack", "hurt", "build", "use", "down"]
FRAMES = {"idle": 2, "run": 4, "jump": 3, "dig": 3, "attack": 2, "hurt": 2, "build": 3, "use": 3, "down": 4}
SIDE_ONLY = {"dig", "attack", "build", "use"}   # front / back sheets leave these empty (the side view shows)

INK = (52, 36, 34, 255)
FUR = (142, 138, 146, 255)
FUR_D = (112, 106, 118, 255)
FUR_L = (178, 174, 182, 255)
BELLY = (214, 206, 200, 255)
PINK = (238, 150, 160, 255)
PINK_D = (206, 112, 128, 255)
NOSE = (214, 72, 92, 255)
TEAM = (196, 58, 186, 255)        # magenta: swapped for Blue / Red in the game
TEAM_D = (150, 40, 142, 255)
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
CREAM = (250, 244, 228, 255)
STITCH = (176, 150, 120, 255)
WHITE = (255, 255, 255, 255)
BLACK = (24, 20, 22, 255)
LW = 5                     # ink line width at 4x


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
        self.d.polygon(pts, fill=fill)
        if line:
            self.d.line(pts + [pts[0]], fill=INK, width=LW, joint="curve")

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
    return {"digger": "pickaxe", "scout": "spyglass", "builder": "hammer", "saboteur": "dynamite"}[cls]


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


def draw_hat(pen, cls, hx, hy, r, facing):
    """Class headwear on a head centred (hx, hy) of radius r. facing: 1 side-right, 0 front, -1 back."""
    if cls == "digger":
        dome = [(hx - r * 0.95, hy - r * 0.25)] + [(hx + math.cos(a) * r * 0.98, hy - r * 0.25 - math.sin(a) * r * 0.85)
                                                   for a in [i * math.pi / 16 for i in range(17)]][::-1] + [(hx + r * 0.95, hy - r * 0.25)]
        pen.shape(dome, YELLOW)
        pen.shape([(hx - r * 1.1, hy - r * 0.32), (hx + r * 1.1, hy - r * 0.32), (hx + r * 1.1, hy - r * 0.16), (hx - r * 1.1, hy - r * 0.16)], YELLOW_D)
        pen.line([(hx - r * 0.2, hy - r * 1.05), (hx - r * 0.2, hy - r * 0.35)], YELLOW_D, 4)
        if facing != -1:   # the headlamp
            lx = hx + (r * 0.55 if facing == 1 else 0)
            pen.blob(lx, hy - r * 0.62, r * 0.26, r * 0.24, STEEL)
            pen.blob(lx + (r * 0.06 if facing == 1 else 0), hy - r * 0.62, r * 0.15, r * 0.14, (255, 244, 170, 255))
    elif cls == "builder":
        pen.shape([(hx - r * 1.35, hy - r * 0.3), (hx + r * 1.35, hy - r * 0.3), (hx + r * 1.2, hy - r * 0.14), (hx - r * 1.2, hy - r * 0.14)], ORANGE_D)
        dome = [(hx - r * 0.9, hy - r * 0.3)] + [(hx + math.cos(a) * r * 0.9, hy - r * 0.3 - math.sin(a) * r * 0.82)
                                                 for a in [i * math.pi / 16 for i in range(17)]][::-1] + [(hx + r * 0.9, hy - r * 0.3)]
        pen.shape(dome, ORANGE)
        pen.line([(hx, hy - r * 1.1), (hx, hy - r * 0.32)], ORANGE_D, 6)
    elif cls == "scout":
        # goggles pushed up on the forehead
        pen.line([(hx - r * 0.95, hy - r * 0.5), (hx + r * 0.95, hy - r * 0.5)], LEATHER, 9)
        if facing != -1:
            for gx in ([hx + r * 0.35] if facing == 1 else [hx - r * 0.38, hx + r * 0.38]):
                pen.blob(gx, hy - r * 0.55, r * 0.27, r * 0.25, STEEL)
                pen.blob(gx, hy - r * 0.55, r * 0.17, r * 0.16, GLASS)
    elif cls == "saboteur":
        # a knotted bandana and dark protective goggles over the eyes
        cap = [(hx - r * 0.95, hy - r * 0.35)] + [(hx + math.cos(a) * r * 0.97, hy - r * 0.35 - math.sin(a) * r * 0.7)
                                                  for a in [i * math.pi / 16 for i in range(17)]][::-1] + [(hx + r * 0.95, hy - r * 0.35)]
        pen.shape(cap, TEAM)
        if facing != 0:
            kx = hx - r * 0.95 if facing == 1 else hx
            pen.shape([(kx, hy - r * 0.45), (kx - r * 0.45, hy - r * 0.2), (kx - r * 0.35, hy - r * 0.6)], TEAM_D)


# ---------------------------------------------------------------- the rat

def draw_side(cls, anim, f):
    p = pose(anim, f)
    pen = Pen()
    gy = C - 26                                   # ground line
    hip_y = gy - 70 + p["bob"]
    cx = C * 0.46
    body_h = 78 * p["squash"]
    tilt = p["tilt"]
    # tail: a curling paper strip behind
    tx, ty = cx - 34, hip_y - 4
    tail = [(tx, ty)]
    for i in range(1, 9):
        a = 3.6 + i * 0.22 + p["tail"]
        tail.append((tx - i * 9, ty - math.sin(i * 0.55 + p["tail"] * 2) * 14 - i * 2))
    pen.line(tail, INK, 13)
    pen.line(tail, PINK_D, 7)
    # back leg and back arm
    pen.limb(cx - 10, hip_y, 52, 20, p["lb"], FUR_D, end=PINK_D, end_r=13)
    sh_x, sh_y = cx + 6, hip_y - body_h * 0.62
    if cls == "scout":   # a backpack on the back
        pen.shape(rot([(cx - 52, hip_y - 66), (cx - 18, hip_y - 66), (cx - 18, hip_y - 14), (cx - 52, hip_y - 14)], cx, hip_y, tilt), KHAKI)
        pen.line(rot([(cx - 52, hip_y - 46), (cx - 18, hip_y - 46)], cx, hip_y, tilt), KHAKI_D, 4)
    pen.limb(sh_x - 8, sh_y, 44, 16, p["ab"], FUR_D, end=(LEATHER_D if cls == "saboteur" else PINK_D), end_r=(14 if cls == "saboteur" else 9))
    # body: a tall rounded paper oval, clothing over it
    body = ellipse_pts(cx, hip_y - body_h * 0.42, 40, body_h * 0.56, tilt)
    pen.shape(body, FUR)
    if cls == "digger":      # overalls with a strap
        clo = [pt for pt in ellipse_pts(cx, hip_y - body_h * 0.42, 40, body_h * 0.56, tilt) if pt[1] > hip_y - body_h * 0.48]
        pen.shape(clo, TEAM)
        pen.line(rot([(cx - 12, hip_y - body_h * 0.5), (cx + 14, hip_y - body_h * 0.9)], cx, hip_y, tilt), TEAM_D, 8)
    elif cls == "builder":   # hi-vis vest with stripes, tool belt
        clo = [pt for pt in ellipse_pts(cx, hip_y - body_h * 0.42, 40, body_h * 0.56, tilt) if pt[1] > hip_y - body_h * 0.8]
        pen.shape(clo, TEAM)
        pen.line(rot([(cx - 34, hip_y - body_h * 0.45), (cx + 34, hip_y - body_h * 0.45)], cx, hip_y, tilt), CREAM, 7)
        pen.line(rot([(cx - 36, hip_y - 16), (cx + 36, hip_y - 16)], cx, hip_y, tilt), LEATHER, 12)
        pen.shape(rot([(cx + 10, hip_y - 16), (cx + 22, hip_y - 16), (cx + 20, hip_y + 8), (cx + 12, hip_y + 8)], cx, hip_y, tilt), YELLOW)   # tape measure
    elif cls == "scout":     # vest; the scarf comes with the head
        clo = [pt for pt in ellipse_pts(cx, hip_y - body_h * 0.42, 40, body_h * 0.56, tilt) if pt[1] > hip_y - body_h * 0.75]
        pen.shape(clo, TEAM)
    elif cls == "saboteur":  # a padded jacket
        clo = [pt for pt in ellipse_pts(cx, hip_y - body_h * 0.42, 40, body_h * 0.56, tilt) if pt[1] > hip_y - body_h * 0.85]
        pen.shape(clo, TEAM)
        pen.line(rot([(cx - 20, hip_y - body_h * 0.6), (cx - 20, hip_y - 6)], cx, hip_y, tilt), TEAM_D, 5)
    pen.blob(*rot([(cx + 18, hip_y - body_h * 0.35)], cx, hip_y, tilt)[0], 14, body_h * 0.22, BELLY, tilt, line=False)
    # head: big and round, snout to the right
    hx, hy = rot([(cx + 14, hip_y - body_h * 0.98 - 22)], cx, hip_y, tilt)[0]
    hr = 40
    ht = tilt + p["head"]
    ex0, ey0 = rot([(hx - 24, hy - 42)], hx, hy, ht)[0]
    pen.blob(ex0, ey0, 28, 30, FUR, ht)                    # ear (round, big, poking out behind the hat)
    pen.blob(ex0 + 2, ey0, 19, 21, PINK, ht, line=False)
    if cls == "scout":   # scarf round the neck, its end flowing back
        sc = rot([(hx - 30, hy + 30), (hx + 20, hy + 30), (hx + 18, hy + 44), (hx - 30, hy + 44)], hx, hy, ht)
        pen.shape(sc, TEAM)
        wave = 6 if anim == "run" and f % 2 else -4
        pen.shape(rot([(hx - 28, hy + 32), (hx - 70, hy + 30 + wave), (hx - 76, hy + 44 + wave), (hx - 30, hy + 44)], hx, hy, ht), TEAM_D)
    head = ellipse_pts(hx, hy, hr, hr * 0.92, ht)
    snout = rot([(hx + 20, hy - 16), (hx + 58, hy + 6), (hx + 52, hy + 18), (hx + 18, hy + 24)], hx, hy, ht)
    pen.shape(head, FUR)
    pen.shape(snout, FUR)
    pen.blob(hx, hy + 2, hr - 4, hr * 0.88 - 4, FUR, ht, line=False)   # (hides the seam between head and snout)
    nx, ny = rot([(hx + 56, hy + 10)], hx, hy, ht)[0]
    pen.blob(nx, ny, 8, 7, NOSE)
    # eye, cheek, mouth, whiskers
    ex, ey = rot([(hx + 16, hy - 4)], hx, hy, ht)[0]
    if p["eyes"] == "shut":
        pen.line([(ex - 9, ey), (ex, ey + 5), (ex + 9, ey)], INK, 5)
    else:
        pen.blob(ex, ey, 8, 11, BLACK, line=False)
        pen.dot(ex + 3, ey - 4, 3, WHITE)
    if cls == "saboteur":   # dark goggles over the eye
        pen.blob(ex, ey, 15, 14, STEEL)
        pen.blob(ex, ey, 10, 10, DARK_GLASS)
        pen.dot(ex + 4, ey - 4, 3, (140, 160, 200, 255))
        pen.line(rot([(hx - 30, hy - 10), (ex - 12, ey - 2)], hx, hy, 0), LEATHER_D, 6)
    cx2, cy2 = rot([(hx + 4, hy + 16)], hx, hy, ht)[0]
    pen.blob(cx2, cy2, 9, 6, (240, 168, 170, 255), line=False)
    mx, my = rot([(hx + 34, hy + 22)], hx, hy, ht)[0]
    if p["mouth"] in ("open", "o"):
        pen.blob(mx, my, 6, 6, (120, 40, 50, 255))
    else:
        pen.line([(mx - 10, my - 3), (mx - 2, my + 3), (mx + 6, my - 2)], INK, 4)
    for dy in (-4, 4):
        pen.line(rot([(hx + 44, hy + 14 + dy), (hx + 74, hy + 8 + dy * 2.5)], hx, hy, ht), INK, 2)
    draw_hat(pen, cls, hx, hy, hr, 1)
    # front leg
    pen.limb(cx + 8, hip_y, 52, 20, p["lf"], FUR, end=PINK_D, end_r=13)
    # front arm and the tool
    ax, ay = pen.limb(sh_x + 8, sh_y, 44, 16, p["af"], FUR, end=(LEATHER if cls == "saboteur" else PINK), end_r=(15 if cls == "saboteur" else 9))
    if anim in ("dig", "attack", "build") or cls in ("digger", "builder", "saboteur") and anim in ("idle", "run", "hurt", "use", "jump"):
        kind = tool_for(cls)
        ang = p["af"] + p["tool"] * 0.4 + (0.0 if anim in ("dig", "attack", "build") else -0.3)
        draw_tool(pen, kind, ax, ay, ang)
    return finish(rolled(pen.img, p["roll"]))


def draw_front(cls, anim, f, back=False):
    p = pose(anim, f)
    pen = Pen()
    gy = C - 26
    cx = C * 0.5
    hip_y = gy - 70 + p["bob"]
    body_h = 78 * p["squash"]
    sway = p["tilt"] * 0.6
    if back:
        tail = [(cx + 6, hip_y - 6)] + [(cx + 10 + math.sin(i * 0.7 + p["tail"] * 2) * 16, hip_y - 6 - i * 10) for i in range(1, 8)]
        pen.line(tail, INK, 13)
        pen.line(tail, PINK_D, 7)
    # legs
    step = p["lf"] * 10
    pen.limb(cx - 18, hip_y, 50, 20, 0.1, FUR_D if back else FUR, end=PINK_D, end_r=13)
    pen.limb(cx + 18, hip_y, 50, 20, -0.1, FUR_D if back else FUR, end=PINK_D, end_r=13)
    # body + clothing
    pen.blob(cx, hip_y - body_h * 0.42, 44, body_h * 0.56, FUR, sway)
    clo_top = {"digger": 0.48, "builder": 0.8, "scout": 0.75, "saboteur": 0.85}[cls]
    clo = [pt for pt in ellipse_pts(cx, hip_y - body_h * 0.42, 44, body_h * 0.56, sway) if pt[1] > hip_y - body_h * clo_top]
    pen.shape(clo, TEAM)
    if cls == "builder":
        pen.line([(cx - 38, hip_y - body_h * 0.45), (cx + 38, hip_y - body_h * 0.45)], CREAM, 7)
        pen.line([(cx - 40, hip_y - 16), (cx + 40, hip_y - 16)], LEATHER, 12)
    if cls == "digger" and not back:
        pen.line([(cx - 16, hip_y - body_h * 0.5), (cx - 16, hip_y - body_h * 0.92)], TEAM_D, 8)
        pen.line([(cx + 16, hip_y - body_h * 0.5), (cx + 16, hip_y - body_h * 0.92)], TEAM_D, 8)
    if not back:
        pen.blob(cx, hip_y - body_h * 0.32, 20, body_h * 0.22, BELLY, line=False)
    if cls == "scout" and back:
        pen.shape([(cx - 30, hip_y - 70), (cx + 30, hip_y - 70), (cx + 30, hip_y - 14), (cx - 30, hip_y - 14)], KHAKI)
        pen.line([(cx - 30, hip_y - 48), (cx + 30, hip_y - 48)], KHAKI_D, 4)
    # arms swing a little
    glove = cls == "saboteur"
    for side, a in ((-1, p["ab"]), (1, p["af"])):
        pen.limb(cx + side * 40, hip_y - body_h * 0.7, 42, 16, side * 0.35 + a * 0.25 * side, FUR,
                 end=(LEATHER if glove else PINK), end_r=(15 if glove else 9))
    # head
    hx, hy = cx, hip_y - body_h * 0.98 - 22
    hr = 42
    for side in (-1, 1):
        pen.blob(hx + side * 36, hy - 30, 24, 26, FUR)
        if not back:
            pen.blob(hx + side * 36, hy - 30, 15, 17, PINK, line=False)
    if cls == "scout" and not back:
        pen.shape([(hx - 34, hy + 30), (hx + 34, hy + 30), (hx + 30, hy + 46), (hx - 30, hy + 46)], TEAM)
        pen.shape([(hx + 6, hy + 40), (hx + 24, hy + 40), (hx + 26, hy + 72), (hx + 10, hy + 70)], TEAM_D)
    pen.blob(hx, hy, hr, hr * 0.9, FUR)
    if not back:
        pen.blob(hx, hy + 18, 20, 15, FUR_L)
        pen.blob(hx, hy + 10, 8, 7, NOSE)
        if p["eyes"] == "shut":
            for ex in (hx - 16, hx + 16):
                pen.line([(ex - 8, hy - 4), (ex, hy + 1), (ex + 8, hy - 4)], INK, 5)
        else:
            for ex in (hx - 16, hx + 16):
                pen.blob(ex, hy - 4, 7, 10, BLACK, line=False)
                pen.dot(ex + 2, hy - 8, 3, WHITE)
        if cls == "saboteur":
            for ex in (hx - 16, hx + 16):
                pen.blob(ex, hy - 4, 14, 13, STEEL)
                pen.blob(ex, hy - 4, 9, 9, DARK_GLASS)
            pen.line([(hx - 2, hy - 4), (hx + 2, hy - 4)], STEEL_D, 5)
        for ex in (hx - 24, hx + 24):
            pen.blob(ex, hy + 16, 8, 5, (240, 168, 170, 255), line=False)
        if p["mouth"] in ("open", "o"):
            pen.blob(hx, hy + 26, 5, 5, (120, 40, 50, 255))
        else:
            pen.line([(hx - 7, hy + 24), (hx, hy + 28), (hx + 7, hy + 24)], INK, 4)
        for side in (-1, 1):
            for dy in (-3, 4):
                pen.line([(hx + side * 14, hy + 16 + dy), (hx + side * 42, hy + 12 + dy * 2)], INK, 2)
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


def finish(big):
    """Scale down and make it a sticker: ink line, cream border, a stitch."""
    img = big.resize((CELL, CELL), Image.LANCZOS)
    a = img.getchannel("A")
    if a.getbbox() is None:
        return img
    ink = a.point(lambda v: 255 if v > 30 else 0).filter(ImageFilter.MaxFilter(3))
    border = ink.filter(ImageFilter.MaxFilter(5))
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    # the card's thickness: its edge peeking out below and to one side
    thick = Image.new("L", (CELL, CELL), 0)
    thick.paste(border, (1, 2))
    out.paste(Image.new("RGBA", (CELL, CELL), (128, 106, 84, 255)), (0, 0), thick)
    edge = Image.new("RGBA", (CELL, CELL), (200, 186, 160, 255))
    out.paste(edge, (0, 0), border.filter(ImageFilter.MaxFilter(3)))      # the cut edge of the paper
    out.paste(Image.new("RGBA", (CELL, CELL), CREAM), (0, 0), border)     # the paper margin
    op = out.load()
    # (the stitch: pixels in the margin's middle, every other few)
    mid = border.filter(ImageFilter.MinFilter(3))
    mid_px = mid.load()
    for y in range(CELL):
        for x in range(CELL):
            if mid_px[x, y] and not ink.getpixel((x, y)) and ((x + y) // 2) % 2 == 0:
                op[x, y] = STITCH
    out.paste(Image.new("RGBA", (CELL, CELL), INK), (0, 0), ink.point(lambda v: v * 0.85))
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
