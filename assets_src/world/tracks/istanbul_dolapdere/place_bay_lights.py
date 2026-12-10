#!/usr/bin/env python3
"""Dolapdere bay-light pass on the shipped layout, after place_workshops.py: the hero workshop bays read lit from the race line.

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_bay_lights.py [--dry]

1. The two cool fluorescent fills of every hero workshop (bld_dd_f4 with hero_workshop) go from 5 to FLUOR_ENERGY.
2. Each bay gets a back-wall wash: a short cool omni 0.8 m in front of the back wall (bay floor depth 5 m), so the wall behind
   the lift (and the car on it, game/world/istanbul_dolapdere/dolapdere_dressing.gd) is lit and the lift reads as a silhouette.
Bay centres in the workshop's local frame (front +Z, bays open toward +Z): the open bay at x -2.42, the half-open one at x +2.43
(the ceiling strips of the bld_dd_f4 GLB). Deterministic; refuses to run twice.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import place_houses as ph  # noqa: E402

FLUOR_ENERGY = 8.0
BAY_X = (-2.42, 2.43)
WASH = {"type": "omni", "source": "workshop_fluor", "direction": None, "color": "#CFE0FF", "energy": 4.0, "range": 4.5, "shadows": False}
WASH_LOCAL = (2.0, -4.2)  # height, depth (back wall at z -5)
TAG = "place_bay_lights.py: brighter hero workshop bays"


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(ph.LAYOUT, encoding="utf-8"))
    if TAG in layout.get("passes", []):
        raise SystemExit("already applied")
    rep = {"fluor_boosted": 0, "wash_added": 0}
    for l in layout["lights"]:
        if l["source"] == "workshop_fluor":
            l["energy"] = FLUOR_ENERGY
            rep["fluor_boosted"] += 1
    for rec in [x for x in layout["instances"] if x.get("hero_workshop")]:
        for bx in BAY_X:
            p = ph.local_to_world(rec["position"], rec["yaw"], [bx, WASH_LOCAL[0], WASH_LOCAL[1]])
            layout["lights"].append(dict(WASH, position=[round(v, 3) for v in p], district=rec["district"], s_offset_m=rec["s_offset_m"]))
            rep["wash_added"] += 1
    assert rep["fluor_boosted"] == 6 and rep["wash_added"] == 6, rep
    layout.setdefault("passes", []).append(TAG)
    print(json.dumps(rep))
    if not dry:
        with open(ph.LAYOUT, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(layout, fh)


if __name__ == "__main__":
    main()
