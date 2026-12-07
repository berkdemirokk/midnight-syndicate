#!/usr/bin/env python3
"""Dolapdere hero-bay pass (lead 2026-12-08: the garage bay must read from the chase camera at speed), after place_set_pieces.py.

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_bay_hero.py [--dry]

1. Every workshop_fluor light of a hero workshop (ceiling fills and back-wall washes) goes up by FLUOR_GAIN.
2. Each hero bay gets a cool spill at its mouth (local x of the bay, 3.0 m up, 0.8 m inside the opening), range enough to throw a
   white-blue apron of light over the pavement and the kerb, the read of an open, lit garage from the road.
Deterministic; refuses to run twice.
"""
import json
import sys
import os

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import place_houses as ph  # noqa: E402

TAG = "place_bay_hero.py: hero bays lit for the chase camera"
FLUOR_GAIN = 1.6
BAY_X = (-2.42, 2.43)
SPILL = {"type": "omni", "source": "workshop_fluor", "direction": None, "color": "#DCE8FF", "energy": 9.0, "range": 8.0, "shadows": False}
SPILL_LOCAL = (3.0, -0.8)


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(ph.LAYOUT, encoding="utf-8"))
    if TAG in layout.get("passes", []):
        raise SystemExit("already applied")
    rep = {"fluor_boosted": 0, "spill_added": 0}
    for l in layout["lights"]:
        if l["source"] == "workshop_fluor":
            l["energy"] = round(l["energy"] * FLUOR_GAIN, 2)
            rep["fluor_boosted"] += 1
    for rec in [x for x in layout["instances"] if x.get("hero_workshop")]:
        for bx in BAY_X:
            p = ph.local_to_world(rec["position"], rec["yaw"], [bx, SPILL_LOCAL[0], SPILL_LOCAL[1]])
            layout["lights"].append(dict(SPILL, position=[round(v, 3) for v in p], district=rec["district"], s_offset_m=rec["s_offset_m"]))
            rep["spill_added"] += 1
    layout.setdefault("passes", []).append(TAG)
    print(json.dumps(rep))
    if not dry:
        with open(ph.LAYOUT, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(layout, fh)


if __name__ == "__main__":
    main()
