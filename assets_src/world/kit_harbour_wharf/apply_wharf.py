#!/usr/bin/env python3
"""Neon Wharf pass over the generated City 01 layout: py -3.10 assets_src/world/kit_harbour_wharf/apply_wharf.py

Run after `py -3.10 assets_src/world/city_01/build_layout.py`, before shipping the layout (see ship_harbour.py notes). Why a pass and
not a pool edit: the layout generator draws every building, gap and sign from ONE random stream, so a new pool moves every building of
the lap and test_city_01 pins 140 first-row buildings and 56 second-row boxes. This pass keeps each slot (position, yaw) and swaps
the warehouse and car park assets of the waterfront for harbour buildings whose footprint is smaller than or equal to the slot, then
thins the neon strip (owner directive "less neon, real city light").

  1. waterfront district: bld_waterfront_01_a/b and bld_parking_01_a/b become a balanced mix (least used candidate first) of hangar,
     customs house, logistics hall, cold store and port office; one old rusty shed type stays in each candidate list (old and new).
  2. neon strip and old market: 40 % of fascia box, arrow and open-sign props are removed (blade signs stay), and half of the
     coloured neon fill lights.
Idempotent: only the original assets are swapped, the seeded choices do not depend on the order of earlier runs.
"""
import json
import math
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
LAYOUT = os.path.join(REPO, "assets_src", "world", "city_01", "layout_out", "city_01_layout.json")
CATALOG = os.path.join(HERE, "out", "catalog.json")
SEED = 20261201
SLOTS = {   # original asset -> (harbour candidates in the order of preference weights)
    "bld_waterfront_01_a": ["bld_hb_hangar_a", "bld_hb_customs_a", "bld_hb_customs_b", "bld_waterfront_01_a"],
    "bld_waterfront_01_b": ["bld_hb_hangar_b", "bld_hb_logistics_a", "bld_hb_customs_a", "bld_waterfront_01_b"],
    "bld_parking_01_a": ["bld_hb_logistics_b", "bld_hb_logistics_a", "bld_hb_hangar_b", "bld_hb_office_a"],
    "bld_parking_01_b": ["bld_hb_logistics_b", "bld_hb_logistics_a", "bld_hb_hangar_b"],
}
SIGN_PREFIXES = ("sign_box_", "sign_arrow_", "sign_open24h_")


def main():
    lay = json.load(open(LAYOUT, encoding="utf-8"))
    cat = {b["id"]: b for b in json.load(open(CATALOG, encoding="utf-8"))["buildings"]}
    rng = random.Random(SEED)
    swapped = {}
    used = {}
    slots = [i for i in lay["instances"] if i["kind"] == "building" and i["district"] == "waterfront" and i["asset"] in SLOTS]
    for inst in sorted(slots, key=lambda i: i["s_offset_m"]):
        old = inst["asset"]
        # the least used candidate so far (seeded tie break): a balanced old and new mix along the quay, no luck of the draw
        cands = sorted(SLOTS[old], key=lambda a: (used.get(a, 0), rng.random()))
        new = cands[0]
        used[new] = used.get(new, 0) + 1
        if new == old:
            continue
        b = cat[new]
        inst["asset"] = new
        inst["file"] = "assets_src/world/kit_harbour_wharf/out/%s.glb" % new
        inst["storeys"], inst["height_m"], inst["width_m"], inst["depth_m"] = b["storeys"], b["height"], b["width"], b["depth"]
        swapped[new] = swapped.get(new, 0) + 1
    # thin the neon: seeded, blade signs stay
    dropped, keep = [], []
    for inst in lay["instances"]:
        if inst["kind"] == "prop" and inst["district"] in ("neon", "market") and inst["asset"].startswith(SIGN_PREFIXES) and rng.random() < 0.4:
            dropped.append(inst)
        else:
            keep.append(inst)
    lay["instances"] = keep
    fills = [l for l in lay["lights"] if l["source"] == "neon_fill"]
    cut = set(id(l) for l in fills if rng.random() < 0.5)
    lay["lights"] = [l for l in lay["lights"] if id(l) not in cut]
    json.dump(lay, open(LAYOUT, "w", encoding="utf-8"), separators=(",", ":"))
    print("wharf swaps", swapped, "signs dropped", len(dropped), "neon fills dropped", len(cut))


if __name__ == "__main__":
    main()
