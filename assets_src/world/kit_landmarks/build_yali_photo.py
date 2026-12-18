"""Photo elevations for the far yali (LOD1, LOD2): builds the textures BogazWaterfront maps on their timber storeys.

Run from the repo root:  py -3.10 assets_src/world/kit_landmarks/build_yali_photo.py      (Pillow and numpy only)

Sources: assets_src/ai_generated/chatgpt/ortakoy_facades/yali_01.png (two-storey oxblood) and yali_02.png (three-storey
sea-green-grey), orthographic elevations generated for this project (PROMPTS.md there). Per source:
  - the two timber storeys are cropped (eave fascia down to the stone base, or for yali_02 down to its top belt line),
    scaled to 1024x512, and the light lightly evened out (a broad luminance blur divided out at a low power)
  - the glass is found (dark, neutral, in panes), the panes of one window are grouped, and LIT_SHARE of the windows
    are lit in three amber tones, dimmer toward the head: yali_<src>_lights.jpg, the night emission (linear amber,
    stored sRGB), pixel-aligned with the day picture because it is derived from it
  - the wall paint is moved to each variant's paint (BogazWaterfront.TIMBER_TINT, times the mean of the near LOD's
    plaster detail), so the far house has the colour of the near one: yali_<variant>.jpg
Output: game/assets/world/kits/landmarks/yali_photo/. The u ranges build_yali.py maps (PHOTO_U) are in this crop.
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/ortakoy_facades/'
OUT = 'game/assets/world/kits/landmarks/yali_photo/'
W, H = 1024, 512
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# source crop box (x0, y0, x1, y1) and the wall paint: (hue ranges in degrees, saturation min, max)
PHOTOS = {
    '01': {'box': (31, 145, 1505, 958), 'paint': ([(340.0, 360.0), (0.0, 22.0)], 0.3, 1.0)},
    '02': {'box': (31, 115, 1505, 704), 'paint': ([(55.0, 200.0)], 0.03, 0.45)},
}
TINT = {'a': (0.37, 0.12, 0.1), 'b': (0.8, 0.62, 0.34), 'c': (0.86, 0.83, 0.74), 'd': (0.5, 0.6, 0.67)}  # BogazWaterfront.TIMBER_TINT
TINT['c'] = (0.76, 0.66, 0.5)  # off-white (0.86, 0.83, 0.74) warmed to sand: seen at 250 m against a pale sky its frames had no contrast
VARIANT_PHOTO = {'a': '01', 'b': '01', 'c': '02', 'd': '02'}  # BogazWaterfront.PHOTO_OF
PLASTER_K = 0.7  # near LOD paint: tint x plaster detail (0.94) x board laps, AO and eave shade the photo quad has none of
LIT_SHARE = 0.42  # build_yali.py: of the storey windows
TONES = [(1.0, 0.5, 0.14), (0.95, 0.62, 0.26), (0.5, 0.24, 0.08)]  # build_yali.py WINDOW_LIGHT, linear
HEAD_DIM = 0.55  # build_yali.py PANE_HEAD_DIM
SEED = 7
# the white trim and frames greyer per paint: mipmapped at 100 to 250 m the photo blurs trim into paint, and at 0.82 the
# oxblood house read as a pink-white candy stripe (the kit's crisp white frames are far narrower)
TRIM_K = {'a': 0.3, 'b': 0.42, 'c': 0.5, 'd': 0.4}
WIN_K = 0.08  # the window openings (glass and the white curtains) darkened: the kit's panes read dark, curtains read pale
GLASS = (0.045, 0.06, 0.08)  # bogaz_waterfront.gdshader: day pane albedo, linear
SHUTTER = (0.032, 0.077, 0.05)  # build_yali.py SHUTTER_TINT x the trim paint: the near LOD's dark green louvres


def to_lin(a):
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def to_srgb(a):
    a = np.clip(a, 0.0, 1.0)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1.0 / 2.4) - 0.055)


def img(a):
    return Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8))


def filt(mask, f):
    return np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(f)) > 127


def windows(a):
    """Glass of the picture (dark, neutral, in panes), and a label per window (its panes grouped)."""
    lum = a @ LUMA
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    dark = (lum < 0.3) & (sat < 0.22)
    dark = filt(filt(dark, ImageFilter.MinFilter(3)), ImageFilter.MaxFilter(3))  # specks and hairlines out
    panes = filt(filt(dark, ImageFilter.MinFilter(7)), ImageFilter.MaxFilter(9)) & dark  # only blobs a pane wide: no shadow lines, no railing bars
    # the pane area of a window: panes closed over muntins and the curtains between them
    area = filt(filt(panes, ImageFilter.MaxFilter(9)), ImageFilter.MinFilter(7))
    label = np.zeros(area.shape, dtype=np.int32)
    n = 0
    for y0, x0 in zip(*np.nonzero(area)):
        if label[y0, x0]:
            continue
        n += 1
        stack = [(y0, x0)]
        label[y0, x0] = n
        while stack:
            y, x = stack.pop()
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < H and 0 <= xx < W and area[yy, xx] and not label[yy, xx]:
                    label[yy, xx] = n
                    stack.append((yy, xx))
    return area, label, n


def openings(label, n):
    """Window openings as boxes (y0, y1, x0, x1): a window's panes found apart (split at the meeting rail) are merged."""
    boxes = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero(label == k)
        if len(ys) >= 60:  # smaller: a stray dark corner, not a window
            boxes.append([ys.min(), ys.max() + 1, xs.min(), xs.max() + 1])
    merged = True
    while merged:
        merged = False
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                a, b = boxes[i], boxes[j]
                ov = min(a[3], b[3]) - max(a[2], b[2])
                gap = max(a[0], b[0]) - min(a[1], b[1])
                if ov > 0.5 * min(a[3] - a[2], b[3] - b[2]) and gap < 20:
                    boxes[i] = [min(a[0], b[0]), max(a[1], b[1]), min(a[2], b[2]), max(a[3], b[3])]
                    del boxes[j]
                    merged = True
                    break
            if merged:
                break
    return boxes


def shutters(lum, boxes):
    """Louvred shutters beside a window: the columns next to its casing with strong horizontal stripes."""
    gy = np.abs(np.diff(lum, axis=0, append=lum[-1:]))
    mask = np.zeros(lum.shape, dtype=bool)
    for y0, y1, x0, x1 in boxes:
        if y1 - y0 < 40:
            continue
        prof = gy[y0:y1].mean(axis=0)
        for xs in (range(x0 - 1, max(x0 - 45, 0), -1), range(x1, min(x1 + 44, W))):
            run = [x for x in xs if prof[x] >= 0.08]
            if len(run) >= 12:
                mask[y0 - 3:y1 + 3, min(run):max(run) + 1] = True
    return mask


def build(src):
    cfg = PHOTOS[src]
    im = Image.open(SRC + 'yali_%s.png' % src).convert('RGB').crop(cfg['box']).resize((W, H), Image.LANCZOS)
    a = np.asarray(im, dtype=np.float32) / 255.0
    lin = to_lin(a)
    # even out the light a little: the broad luminance falloff of the render, divided out at a low power
    lum = lin @ LUMA
    broad = np.asarray(img(to_srgb(lum)).filter(ImageFilter.GaussianBlur(60)), dtype=np.float32) / 255.0
    broad = to_lin(broad)
    lin = lin * ((lum.mean() / np.maximum(broad, 0.02)) ** 0.3)[:, :, None]
    area, label, n = windows(a)
    rnd = np.random.RandomState(SEED + int(src))
    light = np.zeros_like(lin)
    folds = np.clip(0.85 + 0.3 * (a @ LUMA - 0.4), 0.7, 1.0)  # the curtain folds of the day picture, faint
    boxes = openings(label, n)
    lit = rnd.permutation(len(boxes))[:int(round(LIT_SHARE * len(boxes)))]  # exactly the share, not a coin per window
    lit_n = len(lit)
    for i, k in enumerate(lit):
        tone = np.array(TONES[i % 3], dtype=np.float32)
        y0, y1, x0, x1 = boxes[k]  # the whole opening, curtains included
        t = ((y1 - 1 - np.arange(y0, y1)) / max(y1 - 1 - y0, 1))[:, None]  # 0 at the sill, 1 at the head
        light[y0:y1, x0:x1] = tone[None, None, :] * ((1.0 - HEAD_DIM * t) * folds[y0:y1, x0:x1])[:, :, None]
    img(to_srgb(light)).filter(ImageFilter.GaussianBlur(0.7)).save(OUT + 'yali_%s_lights.jpg' % src, quality=90)
    # wall paint mask: hue range under the saturation limits, softened at its edge
    hsv = np.asarray(im.convert('HSV'), dtype=np.float32)
    hue, s = hsv[:, :, 0] * 360.0 / 255.0, hsv[:, :, 1] / 255.0
    hues, s0, s1 = cfg['paint']
    paint = np.zeros(hue.shape, dtype=bool)
    for h0, h1 in hues:
        paint |= (hue >= h0) & (hue <= h1)
    opening = np.zeros(area.shape, dtype=bool)
    for y0, y1, x0, x1 in boxes:
        opening[y0:y1, x0:x1] = True
    shut = shutters(a @ LUMA, boxes) & ~opening
    paint &= (s > s0) & (s < s1)
    paint = filt(paint, ImageFilter.MaxFilter(3)) & ~opening & ~shut  # a pixel into the casings: the paint, not the trim, carries the front
    k = np.asarray(img(paint.astype(np.float32)).filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32)[:, :, None] / 255.0
    wl = (lin @ LUMA)
    mean = float(wl[paint].mean())
    shade = np.clip(wl / mean, 0.4, 1.6) ** 0.8  # the boards and the weathering of the paint, a little flattened
    for v, ph in VARIANT_PHOTO.items():
        if ph != src:
            continue
        target = to_lin(np.array(TINT[v], dtype=np.float32)) * PLASTER_K
        rest = lin * TRIM_K[v]
        rest[opening] = lin[opening] * WIN_K + np.array(GLASS, dtype=np.float32) * 0.6
        rest[shut] = np.array(SHUTTER, dtype=np.float32) * np.clip(lin[shut] @ LUMA / 0.5, 0.5, 1.5)[:, None]
        out = rest * (1.0 - k) + (target[None, None, :] * shade[:, :, None]) * k
        img(to_srgb(out)).save(OUT + 'yali_%s.jpg' % v, quality=90)
    print('yali_%s: %d windows, %d lit, paint %.0f%%, shutters %.0f%%' % (src, len(boxes), lit_n, paint.mean() * 100.0, shut.mean() * 100.0))


if __name__ == '__main__':
    for s in PHOTOS:
        build(s)
