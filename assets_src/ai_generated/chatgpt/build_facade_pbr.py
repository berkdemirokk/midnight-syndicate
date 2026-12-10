"""PBR set for a photo front, derived offline from its day and night picture (no new picture is generated):

  <name>_delit.jpg   base colour: the top-to-bottom and side-to-side light gradient of each house is flattened and the
                     soft shadows on the wall (under bays and eaves) are lifted. Hard cast shadows stay: a 2D pass
                     cannot tell them from dark paint. Whites are rolled off (a lit white wall must not clip), and the
                     wall behind a balcony railing is painted over (the railing is 3D, see-through between its bars).
  <name>_nrm.jpg     normal map (OpenGL, +Y up): board, shutter and mortar lines from the picture, plus a bevel where
                     the window openings step back and the casings stand proud.
  <name>_pbr.jpg     R roughness (glass smooth, paint mid, plaster and cloth rough), G window-opening mask (the shader
                     sets these back behind the wall; inside an opening G = 0.55 + 0.45 x the height in that opening, 0 at
                     its sill, 1 at its head, so the shader can light a room behind it), B baked shade under eaves, bays,
                     balcony slabs and window heads; inside a balcony railing B is the railing instead: 0 on the picture's
                     own iron scrollwork, 1 where the wall shows through (the shader cuts the railing card out with it).
  <name>_lights.jpg  night glow: the night picture with every room given its own state (off, warm, dim behind drawn
                     curtains, cool white, TV blue), seeded, so a row is not one orange grid.

The window openings come from the night picture (every pane is lit there). Bays and balconies come from
game/assets/world/kits/photo_fronts/facade_relief.json. Pillow and numpy only.
Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_facade_pbr.py [name ...]
"""
import json
import sys

import numpy as np
from PIL import Image, ImageFilter

DIR = 'game/assets/world/kits/photo_fronts/'
NAMES = ['facade_row_01', 'facade_row_02', 'ortakoy_row_01', 'ortakoy_row_02']  # the Bogaz (Ortakoy) set
HOUSES = 4
# per picture: "upper" = above this line the upper storeys (rooms), below it sign board, awning and shop (the 3D
# storefront); "awning" = the rows of the awning cloth. The ortakoy rows are packed by build_ortakoy_rows.py.
LAYOUT = {'ortakoy_row_01': {'upper': 0.665, 'awning': (0.675, 0.745)}, 'ortakoy_row_02': {'upper': 0.665, 'awning': (0.675, 0.745)}}
DEFAULT_LAYOUT = {'upper': 0.69, 'awning': (0.735, 0.805)}
KNEE = 0.72  # sRGB: base colour above this is compressed
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def box_blur(a, r):
    """Mean over a (2r+1) square, edges clamped. Three passes are close to a gaussian."""
    for axis in (0, 1):
        pad = [(0, 0)] * a.ndim
        pad[axis] = (r + 1, r)
        c = np.cumsum(np.pad(a, pad, mode='edge'), axis=axis, dtype=np.float64)
        n = a.shape[axis]
        hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
        lo = np.take(c, np.arange(0, n), axis=axis)
        a = ((hi - lo) / float(2 * r + 1)).astype(np.float32)
    return a


def blur(a, r, passes=3):
    for _ in range(passes):
        a = box_blur(a, r)
    return a


def morph(mask, size, grow):
    im = Image.fromarray((mask * 255).astype(np.uint8))
    im = im.filter(ImageFilter.MaxFilter(size) if grow else ImageFilter.MinFilter(size))
    return np.asarray(im) > 127


def labels(mask):
    """Connected components (4-neighbour) of a small boolean image: label image and count."""
    h, w = mask.shape
    lab = np.zeros((h, w), dtype=np.int32)
    n = 0
    for y0, x0 in zip(*np.nonzero(mask)):
        if lab[y0, x0]:
            continue
        n += 1
        stack = [(y0, x0)]
        lab[y0, x0] = n
        while stack:
            y, x = stack.pop()
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    stack.append((yy, xx))
    return lab, n


def save_jpg(arr, path, quality=90, full_chroma=False):
    im = Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8))
    im.save(path, quality=quality, subsampling=0 if full_chroma else 2)
    print('  wrote', path)


def behind_rail(img, feats, hw):
    """The wall behind a balcony railing: the rows above the rail, mirrored down to the slab (the window becomes a door)."""
    H = img.shape[0]
    for h, house in enumerate(feats):
        for f in house:
            if f[0] != 'balc':
                continue
            x0, x1 = int((h + f[1]) * hw) - 6, int((h + f[2]) * hw) + 6
            y0, y1 = int(f[3] * H) - 3, int(f[4] * H) - 4  # the slab's own top edge stays
            img[y0:y1, x0:x1] = img[y0 - (y1 - y0):y0, x0:x1][::-1]


def rail_open(day, feats, hw):
    """Per balcony railing: 1 where the wall shows between the bars of the picture's own railing, 0 on the iron. Over
    the wall the iron is much darker than its light surroundings; over dark glass it is only darker than the local mean."""
    H = day.shape[0]
    lum = day @ LUMA
    out = []
    for h, house in enumerate(feats):
        for f in house:
            if f[0] != 'balc':
                continue
            x0, x1 = int((h + f[1]) * hw) - 2, int((h + f[2]) * hw) + 2
            y0, y1 = int(f[3] * H) - 3, int(f[4] * H) - 4
            d = lum[y0 - 8:y1 + 8, x0 - 8:x1 + 8]
            bg = box_blur(np.asarray(Image.fromarray((d * 255.0).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)), dtype=np.float32) / 255.0, 3)
            on_wall = np.clip((bg - d - 0.05) / 0.07, 0.0, 1.0) * np.clip((0.42 - d) / 0.1, 0.0, 1.0)
            mean = box_blur(box_blur(d, 4), 4)
            glassy = np.clip((0.32 - mean) / 0.06, 0.0, 1.0)
            iron = on_wall * (1.0 - glassy) + np.clip((mean - d - 0.012) / 0.03, 0.0, 1.0) * glassy
            out.append((slice(y0, y1), slice(x0, x1), 1.0 - iron[8:-8, 8:-8]))
    return out


def opening_height(rooms):
    """Height inside each window opening, 0 at its sill and 1 at its head (bounding box of the opening)."""
    H, W = rooms.shape
    small = np.asarray(Image.fromarray((rooms * 255).astype(np.uint8)).resize((W // 4, H // 4), Image.NEAREST)) > 127
    lab_s, n = labels(small)
    lab = np.asarray(Image.fromarray(lab_s.astype(np.int32)).resize((W, H), Image.NEAREST))
    yy = np.repeat(np.arange(H, dtype=np.float32)[:, None], W, axis=1)
    v = np.zeros((H, W), dtype=np.float32)
    for i in range(1, n + 1):
        m = (lab == i) & rooms
        if not m.any():
            continue
        ys = yy[m]
        y0, y1 = float(ys.min()), float(ys.max()) + 1.0
        v[m] = (y1 - ys) / max(y1 - y0, 1.0)
    return v


def build(name, relief):
    day = np.asarray(Image.open(DIR + name + '.jpg').convert('RGB'), dtype=np.float32) / 255.0
    night = np.asarray(Image.open(DIR + name + '_night.jpg').convert('RGB'), dtype=np.float32) / 255.0
    H, W, _ = day.shape
    hw = W // HOUSES
    vv = (np.arange(H, dtype=np.float32) + 0.5)[:, None] / H * np.ones((1, W), dtype=np.float32)
    lay = LAYOUT.get(name, DEFAULT_LAYOUT)
    upper_v = lay['upper']
    upper = vv < upper_v

    # ---- window openings: lit glass in the night picture, mullions closed over, lamps and specks dropped
    # lamp-lit panes are bright AND orange; row 02's night picture also lights its pale stone casings, which are neither
    glass = (night @ LUMA > 0.28) & (night[:, :, 0] - night[:, :, 2] > 0.3)
    opening = morph(morph(glass, 19, True), 19, False)
    small = np.asarray(Image.fromarray((opening * 255).astype(np.uint8)).resize((W // 4, H // 4), Image.NEAREST)) > 127
    lab_s, n = labels(small)
    keep = np.zeros(n + 1, dtype=bool)
    for i in range(1, n + 1):
        keep[i] = (lab_s == i).sum() * 16 > 2200  # a wall lantern is about 600 px, the smallest pane 4000
    lab = np.asarray(Image.fromarray(lab_s.astype(np.int32)).resize((W, H), Image.NEAREST))
    opening = opening & keep[lab]
    rooms = opening & upper  # the shop band is 3D geometry up close and needs no recess

    # ---- de-lit base colour
    lum = day @ LUMA
    wall = (~morph(opening, 15, True)) & (vv < upper_v - 0.03) & (vv > 0.06)
    gain = np.ones((H, W), dtype=np.float32)
    for h in range(HOUSES):
        sl = slice(h * hw, (h + 1) * hw)
        wl, wm = lum[:, sl], wall[:, sl]
        ref = float(np.median(wl[wm]))
        rows = np.array([np.median(r[m]) if m.sum() > 24 else np.nan for r, m in zip(wl, wm)], dtype=np.float32)
        cols = np.array([np.median(c[m]) if m.sum() > 24 else np.nan for c, m in zip(wl.T, wm.T)], dtype=np.float32)
        for prof in (rows, cols):
            ok = ~np.isnan(prof)
            prof[~ok] = np.interp(np.nonzero(~ok)[0], np.nonzero(ok)[0], prof[ok])
        rows = blur(rows[:, None], 40)[:, 0]
        cols = blur(cols[None, :], 40)[0]
        g = (ref / np.maximum(rows, 0.02))[:, None] * (ref / np.maximum(cols, 0.02))[None, :]
        gain[:, sl] = np.clip(g, 0.8, 1.3)
    # soft shadows on the wall: where the wall is locally darker than its wider surroundings
    wf = wall.astype(np.float32)
    near = blur(lum * wf, 10) / np.maximum(blur(wf, 10), 1e-3)
    wide = blur(lum * wf, 70) / np.maximum(blur(wf, 70), 1e-3)
    lift = np.clip((wide / np.maximum(near, 0.02)) ** 0.6, 1.0, 1.3)
    lift = 1.0 + (lift - 1.0) * blur(wf, 4)
    fade = np.clip((upper_v + 0.01 - vv) / 0.05, 0.0, 1.0)  # the shop band keeps its own light
    total = 1.0 + (gain * lift - 1.0) * 0.75 * fade
    base = np.clip(day * total[:, :, None], 0.0, 1.0)
    base = np.where(base > KNEE, KNEE + (base - KNEE) * 0.45, base)  # white paint tops out at sRGB 0.85: it clipped in the day frames
    behind_rail(base, relief[name]['houses'], hw)
    save_jpg(base, DIR + name + '_delit.jpg', 90)

    # ---- structure height (metres, roughly): openings back, casings proud, bays, slabs and the eave forward
    feats = relief[name]['houses']
    struct = np.zeros((H, W), dtype=np.float32)
    struct[: int(0.035 * H), :] = 0.8  # the eave
    for h in range(HOUSES):
        for f in feats[h]:
            x0, x1 = int((h + f[1]) * hw), int((h + f[2]) * hw)
            if f[0] == 'balc':
                struct[int(f[4] * H) - 4: int(f[4] * H) + 10, x0:x1] = 0.6
            else:
                struct[int(f[3] * H): int(f[4] * H), x0:x1] = 0.55
    casing = morph(rooms, 21, True) & ~rooms
    h_shade = struct - 0.22 * rooms  # what throws a shadow
    # ---- baked shade: light from above the street, so every step forward shades the wall below it
    shade = np.zeros((H, W), dtype=np.float32)
    reach = 80  # px: about 0.85 m of shadow under a 0.8 m eave
    for dy in range(1, reach + 1):
        above = np.vstack([np.repeat(h_shade[:1], dy, axis=0), h_shade[:-dy]])
        drop = (above - h_shade) - dy / 95.0  # 95 px per metre, light at 45 degrees
        shade = np.maximum(shade, np.clip(drop * 4.0, 0.0, 1.0))
    ao = 1.0 - 0.5 * blur(shade, 3)
    ao[vv > upper_v + 0.03] = 1.0

    # ---- normal map
    fine = blur(base @ LUMA, 1, 1)
    fine = fine - blur(fine, 12)  # paint tone is not relief: only lines and edges
    height = fine * 0.9 + blur(-0.1 * rooms + 0.035 * casing, 2) * upper
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 9.0
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 9.0
    nrm = np.dstack([-dx, dy, np.ones_like(height)])
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    save_jpg(nrm * 0.5 + 0.5, DIR + name + '_nrm.jpg', 92, True)

    # ---- roughness
    mx, mn = base.max(axis=2), base.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 0.05)
    rough = 0.84 - 0.22 * np.clip(sat * 1.6, 0.0, 1.0) + 2.0 * np.clip(fine, -0.06, 0.06)
    rough = np.clip(rough, 0.45, 0.95)
    rough[(vv > lay['awning'][0]) & (vv < lay['awning'][1])] = 0.92  # awning cloth
    glass_day = opening & (blur(lum, 2) < 0.45)
    rough = rough * (1.0 - 0.85 * blur(glass_day.astype(np.float32), 1))
    for ys, xs, open_k in rail_open(day, feats, hw):  # the railing card's cut-out replaces the shade there
        ao[ys, xs] = open_k
    g = blur(rooms * (0.55 + 0.45 * opening_height(rooms)), 1, 1)
    save_jpg(np.dstack([rough, g, ao]), DIR + name + '_pbr.jpg', 90, True)

    # ---- night lights: one state per room (the panes of a bay are one room)
    rng = np.random.default_rng(sum(ord(c) for c in name) * 7919)
    room_mask = np.zeros_like(rooms)
    for s in range(-14, 15, 2):
        room_mask |= np.roll(rooms, s, axis=1)
    small = np.asarray(Image.fromarray((room_mask * 255).astype(np.uint8)).resize((W // 4, H // 4), Image.NEAREST)) > 127
    lab_s, n = labels(small)
    lab = np.asarray(Image.fromarray(lab_s.astype(np.int32)).resize((W, H), Image.NEAREST))
    grey = (night @ LUMA)[:, :, None]
    soft = np.dstack([blur(night[:, :, c], 7) for c in range(3)])
    lights = night.copy()
    # mostly warm: with a quarter of the rooms off the two nearest houses of the race frame came out dark and cold, and
    # with 28 % off or dim the street 40 to 70 m ahead read unlit (round 2 review): about four rooms in five lit
    states = ['off'] * 7 + ['warm'] * 60 + ['curtain'] * 15 + ['cool'] * 6 + ['tv'] * 2 + ['dim'] * 10
    order = rng.permutation(n) + 1
    tally = {}
    for k, i in enumerate(order):
        m = (lab == i) & rooms
        if not m.any():
            continue
        state = states[int(rng.integers(0, 100))] if k >= 6 else ['warm', 'off', 'cool', 'curtain', 'warm', 'warm'][k]
        tally[state] = tally.get(state, 0) + 1
        m3 = m[:, :, None]
        if state == 'off':
            px = night * 0.02 + np.array([0.012, 0.017, 0.028], dtype=np.float32)
        elif state == 'warm':
            px = night * rng.uniform(0.8, 1.1) * np.array([1.0, rng.uniform(0.9, 1.08), rng.uniform(0.75, 1.2)], dtype=np.float32)
        elif state == 'curtain':
            px = soft * 0.62 * np.array([1.0, 0.9, 0.72], dtype=np.float32) + 0.03
        elif state == 'cool':
            px = grey * np.array([0.8, 0.93, 1.1], dtype=np.float32) * 1.05
        elif state == 'tv':
            px = (soft @ LUMA)[:, :, None] * np.array([0.5, 0.64, 0.95], dtype=np.float32) * 0.5  # a dim flicker, not a blue pane
        else:
            px = night * 0.42
        lights = np.where(m3, px, lights)
    # the halo the night picture paints round a lit window goes with the room's own light
    ring = (morph(rooms, 9, True) & ~rooms)[:, :, None]
    lights = np.where(ring, np.minimum(lights, 0.06), lights)
    # upper walls glow only faintly: lit to the eaves they read as an amber poster
    wall_up = (upper & ~morph(rooms, 9, True))[:, :, None]
    lights = np.where(wall_up, np.minimum(lights * 0.4, 0.07), lights)
    behind_rail(lights, relief[name]['houses'], hw)
    save_jpg(lights, DIR + name + '_lights.jpg', 90)
    print('  rooms', n, tally)


def main():
    relief = json.load(open(DIR + 'facade_relief.json', encoding='utf-8'))
    for name in (sys.argv[1:] or NAMES):
        print(name)
        build(name, relief)


if __name__ == '__main__':
    main()
