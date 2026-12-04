#!/usr/bin/env python3
"""Papercraft Lite: the paper look baked into textures.

The full Papercraft terrain shader works out the paper detail (fibres,
corrugated cardboard, felt scallops, brush strokes...) with maths on every
pixel, every frame. Papercraft Lite reads it from these pictures instead: one
tiling 128x128 layer per material, stacked top to bottom in
assets/paper/lite_atlas.png (the game slices it into a texture array).

Most layers are *multipliers* over the block's own colour, so one picture
serves every colour of that material (paint, team felt, any stone):
    RGB = multiplier / 2   (128 = x1.0, 255 = x2.0)
    A   = 1 - a mask for a second colour the shader mixes in (the earth under
          a grass lip, the cream band on TNT, white dots on a mushroom cap...).
          Stored inverted and never fully transparent (255 = no mask, 1 =
          all second colour), because Godot's importer rewrites the colour
          of fully transparent pixels.
A few are *absolute* colours (lava, water, scrap).

LAYERS below is the order; terrain_lite.gdshader / card_lite.gdshader /
water_lite.gdshader use the same numbers. Every layer tiles seamlessly
(all noise is periodic), one tile per block face.

    python3 tools/make_paper_lite.py
"""
import math
import os
import random

import numpy as np
from PIL import Image

N = 128
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "paper", "lite_atlas.png")

LAYERS = [
    "paper",        # 0  construction paper (paint, plain): fibres
    "kraft_top",    # 1  cardboard liner, top: sun-bleached fibres, soft wrinkles
    "kraft_side",   # 2  cardboard liner, side: fibres, seams where boxes meet
    "corrugated",   # 3  a dug face: the fluted inside of the board
    "felt_top",     # 4  grass top: felt fuzz, soft seams between pieces
    "grass_side",   # 5  grass side: felt scallops over the earth (A = earth)
    "stone_top",    # 6  painted grey card: dry-brush strokes, pencil cracks
    "stone_side",   # 7
    "sticks",       # 8  craft sticks side by side (wood, ladders)
    "cellophane",   # 9  ice: glossy streaks, bright edge
    "cheese",       # 10 holes with drawn shadows
    "felt_team",    # 11 team-painted card: poster paint, worn corners (A = kraft)
    "brick",        # 12 paper bricks (A = chalk mortar)
    "leaves",       # 13 a folded card pyramid per face
    "cap",          # 14 mushroom cap (A = white dots)
    "stem",         # 15 mushroom stem
    "crystal",      # 16 faceted crystal
    "tnt_side",     # 17 TNT wrap (A = the cream label band)
    "bedrock",      # 18 dark board
    "wall",         # 19 setup wall: kraft with split-pin fasteners
    "cardstock",    # 20 obsidian: dark folded cardstock, one crease
    "lava",         # 21 absolute: wave-cut red / orange / gold paper
    "water",        # 22 absolute: wave-cut blues (A = opacity)
    "scrap",        # 23 absolute: the scrap picture (cut paper and foil)
    "card_rim",     # 24 models: card fibres and a cut edge (one box face)
    "foil",         # 25 models: crumpled kitchen foil
    "kraft_flute",  # 26 models: corrugated card, faint flutes
    "paint",        # 27 models: poster paint brush strokes
]

ax = (np.arange(N) + 0.5) / N
U, V = np.meshgrid(ax, ax)          # U across (0..1 left to right), V down the image
VUP = 1.0 - V                        # up the face (0 at the bottom)


def noise(cx: int, cy: int, rng: np.random.Generator) -> np.ndarray:
    """Periodic value noise: cx by cy lattice cells across the tile."""
    lat = rng.random((cy, cx))
    x = U * cx
    y = V * cy
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx = x - x0
    fy = y - y0
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    x1 = (x0 + 1) % cx
    y1 = (y0 + 1) % cy
    x0 %= cx
    y0 %= cy
    a = lat[y0, x0]
    b = lat[y0, x1]
    c = lat[y1, x0]
    d = lat[y1, x1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(c: int, rng, octaves=4) -> np.ndarray:
    out = np.zeros((N, N))
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        out += noise(c << o, c << o, rng) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def fibres(rng, strength=0.06) -> np.ndarray:
    """Paper fibres: long thin streaks plus a fine tooth."""
    long_ = noise(5, 40, rng) * 0.55 + noise(24, 24, rng) * 0.45
    return 1.0 + strength * (long_ - 0.5) * 2.0


def flecks(rng, density=0.004, amount=0.18) -> np.ndarray:
    m = np.ones((N, N))
    k = int(N * N * density)
    ys = rng.integers(0, N, k)
    xs = rng.integers(0, N, k)
    m[ys, xs] += amount
    return m


def line(d: np.ndarray, w: float) -> np.ndarray:
    """1 on a line (distance d from it), fading out by w (in tile units)."""
    aa = 1.5 / N
    return 1.0 - np.clip((d - w) / aa, 0.0, 1.0)


def edge_dist() -> np.ndarray:
    return np.minimum(np.minimum(U, 1 - U), np.minimum(V, 1 - V))


def wrap_d(a: np.ndarray, b: float) -> np.ndarray:
    d = np.abs(a - b)
    return np.minimum(d, 1 - d)


def mult(m: np.ndarray, mask: np.ndarray | None = None) -> np.ndarray:
    rgb = np.clip(m * 0.5, 0, 1)
    out = np.zeros((N, N, 4))
    out[..., 0] = rgb
    out[..., 1] = rgb
    out[..., 2] = rgb
    out[..., 3] = 1.0 if mask is None else 1.0 - 0.996 * np.clip(mask, 0, 1)
    return out


def absolute(rgb: np.ndarray, alpha: np.ndarray | float = 1.0) -> np.ndarray:
    out = np.zeros((N, N, 4))
    out[..., :3] = np.clip(rgb, 0, 1)
    out[..., 3] = alpha
    return out


# ---------------------------------------------------------------- the layers

def paper(rng):
    return mult(fibres(rng, 0.05) * flecks(rng, 0.003, 0.12))


def kraft_top(rng):
    wrinkles = 1.0 - 0.06 * line(np.abs(noise(3, 7, rng) - 0.5), 0.012)
    return mult(1.03 * fibres(rng, 0.06) * wrinkles * (0.97 + 0.06 * fbm(3, rng)) * flecks(rng))


def kraft_side(rng):
    m = fibres(rng, 0.06) * (0.97 + 0.06 * fbm(3, rng))
    seam = line(np.minimum(U, 1 - U), 0.006)                      # where two boxes meet side by side
    m *= 1.0 - 0.28 * seam
    m *= 1.0 + 0.08 * line(np.abs(U - 0.02), 0.01) + 0.08 * line(np.abs(U - 0.98), 0.01)   # a lighter worn band inside it
    return mult(m * flecks(rng))


def corrugated(rng):
    layers = 3
    row = np.floor(VUP * layers)
    ly = VUP * layers - row
    wave = 0.5 + 0.36 * np.sin((U + 0.37 * row) * 2 * math.pi * 6)
    hollow = 0.66 + 0.26 * np.clip(np.abs(ly - wave) / 0.5, 0, 1) ** 0.7   # shadowy flutes either side of the medium
    medium = line(np.abs(ly - wave), 0.045)
    liner = line(np.minimum(ly, 1 - ly), 0.07)
    m = hollow
    m = m * (1 - medium) + m * 1.32 * medium
    m = m * (1 - liner) + 1.08 * liner
    return mult(m * fibres(rng, 0.04))


def felt_top(rng):
    fuzz = 1.0 + 0.05 * (noise(60, 60, rng) - 0.5) * 2
    patches = 0.96 + 0.08 * fbm(2, rng, 3)
    seam = 0.92 + 0.08 * np.clip(edge_dist() / 0.035, 0, 1)
    return mult(fuzz * patches * seam)


def grass_side(rng):
    sc = np.sqrt(np.maximum(0.0, 1.0 - (2.0 * ((U * 3) % 1.0) - 1.0) ** 2))
    cut = 0.80 - 0.12 * sc                                         # the felt's scalloped edge
    felt = VUP > cut
    fuzz = 1.0 + 0.05 * (noise(60, 60, rng) - 0.5) * 2
    roll = 0.86 + 0.14 * np.clip((VUP - cut) / 0.05, 0, 1)          # the edge rolls under, darker
    earth = fibres(rng, 0.06) * (0.97 + 0.06 * fbm(3, rng))
    shadow = 1.0 - 0.32 * (1.0 - np.clip((cut - VUP) / 0.08, 0, 1))  # the felt's thickness throws a shadow
    m = np.where(felt, fuzz * roll, earth * shadow)
    return mult(m, np.where(felt, 0.0, 1.0))


def stone(rng, angle):
    s, c = math.sin(angle), math.cos(angle)
    strokes = 0.9 + 0.18 * noise(3, 26, rng)                       # dry-brush strokes
    m = strokes * (0.96 + 0.08 * fbm(4, rng, 3))
    # pencilled cracks: a few wandering lines
    cracks = np.zeros((N, N))
    for _ in range(3):
        x, y = rng.random(), rng.random()
        ang = rng.random() * math.pi * 2
        for _k in range(14):
            nx = x + math.cos(ang) * 0.035
            ny = y + math.sin(ang) * 0.035
            px, py = U - x, V - y
            px -= np.round(px)
            py -= np.round(py)
            bx, by = nx - x, ny - y
            h = np.clip((px * bx + py * by) / (bx * bx + by * by), 0, 1)
            d = np.hypot(px - bx * h, py - by * h)
            cracks = np.maximum(cracks, line(d, 0.002))
            x, y = nx % 1.0, ny % 1.0
            ang += rng.normal(0, 0.5)
    m *= 1.0 - 0.4 * cracks
    return mult(m * flecks(rng, 0.002, 0.1))


def sticks(rng):
    idx = np.floor(U * 4)
    tone = np.choose(idx.astype(int), [0.97, 1.05, 0.93, 1.02])
    gap = line(wrap_d((U * 4) % 1.0, 0.0), 0.03)
    grain = 1.0 + 0.04 * np.sin(VUP * 40 + idx * 3) + 0.03 * (noise(8, 30, rng) - 0.5)
    return mult(tone * grain * (1 - 0.3 * gap))


def cellophane(rng):
    streak = line(np.abs(((U + V) * 1.2) % 1.0 - 0.5), 0.05)
    rim = 1.0 - np.clip(edge_dist() / 0.1, 0, 1)
    return mult(1.0 + 0.35 * streak + 0.25 * rim)


def cheese(rng):
    m = np.full((N, N), 1.05)
    for _ in range(4):
        cx, cy = 0.2 + 0.6 * rng.random(), 0.2 + 0.6 * rng.random()
        r = 0.07 + 0.08 * rng.random()
        d = np.hypot(U - cx, V - cy)
        inner = np.hypot(U - cx - 0.03, V - cy + 0.03)
        hole = d < r
        m = np.where(hole, 0.72 + 0.2 * np.clip(inner / r, 0, 1), m)
        m *= 1.0 - 0.4 * line(np.abs(d - r), 0.006)
    return mult(m * fibres(rng, 0.03))


def felt_team(rng):
    strokes = 0.92 + 0.14 * noise(4, 22, rng)
    flutes = 0.97 + 0.04 * np.sin(U * 2 * math.pi * 6)
    corner = np.minimum(np.minimum(np.hypot(U, V), np.hypot(1 - U, V)), np.minimum(np.hypot(U, 1 - V), np.hypot(1 - U, 1 - V)))
    worn = np.clip((0.14 + 0.05 * noise(10, 10, rng) - corner) / 0.03, 0, 1)   # worn back to kraft on the corners
    return mult(strokes * flutes, worn)


def brick(rng):
    rows = 4
    r = np.floor(VUP * rows)
    ry = VUP * rows - r
    bx = (U * 2 + 0.5 * (r % 2)) % 1.0
    mortar = np.maximum(line(np.minimum(ry, 1 - ry), 0.05), line(np.minimum(bx, 1 - bx), 0.025))
    tone = 0.94 + 0.12 * noise(2, rows, rng)
    return mult(tone * fibres(rng, 0.05), mortar)


def leaves(rng):
    dx, dy = U - 0.5, V - 0.5
    top = (np.abs(dy) > np.abs(dx)) & (dy < 0)
    bottom = (np.abs(dy) > np.abs(dx)) & (dy >= 0)
    left = (np.abs(dx) >= np.abs(dy)) & (dx < 0)
    m = np.where(top, 1.14, np.where(bottom, 0.82, np.where(left, 1.02, 0.92)))
    folds = line(np.abs(np.abs(dx) - np.abs(dy)), 0.006)
    m *= 1.0 - 0.28 * folds
    m *= 1.0 - 0.3 * line(edge_dist(), 0.008)
    return mult(m * fibres(rng, 0.03))


def cap(rng):
    dots = np.zeros((N, N))
    for cx, cy, r in [(0.28, 0.3, 0.11), (0.72, 0.62, 0.13), (0.3, 0.78, 0.08), (0.75, 0.2, 0.07)]:
        dots = np.maximum(dots, np.hypot(U - cx, V - cy) < r)
    return mult(fibres(rng, 0.04) * (0.96 + 0.08 * fbm(3, rng, 3)), dots)


def stem(rng):
    return mult(0.97 + 0.07 * noise(10, 3, rng))


def crystal(rng):
    a = (U > V)
    b = (U + V > 1)
    m = np.where(a & b, 1.18, np.where(a, 0.95, np.where(b, 1.05, 0.85)))
    m *= 1.0 - 0.3 * (line(np.abs(U - V), 0.008) + line(np.abs(U + V - 1), 0.008))
    return mult(m)


def tnt_side(rng):
    band = (VUP > 0.38) & (VUP < 0.62)
    m = fibres(rng, 0.04) * (1.0 - 0.4 * (line(np.abs(VUP - 0.38), 0.008) + line(np.abs(VUP - 0.62), 0.008)))
    return mult(m, band.astype(float))


def bedrock(rng):
    layers = 2
    ly = (VUP * layers) % 1.0
    m = (0.9 + 0.1 * fbm(4, rng)) * (1.0 - 0.3 * line(np.minimum(ly, 1 - ly), 0.02))
    return mult(m)


def wall(rng):
    base = kraft_side(rng)[..., 0] * 2.0
    for cx, cy in [(0.15, 0.15), (0.85, 0.85)]:
        base *= 1.0 - 0.35 * line(np.hypot(U - cx, V - cy), 0.045)
    return mult(base)


def cardstock(rng):
    side = U + V > 1.0
    m = np.where(side, 1.06, 0.94) * (1.0 - 0.25 * line(np.abs(U + V - 1.0), 0.006))
    return mult(m * fibres(rng, 0.03))


def waves(rng, base, layer_cols, speeds):
    col = np.zeros((N, N, 3)) + np.array(base)
    for k, (lc, ph) in enumerate(zip(layer_cols, speeds)):
        w = VUP * 0.9 + 0.12 * np.sin(U * 2 * math.pi * (1 + k) + ph) + 0.05 * np.sin(U * 2 * math.pi * 3 + ph * 2)
        b = (w + 0.3 * k) % 1.0
        on = b > (0.45 if k == 0 else 0.7)
        shade = 1.0 - 0.22 * (1 - on) * (1.0 - np.clip(((0.45 if k == 0 else 0.7) - b) / 0.08, 0, 1))
        col = col * shade[..., None]
        col = np.where(on[..., None], np.array(lc), col)
    return col


def lava(rng):
    col = waves(rng, (0.80, 0.12, 0.06), [(1.0, 0.40, 0.06), (1.0, 0.72, 0.16)], [0.3, 2.1])
    glitter = flecks(rng, 0.004, 1.0) > 1.0
    col = np.where(glitter[..., None], np.array((1.0, 0.95, 0.7)), col)
    return absolute(col)


def water(rng):
    col = waves(rng, (0.13, 0.34, 0.72), [(0.22, 0.50, 0.88), (0.42, 0.70, 0.98)], [1.1, 3.0])
    return absolute(col, 0.82)


def scrap(_rng):
    img = Image.open(os.path.join(ROOT, "assets", "blocks", "scrap_paper.png")).convert("RGBA").resize((N, N), Image.LANCZOS)
    a = np.asarray(img).astype(float) / 255.0
    return absolute(a[..., :3])


def card_rim(rng):
    e = edge_dist()
    band = np.clip((e - 0.035) / 0.035, 0, 1) * (1 - np.clip((e - 0.08) / 0.07, 0, 1))
    m = fibres(rng, 0.06) * flecks(rng, 0.004, 0.15)
    m *= 1.0 + 0.14 * band * 0.6
    m *= 0.6 + 0.4 * np.clip(e / 0.035, 0, 1)                     # the cut card edge: a thin dark rim
    return mult(m)


def foil(rng):
    # crumpled: broken facets catching the light
    pts = rng.random((24, 2))
    best = np.full((N, N), 9.0)
    tone = np.ones((N, N))
    for p in pts:
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                d = np.hypot(U - p[0] - ox, V - p[1] - oy)
                closer = d < best
                best = np.where(closer, d, best)
                tone = np.where(closer, 0.82 + 0.36 * rng.random(), tone)
    return mult(tone * (0.95 + 0.1 * noise(20, 20, rng)))


def kraft_flute(rng):
    return mult((0.95 + 0.07 * (0.5 + 0.5 * np.sin(U * 2 * math.pi * 6))) * fibres(rng, 0.05))


def paint(rng):
    return mult(0.9 + 0.16 * noise(4, 30, rng))


MAKERS = {
    "paper": paper, "kraft_top": kraft_top, "kraft_side": kraft_side, "corrugated": corrugated,
    "felt_top": felt_top, "grass_side": grass_side, "stone_top": lambda r: stone(r, 0.0),
    "stone_side": lambda r: stone(r, 1.2), "sticks": sticks, "cellophane": cellophane, "cheese": cheese,
    "felt_team": felt_team, "brick": brick, "leaves": leaves, "cap": cap, "stem": stem, "crystal": crystal,
    "tnt_side": tnt_side, "bedrock": bedrock, "wall": wall, "cardstock": cardstock, "lava": lava,
    "water": water, "scrap": scrap, "card_rim": card_rim, "foil": foil, "kraft_flute": kraft_flute, "paint": paint,
}

if __name__ == "__main__":
    tiles = []
    for i, name in enumerate(LAYERS):
        rng = np.random.default_rng(1000 + i)
        t = MAKERS[name](rng)
        assert t.shape == (N, N, 4), name
        tiles.append((np.clip(t, 0, 1) * 255 + 0.5).astype(np.uint8))
    atlas = np.concatenate(tiles, axis=0)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(atlas, "RGBA").save(OUT, optimize=True)
    print("wrote", os.path.relpath(OUT, ROOT), "-", len(LAYERS), "layers of", N, "px")
