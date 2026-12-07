"""Bosphorus small boats (Blender 5.3, deterministic, procedural only, no downloads). Owner request 2026-12-07.

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_boats.py

Original designs, not copies of any real boat:
  kayik   an 8 m double-ended timber fishing boat: lofted round-bilge hull with sheer, painted band and rub rail,
          a small wheelhouse aft of midships with a lit window, a short mast with a lamp, a bench and a net box.
  launch  a 12 m motor launch with a transom stern: lofted hull, raised foredeck, a cabin with a window band,
          a flybridge rail, a mast with a lamp, stern lamp.

Frame (Blender metres, Z up; the glTF export turns Z into Godot Y, Blender Y into -Godot Z):
  origin  waterline at midships, +X toward the bow. The hull sits 0.5 to 0.7 m below Z 0.

Output (game/assets/world/kits/landmarks/): boat_kayik.glb, boat_launch.glb, boat_report.json (triangle counts).

Materials (names read by game/world/istanbul_bogaz/bogaz_waterfront.gd):
  M_Hull   painted hull       M_Band  coloured sheer band and rub rail     M_Deck  timber deck, bench, box
  M_Cabin  cabin walls, roof  M_Glass windows (lit at night)               M_Dark  under-hull, fittings, mast
  M_Lamp   mast and stern lamps (glow at night)
"""
import json
import math
import os
import sys

import bpy
import bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_landmark as bl  # noqa: E402  (Part, export_glb)

OUT_DIR = bl.OUT_DIR
REPO = bl.REPO
MATS = ["M_Hull", "M_Band", "M_Deck", "M_Cabin", "M_Glass", "M_Dark", "M_Lamp"]
HULL, BAND, DECK, CABIN, GLASS, DARK, LAMP = range(7)
MAT_COLOURS = [(0.85, 0.84, 0.8, 1), (0.1, 0.3, 0.6, 1), (0.45, 0.32, 0.2, 1), (0.88, 0.87, 0.83, 1),
               (0.9, 0.75, 0.45, 1), (0.06, 0.06, 0.07, 1), (1.0, 0.95, 0.8, 1)]

STATIONS = 14
SECTION = 7  # points from keel to gunwale on one side


def hull_station(t, d):
    """Half-beam, keel z, gunwale z at t in -1 (stern) .. 1 (bow)."""
    if d["transom"] and t < 0.0:
        b = d["beam"] * 0.5 * (1.0 - 0.18 * t * t)
    else:
        b = d["beam"] * 0.5 * max(1.0 - abs(t) ** 2.2, 0.0) ** 0.55
    keel = -d["draft"] * (1.0 - abs(t) ** 6 * (0.75 if t > 0.0 or not d["transom"] else 0.25))
    gun = d["free"] + d["sheer"] * (t * t if t > 0.0 else 0.6 * t * t)
    return b, keel, gun


def section(t, d, s):
    b, keel, gun = hull_station(t, d)
    y = b * math.sin(s * math.pi * 0.5) ** 0.6
    z = keel + (gun - keel) * (1.0 - math.cos(s * math.pi * 0.5))
    return y, z


def build_hull(p, d):
    half = d["length"] * 0.5
    ts = [-1.0 + 2.0 * i / (STATIONS - 1) for i in range(STATIONS)]
    band_s = d["band_s"]
    for side in (1.0, -1.0):
        for i in range(STATIONS - 1):
            for k in range(SECTION - 1):
                s0, s1 = k / (SECTION - 1), (k + 1) / (SECTION - 1)
                quad = []
                for t, s in ((ts[i], s0), (ts[i + 1], s0), (ts[i + 1], s1), (ts[i], s1)):
                    y, z = section(t, d, s)
                    quad.append((t * half, side * y, z))
                mat = DARK if s1 <= 0.34 else (BAND if s0 >= band_s else HULL)
                p.poly(quad, mat, (0.0, side, -0.3 if s1 <= 0.34 else 0.0), smooth=True)
    # rub rail: a small strake just under the gunwale
    for side in (1.0, -1.0):
        for i in range(STATIONS - 1):
            pts = []
            for t in (ts[i], ts[i + 1]):
                y, z = section(t, d, 1.0)
                pts.append((t * half, side * y, z))
            (x0, y0, z0), (x1, y1, z1) = pts
            o = 0.07 * side
            p.poly([(x0, y0, z0 - 0.12), (x1, y1, z1 - 0.12), (x1, y1 + o, z1 - 0.06), (x0, y0 + o, z0 - 0.06)], BAND, (0.0, side, -1.0))
            p.poly([(x0, y0 + o, z0 - 0.06), (x1, y1 + o, z1 - 0.06), (x1, y1, z1), (x0, y0, z0)], BAND, (0.0, side, 1.0))
    # transom plate
    if d["transom"]:
        ring = []
        for k in range(SECTION):
            y, z = section(-1.0, d, k / (SECTION - 1))
            ring.append((y, z))
        pts = [(-half, -y, z) for y, z in reversed(ring)] + [(-half, y, z) for y, z in ring[1:]]
        p.poly(pts, HULL, (-1.0, 0.0, 0.0))
    # deck: the gunwale outline, a little below the sheer
    pts = []
    for t in ts:
        y, z = section(t, d, 1.0)
        pts.append((t * half, y * 0.96, z - 0.08))
    deck = pts + [(x, -y, z) for x, y, z in reversed(pts)]
    p.poly(deck, DECK, (0.0, 0.0, 1.0))
    return half


def gun_z(t, d):
    return hull_station(t, d)[2] - 0.08


def build_kayik(p, d):
    half = build_hull(p, d)
    zc = gun_z(-0.25, d)
    # wheelhouse aft of midships: walls, a lit window band, a cambered roof
    x0, x1, w = -0.35 * half - 0.8, -0.35 * half + 0.8, 0.75
    p.box(x0, x1, -w, w, zc, zc + 0.9, CABIN)
    p.box(x0 - 0.01, x1 + 0.01, -w - 0.01, w + 0.01, zc + 0.95, zc + 1.4, GLASS)
    for yy in (-w, w):
        p.box(x0 - 0.02, x0 + 0.08, yy - 0.04, yy + 0.04, zc + 0.9, zc + 1.45, CABIN)
        p.box(x1 - 0.08, x1 + 0.02, yy - 0.04, yy + 0.04, zc + 0.9, zc + 1.45, CABIN)
    p.box(x0 - 0.12, x1 + 0.12, -w - 0.12, w + 0.12, zc + 1.45, zc + 1.55, CABIN)
    # bench and net box forward
    zf = gun_z(0.3, d)
    p.box(0.1 * half, 0.1 * half + 0.35, -0.9, 0.9, zf, zf + 0.35, DECK)
    p.box(0.45 * half, 0.45 * half + 0.9, -0.5, 0.5, gun_z(0.55, d), gun_z(0.55, d) + 0.45, DECK)
    # mast with a lamp
    mx = 0.15 * half
    p.lathe([(0.06, zc), (0.05, zc + 4.2), (0.0, zc + 4.2)], 6, DARK, cx=mx)
    p.lathe([(0.0, zc + 4.2), (0.12, zc + 4.25), (0.12, zc + 4.45), (0.0, zc + 4.5)], 8, LAMP, cx=mx)
    # yard
    p.box(mx - 0.04, mx + 0.04, -0.7, 0.7, zc + 3.4, zc + 3.47, DARK)


def build_launch(p, d):
    half = build_hull(p, d)
    zc = gun_z(-0.1, d)
    # raised foredeck house sloping toward the bow
    x0, x1, w = -0.45 * half, 0.35 * half, 1.25
    p.box(x0, x1, -w, w, zc, zc + 1.0, CABIN)
    p.box(x0 + 0.2, x1 - 0.2, -w - 0.01, w + 0.01, zc + 1.0, zc + 1.55, GLASS)
    p.box(x0 - 0.01, x0 + 0.2, -w, w, zc + 1.0, zc + 1.55, CABIN)
    p.box(x1 - 0.2, x1 + 0.01, -w, w, zc + 1.0, zc + 1.55, CABIN)
    p.box(x0 - 0.25, x1 + 0.15, -w - 0.15, w + 0.15, zc + 1.55, zc + 1.68, CABIN)
    # windscreen slope at the front of the cabin
    p.poly([(x1 + 0.01, -w, zc + 1.0), (x1 + 0.01, w, zc + 1.0), (x1 + 0.6, w, zc + 0.55), (x1 + 0.6, -w, zc + 0.55)], GLASS, (1.0, 0.0, 1.0))
    p.box(x1, x1 + 0.62, -w, w, zc, zc + 0.55, CABIN)
    # flybridge rail posts and rail on the roof
    zr = zc + 1.68
    for xx in (x0, 0.5 * (x0 + x1), x1 - 0.3):
        for yy in (-w + 0.1, w - 0.1):
            p.box(xx - 0.03, xx + 0.03, yy - 0.03, yy + 0.03, zr, zr + 0.7, DARK)
    for yy in (-w + 0.1, w - 0.1):
        p.box(x0 - 0.03, x1 - 0.27, yy - 0.03, yy + 0.03, zr + 0.67, zr + 0.73, DARK)
    # mast with a lamp, stern lamp
    mx = 0.5 * (x0 + x1)
    p.lathe([(0.05, zr), (0.04, zr + 2.6), (0.0, zr + 2.6)], 6, DARK, cx=mx)
    p.lathe([(0.0, zr + 2.6), (0.1, zr + 2.64), (0.1, zr + 2.8), (0.0, zr + 2.84)], 8, LAMP, cx=mx)
    zs = gun_z(-1.0, d)
    p.lathe([(0.0, zs), (0.09, zs + 0.03), (0.09, zs + 0.2), (0.0, zs + 0.24)], 8, LAMP, cx=-half + 0.25)
    # stern bench
    p.box(-half + 0.4, -half + 1.0, -1.2, 1.2, gun_z(-0.85, d), gun_z(-0.85, d) + 0.4, DECK)


BOATS = {
    "kayik": dict(length=8.0, beam=2.6, draft=0.55, free=0.75, sheer=0.35, transom=False, band_s=0.82, fn=build_kayik),
    "launch": dict(length=12.0, beam=3.6, draft=0.7, free=0.95, sheer=0.3, transom=True, band_s=0.86, fn=build_launch),
}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, MAT_COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col
        mats.append(m)
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/build_boats.py", "files": {}}
    for key, d in BOATS.items():
        name = "boat_%s" % key
        p = bl.Part(0)
        d["fn"](p, d)
        bmesh.ops.remove_doubles(p.bm, verts=list(p.bm.verts), dist=0.0005)
        bmesh.ops.triangulate(p.bm, faces=list(p.bm.faces))
        per = {}
        for f in p.bm.faces:
            per[MATS[f.material_index]] = per.get(MATS[f.material_index], 0) + 1
        mesh = bpy.data.meshes.new(name)
        p.bm.normal_update()
        p.bm.to_mesh(mesh)
        p.bm.free()
        for m in mats:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, name + ".glb")
        bl.export_glb(obj, path)
        report["files"][name] = {"tris": sum(per.values()), "tris_per_material": per,
                                 "file": os.path.relpath(path, REPO).replace("\\", "/")}
        print("[boats] %s tris=%d" % (name, sum(per.values())))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    with open(os.path.join(OUT_DIR, "boat_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
