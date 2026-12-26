#!/usr/bin/env python3
"""Checks swap.py with made-up packs in a temp folder. The game's files aren't touched."""
import csv, json, math, shutil, struct, sys, tempfile, wave
from pathlib import Path
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).parent))
import swap

GAME = Path(__file__).resolve().parents[2]
T = Path(tempfile.mkdtemp())
shutil.copytree(GAME / "assets", T / "assets")
P = T / "itch_packs"


def save(rel, im):
    (P / rel).parent.mkdir(parents=True, exist_ok=True)
    im.save(P / rel)


def tone(rel, secs):
    (P / rel).parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(P / rel), "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(48000)
        f.writeframes(b"".join(struct.pack("<hh", v, v) for v in (int(3000 * math.sin(i * 0.05)) for i in range(int(48000 * secs)))))


hat = Image.new("RGBA", (64, 64)); ImageDraw.Draw(hat).polygon([(32, 4), (60, 50), (4, 50)], fill=(220, 30, 30, 255)); save("hats/h.png", hat)
ico = Image.new("RGBA", (16, 16)); ImageDraw.Draw(ico).rectangle((4, 4, 11, 11), fill=(255, 255, 255, 255)); save("icons1bit/i.png", ico)
grass = Image.new("RGBA", (300, 300)); ImageDraw.Draw(grass).polygon([(150, 0), (250, 299), (50, 299)], fill=(255, 255, 255, 255)); save("foliage/g.png", grass)
save("paper/p.png", Image.effect_noise((900, 700), 30).convert("RGBA"))
fx = Image.new("RGBA", (64 * 6, 64))
for i in range(6):
    ImageDraw.Draw(fx).ellipse((64 * i + 30 - 5 * i, 58 - 10 * i, 64 * i + 34 + 5 * i, 62), fill=(255, 200, 0, 255))
save("explosions/e.png", fx); save("prompts/k.png", ico)
tone("sounds400/s.wav", 3); tone("sounds400/l.wav", 3); tone("musicloops/m.wav", 5)

F = "game_path,cell,name,group,status,pack,look_for,recipe,source,args,note".split(",")
R = [("assets/hats/party.png", "", "hats", "hat", "hats/h.png", "team=0.95-0.05"), ("assets/icons/home.png", "", "icons1bit", "icon", "icons1bit/i.png", "color=#d23b2e"),
     ("assets/icons/icons.png", "16,16", "icons1bit", "icon", "icons1bit/i.png", "color=#3b6fd2"), ("assets/props/tuft_0.png", "", "foliage", "plant", "foliage/g.png", "tint=#4c9a35"),
     ("assets/ui/office_supply/panel_ruled_index_card.png", "", "paper", "paper", "paper/p.png", ""), ("assets/ui/office_supply/keycap.png", "", "prompts", "pic", "prompts/k.png", ""),
     ("assets/fx/explosion.png", "", "explosions", "strip", "explosions/e.png", "cols=6"), ("assets/sfx/boing.wav", "", "sounds400", "sound", "sounds400/s.wav", ""),
     ("assets/sfx/amb_cave.wav", "", "sounds400", "loop", "sounds400/l.wav", ""), ("assets/music/sneak_rat.ogg", "", "musicloops", "music", "musicloops/m.wav", "")]


def write(rows):
    with open(T / "m.csv", "w", newline="") as f:
        w = csv.writer(f); w.writerow(F)
        for g, c, pack, rec, src, a in rows:
            w.writerow([g, c, Path(g).stem, "x", "swap", pack, "", rec, src, a, ""])


def run(*extra):
    swap.main(["--game", str(T), "--map", str(T / "m.csv"), *extra])


write(R); run("--sheet", str(Path(sys.argv[1]) if len(sys.argv) > 1 else T / "sheet.png"))
size = lambda p: Image.open(p).size
for g, *_ in R:
    if g.endswith(".png") and "/hats/" not in g:
        assert size(T / g) == size(GAME / g), g
w, h = size(T / "assets/hats/party.png"); assert w <= 24 and h <= 22, (w, h)
r, g, b, _ = Image.open(T / "assets/hats/party.png").convert("RGBA").getpixel((w // 2, h - 4)); assert r > 150 and b > 150 and g < 90, "team colour"
a, b = (Image.open(x / "assets/icons/icons.png").convert("RGBA") for x in (T, GAME))
d = swap.ImageChops.difference(a.convert("RGB"), b.convert("RGB")).getbbox(); assert d and d[0] >= 16 and d[1] >= 16 and d[2] <= 32 and d[3] <= 32, "only that cell"
for n in ("boing", "amb_cave"):
    with wave.open(str(T / "assets/sfx" / (n + ".wav"))) as f:
        assert (f.getnchannels(), f.getframerate(), f.getsampwidth()) == (1, 22050, 2)
new, old = (swap.pcm(x / "assets/sfx/boing.wav", 22050, 1) for x in (T, GAME))
assert len(new) <= len(old) * 1.25 + 1 and 0.4 < swap.loud(new) / swap.loud(old) < 1.1, "length and loudness"
new, old = (swap.pcm(x / "assets/sfx/amb_cave.wav", 22050, 1) for x in (T, GAME)); assert len(new) == len(old)
for bad in (("assets/hats/crown.png", "", "rehandev", "hat", "rehandev/x.png", ""), ("assets/hats/crown.png", "", "hats", "hat", "paper/p.png", ""),
            ("assets/hats/crown.png", "", "hats", "hat", "hats/none.png", "")):
    write([bad])
    try:
        run()
    except SystemExit:
        continue
    raise AssertionError("should have refused %s" % (bad,))

rows = list(csv.DictReader(open(Path(swap.__file__).parent / "mapping.csv", newline="")))
packs = json.loads((Path(swap.__file__).parent / "packs.json").read_text())
assert len(rows) == 321 and all((GAME / r["game_path"]).is_file() for r in rows)
assert all((r["status"] == "keep") == (r["pack"] == "") and (r["pack"] in packs or not r["pack"]) for r in rows)
shutil.rmtree(T)
print("ok")
