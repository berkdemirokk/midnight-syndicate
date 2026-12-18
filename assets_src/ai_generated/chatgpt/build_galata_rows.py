"""Galata facade rows: packs the two single-house elevations of galata_facades/ into two photo-front pictures of four
houses each (the format PhotoFronts reads), derives their night pictures, writes their relief entries to
game/world/istanbul_galata/galata_relief.json (GalataFronts reads them) and makes the PBR set with build_facade_pbr.py
(imported, not edited: this script gives it the Galata layout and relief in memory).

  galata_row_01   galata_01, galata_02, galata_01 with blue-grey shutters and bay, galata_02 repainted ochre
  galata_row_02   the same four mirrored with other paints: galata_02 sage, galata_01 oxblood shutters, galata_01
                  in pale limestone, galata_02 as generated
  awnings         red and navy as generated, plus bottle green (row_01 house 3, row_02 house 1), oxblood (row_01
                  house 4), slate blue (row_02 house 2) and ochre (row_02 house 3)

The method is build_ortakoy_rows.py's: per house the side strips (neighbour buildings), the sky and the pavement are
cropped, and the picture is scaled in three bands so the awning of every house lies on the same rows. The Galata
pictures already show lit shop interiors behind the glass, so nothing is pasted in. The night picture is derived:
walls nearly black, the awning lit by the shop, every upper room lit warm through hand-measured glass boxes (frames
stay dark), the shop glass the day interior brightened, and the painted wall lantern lit.

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_galata_rows.py
Pillow and numpy only.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_facade_pbr as pbr  # noqa: E402  (the shared PBR builder, used as is)

SRC = 'assets_src/ai_generated/chatgpt/galata_facades/'
DIR = 'game/assets/world/kits/photo_fronts/'
RELIEF_OUT = 'game/world/istanbul_galata/galata_relief.json'
CW, CH = 512, 1024  # one house of a picture
AWNING = (0.68, 0.745)  # rows of the awning in every packed house
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# Per source picture, in its own UV (u across, v down), measured on a 0.05 grid overlay: kept columns and rows (no
# neighbour strips, sky or pavement), the awning rows, upper glass boxes, shop glass boxes, the painted lantern glass,
# and the relief (kinds as facade_relief.json: cant [u0, u1, v0, v1, front_u0, front_u1], balc [u0, u1, rail_top_v, slab_v]).
PICS = {
    1: {'u': (0.04, 0.965), 'v': (0.005, 0.975), 'aw': (0.688, 0.742),
        'rooms': [(0.165, 0.265, 0.10, 0.215), (0.45, 0.555, 0.10, 0.215), (0.745, 0.85, 0.10, 0.215),
                  (0.165, 0.265, 0.335, 0.45), (0.745, 0.845, 0.335, 0.45), (0.37, 0.65, 0.30, 0.435),
                  (0.17, 0.265, 0.555, 0.65), (0.455, 0.555, 0.555, 0.65), (0.75, 0.845, 0.555, 0.65)],
        'shop': [(0.15, 0.35, 0.755, 0.945), (0.65, 0.865, 0.755, 0.945), (0.42, 0.59, 0.75, 0.97)],
        'lamp': (0.085, 0.135, 0.625, 0.665),
        'feats': [['cant', 0.345, 0.67, 0.245, 0.535, 0.43, 0.59], ['balc', 0.355, 0.657, 0.168, 0.235]]},
    2: {'u': (0.065, 0.96), 'v': (0.005, 0.975), 'aw': (0.675, 0.742),
        'rooms': [(0.18, 0.285, 0.115, 0.27), (0.44, 0.565, 0.115, 0.27), (0.72, 0.82, 0.115, 0.27),
                  (0.19, 0.28, 0.395, 0.57), (0.73, 0.82, 0.395, 0.57), (0.355, 0.645, 0.36, 0.53)],
        'shop': [(0.17, 0.40, 0.75, 0.905), (0.60, 0.84, 0.75, 0.905), (0.44, 0.565, 0.76, 0.95)],
        'lamp': (0.11, 0.165, 0.515, 0.56),
        'feats': [['cant', 0.32, 0.68, 0.305, 0.63, 0.41, 0.60], ['balc', 0.353, 0.652, 0.222, 0.295]]},
}
# (source picture, repaints, mirrored): repaint = (PIL hue from, hue to, saturation min, saturation max, new hue,
# saturation scale), applied above the awning only (the lit shop interiors keep their colour)
GREEN = (50, 120)  # galata_01's shutters and bay: dark, low-saturation green (PIL hue about 68)
TERRA = (2, 22)  # galata_02's plaster
HONEY = (18, 40)  # galata_01's ashlar
# Awning repaints (a 7th element: the band (v0, v1) the rule acts in): with two source pictures every second house had
# the same arched cafe and red awning, and the near houses of both sides of the street matched (review 2026-12-11).
# Each galata_01 variant gets its own awning cloth, and two of the navy galata_02 awnings change too.
RED_AW = (236, 10)  # galata_01's deep red awning
NAVY_AW = (140, 180)  # galata_02's navy awning
AW_BAND = (AWNING[0] - 0.01, AWNING[1] + 0.008)
ROWS = {
    'galata_row_01': [(1, [], False), (2, [], False),
                      (1, [(GREEN[0], GREEN[1], 0.07, 1.0, 150, 1.6), (RED_AW[0], RED_AW[1], 0.3, 1.0, 92, 0.85, AW_BAND)], False),
                      (2, [(TERRA[0], TERRA[1], 0.18, 0.8, 24, 0.9), (NAVY_AW[0], NAVY_AW[1], 0.15, 1.0, 246, 1.7, AW_BAND)], False)],
    'galata_row_02': [(2, [(TERRA[0], TERRA[1], 0.18, 0.8, 60, 0.45), (NAVY_AW[0], NAVY_AW[1], 0.15, 1.0, 100, 1.1, AW_BAND)], True),
                      (1, [(GREEN[0], GREEN[1], 0.07, 1.0, 252, 2.2), (RED_AW[0], RED_AW[1], 0.3, 1.0, 160, 0.75, AW_BAND)], True),
                      (1, [(HONEY[0], HONEY[1], 0.1, 0.7, 28, 0.35), (RED_AW[0], RED_AW[1], 0.3, 1.0, 22, 0.8, AW_BAND)], True), (2, [], True)],
}


def vmap(pic):
    """Source v -> packed v: three bands (walls, awning, shop)."""
    a0, a1 = PICS[pic]['aw']
    v0, v1 = PICS[pic]['v']
    return lambda v: float(np.interp(v, [v0, a0, a1, v1], [0.0, AWNING[0], AWNING[1], 1.0]))


def umap(pic):
    u0, u1 = PICS[pic]['u']
    return lambda u: float(np.clip((u - u0) / (u1 - u0), 0.0, 1.0))


def pack(pic):
    src = Image.open(SRC + 'galata_%02d.png' % pic).convert('RGB')
    W, H = src.size
    u0, u1 = PICS[pic]['u']
    v0, v1 = PICS[pic]['v']
    a0, a1 = PICS[pic]['aw']
    cell = Image.new('RGB', (CW, CH))
    for (s0, s1), (d0, d1) in zip(((v0, a0), (a0, a1), (a1, v1)), ((0.0, AWNING[0]), AWNING, (AWNING[1], 1.0))):
        y0, y1 = round(d0 * CH), round(d1 * CH)
        cell.paste(src.crop((round(u0 * W), round(s0 * H), round(u1 * W), round(s1 * H))).resize((CW, y1 - y0), Image.LANCZOS), (0, y0))
    return cell


def repaint(cell, rule):
    """Moves one paint (a hue range in a saturation window) to another hue, above the awning only (or in the band
    (v0, v1) given as a 7th element)."""
    h0, h1, s_min, s_max, hue, sat_k = rule[:6]
    band = rule[6] if len(rule) > 6 else (0.0, AWNING[0])
    hsv = np.asarray(cell.convert('HSV'), dtype=np.float32)
    h, s = hsv[:, :, 0], hsv[:, :, 1] / 255.0
    paint = ((h >= h0) | (h <= h1)) if h0 > h1 else ((h >= h0) & (h <= h1))
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    paint = paint & (s > s_min) & (s < s_max) & (yy >= band[0]) & (yy < band[1])
    k = np.asarray(Image.fromarray((paint * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32)[:, :, None] / 255.0
    moved = hsv.copy()
    moved[:, :, 0] = hue
    moved[:, :, 1] = np.clip(moved[:, :, 1] * sat_k, 0, 255)
    out = np.asarray(Image.merge('HSV', [Image.fromarray(moved[:, :, c].astype(np.uint8)) for c in range(3)]).convert('RGB'), dtype=np.float32)
    return Image.fromarray(np.clip(np.asarray(cell, dtype=np.float32) * (1.0 - k) + out * k, 0, 255).astype(np.uint8))


def box_mask(boxes, fu, fv):
    m = np.zeros((CH, CW), dtype=bool)
    for u0, u1, v0, v1 in boxes:
        x0, x1 = round(fu(u0) * CW), round(fu(u1) * CW)
        y0, y1 = round(fv(v0) * CH), round(fv(v1) * CH)
        m[y0:y1, x0:x1] = True
    return m


def build_row(name):
    day = Image.new('RGB', (CW * 4, CH))
    night = Image.new('RGB', (CW * 4, CH))
    relief = []
    lamps = []  # per house: the painted lantern's centre (u, v) in the packed house, for GalataProps' 3D lantern
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    for k, (pic, rules, mirror) in enumerate(ROWS[name]):
        cell = pack(pic)
        for rule in rules:
            cell = repaint(cell, rule)
        fv, fu = vmap(pic), umap(pic)
        feats = []
        for f in PICS[pic]['feats']:
            if f[0] == 'balc':
                feats.append([f[0], round(fu(f[1]), 4), round(fu(f[2]), 4), round(fv(f[3]), 4), round(fv(f[4]), 4)])
            else:
                feats.append([f[0], round(fu(f[1]), 4), round(fu(f[2]), 4), round(fv(f[3]), 4), round(fv(f[4]), 4), round(fu(f[5]), 4), round(fu(f[6]), 4)])
        a = np.asarray(cell, dtype=np.float32) / 255.0
        lum = a @ LUMA
        sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
        frame = (lum < 0.14) | ((sat > 0.35) & (lum < 0.3))  # dark wood and iron bars stay dark at night
        rooms = box_mask(PICS[pic]['rooms'], fu, fv) & ~frame
        shop = box_mask(PICS[pic]['shop'], fu, fv)
        lamp = box_mask([PICS[pic]['lamp']], fu, fv) & (lum > 0.35)
        n = a * np.array([0.1, 0.085, 0.07], dtype=np.float32)
        aw = ((yy > AWNING[0]) & (yy < AWNING[1]))[:, :, None]
        n = np.where(aw, a * np.array([0.3, 0.24, 0.17], dtype=np.float32), n)
        folds = np.clip(0.62 + 1.6 * (lum - 0.3), 0.55, 1.15)  # the net curtains keep their folds in the glow
        glow = 1.0 - 0.25 * np.abs(np.sin(yy * 23.0 + k))
        n = np.where(rooms[:, :, None], (folds * glow)[:, :, None] * np.array([1.0, 0.63, 0.27], dtype=np.float32), n)
        # the shop interior as painted, warmed: the storefront glass shader adds its own gain (1.7x washed it to white)
        n = np.where((shop & ~frame)[:, :, None], np.clip(a * np.array([1.0, 0.82, 0.6], dtype=np.float32), 0.0, 1.0), n)
        n = np.where((shop & frame)[:, :, None], a * 0.35, n)
        n = np.where(lamp[:, :, None], np.array([1.0, 0.82, 0.5], dtype=np.float32), n)
        dimg = Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8))
        nimg = Image.fromarray(np.clip(n * 255.0 + 0.5, 0, 255).astype(np.uint8))
        if mirror:
            dimg, nimg = dimg.transpose(Image.FLIP_LEFT_RIGHT), nimg.transpose(Image.FLIP_LEFT_RIGHT)
            flipped = []
            for f in feats:
                if f[0] == 'balc':
                    flipped.append([f[0], round(1.0 - f[2], 4), round(1.0 - f[1], 4), f[3], f[4]])
                else:
                    flipped.append([f[0], round(1.0 - f[2], 4), round(1.0 - f[1], 4), f[3], f[4], round(1.0 - f[6], 4), round(1.0 - f[5], 4)])
            feats = flipped
        relief.append(feats)
        lu0, lu1, lv0, lv1 = PICS[pic]['lamp']
        lu = fu((lu0 + lu1) / 2.0)
        lamps.append([round(1.0 - lu if mirror else lu, 4), round(fv((lv0 + lv1) / 2.0), 4)])
        day.paste(dimg, (k * CW, 0))
        night.paste(nimg, (k * CW, 0))
    day.save(DIR + name + '.jpg', quality=90)
    night.save(DIR + name + '_night.jpg', quality=90)
    print('wrote', DIR + name + '.jpg and _night.jpg')
    return {'awning': [0.06, 0.94, AWNING[0], AWNING[1]], 'houses': relief, 'lamps': lamps}


def main():
    relief = {'_doc': 'Bays and balconies of the Galata photo rows, written by assets_src/ai_generated/chatgpt/build_galata_rows.py '
                      '(same format as game/assets/world/kits/photo_fronts/facade_relief.json); GalataFronts reads it.'}
    for name in ROWS:
        relief[name] = build_row(name)
    with open(RELIEF_OUT, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(relief, f, indent='\t')
        f.write('\n')
    print('wrote', RELIEF_OUT)
    for name in ROWS:  # the PBR set: the shared builder with this row's band layout and relief, nothing written to its files
        pbr.LAYOUT[name] = {'upper': AWNING[0] - 0.01, 'awning': AWNING}
        print(name)
        pbr.build(name, relief)


if __name__ == '__main__':
    main()
