"""Rebuilds only the tram segment prop of the Istanbul kit (prop_tram_rail_segment.glb and its LOD1) after a change
to istanbul_props.p_tram, and updates its entry in the kit catalog and report. The other kit files stay byte for byte.

Run:  blender --background --factory-startup --python assets_src/world/tracks/istanbul_galata/build_tram_prop.py
Then: py -3.10 assets_src/world/kit_istanbul/ship_istanbul.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "kit_istanbul"))
sys.argv = ["x", "--", "noop"]  # the kit module must not run its full build
import build_istanbul as bi  # noqa: E402

bi.register_blender_slots()
bi.bp.OUT = bi.OUT
bi.ip.define_materials()
r = bi.bp.build_prop("tram_rail_segment", bi.ip.p_tram())
path = os.path.join(bi.OUT, "catalog.json")
cat = json.load(open(path, encoding="utf-8"))
for it in cat["items"]:
    if it["id"] == r["id"]:
        it.update(size=r["size"], tris=r["tris"], lod1_tris=r["lod1_tris"], collider_tris=r["collider_tris"], materials=r["materials"])
json.dump(cat, open(path, "w", encoding="utf-8"), indent=1)
rep_path = os.path.join(bi.OUT, "report.json")
rep = json.load(open(rep_path, encoding="utf-8"))
ok = r["budget"][0] <= r["tris"] <= r["budget"][1]
rep["props"]["tram_rail_segment"].update(tris=r["tris"], lod1=r["lod1_tris"], size=r["size"], in_budget=ok)
json.dump(rep, open(rep_path, "w", encoding="utf-8"), indent=1)
print("TRAM", r["tris"], r["lod1_tris"], r["size"], "in budget", ok)
