#!/usr/bin/env python3
"""Galata identity pass on the shipped layout (game/assets/world/istanbul_galata/istanbul_galata_layout.json).

Run from the repo root:  python3 assets_src/world/tracks/istanbul_galata/place_identity.py [--dry]

Why a pass and not a regeneration: build_layout.py draws buildings, signs and street props from one random stream, so changing the
building pool would move every other placement (same reasoning as istanbul_dolapdere/place_identity.py). The shipped Galata streets
are mostly the first-generation market shophouses (bld_market_01_a/b, 02_a/b): flat plaster boxes with little relief. This pass keeps
the layout and, deterministically (no random stream, every choice is a function of the order along the street), swaps market blocks
for the richer 19th-century stone apartment blocks of the modular Istanbul kit (rusticated ground floor, cast-iron balconies,
cornices, shutters), with the same pose (position, yaw, side, row):
  bankalar (the banks street): most market blocks;  kule and kaldirim: about every second one;  rihtim and pazar: untouched
  (waterfront warehouses and the market keep their own feel).  Wood row houses (ahsap) and yali blocks are never swapped.
For each candidate the free room along the street is measured against every other footprint (rectangle overlap test in plan), and
the replacement must fit: no overlap with a neighbour that did not already overlap, front corners no closer to the centreline than the
old block's (curves), depth within the plot (not deeper than the old block unless free room behind). Types rotate so no type repeats
within the last two swapped blocks of a side. Second row (LOD2-only) blocks are swapped in the same proportion for consistency.
Signs and facade air-conditioners that belonged to a swapped first-row block are replaced by Galata's own sign assets (the district's
sign_box / sign_blade pools of its config) on the new block's anchors, uniformly scaled into the shop bay like Taksim does, and
the matching neon fill lights move with them. Props standing inside a new, wider footprint (lane-wall air-conditioners) are dropped.
Idempotent: it refuses to run when a swapped-in type is already in the layout (git checkout the layout first).
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
GAL = os.path.join(REPO, "game", "assets", "world", "istanbul_galata")
LAYOUT = os.path.join(GAL, "istanbul_galata_layout.json")
CENTRE = os.path.join(GAL, "istanbul_galata_centerline.json")
CONFIG = os.path.join(REPO, "assets_src", "world", "tracks", "configs", "istanbul_galata.json")
TAKSIM_CONFIG = os.path.join(REPO, "assets_src", "world", "tracks", "configs", "istanbul_taksim.json")
BCAT = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit", "catalog.json")
PROP_CATS = ["istanbul_maslak", "istanbul_bogaz"]       # the config's extra_prop_catalogs (sign assets)
BLD_DIR = "assets_src/world/kit_buildings/out/"

# per district: share of the market blocks swapped (every `every`-th candidate that has a fitting type; 1 = all that fit) and the rotation
# of replacement types. Ordered richest first inside the rotation start offset. Narrow cobbled streets (kule, kaldirim) use the
# lower and narrower types only (no 7-storey towers next to the Galata tower's 3-storey lanes).
PLAN = {
    "bankalar": {"every": 1, "rot": ["bld_tk_a1", "bld_ns_a2", "bld_ns_a1", "bld_tk_a2", "bld_apt_a1", "bld_tk_a3", "bld_ns_a4",
                                      "bld_dd_g2", "bld_ns_a3", "bld_dd_g1"]},
    "kule": {"every": 2, "rot": ["bld_apt_a1", "bld_dd_g2", "bld_tk_a2", "bld_ns_a4", "bld_ns_a2", "bld_dd_g1"]},
    "kaldirim": {"every": 2, "rot": ["bld_dd_g2", "bld_apt_a1", "bld_ns_a4", "bld_tk_a2", "bld_ns_a2", "bld_tk_a1"]},
}
SWAP_DISTRICTS = tuple(PLAN)
MARKET = ("bld_market_01_a", "bld_market_01_b", "bld_market_02_a", "bld_market_02_b")
NEW = sorted({t for p in PLAN.values() for t in p["rot"]})
CORNER_SLACK_M = 0.3
DEPTH_SLACK_M = 0.5


def local_to_world(base, yaw, lp):
    s, c = math.sin(yaw), math.cos(yaw)
    return [base[0] + c * lp[0] + s * lp[2], base[1] + lp[1], base[2] - s * lp[0] + c * lp[2]]


def world_to_local(base, yaw, p):
    s, c = math.sin(yaw), math.cos(yaw)
    dx, dz = p[0] - base[0], p[2] - base[2]
    return dx * c - dz * s, p[1] - base[1], dx * s + dz * c


def rect(b, w=None, d=None):
    """Plan footprint of a building record (facade centre at the position, body towards -local z): 4 corners, front pair first."""
    w = b["width_m"] if w is None else w
    d = b["depth_m"] if d is None else d
    out = []
    for lx, lz in ((-w / 2, 0.0), (w / 2, 0.0), (w / 2, -d), (-w / 2, -d)):
        p = local_to_world(b["position"], b["yaw"], (lx, 0.0, lz))
        out.append((p[0], p[2]))
    return out


def overlap(a, b):
    """Separating-axis test on two convex quads: True when they overlap (touching is not an overlap)."""
    for poly in (a, b):
        for i in range(4):
            x1, y1 = poly[i]
            x2, y2 = poly[(i + 1) % 4]
            nx, ny = y1 - y2, x2 - x1
            n = math.hypot(nx, ny)
            nx, ny = nx / n, ny / n
            pa = [p[0] * nx + p[1] * ny for p in a]
            pb = [p[0] * nx + p[1] * ny for p in b]
            if max(pa) <= min(pb) or max(pb) <= min(pa):
                return False
    return True


def lcg(seed):
    st = [(seed * 2654435761 + 12345) & 0x7FFFFFFF]

    def nxt():
        st[0] = (st[0] * 1103515245 + 12345) & 0x7FFFFFFF
        return (st[0] >> 8) / float(0x7FFFFF)
    for _ in range(4):
        nxt()
    return nxt


def hexcol(c):
    return "#%02X%02X%02X" % tuple(int(round(v * 255)) for v in c)


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(LAYOUT, encoding="utf-8"))
    cl = json.load(open(CENTRE, encoding="utf-8"))
    cfg = json.load(open(CONFIG, encoding="utf-8"))["layout"]
    fit_cfg = json.load(open(TAKSIM_CONFIG, encoding="utf-8"))["layout"]["sign_fit"]
    bcat = {b["id"]: b for b in json.load(open(BCAT, encoding="utf-8"))["buildings"]}
    pcat, pdir = {}, {}
    for t in PROP_CATS:
        base = "assets_src/world/tracks/%s/props_out/" % t
        for p in json.load(open(os.path.join(REPO, base, "catalog.json"), encoding="utf-8"))["items"]:
            pcat[p["id"]] = p
            pdir[p["id"]] = base
    ins = layout["instances"]
    if any(x.get("asset") in NEW and x["kind"].startswith("building") for x in ins):
        raise SystemExit("swapped-in types are already in the layout: run on the shipped layout (git checkout the layout first)")
    assert all(n in bcat for n in NEW)
    cp = [(s["pos"][0], s["pos"][2]) for s in cl["samples"]]

    def cdist(p):
        return min(math.hypot(p[0] - q[0], p[1] - q[1]) for q in cp)

    def corner_clear(b, w):
        r = rect(b, w, None)
        return min(cdist(r[0]), cdist(r[1]))

    R = {i: rect(x) for i, x in enumerate(ins) if x["kind"].startswith("building")}
    base_ov = set()
    keys = sorted(R)
    for a, i in enumerate(keys):
        for j in keys[a + 1:]:
            if overlap(R[i], R[j]):
                base_ov.add((i, j))
                base_ov.add((j, i))
    report = {"first_row": {}, "second_row": {}, "types": {}, "signs_removed": 0, "signs_added": 0, "blades_added": 0, "ac_removed": 0,
              "inside_props_dropped": 0, "lights_moved": 0, "lights_removed": 0}

    def fits(i, x, t, first_row):
        nb = bcat[t]
        w, d = nb["width"], nb["depth"]
        nr = rect(x, w, d)
        for j in R:
            if j == i or (i, j) in base_ov:
                continue
            if first_row and ins[j]["kind"] != "building":
                continue                                           # the LOD2-only filler behind is checked through the depth rule
            if overlap(nr, R[j]):
                return False
        if first_row:
            if corner_clear(x, w) < corner_clear(x, x["width_m"]) - CORNER_SLACK_M:
                return False
            if d > x["depth_m"] + 0.01:                            # deeper than the old block: only with free room behind it
                for j in R:
                    if j != i and (i, j) not in base_ov and ins[j]["kind"] == "building_lod2_only" and overlap(rect(x, w, d - DEPTH_SLACK_M), R[j]):
                        return False
        return True

    swap = {}                                                    # index -> new asset
    for row_kind, first_row in (("building", True), ("building_lod2_only", False)):
        for dname in SWAP_DISTRICTS:
            plan = PLAN[dname]
            for side in ("left", "right"):
                cand = sorted((x["s_offset_m"], i) for i, x in enumerate(ins)
                              if x["kind"] == row_kind and x["district"] == dname and x["side"] == side and x["asset"] in MARKET)
                recent = []
                taken = 0
                for k, (_, i) in enumerate(cand):
                    x = ins[i]
                    ok = [t for t in plan["rot"] if fits(i, x, t, first_row)]
                    if not ok:
                        continue
                    if plan["every"] > 1 and taken % plan["every"] != 0:
                        taken += 1                                 # a skipped block still counts: every other candidate that could fit
                        continue
                    taken += 1
                    prefer = [t for t in ok if t not in recent[-2:]] or [t for t in ok if t != (recent[-1] if recent else None)]
                    if not prefer:                                   # only the type just used fits: leave the market block, no runs of one type
                        recent.append(None)
                        continue
                    start = (len(recent) * 3 + (0 if side == "left" else 4)) % len(plan["rot"])
                    order = plan["rot"][start:] + plan["rot"][:start]
                    use = {t: recent.count(t) for t in plan["rot"]}
                    t = min((t for t in order if t in prefer), key=lambda t: (use[t], order.index(t)))
                    swap[i] = t
                    recent.append(t)
                    R[i] = rect(x, bcat[t]["width"], bcat[t]["depth"])
                    key = "first_row" if first_row else "second_row"
                    report[key].setdefault(dname, {})
                    report[key][dname][t] = report[key][dname].get(t, 0) + 1
                    report["types"][t] = report["types"].get(t, 0) + 1

    # ---- props of the swapped first-row blocks: box / blade signs and facade air-conditioners on the old facade plane
    props = [(j, x) for j, x in enumerate(ins) if x["kind"] == "prop"]
    drop = set()
    removed_signs = []                                           # (record) for the neon fills
    for i, t in swap.items():
        b = ins[i]
        if b["kind"] != "building":
            continue
        for j, p in props:
            if p["side"] != b["side"] or j in drop:
                continue
            lx, ly, lz = world_to_local(b["position"], b["yaw"], p["position"])
            if abs(lx) > b["width_m"] / 2 + 0.2 or not (-1.0 <= lz <= 1.8):
                continue
            if p.get("sign") and not p.get("rooftop"):
                drop.add(j)
                removed_signs.append(p)
                report["signs_removed"] += 1
            elif p["asset"] == "street_ac_unit" and ly > 1.0:
                drop.add(j)
                report["ac_removed"] += 1
    # props that would end up inside a new, wider / deeper footprint (lane-wall air-conditioners, wall glow)
    for i, t in swap.items():
        b = ins[i]
        nb = bcat[t]
        for j, p in props:
            if j in drop or p["category"] not in ("street_wall", "street_far") or p["asset"] in ("street_glow_pool", "street_alley_floor"):
                continue
            lx, ly, lz = world_to_local(b["position"], b["yaw"], p["position"])
            if abs(lx) < nb["width"] / 2 + 0.1 and -nb["depth"] - 0.1 < lz < -0.05 and ly < nb["height"]:
                drop.add(j)
                report["inside_props_dropped"] += 1

    # ---- rebuild the swapped instances, then put signs on the new anchors
    sign_p = {int(k): v for k, v in cfg["sign_p"].items()}
    dist_ids = {v: int(k) for k, v in cfg["districts"].items()}
    new_props, new_signs = [], []                                # new_signs: (area, pos, yaw, kind, colour, district, s0)
    pool_box, pool_blade = cfg["sign_box"], cfg["sign_blade"]
    for i, t in sorted(swap.items()):
        b = ins[i]
        nb = bcat[t]
        b["asset"] = t
        b["file"] = BLD_DIR + t + ".glb"
        b["height_m"] = nb["height"]
        b["width_m"] = nb["width"]
        b["depth_m"] = nb["depth"]
        if b["kind"] == "building":
            b["storeys"] = nb["storeys"]
        else:
            b["tris_lod2"] = nb["tris"]["LOD2"]
            continue
        d = b["district"]
        r = lcg(int(round(b["s_offset_m"] * 10.0)) + (7 if b["side"] == "left" else 13))
        prob = sign_p[dist_ids[d]]
        pool = pool_box[str(dist_ids[d])]
        fit = fit_cfg["bays"].get(t)
        for an in nb["anchors"]:
            ax, ay, az = an["position"]
            if an["name"].startswith("anchor_sign"):
                if r() >= prob:
                    continue
                asset = pool[int(r() * len(pool)) % len(pool)]
                wide = pcat[asset]["size"][0]
                sc = 1.0
                if fit:
                    free = fit["free"][min(int(an["name"].split("_")[-1]) - 1, len(fit["free"]) - 1)]
                    fitw = free - 0.3
                    if fitw / wide < 0.5:
                        small = [a for a in pool if pcat[a]["size"][0] < 5.0]
                        if small:
                            asset = small[int(round(b["s_offset_m"])) % len(small)]
                            wide = pcat[asset]["size"][0]
                    fz = fit.get("z", fit_cfg["fascia_z"])
                    sc = min(fitw / wide, (fit["gh"] + 0.05 - fz) / pcat[asset]["size"][1], fit_cfg["max_scale"])
                    ay = fz
                if abs(ax) + wide * sc / 2 > nb["width"] / 2 - 0.5:
                    continue
                pos = local_to_world(b["position"], b["yaw"], [ax, ay, az])
                p = pcat[asset]
                rec = {"kind": "prop", "asset": asset, "file": pdir[asset] + p["file"], "position": [round(v, 3) for v in pos],
                       "yaw": b["yaw"], "district": d, "side": b["side"], "s_offset_m": round(b["s_offset_m"] + ax + nb["width"] / 2, 2),
                       "category": "sign", "tris_lod0": p["tris"], "tris_lod1": p.get("lod1_tris"), "materials": len(p["materials"]),
                       "sign": True}
                if sc != 1.0:
                    rec["scale"] = round(sc, 3)
                new_props.append(rec)
                new_signs.append((p["size"][0] * p["size"][1], pos, b["yaw"], "box", hexcol(p["lights"][0]["color"]) if p.get("lights") else "#FFFFFF", d,
                                  b["s_offset_m"]))
                report["signs_added"] += 1
            elif an["name"].startswith("anchor_blade"):
                if r() >= prob:
                    continue
                asset = pool_blade[int(r() * len(pool_blade)) % len(pool_blade)]
                flip = r() < 0.5
                yaw = b["yaw"] + (math.pi if flip else 0.0)
                pos = local_to_world(b["position"], b["yaw"], [ax, ay, az])
                if flip:
                    pos = [pos[0] + math.sin(b["yaw"]) * 1.4, pos[1], pos[2] + math.cos(b["yaw"]) * 1.4]
                p = pcat[asset]
                new_props.append({"kind": "prop", "asset": asset, "file": pdir[asset] + p["file"], "position": [round(v, 3) for v in pos],
                                  "yaw": round(yaw, 5), "district": d, "side": b["side"],
                                  "s_offset_m": round(b["s_offset_m"] + ax + nb["width"] / 2, 2), "category": "sign", "tris_lod0": p["tris"],
                                  "tris_lod1": p.get("lod1_tris"), "materials": len(p["materials"]), "sign": True, "flipped": flip})
                new_signs.append((2.6 * 1.4, pos, yaw, "blade", hexcol(p["lights"][0]["color"]), d, b["s_offset_m"]))
                report["blades_added"] += 1

    # ---- neon fill lights: drop the ones that lit a removed sign, give the same number to the largest new signs
    keep, gone = [], 0
    spots = []
    for p in removed_signs:
        kind = "blade" if "blade" in p["asset"] else "box"
        off = (0.0, 0.0, 0.8) if kind == "blade" else (0.0, 0.5, 0.6)
        spots.append(local_to_world(p["position"], p["yaw"], off))
    for l in layout["lights"]:
        if l["source"] == "neon_fill" and any(math.dist(l["position"], s) < 0.5 for s in spots):
            gone += 1
            continue
        keep.append(l)
    report["lights_removed"] = gone
    for area, pos, yaw, kind, col, d, s0 in sorted(new_signs, key=lambda m: -m[0])[:gone]:
        off = (0.0, 0.0, 0.8) if kind == "blade" else (0.0, 0.5, 0.6)
        fp = local_to_world(pos, yaw, off)
        keep.append({"type": "omni", "source": "neon_fill", "district": d, "position": [round(v, 3) for v in fp], "direction": None, "color": col,
                     "energy": 2.0, "range": 12.0 if kind == "box" else 10.0, "shadows": False, "s_offset_m": round(s0, 2)})
        report["lights_moved"] += 1
    layout["lights"] = keep
    ins[:] = [x for j, x in enumerate(ins) if j not in drop] + new_props
    print(json.dumps(report, indent=1))
    if dry:
        return
    with open(LAYOUT, "w", encoding="utf-8", newline="") as fh:
        fh.write(json.dumps(layout, separators=(",", ":"), ensure_ascii=False))


if __name__ == "__main__":
    main()
