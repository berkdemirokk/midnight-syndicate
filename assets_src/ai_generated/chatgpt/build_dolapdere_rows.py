"""Dolapdere facade rows: packs the single-house elevations of dolapdere_facades/ (worn three- and four-storey concrete
blocks over car workshops, generated for this project) into photo-front pictures of four houses each (the format
PhotoFronts reads) and derives their night pictures. Same method as build_ortakoy_rows.py, without awnings or relief:

  dolapdere_row_01   dolapdere_01, dolapdere_02, and two mirrored variants (01 warmer and grimier, 02 repainted grey-green)

Per house the sky and pavement strips are cropped and the picture is scaled to 512 x 1024 px. The night picture is
derived, not generated: walls nearly black, about half of the rooms lit warm behind their net curtains (whole panes,
seeded), and the open workshop bay lit cold white, as the concept's garage bays.

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_dolapdere_rows.py
Pillow and numpy only.
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/dolapdere_facades/'
DIR = 'game/assets/world/kits/photo_fronts/'
CW, CH = 512, 1024  # one house of a picture
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# Per source picture (u across, v down in its own 1024 x 1536 px frame, measured on the picture): rows kept (no sky, no
# pavement), the open workshop bay (u0, u1, v0, v1) and the line below which the ground floor starts (no rooms there).
PICS = {
    1: {'crop': (0.008, 0.962), 'bay': (0.047, 0.503, 0.695, 0.954), 'ground': 0.64},
    2: {'crop': (0.006, 0.978), 'bay': (0.066, 0.493, 0.768, 0.973), 'ground': 0.68},
}
# (source picture, mirrored, look): look = None, ('grime', rgb multiplier) or ('repaint', PIL hue from, hue to, new hue, sat scale)
ROWS = {
    'dolapdere_row_01': [(1, False, None), (2, False, None), (1, True, ('grime', (1.04, 0.97, 0.88))),
                         (2, True, ('repaint', 12, 40, 140, 0.2))],
}
BAY_TINT = np.array([0.9, 1.0, 0.95], dtype=np.float32)  # cool fluorescent, as NIGHT_LIGHT workshop_fluor
ROOM_TINT = np.array([1.0, 0.63, 0.27], dtype=np.float32)
LIT_SHARE = 0.5
# Worn grey concrete, not ochre plaster (concept 06_Dolapdere; review 2026-12-11: under the sodium lamps the ochre houses
# read sepia and the lit rooms did not stand out): wall hue mostly out, a little darker. The open bay keeps its colours.
CONCRETE_SAT = 0.5
CONCRETE_GAIN = 0.86


def to_packed(pic, u, v):
    c0, c1 = PICS[pic]['crop']
    return u, (v - c0) / (c1 - c0)


def pack(pic):
    src = Image.open(SRC + 'dolapdere_%02d.png' % pic).convert('RGB')
    w, h = src.size
    c0, c1 = PICS[pic]['crop']
    return src.crop((0, round(c0 * h), w, round(c1 * h))).resize((CW, CH), Image.LANCZOS)


def look(cell, rule):
    if rule is None:
        return cell
    a = np.asarray(cell, dtype=np.float32)
    if rule[0] == 'grime':
        g = np.array(rule[1], dtype=np.float32)
        return Image.fromarray(np.clip(a * g, 0, 255).astype(np.uint8))
    _, h0, h1, hue, sat_k = rule
    hsv = np.asarray(cell.convert('HSV'), dtype=np.float32)
    paint = (hsv[:, :, 0] >= h0) & (hsv[:, :, 0] <= h1) & (hsv[:, :, 1] > 40)
    k = np.asarray(Image.fromarray((paint * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32)[:, :, None] / 255.0
    moved = hsv.copy()
    moved[:, :, 0] = hue
    moved[:, :, 1] *= sat_k
    out = np.asarray(Image.merge('HSV', [Image.fromarray(moved[:, :, c].astype(np.uint8)) for c in range(3)]).convert('RGB'), dtype=np.float32)
    return Image.fromarray((a * (1.0 - k) + out * k).astype(np.uint8))


def panes(a, ground_v):
    """Window glass above the ground floor: dark-to-mid, neutral (net curtains), in whole panes. Boolean mask."""
    lum = a @ LUMA
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    m = (lum < 0.42) & (sat < 0.22) & (yy < ground_v)
    m = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    m = np.asarray(m) > 127
    tall = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9))) > 127
    grown = np.asarray(Image.fromarray((tall * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(15))) > 127
    return m & grown


def windows(mask):
    """Whole windows: patches of the pane mask merged across their glazing bars (closing), as bounding boxes."""
    closed = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))) > 127
    boxes = []
    seen = np.zeros_like(closed)
    h, w = closed.shape
    for y0, x0 in zip(*np.nonzero(closed)):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        ys, xs = [y0], [x0]
        while stack:
            y, x = stack.pop()
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and closed[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True
                    stack.append((yy, xx))
                    ys.append(yy)
                    xs.append(xx)
        if max(ys) - min(ys) >= 40 and max(xs) - min(xs) >= 24:
            boxes.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1))
    return boxes


def build_row(name):
    day = Image.new('RGB', (CW * 4, CH))
    night = Image.new('RGB', (CW * 4, CH))
    rng = np.random.default_rng(20261211)
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    for k, (pic, mirror, rule) in enumerate(ROWS[name]):
        base = pack(pic)
        cell = look(base, rule)
        u0, u1, v0, v1 = PICS[pic]['bay']
        _, ground = to_packed(pic, 0.0, PICS[pic]['ground'])
        if mirror:
            base = base.transpose(Image.FLIP_LEFT_RIGHT)
            cell = cell.transpose(Image.FLIP_LEFT_RIGHT)
            u0, u1 = 1.0 - u1, 1.0 - u0
        a = np.asarray(cell, dtype=np.float32) / 255.0
        _, bv0 = to_packed(pic, 0.0, v0)
        _, bv1 = to_packed(pic, 0.0, v1)
        bx0, bx1, by0, by1 = round(u0 * CW), round(u1 * CW), round(bv0 * CH), round(bv1 * CH)
        bay_day = a[by0:by1, bx0:bx1].copy()
        la = (a @ LUMA)[:, :, None]
        a = (la + (a - la) * CONCRETE_SAT) * CONCRETE_GAIN
        a[by0:by1, bx0:bx1] = bay_day
        b = np.asarray(base, dtype=np.float32) / 255.0  # masks from the unpainted picture: a repainted wall must not read as glass
        lum = b @ LUMA
        sat = (b.max(axis=2) - b.min(axis=2)) / np.maximum(b.max(axis=2), 0.05)
        glass = panes(b, ground)
        # night: walls and frames nearly black, a faint warm street wash low down
        n = a * np.array([0.08, 0.07, 0.06], dtype=np.float32) * (1.0 + 1.2 * np.clip(yy - 0.6, 0.0, 1.0))[:, :, None]
        folds = np.clip(0.62 + 1.6 * (lum - 0.2), 0.5, 1.15)
        for box in windows(glass):
            if rng.random() > LIT_SHARE:
                continue
            x0, y0, x1, y1 = box
            sub = (lum[y0:y1, x0:x1] < 0.62) & (sat[y0:y1, x0:x1] < 0.25)  # whole panes, curtains included; the white frames stay dark
            gain = rng.uniform(0.6, 1.05)
            tint = ROOM_TINT if rng.random() > 0.2 else np.array([0.85, 0.85, 0.8], dtype=np.float32)  # some cool white rooms
            n[y0:y1, x0:x1][sub] = (folds[y0:y1, x0:x1][sub] * gain)[:, None] * tint
        # the open bay: the picture's own lit garage, cold and bright, the tubes clip to white
        bay = a[by0:by1, bx0:bx1]
        n[by0:by1, bx0:bx1] = np.clip(bay * 1.5 * BAY_TINT + 0.04, 0.0, 1.0)
        day.paste(Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
        night.paste(Image.fromarray(np.clip(n * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
    day.save(DIR + name + '.jpg', quality=90)
    night.save(DIR + name + '_night.jpg', quality=90)
    print('wrote', DIR + name + '.jpg and _night.jpg')


def main():
    for name in ROWS:
        build_row(name)


if __name__ == '__main__':
    main()
