"""Nisantasi boutique window cards: packs four shop-window interiors of the two generated Nisantasi elevations
(nisantasi_facades/nisantasi_01.png, nisantasi_02.png; text-prompted, no brand, no text) into the 2x2 room-card atlas
the Belle Epoque kit's shop windows read (ns_kit shop_cards, ns_facade shop_room: one quadrant per window, the
middle 60 % of a quadrant is the back wall of the parallax room).

  quadrant (0,0)  nisantasi_01 left window: two dressed mannequins and a clothing rail
  quadrant (1,0)  nisantasi_01 right window: two mannequins, black dress and coat
  quadrant (0,1)  nisantasi_02 left arched window: jewellery busts on marble plinths
  quadrant (1,1)  nisantasi_02 right arched window: handbags on cream plinths

Only the lit interior behind the glass is cut (no awning, frame or stone); the kit draws its own window frame. The
pictures are amber: in the game the shop light tint and the warm street lamps doubled it into one orange glow (GPU frame
2026-12-11), so the cards are taken 40 % toward grey and their mid-tones pulled down a little for contrast.

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_nisantasi_rows.py
Pillow and numpy only.
"""
import numpy as np
from PIL import Image

SRC = 'assets_src/ai_generated/chatgpt/nisantasi_facades/'
OUT = 'game/assets/world/kits/photo_fronts/nisantasi_shop_cards.jpg'
Q = 512  # one quadrant
SAT = 0.6     # saturation kept
GAMMA = 1.15  # > 1: darker mid-tones, the lit mannequins and the dark rails part further
# (source picture, crop box in its own 1024x1536 pixels, quadrant column, quadrant row), measured on the shop band
CUTS = [
    ('nisantasi_01.png', (196, 1262, 414, 1470), 0, 0),
    ('nisantasi_01.png', (612, 1262, 834, 1470), 1, 0),
    ('nisantasi_02.png', (160, 1282, 360, 1462), 0, 1),
    ('nisantasi_02.png', (672, 1282, 872, 1462), 1, 1),
]


def main() -> None:
    atlas = Image.new('RGB', (2 * Q, 2 * Q))
    for name, box, col, row in CUTS:
        src = Image.open(SRC + name).convert('RGB')
        assert src.size == (1024, 1536), (name, src.size)
        atlas.paste(src.crop(box).resize((Q, Q), Image.LANCZOS), (col * Q, row * Q))
    a = np.asarray(atlas, dtype=np.float32) / 255.0
    lum = a @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    a = lum[..., None] + (a - lum[..., None]) * SAT
    a = np.clip(a, 0.0, 1.0) ** GAMMA
    atlas = Image.fromarray((a * 255.0 + 0.5).astype(np.uint8))
    atlas.save(OUT, quality=92)
    print('wrote', OUT, atlas.size)


if __name__ == '__main__':
    main()
