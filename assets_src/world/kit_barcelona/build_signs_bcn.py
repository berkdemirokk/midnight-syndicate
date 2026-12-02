"""Barcelona shop and hotel signs: original Catalan names, all invented (no real shop, hotel or brand), ASCII text
because Blender's built-in font has no c-cedilla or accents. Same kit generator and materials as the Istanbul signs
(assets_src/world/tracks/istanbul_bogaz/build_props_bogaz.py). Mostly warm white and amber letters, so the streets
read as lit shopfronts and not as a neon strip.

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_signs_bcn.py
Writes signs_out/prop_<id>.glb (+ _lod1) and signs_out/catalog.json (kit item format); ship with ship_barcelona.py.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "kit_props"))
import build_props as bp  # noqa: E402

OUT = os.path.join(HERE, "signs_out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")

CY, AM, RD, WH = "M_Neon_Cyan", "M_Neon_Amber", "M_Neon_Red", "M_Neon_White"

SIGNS = [
    # Eixample / Montjuic shopfronts
    ("sign_bcn_forn_8m", "box8", [("FORN DEL BARRI", WH)]),
    ("sign_bcn_llibreria_8m", "box8", [("LLIBRERIA NOVA", AM)]),
    ("sign_bcn_cafe_8m", "box8", [("CAFE MODERNISTA", AM)]),
    ("sign_bcn_farmacia_4m", "box4", [("FARMACIA", WH)]),
    ("sign_bcn_celler_4m", "box4", [("CELLER VELL", AM)]),
    ("sign_bcn_tapes_4m", "box4", [("TAPES I VINS", RD)]),
    ("sign_bcn_merceria_4m", "box4", [("MERCERIA", WH)]),
    # coast (Garraf, Sitges)
    ("sign_bcn_peix_8m", "box8", [("PEIX FRESC", WH)]),
    ("sign_bcn_xiringuito_8m", "box8", [("XIRINGUITO", AM)]),
    ("sign_bcn_gelats_4m", "box4", [("GELATS", CY)]),
    # Sitges seafront hotels (fixed on chosen blocks)
    ("sign_bcn_hotel_ona_8m", "box8", [("HOTEL ONA BLAVA", WH)]),
    ("sign_bcn_hotel_salnitre_8m", "box8", [("GRAN HOTEL SALNITRE", AM)]),
    ("sign_bcn_hotel_vela_8m", "box8", [("HOTEL VELA LLATINA", WH)]),
    # blades
    ("sign_bcn_blade_forn", "blade", [("FORN", AM), ("PA", WH)]),
    ("sign_bcn_blade_bar", "blade", [("BAR", RD), ("TAPES", AM)]),
    ("sign_bcn_blade_hotel", "blade", [("HOTEL", WH), ("MAR", CY)]),
]


def main():
    bp.define_materials()
    items = []
    for sid, kind, lines in SIGNS:
        if kind == "blade":
            spec = bp.blade_sign(sid, lines)
        else:
            spec = bp.box_sign(sid, lines, 4.0 if kind == "box4" else 8.0)
        r = bp.build_prop(sid, spec)
        print("[bcn_signs]", sid, r["tris"], r["lod1_tris"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                      "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                      "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                      "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/kit_barcelona/build_signs_bcn.py",
                   "items": items}, f, indent=2)
    print("[bcn_signs] done", len(items))


main()
