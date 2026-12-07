#!/usr/bin/env python3
"""Dolapdere set-piece pass on the shipped layout (lead redirect 2026-12-08: the concept reads by its set pieces).

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_set_pieces.py [--dry]

1. Hero garage bays (bld_dd_f4 with hero_workshop): a parts shelf as the tool wall at the back of the open bay beside the
   lift, a tyre stack and an engine pallet in the half-open bay, a scooter at the kerb.
2. Kerb clutter in front of the other workshops (first-row bld_dd_f1/f2/f5): every second one gets one or two of tyre
   stacks, an oil drum group, an engine pallet or a hand cart against its front wall (deterministic by rank).
3. Sodium street lighting: every lamp_head light goes to SODIUM (about 2000 K), and every lamp gets a puddle on the pavement
   at its foot, toward the road, so the warm pool reads twice.
Props are the Dolapdere kit (props_out/catalog.json, CC0-free original Blender work) and the street kit's puddles.
Local frame of a building: front +Z, origin at the centre of the front wall at the pavement. Refuses to run twice.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import place_houses as ph  # noqa: E402

TAG = "place_set_pieces.py: garage bays, kerb clutter, sodium lamps with puddles"
PROPS = "assets_src/world/tracks/istanbul_dolapdere/props_out/"
SODIUM = "#FF9A3C"
WORKSHOPS = ("bld_dd_f1", "bld_dd_f2", "bld_dd_f5")
KERB_SETS = [["dd_tyre_stack_5", "dd_tyre_stack_3"], ["dd_oil_drum_group"], ["dd_engine_block_pallet", "dd_tyre_stack_8"],
             ["dd_hand_cart"], ["dd_tyre_stack_8", "dd_tyre_stack_3"]]
KERB_Z = 0.75   # off the front wall, on the pavement
LIFT_X = -2.42  # open bay of bld_dd_f4 (dolapdere_dressing.gd)
HALF_X = 2.43


def prop(cat, pid, base, yaw, lp, rec, dyaw=0.0):
    c = cat[pid]
    p = ph.local_to_world(base, yaw, lp)
    return {"kind": "prop", "asset": pid, "file": PROPS + c["file"], "position": [round(v, 3) for v in p],
            "yaw": round(yaw + dyaw, 5), "district": rec["district"], "side": rec.get("side", "left"),
            "s_offset_m": rec["s_offset_m"], "category": "furniture", "tris_lod0": c["tris"], "tris_lod1": c.get("lod1_tris"),
            "materials": len(c["materials"]), "set_piece": True}


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(ph.LAYOUT, encoding="utf-8"))
    if TAG in layout.get("passes", []):
        raise SystemExit("already applied")
    cat = {i["id"]: i for i in json.load(open(os.path.join(HERE, "props_out", "catalog.json"), encoding="utf-8"))["items"]}
    inst = layout["instances"]
    scooter = next(x for x in inst if x["asset"] == "street_scooter_a")
    puddles = [next(x for x in inst if x["asset"] == a) for a in ("street_puddle_a", "street_puddle_b", "street_puddle_c")]
    rep = {"bay_props": 0, "kerb_props": 0, "scooters": 0, "lamps_sodium": 0, "lamp_puddles": 0}
    add = []
    for rec in [x for x in inst if x.get("hero_workshop")]:
        b, y = rec["position"], rec["yaw"]
        add.append(prop(cat, "dd_parts_shelf", b, y, [LIFT_X - 1.9, 0.0, -4.6], rec))
        add.append(prop(cat, "dd_tyre_stack_8", b, y, [HALF_X + 1.3, 0.0, -4.3], rec))
        add.append(prop(cat, "dd_engine_block_pallet", b, y, [HALF_X - 0.6, 0.0, -3.6], rec, 0.4))
        rep["bay_props"] += 3
        s = dict(scooter)
        s.update(position=[round(v, 3) for v in ph.local_to_world(b, y, [rec["width_m"] * 0.5 - 0.6, 0.0, 1.1])],
                 yaw=round(y + math.pi * 0.5, 5), district=rec["district"], s_offset_m=rec["s_offset_m"], set_piece=True)
        add.append(s)
        rep["scooters"] += 1
    rank = 0
    for rec in [x for x in inst if x["kind"] == "building" and x["asset"] in WORKSHOPS]:
        rank += 1
        if rank % 2:
            continue
        sel = KERB_SETS[(rank // 2) % len(KERB_SETS)]
        w = float(rec.get("width_m", 8.0))
        xs = [-w * 0.25, w * 0.3] if len(sel) > 1 else [-w * 0.2]
        for pid, x in zip(sel, xs):
            add.append(prop(cat, pid, rec["position"], rec["yaw"], [x, 0.0, KERB_Z], rec, 0.15 * ((rank % 3) - 1)))
            rep["kerb_props"] += 1
    lamps = [x for x in inst if x["asset"] in ("promenade_lamp", "street_alley_lamp")]
    centre = json.load(open(os.path.join(ph.REPO, "game", "assets", "world", "istanbul_dolapdere", "istanbul_dolapdere_centerline.json"), encoding="utf-8"))
    pts = centre.get("points") or centre.get("samples") or centre
    pts = [(p["pos"][0], p["pos"][2]) for p in pts]
    for k, lm in enumerate(lamps):
        lx, lz = lm["position"][0], lm["position"][2]
        cx, cz = min(pts, key=lambda q: (q[0] - lx) ** 2 + (q[1] - lz) ** 2)
        d = math.hypot(cx - lx, cz - lz) or 1.0
        p = dict(puddles[k % 3])
        p.update(position=[round(lx + (cx - lx) / d * 0.9, 3), lm["position"][1], round(lz + (cz - lz) / d * 0.9, 3)],
                 yaw=round(lm["yaw"] + 0.7 * k, 5), district=lm["district"], s_offset_m=lm["s_offset_m"], set_piece=True)
        add.append(p)
        rep["lamp_puddles"] += 1
    for l in layout["lights"]:
        if l["source"] == "lamp_head":
            l["color"] = SODIUM
            rep["lamps_sodium"] += 1
    inst.extend(add)
    layout.setdefault("passes", []).append(TAG)
    print(json.dumps(rep))
    if not dry:
        with open(ph.LAYOUT, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(layout, fh)


if __name__ == "__main__":
    main()
