"""Istanbul Maslak dressing props: green gantry signs (our own text), emissive tower edge strips and floor bands,
viaduct underside and railing lights, jersey reflectors, lobby cove strips, banner poles and planters.

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_props_maslak.py
Reuses the kit generator (assets_src/world/kit_props/build_props.py) as a module: same GLB export and neon text helper.
Writes props_maslak_out/<id>.glb (+ _lod1 when large) and props_maslak_out/catalog.json.
Placement (tower edges, floor bands, viaduct lights, planters) is done at runtime by world/istanbul_maslak/maslak_dress.gd
from the layout and centreline JSON; these GLBs only hold the shapes and the emissive materials.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "..", "kit_props")
sys.path.insert(0, KIT)
import build_props as bp  # noqa: E402  (module level only defines; main() is guarded)

OUT = os.path.join(HERE, "props_maslak_out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")


def define_maslak_materials():
    # Second capture (lead review 2026-12-07): no white emission. Steel and panels are dark painted, emission <= 0.6,
    # warm tints only, strips and bands thin (<= 0.12 m). Overrides here affect only this prop build.
    bp.mdef("M_Metal_Grey", (0.15, 0.15, 0.16), 0.45, 0.4)
    bp.mdef("M_Neon_White", (0.15, 0.15, 0.15), 0.4, 0.0)  # gantry lettering: painted, not lit
    bp.mdef("M_Gantry_Green", (0.03, 0.14, 0.09), 0.5, 0.1)
    bp.mdef("M_Banner_Navy", (0.05, 0.07, 0.16), 0.7)
    bp.mdef("M_Banner_White", (0.9, 0.9, 0.88), 0.6)
    bp.mdef("M_Edge_Red", (0.30, 0.03, 0.02), 0.3, 0.0, (1.0, 0.22, 0.10), 0.6)
    bp.mdef("M_Edge_White", (0.45, 0.34, 0.22), 0.3, 0.0, (1.0, 0.62, 0.30), 0.6)
    bp.mdef("M_Floor_Band", (0.35, 0.28, 0.20), 0.3, 0.0, (1.0, 0.72, 0.42), 0.5)
    bp.mdef("M_Cove_Warm", (0.35, 0.22, 0.10), 0.4, 0.0, (1.0, 0.66, 0.32), 0.6)
    bp.mdef("M_Reflector_Amber", (0.35, 0.16, 0.03), 0.3, 0.0, (1.0, 0.50, 0.12), 0.6)
    bp.mdef("M_Underside_Light", (0.35, 0.28, 0.18), 0.3, 0.0, (1.0, 0.70, 0.40), 0.6)
    bp.mdef("M_Rail_Light", (0.35, 0.30, 0.22), 0.3, 0.0, (1.0, 0.72, 0.45), 0.6)


def p_gantry():
    """Overhead direction gantry, 21 m span: two steel posts, a beam and two green panels with white text.
    Panel faces -Y (Godot +Z): the placed prop turns its face to the traffic coming from behind."""
    posts = bp.Geo()
    for x in (-10.0, 10.0):
        posts.merge(bp.box((0.6, 0.6, 7.2), (x, 0.0, 3.6), "M_Metal_Grey"))
    beam = bp.box((21.0, 0.9, 0.7), (0.0, 0.0, 7.0), "M_Metal_Grey")
    parts = [bp.part("gantry_posts", posts, 0.02), bp.part("gantry_beam", beam, 0.02)]
    lines_for = {-4.8: [("MASLAK", "M_Neon_White"), ("SARIYER", "M_Neon_White")],
                 4.8: [("LEVENT", "M_Neon_White"), ("ETILER", "M_Neon_White")]}
    for k, (cx, lines) in enumerate(sorted(lines_for.items())):
        w, h, d, cz = 4.6, 2.3, 0.12, 5.6
        panel = bp.box((w, d, h), (cx, -0.3, cz), "M_Gantry_Green")
        m = 0.16
        txt = bp.neon_lines(lines, w - 2 * m, h - 2 * m, 0.03,
                            (cx - w / 2 + m, -0.3 - d / 2 - 0.012, cz - h / 2 + m), (1, 0, 0), (0, 0, 1), (0, -1, 0))
        parts.append(bp.part("gantry_panel_%d" % k, panel, 0.01))
        parts.append(bp.part("gantry_text_%d" % k, txt))
    return dict(category="sign", mount="overhead", budget=(400, 6000), emissive=True, parts=parts, lights=[],
                notes="Green overhead direction gantry, 21 m span, own Turkish place names, white neon text")


def p_edge(name, mat):
    """Vertical tower edge strip, 1 m tall (Godot scales it to the tower height)."""
    return dict(category="sign", mount="wall", budget=(50, 400), emissive=True,
                parts=[bp.part(name, bp.box((0.12, 0.12, 1.0), (0, 0, 0.5), mat))], lights=[],
                notes="Tower edge light strip, 1 m unit height")


def p_unit_bar(name, mat, size, notes):
    """Unit-length bar along +X, centred on its origin: Godot scales X to the run length."""
    return dict(category="sign", mount="wall", budget=(20, 200), emissive=True,
                parts=[bp.part(name, bp.box(size, (0, 0, 0), mat))], lights=[], notes=notes)


def p_jersey_reflector():
    return dict(category="furniture", mount="ground", budget=(20, 200), emissive=True,
                parts=[bp.part("reflector_bar", bp.box((1.6, 0.06, 0.05), (0, 0, 0.82), "M_Reflector_Amber"))],
                lights=[], notes="Reflector light on the top of a jersey barrier, 1.6 m bar")


def p_banner():
    """Banner pole 7 m with a navy cloth banner and a white emblem bar on a short arm."""
    pole = bp.cyl(0.05, 7.0, "M_Metal_Grey", sides=8)
    arm = bp.box((1.0, 0.05, 0.05), (0.5, 0.0, 6.7), "M_Metal_Grey")
    cloth = bp.box((0.9, 0.03, 2.2), (0.5, -0.05, 5.5), "M_Banner_Navy")
    emblem = bp.box((0.12, 0.035, 1.0), (0.5, -0.07, 5.6), "M_Banner_White")
    return dict(category="sign", mount="ground", budget=(60, 600), emissive=False,
                parts=[bp.part("banner_pole", pole), bp.part("banner_arm", arm),
                       bp.part("banner_cloth", cloth), bp.part("banner_emblem", emblem)],
                lights=[], notes="Banner pole, 7 m, navy cloth with white emblem bar")


def p_planter():
    """Square concrete planter 1.8 m with a soil top. A young tree from the kit trees goes on top at runtime."""
    box = bp.box((1.8, 1.8, 0.6), (0, 0, 0.3), "M_Concrete")
    soil = bp.box((1.66, 1.66, 0.05), (0, 0, 0.58), "M_Wood_Dark")
    return dict(category="furniture", mount="ground", budget=(60, 600), emissive=False,
                parts=[bp.part("planter_box", box, 0.02), bp.part("planter_soil", soil)], lights=[],
                notes="Square concrete tree planter, 1.8 m")


def p_young_tree():
    """Young street tree for a planter: straight trunk and a two-lump canopy, 4.5 m, origin at the soil line."""
    trunk = bp.cyl(0.07, 2.2, "M_Wood_Dark", sides=7)
    canopy = bp.Geo()
    bp.put(canopy, bp.sphere(1.15, "M_Foliage", seg=10, rings=6), c=(0.0, 0.0, 3.4))
    bp.put(canopy, bp.sphere(0.8, "M_Foliage", seg=10, rings=6), c=(0.35, 0.2, 2.7))
    return dict(category="furniture", mount="ground", budget=(60, 800), emissive=False,
                parts=[bp.part("tree_trunk", trunk), bp.part("tree_canopy", canopy)], lights=[],
                notes="Young street tree, 4.5 m, for the planters")


def main():
    bp.define_materials()
    define_maslak_materials()
    reg = {
        "maslak_gantry": p_gantry(),
        "maslak_edge_red": p_edge("maslak_edge_red", "M_Edge_Red"),
        "maslak_edge_white": p_edge("maslak_edge_white", "M_Edge_White"),
        "maslak_floor_band": p_unit_bar("maslak_floor_band", "M_Floor_Band", (1.0, 0.10, 0.12),
                                        "Lit floor band on a glass tower, 1 m unit length"),
        "maslak_cove": p_unit_bar("maslak_cove", "M_Cove_Warm", (1.0, 0.12, 0.10),
                                  "Warm cove strip under a lobby canopy, 1 m unit length"),
        "maslak_underside": p_unit_bar("maslak_underside", "M_Underside_Light", (1.0, 0.12, 0.10),
                                       "Viaduct underside line, 1 m unit length"),
        "maslak_rail_light": p_unit_bar("maslak_rail_light", "M_Rail_Light", (0.08, 0.08, 0.12),
                                        "Viaduct railing light, small cap"),
        "maslak_jersey_reflector": p_jersey_reflector(),
        "maslak_banner": p_banner(),
        "maslak_planter": p_planter(),
        "maslak_young_tree": p_young_tree(),
    }
    items = []
    for pid, spec in reg.items():
        r = bp.build_prop(pid, spec)
        print("[maslak]", pid, r["tris"], r["lod1_tris"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                      "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                      "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                      "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/tracks/istanbul_maslak/build_props_maslak.py",
                   "items": items}, f, indent=2)
    print("[maslak] done", len(items))


main()
