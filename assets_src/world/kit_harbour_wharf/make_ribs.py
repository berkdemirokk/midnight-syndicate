"""Container rib texture for the flat-colour container materials (the wharf's LOD1 stack boxes and the city's container prop):
a 1 m tile (kit UVs are in metres) with four vertical ridges, faint grime streaks. Writes out_port/textures/container_ribs_*.png.
py -3.10 make_ribs.py   (numpy and Pillow only)"""
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out_port", "textures")
N = 256


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = np.random.default_rng(11)
    u = (np.arange(N) / N)[None, :].repeat(N, 0)
    v = (np.arange(N) / N)[:, None].repeat(N, 1)
    phase = u * 4.0 * 2.0 * np.pi  # 25 cm pitch
    h = 0.5 + 0.5 * np.sign(np.sin(phase)) * np.abs(np.sin(phase)) ** 0.6  # trapezoid ridge
    streak = np.repeat(rng.random((1, N // 4)), 4, axis=1).repeat(N, 0) * 0.5 + 0.5
    grime = 1.0 - 0.18 * streak * (0.4 + 0.6 * v)
    albedo = (0.62 + 0.38 * h) * grime
    img = np.clip(albedo, 0, 1)
    Image.fromarray((np.stack([img] * 3, -1) * 255).astype(np.uint8)).save(os.path.join(OUT, "container_ribs_basecolor.png"))
    dh = np.gradient(h, axis=1) * N / (4.0 * 2.0 * np.pi) * 0.02
    nx = -dh * 4.0
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + nz * nz)
    nrm = np.stack([nx / ln * 0.5 + 0.5, np.full_like(nx, 0.5), nz / ln * 0.5 + 0.5], -1)
    Image.fromarray((nrm * 255).astype(np.uint8)).save(os.path.join(OUT, "container_ribs_normal.png"))


main()
