"""SHATO STEAK HOUSE shopfront sign (the owner's own restaurant, text-only original design, no logo).

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_shato.py
Reuses the kit generator (assets_src/world/kit_props/build_props.py) like build_props_ist.py. Only existing library
material names are used so MaterialLibrary binds every surface: M_Wood_Dark (walnut board), M_Bollard (brass frame and
lamp arms), M_Awning_B (cream raised lettering), M_Lamp_Sodium (two warm picture-lamp bulbs), M_Metal_Dark (brackets).
Convention of the kit box signs: back face on y=0, text face toward -Y (Godot +Z), z from 0 to the height, centred on x.
Writes out/prop_sign_shato.glb (+ _lod1) and out/catalog.json.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit_props"))
import build_props as bp  # noqa: E402

OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")

from mathutils import Vector  # noqa: E402

W, H, D = 6.0, 1.5, 0.16            # board metres
WOOD, BRASS, CREAM, BULB, DARK = "M_Wood_Dark", "M_Bollard", "M_Awning_B", "M_Lamp_Sodium", "M_Metal_Dark"
RES = 3


def text_line(txt, cap_h, cx, base_z, depth, mat, solid=True, tracking=1.0):
    """Cream raised letters: the kit glyph mesh scaled to cap height cap_h, centred on cx, standing off the board by depth."""
    href = bp.glyph("H", res=RES)[3]
    s = cap_h / href
    V, F, w, _h, zmin, _zmax = bp.glyph(txt, depth / s if solid else 0.0, 0.0, res=RES, fill="BOTH")
    g = bp.Geo()
    pts = []
    for x, y, z in V:
        u = cx - w * s / 2.0 + x * s
        v = base_z + y * s
        n = (z - zmin) * s
        pts.append(Vector((u, -D - n, v)))  # text face toward -Y
    if not solid:  # flat caps: make the normal +Z in glyph space (it maps to -Y, toward the viewer)
        nz = sum((Vector(V[f[1]]) - Vector(V[f[0]])).cross(Vector(V[f[2]]) - Vector(V[f[0]])).z for f in F)
        if nz < 0:
            F = [tuple(reversed(f)) for f in F]
    g.add(pts, F, mat, False)
    return g, w * s


def build():
    bp.define_materials()
    board = bp.Geo()
    board.merge(bp.box((W, D, H), (0, -D / 2.0, H / 2.0), WOOD))
    frame = bp.Geo()
    t, p = 0.07, 0.035
    frame.merge(bp.box((W + 0.02, p, t), (0, -D - p / 2.0, t / 2.0), BRASS))
    frame.merge(bp.box((W + 0.02, p, t), (0, -D - p / 2.0, H - t / 2.0), BRASS))
    frame.merge(bp.box((t, p, H), (-W / 2.0 + t / 2.0, -D - p / 2.0, H / 2.0), BRASS))
    frame.merge(bp.box((t, p, H), (W / 2.0 - t / 2.0, -D - p / 2.0, H / 2.0), BRASS))
    # inner thin brass rule under the main word and a pair of small diamonds either side of the sub-line
    rule = bp.Geo()
    rule.merge(bp.box((W * 0.78, 0.02, 0.03), (0, -D - 0.01, 0.58), BRASS))

    main, mw = text_line("SHATO", 0.58, 0.0, 0.76, 0.04, CREAM)
    sub, sw = text_line("STEAK HOUSE", 0.20, 0.0, 0.25, 0.025, CREAM)
    # picture lamps: two brass arms and a small warm bulb above the board
    lamps = bp.Geo()
    bulbs = bp.Geo()
    for sx in (-1.9, 1.9):
        lamps.merge(bp.box((0.05, 0.05, 0.22), (sx, -0.04, H + 0.11), BRASS))
        lamps.merge(bp.box((0.06, 0.34, 0.05), (sx, -0.2, H + 0.22), BRASS))
        b = bp.put(bp.Geo(), bp.sphere(0.06, BULB, seg=8, rings=5), c=(sx, -0.38, H + 0.16))
        bulbs.merge(b)
    brackets = bp.Geo()
    for sx in (-2.4, 0.0, 2.4):
        brackets.merge(bp.box((0.12, 0.10, 0.12), (sx, 0.05, H * 0.5), DARK))

    # LOD1: flat letters (no extrusion), same board and frame without the lamp arms
    flats = []
    for txt, cap, bz in (("SHATO", 0.58, 0.76), ("STEAK HOUSE", 0.20, 0.25)):
        g, _ = text_line(txt, cap, 0.0, bz, 0.0, CREAM, solid=False)
        g.v = [Vector((v.x, -D - 0.002, v.z)) for v in g.v]
        flats.append(g)
    flat_main, flat_sub = flats
    main.lod = flat_main
    sub.lod = flat_sub

    spec = dict(category="sign", mount="wall", budget=None, emissive=True,
                parts=[bp.part("sign_shato_board", board, 0.012), bp.part("sign_shato_frame", frame, 0.004),
                       bp.part("sign_shato_rule", rule), bp.part("sign_shato_main", main),
                       bp.part("sign_shato_sub", sub), bp.part("sign_shato_lamps", lamps),
                       bp.part("sign_shato_bulbs", bulbs), bp.part("sign_shato_brackets", brackets)],
                lights=[], notes="SHATO STEAK HOUSE shopfront sign, 6 x 1.5 m walnut board, brass frame, cream raised letters, two picture lamps. Text face toward Godot +Z.")
    return spec


def main():
    spec = build()
    r = bp.build_prop("sign_shato", spec)
    print("[shato]", r["tris"], r["lod1_tris"], r["size"], r["materials"])
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/kit_signs_owner/build_shato.py", "items": [
            {k: r[k] for k in ("id", "category", "file", "size", "tris", "lod1_tris", "lod1_file", "collider_tris",
                               "materials", "lights", "emissive", "mount", "notes")}]}, f, indent=2)


main()
