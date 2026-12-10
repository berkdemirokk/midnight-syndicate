#!/usr/bin/env python3
"""Dolapdere houses pass on the shipped layout (game/assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json).

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_houses.py [--dry]

Every first-row Yildirim-style apartman block (bld_apt_*) is replaced, with the same pose, by a run of the narrow Balat / Dolapdere
row houses bld_ddh_* (assets_src/world/kit_dd_houses) that fits inside the old block's width, centred on it. Deterministic: the
house order is a fixed cycle started at the block's rank along the street. The box signs, blades and facade AC units that sat on the
old facade, and the neon fills over removed signs, go with it (the houses carry their own sign band, AC and dish).
Houses are lower and shallower than the blocks they replace; the cumba overhangs the pavement above 3.3 m (CityBuilder's corridor
check logs any push). Refuses to run twice.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
LAYOUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "istanbul_dolapdere_layout.json")
BCAT = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit", "catalog.json")
SRC = "assets_src/world/kit_dd_houses/out/"
OVER = 0.25
SIGNS = ["sign_box_dd_dereboyu_bakkal_4m", "sign_box_dd_bereket_lastik_4m"]
CYCLE = ["bld_ddh_a1", "bld_ddh_b1", "bld_ddh_c1", "bld_ddh_a2", "bld_ddh_b2"]


def local_to_world(base, yaw, lp):
    s, c = math.sin(yaw), math.cos(yaw)
    return [base[0] + c * lp[0] + s * lp[2], base[1] + lp[1], base[2] - s * lp[0] + c * lp[2]]


def world_to_local(base, yaw, p):
    s, c = math.sin(yaw), math.cos(yaw)
    dx, dz = p[0] - base[0], p[2] - base[2]
    return dx * c - dz * s, p[1] - base[1], dx * s + dz * c


def wall_w(h):
    """Front wall width: the catalog width less the 0.25 m roof eave each side (row houses share party walls, eaves overlap)."""
    return round(BC[h]["width"] - 0.5, 3)


def fit(width, start):
    """The run of one to three houses whose widths come closest to `width` (at most OVER m wider: the blocks stand apart), ties
    broken by the cycle position `start` so neighbouring blocks get different houses."""
    best = None
    n = len(CYCLE)
    for a in range(n):
        for k in range(1, 4):
            for b_ in range(n):
                for c_ in range(n):
                    run = [CYCLE[(start + a) % n], CYCLE[(start + a + b_) % n], CYCLE[(start + a + b_ + c_) % n]][:k]
                    if k > 1 and len(set(run)) < k:
                        continue
                    total = sum(wall_w(h) for h in run)
                    if total > width + OVER:
                        continue
                    key = (int(abs(width - total) / 0.8), a, b_, c_)            # within 0.8 m counts as a fit: variety first
                    if best is None or key < best[0]:
                        best = (key, run, total)
    return (best[1], best[2]) if best else ([], 0.0)


def main():
    global BC
    dry = "--dry" in sys.argv
    layout = json.load(open(LAYOUT, encoding="utf-8"))
    BC = {b["id"]: b for b in json.load(open(BCAT, encoding="utf-8"))["buildings"]}
    ins = layout["instances"]
    if any(x.get("asset", "").startswith("bld_ddh_") for x in ins):
        raise SystemExit("houses already placed: run on the shipped layout (git checkout the layout first)")
    rep = swap(layout, lambda x: x["asset"].startswith("bld_apt_"))
    layout.setdefault("passes", []).append("place_houses.py: first-row bld_apt_* -> bld_ddh_* runs")
    print(json.dumps(rep, indent=1))
    if not dry:
        with open(LAYOUT, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(layout, fh)                      # one line, as the layout generator writes it


def swap(layout, pick):
    """Replace the first-row blocks for which pick(instance) is true by house runs (and their facade signs / ACs); returns the report.
    Needs BC (load_catalog())."""
    ins = layout["instances"]
    olds = sorted((x["s_offset_m"], i) for i, x in enumerate(ins) if x["kind"] == "building" and pick(x))
    props = [(j, x) for j, x in enumerate(ins) if x["kind"] == "prop"]
    drop, sign_pos, new = set(), [], []
    tmpl = [next((x for _, x in props if x["asset"] == a), None) for a in SIGNS]
    tmpl = tmpl if all(tmpl) else None
    rep = {"blocks_replaced": 0, "houses": 0, "signs_removed": 0, "signs_added": 0, "gap_m_max": 0.0, "ac_removed": 0, "fills_removed": 0, "by_asset": {}}
    for rank, (_, i) in enumerate(olds):
        b = ins[i]
        run, total = fit(b["width_m"], rank)
        if not run:
            continue
        drop.add(i)
        rep["blocks_replaced"] += 1
        rep["gap_m_max"] = max(rep["gap_m_max"], round(b["width_m"] - total, 2))
        for j, p in props:
            lx, ly, lz = world_to_local(b["position"], b["yaw"], p["position"])
            if abs(lx) > b["width_m"] / 2 + 0.2 or not (-1.0 <= lz <= 1.8) or p["side"] != b["side"]:
                continue
            if p.get("sign") or (p["asset"] == "street_ac_unit" and ly > 1.0):            # blades stay: they hang off the same wall
                drop.add(j)
                if p.get("sign") or p["asset"].startswith("sign_"):
                    sign_pos.append(p["position"])
                    rep["signs_removed"] += 1
                else:
                    rep["ac_removed"] += 1
        x = -total / 2
        for h in run:
            hb = BC[h]
            w = wall_w(h)
            pos = local_to_world(b["position"], b["yaw"], [x + w / 2, 0.0, 0.0])
            rec = dict(b)
            rec.update({"asset": h, "file": SRC + h + ".glb", "position": [round(v, 3) for v in pos], "storeys": hb["storeys"],
                        "height_m": hb["height"], "width_m": hb["width"], "depth_m": hb["depth"],
                        "s_offset_m": round(b["s_offset_m"] + (x + w / 2), 2)})
            new.append(rec)
            anc = {a["name"]: a["position"] for a in hb["anchors"]}
            if tmpl and "anchor_sign_01" in anc and (rep["houses"] % 10) < 7:     # a 4 m box sign on 7 of 10 shops
                ax, ay, az = anc["anchor_sign_01"]
                if abs(ax) + 2.0 <= w / 2 + 0.05:
                    sp = local_to_world(b["position"], b["yaw"], [x + w / 2 + ax, ay, az])
                    sg = dict(tmpl[rep["houses"] % 2])
                    sg.update({"position": [round(v, 3) for v in sp], "yaw": b["yaw"], "district": b["district"], "side": b["side"],
                               "s_offset_m": round(b["s_offset_m"] + x + w / 2 + ax, 2)})
                    new.append(sg)
                    rep["signs_added"] += 1
            rep["houses"] += 1
            rep["by_asset"][h] = rep["by_asset"].get(h, 0) + 1
            x += w
    layout["instances"] = [x for k, x in enumerate(ins) if k not in drop] + new
    keep = []
    for l in layout["lights"]:
        if l["source"] == "neon_fill" and any(math.dist(l["position"], p) < 2.5 for p in sign_pos):
            rep["fills_removed"] += 1
            continue
        keep.append(l)
    layout["lights"] = keep
    return rep


def load_catalog():
    global BC
    BC = {b["id"]: b for b in json.load(open(BCAT, encoding="utf-8"))["buildings"]}
    return BC


if __name__ == "__main__":
    main()
