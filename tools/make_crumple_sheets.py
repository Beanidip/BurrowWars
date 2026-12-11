"""Pack the four crumpled-paper damage sheets into one 256 x 256 texture.

    python3 tools/make_crumple_sheets.py SRC_DIR

SRC_DIR holds the four source sheets, lightest crumple first:
    1.(png|webp) .. 4.(png|webp)   (transparent; the creases are dark, in alpha)
Each sheet is laid over white, cropped to its creased square, shrunk to
256 px (chunky enough for the paper look at block scale) and stored as crease
darkness (0 = clean, 1 = darkest) in one channel: R = stage 1 ... A = stage 4.
assets/shaders/crumple.gdshader blends between the channels by damage.
Writes assets/fx/crumple_sheets.png.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 256
OUT = Path(__file__).resolve().parent.parent / "assets" / "fx" / "crumple_sheets.png"


def darkness(path: Path) -> np.ndarray:
    im = np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255.0
    rgb, al = im[..., :3], im[..., 3:4]
    grey = (rgb * al + (1.0 - al)).mean(axis=2)          # laid over white
    ys, xs = np.where(grey < 0.985)                        # the creased square (drops a blank margin)
    side = min(xs.max() - xs.min(), ys.max() - ys.min()) + 1
    grey = grey[ys.min():ys.min() + side, xs.min():xs.min() + side]
    small = Image.fromarray(((1.0 - grey) * 255).astype("uint8")).resize((SIZE, SIZE), Image.Resampling.BOX)
    d = np.asarray(small).astype(float) / 255.0
    return np.clip((d ** 0.85) * 1.35, 0.0, 1.0)            # (thin creases fade when shrunk: lift them back)


def main() -> None:
    src = Path(sys.argv[1])
    files = []
    for i in range(1, 5):
        hits = sorted(src.glob(f"{i}.*"))
        if not hits:
            sys.exit(f"make_crumple_sheets: {src}/{i}.png (or .webp) is missing")
        files.append(hits[0])
    packed = np.stack([darkness(f) for f in files], axis=2)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((packed * 255).round().astype("uint8"), "RGBA").save(OUT)
    print(f"{OUT}: {SIZE} x {SIZE}, stages {[f.name for f in files]}")


if __name__ == "__main__":
    main()
