"""Taksim street-dressing card textures (PIL, deterministic, original drawings). py -3.10 make_dressing_cards.py
Writes game/assets/world/istanbul_taksim/dressing/:
  taksim_garland.png  2048 x 512 RGBA (drawing in the top 384 rows): a festive light garland seen face-on, drawn as glowing line art: a sagging
                      catenary cable with bulbs, three rosettes (ring + spokes) and S-scrolls between them, a tulip in
                      the middle. Spans hook to hook (card 18 m x 4.53 m, hooks at the top corners).
  taksim_flag.png     512 x 1024 RGBA: the national flag of Turkey hung vertically from a short wall pole (pole along
                      the top edge, flag below). Crescent and star after the flag law proportions (G = flag width):
                      outer circle 0.5 G wide, centred 0.5 G from the pole edge; inner circle 0.4 G, 0.0625 G further;
                      star in a 0.25 G circle, 1/3 G past the inner circle's edge... (scaled down here to sit inside).
Colours bleed into transparent pixels so mipmaps keep no dark fringe."""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "dressing")
SS = 2  # supersampling


def bleed(im, passes=8):
    a = im.getchannel("A")
    rgb = Image.new("RGB", im.size)
    rgb.paste(im.convert("RGB"), mask=a)
    mask = a.point(lambda v: 255 if v > 0 else 0)
    for _ in range(passes):
        grown = rgb.filter(ImageFilter.MaxFilter(3))
        rgb = Image.composite(rgb, grown, mask)
        mask = mask.filter(ImageFilter.MaxFilter(3))
    out = rgb.convert("RGBA")
    out.putalpha(a)
    return out


def garland():
    W, H = 2048 * SS, 384 * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    gold = (255, 196, 110, 255)
    lw = 7 * SS

    def cat(x):  # cable: hooks at the top corners, 0.9 m sag over 18 m (card 3.4 m tall -> 384 px)
        u = x / W * 2.0 - 1.0
        return int(H * 0.06 + H * 0.26 * (1.0 - u * u))
    pts = [(x, cat(x)) for x in range(0, W + 1, 8)]
    d.line(pts, fill=gold, width=lw)
    for x in range(40 * SS, W, 46 * SS):  # bulbs along the cable
        y = cat(x)
        r = 7 * SS
        d.ellipse((x - r, y - r + 6 * SS, x + r, y + r + 6 * SS), fill=(255, 226, 160, 255))

    def rosette(cx, cy, R):
        d.ellipse((cx - R, cy - R, cx + R, cy + R), outline=gold, width=lw)
        d.ellipse((cx - R * 0.45, cy - R * 0.45, cx + R * 0.45, cy + R * 0.45), outline=gold, width=lw)
        for k in range(12):
            a = 2 * math.pi * k / 12
            d.line((cx + math.cos(a) * R * 0.45, cy + math.sin(a) * R * 0.45, cx + math.cos(a) * R, cy + math.sin(a) * R), fill=gold, width=lw - 2 * SS)
        for k in range(24):  # bulbs on the rim
            a = 2 * math.pi * k / 24
            x, y = cx + math.cos(a) * R, cy + math.sin(a) * R
            d.ellipse((x - 6 * SS, y - 6 * SS, x + 6 * SS, y + 6 * SS), fill=(255, 230, 170, 255))

    def scroll(x0, x1, yc, amp, flip):
        n = 64
        pts = []
        for i in range(n + 1):
            t = i / n
            x = x0 + (x1 - x0) * t
            y = yc + amp * math.sin(t * 2 * math.pi) * (1 if not flip else -1)
            pts.append((x, y))
        d.line(pts, fill=gold, width=lw)
        for end, sgn in ((pts[0], 1), (pts[-1], -1)):  # curl at each end
            cx, cy = end
            r = amp * 0.45
            d.arc((cx - r, cy - r * 2 * sgn if sgn > 0 else cy, cx + r, cy if sgn > 0 else cy + r * 2), 0, 300, fill=gold, width=lw)

    yc = int(H * 0.62)
    R = int(H * 0.26)
    rosette(int(W * 0.2), yc, R)
    rosette(int(W * 0.8), yc, R)
    scroll(int(W * 0.2) + R + 10 * SS, int(W * 0.5) - 95 * SS, yc, H * 0.1, False)
    scroll(int(W * 0.5) + 95 * SS, int(W * 0.8) - R - 10 * SS, yc, H * 0.1, True)
    scroll(30 * SS, int(W * 0.2) - R - 10 * SS, yc - H * 0.05, H * 0.07, True)
    scroll(int(W * 0.8) + R + 10 * SS, W - 30 * SS, yc - H * 0.05, H * 0.07, False)
    # tulip in the middle: three petals and a stem
    cx, top, bot = W // 2, int(H * 0.36), int(H * 0.95)
    d.line((cx, int(H * 0.62), cx, bot), fill=gold, width=lw)
    d.polygon([(cx, top), (cx + 55 * SS, int(H * 0.5)), (cx + 40 * SS, int(H * 0.66)), (cx, int(H * 0.6)), (cx - 40 * SS, int(H * 0.66)), (cx - 55 * SS, int(H * 0.5))], outline=gold, width=lw)
    d.line((cx, top + 10 * SS, cx, int(H * 0.6)), fill=gold, width=lw - 2 * SS)
    d.arc((cx - 70 * SS, int(H * 0.68), cx, int(H * 0.88)), 270, 90, fill=gold, width=lw)
    d.arc((cx, int(H * 0.68), cx + 70 * SS, int(H * 0.88)), 90, 270, fill=gold, width=lw)
    # hanger wires from cable down to each rosette and the tulip
    for x, y in ((int(W * 0.2), yc - R), (int(W * 0.8), yc - R), (cx, top)):
        d.line((x, cat(x), x, y), fill=gold, width=3 * SS)
    small = im.resize((W // SS, H // SS), Image.LANCZOS)
    pot = Image.new("RGBA", (W // SS, 512), (0, 0, 0, 0))  # power-of-two height; the drawing fills the top 384 rows
    pot.paste(small, (0, 0))
    return bleed(pot)


def flag():
    W, H = 512 * SS, 1024 * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pole_h = 28 * SS
    d.rectangle((0, 0, W, pole_h), fill=(52, 52, 56, 255))  # wall pole (along the card's top edge)
    d.ellipse((W - 2 * pole_h, -pole_h // 2, W, pole_h + pole_h // 2), fill=(196, 160, 70, 255))  # brass finial
    red = (227, 10, 23, 255)
    fx0, fy0, fx1, fy1 = 24 * SS, pole_h + 6 * SS, W - 60 * SS, H - 8 * SS  # flag cloth, hung from rings
    d.rectangle((fx0, fy0, fx1, fy1), fill=red)
    for x in range(fx0 + 10 * SS, fx1, 60 * SS):
        d.ellipse((x - 6 * SS, pole_h - 4 * SS, x + 6 * SS, pole_h + 10 * SS), outline=(52, 52, 56, 255), width=3 * SS)
    # vertical hanging: the hoist is the top edge, the crescent opens downwards (rotated flag)
    G = fx1 - fx0
    cx = (fx0 + fx1) / 2.0
    c1 = fy0 + 0.5 * G
    white = (255, 255, 255, 255)
    r1, r2 = 0.25 * G, 0.2 * G
    d.ellipse((cx - r1, c1 - r1, cx + r1, c1 + r1), fill=white)
    c2 = c1 + 0.0625 * G
    d.ellipse((cx - r2, c2 - r2, cx + r2, c2 + r2), fill=red)
    sc = c2 + r2 + (1.0 / 3.0) * G * 0.4  # star centre, a little below the crescent's opening
    rs = 0.125 * G
    star = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5  # one point towards the crescent (upwards in the hung flag)
        r = rs if k % 2 == 0 else rs * 0.382
        star.append((cx + r * math.cos(a), sc - r * math.sin(a)))
    d.polygon(star, fill=white)
    # cloth shading: a few soft vertical folds
    shade = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(shade)
    for i, x in enumerate(range(fx0, fx1, 70 * SS)):
        sd.rectangle((x, fy0, x + 30 * SS, fy1), fill=26 if i % 2 else 0)
    shade = shade.filter(ImageFilter.GaussianBlur(14 * SS))
    rgb = Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), im.convert("RGB"), shade)
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return bleed(out.resize((W // SS, H // SS), Image.LANCZOS))


os.makedirs(OUT, exist_ok=True)
garland().save(os.path.join(OUT, "taksim_garland.png"), optimize=True)
flag().save(os.path.join(OUT, "taksim_flag.png"), optimize=True)
print("DRESSING_CARDS", OUT)
