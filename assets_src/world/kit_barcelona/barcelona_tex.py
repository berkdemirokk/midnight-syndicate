"""Barcelona kit: generated textures (numpy only, project-owned, no downloads).

panot  : original 4-lobed "flower" pavement tile in the Barcelona sidewalk tradition (a rose curve r = R |cos 2t| with four
         buds on the diagonals, raised on a flat grey slab). 512 px = 2 x 2 tiles = 0.4 m. Three maps (base, normal, roughness).
mosaic : trencadis (broken ceramic) mosaic, 256 px, white / teal / blue / green / gold shards with dark grout.
"""
import numpy as np


def _smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def gen_panot(seed=51):
    N, T = 512, 256                       # texture px, one tile px
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:T, 0:T].astype(np.float32)
    x = (xx + 0.5) / T * 2.0 - 1.0
    y = (yy + 0.5) / T * 2.0 - 1.0
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    petal = 0.70 * np.abs(np.cos(2.0 * th)) ** 0.8          # four lobes on the axes
    d_petal = (petal - r)                                    # >0 inside a lobe
    h = _smooth(d_petal / 0.10)
    for sx in (-1, 1):                                       # four round buds on the diagonals
        for sy in (-1, 1):
            d = np.sqrt((x - sx * 0.62) ** 2 + (y - sy * 0.62) ** 2)
            h = np.maximum(h, _smooth((0.17 - d) / 0.06))
    h = np.maximum(h, _smooth((0.10 - r) / 0.05))            # centre boss
    edge = np.minimum(np.minimum(x + 1, 1 - x), np.minimum(y + 1, 1 - y))
    h *= _smooth(edge / 0.035)                               # joint groove at the tile edge
    h = h * 0.85 + 0.15 * _smooth(edge / 0.05)
    h = np.tile(h, (2, 2))
    noise = rng.normal(0.0, 0.012, (N, N)).astype(np.float32)
    # a little tile-to-tile tone drift keeps the repeat from reading as a stamp
    tone = np.kron(rng.uniform(0.94, 1.06, (2, 2)).astype(np.float32), np.ones((T, T), np.float32))
    g = (0.50 + 0.10 * h) * tone + noise
    base = np.stack([g * 1.0, g * 0.985, g * 0.95], -1)
    base = np.clip(base, 0, 1).astype(np.float32)
    gy, gx = np.gradient(h)
    s = 7.0
    nx, ny = -gx * s, gy * s
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    normal = (np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5).astype(np.float32)
    rough = np.clip(0.80 - 0.12 * h + noise, 0.3, 1.0)
    rough = np.stack([rough] * 3, -1).astype(np.float32)
    return base, normal, rough


def gen_mosaic(seed=61):
    N = 256
    rng = np.random.default_rng(seed)
    pts = []
    g = 22
    for j in range(g):
        for i in range(g):
            pts.append(((i + rng.uniform(0.1, 0.9)) / g * N, (j + rng.uniform(0.1, 0.9)) / g * N))
    pts = np.array(pts, np.float32)
    pal = np.array([[0.93, 0.92, 0.86], [0.10, 0.52, 0.52], [0.10, 0.28, 0.55], [0.16, 0.50, 0.28],
                    [0.83, 0.66, 0.20], [0.93, 0.92, 0.86], [0.12, 0.40, 0.45]], np.float32)
    col = pal[rng.integers(0, len(pal), len(pts))] * rng.uniform(0.8, 1.1, (len(pts), 1)).astype(np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    best = np.full((N, N), 1e9, np.float32)
    best2 = np.full((N, N), 1e9, np.float32)
    idx = np.zeros((N, N), np.int32)
    for k, (px, py) in enumerate(pts):
        for ox in (-N, 0, N):                                # wrap so the strip tiles
            for oy in (-N, 0, N):
                d = (xx - px - ox) ** 2 + (yy - py - oy) ** 2
                m = d < best
                best2 = np.where(m, best, np.minimum(best2, d))
                idx = np.where(m, k, idx)
                best = np.where(m, d, best)
    img = col[idx]
    grout = (np.sqrt(best2) - np.sqrt(best)) < 1.6
    img[grout] = np.array([0.16, 0.15, 0.14], np.float32)
    return np.clip(img, 0, 1).astype(np.float32)
