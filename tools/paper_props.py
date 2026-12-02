#!/usr/bin/env python3
"""Paper props for the papercraft diorama (experimental branch).

  assets/props/cloud_<n>.png   layered paper-cutout clouds: two or three
                               lobed cut-outs stacked, the back ones a shade
                               bluer, each dropping a soft shadow on the one
                               behind; a punched hole at the top for the string.
  assets/props/banner_<team>.png  team banners: a felt swallowtail flag in the
                               team colour with a gold border and a cheese
                               emblem, hung from a wooden rod.
  assets/props/flower_<n>.png  felt flowers on a paper stem, white cut edge.
  assets/props/tuft_<n>.png    a tuft of layered cut-paper grass blades.
  assets/blocks/scrap_paper.png  the scrap block's original picture remade as
                               cut paper and foil (read by the terrain shader).
  assets/props/burst.png       a comic-book explosion starburst.
  assets/props/tree_<n>.png    backdrop trees: faceted folded-card crowns
                               (low-poly, each facet its own shade) on a
                               cardboard trunk, and a layered paper pine.
  assets/props/chip_<n>.png    cardboard fragments and paper chips (0-3),
                               a curled scrap (4) and torn fibres (5) for the
                               mining and breaking bursts (white: tinted in
                               the game to the block's colour).

    python3 tools/paper_props.py
"""
import math
import os
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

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


def outline(img, px=4, color=(252, 250, 244, 255), edge=(120, 104, 96, 255)):
    """A thin white sticker edge round a cut-out, with a faint grey cut line."""
    a = img.getchannel("A").point(lambda v: 255 if v > 60 else 0)
    big = a.filter(ImageFilter.MaxFilter(px * 2 + 1))
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(edge, (0, 0), big.filter(ImageFilter.MaxFilter(3)))
    out.paste(color, (0, 0), big)
    out.alpha_composite(img)
    return out


def felt_grain(img, amount=14):
    noise = Image.effect_noise(img.size, amount).convert("L")
    r, g, b, a = img.split()
    k = noise.point(lambda v: 225 + (v - 128) // 4)
    r, g, b = (ImageChops.multiply(c, k) for c in (r, g, b))
    out = Image.merge("RGBA", (r, g, b, a))
    return out


def banner(team, w=200, h=420):
    col = [(44, 78, 178, 255), (196, 44, 40, 255)][team]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    body = [(18, 30), (w - 18, 30), (w - 18, h - 20), (w // 2, h - 86), (18, h - 20)]
    d.polygon(body, fill=(232, 178, 52, 255))                 # gold border
    inner = [(32, 40), (w - 32, 40), (w - 32, h - 52), (w // 2, h - 108), (32, h - 52)]
    d.polygon(inner, fill=col)
    # the cheese emblem: a wedge with holes
    cx, cy = w // 2, 170
    wedge = [(cx - 52, cy + 34), (cx + 54, cy + 34), (cx + 54, cy - 18), (cx - 20, cy - 40)]
    d.polygon(wedge, fill=(250, 206, 60, 255))
    d.polygon([(cx - 20, cy - 40), (cx + 54, cy - 18), (cx + 40, cy - 30), (cx - 14, cy - 46)], fill=(255, 226, 120, 255))
    for hx, hy, r in ((cx - 20, cy + 12, 9), (cx + 22, cy + 2, 12), (cx + 34, cy + 24, 6)):
        d.ellipse((hx - r, hy - r, hx + r, hy + r), fill=(214, 160, 40, 255))
    img = felt_grain(img)
    d = ImageDraw.Draw(img)
    # the wooden rod it hangs from, and its cord
    d.rounded_rectangle((4, 18, w - 4, 38), radius=8, fill=(150, 98, 54, 255), outline=(98, 62, 32, 255), width=3)
    d.line([(20, 20), (w // 2, 0), (w - 20, 20)], fill=(80, 60, 44, 255), width=4)
    return img


def flower(seed, size=128):
    rnd = random.Random(seed)
    petal = [(232, 72, 92, 255), (150, 92, 214, 255), (250, 160, 196, 255), (80, 130, 230, 255)][seed % 4]
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = size // 2, size * 0.36
    d.line([(cx, cy), (cx + rnd.randint(-6, 6), size - 6)], fill=(64, 132, 56, 255), width=7)
    d.ellipse((cx - 2, size * 0.62, cx + 28, size * 0.74), fill=(84, 160, 70, 255))     # a leaf
    n = rnd.choice([5, 6])
    for i in range(n):
        a = 2 * math.pi * i / n
        px, py = cx + math.cos(a) * 20, cy + math.sin(a) * 20
        d.ellipse((px - 16, py - 16, px + 16, py + 16), fill=petal)
    d.ellipse((cx - 11, cy - 11, cx + 11, cy + 11), fill=(250, 206, 60, 255))
    return outline(felt_grain(img), 3)


def tuft(seed, size=128):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for k, shade in enumerate([(70, 128, 52, 255), (98, 162, 62, 255), (128, 188, 76, 255)]):
        for i in range(4):
            bx = size * (0.15 + 0.7 * rnd.random())
            tip = (bx + rnd.uniform(-22, 22), size * rnd.uniform(0.08, 0.4) + k * 8)
            d.polygon([(bx - 9, size - 4), (bx + 9, size - 4), tip], fill=shade)
    return outline(img, 2)


def burst(size=256):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size / 2
    for r_out, r_in, col in ((124, 76, (210, 40, 30, 255)), (100, 60, (250, 190, 40, 255)), (64, 36, (255, 250, 232, 255))):
        pts = []
        for i in range(24):
            a = math.pi * i / 12
            r = r_out if i % 2 == 0 else r_in
            r *= 0.85 + 0.3 * ((i * 37) % 7) / 7
            pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
        d.polygon(pts, fill=col)
    return outline(img, 3)


def faceted_crown(d, cx, cy, r, base, rnd):
    """A folded-card ball: a ring of triangular facets round a centre, each its own shade."""
    n = 9
    rim = []
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.12, 0.12)
        rr = r * rnd.uniform(0.9, 1.05)
        rim.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    centre = (cx - r * 0.18, cy - r * 0.2)
    for i in range(n):
        a = rim[i]
        b = rim[(i + 1) % n]
        mid_ang = math.atan2((a[1] + b[1]) / 2 - cy, (a[0] + b[0]) / 2 - cx)
        light = 0.82 + 0.3 * max(0.0, math.cos(mid_ang + 2.3))       # lit from the upper left
        col = tuple(min(255, int(c * light)) for c in base[:3]) + (255,)
        d.polygon([centre, a, b], fill=col)
        d.line([centre, a], fill=tuple(int(c * 0.7) for c in base[:3]) + (255,), width=2)


def tree(kind, size=256):
    rnd = random.Random(kind * 13 + 5)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if kind < 3:
        base = [(92, 168, 70, 255), (176, 196, 60, 255), (60, 138, 84, 255)][kind]
        d.rectangle((size * 0.45, size * 0.55, size * 0.55, size), fill=(160, 112, 66, 255))       # cardboard trunk
        d.line([(size * 0.5, size * 0.6), (size * 0.5, size)], fill=(124, 84, 48, 255), width=3)
        faceted_crown(d, size * 0.5, size * 0.38, size * 0.34, base, rnd)
    else:
        greens = [(54, 120, 70, 255), (70, 142, 78, 255), (90, 162, 86, 255)]
        d.rectangle((size * 0.46, size * 0.8, size * 0.54, size), fill=(150, 104, 60, 255))
        for k in range(4):
            w = size * (0.42 - k * 0.08)
            y0 = size * (0.82 - k * 0.19)
            d.polygon([(size / 2 - w, y0), (size / 2 + w, y0), (size / 2, y0 - size * 0.32)], fill=greens[k % 3])
            d.polygon([(size / 2, y0), (size / 2 + w, y0), (size / 2, y0 - size * 0.32)], fill=tuple(int(c * 0.82) for c in greens[k % 3][:3]) + (255,))
    return img


def curl(seed, size=64):
    """A curled paper scrap: a crescent strip, lighter on its rolled lip."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r_out = size * 0.42
    r_in = r_out * rnd.uniform(0.55, 0.7)
    a0 = rnd.uniform(0, 360)
    for k in range(18):
        a = math.radians(a0 + k * 12)
        shade = int(170 + 85 * (k / 17))
        d.pieslice((size / 2 - r_out, size / 2 - r_out, size / 2 + r_out, size / 2 + r_out), math.degrees(a), math.degrees(a) + 13, fill=(shade, shade, shade, 255))
    d.ellipse((size / 2 - r_in, size / 2 - r_in + 3, size / 2 + r_in, size / 2 + r_in + 3), fill=(0, 0, 0, 0))
    return img


def fibres(seed, size=64):
    """Torn fibres: a few thin wisps."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(6):
        x, y = rnd.uniform(8, 56), rnd.uniform(8, 56)
        pts = [(x, y)]
        for k in range(5):
            x += rnd.uniform(-8, 8)
            y += rnd.uniform(-8, 8)
            pts.append((x, y))
        d.line(pts, fill=(235, 235, 235, 255), width=2)
    return img


def scrap_paper(size=256):
    """The original scrap block picture (assets/blocks/scrap.png), remade as a
    pile of cut paper and foil pieces: each part's pixel shape rounded off as
    if cut with scissors, a soft shadow under every piece, a darker cut rim,
    and the dark background turned into the shadowy kraft box they sit in."""
    src = Image.open(os.path.join(ROOT, "assets", "blocks", "scrap.png")).convert("RGB")
    k = size // src.width
    big = src.resize((size, size), Image.NEAREST).filter(ImageFilter.ModeFilter(k + 3))
    px = big.load()
    bg = Image.new("L", (size, size), 0)
    bpx = bg.load()
    for y in range(size):
        for x in range(size):
            r, g, b = px[x, y]
            # the original background is a dark olive: everything else is a piece
            if r < 110 and g < 110 and b < 70 and abs(r - g) < 40:
                bpx[x, y] = 255
    pieces = bg.point(lambda v: 255 - v).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    kraft = Image.new("RGB", (size, size), (92, 70, 44))
    noise = Image.effect_noise((size, size), 18).convert("L").point(lambda v: 228 + (v - 128) // 6)
    kraft = ImageChops.multiply(kraft, Image.merge("RGB", (noise, noise, noise)))
    out = kraft.copy()
    shadow = Image.new("L", (size, size), 0)
    shadow.paste(pieces, (4, 6))
    shadow = shadow.filter(ImageFilter.GaussianBlur(4)).point(lambda v: v * 0.6)
    out.paste((40, 28, 18), (0, 0), shadow)
    out.paste(big, (0, 0), pieces)
    rim = pieces.filter(ImageFilter.FIND_EDGES).point(lambda v: 170 if v > 40 else 0)
    dark = ImageChops.multiply(big, Image.new("RGB", (size, size), (150, 150, 150)))
    out.paste(dark, (0, 0), rim)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(3):
        cloud(11 + i * 7).save(os.path.join(OUT, "cloud_%d.png" % i))
    for i in range(4):
        chip(3 + i).save(os.path.join(OUT, "chip_%d.png" % i))
    curl(41).save(os.path.join(OUT, "chip_4.png"))
    fibres(42).save(os.path.join(OUT, "chip_5.png"))
    for t in range(2):
        banner(t).save(os.path.join(OUT, "banner_%d.png" % t))
    for i in range(4):
        flower(i).save(os.path.join(OUT, "flower_%d.png" % i))
    for i in range(3):
        tuft(20 + i).save(os.path.join(OUT, "tuft_%d.png" % i))
    burst().save(os.path.join(OUT, "burst.png"))
    scrap_paper().save(os.path.join(ROOT, "assets", "blocks", "scrap_paper.png"))
    for i in range(4):
        tree(i).save(os.path.join(OUT, "tree_%d.png" % i))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
