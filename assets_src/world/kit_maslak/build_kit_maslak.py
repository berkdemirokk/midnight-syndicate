"""MASLAK street-level kit (Blender 5.3, deterministic). Companion of kit_props and kit_street.

Run: Blender 5.3 blender.exe --background --factory-startup --python build_kit_maslak.py (folder of Blender 5.3 under Program Files)
Pieces (metres, Z up, front faces -Y in Blender = +Z in Godot, wall props: origin on the wall face, body stands off toward -Y):
  maslak_shopfront_bay   6.0 m podium retail bay: stone pilasters, granite plinth, two lit shop windows, fascia and canopy
  maslak_lobby_bay       8.0 m tower lobby: recessed glass lobby with a cool lit interior, stone frame, canopy
  maslak_planter         2.4 m concrete planter with stone cap (the tree is the existing tree_street kit)
Textures are the repo's CC0 sets (game/assets/textures/cc0), read by absolute path. Writes out/<id>.glb (+ _lod1),
out/catalog.json, out/report.json. tools/ship_world.py-style copy to game/assets/world/maslak_kit/ is done by hand (see docs).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit_props"))
import build_props as bp  # noqa: E402
from build_props import Geo, box, part  # noqa: E402

OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")
bp.LOD1_MIN_TRIS = 300
CC0 = os.path.abspath(os.path.join(HERE, "..", "..", "..", "game", "assets", "textures", "cc0"))
NEW_MATS = ("M_MStone", "M_MGranite", "M_MLobby_Light", "M_MCanopy_Light", "M_MSoil", "M_MPlanter_Cap",
            "M_MFrame", "M_Window_Warm", "M_Window_Cool", "M_Window_Dark")


def define_new_materials():
    bp.mdef("M_MStone", (0.5, 0.5, 0.5), 0.78, 0.0, tex=os.path.join(CC0, "concrete_tile_facade", "basecolor.jpg"), tiling=4.0)
    bp.mdef("M_MGranite", (0.3, 0.3, 0.3), 0.55, 0.0, tex=os.path.join(CC0, "brushed_concrete_03", "basecolor.jpg"), tiling=2.0)
    bp.mdef("M_MPlanter_Cap", (0.5, 0.5, 0.5), 0.7, 0.0, tex=os.path.join(CC0, "concrete_pavers_02", "basecolor.jpg"), tiling=2.0)
    # Day: dark tinted glass with a low sheen (reads as glass, not as a cream panel). Night: emission kept
    # below 1.2 so the bloom does not blow the windows out; warm, cool and dark bays alternate per pair.
    bp.mdef("M_MFrame", (0.16, 0.17, 0.18), 0.4, 0.0)  # dielectric grey frame: metal 0.7 rendered black at day without a reflection source
    bp.mdef("M_MLobby_Light", (0.06, 0.1, 0.12), 0.1, 0.0, (0.75, 0.9, 1.0), 0.9)
    bp.mdef("M_MCanopy_Light", (0.2, 0.22, 0.24), 0.3, 0.0, (0.85, 0.95, 1.0), 1.2)
    bp.mdef("M_MSoil", (0.07, 0.05, 0.035), 1.0, 0.0)
    bp.mdef("M_Window_Warm", (0.07, 0.055, 0.045), 0.12, 0.0, (1.0, 0.62, 0.3), 1.1)  # lit shop window, warm
    bp.mdef("M_Window_Cool", (0.05, 0.07, 0.08), 0.12, 0.0, (0.6, 0.82, 1.0), 0.9)  # lit shop window, cool
    bp.mdef("M_Window_Dark", (0.025, 0.03, 0.035), 0.08, 0.0)  # unlit bay: dark glass, reflects the street


def shopfront_bay(variant="a"):
    """6 m bay: origin on the wall face (Y=0), body toward -Y. Variant a: warm + dark bays; b: dark + cool bays."""
    st = Geo()
    for x in (-2.78, 2.78):
        st.merge(box((0.44, 0.5, 5.2), (x, -0.25, 2.6), "M_MStone"))           # pilasters
    st.merge(box((6.0, 0.3, 0.45), (0, -0.15, 4.6), "M_MStone"))               # fascia band, 0.3 m proud (keeps the layout sign in view)
    plinth = box((6.0, 0.6, 0.6), (0, -0.3, 0.3), "M_MGranite")
    frames = Geo()
    for x in (-2.78, -0.02, 2.78):
        frames.merge(box((0.07, 0.06, 2.95), (x, -0.03, 2.3), "M_MFrame"))     # mullions
    frames.merge(box((5.5, 0.06, 0.07), (0, -0.03, 3.78), "M_MFrame"))
    mat_a, mat_b = ("M_Window_Warm", "M_Window_Dark") if variant == "a" else ("M_Window_Dark", "M_Window_Cool")
    shop_a = box((2.2, 0.03, 2.95), (-1.4, -0.015, 2.3), mat_a)
    shop_b = box((2.2, 0.03, 2.95), (1.4, -0.015, 2.3), mat_b)
    canopy = box((6.0, 0.6, 0.12), (0, -0.3, 4.25), "M_MGranite")
    canopy_glow = box((5.6, 0.5, 0.03), (0, -0.3, 4.18), "M_MCanopy_Light")
    return dict(category="podium", mount="wall", budget=(300, 2000), emissive=True,
                parts=[part("shop_stone", st, 0.01), part("shop_plinth", plinth, 0.01), part("shop_frames", frames),
                       part("shop_window_a", shop_a), part("shop_window_b", shop_b),
                       part("shop_canopy", canopy, 0.01), part("shop_canopy_glow", canopy_glow)],
                lights=[], notes="Podium shopfront bay variant %s: warm/dark or dark/cool windows" % variant)


def lobby_bay():
    """8 m tower lobby, recessed glass with a cool interior, stone frame and a canopy."""
    st = Geo()
    for x in (-3.9, 3.9):
        st.merge(box((0.5, 0.9, 6.0), (x, -0.45, 3.0), "M_MStone"))            # frame piers, 0.9 m deep (recess)
    st.merge(box((8.3, 0.9, 0.55), (0, -0.45, 6.2), "M_MStone"))               # head
    plinth = box((8.0, 0.9, 0.35), (0, -0.45, 0.18), "M_MGranite")
    glass = box((6.9, 0.04, 4.9), (0, -0.82, 2.7), "M_MLobby_Light")          # interior glow behind the glass
    door = box((2.2, 0.06, 2.6), (0, -0.86, 1.6), "M_Glass")
    mullions = Geo()
    for x in (-2.2, 2.2):
        mullions.merge(box((0.08, 0.08, 4.9), (x, -0.84, 2.7), "M_MFrame"))
    canopy = box((8.3, 2.0, 0.16), (0, -1.2, 5.85), "M_MGranite")
    canopy_glow = box((8.0, 1.8, 0.03), (0, -1.2, 5.76), "M_MCanopy_Light")
    return dict(category="podium", mount="wall", budget=(300, 2000), emissive=True,
                parts=[part("lobby_stone", st, 0.01), part("lobby_plinth", plinth, 0.01), part("lobby_glass", glass),
                       part("lobby_door", door), part("lobby_mullions", mullions),
                       part("lobby_canopy", canopy, 0.01), part("lobby_canopy_glow", canopy_glow)],
                lights=[], notes="Tower lobby: recessed glass with cool interior light, canopy with underlight")


def planter():
    """2.4 m planter: concrete box, stone cap, soil top. The tree is placed at runtime from tree_street."""
    body = box((2.4, 1.2, 0.62), (0, -0.6, 0.31), "M_MStone")
    cap = box((2.5, 1.3, 0.1), (0, -0.65, 0.67), "M_MPlanter_Cap")
    soil = box((2.25, 1.05, 0.04), (0, -0.6, 0.66), "M_MSoil")
    return dict(category="furniture", mount="ground", budget=(60, 800), emissive=False,
                parts=[part("planter_body", body, 0.01), part("planter_cap", cap, 0.01), part("planter_soil", soil)],
                lights=[], notes="Concrete tree planter with stone cap")


def registry():
    return {"maslak_shopfront_bay": shopfront_bay("a"), "maslak_shopfront_bay_b": shopfront_bay("b"),
            "maslak_lobby_bay": lobby_bay(), "maslak_planter": planter()}


def main():
    bp.define_materials()
    define_new_materials()
    records = []
    for pid, sp in registry().items():
        rec = bp.build_prop(pid, sp)
        records.append(rec)
        print("[maslak] %-22s tris=%5d lod1=%s size=%s mats=%s" % (pid, rec["tris"], rec["lod1_tris"], rec["size"], rec["materials"]))
    mats_out = {}
    for name in sorted({m for r in records for m in r["materials"]}):
        if name not in NEW_MATS:
            continue
        s = bp.MATS[name]
        mats_out[name] = {"base_color": [round(c, 3) for c in s["base"]], "roughness": s["roughness"], "metallic": s["metallic"],
                          "emission_color": [round(c, 3) for c in s["emission"]] if s["emission"] else None,
                          "emission_strength": s["emission_strength"], "texture": s["texture"], "uv_tiling_m": s["uv_tiling_m"]}
    with open(os.path.join(OUT, "materials.json"), "w", encoding="utf-8") as f:
        json.dump({"materials": mats_out}, f, indent=2)
    catalog = {"coords": "godot_y_up", "source": "assets_src/world/kit_maslak/build_kit_maslak.py", "items": []}
    for r in records:
        catalog["items"].append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                                 "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                                 "materials": r["materials"], "emissive": r["emissive"], "notes": r["notes"]})
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump(catalog, f, indent=2)
    print("[maslak] done: %d pieces" % len(records))


if __name__ == "__main__":
    main()
