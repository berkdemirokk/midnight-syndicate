"""Packs the CC0 photo scans in this folder into the two detail maps of the Belle Epoque facade shader
(game/world/istanbul_nisantasi/ns_facade.gdshader). Run: py -3.10 -I assets_src/third_party/facade_photo_cc0/pack.py

ns_photo_detail.png (1024, RGBA, linear):
  R  painted plaster luminance: concrete_wall_003 x red_plaster_weathered mottling, mean 0.5
  G  stone luminance: worn_rock_natural_01, mean 0.5
  BA detail normal XY (OpenGL): plaster and stone normals averaged
ns_photo_streaks.png (1024x512, L): rain / soot streak mask from ambientCG Leaking004 opacity, top = under the ledge,
  cross-faded at the left/right edge so it tiles along a wall.
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "game", "assets", "world", "istanbul_nisantasi", "kit", "textures", "photo")


def img(name, mode="RGB"):
    return np.asarray(Image.open(os.path.join(HERE, name)).convert(mode), dtype=np.float32) / 255.0


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def centred(l, gain):
    # mean 0.5, deviations scaled by gain; the shader maps 0.5 to x1.0
    return np.clip(0.5 + (l / l.mean() - 1.0) * 0.5 * gain, 0.0, 1.0)


def main():
    os.makedirs(OUT, exist_ok=True)
    plaster = lum(img("concrete_wall_003_diff_1k.jpg")) * (0.55 + 0.45 * lum(img("red_plaster_weathered_diff_1k.jpg")) / 0.5)
    stone = lum(img("worn_rock_natural_01_diff_1k.jpg"))
    n = (img("concrete_wall_003_nor_gl_1k.jpg") + img("worn_rock_natural_01_nor_gl_1k.jpg")) * 0.5
    rgba = np.dstack([centred(plaster, 1.0), centred(stone, 1.0), n[..., 0], n[..., 1]])
    Image.fromarray((rgba * 255.0 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "ns_photo_detail.png"), optimize=True)

    s = img("Leaking004_1K-JPG_Opacity.jpg", "L")
    w = s.shape[1]
    k = w // 8   # cross-fade band
    t = np.linspace(0.0, 1.0, k, dtype=np.float32)[None, :]
    out = s[:, : w - k].copy()
    out[:, :k] = s[:, :k] * t + s[:, w - k:] * (1.0 - t)   # wraps the last band onto the first
    out = np.array(Image.fromarray((out * 255.0).astype(np.uint8)).resize((1024, 512), Image.LANCZOS))
    Image.fromarray(out).save(os.path.join(OUT, "ns_photo_streaks.png"), optimize=True)


if __name__ == "__main__":
    main()
