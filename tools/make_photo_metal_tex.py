#!/usr/bin/env python3
"""Photo level: worn old brass for the tools in the player's hands (the
Tinker Wrench, the pick's head). Made here, not from a photo.

Writes assets/photo/hand/, 512x512, tiling both ways:
  brass_worn_albedo.png  what the years did to the colour: tarnish in broad
                         dull blotches, dark pits, bright scratches (it
                         multiplies the sculpt's own brass)
  brass_worn_rough.png   roughness: tarnish and pits dull, scratches and
                         rubbed patches bright
  brass_worn_normal.png  the scratches' grooves, the pits, a cast grain

Run: python3 tools/make_photo_metal_tex.py     (needs Pillow and numpy)"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "photo", "hand")
N = 512


def wrap_blur(a, r):
    p = int(r * 3) + 2
    big = np.pad(a, p, mode="wrap")
    out = np.asarray(Image.fromarray((np.clip(big, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0
    return out[p:-p, p:-p]


def tile_noise(rng, cells):
    g = rng.random((cells, cells)).astype(np.float32)
    big = np.pad(g, 2, mode="wrap")
    im = Image.fromarray((big * 255).astype(np.uint8)).resize(((cells + 4) * N // cells, (cells + 4) * N // cells), Image.BICUBIC)
    a = np.asarray(im, dtype=np.float32) / 255.0
    o = 2 * N // cells
    return a[o:o + N, o:o + N]


def lines(rng, count, long, wide, spread):
    """Scratches: thin straight lines, mostly one way (0..1, tiling)."""
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.random() * N, rng.random() * N
        ang = rng.normal(0.35, spread)
        ln = long * (0.3 + rng.random())
        dx, dy = math.cos(ang) * ln * 0.5, math.sin(ang) * ln * 0.5
        v = int(255 * (0.35 + 0.65 * rng.random()))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d.line([x - dx + ox, y - dy + oy, x + dx + ox, y + dy + oy], fill=v, width=wide)
    return np.asarray(im, dtype=np.float32) / 255.0


def main():
    rng = np.random.default_rng(23)
    # tarnish: broad blotches, broken up at a finer scale
    blot = tile_noise(rng, 4) * 0.6 + tile_noise(rng, 9) * 0.3 + tile_noise(rng, 24) * 0.1
    tarnish = np.clip((blot - 0.42) * 3.2, 0.0, 1.0)
    # pits: sparse small dents, more of them in the tarnish
    seed = rng.random((N, N)).astype(np.float32)
    pits = wrap_blur((seed > 0.9988 - 0.0016 * tarnish).astype(np.float32), 1.1)
    pits = np.clip(pits * 9.0, 0.0, 1.0)
    # scratches: many fine ones, a few deep
    fine = wrap_blur(lines(rng, 900, 70.0, 1, 0.5), 0.45)
    deep = wrap_blur(lines(rng, 60, 150.0, 2, 0.9), 0.6)
    scratch = np.clip(fine * 0.8 + deep, 0.0, 1.0)
    grain = wrap_blur(rng.random((N, N)).astype(np.float32), 0.8)
    grain = np.clip((grain - 0.5) * 2.6 + 0.5, 0.0, 1.0)
    # colour: dulled and browned by tarnish, pits near black, scratches back to bright metal
    shade = 0.92 - 0.4 * tarnish + (grain - 0.5) * 0.08
    shade = shade * (1.0 - 0.75 * pits) + scratch * 0.22 * (0.4 + 0.6 * tarnish)
    tint = np.stack([np.ones_like(shade), 1.0 - 0.1 * tarnish, 1.0 - 0.22 * tarnish], -1)   # (tarnish browns it: less green, much less blue)
    albedo = np.clip(shade[..., None] * tint, 0.0, 1.0)
    rough = np.clip(0.46 + 0.3 * tarnish + 0.3 * pits - 0.22 * scratch + (grain - 0.5) * 0.12, 0.12, 1.0)
    height = grain * 0.12 - pits * 0.7 - scratch * 0.45
    height = wrap_blur(height * 0.5 + 0.5, 0.5)
    gx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    gy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    k = 7.0
    n = np.stack([-gx * k, gy * k, np.ones_like(gx)], -1)      # (OpenGL-style green: up)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((albedo * 255).astype(np.uint8)).save(os.path.join(OUT, "brass_worn_albedo.png"))
    Image.fromarray((rough * 255).astype(np.uint8)).save(os.path.join(OUT, "brass_worn_rough.png"))
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "brass_worn_normal.png"))
    print("albedo mean %.2f  rough mean %.2f  tarnished %.0f%%" % (float(albedo.mean()), float(rough.mean()), 100.0 * float((tarnish > 0.5).mean())))


main()
