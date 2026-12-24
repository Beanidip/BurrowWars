#!/usr/bin/env python3
"""One corner for every window: re-cuts the corners of the paper panels in
assets/ui/office_supply/ (kraft board, index card, graph paper, cutting mat,
manila folder) and the menu's picture cards to the same rounded shape.

The art itself is untouched but for those corners. A corner that was rounder is
filled in from the paper right beside it, one that was squarer or clipped is cut
back to show the baked shadow. Safe to run again: it always lands on RADIUS.

    python3 tools/round_panels.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RADIUS = 7.0        # px on screen (the panels are drawn 1:1)
PAPER = "assets/ui/office_supply/"
# file -> (transparent border the shadow is baked into, art px per screen px)
PANELS = {PAPER + "panel_kraft_cardboard.png": (8, 1.0), PAPER + "panel_ruled_index_card.png": (8, 1.0),
          PAPER + "panel_graph_paper.png": (8, 1.0), PAPER + "panel_teal_cutting_mat.png": (8, 1.0),
          PAPER + "panel_manila_cardstock.png": (8, 1.0),
          "assets/ui/burrow_masthead.png": (0, 0.867)}     # (Free Build's picture, 104 px of art shown 120 tall)


def coverage(n: int, pad: int, r: float) -> np.ndarray:
    """How much of each pixel of an n x n top-left corner the rounded sheet covers (0..1)."""
    s = 8
    at = (np.arange(n * s) + 0.5) / s - pad
    x, y = np.meshgrid(at, at)
    inside = (x >= 0) & (y >= 0) & ~((x < r) & (y < r) & ((x - r) ** 2 + (y - r) ** 2 > r * r))
    return inside.reshape(n, s, n, s).mean(axis=(1, 3))


def corner(a: np.ndarray, pad: int, r: float) -> None:
    """Re-cut the top-left corner of `a` (float RGBA, 0..1) in place."""
    n = pad + int(np.ceil(r)) + 14
    c = a[:n, :n].copy()
    solid = c[..., 3] > 0.985
    m = coverage(n, pad, r)
    rim = np.zeros_like(solid)      # (fill from the sheet's own margin, not from a printed line further in)
    rim[:pad + 3, :] = True
    rim[:, :pad + 3] = True
    ys, xs = np.nonzero(solid & rim)
    oy, ox = np.nonzero(~solid)
    for y in range(n):
        for x in range(n):
            if m[y, x] >= 1.0 and solid[y, x]:
                continue
            paper = c[y, x] if solid[y, x] else None
            if paper is None and len(ys):
                k = np.argmin((ys - y) ** 2 + (xs - x) ** 2)
                paper = c[ys[k], xs[k]]
            if paper is None:
                continue
            if pad == 0:
                under = np.zeros(4)
            elif not solid[y, x] and m[y, x] <= 0.0:
                continue            # (already shadow, and still is)
            else:
                k = np.argmin((oy - y) ** 2 + (ox - x) ** 2)
                under = c[oy[k], ox[k]].copy()
                under[:3] = 0.0
                under[3] = min(under[3], 0.35)
            w = m[y, x]
            alpha = w + under[3] * (1 - w)
            rgb = (paper[:3] * w + under[:3] * under[3] * (1 - w)) / max(alpha, 1e-6)
            a[y, x] = [*rgb, alpha]


def recut(path: str, pad: int, scale: float) -> None:
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).astype(np.float64) / 255.0
    for fy in (1, -1):
        for fx in (1, -1):
            corner(a[::fy, ::fx], pad, RADIUS * scale)
    Image.fromarray((np.clip(a, 0, 1) * 255.0 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)
    print("re-cut", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    for name, (pad, scale) in PANELS.items():
        recut(os.path.join(ROOT, name), pad, scale)
