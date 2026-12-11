#!/usr/bin/env python3
"""Bakes the Photo look's PBR texture strips (docs/PHOTOREALISM.md).

  python3 tools/make_pbr_textures.py      -> assets/photo/pbr_a.png, pbr_b.png

Two vertical strips of LAYERS tileable squares (SIZE px, one tile = 2 blocks):
  pbr_a  rgb = albedo multiplier / 2 (0.5 = the block's own colour), a = height
  pbr_b  rg  = tangent-space normal, b = roughness, a = ambient occlusion
PhotoTex (scripts/world/photo_tex.gd) cuts them into two Texture2DArrays.
Layer order = PhotoTex.LAYER names. Everything is made from seeded noise, so
the output is the same on every run.
"""
import os
import numpy as np
from PIL import Image

SIZE = 256
N = SIZE
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "photo")
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N


def fnoise(beta, seed, ax=1.0, ay=1.0):
    """Periodic fractal noise in 0..1 (1/f^beta); ax, ay > 1 squash that axis."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((N, N)))
    fy = np.fft.fftfreq(N)[:, None] * ay
    fx = np.fft.fftfreq(N)[None, :] * ax
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1.0
    f = f / k ** beta
    f[0, 0] = 0
    a = np.real(np.fft.ifft2(f))
    lo, hi = np.percentile(a, [0.5, 99.5])
    return np.clip((a - lo) / (hi - lo), 0, 1).astype(np.float32)


def voronoi(n, seed, jitter=0.9):
    """Periodic cells: (distance to nearest point, gap to the 2nd, a random value per cell), cell size 1."""
    r = np.random.default_rng(seed)
    gx, gy = np.meshgrid(np.arange(n), np.arange(n))
    px = (gx + 0.5 + (r.random((n, n)) - 0.5) * jitter).ravel() / n
    py = (gy + 0.5 + (r.random((n, n)) - 0.5) * jitter).ravel() / n
    val = r.random(n * n).astype(np.float32)
    d1 = np.full((N, N), 9.0, np.float32)
    d2 = np.full((N, N), 9.0, np.float32)
    v = np.zeros((N, N), np.float32)
    for i in range(n * n):
        dx = np.abs(xx - px[i]); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(yy - py[i]); dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy) * n
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        v = np.where(closer, val[i], v)
        d1 = np.where(closer, d, d1)
    return d1, d2 - d1, v


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grey(m):
    return np.stack([m, m, m], -1)


def tint(m, rgb):
    return m[..., None] * np.array(rgb, np.float32)


# Each layer returns (albedo multiplier (N,N,3) around 1, height 0..1, roughness 0..1, bump strength)
def plaster():
    h = 0.5 * fnoise(1.8, 1) + 0.5 * fnoise(0.6, 2)
    return grey(0.94 + 0.12 * fnoise(1.4, 3)), h, 0.82 + 0.1 * fnoise(1.0, 4), 0.5


def cardboard():
    flute = 0.5 + 0.5 * np.sin(xx * 2 * np.pi * 20)             # the corrugation showing through the liner
    fibre = fnoise(1.1, 10, ax=1.0, ay=9.0)                      # long paper fibres
    blot = fnoise(2.2, 11)
    h = 0.34 * flute + 0.4 * fibre + 0.26 * fnoise(0.8, 12)
    m = 0.86 + 0.2 * blot + 0.1 * (fibre - 0.5) - 0.05 * flute
    fleck = sstep(0.93, 0.99, fnoise(0.3, 13))
    m = m * (1 - 0.3 * fleck)
    return tint(m, (1.0, 0.985, 0.95)), h, 0.74 + 0.16 * fibre, 0.9


def soil():
    d1, gap, v = voronoi(14, 20)
    pebble = sstep(0.55, 0.1, d1) * (v > 0.62)
    clod = fnoise(1.7, 21)
    h = 0.55 * clod + 0.25 * fnoise(0.7, 22) + 0.3 * pebble
    damp = sstep(0.45, 0.7, fnoise(2.4, 23))
    m = 0.7 + 0.5 * clod - 0.22 * damp
    m = m * (1 + 0.5 * pebble * (v - 0.5))
    return tint(m, (1.0, 0.96, 0.9)), np.clip(h, 0, 1), 0.92 - 0.42 * damp + 0.05 * pebble, 1.3


def stone():
    d1, gap, v = voronoi(5, 30)
    crack = sstep(0.1, 0.0, gap)
    rough_n = fnoise(1.9, 31)
    # (shallow, soft-edged cracks: deep ones light up like chalk lines when a lamp grazes a wall)
    h = np.clip(0.55 * rough_n + 0.35 * fnoise(1.0, 32) + 0.12 * v - 0.22 * crack, 0, 1)
    moss = sstep(0.55, 0.8, fnoise(2.3, 33)) * sstep(0.6, 0.3, h)
    m = grey(0.8 + 0.3 * rough_n + 0.12 * (v - 0.5) - 0.3 * crack)
    m = m * (1 - moss[..., None]) + tint(moss * 0.8, (0.62, 0.95, 0.42))
    return m, h, 0.72 + 0.2 * rough_n + 0.08 * moss, 1.2


def metal():
    brush = fnoise(0.9, 40, ax=14.0, ay=1.0)                    # brushed along x
    dent = fnoise(2.6, 41)
    tarnish = sstep(0.5, 0.8, fnoise(2.1, 42))
    scratch = sstep(0.9, 0.98, fnoise(0.5, 43, ax=1.0, ay=22.0))
    h = 0.45 * dent + 0.35 * brush + 0.2 * scratch
    m = grey(0.95 + 0.12 * brush + 0.14 * scratch) * (1 - tint(tarnish * 0.3, (0.55, 0.75, 1.0)))
    return m, h, 0.26 + 0.2 * brush + 0.3 * tarnish - 0.1 * scratch, 0.5


def wood():
    grain = fnoise(1.2, 50, ax=22.0, ay=1.0)                    # grain runs along y
    wave = fnoise(2.4, 51, ax=3.0, ay=1.0)
    ring = 0.5 + 0.5 * np.sin((xx * 9 + wave * 2.2) * 2 * np.pi)
    seam = sstep(0.012, 0.0, np.abs(((xx * 2) % 1.0) - 0.5) - 0.488 + 0.5 - 0.5)   # plank seams, 2 a tile
    seam = sstep(0.02, 0.0, np.minimum(xx % 0.5, 0.5 - xx % 0.5))
    h = np.clip(0.5 * grain + 0.3 * ring + 0.2 * fnoise(0.7, 52) - 0.6 * seam, 0, 1)
    m = 0.78 + 0.26 * ring * grain + 0.16 * (grain - 0.5) - 0.35 * seam
    return tint(m, (1.0, 0.95, 0.86)), h, 0.5 + 0.22 * grain + 0.2 * seam, 0.8


def cheese():
    d1, gap, v = voronoi(6, 60, 1.0)
    rad = 0.12 + 0.3 * v
    hole = sstep(rad, rad * 0.55, d1) * (v > 0.3)
    wax = fnoise(2.2, 61)
    h = np.clip(0.75 + 0.15 * wax + 0.1 * fnoise(0.9, 62) - 0.7 * hole, 0, 1)
    m = 0.97 + 0.08 * wax - 0.26 * hole
    return tint(m, (1.0, 0.97, 0.88)) , h, 0.42 + 0.14 * wax + 0.2 * hole, 1.0


def felt():
    fib = 0.5 * fnoise(0.35, 70, ax=1.0, ay=4.0) + 0.5 * fnoise(0.35, 71, ax=4.0, ay=1.0)
    pill = fnoise(1.6, 72)
    h = 0.7 * fib + 0.3 * pill
    return grey(0.84 + 0.22 * fib + 0.1 * pill), h, np.full((N, N), 0.97, np.float32), 1.0


def brick():
    rows, cols = 8, 4
    row = np.floor(yy * rows)
    u = (xx * cols + 0.5 * (row % 2)) % 1.0
    vv = (yy * rows) % 1.0
    r = np.random.default_rng(80)
    per = r.random((rows, cols)).astype(np.float32)
    col_i = (np.floor(xx * cols + 0.5 * (row % 2)) % cols).astype(int)
    val = per[row.astype(int), col_i]
    edge = np.minimum(np.minimum(u, 1 - u) * (rows / cols) * 2.0, np.minimum(vv, 1 - vv))
    mortar = sstep(0.11, 0.05, edge)
    face = fnoise(1.3, 81)
    pit = sstep(0.8, 0.95, fnoise(0.6, 82))
    h = np.clip((0.62 + 0.2 * face + 0.14 * (val - 0.5) - 0.2 * pit) * (1 - mortar) + 0.22 * mortar * (0.6 + 0.4 * fnoise(0.5, 83)), 0, 1)
    m = grey((0.82 + 0.3 * (val - 0.5) + 0.2 * face - 0.15 * pit) * (1 - mortar)) + tint(mortar, (1.1, 1.08, 1.02)) * 0.92
    return m, h, 0.8 + 0.1 * face + 0.08 * mortar, 1.3


def cobble():
    d1, gap, v = voronoi(6, 90, 0.75)
    joint = sstep(0.16, 0.03, gap)
    dome = sstep(0.0, 0.5, gap)
    face = fnoise(1.6, 91)
    h = np.clip(0.3 + 0.5 * dome + 0.16 * face + 0.1 * (v - 0.5) - 0.3 * joint, 0, 1)
    m = grey((0.8 + 0.34 * (v - 0.5) + 0.2 * face) * (1 - 0.45 * joint))
    return m, h, 0.62 + 0.16 * face + 0.14 * joint, 1.5


def mat():
    scratch = sstep(0.86, 0.97, fnoise(0.45, 100, ax=1.0, ay=30.0)) + sstep(0.88, 0.97, fnoise(0.45, 101, ax=30.0, ay=2.0))
    scratch = np.clip(scratch, 0, 1)
    fine = np.minimum(np.abs(((xx * 8) % 1.0) - 0.5), np.abs(((yy * 8) % 1.0) - 0.5))
    line = sstep(0.47, 0.492, 0.5 - fine) * 0 + sstep(0.03, 0.012, 0.5 - np.maximum(np.abs(((xx * 8) % 1.0) - 0.5), np.abs(((yy * 8) % 1.0) - 0.5)))
    tex = fnoise(0.5, 102)
    h = np.clip(0.6 + 0.12 * tex - 0.4 * scratch, 0, 1)
    m = grey(0.94 + 0.08 * fnoise(2.0, 103) + 0.26 * scratch + 0.3 * line)
    return m, h, 0.46 + 0.1 * tex + 0.28 * scratch, 0.45


def crystal():
    d1, gap, v = voronoi(4, 110, 1.0)
    d1b, gapb, vb = voronoi(9, 111, 1.0)
    h = np.clip(0.5 * v + 0.3 * vb + 0.2 * sstep(0.0, 0.25, gap), 0, 1)
    vein = sstep(0.05, 0.0, gapb)
    m = grey(0.85 + 0.3 * (v - 0.5) + 0.25 * vein)
    return m, h, 0.1 + 0.12 * vb, 1.4


def moss():
    blade = fnoise(0.3, 120)
    clump = fnoise(1.9, 121)
    h = np.clip(0.55 * blade + 0.45 * clump, 0, 1)
    m = 0.62 + 0.5 * clump + 0.22 * (blade - 0.5)
    dry = sstep(0.62, 0.85, fnoise(2.2, 122))
    m3 = tint(m, (1.0, 1.0, 0.92)) * (1 - dry[..., None] * 0.25) + tint(dry * 0.22, (1.0, 0.85, 0.4))
    return m3, h, np.full((N, N), 0.95, np.float32), 1.5


def cap():
    mott = fnoise(2.4, 130)
    pore = sstep(0.8, 0.95, fnoise(0.5, 131))
    h = np.clip(0.6 + 0.3 * mott - 0.2 * pore, 0, 1)
    return grey(0.9 + 0.18 * mott - 0.12 * pore), h, 0.34 + 0.2 * mott, 0.5


def obsidian():
    d1, gap, v = voronoi(3, 140, 1.0)
    chip = sstep(0.0, 0.6, d1) * 0.5 + 0.5 * fnoise(2.6, 141)
    edge = sstep(0.06, 0.0, gap)
    h = np.clip(chip - 0.15 * edge, 0, 1)
    # (chipped edges catch a little light; anything stronger reads as chalk lines on a dark wall)
    return grey(0.9 + 0.2 * fnoise(2.0, 142) + 0.1 * edge), h, 0.1 + 0.2 * fnoise(1.5, 143) + 0.3 * edge, 0.9


def concrete():
    base = fnoise(1.5, 150)
    pit = sstep(0.84, 0.96, fnoise(0.4, 151))
    stain = sstep(0.5, 0.85, fnoise(2.6, 152, ax=4.0, ay=1.0))
    h = np.clip(0.6 + 0.25 * base - 0.5 * pit, 0, 1)
    return grey(0.9 + 0.16 * base - 0.2 * pit - 0.18 * stain), h, 0.8 + 0.12 * base - 0.12 * stain, 0.8


LAYERS = [plaster, cardboard, soil, stone, metal, wood, cheese, felt, brick, cobble, mat, crystal, moss, cap, obsidian, concrete]


def main():
    a = np.zeros((N * len(LAYERS), N, 4), np.uint8)
    b = np.zeros((N * len(LAYERS), N, 4), np.uint8)
    for i, fn in enumerate(LAYERS):
        m, h, r, bump = fn()
        h = h.astype(np.float32)
        r = np.clip(np.asarray(r, np.float32) * np.ones((N, N), np.float32), 0.03, 1)
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * N
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * N
        k = bump * 0.022
        nx, ny = -dx * k, -dy * k
        nl = np.sqrt(nx * nx + ny * ny + 1)
        blur = (h + np.roll(h, 3, 0) + np.roll(h, -3, 0) + np.roll(h, 3, 1) + np.roll(h, -3, 1)
                + np.roll(h, 7, 0) + np.roll(h, -7, 0) + np.roll(h, 7, 1) + np.roll(h, -7, 1)) / 9.0
        ao = np.clip(1.0 - np.clip(blur - h, 0, 1) * 3.0 * bump, 0.35, 1)
        s = slice(i * N, (i + 1) * N)
        a[s, :, :3] = np.clip(m * 0.5, 0, 1) * 255 + 0.5
        a[s, :, 3] = h * 255 + 0.5
        b[s, :, 0] = (nx / nl * 0.5 + 0.5) * 255 + 0.5
        b[s, :, 1] = (ny / nl * 0.5 + 0.5) * 255 + 0.5
        b[s, :, 2] = r * 255 + 0.5
        b[s, :, 3] = ao * 255 + 0.5
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(a, "RGBA").save(os.path.join(OUT, "pbr_a.png"), optimize=True)
    Image.fromarray(b, "RGBA").save(os.path.join(OUT, "pbr_b.png"), optimize=True)
    print("wrote", len(LAYERS), "layers,", N, "px")


if __name__ == "__main__":
    main()
