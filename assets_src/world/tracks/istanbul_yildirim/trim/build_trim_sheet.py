"""Yildirim architectural trim sheet (2048x2048 = 4 m x 4 m, 512 px/m).

Run: blender --background --factory-startup --python build_trim_sheet.py

Method: every row's moulding profile is evaluated as an analytic height field
(metres, +proud / -recessed, |h| <= 0.10). Normal (OpenGL, +Y up) and cavity AO
are derived from that field, so the sheet tiles exactly left-right and is
deterministic. Then the three maps are written and a Cycles preview is rendered
with a low raking sun. Arrays are indexed BOTTOM row first (v=0); PNGs are
written top-first (flipped), i.e. glTF/Godot UV convention.
"""
import math
import os
import struct
import sys
import time
import zlib

import bpy
import numpy as np
from mathutils import Vector

T0 = time.time()
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", "..", ".."))
OUT = os.path.join(REPO, "game", "assets", "world", "yildirim", "trim")
GRAIN = os.path.join(REPO, "game", "assets", "textures", "cc0", "white_plaster_02")
N = 2048
PPM = 512.0
XS = (np.arange(N) + 0.5) / PPM  # metres along U
ROWS = [0.0, 0.60, 0.90, 1.15, 1.40, 1.60, 1.80, 2.40, 3.00, 3.40, 4.00]


# ---------------------------------------------------------------- helpers
def prof(t, segs):
    """Piecewise profile; segs=(a,b,h0,h1,kind). qo = convex (steep start), qi = concave."""
    h = np.zeros_like(t)
    for a, b, h0, h1, k in segs:
        m = (t >= a) & (t < b)
        u = np.clip((t - a) / (b - a), 0, 1)
        if k == "qo":
            f = np.sqrt(1 - (1 - u) ** 2)
        elif k == "qi":
            f = 1 - np.sqrt(1 - u ** 2)
        elif k == "sm":
            f = u * u * (3 - 2 * u)
        else:
            f = u
        h = np.where(m, h0 + (h1 - h0) * f, h)
    return h


def blur(a, sx, sy):
    fy = np.fft.fftfreq(a.shape[0])[:, None]
    fx = np.fft.fftfreq(a.shape[1])[None, :]
    k = np.exp(-2 * math.pi ** 2 * ((sx * fx) ** 2 + (sy * fy) ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k))


def ramp(x, w):
    return np.clip(x / w, 0, 1)


def write_png(path, rgb):
    a = np.ascontiguousarray(rgb[::-1]).astype(np.uint8)  # bottom-first -> top-first
    h, w, _ = a.shape
    raw = b"".join(b"\x00" + a[y].tobytes() for y in range(h))
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def srgb(l):
    l = np.clip(l, 0, 1)
    return np.where(l <= 0.0031308, 12.92 * l, 1.055 * l ** (1 / 2.4) - 0.055)


def load_gray(name, size):
    img = bpy.data.images.load(os.path.join(GRAIN, name))
    img.colorspace_settings.name = "Non-Color"
    img.scale(size, size)
    buf = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(buf)
    return buf.reshape(size, size, 4)[..., :3]


# ---------------------------------------------------------------- rows
def row_height(i):
    """Height field for row i, shape (rows_px, N), bottom-first."""
    r0, r1 = round(ROWS[i] * PPM), round(ROWS[i + 1] * PPM)
    rh = r1 - r0
    t1 = (np.arange(rh) + 0.5) / PPM
    H = ROWS[i + 1] - ROWS[i]
    T = t1[:, None] * np.ones((1, N))
    X = np.ones((rh, 1)) * XS[None, :]
    P = lambda segs, tt=t1: prof(tt, segs)[:, None] * np.ones((1, N))

    if i == 0:  # main cornice
        h = P([(0.0, 0.10, 0, 0.05, "qo"), (0.10, 0.14, 0.05, 0.02, "lin"), (0.14, 0.36, 0.02, 0.02, "lin"),
               (0.36, 0.38, 0.02, 0.05, "lin"), (0.38, 0.48, 0.05, 0.08, "qi"), (0.48, 0.56, 0.08, 0.10, "qo"),
               (0.56, 0.58, 0.10, 0.10, "lin"), (0.58, 0.60, 0.10, 0.0, "lin")])
    elif i == 1:  # dentils
        base = P([(0.22, 0.235, 0, 0.03, "lin"), (0.235, 0.275, 0.03, 0.03, "lin"), (0.275, 0.29, 0.03, 0, "lin")])
        xm = X % 0.2
        bx = ramp(np.minimum(xm - 0.05, 0.15 - xm), 0.007)
        by = ramp(np.minimum(T - 0.012, 0.225 - T), 0.007)
        h = np.maximum(base, 0.05 * np.minimum(bx, by))
    elif i == 2:  # string course
        tor = 0.045 * np.sqrt(np.clip(1 - ((t1 - 0.07) / 0.045) ** 2, 0, 1))
        h = np.maximum(P([(0.12, 0.125, 0, 0.04, "lin"), (0.125, 0.16, 0.04, 0.04, "lin"), (0.16, 0.22, 0.04, 0.0, "lin")]),
                       tor[:, None] * np.ones((1, N)))
    elif i == 3:  # window head
        h = P([(0.0, 0.07, 0, 0.03, "qi"), (0.07, 0.14, 0.03, 0.06, "qo"), (0.14, 0.19, 0.06, 0.06, "lin"),
               (0.19, 0.20, 0.06, 0.075, "lin"), (0.20, 0.235, 0.075, 0.075, "lin"), (0.235, 0.245, 0.075, 0.0, "lin")])
    elif i == 4:  # sill
        h = P([(0.02, 0.035, 0, -0.02, "lin"), (0.035, 0.05, -0.02, 0, "lin"), (0.05, 0.07, 0, 0.07, "qo"),
               (0.07, 0.18, 0.07, 0.03, "lin"), (0.18, 0.195, 0.03, 0.0, "lin")])
    elif i == 5:  # jamb
        h = P([(0.02, 0.03, 0, 0.02, "lin"), (0.03, 0.10, 0.02, 0.02, "lin"), (0.10, 0.11, 0.02, 0.045, "lin"),
               (0.11, 0.17, 0.045, 0.045, "lin"), (0.17, 0.185, 0.045, 0, "lin")])
    elif i == 6:  # pilaster
        tm = np.minimum(t1, H - t1)
        h = P([(0.015, 0.025, 0, 0.03, "lin"), (0.025, 0.055, 0.03, 0.07, "qo"), (0.055, 0.085, 0.07, 0.03, "qi"),
               (0.085, 0.12, 0.03, 0.03, "lin"), (0.12, 0.135, 0.03, 0.0, "lin")], tm)
    elif i == 7:  # rustication, vertically tileable (channels at 0.15, 0.45)
        ch = np.zeros_like(T)
        for tc in (0.15, 0.45):
            ch = np.minimum(ch, -0.025 * np.clip(1 - np.abs(T - tc) / 0.015, 0, 1))
        dx_a = np.abs(((X + 0.125) % 0.5) - 0.25)         # joints at 0.125 + k*0.5 (kept off the U seam)
        dx_b = np.abs(((X - 0.125) % 0.5) - 0.25)         # joints at 0.375 + k*0.5
        jv = lambda d: -0.02 * np.clip(1 - d / 0.010, 0, 1)
        mid = ramp(np.minimum(T - 0.165, 0.435 - T), 0.008)
        edge = 1 - ramp(np.minimum(T - 0.135, 0.465 - T), 0.008)
        taper = ramp(np.minimum(T, H - T) - 0.008, 0.012)
        h = np.minimum(ch, np.minimum(jv(dx_a) * mid, jv(dx_b) * edge * taper))
    elif i == 8:  # balcony slab edge + corbels
        base = P([(0.112, 0.125, 0, 0.06, "qo"), (0.125, 0.15, 0.06, 0.06, "lin"), (0.15, 0.165, 0.06, 0.04, "lin"),
                  (0.165, 0.35, 0.04, 0.04, "lin"), (0.35, 0.37, 0.04, 0.055, "lin"), (0.37, 0.385, 0.055, 0.055, "lin"),
                  (0.385, 0.397, 0.055, 0.0, "lin")])
        dx = np.abs((X % 1.0) - 0.5)
        w = 0.025 + 0.055 * np.clip((T - 0.015) / 0.097, 0, 1)
        cor = 0.05 * ramp(w - dx, 0.007) * ramp(T - 0.014, 0.008) * (T < 0.125)
        h = np.maximum(base, cor)
    else:  # 9: frieze
        tm = np.minimum(t1, H - t1)
        beads = P([(0.02, 0.05, 0, 0.03, "qo"), (0.05, 0.08, 0.03, 0, "qi")], tm)
        c = (X % 0.5) - 0.25
        tt = T - 0.30
        pm = ramp(np.minimum(0.19 - np.abs(c), 0.15 - np.abs(tt)), 0.008)
        r = np.hypot(c, tt)
        th = np.arctan2(tt, c)
        R = 0.115 * (0.62 + 0.38 * np.abs(np.cos(4 * th)))
        petal = 0.042 * np.sqrt(np.clip(1 - (r / R) ** 2, 0, 1))
        boss = 0.03 * np.sqrt(np.clip(1 - (r / 0.022) ** 2, 0, 1))
        ring = 0.015 * np.sqrt(np.clip(1 - ((r - 0.133) / 0.008) ** 2, 0, 1))
        dia = 0.02 * np.clip(1 - (np.abs(np.abs(c) - 0.155) + np.abs(np.abs(tt) - 0.108)) / 0.03, 0, 1)
        h = np.maximum(beads, pm * (-0.012 + petal + boss + ring + dia))
    h = np.clip(h, -0.10, 0.10)
    h[:2] = 0
    h[-2:] = 0
    h = blur(h, 0.8, 0.8)
    h[:2] = 0
    h[-2:] = 0
    return r0, r1, h


def build():
    Hf = np.zeros((N, N))
    AO = np.ones((N, N))
    DIRT = np.zeros((N, N))
    NRM = np.zeros((N, N, 3))
    for i in range(10):
        r0, r1, h = row_height(i)
        Hf[r0:r1] = h
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * PPM
        gy = np.gradient(h, axis=0) * PPM
        n = np.stack([-gx, -gy, np.ones_like(h)], -1)
        NRM[r0:r1] = n / np.linalg.norm(n, axis=-1, keepdims=True)
        c1 = np.clip((blur(h, 4, 4) - h) / 0.015, 0, 1)
        c2 = np.clip((blur(h, 14, 14) - h) / 0.04, 0, 1)
        c3 = np.clip((blur(h, 2, 2) - h) / 0.006, 0, 1)
        AO[r0:r1] = np.clip((1 - 0.30 * c1) * (1 - 0.25 * c2), 0.55, 1)
        DIRT[r0:r1] = c3
    return Hf, AO, DIRT, NRM


def main():
    Hf, AO, DIRT, NRM = build()
    # plaster grain at 2 m per tile -> 1024 px tile, repeated 2x2
    bc = load_gray("basecolor.jpg", 1024)
    rg = load_gray("roughness.jpg", 1024)
    lum = bc @ np.array([0.3, 0.59, 0.11])
    g = np.tile(lum / lum.mean(), (2, 2))
    gf = np.clip(1 + 0.55 * (g - 1), 0.72, 1.28)
    rr = np.tile(rg[..., 0], (2, 2))
    rr = (rr - rr.mean())
    albedo = np.array([0.62, 0.60, 0.56])
    col = albedo[None, None, :] * gf[..., None] * AO[..., None]
    col = col * (1 - 0.22 * DIRT[..., None] * np.array([0.6, 0.8, 1.1])[None, None, :])
    rough = np.clip(0.78 + 0.35 * rr + 0.12 * (1 - AO) / 0.45 + 0.04 * DIRT, 0, 1)

    write_png(os.path.join(OUT, "yd_trim_basecolor.png"), np.round(srgb(col) * 255))
    write_png(os.path.join(OUT, "yd_trim_normal.png"), np.round((NRM * 0.5 + 0.5) * 255))
    write_png(os.path.join(OUT, "yd_trim_roughness.png"),
              np.round(np.repeat(rough[..., None], 3, -1) * 255))
    print("[trim] maps written %.1fs" % (time.time() - T0))

    # tiling numbers (8-bit values, 0..255)
    for nm, arr in (("basecolor", srgb(col) * 255), ("normal", (NRM * 0.5 + 0.5) * 255),
                    ("roughness", rough[..., None] * 255)):
        a = np.round(arr)
        seam = np.abs(a[:, 0] - a[:, -1]).mean()
        adj = np.abs(a[:, 1:] - a[:, :-1]).mean()
        print("[trim] tiling %s: seam col0-vs-col2047 mean abs diff %.3f  (typical neighbour-column diff %.3f)" % (nm, seam, adj))

    render_preview()
    print("[trim] done %.1fs" % (time.time() - T0))


def render_preview():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    sc.render.resolution_x = sc.render.resolution_y = 1024
    sc.view_settings.view_transform = "Standard"
    bpy.ops.mesh.primitive_plane_add(size=4)
    plane = bpy.context.active_object
    mat = bpy.data.materials.new("trim")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]

    def tex(fn, cs):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(os.path.join(OUT, fn))
        n.image.colorspace_settings.name = cs
        n.interpolation = "Linear"
        return n
    b, nr, ro = tex("yd_trim_basecolor.png", "sRGB"), tex("yd_trim_normal.png", "Non-Color"), tex("yd_trim_roughness.png", "Non-Color")
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.space = "TANGENT"
    nt.links.new(b.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(ro.outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(nr.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    plane.data.materials.append(mat)

    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 4.0
    cam.location = (0, 0, 5)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 7.0
    sun.data.angle = math.radians(1.0)
    e = math.radians(25)
    to_light = Vector((-math.cos(e) * 0.7071, math.cos(e) * 0.7071, math.sin(e)))  # upper left, 25 deg
    sun.rotation_euler = (-to_light).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.5, 0.52, 0.56, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.35
    sc.render.filepath = os.path.join(HERE, "yd_trim_preview.png")
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


main()
