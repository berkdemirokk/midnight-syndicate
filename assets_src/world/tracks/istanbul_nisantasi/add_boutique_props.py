"""Nisantasi boutique street dressing on the shipped layout (no rebuild: buildings, road and existing props stay).

Two planter_shrub boxes flank every promenade lamp, 1.8 m either side along the street at the lamp's own distance from
the kerb, so the planters inherit the lamp's corridor clearance. The new instances are appended after the existing ones
and tagged "dressing": "boutique"; a re-run first drops the tagged ones, so the script is idempotent.

Usage: py -3.10 assets_src/world/tracks/istanbul_nisantasi/add_boutique_props.py, then
       py -3.10 tools/ship_world.py --track istanbul_nisantasi
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LAYOUT = os.path.join(HERE, "layout_out", "istanbul_nisantasi_layout.json")
SPACING_M = 1.8
CLEAR_M = 1.0  # a planter is skipped when another prop already stands this close (bins, hydrants, sign posts)
TEMPLATE = {"kind": "prop", "asset": "planter_shrub", "file": "assets_src/world/kit_props/out/prop_planter_shrub.glb",
            "category": "furniture", "tris_lod0": 708, "tris_lod1": None, "materials": 2, "dressing": "boutique"}


CATALOG = os.path.join(HERE, "..", "..", "kit_istanbul_modular", "out", "catalog.json")
B1 = next(b for b in json.load(open(CATALOG, encoding="utf-8"))["buildings"] if b["id"] == "bld_ns_b1")


def main():
    d = json.load(open(LAYOUT, encoding="utf-8"))
    inst = [i for i in d["instances"] if i.get("dressing") != "boutique"]
    added = []
    taken = [(i["position"][0], i["position"][2]) for i in inst if i["kind"] == "prop"]
    for lamp in [i for i in inst if i["asset"] == "promenade_lamp"]:
        yaw = float(lamp["yaw"])
        tx, tz = math.cos(yaw), -math.sin(yaw)  # along the street: perpendicular to the lamp's facing (sin yaw, cos yaw)
        p = lamp["position"]
        for s in (1.0, -1.0):
            x, z = round(p[0] + s * SPACING_M * tx, 3), round(p[2] + s * SPACING_M * tz, 3)
            if any((x - a) ** 2 + (z - b) ** 2 < CLEAR_M ** 2 for a, b in taken):
                continue
            e = dict(TEMPLATE)
            e.update({"position": [x, p[1], z],
                      "yaw": round(math.atan2(math.sin(yaw + math.pi), math.cos(yaw + math.pi)), 5),  # planters face the road; lamps face away
                      "district": lamp["district"], "side": lamp["side"], "s_offset_m": round(float(lamp["s_offset_m"]) + s * SPACING_M, 2)})
            added.append(e)
    # the landmark is unique: the generator's back rows copy the first-row asset behind it, those copies become the
    # bld_ns_b1 block it replaced in the old layout (same footprint)
    for i in inst:
        if i["kind"] == "building_lod2_only" and i["asset"] == "bld_ns_l1":
            i["asset"] = "bld_ns_b1"
            i["file"] = i["file"].replace("bld_ns_l1", "bld_ns_b1")
            i.update({"width_m": B1["width"], "depth_m": B1["depth"], "height_m": B1["height"]})
    d["instances"] = inst + added
    json.dump(d, open(LAYOUT, "w", encoding="utf-8"), separators=(",", ":"), ensure_ascii=False)
    print("boutique planters:", len(added))


if __name__ == "__main__":
    main()
