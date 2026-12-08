"""Varnished wood grain for M_Wood (woodie panels): a tileable greyscale-warm picture the engine multiplies with each
part's own tone (vertex colour). Grain lines run along u (the car's length in the triplanar projection), so the
stripes vary along v. Procedural and original; no source picture.

py -3.10 assets_src/vehicles/shared/make_wood_grain.py  ->  game/assets/vehicles/shared/car_wood_grain.jpg
"""
import os

import numpy as np
from PIL import Image

N = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "..", "game", "assets", "vehicles", "shared", "car_wood_grain.jpg")


def tile_noise(rng, cells_u, cells_v):
    """Smooth periodic value noise on an N x N grid (cells_u x cells_v lattice, cosine interpolation)."""
    g = rng.random((cells_v, cells_u))
    u = np.arange(N) / N * cells_u
    v = np.arange(N) / N * cells_v
    u0 = np.floor(u).astype(int)
    v0 = np.floor(v).astype(int)
    fu = (1 - np.cos((u - u0) * np.pi)) / 2
    fv = (1 - np.cos((v - v0) * np.pi)) / 2
    a = g[np.ix_(v0 % cells_v, u0 % cells_u)]
    b = g[np.ix_(v0 % cells_v, (u0 + 1) % cells_u)]
    c = g[np.ix_((v0 + 1) % cells_v, u0 % cells_u)]
    d = g[np.ix_((v0 + 1) % cells_v, (u0 + 1) % cells_u)]
    top = a + (b - a) * fu[None, :]
    bot = c + (d - c) * fu[None, :]
    return top + (bot - top) * fv[:, None]


def main():
    rng = np.random.default_rng(1957)
    v = np.arange(N)[:, None] / N
    # long, gently wandering growth rings: phase warped by low-frequency noise stretched along u
    warp = tile_noise(rng, 2, 5) * 2.6 + tile_noise(rng, 5, 12) * 0.7 + tile_noise(rng, 11, 40) * 0.12
    rings = np.sin((v * 17 + warp) * 2 * np.pi)
    late = np.clip((rings + 0.15) / 1.15, 0, 1) ** 7  # thin dark latewood lines of uneven weight
    late *= 0.45 + 0.55 * tile_noise(rng, 3, 9)
    fibre = tile_noise(rng, 48, 700) * 0.6 + tile_noise(rng, 96, 1024) * 0.4  # fine pores along the grain
    streak = tile_noise(rng, 6, 90)  # long tone streaks between the rings
    blotch = tile_noise(rng, 3, 6)
    shade = 0.86 - 0.30 * late - 0.16 * (fibre - 0.5) - 0.14 * (streak - 0.5) - 0.10 * (blotch - 0.5)
    shade = np.clip(shade, 0, 1)
    # warm cast: the vertex tone sets the species, the picture only a little amber in the varnish
    rgb = np.stack([shade, shade * 0.93, shade * 0.84], axis=-1)
    img = Image.fromarray((rgb * 255).astype(np.uint8))
    img.save(os.path.abspath(OUT), quality=92)
    print("wrote", os.path.abspath(OUT), img.size)


if __name__ == "__main__":
    main()
