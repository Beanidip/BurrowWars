#!/usr/bin/env python3
"""Photo level: the first-person hand's textures, cut from the reference
photograph (tools/blender/ref/rat_hands.webp). The landmarks in
tools/blender/hand_ref.py place the photo's right hand in the paw's space; the
sculpt (tools/blender/make_photo_models.py) is built on the same landmarks and
gets its UVs from the same mapping, so the picture wraps the model.

Writes assets/photo/hand/:
  rat_hand_albedo.png  1024x1024: left half = the back of the hand, straight
                       from the photo (the wood round it filled in with the
                       nearest skin and fur); right half = the palm side, the
                       photo's skin tones with the fur and nails taken out
  rat_hand_normal.png  the fine creases, from the photo's light and dark

The two halves meet along the hand's outline (the model's side walls), so the
back half fades to the palm half's colours over its last few pixels there:
the join cannot show, wherever the model's triangles put it. The outline is
read from the model itself (assets/photo/models/rat.glb), so build the models
first.

Run: python3 tools/make_photo_hand_tex.py     (needs Pillow and numpy)"""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "blender"))
import hand_ref as H   # noqa: E402

OUT = os.path.join(HERE, "..", "assets", "photo", "hand")
HALF = (512, 1024)     # one half of the atlas (the paw-space window is twice as long as it is wide)


def rod(draw, a, b, ra, rb, fill=255):
    n = max(2, int(max(abs(a[0] - b[0]), abs(a[1] - b[1])) / 2.0) + 1)
    for i in range(n + 1):
        t = i / n
        x, y, r = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, ra + (rb - ra) * t
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def fill_out(img, mask, radii=(2, 4, 8, 16, 32, 64, 128)):
    """Spread the masked picture outward: every pixel off the mask takes the
    blurred colour of the nearest masked ones (push-pull)."""
    out = img.copy()
    have = mask.copy()
    for r in radii:
        if have.min() > 0.5:
            break
        col = np.stack([np.asarray(Image.fromarray((img[..., c] * mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) for c in range(3)], -1) / 255.0
        wgt = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0
        take = (have < 0.5) & (wgt > 0.04)
        out[take] = col[take] / wgt[take][:, None]
        have[take] = 1.0
    out[have < 0.5] = img[mask > 0.5].mean(0)   # (far from the hand: its average colour)
    return out


def blur(a, r):
    if a.ndim == 2:
        return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0
    return np.stack([blur(a[..., c], r) for c in range(a.shape[-1])], -1)


def to_window(img):
    """Photo -> one half of the atlas (the paw-space window, turned upright)."""
    w, h = HALF
    x0, x1 = H.X_RANGE
    z0, z1 = H.Z_RANGE
    o = H.to_photo(x0, z0)
    px = H.to_photo(x1, z0)
    pz = H.to_photo(x0, z1)
    # PIL's affine: source = (a*x + b*y + c, d*x + e*y + f) for the output pixel (x, y)
    co = ((px[0] - o[0]) / w, (pz[0] - o[0]) / h, o[0], (px[1] - o[1]) / w, (pz[1] - o[1]) / h, o[1])
    return img.transform((w, h), Image.AFFINE, co, resample=Image.BICUBIC)


def outline():
    """The hand as the model covers one half of the atlas (1 inside, 0 out):
    its own triangles, drawn at their UVs."""
    path = os.path.join(HERE, "..", "assets", "photo", "models", "rat.glb")
    assert os.path.exists(path), "build the models first (tools/blender/make_photo_models.py): the hand's outline comes from rat.glb"
    glb = open(path, "rb").read()
    n = struct.unpack("<I", glb[12:16])[0]
    doc = json.loads(glb[20:20 + n])
    data = glb[20 + n + 8:]

    def read(i):
        a = doc["accessors"][i]
        view = doc["bufferViews"][a["bufferView"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        kind = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        return np.frombuffer(data, kind, a["count"] * width, view.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, width)

    hand = [m for m in doc["meshes"] if m["name"] == "hand"]
    assert hand, "rat.glb has no hand"
    w, h = HALF
    big = Image.new("L", (w * 4, h * 4), 0)       # (drawn large, then shrunk: a soft edge)
    d = ImageDraw.Draw(big)
    for prim in hand[0]["primitives"]:
        uv = read(prim["attributes"]["TEXCOORD_0"])
        for tri in read(prim["indices"]).reshape(-1, 3):
            q = uv[tri]
            d.polygon([(float((a * 2.0 % 1.0) * w * 4), float(b * h * 4)) for a, b in q], fill=255)
    return np.asarray(big.resize((w, h), Image.BOX), dtype=np.float32) / 255.0


def main():
    os.makedirs(OUT, exist_ok=True)
    photo = Image.open(os.path.join(HERE, "blender", "ref", "rat_hands.webp")).convert("RGB")
    rgb = np.asarray(photo, dtype=np.float32) / 255.0
    # the hand in the photo, a touch inside its edge (so no wood comes along)
    m = Image.new("L", photo.size, 0)
    d = ImageDraw.Draw(m)
    for (a, b, ra, rb) in H.bones():
        rod(d, a, b, ra - 1.5, rb - 1.5)
    for (_name, bed, tip, half) in H.nails():
        rod(d, bed, tip, half, half * 0.45)
    mask = np.asarray(m, dtype=np.float32) / 255.0
    mask *= (blur(rgb.mean(-1), 1.5) > 0.3)    # (the dark slivers between the fingers are the table's shadow, not hand)
    back = fill_out(rgb, mask)
    # the palm side: skin only (the fingers up to the nail), its colour spread
    # over the whole hand, the photo's fine grain laid back over it
    s = Image.new("L", photo.size, 0)
    d = ImageDraw.Draw(s)
    for name in H.ORDER[:4]:               # (not the thumb: it lies half in shadow)
        pts, r0, r1 = H.FINGERS[name]
        for i in range(2):
            rod(d, pts[i], pts[i + 1], r0 - 7.0, r0 - 7.0)
    skin = np.asarray(s, dtype=np.float32) / 255.0
    skin *= (blur(rgb.mean(-1), 2.0) > 0.52)     # (and only the lit skin: the palm should not carry the photo's shadows)
    tone = fill_out(blur(rgb * skin[..., None], 6) / np.maximum(blur(skin, 6), 1e-3)[..., None], (blur(skin, 6) > 0.5).astype(np.float32))
    tone = blur(tone, 24)
    grain = (rgb - blur(rgb, 5)) * skin[..., None]
    grain_all = fill_out(grain + 0.5, skin) - 0.5
    palm = np.clip(tone * np.array([1.0, 0.94, 0.94]) + grain_all * 0.8, 0, 1)
    back_w = np.asarray(to_window(Image.fromarray((back * 255).astype(np.uint8))), dtype=np.float32) / 255.0
    palm_w = np.asarray(to_window(Image.fromarray((palm * 255).astype(np.uint8))), dtype=np.float32) / 255.0
    # the join: at the hand's outline (and outside it) the back half is the
    # palm half, the photo coming in over the next few pixels
    inside = outline()
    edge = blur(inside, 3.0)
    keep = np.clip((edge - 0.64) / (0.95 - 0.64), 0.0, 1.0)
    keep = (keep * keep * (3.0 - 2.0 * keep))[..., None]
    back_w = palm_w * (1.0 - keep) + back_w * keep
    atlas = Image.new("RGB", (HALF[0] * 2, HALF[1]))
    atlas.paste(Image.fromarray((back_w * 255).astype(np.uint8)), (0, 0))
    atlas.paste(Image.fromarray((palm_w * 255).astype(np.uint8)), (HALF[0], 0))
    atlas.save(os.path.join(OUT, "rat_hand_albedo.png"))
    # creases: the picture's fine light and dark read as height
    g = np.asarray(atlas.convert("L"), dtype=np.float32) / 255.0
    hgt = blur(g, 1.0) - blur(g, 7.0)
    gx = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)
    gy = np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)
    k = 9.0
    # (flat along the outline and outside it: on the model's side walls the
    # picture is stretched thin, and creases there would read as stripes)
    calm = np.clip((blur(inside, 4.0) - 0.7) / (0.98 - 0.7), 0.0, 1.0)
    calm = np.concatenate([calm, calm], 1)
    n = np.stack([-gx * k * calm, -gy * k * calm, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    n[..., 1] = -n[..., 1]    # (OpenGL-style green: up)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "rat_hand_normal.png"))
    # the arm's fur colours, for the shell fur that carries on up the forearm
    f = Image.new("L", photo.size, 0)
    rod(ImageDraw.Draw(f), H.ARM[0][0], H.ARM[1][0], H.ARM[0][1] * 0.6, H.ARM[1][1] * 0.6)
    fur = rgb[np.asarray(f) > 0]
    lum = fur.mean(-1)
    lo, hi = np.percentile(lum, 20), np.percentile(lum, 85)
    print("fur root %s tip %s" % (np.round(fur[lum <= lo].mean(0), 3), np.round(fur[lum >= hi].mean(0), 3)))
    print("skin %s" % np.round(rgb[skin > 0.5].mean(0), 3))
    # brushed steel for the lighter: fine streaks along x (made here, not from a photo)
    rng = np.random.default_rng(7)
    streak = rng.random((256, 1024)).astype(np.float32)
    streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1)).resize((4096, 256), Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.6)).resize((256, 256), Image.BOX), dtype=np.float32) / 255.0
    rows = np.asarray(Image.fromarray((rng.random((256, 8)) * 255).astype(np.uint8)).resize((256, 256), Image.BICUBIC), dtype=np.float32) / 255.0
    steel = 0.62 + (streak - 0.5) * 0.5 + (rows - 0.5) * 0.12
    Image.fromarray((np.clip(np.stack([steel * 1.0, steel * 0.99, steel * 0.96], -1), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "steel_brushed.png"))


main()
