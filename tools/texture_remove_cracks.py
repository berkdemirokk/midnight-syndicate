#!/usr/bin/env python3
"""Removes the through-tile crack from a seamless asphalt scan (basecolor.jpg, normal.jpg, roughness.jpg in one folder).

Why: the road shader tiles the scan every 3 m in world space. A crack that runs the whole height of the tile (Poly
Haven asphalt_02 has one, plus a thinner network) prints as a straight dark line every 3 m along the road, on every
track. Cracked pixels are replaced with clean asphalt of the same scan (a wrapped, shifted copy of the tile) over a
soft edge, in all three maps with one mask, so the grain, tone and tiling stay as scanned.

Deterministic: the same input gives the same output. Run it on the pristine download only (tools/fetch_cc0.py process
does that for assets with "post": "remove_cracks" in tools/cc0_assets.json).

Needs numpy and Pillow (the rest of tools/ is standard library only).
usage: py -3.10 tools/texture_remove_cracks.py <src_dir> <dst_dir> [--preview=<mask.png>]
"""
import sys, os
import numpy as np
from PIL import Image

SHIFTS = [(380, 0), (-420, 310), (700, -260), (0, 640), (-760, -520), (1000, 420)]  # px at 2048, tried in order
BLUR_FINE, BLUR_BG = 2.0, 48.0
DARK = 0.80  # a crack: this share of the surrounding tone or darker, after the fine blur
GROW, FEATHER = 25, 7.0
# Only a crack that runs through the tile repeats as a straight line; the thin branching network is kept, it is the
# road's detail (removing all of it left a flat plastic sheet, gpu_verify 20261203_191912).
THROUGH, BAND = 0.5, 60  # a column/row this share cracked or more, widened by this many px


def blur(a, r):
    # gaussian by FFT: a circular convolution, so the tile stays seamless
    h, w = a.shape
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.rfftfreq(w)[None, :]
    g = np.exp(-2.0 * (np.pi * r) ** 2 * (fx * fx + fy * fy))
    return np.fft.irfft2(np.fft.rfft2(a) * g, s=a.shape).astype(np.float32)


def grow(m, size):
    # square dilation with wrap-around (separable running maximum)
    out = m
    for axis in (0, 1):
        acc = out
        for d in range(1, size // 2 + 1):
            acc = np.maximum(acc, np.maximum(np.roll(out, d, axis=axis), np.roll(out, -d, axis=axis)))
        out = acc
    return out


def crack_mask(base):
    lum = np.asarray(base.convert("L"), dtype=np.float32) / 255.0
    fine, bg = blur(lum, BLUR_FINE), blur(lum, BLUR_BG)
    seed = (fine < bg * DARK).astype(np.float32)
    # a crack is a connected line, a dark stone is a dot: keep seeds that have many seeds around them
    dense = blur(seed, 6.0)
    seed = ((seed > 0) & (dense > 0.16)).astype(np.float32)
    hard = grow(seed, GROW)
    cols = grow((hard.mean(axis=0) > THROUGH).astype(np.float32)[None, :], 2 * BAND + 1)[0]
    rows = grow((hard.mean(axis=1) > THROUGH).astype(np.float32)[:, None], 2 * BAND + 1)[:, 0]
    return hard * np.maximum(cols[None, :], rows[:, None])


def patch(img, hard):
    a = np.asarray(img, dtype=np.float32)
    out = a.copy()
    left = hard.copy()  # 1 where a crack still has to be replaced
    for dx, dy in SHIFTS:
        src = np.roll(a, (dy, dx), axis=(0, 1))
        src_bad = np.roll(hard, (dy, dx), axis=(0, 1))
        take = (left > 0) & (src_bad == 0)
        if not take.any():
            continue
        alpha = np.clip(blur(take.astype(np.float32), FEATHER) * 1.6, 0.0, 1.0) * (src_bad == 0)
        alpha = alpha[..., None] if a.ndim == 3 else alpha
        out = out * (1.0 - alpha) + src * alpha
        left = np.where(take, 0.0, left)
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8)), float(left.mean())


def main(argv):
    args = [x for x in argv if not x.startswith("--")]
    opts = dict(x[2:].split("=", 1) for x in argv if x.startswith("--") and "=" in x)
    if len(args) != 2:
        raise SystemExit(__doc__)
    src, dst = args
    os.makedirs(dst, exist_ok=True)
    base = Image.open(os.path.join(src, "basecolor.jpg")).convert("RGB")
    hard = crack_mask(base)
    print("crack share of the tile: %.2f %%" % (100.0 * hard.mean()))
    if "preview" in opts:
        Image.fromarray((hard * 255).astype(np.uint8)).resize((1024, 1024)).save(opts["preview"])
    for name in ("basecolor.jpg", "normal.jpg", "roughness.jpg"):
        im = Image.open(os.path.join(src, name))
        im.load()  # src and dst may be the same folder
        res, left = patch(im, hard)
        res.save(os.path.join(dst, name), quality=95, subsampling=0)
        print("%-14s %s  cracks left %.4f %%" % (name, im.mode, 100.0 * left))
        if left > 0.0:
            raise SystemExit("%s: some cracked pixels found no clean source; add a shift to SHIFTS" % name)


if __name__ == "__main__":
    main(sys.argv[1:])
