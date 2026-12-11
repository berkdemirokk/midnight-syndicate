"""Yildirim facade rows: packs the two single-house elevations of yildirim_facades/ (a five-level 1970s ochre apartment
with a coffee-house front, a four-level pink apartment with a bakery front) into two photo-front pictures of four houses
each (the format PhotoFronts reads), with repainted, mirrored variants, and derives their night pictures.

  yildirim_row_01   01, 02, 01 in pale blue-grey (mirrored), 02 in sage (mirrored)
  yildirim_row_02   01 in terracotta, 02 in cream (mirrored), 01 (mirrored), 02 in mint

Method of build_ortakoy_rows.py: per house the sky and pavement strips are cropped and the picture is scaled in three
bands so that the awning of every house lies on the same rows (AWNING, the default layout of build_facade_pbr.py, so
that script runs on these rows unchanged). The shops keep their own interiors (coffee house, bakery). The night picture
is derived, not generated: the rooms lit warm through the glass mask (curtain folds from the day picture), the shop
interior lit, walls nearly black. No facade_relief.json entry: the rows are flat pictures (no 3D bays or balconies).

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_yildirim_rows.py
then the PBR set, normals softened per band (build_facade_pbr.py needs a facade_relief.json entry per name; this script's --pbr runs a copy of its
build() with empty relief entries instead of editing that file):
                         py -3.10 assets_src/ai_generated/chatgpt/build_yildirim_rows.py --pbr
Pillow and numpy only.
"""
import importlib.util
import sys

import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/yildirim_facades/'
DIR = 'game/assets/world/kits/photo_fronts/'
CW, CH = 512, 1024  # one house of a picture
AWNING = (0.735, 0.805)  # rows of the awning in every packed house (build_facade_pbr.py DEFAULT_LAYOUT)
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# per source: rows kept (no sky strip, no pavement) and the awning cloth rows, measured on the pictures
# and the saturation under which a pixel is glass or net curtain (02's pink wall is itself nearly grey)
PICS = {1: {'crop': (0.006, 0.992), 'aw': (0.762, 0.826), 'glass_sat': 0.14}, 2: {'crop': (0.003, 0.992), 'aw': (0.745, 0.805), 'glass_sat': 0.055,
         'shop': [(0.34, 0.735, 0.81, 0.945), (0.775, 0.87, 0.835, 0.93)]}}  # 02's warm bakery glass is not neutral: its window and door glass by hand (u0, u1, v0, v1), not the black house door
# (source, repaint, mirror): repaint = (PIL hue from, hue to, min saturation 0..1, new hue, saturation scale) or None
ROWS = {
    'yildirim_row_01': [(1, None, False), (2, None, False), (1, (8, 42, 0.12, 150, 0.3), True), (2, (240, 30, 0.05, 55, 1.1), True)],
    'yildirim_row_02': [(1, (8, 42, 0.12, 6, 1.3), False), (2, (240, 30, 0.05, 30, 1.6), True), (1, None, True), (2, (240, 30, 0.05, 140, 0.9), False)],
}


def vmap(pic, v):
    """Source v -> packed v: three bands (walls, awning, shop)."""
    c0, c1 = PICS[pic]['crop']
    a0, a1 = PICS[pic]['aw']
    return float(np.interp(v, [c0, a0, a1, c1], [0.0, AWNING[0], AWNING[1], 1.0]))


def pack(pic):
    src = Image.open(SRC + 'yildirim_%02d.png' % pic).convert('RGB')
    W, H = src.size
    c0, c1 = PICS[pic]['crop']
    a0, a1 = PICS[pic]['aw']
    cell = Image.new('RGB', (CW, CH))
    for (s0, s1), (d0, d1) in zip(((c0, a0), (a0, a1), (a1, c1)), ((0.0, AWNING[0]), AWNING, (AWNING[1], 1.0))):
        y0, y1 = round(d0 * CH), round(d1 * CH)
        cell.paste(src.crop((0, round(s0 * H), W, round(s1 * H))).resize((CW, y1 - y0), Image.LANCZOS), (0, y0))
    return cell


def repaint(cell, rule):
    """Moves the wall paint (a hue range above a saturation floor, the awning band excluded) to another hue."""
    h0, h1, sat_min, hue, sat_k = rule
    hsv = np.asarray(cell.convert('HSV'), dtype=np.float32)
    h, s = hsv[:, :, 0], hsv[:, :, 1] / 255.0
    paint = ((h >= h0) | (h <= h1)) if h0 > h1 else ((h >= h0) & (h <= h1))
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    paint = paint & (s > sat_min) & (s < 0.6) & ((yy < AWNING[0] - 0.005) | (yy > 1.0))
    k = np.asarray(Image.fromarray((paint * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32)[:, :, None] / 255.0
    moved = hsv.copy()
    moved[:, :, 0] = hue
    moved[:, :, 1] = np.clip(moved[:, :, 1] * sat_k, 0, 150)
    out = np.asarray(Image.merge('HSV', [Image.fromarray(moved[:, :, c].astype(np.uint8)) for c in range(3)]).convert('RGB'), dtype=np.float32)
    return Image.fromarray((np.asarray(cell, dtype=np.float32) * (1.0 - k) + out * k).astype(np.uint8))


def _f(mask, flt):
    return np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(flt)) > 127


def _boxes(mask, min_h, min_w):
    """Each 4-connected patch of mask filled to its bounding box; patches under min_h x min_w px dropped."""
    out = np.zeros_like(mask)
    seen = np.zeros_like(mask)
    h, w = mask.shape
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        ys, xs = [y0], [x0]
        while stack:
            y, x = stack.pop()
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True
                    stack.append((yy, xx))
                    ys.append(yy)
                    xs.append(xx)
        if max(ys) - min(ys) >= min_h and max(xs) - min(xs) >= min_w:
            out[min(ys):max(ys) + 1, min(xs):max(xs) + 1] = True
    return out


def panes(cell, sat_max):
    """Rooms and shop glass of a packed house (unpainted): neutral glass and net curtain patches, closed over their
    mullions and filled to whole panes, the white window frames (rooms) and the dark wood frames (shop) cut back out."""
    a = np.asarray(cell, dtype=np.float32) / 255.0
    lum = a @ LUMA
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    m = (lum < 0.66) & (sat < sat_max)
    m = _f(_f(m, ImageFilter.MinFilter(3)), ImageFilter.MaxFilter(3))  # specks and hairlines out
    m = _f(_f(m, ImageFilter.MaxFilter(7)), ImageFilter.MinFilter(7))  # curtain folds and mullions closed over
    upper = np.broadcast_to((yy < AWNING[0] - 0.01) & (yy > 0.045), m.shape)  # not the grey parapet
    lower = np.broadcast_to(yy > AWNING[1] + 0.01, m.shape)
    frame = _f((lum > 0.7) & (sat < 0.12), ImageFilter.MaxFilter(3))
    rooms = _boxes(m & upper, 22, 18) & ~frame
    wood = (sat > 0.3) & (lum < 0.42)
    shop = _boxes(m & lower, 30, 24) & ~wood
    return rooms, shop


def build_row(name):
    day = Image.new('RGB', (CW * 4, CH))
    night = Image.new('RGB', (CW * 4, CH))
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    for k, (pic, rule, mirror) in enumerate(ROWS[name]):
        cell = pack(pic)
        rooms, shop = panes(cell, PICS[pic]['glass_sat'])  # on the unpainted picture: the repaint moves saturations
        if 'shop' in PICS[pic]:
            shop = np.zeros_like(shop)
            for u0, u1, v0, v1 in PICS[pic]['shop']:
                shop[round(vmap(pic, v0) * CH):round(vmap(pic, v1) * CH), round(u0 * CW):round(u1 * CW)] = True
        if rule is not None:
            cell = repaint(cell, rule)
        if mirror:
            cell = cell.transpose(Image.FLIP_LEFT_RIGHT)
            rooms, shop = rooms[:, ::-1], shop[:, ::-1]
        a = np.asarray(cell, dtype=np.float32) / 255.0
        lum = a @ LUMA
        # night: walls and frames nearly black, the awning catches the shop light, every room lit warm (curtain folds
        # from the day picture); build_facade_pbr.py varies the rooms afterwards (off, dim, cool, TV)
        n = a * np.array([0.1, 0.085, 0.07], dtype=np.float32)
        aw = ((yy > AWNING[0]) & (yy < AWNING[1]))[:, :, None]
        n = np.where(aw, a * np.array([0.34, 0.26, 0.18], dtype=np.float32), n)
        folds = np.clip(0.62 + 1.6 * (lum - 0.2), 0.58, 1.15)
        lamp = 1.0 - 0.25 * np.abs(np.sin(yy * 23.0 + k))
        n = np.where(rooms[:, :, None], (folds * lamp)[:, :, None] * np.array([1.0, 0.63, 0.27], dtype=np.float32), n)
        # the shop's own interior (tables, bread shelves), lit warm behind the glass
        lit = np.clip(a * np.array([2.4, 1.85, 1.3], dtype=np.float32) + np.array([0.12, 0.07, 0.02], dtype=np.float32), 0.0, 1.0)
        n = np.where(shop[:, :, None], lit, n)
        day.paste(cell, (k * CW, 0))
        night.paste(Image.fromarray(np.clip(n * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
    day.save(DIR + name + '.jpg', quality=90)
    night.save(DIR + name + '_night.jpg', quality=90)
    print('wrote', DIR + name + '.jpg and _night.jpg')


def pbr():
    spec = importlib.util.spec_from_file_location('facade_pbr', 'assets_src/ai_generated/chatgpt/build_facade_pbr.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    for name in ROWS:
        print(name)
        mod.build(name, {name: {'awning': [0.05, 0.95, AWNING[0], AWNING[1]], 'houses': [[], [], [], []]}})
        soften_normals(mod, name)


# relief kept per band of the derived normal map: these 10.5 m houses are seen up close, and the full picture high pass read
# as crumpled foil under the night shop lights and embossed the awning folds into letter shapes (fix round review)
NRM_KEEP = {'walls': 0.45, 'awning': 0.0, 'shop': 0.25}


def soften_normals(mod, name):
    path = DIR + name + '_nrm.jpg'
    n = np.asarray(Image.open(path).convert('RGB'), dtype=np.float32) / 255.0 * 2.0 - 1.0
    yy = (np.arange(n.shape[0], dtype=np.float32)[:, None] + 0.5) / n.shape[0]
    k = np.where(yy < AWNING[0], NRM_KEEP['walls'], np.where(yy < AWNING[1], NRM_KEEP['awning'], NRM_KEEP['shop']))
    n[:, :, 0] *= k
    n[:, :, 1] *= k
    n[:, :, 2] = np.maximum(n[:, :, 2], 0.05)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    mod.save_jpg(n * 0.5 + 0.5, path, 92, True)


if __name__ == '__main__':
    if '--pbr' in sys.argv:
        pbr()
    else:
        for row in ROWS:
            build_row(row)
