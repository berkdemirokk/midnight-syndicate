#!/usr/bin/env python3
"""Dolapdere hero pass on the shipped layout, after place_houses.py (concept 06_Dolapdere: lit open workshops on the race line).

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_workshops.py [--dry]

1. Hero workshops: at each target (s, side) the house run nearest to s on that side is cleared over at least the workshop's wall
   width, and an open-bay auto-repair workshop (bld_dd_f4: open and half-open roll-shutter bays, two-post lifts, tyres, parts
   shelves, ceiling strip lights) stands centred on the cleared frontage, same frontage line and yaw.
   Each gets two cool fluorescent fills inside its bays and a warm street lamp (promenade_lamp prop + lamp_head light) on the
   pavement in front, so the bays read lit from the race line at night.
2. Start houses: the residential first-row blocks (bld_dd_h1 / h2 / g1) between the start line and s = 320 become house runs
   (place_houses.swap), so the race-start frame shows the Balat street too.
Deterministic; refuses to run twice.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import place_houses as ph  # noqa: E402

WORKSHOP = "bld_dd_f4"
TARGETS = [(1612.0, "left"), (1650.0, "right"), (1880.0, "left")]  # left was 1630 before the three-lane rebuild (2026-12-08): no 2-house frontage there now
START_S = (115.0, 320.0)
START_BLOCKS = ("bld_dd_h1", "bld_dd_h2", "bld_dd_g1")
FLUOR = {"type": "omni", "source": "workshop_fluor", "direction": None, "color": "#D6E6FF", "energy": 5.0, "range": 9.0, "shadows": False}
TAG = "place_workshops.py: hero workshops + start houses"


def hero(layout, BC, s0, side, rep):
    ins = layout["instances"]
    hs = sorted((abs(x["s_offset_m"] - s0), i) for i, x in enumerate(ins)
                if x["kind"] == "building" and x["side"] == side and x["asset"].startswith("bld_ddh_") and abs(x["s_offset_m"] - s0) < 30)
    if not hs:
        rep["skipped"].append([s0, side, "no houses"])
        return None
    ref = ins[hs[0][1]]
    need = BC[WORKSHOP]["width"] - 0.3
    # houses of the same frontage (all share the reference house's yaw and front line) ordered along it
    row = []
    for _, i in hs:
        x = ins[i]
        lx, _, lz = ph.world_to_local(ref["position"], ref["yaw"], x["position"])
        if abs(lz) < 0.2 and abs(x["yaw"] - ref["yaw"]) < 1e-3:
            row.append((lx, i, ph.wall_w(x["asset"])))
    row.sort()
    k0 = min(range(len(row)), key=lambda k: abs(row[k][0]))
    lo = hi = k0
    span = lambda: (row[hi][0] + row[hi][2] / 2) - (row[lo][0] - row[lo][2] / 2)
    while span() < need:
        gl = row[lo][0] - row[lo - 1][0] - (row[lo][2] + row[lo - 1][2]) / 2 if lo > 0 else 99
        gr = row[hi + 1][0] - row[hi][0] - (row[hi][2] + row[hi + 1][2]) / 2 if hi + 1 < len(row) else 99
        if min(gl, gr) > 0.6:                      # neighbours not touching: a gap, stop
            break
        if gr <= gl:
            hi += 1
        else:
            lo -= 1
    if span() < need:
        rep["skipped"].append([s0, side, "frontage %.1f m" % span()])
        return None
    c = 0.5 * ((row[hi][0] + row[hi][2] / 2) + (row[lo][0] - row[lo][2] / 2))
    gone = {row[k][1] for k in range(lo, hi + 1)}
    # facade props of the cleared houses (their box signs)
    for j, p in enumerate(ins):
        if p["kind"] != "prop" or p["side"] != side:
            continue
        lx, ly, lz = ph.world_to_local(ref["position"], ref["yaw"], p["position"])
        if (row[lo][0] - row[lo][2] / 2 - 0.2) <= lx <= (row[hi][0] + row[hi][2] / 2 + 0.2) and -1.0 <= lz <= 1.8 and p.get("sign"):
            gone.add(j)
    b = BC[WORKSHOP]
    pos = ph.local_to_world(ref["position"], ref["yaw"], [c, 0.0, 0.0])
    rec = dict(ref)
    rec.update({"asset": WORKSHOP, "file": "assets_src/world/kit_istanbul_modular/out/%s.glb" % WORKSHOP,
                "position": [round(v, 3) for v in pos], "storeys": b["storeys"], "height_m": b["height"], "width_m": b["width"],
                "depth_m": b["depth"], "s_offset_m": round(ref["s_offset_m"] + c, 2), "hero_workshop": True})
    rep["workshops"].append({"s": rec["s_offset_m"], "side": side, "houses_removed": len([g for g in gone if ins[g]["kind"] == "building"])})
    return gone, rec


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(ph.LAYOUT, encoding="utf-8"))
    if TAG in layout.get("passes", []):
        raise SystemExit("already applied: run on the layout as place_houses.py left it")
    BC = ph.load_catalog()
    rep = {"workshops": [], "skipped": [], "lights_added": 0, "lamps_added": 0}
    lamp_tmpl = next(x for x in layout["instances"] if x["asset"] == "promenade_lamp")
    lamp_light = next(l for l in layout["lights"] if l["source"] == "lamp_head")
    lamp_h = lamp_light["position"][1] - lamp_tmpl["position"][1]
    for s0, side in TARGETS:
        out = hero(layout, BC, s0, side, rep)
        if not out:
            continue
        gone, rec = out
        layout["instances"] = [x for k, x in enumerate(layout["instances"]) if k not in gone] + [rec]
        for lx in (-2.6, 2.4):                                         # inside the two bays, under the ceiling strips
            p = ph.local_to_world(rec["position"], rec["yaw"], [lx, 3.4, -2.2])
            layout["lights"].append(dict(FLUOR, position=[round(v, 3) for v in p], district=rec["district"], s_offset_m=rec["s_offset_m"]))
            rep["lights_added"] += 1
        lp = ph.local_to_world(rec["position"], rec["yaw"], [-rec["width_m"] / 2 - 0.4, 0.0, 2.4])     # kerb lamp beside the forecourt
        lamp = dict(lamp_tmpl, position=[round(v, 3) for v in lp], yaw=rec["yaw"], district=rec["district"], side=rec["side"],
                    s_offset_m=round(rec["s_offset_m"] - rec["width_m"] / 2, 2))
        layout["instances"].append(lamp)
        layout["lights"].append(dict(lamp_light, position=[lamp["position"][0], round(lamp["position"][1] + lamp_h, 3), lamp["position"][2]],
                                     district=rec["district"], s_offset_m=lamp["s_offset_m"]))
        rep["lamps_added"] += 1
    rep["start"] = ph.swap(layout, lambda x: x["asset"] in START_BLOCKS and START_S[0] < x["s_offset_m"] < START_S[1])
    layout.setdefault("passes", []).append(TAG)
    print(json.dumps(rep, indent=1))
    if not dry:
        with open(ph.LAYOUT, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(layout, fh)


if __name__ == "__main__":
    main()
