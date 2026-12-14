"""Cast-iron manhole cover, drawn from scratch (no third-party source): a darker seat gap, a frame ring, a groove and a
lid with a diamond tread, two lifting-key slots and a smooth centre boss. UV centre (0.5, 0.5); the rim vertices of the road
decal sit at uv radius 0.5. Output: game/assets/world/materials/manhole_cover.png (albedo) and manhole_cover_n.png (normal).
Run: py -3.10 assets_src/world/manhole/make_manhole_cover.py
"""
import os
import numpy as np
from PIL import Image

N = 256
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "..", "game", "assets", "world", "materials")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def main():
    rng = np.random.default_rng(7)
    ys, xs = np.mgrid[0:N, 0:N]
    u = (xs + 0.5) / N * 2 - 1
    v = (ys + 0.5) / N * 2 - 1
    r = np.hypot(u, v)  # 1.0 at the decal rim vertices
    height = np.zeros((N, N))
    iron = np.full((N, N), 0.34)

    # seat gap: the dark ring where the lid meets the road
    seat = smooth(0.94, 0.985, r)
    # frame ring: slightly proud
    frame = smooth(0.78, 0.80, r) * (1 - smooth(0.93, 0.945, r))
    height += frame * 0.5
    # groove between frame and lid
    groove = smooth(0.74, 0.755, r) * (1 - smooth(0.775, 0.79, r))
    height -= groove * 0.7
    # diamond tread on the lid
    d = 0.115
    a = (u + v) / d
    b = (u - v) / d
    tread = (1 - np.abs(np.sin(np.pi * a)) ** 0.7) * (1 - np.abs(np.sin(np.pi * b)) ** 0.7)
    lid = 1 - smooth(0.73, 0.75, r)
    boss = 1 - smooth(0.17, 0.2, r)
    height += tread * 0.55 * lid * (1 - boss)
    # centre boss with two concentric rings
    height += boss * 0.45 + (1 - smooth(0.075, 0.09, r)) * 0.15
    ring = (np.abs(r - 0.28) < 0.012) * lid
    height += ring * 0.4
    # lifting-key slots
    for cx in (-0.42, 0.42):
        slot = (np.abs(u - cx) < 0.055) * (np.abs(v) < 0.20)
        height -= slot * 0.8
    for cy in (-0.42, 0.42):
        slot = (np.abs(v - cy) < 0.04) * (np.abs(u) < 0.16)
        height -= slot * 0.8

    iron += (height - 0.25) * 0.11
    iron *= 1 - 0.55 * groove
    iron *= 1 - 0.8 * seat
    iron += rng.normal(0, 0.012, (N, N))  # casting grain
    iron = np.clip(iron, 0.02, 1.0)
    # slightly cool, never brown
    rgb = np.stack([iron * 0.97, iron * 0.985, iron * 1.03], axis=-1)
    albedo = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)

    gy, gx = np.gradient(height)
    nx = -gx * 6.0
    ny = -gy * 6.0
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([nx / ln, ny / ln, nz / ln], axis=-1) * 0.5 + 0.5
    nrm_img = (np.clip(nrm, 0, 1) * 255).astype(np.uint8)

    os.makedirs(ROOT, exist_ok=True)
    Image.fromarray(albedo).save(os.path.join(ROOT, "manhole_cover.png"), optimize=True)
    Image.fromarray(nrm_img).save(os.path.join(ROOT, "manhole_cover_n.png"), optimize=True)


if __name__ == "__main__":
    main()
