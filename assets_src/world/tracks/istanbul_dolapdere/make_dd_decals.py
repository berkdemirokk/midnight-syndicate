#!/usr/bin/env python3
"""Dolapdere wall decal atlas: torn street posters and spray-paint tags, all procedural and original (no text, no brands).

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/make_dd_decals.py
Writes game/assets/world/istanbul_dolapdere/dd_decals.png, 1024x512 RGBA, a 4x2 grid of 256x256 cells:
row 0 = posters (paper layers, colour blocks, line bars that read as print from the street), row 1 = graffiti
(fat outlined strokes with drips). Alpha is the decal coverage; dd_facade.gdshader blends it on the ground floor.
Deterministic (fixed seed).
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "dd_decals.png")
C = 256
rng = random.Random(4172)

PAPER = [(236, 228, 205), (224, 210, 170), (240, 236, 226), (214, 196, 160)]
INK = [(196, 38, 34), (24, 28, 36), (230, 180, 30), (30, 96, 160), (200, 80, 30), (40, 120, 70), (160, 40, 110)]
SPRAY = [(230, 70, 50), (250, 250, 245), (40, 170, 210), (250, 200, 40), (30, 30, 34), (200, 60, 170), (90, 200, 90)]


def torn_mask(w, h, edge):
    """Paper with a ragged outline and a torn-off corner."""
    m = Image.new("L", (C, C), 0)
    d = ImageDraw.Draw(m)
    x0, y0 = (C - w) // 2, (C - h) // 2
    pts = []
    for i in range(24):
        t = i / 24.0
        pts.append((x0 + t * w, y0 + rng.uniform(-edge, edge)))
    for i in range(24):
        t = i / 24.0
        pts.append((x0 + w + rng.uniform(-edge, edge), y0 + t * h))
    for i in range(24):
        t = i / 24.0
        # bottom edge: often ripped up in a curve
        rip = (math.sin(t * math.pi) * h * 0.25) if rng.random() < 0.5 else 0.0
        pts.append((x0 + w - t * w, y0 + h - rip * rng.uniform(0.6, 1.0) + rng.uniform(-edge, edge)))
    for i in range(24):
        t = i / 24.0
        pts.append((x0 + rng.uniform(-edge, edge), y0 + h - t * h))
    d.polygon(pts, fill=255)
    return m, (x0, y0)


def poster(cell):
    img = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    layers = rng.randint(2, 3)
    for k in range(layers):
        w, h = rng.randint(150, 210), rng.randint(190, 236)
        m, (x0, y0) = torn_mask(w, h, 3 + 4 * k)
        sh = Image.new("RGBA", (C, C), PAPER[rng.randrange(len(PAPER))] + (255,))
        d = ImageDraw.Draw(sh)
        ink = INK[rng.randrange(len(INK))]
        ink2 = INK[rng.randrange(len(INK))]
        style = (cell + k) % 3
        if style == 0:  # big colour band and a disc
            d.rectangle([x0, y0 + h * 0.15, x0 + w, y0 + h * 0.55], fill=ink)
            r = w * 0.18
            d.ellipse([x0 + w * 0.6 - r, y0 + h * 0.35 - r, x0 + w * 0.6 + r, y0 + h * 0.35 + r], fill=ink2)
        elif style == 1:  # diagonal split
            d.polygon([(x0, y0), (x0 + w, y0), (x0, y0 + h * 0.7)], fill=ink)
        else:  # frame and a block
            d.rectangle([x0 + 8, y0 + 8, x0 + w - 8, y0 + h - 8], outline=ink, width=6)
            d.rectangle([x0 + w * 0.2, y0 + h * 0.2, x0 + w * 0.8, y0 + h * 0.45], fill=ink2)
        # print lines: bars that read as headline and small type, never letters
        yy = y0 + h * 0.62
        d.rectangle([x0 + w * 0.12, yy, x0 + w * rng.uniform(0.6, 0.88), yy + 12], fill=ink)
        yy += 22
        for _ in range(rng.randint(3, 5)):
            d.rectangle([x0 + w * 0.12, yy, x0 + w * rng.uniform(0.4, 0.85), yy + 4], fill=(40, 40, 44))
            yy += 10
        a = np.array(sh)
        mm = np.array(m)
        # sun fade and dirt on the paper
        noise = np.array(Image.effect_noise((C, C), 40).filter(ImageFilter.GaussianBlur(3)), np.float32) / 255.0
        a[..., :3] = np.clip(a[..., :3] * (0.78 + 0.3 * noise[..., None]) + 18, 0, 255).astype(np.uint8)
        a[..., 3] = mm
        layer = Image.fromarray(a, "RGBA")
        off = (rng.randint(-14, 14), rng.randint(-10, 10))
        img.alpha_composite(layer, off)
    return img


def tag(cell):
    img = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    col = SPRAY[rng.randrange(len(SPRAY))]
    out = SPRAY[rng.randrange(len(SPRAY))]
    if out == col:
        out = (20, 20, 24)
    pts = []
    x = rng.uniform(30, 60)
    y = rng.uniform(90, 140)
    for i in range(rng.randint(5, 8)):
        pts.append((x, y))
        x += rng.uniform(18, 34)
        y = min(max(y + rng.uniform(-50, 50), 50), 190)
    stroke = Image.new("L", (C, C), 0)
    d = ImageDraw.Draw(stroke)
    width = rng.randint(14, 22)
    # loops and bars: an abstract tag, not letters
    for i in range(len(pts) - 1):
        d.line([pts[i], pts[i + 1]], fill=255, width=width, joint="curve")
        if rng.random() < 0.5:
            cx, cy = pts[i]
            r = rng.uniform(14, 26)
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=255, width=width // 2)
    # drips
    for _ in range(rng.randint(3, 6)):
        px, py = pts[rng.randrange(len(pts))]
        d.line([(px, py), (px + rng.uniform(-2, 2), py + rng.uniform(20, 60))], fill=255, width=3)
    halo = stroke.filter(ImageFilter.MaxFilter(9))
    soft = stroke.filter(ImageFilter.GaussianBlur(1.2))
    halo = halo.filter(ImageFilter.GaussianBlur(1.5))
    base = Image.new("RGBA", (C, C), out + (0,))
    base.putalpha(halo.point(lambda v: int(v * 0.9)))
    fill = Image.new("RGBA", (C, C), col + (0,))
    sp = np.array(soft, np.float32)
    grain = np.array(Image.effect_noise((C, C), 60), np.float32) / 255.0
    fa = np.clip(sp * (0.75 + 0.35 * grain), 0, 255).astype(np.uint8)  # spray grain
    fill.putalpha(Image.fromarray(fa, "L"))
    img.alpha_composite(base)
    img.alpha_composite(fill)
    return img


def main():
    atlas = Image.new("RGBA", (C * 4, C * 2), (0, 0, 0, 0))
    for i in range(4):
        atlas.alpha_composite(poster(i), (i * C, 0))
        atlas.alpha_composite(tag(i), (i * C, C))
    a = np.array(atlas)
    # colour under zero alpha = mean decal colour, so mipmaps do not bleed black halos
    m = a[..., 3] == 0
    a[m, :3] = (120, 110, 100)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(a, "RGBA").save(OUT, optimize=True)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
