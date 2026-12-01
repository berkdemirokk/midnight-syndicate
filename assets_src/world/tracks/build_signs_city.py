"""STREET EMPIRE - Taksim and Nisantasi fascia box signs (Blender 5.3, deterministic, CPU only).

Run: blender --background --factory-startup --python assets_src/world/tracks/build_signs_city.py -- taksim|nisantasi
Writes <track>/props_out/prop_sign_box_<tk|ns>_*.glb (+ _lod1) and props_out/catalog.json, built exactly like the Dolapdere signs
(build_props_dolapdere.py header: Turkish capitals as neon tubes on a plain board, a LOD1 file for every sign). The names are the
invented ones of docs/design/expansion/BRANDS.md (no real business, no logo); the hotel and showroom names are modelled into their
buildings (bld_tk_c1, bld_tk_c2, bld_ns_s1). Ships with tools/ship_world.py --track istanbul_<name>.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DD = os.path.join(HERE, "istanbul_dolapdere", "build_props_dolapdere.py")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["taksim"]
DISTRICT = argv[0]
OUTDIR = os.path.join(HERE, "istanbul_" + DISTRICT, "props_out")
os.environ["DD_PROPS_OUT"] = OUTDIR
src = open(DD, encoding="utf-8").read()
head = src[:src.index("AM, RD, WH, CY")]
ns = {"__file__": DD, "__name__": "dd_head"}
exec(compile(head, DD, "exec"), ns)                      # materials, accent-safe neon lines, plain-board box signs, bp set-up
bp = ns["bp"]
AM, RD, WH, CY = "M_Neon_Amber", "M_Neon_Red", "M_Neon_White", "M_Neon_Cyan"
SIGNS = {
    "taksim": ("tk", [
        ("akasya_eczanesi", "AKASYA ECZANESİ", "Akasya Eczanesi", 4.0, CY),
        ("sedef_kirtasiye", "SEDEF KIRTASİYE", "Sedef Kırtasiye", 8.0, WH),
        ("basaran_optik", "BAŞARAN OPTİK", "Başaran Optik", 4.0, WH),
        ("lale_pastanesi", "LALE PASTANESİ", "Lale Pastanesi", 8.0, RD),
        ("kalender_doner_evi", "KALENDER DÖNER EVİ", "Kalender Döner Evi", 8.0, AM),
        ("ceylan_saat_tamir", "CEYLAN SAAT TAMİR", "Ceylan Saat Tamir", 4.0, AM),
        ("gunes_gazete_bayii", "GÜNEŞ GAZETE BAYİİ", "Güneş Gazete Bayii", 8.0, WH),
        ("ada_sigorta_acentesi", "ADA SİGORTA ACENTESİ", "Ada Sigorta Acentesi", 8.0, CY),
        ("yildiz_simitcisi", "YILDIZ SİMİTÇİSİ", "Yıldız Simitçisi", 8.0, AM),
        ("karanfil_cicekcilik", "KARANFİL ÇİÇEKÇİLİK", "Karanfil Çiçekçilik", 8.0, RD),
        ("deniz_kuruyemis", "DENİZ KURUYEMİŞ", "Deniz Kuruyemiş", 4.0, AM),
        ("bora_ayakkabi_tamiri", "BORA AYAKKABI TAMİRİ", "Bora Ayakkabı Tamiri", 8.0, WH),
        ("pinar_kuafor", "PINAR KUAFÖR", "Pınar Kuaför", 4.0, CY),
    ]),
    "nisantasi": ("ns", [
        ("maison_serce", "MAISON SERÇE", "Maison Serçe", 4.0, WH),
        ("kuzgun_lale", "KUZGUN & LALE", "Kuzgun & Lale", 4.0, AM),
        ("atelier_ilgaz", "ATELİER ILGAZ", "Atelier Ilgaz", 4.0, WH),
        ("mehtap_kuyum", "MEHTAP KUYUM", "Mehtap Kuyum", 4.0, AM),
        ("sarkac_saatcilik", "SARKAÇ SAATÇİLİK", "Sarkaç Saatçilik", 8.0, WH),
        ("patisserie_cinar", "PATİSSERİE ÇINAR", "Patisserie Çınar", 8.0, AM),
        ("bonbon_lalezar", "BONBON LALEZAR", "Bonbon Lalezar", 8.0, WH),
        ("ebru_parfum", "EBRU PARFÜM", "Ebru Parfüm", 4.0, AM),
        ("galeri_pervane", "GALERİ PERVANE", "Galeri Pervane", 8.0, WH),
        ("otel_sedir_han", "OTEL SEDİR HAN", "Otel Sedir Han", 8.0, AM),
    ]),
}
PREFIX, LIST = SIGNS[DISTRICT]


def main():
    ns["define_materials"]()
    items = []
    for slug, text, name, width, mat in LIST:
        sid = "sign_box_%s_%s_%dm" % (PREFIX, slug, int(width))
        spec = bp.box_sign(sid, [(text, mat)], width)
        spec["notes"] = "Fascia box sign %.0f m wide: %s" % (width, name)
        r = bp.build_prop(sid, spec)
        print("[%s]" % DISTRICT, sid, r["tris"], r["lod1_tris"], r["size"])
        items.append({"id": r["id"], "category": r["category"], "file": r["file"], "size": r["size"], "tris": r["tris"],
                      "lod1_tris": r["lod1_tris"], "lod1_file": r["lod1_file"], "collider_tris": r["collider_tris"],
                      "materials": r["materials"], "lights": r["lights"], "emissive": r["emissive"], "mount": r["mount"],
                      "notes": r["notes"]})
    with open(os.path.join(OUTDIR, "catalog.json"), "w", encoding="utf-8") as f:
        json.dump({"coords": "godot_y_up", "source": "assets_src/world/tracks/build_signs_city.py (%s)" % DISTRICT, "items": items},
                  f, indent=2, ensure_ascii=False)
    print("[%s] done %d" % (DISTRICT, len(items)))


main()
