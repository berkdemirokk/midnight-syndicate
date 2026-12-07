"""Taksim straight landmarks (Blender 5.3, deterministic, procedural only, original designs of generic types).

Run from the repo root:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python assets_src/world/taksim_vista/build_landmarks.py

  galata  a round stone watch tower of the Genoese type, 66 m over a 14 m hill drum: battered rubble base, ashlar shaft
          with string courses and small arched windows (some lit), a corbelled arcaded gallery of lit arches with an
          iron rail, a short upper drum and a tall conical cap with a finial. Stands far beyond the end of the straight.
  arch    a monumental stone gateway that spans the road at the end of the straight: rusticated piers on the
          sidewalks with paired engaged columns and lit lanterns, a coffered barrel vault over a 11.2 m opening,
          entablature, an attic with a lit relief band and two lamp urns. 22 m high, 17.4 m across, 4 m deep.
Lit parts use M_Lamp_Warm. No colliders: the tower stands off the lap, the arch piers stand behind the kerb guard.
Frame: origin at the foot centre (arch: road centre), Blender X across the road for the arch, Z up.
Output: game/assets/world/istanbul_taksim/vista/taksim_<name>.glb, report landmarks_report.json.
"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "assets_src", "world", "kit_landmarks"))
import build_taksim_square as sq  # noqa: E402

OUT = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "vista")
MATS = ["M_Stone_Travertine", "M_Stone_Ashlar", "M_Stone_Dark", "M_Iron_Black", "M_Lamp_Warm", "M_Brass"]
COLOURS = [(0.9, 0.82, 0.68), (0.85, 0.78, 0.65), (0.3, 0.31, 0.33), (0.11, 0.12, 0.13), (1.0, 0.76, 0.48),
           (0.72, 0.54, 0.23)]
TRAV, ASH, DARK, IRON, LAMP, BRASS = range(len(MATS))
V = sq.V


def round_openings(p, r, z0, z1, n, w, mat, a0=0.0, every=1, arch=True):
    """Arched window quads (rectangle + a 3-step head) 5 cm proud of a round wall of radius r."""
    for k in range(0, n, every):
        a = a0 + 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        t = V((-s, c, 0.0))
        o = V((c * (r + 0.05), s * (r + 0.05), 0.0))
        hw = w / 2.0
        zs = z1 - (hw if arch else 0.0)
        pts = [o - t * hw + V((0, 0, z0)), o + t * hw + V((0, 0, z0)), o + t * hw + V((0, 0, zs))]
        if arch:
            for j in range(1, 4):
                aa = math.pi / 2 * (1 - j / 4.0) if False else math.pi * j / 4.0
                pts.append(o + t * (hw * math.cos(aa)) + V((0, 0, zs + hw * math.sin(aa))))
        pts.append(o - t * hw + V((0, 0, zs)))
        p.poly(pts, mat, (c, s, 0.0))


def build_galata(p, d):
    seg = 32
    # hill drum (mostly hidden by roofs: the tower stands on high ground) and battered rubble base
    p.lathe([(13.0, -14.0), (11.0, -2.0), (9.6, 0.0)], seg, DARK, smooth=False)
    p.lathe([(9.6, 0.0), (8.8, 6.0), (8.4, 6.0)], seg, ASH, smooth=False)
    shaft = [(8.4, 6.0), (8.2, 18.0), (8.45, 18.0), (8.45, 18.6), (8.15, 18.6), (8.0, 31.0), (8.25, 31.0), (8.25, 31.6),
             (7.95, 31.6), (7.85, 42.0)]
    p.lathe(shaft, seg, TRAV, smooth=True)
    # corbel table under the gallery
    p.lathe([(7.85, 42.0), (8.9, 43.6), (8.9, 44.3), (7.7, 44.3)], seg, ASH, smooth=False)
    if d == 0:
        for k in range(seg):           # corbels
            a = 2 * math.pi * (k + 0.5) / seg
            c, s = math.cos(a), math.sin(a)
            t = V((-s, c, 0))
            o = V((c * 7.9, s * 7.9, 0))
            q = V((c * 8.8, s * 8.8, 0))
            p.hexa([o - t * 0.25 + V((0, 0, 41.2)), o + t * 0.25 + V((0, 0, 41.2)), q + t * 0.25 + V((0, 0, 43.6)), q - t * 0.25 + V((0, 0, 43.6)),
                    o - t * 0.25 + V((0, 0, 43.6)), o + t * 0.25 + V((0, 0, 43.6)), q + t * 0.25 + V((0, 0, 43.65)), q - t * 0.25 + V((0, 0, 43.65))], ASH)
    # gallery storey: lit arcade behind a parapet with an iron rail
    p.lathe([(7.4, 44.3), (7.4, 50.5)], seg, TRAV, smooth=True)
    round_openings(p, 7.4, 45.0, 49.6, 16, 1.5, LAMP)
    p.ring_flat(8.55, 8.9, 44.3, 45.4, seg, ASH)
    p.ring_flat(8.6, 8.8, 45.4, 45.5, seg, IRON)
    if d == 0:
        for k in range(seg):           # rail posts
            a = 2 * math.pi * k / seg
            p.box(math.cos(a) * 8.7 - 0.04, math.cos(a) * 8.7 + 0.04, math.sin(a) * 8.7 - 0.04, math.sin(a) * 8.7 + 0.04, 45.4, 46.3, IRON)
        p.ring_flat(8.62, 8.78, 46.25, 46.35, seg, IRON)
    # cornice, upper drum with small lit windows
    p.lathe([(7.4, 50.5), (8.1, 51.1), (8.1, 51.7), (6.6, 51.7), (6.6, 55.0)], seg, ASH, smooth=False)
    round_openings(p, 6.6, 52.4, 54.4, 12, 0.8, LAMP, a0=math.pi / 12)
    # conical cap, slightly swept (ogee foot), finial
    cone = [(6.6, 55.0), (7.3, 55.3), (6.4, 57.0), (4.8, 61.0), (2.6, 66.0), (0.9, 70.0), (0.0, 72.0)]
    p.lathe(cone, seg, DARK, smooth=True)
    p.spike((0.0, 0.0, 71.6), (0.0, 0.0, 1.0), 0.25, 4.0, BRASS, 6)
    # shaft windows: three staggered rows, a few lit
    round_openings(p, 8.2, 10.0, 12.6, 8, 0.9, DARK)
    round_openings(p, 8.05, 23.0, 25.8, 8, 0.9, DARK, a0=math.pi / 8)
    round_openings(p, 8.05, 23.0, 25.8, 8, 0.9, LAMP, a0=math.pi / 8, every=4)
    round_openings(p, 7.9, 35.0, 37.8, 8, 1.0, LAMP, every=2)
    round_openings(p, 7.9, 35.0, 37.8, 8, 1.0, DARK, a0=math.pi / 8)


def build_arch(p, d):
    # X across the road, Y along it (depth), Z up. Opening half width 5.6, piers 5.6..8.7, depth 4 m.
    ow, pw, hd = 5.6, 8.7, 2.0
    for sgn in (-1, 1):
        x0, x1 = (ow, pw) if sgn > 0 else (-pw, -ow)
        p.box(x0 - 0.15, x1 + 0.15, -hd - 0.15, hd + 0.15, 0.0, 1.4, ASH)          # plinth
        p.box(x0, x1, -hd, hd, 1.4, 10.0, TRAV)                                       # pier
        if d == 0:
            for z in [2.4 + 1.1 * i for i in range(7)]:                               # rustication joints
                p.box(x0 - 0.03, x1 + 0.03, -hd - 0.03, hd + 0.03, z, z + 0.07, ASH)
        p.box(x0 - 0.1, x1 + 0.1, -hd - 0.1, hd + 0.1, 10.0, 10.6, ASH)              # impost
        # paired engaged columns on both road faces, with bases and capitals
        for fy in (-1, 1):
            yf = fy * hd
            for cx in (x0 + 0.75, x1 - 0.75):
                n = 12 if d == 0 else 6
                ring = [(cx + 0.42 * math.cos(math.pi * k / n), yf + fy * 0.42 * math.sin(math.pi * k / n)) for k in range(n + 1)]
                for k in range(n):
                    (xa, ya), (xb, yb) = ring[k], ring[k + 1]
                    p.poly([V((xa, ya, 1.9)), V((xb, yb, 1.9)), V((xb, yb, 15.6)), V((xa, ya, 15.6))], TRAV,
                           ((xa + xb) / 2 - cx, (ya + yb) / 2 - yf, 0), True)
                p.box(cx - 0.55, cx + 0.55, yf - 0.05 if fy > 0 else yf - 0.55, yf + 0.55 if fy > 0 else yf + 0.05, 1.4, 1.9, ASH)
                p.box(cx - 0.6, cx + 0.6, yf - 0.05 if fy > 0 else yf - 0.6, yf + 0.6 if fy > 0 else yf + 0.05, 15.2, 15.8, ASH)
            # lantern on a bracket between the columns
            lx = (x0 + x1) / 2.0
            ly = yf + fy * 0.5
            p.bar(V((lx, yf, 6.2)), V((lx, ly, 6.2)), 0.08, 0.08, IRON)
            p.box(lx - 0.22, lx + 0.22, ly - 0.22, ly + 0.22, 5.4, 6.1, LAMP)
            p.box(lx - 0.27, lx + 0.27, ly - 0.27, ly + 0.27, 6.1, 6.25, IRON)
            p.spike((lx, ly, 6.25), (0, 0, 1), 0.2, 0.35, IRON, 4)
            # niche panel above the lantern
            p.box(lx - 0.7, lx + 0.7, yf - 0.02 if fy > 0 else yf - 0.06, yf + 0.06 if fy > 0 else yf + 0.02, 7.2, 9.4, DARK)
        # pier upper storey up to the entablature
        p.box(x0, x1, -hd, hd, 10.6, 15.6, TRAV)
    # vault: semicircular barrel from z 10.6 (springing) with radius ow, faces of the voussoir ring
    n = 18 if d == 0 else 8
    zs = 10.6
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        xa, za = -ow * math.cos(a0), zs + ow * math.sin(a0)
        xb, zb = -ow * math.cos(a1), zs + ow * math.sin(a1)
        p.poly([V((xa, -hd, za)), V((xb, -hd, zb)), V((xb, hd, zb)), V((xa, hd, za))], ASH,
               ((xa + xb) / 2, 0, zs - (za + zb) / 2))  # soffit faces inward/down
        if d == 0 and k % 2 == 0:       # coffer ribs
            p.poly([V((xa, -0.3, za - 0.01)), V((xb, -0.3, zb - 0.01)), V((xb, 0.3, zb - 0.01)), V((xa, 0.3, za - 0.01))], DARK,
                   ((xa + xb) / 2, 0, zs - (za + zb) / 2))
        # spandrel fill on both faces: from the arch edge up to 15.6
        for fy in (-1, 1):
            y = fy * hd
            p.poly([V((xa, y, za)), V((xb, y, zb)), V((xb, y, 15.6)), V((xa, y, 15.6))], TRAV, (0, fy, 0))
            # voussoir ring 0.6 m wide standing 6 cm proud
            ra = 0.6
            xa2, za2 = -(ow + ra) * math.cos(a0), zs + (ow + ra) * math.sin(a0)
            xb2, zb2 = -(ow + ra) * math.cos(a1), zs + (ow + ra) * math.sin(a1)
            yo = y + fy * 0.06
            p.poly([V((xa, yo, za)), V((xb, yo, zb)), V((xb2, yo, zb2)), V((xa2, yo, za2))], ASH, (0, fy, 0))
    p.box(-0.45, 0.45, -hd - 0.1, hd + 0.1, 15.3, 16.4, ASH)                         # keystone
    # entablature: architrave, lit frieze strip, cornice
    p.box(-pw - 0.2, pw + 0.2, -hd - 0.2, hd + 0.2, 15.6, 16.6, ASH)
    p.box(-pw - 0.1, pw + 0.1, -hd - 0.1, hd + 0.1, 16.6, 17.6, TRAV)
    p.box(-pw + 0.4, pw - 0.4, -hd - 0.14, hd + 0.14, 16.85, 17.35, LAMP)
    p.box(-pw - 0.45, pw + 0.45, -hd - 0.45, hd + 0.45, 17.6, 18.3, ASH)
    # attic with a recessed relief band (lit) and stepped crown
    p.box(-pw + 0.3, pw - 0.3, -hd + 0.2, hd - 0.2, 18.3, 21.4, TRAV)
    for fy in (-1, 1):
        y = fy * (hd - 0.2)
        p.box(-5.0, 5.0, y - 0.04 if fy > 0 else y - 0.02, y + 0.02 if fy > 0 else y + 0.04, 18.9, 20.8, DARK)
        if d == 0:
            for k in range(9):          # relief figures: lit rounded blocks in the band
                x = -4.4 + 1.1 * k
                p.box(x - 0.3, x + 0.3, y - 0.0 if fy > 0 else y - 0.12, y + 0.12 if fy > 0 else y, 19.1, 20.3, LAMP)
                p.ico((x, y + fy * 0.08, 20.5), 0.2, LAMP, sub=1)
    p.box(-pw + 0.1, pw - 0.1, -hd, hd, 21.4, 21.8, ASH)
    p.box(-3.2, 3.2, -1.2, 1.2, 21.8, 22.6, TRAV)
    # lamp urns on the attic corners
    for sx in (-1, 1):
        x = sx * (pw - 1.0)
        p.lathe([(0.0, 21.8), (0.45, 21.8), (0.3, 22.2), (0.55, 22.8), (0.4, 23.4), (0.0, 23.5)], 10 if d == 0 else 6, BRASS,
                cx=x, cy=0.0, smooth=True)
        p.ico((x, 0.0, 23.75), 0.32, LAMP, sub=1)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    mats = []
    for name, col in zip(MATS, COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col + (1.0,)
        mats.append(m)
    rep = {"generator": "assets_src/world/taksim_vista/build_landmarks.py", "assets": {}}
    for name, fn in (("galata", build_galata), ("arch", build_arch)):
        part = sq.P(0)
        fn(part, 0)
        obj = sq.make_object("taksim_%s" % name, part, mats, 3.0 if name == "galata" else 1.0)
        sq.ao.export_glb_ao(os.path.join(OUT, "taksim_%s.glb" % name), [obj])
        t = sq.tri_count(obj)
        dims = [round(x, 2) for x in obj.dimensions]
        print("[landmark] %s tris=%d dims=%s" % (name, t, dims))
        rep["assets"][name] = {"file": "game/assets/world/istanbul_taksim/vista/taksim_%s.glb" % name, "tris": t, "dims_m": dims}
        bpy.data.objects.remove(obj)
    with open(os.path.join(OUT, "landmarks_report.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(rep, fh, indent=1)


if __name__ == "__main__":
    main()
