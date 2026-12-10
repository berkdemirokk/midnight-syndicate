"""Taksim festoon light strings (Blender 5.3, deterministic, procedural only, no downloads). Original design.

Run from the repo root:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python assets_src/world/tracks/istanbul_taksim/build_festoon.py
Then place them:  py -3.10 assets_src/world/tracks/istanbul_taksim/apply_festoons.py

Strings of warm bulbs hung across Cumhuriyet Caddesi from facade to facade (the first-row fronts stand 9.05 m either side of
the centreline over the whole avenue), the overhead festive lighting of a historic shopping street. Two variants alternate:
  a  one catenary, round warm bulbs (M_Lamp_Warm) every 0.9 m, iron wall rosettes
  b  two catenaries crossing at mid-span (a shallow X), gold drop bulbs (M_Neon_Letters_Gold) every 1.1 m
The cable itself is a thin lit tube in the bulb colour (a lit LED string): at Low resolution the 15 cm bulbs alone fall
to a few dots, the tube keeps each string a continuous line of light.
Also writes prop_taksim_square_tram_red.glb: the square's heritage tram (build_taksim_square.build_tram, same geometry and
collider) in a red livery (M_Metal_Red body instead of M_Cart_Teal), the Taksim tram the art direction asks for.
Frame (Blender metres, Z up; glTF Y up): origin on the centreline at road level, X across the street (right of travel = +X),
the hooks at x = +-9.0 m. No collider (6.4 m clear under the lowest bulb). One LOD: about 400 triangles.
Output: game/assets/world/kits/istanbul/prop_taksim_festoon_<v>.glb
"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "assets_src", "world", "kit_landmarks"))
import build_taksim_square as sq  # noqa: E402  (P part builder, make_object, tri_count, OUT_DIR, ao)

MATS = ["M_Iron_Black", "M_Lamp_Warm", "M_Neon_Letters_Gold", "M_Brass"]
TRAM_MATS = [("M_Metal_Red" if m == "M_Cart_Teal" else m) for m in sq.MATS]
IRON, WARM, GOLD, BRASS = range(len(MATS))
COLOURS = [(0.11, 0.12, 0.13), (1.0, 0.76, 0.48), (1.0, 0.75, 0.33), (0.72, 0.54, 0.23)]
HALF = 10.05      # hook x (facades at 10.1 m since the 12.6 m road of 2026-12-08; was 9.0 at 9.05)
HOOK_Z = 7.7      # hook height above the road
REPORT = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks", "taksim_festoon_report.json")
V = sq.V


def catenary(x, z_end, sag, half=HALF):
    """Parabolic hang: z_end at +-half, z_end - sag at the middle."""
    return z_end - sag * (1.0 - (x / half) ** 2)


def cable(p, pts, mat, w=0.025):
    for a, b in zip(pts[:-1], pts[1:]):
        p.bar(V(a), V(b), w, w, mat)


def bulb(p, c, r, mat, drop=False):
    """Octahedron (8 tris); drop bulbs are stretched downwards. A short iron stem ties it to the cable."""
    x, y, z = c
    h = r * (1.8 if drop else 1.0)
    pts = [V((x + r, y, z)), V((x, y + r, z)), V((x - r, y, z)), V((x, y - r, z))]
    top, bot = V((x, y, z + r)), V((x, y, z - h))
    for k in range(4):
        a, b = pts[k], pts[(k + 1) % 4]
        p.poly([a, b, top], mat, (a + b) / 2.0 + top - 2 * V((x, y, z)))
        p.poly([b, a, bot], mat, (a + b) / 2.0 + bot - 2 * V((x, y, z)))
    p.bar(V((x, y, z + r)), V((x, y, z + r + 0.12)), 0.012, 0.012, IRON)


def rosettes(p):
    for sx in (-1, 1):
        x = sx * HALF
        p.box(x - 0.05 if sx > 0 else x - 0.0, x + 0.0 if sx > 0 else x + 0.05, -0.12, 0.12, HOOK_Z - 0.12, HOOK_Z + 0.12, IRON)
        p.bar(V((x, 0.0, HOOK_Z)), V((x - sx * 0.35, 0.0, HOOK_Z + 0.05)), 0.04, 0.04, IRON)


def build_a(p, detail):
    n = 24
    pts = [(-HALF + 2 * HALF * k / n, 0.0, catenary(-HALF + 2 * HALF * k / n, HOOK_Z, 1.1)) for k in range(n + 1)]
    cable(p, pts, WARM, 0.05)
    m = 19
    for k in range(1, m):
        x = -HALF + 2 * HALF * k / m
        bulb(p, (x, 0.0, catenary(x, HOOK_Z, 1.1) - 0.17), 0.11, WARM)
    rosettes(p)


def build_b(p, detail):
    n = 16
    for y0, y1 in ((-0.9, 0.9), (0.9, -0.9)):          # two strings crossing in plan
        pts = []
        for k in range(n + 1):
            t = k / n
            x = -HALF + 2 * HALF * t
            pts.append((x, y0 + (y1 - y0) * t, catenary(x, HOOK_Z + 0.25, 1.35)))
        cable(p, pts, GOLD, 0.045)
        m = 15
        for k in range(1, m):
            t = k / m
            x = -HALF + 2 * HALF * t
            bulb(p, (x, y0 + (y1 - y0) * t, catenary(x, HOOK_Z + 0.25, 1.35) - 0.2), 0.09, GOLD, drop=True)
    for sx in (-1, 1):
        x = sx * HALF
        p.box(x - 0.05 if sx > 0 else x, x if sx > 0 else x + 0.05, -1.05, 1.05, HOOK_Z + 0.17, HOOK_Z + 0.33, BRASS)


def export(name, builder, mats):
    part = sq.P(0)
    builder(part, 0)
    obj = sq.make_object("prop_taksim_festoon_%s" % name, part, mats, False)
    path = os.path.join(sq.OUT_DIR, "prop_taksim_festoon_%s.glb" % name)
    sq.ao.export_glb_ao(path, [obj])
    t = sq.tri_count(obj)
    dims = [round(x, 2) for x in obj.dimensions]
    print("[festoon] %s tris=%d dims=%s" % (name, t, dims))
    bpy.data.objects.remove(obj)
    return {"file": "game/assets/world/kits/istanbul/prop_taksim_festoon_%s.glb" % name, "tris": t, "dims_m": dims}


def export_tram():
    mats = []
    for name, col in zip(TRAM_MATS, sq.MAT_COLOURS):
        m = bpy.data.materials.get(name)       # the festoon pass made some of these already: reuse, never "name.001"
        if m is None:
            m = bpy.data.materials.new(name)
            m.diffuse_color = col + (1.0,)
        mats.append(m)
    part = sq.P(0)
    sq.build_tram(part, 0)
    obj = sq.make_object("prop_taksim_square_tram_red", part, mats, 1.5)
    objs = [obj] + [sq.col_object(n, cp) for n, cp in sq.tram_colliders()]
    path = os.path.join(sq.OUT_DIR, "prop_taksim_square_tram_red.glb")
    sq.ao.export_glb_ao(path, objs)
    t = sq.tri_count(obj)
    used = sorted({mats[poly.material_index].name for poly in obj.data.polygons})
    print("[festoon] tram_red tris=%d materials=%s" % (t, used))
    for o in objs:
        bpy.data.objects.remove(o)
    return {"file": "game/assets/world/kits/istanbul/prop_taksim_square_tram_red.glb", "tris": t, "materials": used}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col + (1.0,)
        mats.append(m)
    rep = {"generator": "assets_src/world/tracks/istanbul_taksim/build_festoon.py", "assets": {}}
    for name, fn in (("a", build_a), ("b", build_b)):
        rep["assets"][name] = export(name, fn, mats)
    rep["assets"]["tram_red"] = export_tram()
    with open(REPORT, "w", encoding="utf-8") as fh:
        json.dump(rep, fh, indent=2)


if __name__ == "__main__":
    main()
