"""Maslak curtain wall: turns the generated office-tower elevation maslak_facades/maslak_01.png (8 bays by 6.6 floors,
flat light, lit offices behind blue-grey glass) into a seamless facade tile and its night picture for the Maslak far
glass towers (game/world/istanbul_maslak/maslak_glass.gdshader).

  maslak_row_01_curtain.jpg        day albedo: 8 bays by 5 floors, cropped at a mullion and a floor line so it repeats
  maslak_row_01_curtain_night.jpg  night glow: the room behind each pane (ceiling strips, desks) with mullions, transoms
                                   and spandrels black; which bays and floors are lit is decided in the shader

The tile is 25.6 m by 19.5 m of facade (floor 3.9 m = 188 source px). The night picture is derived, not generated.

Run from the repo root:  py -3.10 assets_src/ai_generated/chatgpt/build_maslak_rows.py
Pillow and numpy only.
"""
import numpy as np
from PIL import Image, ImageFilter

SRC = 'assets_src/ai_generated/chatgpt/maslak_facades/maslak_01.png'
DIR = 'game/assets/world/kits/photo_fronts/'
# measured on the column and row luminance profiles: mullion centres at x 8 and 1244 (8 bays), floor lines (horizontal
# mullion over the spandrel) every 188.4 px from y 221
BOX = (8, 221, 1244, 221 + 942)
OUT_W, OUT_H = 1024, 1024  # power-of-two sides (asset_factory); the shader tiles by UV, the aspect does not matter
LUMA = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def main() -> None:
    src = Image.open(SRC).convert('RGB').crop(BOX)
    a = np.asarray(src).astype(np.float32) / 255.0
    lum = a @ LUMA
    sat = a[:, :, 2] - a[:, :, 0]
    h, w = lum.shape
    # frame: aluminium mullions (bright, grey, continuous down the column) and the spandrel band with its transom
    col_frame = ((lum > 0.5) & (sat < 0.08)).mean(0) > 0.2  # 0.2 also takes the slim split mullion of each bay
    row_dark = (lum.mean(1) < 0.36) | (lum.mean(1) > 0.55)  # glass rows sit at 0.45; spandrel, sill lines and the light panel band do not
    frame = np.zeros_like(lum, dtype=bool)
    frame[:, col_frame] = True
    frame[row_dark, :] = True
    frame |= (lum > 0.6) & (sat < 0.05) & (np.abs(np.gradient(lum, axis=0)) < 0.02) & (lum.mean(1, keepdims=True) > 0.6)
    fm = Image.fromarray((frame * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    frame = np.asarray(fm) > 127
    # room light: what is brighter than bare glass (ceiling strips, desks, the back wall), on a soft base glow, brighter
    # under the ceiling of each floor
    room = np.clip((lum - 0.28) * 2.2, 0.0, 1.0)
    floor_px = h / 5.0
    fy = (np.arange(h) % floor_px) / floor_px  # 0 at the floor line (top), 1 at the next one down
    ceil = np.clip(1.15 - fy * 0.9, 0.35, 1.15)[:, None]
    glow = np.clip((0.35 + 0.9 * room) * ceil, 0.0, 1.0)
    glow[frame] = 0.0
    night = np.stack([glow, glow * 0.93, glow * 0.84], axis=2)  # neutral warm; the shader tints per tower
    Image.fromarray((a * 255).astype(np.uint8)).resize((OUT_W, OUT_H), Image.LANCZOS).save(DIR + 'maslak_row_01_curtain.jpg', quality=90)
    Image.fromarray((night * 255).astype(np.uint8)).resize((OUT_W, OUT_H), Image.LANCZOS).save(DIR + 'maslak_row_01_curtain_night.jpg', quality=90)
    assert abs(w / h - (25.6 / 19.5)) < 0.03, 'tile aspect no longer matches 25.6 m by 19.5 m'
    print('frame share %.2f, mean glow %.2f' % (frame.mean(), glow.mean()))


if __name__ == '__main__':
    main()
