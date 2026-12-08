"""Builds the HUD's small paper props: the curled sticky note (from the kit's
own sticky paper), a steel pushpin and the D-pad glyphs (a cross with the
pressed arm inked in).
usage: python3 -I tools/make_hud_props.py assets/ui/office_supply"""
import sys, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

D = sys.argv[1]
src = Image.open(D + "/panel_yellow_sticky_note.png").convert("RGBA")
W, H = src.size
a = src.split()[3]
# the paper's own rect (opaque)
xs = [x for x in range(W) if a.getpixel((x, H // 2)) > 250]
ys = [y for y in range(H) if a.getpixel((W // 2, y)) > 250]
x0, x1, y0, y1 = xs[0], xs[-1], ys[0], ys[-1]
C = 84  # the curl's size, before the half-size step

def bez(p0, p1, p2, n=40):
    return [((1-t)**2*p0[0] + 2*(1-t)*t*p1[0] + t*t*p2[0], (1-t)**2*p0[1] + 2*(1-t)*t*p1[1] + t*t*p2[1]) for t in [i/n for i in range(n+1)]]

A = (x1, y1 - C)          # where the fold meets the right edge
B = (x1 - C, y1)          # ...and the bottom edge
fold = bez(A, (x1 - C * 0.38, y1 - C * 0.38), B)   # the fold bows in a little
# 1) cut the corner away: everything past the fold, with the old drop shadow under it
cut = Image.new("L", (W, H), 0)
ImageDraw.Draw(cut).polygon(fold + [(W, H), (W, A[1])], fill=255)
paper = src.copy()
pa = paper.split()[3]
pa = ImageChops.subtract(pa, cut)
paper.putalpha(pa)
# 2) the lifted flap: the corner turned up, its pale underside showing
tip = (x1 - C * 0.80, y1 - C * 0.80)
outer = bez(B, (x1 - C * 0.98, y1 - C * 0.30), tip) + bez(tip, (x1 - C * 0.30, y1 - C * 0.98), A)[1:]
flap_poly = outer + list(reversed(fold))[1:-1]
# soft shadow of the flap on the paper below it and on the table beside the cut
sh = Image.new("L", (W, H), 0)
ImageDraw.Draw(sh).polygon([(p[0] + 5, p[1] + 6) for p in flap_poly], fill=120)
ImageDraw.Draw(sh).polygon(fold + [(x1 + 4, y1 + 6)], fill=70)
sh = sh.filter(ImageFilter.GaussianBlur(5))
shadow = Image.new("RGBA", (W, H), (40, 28, 10, 0))
shadow.putalpha(sh)
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
out.alpha_composite(shadow)
out.alpha_composite(paper)
# the underside: a gradient from a bright crease to a warmer tip
grad = Image.new("RGBA", (W, H))
gd = ImageDraw.Draw(grad)
fx, fy = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2
for i in range(0, C + 1):
    t = i / C
    c = (int(255 - 18 * t), int(246 - 30 * t), int(196 - 70 * t), 255)
    off = t * C * 0.62
    gd.line([(A[0] - off, A[1] - off), (B[0] - off, B[1] - off)], fill=c, width=3)
m = Image.new("L", (W, H), 0)
ImageDraw.Draw(m).polygon(flap_poly, fill=255)
flap = Image.new("RGBA", (W, H), (0, 0, 0, 0))
flap.paste(grad, (0, 0), m)
out.alpha_composite(flap)
dr = ImageDraw.Draw(out)
dr.line(outer, fill=(176, 150, 70, 200), width=2)       # the flap's edge
dr.line(fold, fill=(214, 188, 96, 150), width=2)       # the crease
out = out.resize((W // 2, H // 2), Image.LANCZOS)
out.save(D + "/sticky_curl.png")
print("sticky_curl", out.size, "paper", (x0 // 2, y0 // 2, x1 // 2, y1 // 2), "curl", C // 2)

# a steel pushpin, seen from just above: a domed head on a short collar, its shadow down-right
S = 96
pin = Image.new("RGBA", (S, S), (0, 0, 0, 0))
shm = Image.new("L", (S, S), 0)
ImageDraw.Draw(shm).ellipse((34, 40, 80, 80), fill=110)
ImageDraw.Draw(shm).line((54, 58, 74, 86), fill=90, width=5)
shm = shm.filter(ImageFilter.GaussianBlur(4))
s_img = Image.new("RGBA", (S, S), (30, 20, 10, 0)); s_img.putalpha(shm)
pin.alpha_composite(s_img)
d = ImageDraw.Draw(pin)
d.ellipse((30, 40, 62, 60), fill=(92, 96, 104, 255))                    # the collar
for r in range(22, 0, -1):                                              # the dome, lit from the top left
    t = r / 22
    c = int(118 + 120 * (1 - t))
    cx, cy = 46 - (1 - t) * 6, 34 - (1 - t) * 6
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(c, c + 4, c + 12, 255))
d.ellipse((24, 12, 68, 56), outline=(60, 62, 70, 255), width=2)
d.ellipse((32, 18, 44, 28), fill=(250, 252, 255, 230))                  # the glint
pin = pin.resize((S // 2, S // 2), Image.LANCZOS)
pin.save(D + "/pushpin.png")
print("pushpin", pin.size)

# the D-pad glyphs: a cream cross with an ink edge, the pressed arm inked in
S = 64
INK = (36, 28, 21, 255)
CREAM = (250, 244, 230, 255)
arms = {"up": (24, 4, 40, 26), "down": (24, 38, 40, 60), "left": (4, 24, 26, 40), "right": (38, 24, 60, 40)}
for name, box in arms.items():
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for poly_fill, grow in ((INK, 4), (CREAM, 0)):
        d.rounded_rectangle((22 - grow, 2 - grow, 42 + grow, 62 + grow), radius=5, fill=poly_fill)
        d.rounded_rectangle((2 - grow, 22 - grow, 62 + grow, 42 + grow), radius=5, fill=poly_fill)
    d.rounded_rectangle(box, radius=3, fill=INK)
    g = g.resize((S // 2, S // 2), Image.LANCZOS)
    g.save(D + "/dpad_%s.png" % name)
print("dpad glyphs", list(arms))
