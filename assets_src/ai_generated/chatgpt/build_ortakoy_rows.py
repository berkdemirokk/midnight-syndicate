"""Ortakoy facade rows: packs the six single-house elevations of ortakoy_facades/ into two photo-front pictures of
four houses each (the format PhotoFronts reads), derives their night pictures and writes their relief entries.

  ortakoy_row_01   facade_01 .. facade_04
  ortakoy_row_02   facade_05, facade_06, and two repainted, mirrored variants (facade_03 in sage, facade_06 in blue grey)

Per house: the sky and pavement strips are cropped, and the picture is scaled in three bands so that the awning of
every house lies on the same rows (PhotoFronts hangs one cloth awning strip per picture). The source pictures have dark
empty glass, so the shop glass gets a shop interior from the project's own facade_row pictures (behind the new frames),
and the night picture is derived, not generated: every room lit warm through the glass mask (curtain folds from the
day picture), walls nearly black. build_facade_pbr.py then makes the PBR set from the two.

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_ortakoy_rows.py
                         py -3.10 assets_src/ai_generated/chatgpt/build_facade_pbr.py ortakoy_row_01 ortakoy_row_02
Pillow and numpy only.
"""
import json

import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/ortakoy_facades/'
DIR = 'game/assets/world/kits/photo_fronts/'
CW, CH = 512, 1024  # one house of a picture
CROP = (0.012, 0.986)  # source rows kept: no sky strip, no pavement
AWNING = (0.675, 0.745)  # rows of the awning in every packed house
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# Per source picture, in its own UV (u across, v down), measured on a grid overlay: the awning rows and the relief
# (kinds as facade_relief.json). facade_03's veranda is one box: its posts and balustrade stand out together.
PICS = {
    1: {'aw': (0.695, 0.762), 'feats': [['cant', 0.325, 0.69, 0.085, 0.665, 0.40, 0.615]]},
    2: {'aw': (0.66, 0.73), 'feats': [['balc', 0.077, 0.274, 0.495, 0.578], ['balc', 0.355, 0.648, 0.495, 0.578],
                                      ['balc', 0.734, 0.927, 0.495, 0.578]]},
    3: {'aw': (0.675, 0.752), 'feats': [['box', 0.02, 0.98, 0.345, 0.618, 0.02, 0.98]]},
    4: {'aw': (0.675, 0.732), 'feats': [['balc', 0.368, 0.642, 0.535, 0.612]]},
    5: {'aw': (0.665, 0.737), 'feats': [['cant', 0.065, 0.347, 0.075, 0.615, 0.14, 0.275],
                                        ['cant', 0.648, 0.935, 0.075, 0.615, 0.725, 0.86]]},
    6: {'aw': (0.65, 0.717), 'feats': [['balc', 0.323, 0.674, 0.27, 0.345], ['balc', 0.323, 0.674, 0.51, 0.585]]},
}
# (source picture, repaint): repaint = (PIL hue from, hue to, max saturation 0..1, new hue, saturation scale) or None
ROWS = {
    'ortakoy_row_01': [(1, None), (2, None), (3, None), (4, None)],
    'ortakoy_row_02': [(5, None), (6, None), (3, (240, 10, 0.55, 70, 0.7)), (6, (20, 34, 1.0, 148, 0.4))],
}
# shop interiors: (facade_row picture, house) whose lit shop shows behind the glass of each packed house
INTERIORS = {'ortakoy_row_01': [('facade_row_01', 1), ('facade_row_02', 1), ('facade_row_02', 2), ('facade_row_02', 3)],
             'ortakoy_row_02': [('facade_row_02', 0), ('facade_row_01', 3), ('facade_row_01', 0), ('facade_row_01', 2)]}


def vmap(pic):
    """Source v -> packed v: three bands (walls, awning, shop)."""
    a0, a1 = PICS[pic]['aw']
    xs = [CROP[0], a0, a1, CROP[1]]
    ys = [0.0, AWNING[0], AWNING[1], 1.0]
    return lambda v: float(np.interp(v, xs, ys))


def pack(pic):
    src = Image.open(SRC + 'facade_%02d.png' % pic).convert('RGB')
    W, H = src.size
    a0, a1 = PICS[pic]['aw']
    cell = Image.new('RGB', (CW, CH))
    for (s0, s1), (d0, d1) in zip(((CROP[0], a0), (a0, a1), (a1, CROP[1])), ((0.0, AWNING[0]), AWNING, (AWNING[1], 1.0))):
        y0, y1 = round(d0 * CH), round(d1 * CH)
        cell.paste(src.crop((0, round(s0 * H), W, round(s1 * H))).resize((CW, y1 - y0), Image.LANCZOS), (0, y0))
    # sky left beside a gable (facade_06): the eave shades that corner, so it takes the wall's tone, darkened
    a = np.asarray(cell, dtype=np.float32) / 255.0
    top = a[: CH // 28]
    sky = ((top @ LUMA) > 0.8) & ((top.max(axis=2) - top.min(axis=2)) < 0.05)
    if sky.mean() > 0.02:
        top[sky] = np.median(a[CH // 28: CH // 14].reshape(-1, 3), axis=0) * 0.6
        cell = Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8))
    return cell


def repaint(cell, rule):
    """Moves one paint (a hue range under a saturation cap) to another hue: a second house from the same elevation."""
    h0, h1, sat_max, hue, sat_k = rule
    hsv = np.asarray(cell.convert('HSV'), dtype=np.float32)
    h, s = hsv[:, :, 0], hsv[:, :, 1] / 255.0
    paint = ((h >= h0) | (h <= h1)) if h0 > h1 else ((h >= h0) & (h <= h1))
    paint = paint & (s > 0.12) & (s < sat_max)
    k = np.asarray(Image.fromarray((paint * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32)[:, :, None] / 255.0
    moved = hsv.copy()
    moved[:, :, 0] = hue
    moved[:, :, 1] *= sat_k
    out = np.asarray(Image.merge('HSV', [Image.fromarray(moved[:, :, c].astype(np.uint8)) for c in range(3)]).convert('RGB'), dtype=np.float32)
    return Image.fromarray((np.asarray(cell, dtype=np.float32) * (1.0 - k) + out * k).astype(np.uint8))


def panes(cell):
    """The glass of a packed house (dark, neutral, in large panes): boolean mask."""
    a = np.asarray(cell, dtype=np.float32) / 255.0
    lum = a @ LUMA
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    dark = np.where(yy < AWNING[0], 0.47, 0.36)  # upper rooms have grey net curtains behind the glass
    m = Image.fromarray((((lum < dark) & (sat < 0.2)) * 255).astype(np.uint8))
    m = m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))  # specks and hairlines out
    m = np.asarray(m) > 127
    # only whole panes: a shadow under a bay or a bracket is dark and neutral too, but thin
    tall = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(15))) > 127
    grown = np.asarray(Image.fromarray((tall * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(21))) > 127
    return m & grown


def whole_panes(cell, glass, band):
    """The shop glass as whole panes. panes() left holes at reflections and merged facade_05's black frames into the
    glass, and the pasted interior came out torn into strips (High night, round 2). So: every patch of panes() and every
    dark, neutral patch with its hairline frames kept (facade_05's panes stay apart at their thin gilt beads) is filled to
    its bounding box, small dark patches (riser and door panels, specks) dropped, and the painted frames cut back out."""
    a = np.asarray(cell, dtype=np.float32) / 255.0
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    paint = (sat >= 0.2).astype(np.float32)
    # only long straight bars are frames: gilt beads, awning brackets and specks stay glass (they left black specks)
    frame = (_run(paint, 0, 41) > 0.95) | (_run(paint, 1, 61) > 0.95)
    return (_boxes(glass & band, 0, 0) | _boxes((a @ LUMA < 0.36) & (sat < 0.2) & band, 60, 24)) & ~frame


def _run(a, axis, n):
    """Mean of a over n pixels along one axis (edges clamped)."""
    pad = [(0, 0), (0, 0)]
    pad[axis] = (n // 2 + 1, n // 2)
    c = np.cumsum(np.pad(a, pad, mode='edge'), axis=axis)
    m = a.shape[axis]
    return (np.take(c, np.arange(n, n + m), axis=axis) - np.take(c, np.arange(0, m), axis=axis)) / float(n)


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


def shop_strip(name, house, night):
    """The two display windows of a facade_row shop, side by side (its door is left out)."""
    im = Image.open(DIR + name + ('_night.jpg' if night else '.jpg')).convert('RGB')
    x0 = house * 512
    left = im.crop((x0 + 40, 838, x0 + 182, 950))
    right = im.crop((x0 + 328, 838, x0 + 470, 950))
    strip = Image.new('RGB', (284, 112))
    strip.paste(left, (0, 0))
    strip.paste(right, (142, 0))
    return strip


def build_row(name):
    day = Image.new('RGB', (CW * 4, CH))
    night = Image.new('RGB', (CW * 4, CH))
    relief = []
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    for k, (pic, rule) in enumerate(ROWS[name]):
        cell = pack(pic)
        fv = vmap(pic)
        feats = [[f[0], f[1], f[2], round(fv(f[3]), 4), round(fv(f[4]), 4)] + f[5:] for f in PICS[pic]['feats']]
        if rule is not None:
            cell = repaint(cell, rule).transpose(Image.FLIP_LEFT_RIGHT)
            feats = [[f[0], round(1.0 - f[2], 4), round(1.0 - f[1], 4), f[3], f[4]] + [round(1.0 - u, 4) for u in f[5:][::-1]] for f in feats]
        relief.append(feats)
        glass = panes(cell)
        a = np.asarray(cell, dtype=np.float32) / 255.0
        lum = a @ LUMA
        shop = whole_panes(cell, glass, np.broadcast_to(yy > AWNING[1], glass.shape))
        rooms = glass & (yy < AWNING[0] - 0.01)
        # the shop interior behind the shop glass, by day (dim, behind glass) and lit
        ys, xs = np.nonzero(shop)
        box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        size = (box[2] - box[0], box[3] - box[1])
        inner_d = np.zeros_like(a)
        inner_n = np.zeros_like(a)
        src_name, src_house = INTERIORS[name][k]
        inner_d[box[1]:box[3], box[0]:box[2]] = np.asarray(shop_strip(src_name, src_house, False).resize(size, Image.LANCZOS), dtype=np.float32) / 255.0
        inner_n[box[1]:box[3], box[0]:box[2]] = np.asarray(shop_strip(src_name, src_house, True).resize(size, Image.LANCZOS), dtype=np.float32) / 255.0
        s3 = shop[:, :, None]
        d = np.where(s3, a * 0.35 + inner_d * 0.6, a)
        # night: walls and frames nearly black, the awning catches the shop light, every room lit warm (curtain folds
        # from the day picture, brighter toward the lamp height); build_facade_pbr.py varies the rooms afterwards
        n = a * np.array([0.1, 0.085, 0.07], dtype=np.float32)
        aw = ((yy > AWNING[0]) & (yy < AWNING[1]))[:, :, None]
        n = np.where(aw, a * np.array([0.3, 0.24, 0.17], dtype=np.float32), n)
        folds = np.clip(0.62 + 1.6 * (lum - 0.12), 0.58, 1.15)
        lamp = 1.0 - 0.25 * np.abs(np.sin(yy * 23.0 + k))
        n = np.where(rooms[:, :, None], (folds * lamp)[:, :, None] * np.array([1.0, 0.63, 0.27], dtype=np.float32), n)
        n = np.where(s3, inner_n, n)
        day.paste(Image.fromarray(np.clip(d * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
        night.paste(Image.fromarray(np.clip(n * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
    day.save(DIR + name + '.jpg', quality=90)
    night.save(DIR + name + '_night.jpg', quality=90)
    print('wrote', DIR + name + '.jpg and _night.jpg')
    return {'awning': [0.05, 0.95, AWNING[0], AWNING[1]], 'houses': relief}


def main():
    path = DIR + 'facade_relief.json'
    relief = json.load(open(path, encoding='utf-8'))
    for name in ROWS:
        relief[name] = build_row(name)
    # one house per line, as the hand-written entries
    lines = ['{', '\t"_doc": ' + json.dumps(relief['_doc']) + ',']
    names = [n for n in relief if n != '_doc']
    for i, n in enumerate(names):
        e = relief[n]
        lines.append('\t"%s": {"awning": %s, "houses": [' % (n, json.dumps(e['awning'])))
        lines.append(',\n'.join('\t\t' + json.dumps(h) for h in e['houses']) + ']}' + (',' if i < len(names) - 1 else ''))
    lines.append('}')
    open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
    print('wrote', path)


if __name__ == '__main__':
    main()
