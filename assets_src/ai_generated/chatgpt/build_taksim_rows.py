"""Taksim infill row: packs the two neo-classical elevations of taksim_facades/ side by side into one picture (two
houses of 512 x 768 px) and derives its night glow, for the infill fronts that close the slots between the Beyoglu kit
blocks on the Taksim avenue (game/world/istanbul_taksim/taksim_dressing.gd _place_infills, taksim_infill.gdshader).

  taksim_row_01.jpg        day: the elevations, cropped of the neighbours' slivers, sky and pavement, at DAY_SCALE x the
                           night picture's size (the near slots sit next to the crisp kit stone; 512 px a house read soft)
  taksim_row_01_night.jpg  night glow, derived, not generated: walls nearly black, every upper window one seeded state
                           (off, warm, dim behind curtains, bright), the shop glass (already a lit interior in the day
                           picture) kept bright and warm, the awning catching the shop light from below

Method after build_ortakoy_rows.py (dark neutral glass mask, warm rooms with the day picture's folds). Run from the
repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_taksim_rows.py      Pillow and numpy only.
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/taksim_facades/'
DIR = 'game/assets/world/kits/photo_fronts/'
CW, CH = 512, 768  # one house of the night picture (1:1.5, the source aspect)
DAY_SCALE = 2  # the day picture keeps the source's full resolution; the night glow is soft anyway
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
# per source: crop box (px of the 1024 x 1536 source: neighbours' slivers, sky through the balustrade, pavement out) and
# the awning rows (v of the cropped picture): above it the rooms, under it the shop
PICS = {
    'taksim_01': {'crop': (40, 8, 984, 1510), 'aw': (0.745, 0.80)},
    'taksim_02': {'crop': (52, 100, 972, 1510), 'aw': (0.725, 0.78)},
}


def glass_mask(a, yy, top):
    """The upper panes: darker than the stone (they mirror a grey sky, luma 0.27-0.49 against 0.6-0.7) and near neutral;
    the hatched balcony rails and the carving pass the same test, so only blobs as wide as a pane are kept."""
    lum = a @ LUMA
    sat = (a.max(axis=2) - a.min(axis=2)) / np.maximum(a.max(axis=2), 0.05)
    m = (lum < 0.5) & (sat < 0.35) & (yy < top)
    im = Image.fromarray((m * 255).astype(np.uint8))
    core = np.asarray(im.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(11))) > 127
    return m & core


def blobs(mask):
    """Index arrays (ys, xs) of each 4-connected patch of mask."""
    seen = np.zeros_like(mask)
    h, w = mask.shape
    out = []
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
        out.append((np.array(ys), np.array(xs)))
    return out


def build():
    day = Image.new('RGB', (CW * 2 * DAY_SCALE, CH * DAY_SCALE))
    night = Image.new('RGB', (CW * 2, CH))
    rng = np.random.default_rng(7311)
    yy = (np.arange(CH, dtype=np.float32)[:, None] + 0.5) / CH
    xx = (np.arange(CW, dtype=np.float32)[None, :] + 0.5) / CW
    for k, (name, spec) in enumerate(PICS.items()):
        cell_hi = Image.open(SRC + name + '.png').convert('RGB').crop(spec['crop']).resize((CW * DAY_SCALE, CH * DAY_SCALE), Image.LANCZOS)
        cell = cell_hi.resize((CW, CH), Image.LANCZOS)
        a = np.asarray(cell, dtype=np.float32) / 255.0
        lum = a @ LUMA
        aw0, aw1 = spec['aw']
        glass = glass_mask(a, yy, aw0 - 0.01)
        # one state per window: each pane blob (4-connected) draws its own state from a seeded table
        # the panes of one window (split by mullions and curtain folds) are joined first, then lit as one rectangle
        joined = np.asarray(Image.fromarray((glass * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 127
        state = np.zeros(glass.shape, dtype=np.int64)
        lit = np.zeros_like(glass)
        for ys, xs in blobs(joined):
            if ys.max() - ys.min() < 20 or xs.max() - xs.min() < 10:
                continue  # carving specks
            box = (slice(ys.min() + 4, ys.max() - 3), slice(xs.min() + 4, xs.max() - 3))  # undo the join's growth
            state[box] = rng.choice(4, p=[0.28, 0.42, 0.18, 0.12])  # off, warm, dim curtain, bright
            lit[box] = True
        glass = lit
        gain = np.array([0.03, 0.85, 0.4, 1.1], dtype=np.float32)[state]
        tint = np.where((state == 3)[:, :, None], np.array([1.0, 0.82, 0.6], dtype=np.float32), np.array([1.0, 0.6, 0.26], dtype=np.float32))
        folds = np.clip(0.62 + 1.6 * (lum - 0.08), 0.55, 1.15)
        lamp = 1.0 - 0.3 * np.abs(np.sin(yy * 30.0 + k))
        n = a * np.array([0.08, 0.068, 0.056], dtype=np.float32)  # walls nearly black: the shader's wash lifts the foot
        aw = ((yy > aw0) & (yy < aw1))[:, :, None]
        n = np.where(aw, a * np.array([0.32, 0.25, 0.18], dtype=np.float32), n)
        n = np.where(glass[:, :, None], (folds * lamp * gain)[:, :, None] * tint, n)
        shop = ((yy > aw1) & (xx > 0.06) & (xx < 0.94) & ((a[:, :, 0] > a[:, :, 2] * 1.2) | (lum < 0.12)))[:, :, None]  # warm lit interior, dark frames; not the grey piers
        n = np.where(shop, np.clip(a * np.array([1.25, 1.05, 0.8], dtype=np.float32), 0.0, 1.0), n)
        day.paste(cell_hi, (k * CW * DAY_SCALE, 0))
        night.paste(Image.fromarray(np.clip(n * 255.0 + 0.5, 0, 255).astype(np.uint8)), (k * CW, 0))
    day.resize((2048, 1024), Image.LANCZOS).save(DIR + 'taksim_row_01.jpg', quality=90)  # power-of-two sides (asset_factory); UVs are normalized
    night.resize((1024, 512), Image.LANCZOS).save(DIR + 'taksim_row_01_night.jpg', quality=90)
    print('wrote', DIR + 'taksim_row_01.jpg and _night.jpg')


if __name__ == '__main__':
    build()
