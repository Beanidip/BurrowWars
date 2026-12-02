#!/usr/bin/env python3
"""Paper props for the papercraft diorama (experimental branch).

  assets/props/cloud_<n>.png   layered paper-cutout clouds: two or three
                               lobed cut-outs stacked, the back ones a shade
                               bluer, each dropping a soft shadow on the one
                               behind; a punched hole at the top for the string.
  assets/props/chip_<n>.png    cardboard fragments and paper chips for the
                               mining and breaking bursts (white: tinted in
                               the game to the block's colour).

    python3 tools/paper_props.py
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "props")


def lobes(rnd, w, h, n):
    """A cloud outline as a set of overlapping circles along a flat bottom."""
    out = []
    for i in range(n):
        t = (i + 0.5) / n
        r = h * (0.22 + 0.2 * math.sin(t * math.pi)) * rnd.uniform(0.85, 1.15)
        out.append((w * (0.12 + 0.76 * t), h * 0.68 - r * 0.55, r))
    return out


def layer(size, circles, base_y, fill):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x, y, r in circles:
        d.ellipse((x - r, y - r, x + r, y + r), fill=fill)
    xs = [x for x, _, _ in circles]
    d.rectangle((min(xs), min(y for _, y, _ in circles), max(xs), base_y), fill=fill)
    return img


def cloud(seed, w=512, h=288):
    rnd = random.Random(seed)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shades = [(206, 222, 238, 255), (232, 240, 248, 255), (252, 252, 248, 255)]
    for k, fill in enumerate(shades):
        inset = k * 0.07
        circles = lobes(rnd, w * (1 - inset * 2), h, rnd.randint(4, 6))
        circles = [(x + w * inset, y + k * h * 0.06, r * (1 - k * 0.08)) for x, y, r in circles]
        piece = layer((w, h), circles, h * 0.8 - k * h * 0.04, fill)
        shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        shadow.paste((60, 70, 96, 90), (0, 0), piece.getchannel("A"))
        shadow = shadow.transform((w, h), Image.AFFINE, (1, 0, -6, 0, 1, -8)).filter(ImageFilter.GaussianBlur(5))
        canvas.alpha_composite(shadow)
        # a darker cut rim round each piece
        rim = piece.getchannel("A").filter(ImageFilter.FIND_EDGES).point(lambda v: 150 if v > 40 else 0)
        canvas.alpha_composite(piece)
        canvas.paste(tuple(int(c * 0.8) for c in fill[:3]) + (255,), (0, 0), rim)
    # paper grain
    noise = Image.effect_noise((w, h), 10).convert("L").point(lambda v: 236 + (v - 128) // 12)
    r, g, b, a = canvas.split()
    r = Image.composite(Image.eval(r, lambda v: v), r, a)
    canvas = Image.merge("RGBA", (r, g, b, a))
    px = canvas.load()
    npx = noise.load()
    for y in range(h):
        for x in range(w):
            p = px[x, y]
            if p[3]:
                k = npx[x, y] / 255
                px[x, y] = (int(p[0] * k), int(p[1] * k), int(p[2] * k), p[3])
    # the punched hole the string goes through
    d = ImageDraw.Draw(canvas)
    top = min(y for y in range(h) if canvas.getpixel((w // 2, y))[3] > 0)
    d.ellipse((w // 2 - 6, top + 12, w // 2 + 6, top + 24), fill=(0, 0, 0, 0))
    return canvas


def chip(seed, size=64):
    """A torn scrap of card: a ragged polygon, a lighter torn edge, a fluted band."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    n = rnd.randint(5, 8)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.3, 0.3)
        r = size * rnd.uniform(0.28, 0.46)
        pts.append((size / 2 + math.cos(a) * r, size / 2 + math.sin(a) * r))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(255, 255, 255, 255))
    if seed % 2 == 0:   # cardboard: a band of flutes across it
        for x in range(0, size, 6):
            d.line([(x, size * 0.35), (x + 3, size * 0.65)], fill=(200, 200, 200, 255), width=2)
    d.line(pts + [pts[0]], fill=(176, 176, 176, 255), width=3)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(3):
        cloud(11 + i * 7).save(os.path.join(OUT, "cloud_%d.png" % i))
    for i in range(4):
        chip(3 + i).save(os.path.join(OUT, "chip_%d.png" % i))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
