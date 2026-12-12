"""The first-person hand, read off the reference photograph
(tools/blender/ref/rat_hands.webp, its right hand). One set of landmarks drives
both the texture (tools/make_photo_hand_tex.py) and the sculpt
(tools/blender/make_photo_models.py), so the photograph lands on the model's
fingers by construction. Photo pixels: x right, y down."""
import math


def _px(x, y):
    # (read off a 2x crop that started at (820, 220))
    return (820.0 + x / 2.0, 220.0 + y / 2.0)


# Each finger: knuckle, two joints, the end of the fingertip, the tip of the nail; radius at the knuckle and at the tip.
FINGERS = {
    "index":  ([_px(418, 540), _px(300, 420), _px(212, 340), _px(142, 280), _px(118, 262)], 21.0, 16.0),
    "middle": ([_px(482, 470), _px(355, 312), _px(287, 207), _px(240, 136), _px(228, 108)], 21.5, 16.0),
    "ring":   ([_px(588, 440), _px(520, 300), _px(466, 192), _px(429, 116), _px(420, 92)], 20.5, 15.5),
    "pinky":  ([_px(706, 475), _px(690, 388), _px(676, 312), _px(668, 262), _px(668, 240)], 18.5, 14.5),
    "thumb":  ([_px(440, 775), _px(365, 712), _px(288, 654), _px(236, 632), _px(214, 622)], 23.0, 17.0),
}
ORDER = ["index", "middle", "ring", "pinky", "thumb"]
# The back of the hand and the arm: blobs (centre, radius).
PALM = [(_px(560, 580), 66.0), (_px(610, 660), 74.0), (_px(520, 690), 50.0), (_px(650, 540), 52.0)]
WRIST = (_px(700, 800), 76.0)
ARM = [(_px(700, 800), 76.0), (_px(1000, 1070), 88.0), (_px(1330, 1370), 96.0)]

# Photo -> the paw's space (x across, fingers along -z): the wrist is the
# origin, the line from the wrist to between the middle and ring knuckles is -z.
_w = WRIST[0]
_k = ((FINGERS["middle"][0][0][0] + FINGERS["ring"][0][0][0]) / 2.0, (FINGERS["middle"][0][0][1] + FINGERS["ring"][0][0][1]) / 2.0)
_ang = math.atan2(_k[0] - _w[0], -(_k[1] - _w[1]))   # the hand's turn in the picture (0 = pointing straight up it)
SCALE = 0.00047        # game units per photo pixel (a hand about 0.2 long)
WRIST_Z = 0.035        # where the wrist sits in the paw's space


def to_model(p):
    """Photo pixel -> (x, z) in the paw's space."""
    dx, dy = p[0] - _w[0], p[1] - _w[1]
    c, s = math.cos(_ang), math.sin(_ang)
    return ((dx * c + dy * s) * SCALE, (-dx * s + dy * c) * SCALE + WRIST_Z)


def to_photo(x, z):
    """(x, z) in the paw's space -> photo pixel."""
    u, v = x / SCALE, (z - WRIST_Z) / SCALE
    c, s = math.cos(_ang), math.sin(_ang)
    return (_w[0] + u * c - v * s, _w[1] + u * s + v * c)


# The texture: a square crop of the photo, turned upright, the back of the
# hand in the left half of the atlas and a plain-skin palm in the right half.
TEX = 1024             # the atlas is 2*TEX wide, TEX high
X_RANGE = (-0.1, 0.07)      # the paw-space window one half of the atlas covers
Z_RANGE = (-0.215, 0.125)


def to_uv(x, z, palm=False):
    u = min(max((x - X_RANGE[0]) / (X_RANGE[1] - X_RANGE[0]), 0.004), 0.996)   # (kept on its own half of the atlas)
    v = min(max((z - Z_RANGE[0]) / (Z_RANGE[1] - Z_RANGE[0]), 0.004), 0.996)
    return ((u + (1.0 if palm else 0.0)) * 0.5, v)


def bones():
    """The back of the hand and the wrist as tapered rods (photo pixels:
    from, to, radius at each end): the fingers, their bones back to the
    wrist, the blobs of the palm, the first stretch of the arm."""
    out = []
    w = WRIST[0]
    for name in ORDER:
        pts, r0, r1 = FINGERS[name]
        for i in range(3):
            out.append((pts[i], pts[i + 1], r0 + (r1 - r0) * i / 3.0, r0 + (r1 - r0) * (i + 1) / 3.0))
        k = pts[0]
        out.append((k, ((k[0] + 2.0 * w[0]) / 3.0, (k[1] + 2.0 * w[1]) / 3.0), r0 * 1.12, WRIST[1] * 0.62))
    for (c, r) in PALM:
        out.append((c, c, r, r))
    out.append((ARM[0][0], ARM[1][0], ARM[0][1], ARM[1][1]))
    out.append((ARM[1][0], ARM[2][0], ARM[1][1], ARM[2][1]))
    return out


def nails():
    """Each nail (photo pixels): from its bed on the last joint to its tip, and its half-width."""
    out = []
    for name in ORDER:
        pts, r0, r1 = FINGERS[name]
        bed = (pts[3][0] + (pts[2][0] - pts[3][0]) * 0.28, pts[3][1] + (pts[2][1] - pts[3][1]) * 0.28)
        out.append((name, bed, pts[4], r1 * 0.6))
    return out
