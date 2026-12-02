"""Barcelona street-name plaques (Carrer de ... in Catalan, invented names): a cream plate with a thin moulding, textured
(1024 x 512, build_plaques_tex.py), ~24 tris, no LOD1 needed. Same kit generator as the shop signs (kit_props/build_props.py).
Run: python3 build_plaques_tex.py   then   blender --background --factory-startup --python build_plaques_bcn.py
Writes plaques_out/prop_sign_bcn_plaque_<id>.glb, plaques_out/catalog.json (kit item format) and plaques_out/materials.json
(the M_BcnPlaque_<id> recipes). Ship with ship_plaques_bcn.py.
Conventions: prop faces -Y (Godot +Z), origin = bottom centre of the plate on the wall plane (y = 0), the plate stands off the wall."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit_props"))
sys.path.insert(0, HERE)
import build_props as bp  # noqa: E402
import plaques_bcn_spec as spec  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = os.path.join(HERE, "plaques_out")
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")
W, H, T = spec.PLAQUE_W, spec.PLAQUE_H, spec.SLAB_T
FT, FP = spec.FRAME_T, spec.FRAME_PAD
MARGIN_UV = (0.012, 0.5)   # a plain cream texel inside the 24 px outer margin: sides and moulding sample it


def plate_front(mat):
    g = bp.Geo()
    y = -(FT + T)
    p = [(-W / 2, y, 0.0), (W / 2, y, 0.0), (W / 2, y, H), (-W / 2, y, H)]
    g.add(p, [(0, 1, 2, 3)], mat)
    return g


def body(mat):
    """Moulding (full box) and the plate sides/top/bottom/back; the plate front is a separate part with the texture UVs."""
    g = bp.box((W + 2 * FP, FT, H + 2 * FP), (0, -FT / 2, H / 2), mat)
    y0, y1 = -FT, -(FT + T)
    v = [(-W / 2, y0, 0.0), (W / 2, y0, 0.0), (W / 2, y0, H), (-W / 2, y0, H),
         (-W / 2, y1, 0.0), (W / 2, y1, 0.0), (W / 2, y1, H), (-W / 2, y1, H)]
    f = [(0, 3, 2, 1), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]   # no front face (index 4..7 is the front ring)
    g.add(v, f, mat)
    return g


def front_uv(co):
    return ((co.x + W / 2) / W, co.z / H)


def side_uv(co):
    return MARGIN_UV


def main():
    bp.define_materials()
    items, mats = [], {}
    for pid, l1, l2, style in spec.PLAQUES:
        mname = spec.material_name(pid)
        tex = "textures/plaque_%s.png" % pid
        bp.mdef(mname, (1.0, 1.0, 1.0), 0.55, 0.0, None, 0.0, tex=tex, tiling=1.0)
        sid = spec.asset_id(pid)
        sp = dict(category="sign", mount="wall", budget=(10, 100), emissive=False,
                  parts=[bp.part(sid + "_plate", plate_front(mname), 0.0, front_uv),
                         bp.part(sid + "_body", body(mname), 0.0, side_uv)],
                  lights=[], notes='Street-name plaque "%s %s" (invented Catalan name), cream enamel, 0.8 x 0.4 m, mounted flat on a facade at ~3.5 m' % (l1, l2))
        r = bp.build_prop(sid, sp)
        print("[plaques]", sid, r["tris"], r["size"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                      "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                      "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                      "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
        mats[mname] = {"base_color": "#FFFFFF", "roughness": 0.55, "metallic": 0.0, "emission_color": "#000000",
                       "emission_strength": 0.0, "uv": "0..1 over the plate (street-name plaque)",
                       "tint_for_impostor": "#E9E2D0", "licence": "project-owned",
                       "texture": "../barcelona/textures/plaque_%s.png" % pid,
                       "source": "generated, project-owned (build_plaques_tex.py)"}
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/kit_barcelona/build_plaques_bcn.py", "items": items}, f, indent=2)
    with open(os.path.join(OUT, "materials.json"), "w", encoding="utf-8") as f:
        json.dump({"materials": mats}, f, indent=2)
    print("[plaques] done", len(items))


main()
