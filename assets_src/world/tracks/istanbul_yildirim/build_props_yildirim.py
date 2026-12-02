"""Istanbul Bogaz per-track props: original Turkish neon signs (invented names, ASCII text because Blender's
built-in font has no dotless i / s-cedilla). Same kit generator and materials as the Maslak props.

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_props_bogaz.py
Writes props_out/prop_<id>.glb (+ _lod1) and props_out/catalog.json (kit item format).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "..", "kit_props")
sys.path.insert(0, KIT)
import build_props as bp  # noqa: E402

OUT = os.path.join(HERE, "props_out")
os.makedirs(OUT, exist_ok=True)
bp.OUT = OUT
bp.TEXD = os.path.join(OUT, "textures")

# Sign LODs (fix stage 2, 2026-12-01). The LOD1 used to be one lit bar per text line; prop LODs switch per 45 m cell with a
# dithered cross-fade, so near signs showed the bar and the letters at once and read struck through. Now:
# - LOD1 text is the kit's flat glyphs (the tube letters' own outlines, flat on the face), so in the cross-fade band the
#   two LODs draw the same letters, never a bar across them;
# - the board ("_keep") is one plain box drawn from 0 m to the end of the sign range (CityBuilder keeps a "_keep" mesh in
#   one band and the LOD1 file has none), so it never dithers away and the letters on the far face never show through it;
# - blade brackets are arms along the top and bottom edges of the board, outside the text area: they used to float
#   0.1 m behind the board, right across the copy of the text that CityBuilder prints on the back face.
bp.LOD1_MIN_TRIS = 300      # every sign gets a LOD1 file (the 4 m boards are under the kit's 800)


def _board_keep(spec, body_suffix):
    for part in spec["parts"]:
        if part["name"].endswith(body_suffix):
            part["name"] += "_keep"
            part["bevel"] = 0.0          # 12 triangles: it is drawn over the whole sign range now
            part["geo"].lod = bp.Geo()   # nothing in the LOD1 file
        elif part["name"].endswith("_plate"):
            part["geo"].lod = bp.Geo()
    return spec


def blade_sign(pid, lines, wp=1.4, hh=2.6, thick=0.12):
    spec = _blade_sign(pid, lines, wp, hh, thick)
    arms = bp.Geo()
    for z in (-hh / 2 - 0.03, hh / 2 + 0.03):   # just above and below the board, full reach from the wall plate
        arms.merge(bp.box((0.04, wp + 0.02, 0.04), (0, -wp / 2.0 + 0.01, z), "M_Metal_Dark"))
    arms.lod = bp.Geo()
    for part in spec["parts"]:
        if part["name"].endswith("_brackets"):
            part["geo"] = arms
    return _board_keep(spec, "_blade")


_blade_sign, _box_sign = bp.blade_sign, bp.box_sign
bp.blade_sign = blade_sign
bp.box_sign = lambda *a, **k: _board_keep(_box_sign(*a, **k), "_box")

CY, MG, AM, RD, WH = "M_Neon_Cyan", "M_Neon_Magenta", "M_Neon_Amber", "M_Neon_Red", "M_Neon_White"

SIGNS = [
    ("sign_box_firin_kara_simit_8m", "box8", [("FIRIN KARA SIMIT", AM)]),
    ("sign_box_cumba_cay_ocagi_8m", "box8", [("CUMBA CAY OCAGI", WH)]),
    ("sign_box_kir_kahvesi_yildiz_8m", "box8", [("KIR KAHVESI YILDIZ", AM)]),
    ("sign_box_tamirci_yilmaz_usta_8m", "box8", [("TAMIRCI YILMAZ USTA", WH)]),
    ("sign_box_pide_salonu_ocak_8m", "box8", [("PIDE SALONU OCAK", AM)]),
    ("sign_box_bakkal_gulizar_4m", "box4", [("BAKKAL GULIZAR", WH)]),
    ("sign_box_manav_taze_dal_4m", "box4", [("MANAV TAZE DAL", AM)]),
    ("sign_box_hirdavat_cekic_4m", "box4", [("HIRDAVAT CEKIC", WH)]),
    ("sign_blade_eczane_sefa", "blade", [("ECZANE", RD), ("SEFA", WH)]),
    ("sign_blade_berber_sinan_abi", "blade", [("BERBER", AM), ("SINAN ABI", WH)]),
    ("sign_blade_kuafor_nergis", "blade", [("KUAFOR", WH), ("NERGIS", AM)]),
    ("sign_blade_terzi_hatice", "blade", [("TERZI", AM), ("HATICE", WH)]),
    # Nisantasi (limestone luxury district): boutiques, jewellers, patisseries, galleries, cafes. Invented names.
    ("sign_box_kuyumcu_altinkum_8m", "box8", [("KUYUMCU ALTINKUM", AM)]),
    ("sign_box_butik_sedef_8m", "box8", [("BUTIK SEDEF", WH)]),
    ("sign_box_pastane_zerda_8m", "box8", [("PASTANE ZERDA", AM)]),
    ("sign_box_galeri_beyaz_konak_8m", "box8", [("GALERI BEYAZ KONAK", WH)]),
    ("sign_box_kafe_manolya_8m", "box8", [("KAFE MANOLYA", AM)]),
    ("sign_box_parfumeri_inci_4m", "box4", [("PARFUMERI INCI", WH)]),
    ("sign_box_cikolata_nur_4m", "box4", [("CIKOLATA NUR", AM)]),
    ("sign_box_atolye_sun_4m", "box4", [("ATOLYE SUN", WH)]),
    ("sign_blade_butik_nil", "blade", [("BUTIK", WH), ("NIL", AM)]),
    ("sign_blade_kuyumcu_zerrin", "blade", [("KUYUMCU", AM), ("ZERRIN", WH)]),
    ("sign_blade_galeri_mor", "blade", [("GALERI", WH), ("MOR", MG)]),
    ("sign_blade_pastane_filiz", "blade", [("PASTANE", AM), ("FILIZ", WH)]),
    # Taksim: hotels, meyhanes, music shops, bookshops, pastanes. Invented names.
    ("sign_box_otel_kadife_8m", "box8", [("OTEL KADIFE", WH)]),
    ("sign_box_meyhane_cinaralti_8m", "box8", [("MEYHANE CINARALTI", AM)]),
    ("sign_box_plakci_nota_8m", "box8", [("PLAKCI NOTA", MG)]),
    ("sign_box_kitabevi_sahaf_8m", "box8", [("KITABEVI SAHAF", WH)]),
    ("sign_box_pastane_gulbahar_8m", "box8", [("PASTANE GULBAHAR", AM)]),
    ("sign_box_saz_evi_4m", "box4", [("SAZ EVI", AM)]),
    ("sign_box_sahaf_kalem_4m", "box4", [("SAHAF KALEM", WH)]),
    ("sign_box_meyhane_telli_4m", "box4", [("MEYHANE TELLI", AM)]),
    ("sign_blade_meyhane_fasil", "blade", [("MEYHANE", AM), ("FASIL", WH)]),
    ("sign_blade_plak_45lik", "blade", [("PLAK", MG), ("45LIK", WH)]),
    ("sign_blade_kitap_evi", "blade", [("KITAP", WH), ("EVI", AM)]),
    ("sign_blade_pastane_hayal", "blade", [("PASTANE", AM), ("HAYAL", WH)]),
]


def main():
    bp.define_materials()
    items = []
    for sid, kind, lines in SIGNS:
        if kind == "blade":
            spec = bp.blade_sign(sid, lines)
        elif kind == "box4":
            spec = bp.box_sign(sid, lines, 4.0)
        else:
            spec = bp.box_sign(sid, lines, 8.0)
        r = bp.build_prop(sid, spec)
        print("[yildirim]", sid, r["tris"], r["lod1_tris"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"],
                      "tris": r["tris"], "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"],
                      "collider_tris": r["collider_tris"], "materials": r["materials"], "lights": r["lights"],
                      "emissive": r["emissive"], "mount": r["mount"], "notes": r["notes"]})
    with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/tracks/istanbul_yildirim/build_props_yildirim.py",
                   "items": items}, f, indent=2)
    print("[yildirim] done", len(items))


main()
