#!/usr/bin/env python3
"""Photo level: the strand map for the first-person forearm's fur
(assets/shaders/rat_fur_fine.gdshader). Made here, not from a photo.

Writes assets/photo/hand/fur_strands.png, 512x512, tiling both ways; the
strands run along v (down the arm):
  R  how high each hair reaches (0 skin .. 1 the longest tips): a shell at
     height h keeps the texels above h, so a strand thins toward its tip
  G  each hair's own shade
  B  broad clumps a little lighter or darker than their neighbours

Run: python3 tools/make_photo_fur_tex.py     (needs Pillow and numpy)"""
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "photo", "hand")
N = 512
STRANDS = 5200
LEVELS = 6


def wrap_blur(a, r):
    """Gaussian blur of a tiling picture (so it still tiles)."""
    p = int(r * 3) + 2
    big = np.pad(a, p, mode="wrap")
    out = np.asarray(Image.fromarray((np.clip(big, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0
    return out[p:-p, p:-p]


def tile_noise(rng, cells):
    """Smooth tiling noise, 0..1."""
    g = rng.random((cells, cells)).astype(np.float32)
    big = np.pad(g, 2, mode="wrap")
    im = Image.fromarray((big * 255).astype(np.uint8)).resize(((cells + 4) * N // cells, (cells + 4) * N // cells), Image.BICUBIC)
    a = np.asarray(im, dtype=np.float32) / 255.0
    o = 2 * N // cells
    return a[o:o + N, o:o + N]


def main():
    rng = np.random.default_rng(11)
    reach = Image.new("L", (N, N), 0)
    shade = Image.new("L", (N, N), 0)
    # the coat combs one way, with a slow drift from side to side
    drift = tile_noise(rng, 4)
    hairs = []
    for _ in range(STRANDS):
        x, y = rng.random() * N, rng.random() * N
        ang = (drift[int(y) % N, int(x) % N] - 0.5) * 0.5 + rng.normal(0.0, 0.07)
        hairs.append((x, y, ang, 46.0 + rng.random() * 70.0, 1.6 + rng.random() * 1.9, 0.42 + 0.58 * rng.random() ** 0.8, 0.45 + 0.55 * rng.random()))
    hairs.sort(key=lambda s: s[5])            # (the tall ones over the short)
    for level in range(LEVELS):
        layer = Image.new("L", (N, N), 0)
        d = ImageDraw.Draw(layer)
        k = level / float(LEVELS - 1)         # 0 the whole strand, low .. 1 only its core, at full height
        for (x, y, ang, length, width, top, tone) in hairs:
            ln = length * (1.0 - 0.45 * k)
            w = max(1.0, width * (1.0 - 0.7 * k))
            dx, dy = math.sin(ang) * ln * 0.5, math.cos(ang) * ln * 0.5
            v = int(255 * top * (0.3 + 0.7 * k))
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    if -ln < x + ox < N + ln and -ln < y + oy < N + ln:
                        d.line([x - dx + ox, y - dy + oy, x + dx + ox, y + dy + oy], fill=v, width=int(round(w)))
        reach = ImageChops.lighter(reach, layer)
    d = ImageDraw.Draw(shade)
    for (x, y, ang, length, width, top, tone) in hairs:
        dx, dy = math.sin(ang) * length * 0.5, math.cos(ang) * length * 0.5
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -length < x + ox < N + length and -length < y + oy < N + length:
                    d.line([x - dx + ox, y - dy + oy, x + dx + ox, y + dy + oy], fill=int(255 * tone), width=int(round(width + 1.0)))
    r = np.asarray(reach, dtype=np.float32) / 255.0
    # the undercoat: short dense fuzz wherever no long hair lies
    fuzz = wrap_blur(rng.random((N, N)).astype(np.float32), 0.7)
    fuzz = np.clip((fuzz - 0.5) * 3.0 + 0.5, 0, 1) * 0.3 + 0.08
    r = np.maximum(wrap_blur(r, 0.55) ** 1.7, fuzz)     # (most hairs stop short: the coat thins toward its tips)
    g = np.asarray(shade, dtype=np.float32) / 255.0
    g = np.where(g > 0.0, g, 0.6)
    g = wrap_blur(g, 0.5)
    b = np.clip((tile_noise(rng, 8) - 0.5) * 1.6 + 0.5, 0, 1)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(np.stack([r, g, b], -1), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "fur_strands.png"))
    for h in (0.25, 0.5, 0.75, 0.95):
        print("shell %.2f keeps %.0f%%" % (h, 100.0 * float((r > h).mean())))


main()
