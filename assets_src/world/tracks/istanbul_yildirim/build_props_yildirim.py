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

_neon_lines = bp.neon_lines


def neon_lines_bars(lines, w, h, depth, origin, U, V, N, gap=0.2, fill=0.92):
    """Same neon letters at LOD0; the LOD1 stand-in is one lit bar per text line (2 triangles) instead of the flat glyphs
    (about 250 triangles a sign): a Yildirim street shows 40+ signs at once and they are read from 30 m or more as a lit panel."""
    g = _neon_lines(lines, w, h, depth, origin, U, V, N, gap, fill)
    n = len(lines)
    O, U, V = bp.Vector(origin), bp.Vector(U), bp.Vector(V)
    href = bp.glyph("H", res=bp.NEON_RES)[3]
    line_h = h / (n + (n - 1) * gap)
    bars = bp.Geo()
    top = h
    for txt, mat in lines:
        if txt.strip():
            w0 = bp.glyph(txt, res=bp.NEON_RES)[2]
            s = line_h / href
            if w0 * s > w * fill:
                s = w * fill / w0
            ox, oy = (w - w0 * s) / 2.0, top - line_h
            bw, bh = w0 * s * 0.92, href * s * 0.6
            ox += (w0 * s - bw) / 2.0
            oy += (line_h - bh) / 2.0
            pts = [O + U * ox + V * oy, O + U * (ox + bw) + V * oy, O + U * (ox + bw) + V * (oy + bh), O + U * ox + V * (oy + bh)]
            bars.add(pts, [(0, 1, 2, 3)], mat, False)
        top -= line_h * (1 + gap)
    g.lod = bars
    return g


bp.neon_lines = neon_lines_bars

_blade_sign, _box_sign = bp.blade_sign, bp.box_sign


def _far_lod_lean(spec):
    """LOD1 keeps the board and the lit bars only: every extra mesh of a sign is one more draw call per sign type per cell."""
    for part in spec["parts"]:
        if part["name"].endswith(("_brackets", "_plate")):
            part["geo"].lod = bp.Geo()
    return spec


bp.blade_sign = lambda *a, **k: _far_lod_lean(_blade_sign(*a, **k))
bp.box_sign = lambda *a, **k: _far_lod_lean(_box_sign(*a, **k))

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
