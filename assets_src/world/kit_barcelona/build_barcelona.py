"""STREET EMPIRE - Barcelona architecture kit generator (original designs, Barcelona-inspired).

Run (Blender 5.3, deterministic, seed 20261201):
  blender --background --factory-startup --python build_barcelona.py -- build [only_id ...]
Writes out/: GLBs (Eixample blocks a-d, chamfer corners a-b, white Mediterranean houses a-b, seaside villa, 6 props) with
LOD0-2 and a box collider (-colonly), textures/, materials.json, catalog.json, report.json. Reuses the building kit helpers
(build_buildings.py: Builder, Face, window atlas, impostor atlas) and the props kit helpers (build_props.py).
Blender metres, Z up, building front faces -Y, origin = centre of the front facade at the pavement (see NOTES.md for the
chamfer convention). Engine JSON is in Godot coordinates: godot = (bx, bz, -by).
"""
import json
import math
import os
import random
import sys
import time

_argv = sys.argv
sys.argv = ["x", "--", "noop"]            # importing build_buildings must not rebuild that kit
KIT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, KIT)
sys.path.insert(0, os.path.join(KIT, "..", "kit_buildings"))
sys.path.insert(0, os.path.join(KIT, "..", "kit_props"))
sys.path.insert(0, os.path.join(KIT, "..", "..", "..", "assets_src", "pipeline"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import bake_vertex_ao as ao  # noqa: E402
import build_buildings as bb  # noqa: E402
import build_props as bp  # noqa: E402
import barcelona_bld as B1  # noqa: E402
import barcelona_bld2 as B2  # noqa: E402
import barcelona_props as BP  # noqa: E402
import barcelona_tex as tx  # noqa: E402
sys.argv = _argv

OUT = os.path.join(KIT, "out")
TEXD = os.path.join(OUT, "textures")
SEED = 20261201
AO_CELL = {0: 3.5, 1: None}               # baked AO grid cell in m per LOD (LOD0 budget 12 000, LOD1 budget 900)
GEN = "game/assets/world/kits/barcelona/textures/"
CC0 = "game/assets/textures/cc0/"

# ----------------------------------------------------------------------------- materials
# name: (base hex, roughness, metallic, impostor tint, cc0 set or None, uv tile m, generated textures or None)
NEW = {
    "M_Plaster_Sand": ("#CDB48A", 0.85, 0.0, "#9C8460", "beige_wall_001", 2.0, None),
    "M_Plaster_White": ("#EEEAE0", 0.80, 0.0, "#C4C0B4", "beige_wall_001", 2.0, None),
    "M_Plaster_Blush": ("#D8B2A4", 0.85, 0.0, "#A88478", "beige_wall_001", 2.0, None),
    "M_Stone_Eixample": ("#D4BE94", 0.80, 0.0, "#A89470", "sandstone_blocks_08", 2.5, None),
    "M_Stone_Grey": ("#A5A5A0", 0.80, 0.0, "#7E7E7A", "sandstone_blocks_08", 2.5, None),
    "M_Iron_Forged": ("#1B2220", 0.50, 0.6, "#1B2220", None, 1.0, None),
    "M_Iron_Cast": ("#222B27", 0.55, 0.55, "#222B27", None, 1.0, None),
    "M_Iron_BlueGrey": ("#5E7385", 0.50, 0.5, "#5E7385", None, 1.0, None),
    "M_Paint_Shutter_Blue": ("#2C5C8E", 0.60, 0.0, "#2C5C8E", None, 1.0, None),
    "M_Ceramic_Green": ("#3F8573", 0.35, 0.0, "#3F8573", None, 1.0, None),
    "M_Zinc_Roof": ("#70777D", 0.50, 0.4, "#70777D", None, 1.0, None),
    "M_Terracotta": ("#B35E38", 0.80, 0.0, "#B35E38", None, 1.0, None),
    "M_Wood_Slat": ("#7A5233", 0.65, 0.0, "#7A5233", None, 1.0, None),
    "M_Palm_Trunk": ("#6B5A44", 0.90, 0.0, "#6B5A44", None, 1.0, None),
    "M_Palm_Frond": ("#2D5A2B", 0.70, 0.0, "#2D5A2B", None, 1.0, None),
    "M_Palm_Dead": ("#8A6E3A", 0.90, 0.0, "#8A6E3A", None, 1.0, None),
    "M_Soil": ("#3A2D22", 0.95, 0.0, "#3A2D22", None, 1.0, None),
    "M_Trencadis": ("#FFFFFF", 0.35, 0.0, "#3B8F8A", None, 1.0, ("trencadis_basecolor.png",)),
    "M_Panot": ("#FFFFFF", 0.80, 0.0, "#8A8780", None, 0.4,
                ("panot_basecolor.png", "panot_normal.png", "panot_roughness.png")),
}
# existing names reused by this kit (their recipes live in the buildings / istanbul / props materials.json): Blender slot colours only
REUSED = {
    "M_Plaster_Ochre": ("#B9914F", 0.85, 0.0, "#8E6C3A"), "M_Plaster_Cream": ("#E3D7BB", 0.75, 0.0, "#B9AD92"),
    "M_Roof_Tile": ("#B0583A", 0.80, 0.0, "#7A3A22"), "M_Paint_Shutter_Green": ("#2F5B4A", 0.60, 0.0, "#2F5B4A"),
    "M_Wood_Dark": ("#3A2616", 0.70, 0.0, "#3A2616"), "M_Metal_Grey": ("#5C6168", 0.50, 0.5, "#5C6168"),
    "M_Foliage": ("#2D5A2B", 0.80, 0.0, "#2D5A2B"),
}


def register_blender_slots():
    for name, (base, rough, metal, tint, cc, tile, gen) in NEW.items():
        bb.FLAT_SLOTS[name] = dict(base=base if not gen else tint, rough=rough, metal=metal, emit="#000000", estr=0.0, tint=tint, uv="metres")
    for name, (base, rough, metal, tint) in REUSED.items():
        if name not in bb.CC0_SLOTS and name not in bb.FLAT_SLOTS:
            bb.FLAT_SLOTS[name] = dict(base=base, rough=rough, metal=metal, emit="#000000", estr=0.0, tint=tint, uv="metres")


def write_materials(used):
    mats = {}
    for name, (base, rough, metal, tint, cc, tile, gen) in NEW.items():
        if name not in used:
            continue
        rec = dict(base_color=base, roughness=rough, metallic=metal, emission_color="#000000", emission_strength=0.0,
                   uv="metres, tiled every uv_tile_m", tint_for_impostor=tint, licence="project-owned")
        if cc:
            rec["textures"] = dict(basecolor=CC0 + cc + "/basecolor.jpg", normal=CC0 + cc + "/normal.jpg",
                                   roughness=CC0 + cc + "/roughness.jpg")
            rec["uv_tile_m"] = tile
            rec["licence"] = "CC0-1.0"
            rec["source"] = "cc0 set " + cc
        elif gen:
            keys = ["basecolor", "normal", "roughness"][:len(gen)]
            rec["textures"] = {k: GEN + g for k, g in zip(keys, gen)}
            rec["uv_tile_m"] = tile
            rec["source"] = "generated, project-owned (barcelona_tex.py)"
        mats[name] = rec
    doc = {"coords": "godot_y_up", "generator": "build_barcelona.py", "materials": mats,
           "notes": "New names only. Existing M_ names (M_WindowAtlas, M_ShopInterior, M_ShopGlass, M_Plaster_Ochre/Cream, M_Roof_Tile, "
                    "M_Paint_Shutter_Green, M_Wood_Dark, M_Foliage, M_Metal_Grey, ...) come from the other materials.json files."}
    with open(os.path.join(OUT, "materials.json"), "w") as fh:
        json.dump(doc, fh, indent=1)


# ----------------------------------------------------------------------------- specs
def ES(**k):
    base = dict(bw=3.4, ped=[0], tribuna=None, long_balc=False, crown="balustrade", attic=False, frieze=False, rust=0.03)
    base.update(k)
    return base


EIX = [
    dict(v="a", W=20.0, D=16.0, name="Ochre 19th c. block, balustrade, right tribuna, attic",
         S=ES(wall="M_Plaster_Ochre", base="M_Stone_Eixample", trim="M_Plaster_Cream", iron="M_Iron_Forged", frame="M_Paint_Shutter_Green",
              nf=3, attic=True, ped=[0], tribuna="r", portal=2, crown="balustrade"), storeys=6),
    dict(v="b", W=22.0, D=18.0, name="Sand-stone modernista block, wavy parapet, trencadis frieze, long first balcony, left tribuna, attic",
         S=ES(wall="M_Plaster_Sand", base="M_Stone_Eixample", trim="M_Stone_Eixample", iron="M_Iron_Forged", frame="M_Wood_Dark",
              nf=4, attic=True, ped=[0, 2], tribuna="l", portal=3, crown="wavy", frieze=True, long_balc=True, rust=0.05), storeys=7),
    dict(v="c", W=16.0, D=14.0, name="Pale rose plain block, pediment crown, no attic",
         S=ES(wall="M_Plaster_Blush", base="M_Stone_Grey", trim="M_Plaster_Cream", iron="M_Iron_Forged", frame="M_Frame",
              nf=3, attic=False, ped=[0, 1], portal=2, crown="pediment"), storeys=5),
    dict(v="d", W=24.0, D=17.0, name="Grey stone block, balustrade, right tribuna, attic",
         S=ES(wall="M_Stone_Grey", base="M_Stone_Grey", trim="M_Plaster_Cream", iron="M_Iron_Forged", frame="M_Frame",
              nf=4, attic=True, ped=[0, 2], tribuna="r", portal=3, crown="balustrade", rust=0.05), storeys=7),
]
XAM = [
    dict(v="a", Wc=16.0, Lw=8.0, Dw=11.0, name="Cream chamfer corner, ceramic dome, long first balcony",
         S=ES(wall="M_Plaster_Cream", base="M_Stone_Eixample", trim="M_Stone_Eixample", iron="M_Iron_Forged", frame="M_Paint_Shutter_Green",
              nf=3, ped=[0], portal=2, long_balc=True, dome="M_Ceramic_Green", frieze=True), storeys=5),
    dict(v="b", Wc=18.0, Lw=7.5, Dw=12.0, name="Pale rose chamfer corner, central tribuna, zinc dome",
         S=ES(wall="M_Plaster_Blush", base="M_Stone_Grey", trim="M_Plaster_Cream", iron="M_Iron_Forged", frame="M_Wood_Dark",
              nf=4, ped=[0, 2], portal=2, tribuna="c", dome="M_Zinc_Roof"), storeys=6),
]
MED = [
    dict(v="a", W=11.2, D=9.6, name="Whitewashed 3-storey house, blue shutters, arched ground floor, terracotta hip roof",
         S=dict(wall="M_Plaster_White", trim="M_Plaster_White", shut="M_Paint_Shutter_Blue", iron="M_Iron_Forged", gh=3.2, uh=2.9, nfl=3,
                bays=3, ground="arches", door_bay=1, balc_floor=1, balc_bay=1, roof="hip", rise=2.3, dado="M_Stone_Grey",
                sill_pots=True, shut_floors=[1, 2]), storeys=3),
    dict(v="b", W=15.6, D=11.0, name="Whitewashed 2-storey house, arched loggia, green shutters, roof terrace with pergola",
         S=dict(wall="M_Plaster_White", trim="M_Plaster_White", shut="M_Paint_Shutter_Green", iron="M_Iron_Forged", gh=3.7, uh=3.1, nfl=2,
                bays=3, ground="loggia", door_bay=1, balc_floor=1, balc_bay=1, roof="terrace", rise=0, dado=None,
                sill_pots=True, shut_floors=[1]), storeys=2),
]
VILLA = dict(v="a", GW=22.0, HW=14.0, HD=10.5, y0=4.5, GD=16.5,
             name="Seaside indiano villa, 3 storeys, corner tower, columned porch with terrace balustrade, garden wall and gate",
             S=dict(wall="M_Plaster_Cream", base="M_Stone_Eixample", trim="M_Stone_Eixample", iron="M_Iron_Forged", frame="M_Paint_Shutter_Green"),
             storeys=3)


def tag_list(kind):
    return {"eixample": ["barcelona", "eixample", "street_wall", "shops", "balconies", "modernista"],
            "xamfra": ["barcelona", "eixample", "chamfer", "corner", "shops"],
            "med": ["barcelona", "coast", "whitewashed", "mediterranean", "garraf"],
            "villa": ["barcelona", "coast", "villa", "tower", "garden_wall"]}[kind]


# ----------------------------------------------------------------------------- export
def export_building(name, spec_id, variant, kind, lods, spv, wall_mat, cat, rep, imp_dims):
    bb.clear_scene()
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    objs, tri = [], {}
    for lod in (0, 1, 2):
        o = bb.mesh_object("LOD%d" % lod, lods[lod], root)
        objs.append(o)
        tri["LOD%d" % lod] = lods[lod].total_tris()
        if lod in AO_CELL:
            ao.bake_ao([o], cell_m=AO_CELL[lod])
            o.data.calc_loop_triangles()
            tri["LOD%d" % lod] = len(o.data.loop_triangles)
    (x0, x1), (y0, y1), (z0, z1) = bb.bounds(lods[0])
    col = bb.mesh_object(name + "-colonly", bb._box_builder((x0, y0, z0), (x1, y1, z1)), root)
    objs.append(col)
    anchors = []
    for an, p, n in lods[0].anchors:
        e = bpy.data.objects.new(an, None)
        e.location = p
        e.parent = root
        bpy.context.scene.collection.objects.link(e)
        objs.append(e)
        anchors.append(dict(name=an, position=bb.to_godot(p), normal=bb.to_godot(n)))
    ao.export_glb_ao(os.path.join(OUT, name + ".glb"), objs, root, apply=True, tangents=True)
    mats = sorted(set(sum([list(lods[k].parts.keys()) for k in (0, 1, 2)], [])))
    ratio = tri["LOD1"] / max(1, tri["LOD0"])
    cat["buildings"].append(dict(
        id=name, type=spec_id, variant=variant, file=name + ".glb", district="barcelona", tags=tag_list(kind),
        storeys=spv["storeys"], width=round(x1 - x0, 3), depth=round(y1 - y0, 3), height=round(z1 - z0, 3), tris=tri,
        materials=mats, impostor_textures=["textures/impostor_%s_basecolor.png" % name, "textures/impostor_%s_emissive.png" % name],
        anchors=anchors, notes=spv.get("name", ""),
        collider=dict(name=name + "-colonly", type="box", size=[round(x1 - x0, 3), round(z1 - z0, 3), round(y1 - y0, 3)],
                      center=bb.to_godot(Vector((0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * (z0 + z1)))))))
    lw = lods[0]
    rep["buildings"][name] = dict(lod0=tri["LOD0"], lod1=tri["LOD1"], lod2=tri["LOD2"], lod1_ratio=round(ratio, 3),
                                  lod0_in_budget=1000 <= tri["LOD0"] <= 12000, lod1_in_budget=tri["LOD1"] <= 900,
                                  lod2_in_budget=tri["LOD2"] <= 50, windows=lw.win_total,
                                  min_reveal_m=round(lw.reveal_min, 3) if lw.reveal_min < 9 else None,
                                  anchors=len(anchors), size_m=[round(x1 - x0, 2), round(y1 - y0, 2), round(z1 - z0, 2)])
    print("BUILT", name, tri, "size", rep["buildings"][name]["size_m"], flush=True)
    return mats


def write_impostor(name, idx, dims, wall_mat):
    ib, ie = bb.impostor_atlas(random.Random(SEED + idx * 13), dims, dict(wall=wall_mat))
    bb.write_png(os.path.join(TEXD, "impostor_%s_basecolor.png" % name), ib)
    bb.write_png(os.path.join(TEXD, "impostor_%s_emissive.png" % name), ie)


def rect_pts(W, D):
    return [Vector((-W / 2, 0, 0)), Vector((W / 2, 0, 0)), Vector((W / 2, D, 0)), Vector((-W / 2, D, 0))]


def build_buildings(cat, rep, only):
    used = set()
    idx = 0
    t_all = time.time()
    for sp in EIX:
        idx += 1
        name = "bld_bcn_eixample_" + sp["v"]
        if only and name not in only:
            continue
        t0 = time.time()
        nf = sp["S"]["nf"]
        H1 = B1.ZF0 + nf * B1.FH
        l0 = B1.build_eixample(sp, 0, random.Random(SEED + idx))
        l1 = B1.build_eixample(sp, 1, random.Random(SEED + idx))
        W, D = sp["W"], sp["D"]
        boxes = []
        if sp["S"].get("attic"):
            boxes.append(([Vector((-W / 2, 1.9, 0)), Vector((W / 2, 1.9, 0)), Vector((W / 2, D - 0.8, 0)), Vector((-W / 2, D - 0.8, 0))], H1 + 0.45, H1 + 0.45 + 3.1))
        l2 = B1.lod2_hull(rect_pts(W, D), [(p, z0, z1) for (p, z0, z1) in boxes], H1 + 0.45, W, sp["storeys"])
        write_impostor(name, idx, dict(storeys=sp["storeys"], W=W, D=D), sp["S"]["wall"])
        used.update(export_building(name, "bld_bcn_eixample", sp["v"], "eixample", {0: l0, 1: l1, 2: l2}, sp, sp["S"]["wall"], cat, rep, None))
        print("  time %.1fs" % (time.time() - t0), flush=True)
    for sp in XAM:
        idx += 1
        name = "bld_bcn_xamfra_" + sp["v"]
        if only and name not in only:
            continue
        t0 = time.time()
        nf = sp["S"]["nf"]
        H1 = B1.ZF0 + nf * B1.FH
        l0 = B1.build_xamfra(sp, 0, random.Random(SEED + idx))
        l1 = B1.build_xamfra(sp, 1, random.Random(SEED + idx))
        pts = B1.xamfra_pts(sp["Wc"], sp["Lw"], sp["Dw"])
        l2 = B1.lod2_hull(pts, [], H1 + 0.45, sp["Wc"], sp["storeys"])
        Wb = sp["Wc"] + 2 * sp["Lw"] * B1.K2
        Db = sp["Lw"] * B1.K2 + sp["Dw"] * B1.K2
        write_impostor(name, idx, dict(storeys=sp["storeys"], W=Wb, D=Db), sp["S"]["wall"])
        used.update(export_building(name, "bld_bcn_xamfra", sp["v"], "xamfra", {0: l0, 1: l1, 2: l2}, sp, sp["S"]["wall"], cat, rep, None))
        print("  time %.1fs" % (time.time() - t0), flush=True)
    for sp in MED:
        idx += 1
        name = "bld_bcn_med_white_" + sp["v"]
        if only and name not in only:
            continue
        t0 = time.time()
        S = sp["S"]
        H = S["gh"] + (S["nfl"] - 1) * S["uh"]
        l0 = B2.build_med(sp, 0, random.Random(SEED + idx))
        l1 = B2.build_med(sp, 1, random.Random(SEED + idx))
        extra = []
        if S["roof"] == "hip":
            extra.append((rect_pts(sp["W"] - 3.0, sp["D"] - 3.0) if False else [Vector((-sp["W"] / 2 + 1.6, 1.6, 0)), Vector((sp["W"] / 2 - 1.6, 1.6, 0)), Vector((sp["W"] / 2 - 1.6, sp["D"] - 1.6, 0)), Vector((-sp["W"] / 2 + 1.6, sp["D"] - 1.6, 0))], H, H + S["rise"] * 0.7))
        l2 = B1.lod2_hull(rect_pts(sp["W"], sp["D"]), extra, H, sp["W"], sp["storeys"])
        write_impostor(name, idx, dict(storeys=sp["storeys"] * 2 if False else sp["storeys"], W=sp["W"], D=sp["D"]), S["wall"])
        used.update(export_building(name, "bld_bcn_med_white", sp["v"], "med", {0: l0, 1: l1, 2: l2}, sp, S["wall"], cat, rep, None))
        print("  time %.1fs" % (time.time() - t0), flush=True)
    sp = VILLA
    idx += 1
    name = "bld_bcn_villa_a"
    if not only or name in only:
        t0 = time.time()
        l0 = B2.build_villa(sp, 0, random.Random(SEED + idx))
        l1 = B2.build_villa(sp, 1, random.Random(SEED + idx))
        H = 4.0 + 3.7 + 3.4
        house = [Vector((-sp["HW"] / 2, sp["y0"], 0)), Vector((sp["HW"] / 2, sp["y0"], 0)), Vector((sp["HW"] / 2, sp["y0"] + sp["HD"], 0)), Vector((-sp["HW"] / 2, sp["y0"] + sp["HD"], 0))]
        x0 = -sp["HW"] / 2
        tower = [Vector((x0 - 0.5, sp["y0"] - 0.9, 0)), Vector((x0 + 3.8, sp["y0"] - 0.9, 0)), Vector((x0 + 3.8, sp["y0"] + 3.8, 0)), Vector((x0 - 0.5, sp["y0"] + 3.8, 0))]
        l2 = B1.lod2_hull(house, [(tower, 0.0, H + 5.4)], H + 0.5, sp["HW"], 3)
        write_impostor(name, idx, dict(storeys=3, W=sp["GW"], D=sp["GD"]), sp["S"]["wall"])
        used.update(export_building(name, "bld_bcn_villa", "a", "villa", {0: l0, 1: l1, 2: l2}, sp, sp["S"]["wall"], cat, rep, None))
        print("  time %.1fs" % (time.time() - t0), flush=True)
    print("buildings total %.1fs" % (time.time() - t_all), flush=True)
    return used


# ----------------------------------------------------------------------------- props
def build_props(cat, rep, only):
    bp.OUT = OUT
    for m in list(bpy.data.materials):          # the buildings pass made its own slots with the same names
        bpy.data.materials.remove(m)
    bp._bmat.clear()
    BP.define_materials()
    reg = {"palm": BP.p_palm, "bcn_bench": BP.p_bench, "bcn_bollard": BP.p_bollard, "bcn_planter": BP.p_planter,
           "stone_retaining_wall_segment": BP.p_wall, "sea_railing_segment": BP.p_sea_railing}
    used = set()
    for pid, fn in reg.items():
        if only and pid not in only:
            continue
        r = bp.build_prop(pid, fn())
        used.update(r["materials"])
        cat["items"].append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                             "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                             "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                             "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
        rep["props"][r["id"]] = dict(tris=r["tris"], lod1=r["lod1_tris"], size=r["size"], budget=r["budget"],
                                     in_budget=(r["budget"] is None or r["budget"][0] <= r["tris"] <= r["budget"][1]))
        print("PROP", r["id"], r["tris"], r["lod1_tris"], r["size"], flush=True)
    return used


def write_textures():
    os.makedirs(TEXD, exist_ok=True)
    b, n, r = tx.gen_panot()
    bb.write_png(os.path.join(TEXD, "panot_basecolor.png"), b)
    bb.write_png(os.path.join(TEXD, "panot_normal.png"), n)
    bb.write_png(os.path.join(TEXD, "panot_roughness.png"), r)
    bb.write_png(os.path.join(TEXD, "trencadis_basecolor.png"), tx.gen_mosaic())


def main(only):
    os.makedirs(OUT, exist_ok=True)
    register_blender_slots()
    write_textures()
    cat = {"coords": "godot_y_up", "generator": "build_barcelona.py", "seed": SEED, "kit": "barcelona",
           "source": "assets_src/world/kit_barcelona/build_barcelona.py", "materials_file": "materials.json",
           "buildings": [], "items": []}
    rep = {"buildings": {}, "props": {}}
    used = build_buildings(cat, rep, only)
    used |= build_props(cat, rep, only)
    if not only:
        write_materials(used)
    rep["summary"] = dict(
        buildings=len(cat["buildings"]), items=len(cat["items"]),
        all_lod0_in_budget=all(v["lod0_in_budget"] for v in rep["buildings"].values()),
        all_lod1_in_budget=all(v["lod1_in_budget"] for v in rep["buildings"].values()),
        all_lod2_in_budget=all(v["lod2_in_budget"] for v in rep["buildings"].values()),
        all_props_in_budget=all(v["in_budget"] for v in rep["props"].values()))
    suffix = "" if not only else "_partial"
    with open(os.path.join(OUT, "catalog%s.json" % suffix), "w") as fh:
        json.dump(cat, fh, indent=1)
    with open(os.path.join(OUT, "report%s.json" % suffix), "w") as fh:
        json.dump(rep, fh, indent=1)
    print("SUMMARY", json.dumps(rep["summary"]), flush=True)


if "--" in _argv and _argv[_argv.index("--") + 1:][:1] == ["build"]:
    main(set(_argv[_argv.index("--") + 2:]))
