#!/usr/bin/env python3
"""Dolapdere show workshop: the big painted board over the lift bay (concept 06_Dolapdere: a wide dark board with the
workshop's name in tall white capitals, two red stripes and a column of trades). Invented name YOKUSBASI OTO SERVIS,
generic trade words, no brand, no logo. Lettering in Anton (OFL, game/assets/branding/fonts). Weathered: grime, a dark
lower edge, rust runs under the fixing bolts. DolapdereDressing._show_workshop maps it onto the parapet of one shed and
lets it glow a little at night (emission = the picture).

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/make_dd_service_sign.py
Writes game/assets/world/istanbul_dolapdere/dd_service_sign.png, 2048x512 RGB (4:1, the board is 7.3 x 1.83 m on the
left half of the parapet: the race camera sees that end, the HUD timer and the screen edge cut the right end).
Deterministic (fixed seed).
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "dd_service_sign.png")
FONT = os.path.join(REPO, "game", "assets", "branding", "fonts", "Anton-Regular.ttf")
W, H = 2048, 512
BOARD = (30, 33, 38)
INK = (238, 234, 224)
RED = (168, 28, 24)
TRADES = ["MOTOR", "MEKANİK", "ELEKTRİK", "KAPORTA", "BOYA"]


def fit(d, text, max_w, max_h):
    size = max_h
    while size > 10:
        f = ImageFont.truetype(FONT, size)
        l, t, r, b = d.textbbox((0, 0), text, font=f)
        if r - l <= max_w and b - t <= max_h:
            return f, (l, t, r, b)
        size -= 2
    return f, d.textbbox((0, 0), text, font=f)


def stretched(im, text, x, y, h, sx):
    """Paints text h px tall at (x, y), widened sx times (Anton is condensed; the concept's board letters are broad)."""
    f = ImageFont.truetype(FONT, h)
    l, t, r, b = ImageDraw.Draw(im).textbbox((0, 0), text, font=f)
    mask = Image.new("L", (r - l, b - t), 0)
    ImageDraw.Draw(mask).text((-l, -t), text, font=f, fill=255)
    mask = mask.resize((int((r - l) * sx), h), Image.LANCZOS)
    im.paste(Image.new("RGB", mask.size, INK), (x, y), mask)


def main():
    rng = random.Random(20261211)
    im = Image.new("RGB", (W, H), (12, 12, 12))
    d = ImageDraw.Draw(im)
    d.rectangle([6, 6, W - 7, H - 7], fill=BOARD)
    d.rectangle([14, 14, W - 15, H - 15], outline=(120, 122, 124), width=3)
    # the name in two lines, as the concept's board, left-aligned: the left end is what the race camera sees
    stretched(im, "YOKUŞBAŞI", 50, 38, 215, 1.35)
    stretched(im, "OTO SERVİS", 300, 290, 190, 1.35)
    # two red stripes beside the second line
    for k in range(2):
        y = 335 + k * 64
        d.rectangle([50, y, 260, y + 36], fill=RED)
    # the trades in a column on a divider at the right end
    xd = 1560
    d.rectangle([xd, 40, xd + 6, H - 40], fill=(150, 150, 150))
    fs, _ = fit(d, "ELEKTRİK", 330, 66)
    for i, t in enumerate(TRADES):
        y = 44 + i * 86
        d.ellipse([xd + 30, y + 28, xd + 48, y + 46], fill=INK)
        d.text((xd + 64, y), t, font=fs, fill=INK)
    # weather: blotchy grime, darker lower edge, rust runs under four bolts
    a = np.asarray(im, dtype=np.float32)
    noise = np.asarray(Image.fromarray((np.random.RandomState(7).rand(16, 64) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255.0
    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    a *= (0.8 + 0.28 * noise[:, :, None]) * (1.0 - 0.3 * yy[:, :, None] ** 3)
    for bx in (40, 700, 1350, 1990):
        bx += rng.randint(-20, 20)
        ln = rng.randint(120, 340)
        for yv in range(22, min(H - 12, 22 + ln)):
            w = 3 + (yv - 22) * 0.03
            k = 0.55 * (1.0 - (yv - 22) / ln)
            x0r, x1r = int(bx - w), int(bx + w) + 1
            a[yv, x0r:x1r] = a[yv, x0r:x1r] * (1.0 - k) + np.array([96, 46, 20], dtype=np.float32) * k
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
    out.save(OUT, optimize=True)
    print("wrote", OUT, out.size)


if __name__ == "__main__":
    main()
