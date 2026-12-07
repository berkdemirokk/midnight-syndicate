#!/usr/bin/env python3
"""Street-name plaque textures (1024 x 512, power of two) for the Barcelona kit: python3 build_plaques_tex.py
Cream enamel/stone plate, thin dark double border, black serif lettering ("Carrer de" small, the name large), grain
and a few chips so it does not read as a flat colour. The lettering is rasterised with Liberation Serif Bold
(SIL OFL 1.1, Red Hat / Google, system font); only the rendered pixels ship, not the font. If it is missing the
repo's Anton (OFL, game/assets/branding/fonts) is used. Deterministic (fixed seeds). Needs Pillow.
Writes plaques_out/textures/plaque_<id>.png"""
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plaques_bcn_spec as spec  # noqa: E402

OUT = os.path.join(HERE, "plaques_out", "textures")
W, H = 1024, 512
FONTS = ["/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
         os.path.join(HERE, "..", "..", "..", "game", "assets", "branding", "fonts", "Anton-Regular.ttf")]
INK = (20, 18, 17)
NAVY = (22, 40, 70)


def font(size):
    for p in FONTS:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    raise SystemExit("no font found")


def fit(draw, text, max_w, start, lo=40):
    s = start
    while s > lo:
        f = font(s)
        if draw.textlength(text, font=f) <= max_w:
            return f
        s -= 2
    return font(lo)


def centred(draw, text, f, cy, fill):
    w = draw.textlength(text, font=f)
    asc, desc = f.getmetrics()
    draw.text(((W - w) / 2, cy - (asc + desc) / 2), text, font=f, fill=fill)


def make(pid, l1, l2, style, seed):
    rnd = random.Random(seed)
    base = Image.new("RGB", (W, H), (233, 226, 208))
    px = base.load()
    # low-frequency mottling + fine grain, deterministic
    low = Image.effect_noise((W // 16, H // 16), 38).resize((W, H), Image.BICUBIC)
    fine = Image.effect_noise((W, H), 14)
    lp, fp = low.load(), fine.load()
    for y in range(H):
        for x in range(W):
            n = (lp[x, y] - 128) * 0.10 + (fp[x, y] - 128) * 0.07
            r, g, b = px[x, y]
            px[x, y] = (int(max(0, min(255, r + n))), int(max(0, min(255, g + n))), int(max(0, min(255, b + n * 1.1))))
    d = ImageDraw.Draw(base)
    ink = NAVY if style == "promenade" else INK
    # border: outer margin of 24 px stays plain cream (the slab sides sample it), then a thick and a hair line
    d.rounded_rectangle((26, 26, W - 27, H - 27), radius=22, outline=ink, width=11)
    d.rounded_rectangle((48, 48, W - 49, H - 49), radius=12, outline=ink, width=3)
    # lettering
    inner = W - 2 * 120
    f1 = fit(d, l1, inner * (0.62 if style == "promenade" else 0.52), 92, 60)
    f2 = fit(d, l2, inner, 172, 70)
    if style == "promenade":
        centred(d, l1, f1, 150, ink)
        centred(d, l2, f2, 300, ink)
        # small wave rule under the name
        pts = []
        for x in range(300, W - 300 + 1, 6):
            import math
            pts.append((x, 415 + 7 * math.sin((x - 300) / 22.0)))
        d.line(pts, fill=ink, width=5)
    else:
        centred(d, l1, f1, 138, ink)
        # hairline rule between the two lines
        d.line((W // 2 - 90, 205, W // 2 + 90, 205), fill=ink, width=3)
        centred(d, l2, f2, 322, ink)
    # a few age chips and a faint vertical stain, only in the cream, never over the lettering rows' core
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    for _ in range(26):
        x, y = rnd.randint(70, W - 70), rnd.randint(70, H - 70)
        r = rnd.randint(1, 3)
        od.ellipse((x - r, y - r, x + r, y + r), fill=(70, 62, 50, rnd.randint(30, 70)))
    for _ in range(3):
        x = rnd.randint(120, W - 120)
        od.rectangle((x, 60, x + rnd.randint(6, 14), H - 60), fill=(90, 80, 60, 14))
    ov = ov.filter(ImageFilter.GaussianBlur(1.2))
    base = Image.alpha_composite(base.convert("RGBA"), ov).convert("RGB")
    return base.filter(ImageFilter.GaussianBlur(0.35))


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, (pid, l1, l2, style) in enumerate(spec.PLAQUES):
        img = make(pid, l1, l2, style, 7000 + i)
        p = os.path.join(OUT, "plaque_%s.png" % pid)
        img.save(p, optimize=True)
        print("wrote", p, img.size)
    # font coverage proof strip (not shipped): every Catalan diacritic
    strip = Image.new("RGB", (1400, 140), (233, 226, 208))
    sd = ImageDraw.Draw(strip)
    sd.text((20, 25), "à è é í ò ó ú ç ï ü l·l  À È É Í Ò Ó Ú Ç L·L", font=font(70), fill=INK)
    strip.save(os.path.join(HERE, "plaques_out", "diacritics_strip.png"))


main()
