"""Taksim vista landmarks (Blender 5.3, deterministic, procedural only, original designs).

Run from the repo root:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python assets_src/world/tracks/istanbul_taksim/build_vista.py
Then place them:  py -3.10 assets_src/world/tracks/istanbul_taksim/apply_vista.py

Two silhouettes that close the long straights of the Taksim lap (the street ends on a landmark, not an endless corridor):
  tower  a round medieval-style stone watch tower, 66 m: battered plinth, banded shaft with slit windows, a corbelled
         gallery ring of tall lit windows under a slate cone with a brass finial (generic type, no real building copied)
  clock  a square stone clock tower, 52 m: corner pilasters, a lit four-face clock stage, an arcaded belfry with lit
         openings, a pyramid roof and finial
Lit parts use M_Lamp_Warm so the silhouettes keep a warm crown after dark. No collider (they stand off the track).
Frame: origin at the foot centre, Blender Z up. Output: game/assets/world/kits/istanbul/prop_taksim_vista_<name>.glb
"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "assets_src", "world", "kit_landmarks"))
import build_taksim_square as sq  # noqa: E402

MATS = ["M_Stone_Travertine", "M_Stone_Ashlar", "M_Stone_Dark", "M_Iron_Black", "M_Lamp_Warm", "M_Brass"]
COLOURS = [(0.9, 0.82, 0.68), (0.85, 0.78, 0.65), (0.3, 0.31, 0.33), (0.11, 0.12, 0.13), (1.0, 0.76, 0.48),
           (0.72, 0.54, 0.23)]
TRAV, ASH, DARK, IRON, LAMP, BRASS = range(len(MATS))
REPORT = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks", "taksim_vista_report.json")
V = sq.V


def openings_round(p, r, z0, z1, n, w, mat, a0=0.0, every=1):
    """Window quads standing 4 cm proud of a round wall of radius r, n around, width w (m)."""
    for k in range(0, n, every):
        a = a0 + 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        t = V((-s, c, 0.0)) * (w / 2.0)
        o = V((c * (r + 0.04), s * (r + 0.04), 0.0))
        p.poly([o - t + V((0, 0, z0)), o + t + V((0, 0, z0)), o + t + V((0, 0, z1)), o - t + V((0, 0, z1))], mat, (c, s, 0.0))


def build_tower(p):
    seg = 20
    # battered plinth, shaft with three string courses
    p.lathe([(6.4, 0.0), (5.6, 4.0), (5.6, 4.6), (5.0, 4.6)], seg, ASH, smooth=False)
    shaft = [(5.0, 4.6), (4.9, 15.0), (5.15, 15.0), (5.15, 15.5), (4.85, 15.5), (4.8, 27.0), (5.05, 27.0), (5.05, 27.5),
             (4.75, 27.5), (4.7, 41.0)]
    p.lathe(shaft, seg, TRAV, smooth=False)
    # corbel table and gallery floor
    p.lathe([(4.7, 41.0), (5.7, 42.6), (5.7, 43.2), (4.6, 43.2)], seg, ASH, smooth=False)
    # gallery: lit upper storey with a railing
    p.lathe([(4.6, 43.2), (4.6, 49.0)], seg, TRAV, smooth=False)
    openings_round(p, 4.6, 44.0, 48.0, 12, 1.3, LAMP)
    p.ring_flat(5.55, 5.7, 43.2, 44.3, seg, IRON)
    # cornice and cone
    p.lathe([(4.6, 49.0), (5.3, 49.6), (5.3, 50.2), (0.0, 64.0)], seg, DARK, smooth=False)
    p.spike((0.0, 0.0, 63.6), (0.0, 0.0, 1.0), 0.18, 3.0, BRASS, 6)
    # slit windows on the shaft, two staggered rows, a few lit (rooms in use after dark)
    openings_round(p, 4.9, 9.0, 11.0, 8, 0.5, DARK)
    openings_round(p, 4.8, 20.0, 22.4, 8, 0.55, DARK, a0=math.pi / 8)
    openings_round(p, 4.75, 32.0, 34.4, 8, 0.55, LAMP, a0=0.0, every=3)
    openings_round(p, 4.75, 32.0, 34.4, 8, 0.55, DARK, a0=math.pi / 8, every=2)


def build_clock(p):
    h = 3.6  # half width of the shaft
    p.box(-h - 0.6, h + 0.6, -h - 0.6, h + 0.6, 0.0, 3.0, ASH)                 # plinth
    p.box(-h, h, -h, h, 3.0, 30.0, TRAV)                                           # shaft
    for sx in (-1, 1):                                                              # corner pilasters
        for sy in (-1, 1):
            x, y = sx * (h - 0.35), sy * (h - 0.35)
            p.box(x - 0.55, x + 0.55, y - 0.55, y + 0.55, 3.0, 30.0, ASH)
    p.box(-h - 0.4, h + 0.4, -h - 0.4, h + 0.4, 30.0, 31.0, ASH)                  # clock stage cornice
    p.box(-h, h, -h, h, 31.0, 37.0, TRAV)                                           # clock stage
    for k in range(4):                                                              # lit clock faces with a brass ring
        a = k * math.pi / 2
        n = V((math.cos(a), math.sin(a), 0.0))
        t = V((-math.sin(a), math.cos(a), 0.0))
        ctr = n * (h + 0.05) + V((0, 0, 34.0))
        ring = [ctr + (t * math.cos(2 * math.pi * j / 12) + V((0, 0, 1)) * math.sin(2 * math.pi * j / 12)) * 2.1 for j in range(12)]
        p.poly(ring, LAMP, tuple(n))
        ring2 = [ctr + n * 0.08 + (t * math.cos(2 * math.pi * j / 12) + V((0, 0, 1)) * math.sin(2 * math.pi * j / 12)) * 2.45 for j in range(12)]
        for j in range(12):
            j2 = (j + 1) % 12
            p.poly([ring2[j], ring2[j2], ring[j2] + n * 0.08, ring[j] + n * 0.08], BRASS, tuple(n))
    p.box(-h - 0.4, h + 0.4, -h - 0.4, h + 0.4, 37.0, 37.8, ASH)
    # belfry: four corner piers, lit openings between them
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (h - 0.6), sy * (h - 0.6)
            p.box(x - 0.6, x + 0.6, y - 0.6, y + 0.6, 37.8, 43.0, TRAV)
    p.box(-h + 1.2, h - 1.2, -h + 1.2, h - 1.2, 37.8, 43.0, LAMP)
    p.box(-h - 0.5, h + 0.5, -h - 0.5, h + 0.5, 43.0, 44.0, ASH)
    # pyramid roof and finial
    base = [V((-h - 0.3, -h - 0.3, 44.0)), V((h + 0.3, -h - 0.3, 44.0)), V((h + 0.3, h + 0.3, 44.0)), V((-h - 0.3, h + 0.3, 44.0))]
    top = V((0.0, 0.0, 51.0))
    for k in range(4):
        a, b = base[k], base[(k + 1) % 4]
        p.poly([a, b, top], DARK, (a + b) / 2.0 - V((0, 0, 44.0)))
    p.spike((0.0, 0.0, 50.8), (0.0, 0.0, 1.0), 0.15, 2.6, BRASS, 6)


def export(name, builder, mats):
    part = sq.P(0)
    builder(part)
    obj = sq.make_object("prop_taksim_vista_%s" % name, part, mats, 3.0)
    path = os.path.join(sq.OUT_DIR, "prop_taksim_vista_%s.glb" % name)
    sq.ao.export_glb_ao(path, [obj])
    t = sq.tri_count(obj)
    dims = [round(x, 2) for x in obj.dimensions]
    print("[vista] %s tris=%d dims=%s" % (name, t, dims))
    bpy.data.objects.remove(obj)
    return {"file": "game/assets/world/kits/istanbul/prop_taksim_vista_%s.glb" % name, "tris": t, "dims_m": dims}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col + (1.0,)
        mats.append(m)
    rep = {"generator": "assets_src/world/tracks/istanbul_taksim/build_vista.py", "assets": {}}
    for name, fn in (("tower", build_tower), ("clock", build_clock)):
        rep["assets"][name] = export(name, fn, mats)
    with open(REPORT, "w", encoding="utf-8") as fh:
        json.dump(rep, fh, indent=2)


if __name__ == "__main__":
    main()
