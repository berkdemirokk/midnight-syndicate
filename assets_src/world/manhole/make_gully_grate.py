"""Cast-iron gully grate, drawn from scratch (no third-party source): worn bars 5 cm apart with dark slots between them and
a cross bar every 20 cm. Tiles over 0.2 m; M_Grate projects it in world space because the road decal has no UVs.
Output: game/assets/world/materials/gully_grate.png. Run: py -3.10 assets_src/world/manhole/make_gully_grate.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

N = 128
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "..", "game", "assets", "world", "materials", "gully_grate.png")


def main():
    rng = np.random.default_rng(11)
    ys, xs = np.mgrid[0:N, 0:N]
    bar = np.abs(((xs + 0.5) / (N / 4.0)) % 1.0 - 0.5) * 2.0  # 0 at the bar's centre, 1 in the slot's centre
    cross = np.abs((ys + 0.5) / N - 0.5) * 2.0  # 1 at the tile's edge
    iron = np.where((bar < 0.56) | (cross > 0.86), 1.0, 0.0)
    worn = 0.40 + 0.08 * (1.0 - np.clip(bar / 0.56, 0, 1))  # the bar tops are rubbed a little lighter
    g = iron * worn + (1.0 - iron) * 0.07 + rng.normal(0.0, 0.015, (N, N))
    img = Image.fromarray((np.clip(g, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.6))
    Image.merge("RGB", (img, img, img)).save(OUT, optimize=True)


if __name__ == "__main__":
    main()
