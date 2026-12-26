#!/usr/bin/env python3
"""Numbered sheets from tools/pico_shots.sh's pictures (needs Pillow):
  tools/pico_sheet.py OUTDIR SHEET.png 25 26 27 ...           all the models
  tools/pico_sheet.py OUTDIR SHEET.png --match 26 35 34 ...   in a match
"""
import re
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

args = [a for a in sys.argv[1:] if a != "--match"]
match = "--match" in sys.argv
src, sheet, ids = Path(args[0]), args[1], [int(a) for a in args[2:]]
root = Path(__file__).resolve().parent.parent
names = re.findall(r'^\t\{"name": "([^"]*)"', (root / "scripts/actors/pico_looks.gd").read_text(), re.M)
font = ImageFont.load_default(28)
w, h = (960, 540) if match else (1000, 290)
gap, top = 16, 46
page = Image.new("RGB", (2 * w + 3 * gap, (len(ids) + 1) // 2 * (h + top + gap) + gap), (250, 246, 236))
draw = ImageDraw.Draw(page)
for j, n in enumerate(ids):
    x, y = gap + j % 2 * (w + gap), gap + j // 2 * (h + top + gap)
    draw.text((x, y + 4), f"{n}  {names[n - 1]}", fill=(40, 30, 25), font=font)
    im = Image.open(src / (f"hand_{n}.png" if match else f"look_{n}.png")).convert("RGB")
    im = im.crop((330, 205, 1010, 587)) if match else im
    page.paste(im.resize((w, h), Image.LANCZOS), (x, y + top))
page.save(sheet)
