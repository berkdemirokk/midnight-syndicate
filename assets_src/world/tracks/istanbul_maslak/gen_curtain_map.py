"""Maslak curtain-wall map: one tile = 1.2 m x 1.95 m of facade (CityBuilder material_looks, window_atlas.gdshader curtain_tex).
RG = tangent normal of the aluminium mullion (vertical, 5 cm) and transom (horizontal, 4 cm) profile, B = roughness, A = frame mask.
py -3.10 gen_curtain_map.py <out.png>"""
import sys
import numpy as np
from PIL import Image

W, H = 256, 416          # px for 1.2 m x 1.95 m
TW, TH = 1.2, 1.95
MULL, TRAN = 0.05, 0.04  # metres
SS = 4                   # supersampling for clean edges

ys, xs = np.mgrid[0:H * SS, 0:W * SS]
x = (xs + 0.5) / (W * SS) * TW
y = (ys + 0.5) / (H * SS) * TH
dx = np.minimum(x, TW - x)           # distance to the vertical mullion line (tile edge)
dy = np.minimum(y, TH - y)           # distance to the transom line
in_m = dx < MULL / 2
in_t = dy < TRAN / 2
mask = (in_m | in_t).astype(np.float32)
# bulged profile: slope grows towards the bar edge; sign flips across the bar axis
sx = np.where(x < TW / 2, 1.0, -1.0) * np.where(in_m, dx / (MULL / 2), 0.0)
sy = np.where(y < TH / 2, 1.0, -1.0) * np.where(in_t, dy / (TRAN / 2), 0.0)
nx = np.where(in_m, -sx * 0.8, 0.0) * (1 - np.where(in_t & ~in_m, 1, 0))
ny = np.where(in_t, -sy * 0.8, 0.0)
rough = np.where(mask > 0, 0.38, 0.09).astype(np.float32)


def down(a):
    return a.reshape(H, SS, W, SS).mean(axis=(1, 3))


img = np.zeros((H, W, 4), np.float32)
img[..., 0] = down(nx * mask) * 0.5 + 0.5
img[..., 1] = down(ny * mask) * 0.5 + 0.5
img[..., 2] = down(rough)
img[..., 3] = down(mask)
Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[1])
print("wrote", sys.argv[1], W, H)
