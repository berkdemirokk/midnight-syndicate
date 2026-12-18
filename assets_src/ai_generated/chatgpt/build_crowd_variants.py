"""Two 16-person spectator atlases from the eleven photo spectators (build_event_photo.py makes the cells).

  event_photo/crowd_cards_atlas.png          people 0-10 as photographed, 11-15 in other clothes and mirrored
  istanbul_taksim/crowd/taksim_crowd_atlas.png  sixteen more: mirrored and re-dressed, so a street never shows one coat twice

Both are 2048 x 2048 RGBA, 8 x 4 cells of 256 x 512: front view of person k in cell k, back view in cell 16 + k. Slivers of
the neighbour in the source picture that hung beside some people are removed (only the largest connected shape stays).

Run: py -3.10 assets_src/ai_generated/chatgpt/build_crowd_variants.py   (build_event_photo.py first if the cells changed)
"""
import os
from collections import deque

import numpy as np
from PIL import Image

import build_event_photo as photo

WORLD = os.path.join(photo.HERE, "..", "..", "..", "game", "assets", "world")
CW, CH = photo.CELL_W, photo.CELL_H
# person, mirrored, top colour, trouser or skirt colour (sRGB 0..1; None keeps the photo). Tops end at the hem row of HEM.
EXTRA = [(1, True, (0.30, 0.36, 0.33), None), (4, True, (0.45, 0.20, 0.18), (0.30, 0.31, 0.34)), (8, True, (0.36, 0.38, 0.27), (0.55, 0.48, 0.38)),
         (10, True, (0.24, 0.30, 0.42), (0.42, 0.40, 0.38)), (3, True, (0.22, 0.23, 0.25), (0.62, 0.58, 0.50))]
STREET = [(0, True, (0.28, 0.33, 0.44), (0.24, 0.24, 0.26)), (1, False, (0.42, 0.17, 0.17), None), (2, True, (0.62, 0.60, 0.55), (0.22, 0.25, 0.32)),
          (3, False, (0.27, 0.37, 0.33), None), (4, False, (0.55, 0.50, 0.42), (0.26, 0.28, 0.33)), (5, True, None, (0.22, 0.27, 0.38)),
          (6, True, (0.60, 0.30, 0.18), (0.30, 0.33, 0.40)), (7, False, (0.72, 0.56, 0.30), (0.26, 0.26, 0.28)), (8, False, (0.60, 0.57, 0.52), None),
          (9, True, (0.62, 0.64, 0.66), None), (10, False, (0.30, 0.36, 0.28), None), (1, True, (0.52, 0.38, 0.30), (0.33, 0.36, 0.42)),
          (4, True, (0.24, 0.38, 0.44), None), (8, True, (0.36, 0.42, 0.50), (0.36, 0.34, 0.32)), (2, False, (0.45, 0.22, 0.20), None),
          (9, False, (0.38, 0.22, 0.28), (0.25, 0.26, 0.30))]
HEM = {0: 0.48, 1: 0.71, 2: 0.48, 3: 0.45, 4: 0.49, 5: 0.43, 6: 0.48, 7: 0.47, 8: 0.48, 9: 0.48, 10: 0.48}  # share of the cell height where the top ends
TAN_TOP, LONG_HAIR = (1, 10), (1, 3, 7, 9)


def largest_shape(cell: np.ndarray) -> np.ndarray:
    """Alpha of everything but the largest connected shape to 0 (worked out at quarter size)."""
    solid = cell[..., 3].reshape(CH // 4, 4, CW // 4, 4).min(axis=(1, 3)) > 60
    label = np.zeros(solid.shape, int)
    best, best_n, n = 0, 0, 0
    for y, x in zip(*np.nonzero(solid)):
        if label[y, x]:
            continue
        n += 1
        label[y, x] = n
        queue, size = deque([(y, x)]), 0
        while queue:
            cy, cx = queue.popleft()
            size += 1
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < solid.shape[0] and 0 <= nx < solid.shape[1] and solid[ny, nx] and not label[ny, nx]:
                    label[ny, nx] = n
                    queue.append((ny, nx))
        if size > best_n:
            best, best_n = n, size
    out = cell.copy()
    body = np.kron(label == best, np.ones((4, 4))) > 0
    for _ in range(3):  # back out to the soft edge the quarter-size shape left outside
        body[1:] |= body[:-1].copy()
        body[:-1] |= body[1:].copy()
        body[:, 1:] |= body[:, :-1].copy()
        body[:, :-1] |= body[:, 1:].copy()
    out[..., 3] *= body
    return out


def dress(cell: np.ndarray, y0: float, y1: float, colour, tan: bool, hair: bool) -> None:
    """Cloth between rows y0 and y1 takes the colour; its folds (luminance around the band's middle) and the skin stay.
    tan: the cloth has the colour of skin, so no skin test. hair: long hair hangs over the collar (an oval that stays)."""
    if colour is None:
        return
    a, b = int(y0 * CH), int(y1 * CH)
    rgb = cell[a:b, :, :3] / 255.0
    on = cell[a:b, :, 3] > 128
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    r, g, bl = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    skin = (r > 0.55) & (r - g > 0.12) & (r - bl > 0.2) & (r - g < 0.35)
    if tan:
        skin[:] = False
    if hair:
        yy, xx = np.mgrid[a:b, 0:CW]
        skin |= ((xx / CW - 0.5) / 0.165) ** 2 + ((yy / CH - 0.18) / 0.11) ** 2 < 1.0
    mid = float(np.median(lum[on]))
    fold = np.clip(0.55 + 0.45 * lum / max(mid, 0.08), 0.35, 1.7)[..., None]
    new = np.clip(np.array(colour) * fold, 0.0, 1.0) * 0.85 + rgb * 0.15
    keep = (skin | ~on)[..., None]
    cell[a:b, :, :3] = np.where(keep, rgb, new) * 255.0


def cell_of(atlas: np.ndarray, k: int) -> np.ndarray:
    x, y = (k % 8) * CW, (k // 8) * CH
    return atlas[y:y + CH, x:x + CW].copy()


def build(base: np.ndarray, people: list, path: str) -> None:
    out = Image.new("RGBA", (2048, 2048), (0, 0, 0, 0))
    for k, (who, mirrored, top, legs) in enumerate(people):
        for back in (0, photo.BACK_OFFSET):
            cell = largest_shape(cell_of(base, who + back))
            dress(cell, 0.165, HEM[who], top, who in TAN_TOP, back > 0 and who in LONG_HAIR)
            dress(cell, HEM[who], 0.93, legs, who == 4, False)
            img = Image.fromarray(np.clip(cell, 0, 255).astype(np.uint8))
            if mirrored:
                img = img.transpose(Image.FLIP_LEFT_RIGHT)
            at = k + back
            out.paste(img, ((at % 8) * CW, (at // 8) * CH))
    out.save(path, optimize=True)
    print(os.path.relpath(path, WORLD), len(people))


if __name__ == "__main__":
    photo.build_crowd()
    cards = os.path.join(photo.OUT, "crowd_cards_atlas.png")
    cells = np.asarray(Image.open(cards).convert("RGBA")).astype(np.float32)
    build(cells, [(k, False, None, None) for k in range(photo.PEOPLE)] + EXTRA, cards)
    build(cells, STREET, os.path.join(WORLD, "istanbul_taksim", "crowd", "taksim_crowd_atlas.png"))
