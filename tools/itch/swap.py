#!/usr/bin/env python3
"""Swap itch.io art and sound into the game, from tools/itch/mapping.csv.

  python3 tools/itch/swap.py --find WORD     list pack files whose path holds WORD
  python3 tools/itch/swap.py                 swap every row that has a source
  python3 tools/itch/swap.py --group hats    only one group
  python3 tools/itch/swap.py --sheet a.png   also save a before / after picture

A row is swapped only when its "source" is filled in and its pack is in packs.json.
source = file inside itch_packs/ (for a strip, several frames may be joined with |).
Every new file keeps the old name, size and format. Needs Pillow, numpy and ffmpeg.
Undo: git checkout -- assets

args, joined with ;   (all optional)
  hat    team=0.95-0.05   hues that become the team colour (0-1, may wrap past 1)
  icon   color=#d23b2e    fill for a white 1-bit icon (a dark outline is added)
  strip  cols=8;rows=1;smooth=1
  plant  tint=#4c9a35     colour for a white plant (a white paper edge is added)
  paper  tint=#f7d774     sheet colour (left out: the old picture's own average)
  sound  start=0.0        seconds to skip
"""
import argparse, colorsys, csv, json, math, subprocess, warnings, wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
INK = (36, 26, 20, 255)


def die(msg):
    raise SystemExit("swap.py: " + msg)


def args_of(text):
    return dict(p.split("=", 1) for p in (text or "").split(";") if "=" in p)


def rgb(text):
    t = text.lstrip("#")
    return tuple(int(t[i:i + 2], 16) for i in (0, 2, 4))


def trim(im):
    im = im.convert("RGBA")
    box = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    return im.crop(box) if box else im


def fit(im, w, h, smooth=True):
    s = min(w / im.width, h / im.height)
    size = (max(1, round(im.width * s)), max(1, round(im.height * s)))
    return im.resize(size, Image.LANCZOS if smooth else Image.NEAREST)


def hard_edges(im):
    """No half-clear pixels: the game's small art is hard-edged."""
    im.putalpha(im.getchannel("A").point(lambda v: 255 if v >= 128 else 0))
    return im


def tinted(im, color):
    """A white or grey picture in one colour, keeping its shading."""
    a = np.asarray(im.convert("RGBA")).astype(float)
    a[..., :3] = a[..., :3].mean(axis=2, keepdims=True) / 255.0 * np.array(color)
    return Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")


def edged(im, size, color):
    """An outline of `size` pixels. The caller leaves room for it."""
    grown = im.getchannel("A").filter(ImageFilter.MaxFilter(size * 2 + 1))
    out = Image.new("RGBA", im.size, color)
    out.putalpha(grown)
    return Image.alpha_composite(out, im)


# ---- pictures: old picture + sources + args -> new picture, same size -------

def do_pic(old, src, a):
    im = fit(trim(src[0]), old.width, old.height)
    out = Image.new("RGBA", old.size)
    out.paste(im, ((old.width - im.width) // 2, old.height - im.height))
    return out


def do_hat(old, src, a):
    """Fits 24 x 22 (hats.gd), as wide as the old hat, sitting on its bottom row."""
    im = trim(src[0])
    if "team" in a:
        lo, hi = (float(v) for v in a["team"].split("-"))
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, al = px[x, y]
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                if s > 0.3 and v > 0.2 and (lo <= h <= hi if lo <= hi else h >= lo or h <= hi):
                    px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(0.83, s, v)) + (al,)
    return hard_edges(trim(fit(im, min(24, old.width + 4), 22)))


def do_icon(old, src, a):
    im = trim(src[0])
    if "color" in a:
        im = tinted(im, rgb(a["color"]))
        im = hard_edges(fit(im, old.width - 2, old.height - 2, False))
        out = Image.new("RGBA", old.size)
        out.paste(im, ((old.width - im.width) // 2, (old.height - im.height) // 2))
        return edged(out, 1, INK)
    im = hard_edges(fit(im, old.width, old.height, False))
    out = Image.new("RGBA", old.size)
    out.paste(im, ((old.width - im.width) // 2, (old.height - im.height) // 2))
    return out


def do_plant(old, src, a):
    edge = max(2, old.width // 40)
    im = trim(src[0])
    if "tint" in a:
        im = tinted(im, rgb(a["tint"]))
    im = fit(im, old.width - edge * 2, old.height - edge)
    out = Image.new("RGBA", old.size)
    out.paste(im, ((old.width - im.width) // 2, old.height - im.height))
    return edged(out, edge, (255, 255, 255, 255))


def do_paper(old, src, a):
    """The old piece's outline and printed lines, on a real photographed sheet."""
    o = np.asarray(old.convert("RGBA")).astype(float)
    solid = o[..., 3] > 200
    if not solid.any():
        die("paper: the old picture has no solid part")
    base = np.array(rgb(a["tint"]), float) if "tint" in a else np.median(o[solid][:, :3], axis=0)
    im = src[0].convert("L")
    s = max(old.width / im.width, old.height / im.height)
    im = im.resize((math.ceil(im.width * s), math.ceil(im.height * s)), Image.LANCZOS).crop((0, 0, old.width, old.height))
    grain = np.asarray(im).astype(float)
    soft = np.asarray(im.filter(ImageFilter.GaussianBlur(12))).astype(float)   # evens the photo's lighting
    grain = 1.0 + ((grain - soft) / 255.0).clip(-0.12, 0.12)
    # the printed lines are straight: what a whole row or column has in common
    ink = o[..., :3].copy()
    ink[~solid] = np.nan
    lines = np.zeros_like(ink)
    with np.errstate(all="ignore"), warnings.catch_warnings():
        warnings.simplefilter("ignore")
        for axis in (0, 1):
            mid = np.nan_to_num(np.nanmedian(ink, axis=1 - axis))
            near = np.stack([np.roll(mid, k, axis=0) for k in range(-4, 5)])
            d = mid - np.median(near, axis=0)
            d[np.abs(d).max(axis=1) < 1.5] = 0
            lines += d[:, None, :] if axis == 0 else d[None, :, :]
    def blur(x, k=4):
        for axis in (0, 1):
            x = np.mean([np.roll(x, d, axis=axis) for d in range(-k, k + 1)], axis=0)
        return x
    light = blur(o[..., :3].mean(axis=2) * solid) / np.maximum(blur(solid.astype(float)), 1e-3)
    light = (light / max(1.0, np.median(light[solid]))).clip(0.8, 1.1)     # folds and curls stay
    out = o.copy()
    out[..., :3] = np.where(solid[..., None], base * (grain * light)[..., None] + lines, o[..., :3])
    return Image.fromarray(out.clip(0, 255).astype("uint8"), "RGBA")


def fx_frames(name):
    """w, h, cols, frames of an effect, read from scripts/match/fx_sheets.gd."""
    for line in (HERE.parent.parent / "scripts/match/fx_sheets.gd").read_text().splitlines():
        if line.strip().startswith('"%s"' % name):
            return [int(line.split('"%s": ' % k)[1].split(",")[0]) for k in ("w", "h", "cols", "frames")]
    die("no effect called " + name)


def cells(im, w, h, cols, n):
    return [im.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h)) for i in range(n)]


def union_box(frames):
    box = None
    for f in frames:
        b = f.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        if b:
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return box or (0, 0) + frames[0].size


def do_strip(old, src, a, name):
    """Same frame size and count, filling the same part of the frame as the old effect,
    so its pivot in fx_sheets.gd still sits on the ground."""
    w, h, cols, n = fx_frames(name)
    if len(src) > 1:
        size = (max(s.width for s in src), max(s.height for s in src))
        frames = []
        for s in src:
            f = Image.new("RGBA", size)
            f.paste(s, ((size[0] - s.width) // 2, size[1] - s.height))
            frames.append(f)
    else:
        c, r = int(a.get("cols", 1)), int(a.get("rows", 1))
        im = src[0]
        frames = cells(im, im.width // c, im.height // r, c, c * r)
        while len(frames) > 1 and not frames[-1].getchannel("A").getbbox():
            frames.pop()
    sb, ob = union_box(frames), union_box(cells(old, w, h, cols, n))
    s = min((ob[2] - ob[0]) / (sb[2] - sb[0]), (ob[3] - ob[1]) / (sb[3] - sb[1]))
    how = Image.LANCZOS if a.get("smooth") else Image.NEAREST
    size = (max(1, round((sb[2] - sb[0]) * s)), max(1, round((sb[3] - sb[1]) * s)))
    at = (ob[0] + (ob[2] - ob[0] - size[0]) // 2, ob[3] - size[1])
    out = Image.new("RGBA", old.size)
    for i in range(n):
        f = frames[i * len(frames) // n].crop(sb).resize(size, how)
        out.paste(f, (i % cols * w + at[0], i // cols * h + at[1]))
    return out


# ---- sound ------------------------------------------------------------------

def pcm(path, rate, chans, start=0.0, length=None):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(start), "-i", str(path)]
    if length:
        cmd += ["-t", str(length)]
    raw = subprocess.run(cmd + ["-ac", str(chans), "-ar", str(rate), "-f", "s16le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<i2").astype(float).reshape(-1, chans)


def loud(x):
    """Loudness of the loud part, so long tails don't count."""
    if not len(x):
        return 0.0
    n = max(1, len(x) // 200)
    e = np.sqrt((x[: len(x) // n * n].reshape(-1, n * x.shape[1]) ** 2).mean(axis=1))
    return float(np.sqrt((np.sort(e)[-max(1, len(e) // 4):] ** 2).mean()))


def do_audio(old_path, src_path, out_path, recipe, a):
    music = recipe == "music"
    rate, chans = (44100, 2) if music else (22050, 1)
    old = pcm(old_path, rate, chans)
    new = pcm(src_path, rate, chans, float(a.get("start", 0)))
    if not len(new) or loud(new) == 0:
        die("%s is silent" % src_path)
    if recipe == "sound":
        hot = np.nonzero(np.abs(new).max(axis=1) > np.abs(new).max() * 0.02)[0]
        new = new[hot[0]:hot[-1] + 1]
        most = int(len(old) * 1.25)           # the game times some moments to these sounds
        if len(new) > most:
            new = new[:most].copy()
            k = min(len(new), max(1, int(rate * 0.04)))
            new[-k:] *= np.linspace(1, 0, k)[:, None]
    elif recipe == "loop":
        n, k = len(old), int(rate * 0.5)
        if len(new) < n + k:
            new = np.tile(new, (math.ceil((n + k) / len(new)), 1))
        body, tail = new[:n].copy(), new[n:n + k]
        f = np.linspace(0, 1, k)[:, None]
        body[:k] = body[:k] * np.sqrt(f) + tail * np.sqrt(1 - f)   # its end runs into its start
        new = body
    gain = min(loud(old) / loud(new), 32000 / np.abs(new).max())
    data = (new * gain).round().clip(-32768, 32767).astype("<i2").tobytes()
    if music:
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", "44100", "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "5", str(out_path)], input=data, check=True)
    else:
        with wave.open(str(out_path), "wb") as f:
            f.setnchannels(1); f.setsampwidth(2); f.setframerate(22050); f.writeframes(data)


# ---- running it -------------------------------------------------------------

def swap(row, game, packs_dir, packs):
    pack = row["pack"]
    if pack not in packs:
        die("%s: pack '%s' is not cleared in packs.json" % (row["game_path"], pack))
    src = []
    for s in row["source"].split("|"):
        p = (packs_dir / s.strip()).resolve()
        if packs_dir.resolve() not in p.parents or p.relative_to(packs_dir.resolve()).parts[0] != pack:
            die("%s: %s is not inside itch_packs/%s" % (row["game_path"], s, pack))
        if not p.is_file():
            die("%s: missing %s" % (row["game_path"], p))
        src.append(p)
    dst, a, recipe = game / row["game_path"], args_of(row["args"]), row["recipe"]
    if recipe in ("sound", "loop", "music"):
        tmp = dst.with_name("_new_" + dst.name)
        do_audio(dst, src[0], tmp, recipe, a)
        tmp.replace(dst)
        return None
    whole = Image.open(dst).convert("RGBA")
    box = None
    if row["cell"]:
        x, y = (int(v) for v in row["cell"].split(","))
        box = (x, y, x + 16, y + 16)
    old = whole.crop(box) if box else whole
    pics = [Image.open(p).convert("RGBA") for p in src]
    if recipe == "strip":
        new = do_strip(old, pics, a, dst.stem)
    else:
        new = {"pic": do_pic, "hat": do_hat, "icon": do_icon, "plant": do_plant, "paper": do_paper}[recipe](old, pics, a)
    if recipe != "hat" and new.size != old.size:
        die("%s changed size" % row["game_path"])
    if box:
        whole.paste(new, box[:2])
        whole.save(dst)
    else:
        new.save(dst)
    return row["name"], old, new


def sheet(shots, path):
    cell, rows = 120, math.ceil(len(shots) / 5)
    out = Image.new("RGB", (5 * (cell * 2 + 20), rows * (cell + 24)), (150, 170, 190))
    d = ImageDraw.Draw(out)
    for i, (name, old, new) in enumerate(shots):
        x, y = i % 5 * (cell * 2 + 20), i // 5 * (cell + 24)
        for k, im in enumerate((old, new)):
            f = fit(im, cell, cell, im.width > 64)
            out.paste(f, (x + k * cell, y), f)
        d.text((x + 2, y + cell + 4), name, fill=(0, 0, 0))
    out.save(path)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--find"); p.add_argument("--group"); p.add_argument("--sheet")
    p.add_argument("--game", default=str(HERE.parent.parent)); p.add_argument("--map", default=str(HERE / "mapping.csv"))
    o = p.parse_args(argv)
    game = Path(o.game)
    packs_dir = game / "itch_packs"
    if o.find:
        for f in sorted(packs_dir.rglob("*")):
            if f.is_file() and o.find.lower() in str(f.relative_to(packs_dir)).lower():
                print(f.relative_to(packs_dir))
        return
    packs = json.loads((HERE / "packs.json").read_text())
    rows = [r for r in csv.DictReader(open(o.map, newline="")) if r["source"] and (not o.group or r["group"] == o.group)]
    shots = [s for s in (swap(r, game, packs_dir, packs) for r in rows) if s]
    if o.sheet and shots:
        sheet(shots, o.sheet)
    print("swapped %d" % len(rows))


if __name__ == "__main__":
    main()
