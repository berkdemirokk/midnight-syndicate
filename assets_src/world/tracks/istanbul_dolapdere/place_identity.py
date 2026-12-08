#!/usr/bin/env python3
"""Dolapdere identity pass on the shipped layout (game/assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json).

Run from the repo root:  python3 assets_src/world/tracks/istanbul_dolapdere/place_identity.py [--dry]

Why a pass and not a regeneration: build_layout.py draws buildings, signs and street props from one random stream, and the new
variants (bld_dd_f4, f5, g3, in the pool of make_config.py) change the pool length, so a regeneration would move every other
placement. This pass keeps the generated layout and, deterministically (no random stream, every choice is a modulo of the order
along the street), does three things:
  1. swaps a share of the first-row and second-row (LOD2-only) workshop and stone blocks for the new variants with the same pose:
       bld_dd_f1 -> bld_dd_f5 (metalworks), bld_dd_f2 -> bld_dd_f4 (auto-repair), bld_dd_g2 / bld_dd_g1 -> bld_dd_g3 (tyre-shop block).
     The new variants are not wider or deeper than the block they replace (checked), so the corridor clearance and the neighbours
     stay valid (CityBuilder logs pushes; none are expected).
  2. replaces the fascia / blade signs and facade air-conditioners that belonged to the swapped blocks by signs on the new anchors
     (themed names, original text only) and moves the matching neon fill lights;
  3. adds stone retaining wall modules (dd_retaining_wall_4m / _2m, props that existed in the catalog but were never placed) along
     the building line on the long building-free stretches: the steep hairpin exit and the crest / finish terraces.
Idempotent: it starts from the layout as shipped and refuses to run twice (the new variants must not be in it yet).
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
LAYOUT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "istanbul_dolapdere_layout.json")
CENTRE = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "istanbul_dolapdere_centerline.json")
BCAT = os.path.join(REPO, "game", "assets", "world", "yildirim", "kit", "catalog.json")
PCAT = os.path.join(REPO, "game", "assets", "world", "istanbul_dolapdere", "catalog.json")
PROP_DIR = "assets_src/world/tracks/istanbul_dolapdere/props_out/"
BLD_DIR = "assets_src/world/kit_buildings/out/"
SIGN_P = {"irmak": 0.9, "viraj": 0.6, "yokus": 0.8, "inis": 0.7}      # config layout.sign_p per district
NEW = ("bld_dd_f4", "bld_dd_f5", "bld_dd_g3")
# (old block, new block, keep 1 in `every`, remainder) taken over the blocks of that type in street order, per row
SWAPS = [("bld_dd_f1", "bld_dd_f5", 3, 1), ("bld_dd_f2", "bld_dd_f4", 2, 0), ("bld_dd_g2", "bld_dd_g3", 2, 1), ("bld_dd_g1", "bld_dd_g3", 5, 2)]
SIGNS_F4_WIDE = ["sign_box_dd_gunes_rot_balans_8m", "sign_box_dd_kirmizi_cekic_kaporta_8m", "sign_box_dd_sazlidere_oto_elektrik_8m",
                 "sign_box_dd_arslantas_egzoz_8m"]
SIGNS_F4_PAIR = ["sign_box_dd_bereket_lastik_4m", "sign_box_dd_dereboyu_bakkal_4m"]
SIGNS_F5_BIG = ["sign_box_dd_nalbant_kaynak_atolyesi_8m", "sign_box_dd_karakus_yedek_parca_8m", "sign_box_dd_yesilvadi_oto_yedek_8m"]
SIGN_F5_SMALL = "sign_box_dd_bereket_lastik_4m"
SIGN_G3 = "sign_box_dd_bereket_lastik_4m"
BLADES = ["sign_blade_eczane_sefa", "sign_blade_berber_sinan_abi", "sign_blade_kuafor_nergis", "sign_blade_terzi_hatice"]
CANOPY = 1.45
# retaining walls: (side, s0, s1, asset); the gaps are the building-free runs of the shipped layout (see place_walls)
# Since the three-lane rebuild (2026-12-08) the runs are found, not listed: every first-row gap of at least WALL_GAP_MIN_M on a
# side; the tall 4 m module on the hairpin (viraj), the 2 m one elsewhere. The listed runs of the 9 m road were the same rule.
WALL_GAP_MIN_M = 17.0


def wall_runs(ins):
    runs = []
    for side in ("left", "right"):
        b = sorted((i["s_offset_m"] - i["width_m"] / 2, i["s_offset_m"] + i["width_m"] / 2, i["district"]) for i in ins
                   if i["kind"] == "building" and i["side"] == side)
        for p, n in zip(b, b[1:]):
            if n[0] - p[1] >= WALL_GAP_MIN_M:
                runs.append((side, round(p[1], 1), round(n[0], 1), "dd_retaining_wall_4m" if p[2] == "viraj" else "dd_retaining_wall_2m"))
    return runs
WALL_L, WALL_GAP = 8.06, 0.15
WALL_MIN_ROAD_M = 9.2          # wall front plane (base, with batter) to the centreline (7.4 on the 9 m road, + the 1.8 m wider half)
WALL_MIN_OTHER_LEG_M = 9.0     # to any road sample more than 45 m away along the lap (other leg of the hairpin)


def lcg(seed):
    """Tiny linear congruential stream seeded per block: no global random state, the result does not depend on the order of the loop."""
    st = [(seed * 2654435761 + 12345) & 0x7FFFFFFF]

    def nxt():
        st[0] = (st[0] * 1103515245 + 12345) & 0x7FFFFFFF
        return (st[0] >> 8) / float(0x7FFFFF)
    for _ in range(4):
        nxt()
    return nxt


def local_to_world(base, yaw, lp):
    s, c = math.sin(yaw), math.cos(yaw)
    return [base[0] + c * lp[0] + s * lp[2], base[1] + lp[1], base[2] - s * lp[0] + c * lp[2]]


def world_to_local(base, yaw, p):
    s, c = math.sin(yaw), math.cos(yaw)
    dx, dz = p[0] - base[0], p[2] - base[2]
    return dx * c - dz * s, p[1] - base[1], dx * s + dz * c


def main():
    dry = "--dry" in sys.argv
    layout = json.load(open(LAYOUT, encoding="utf-8"))
    cl = json.load(open(CENTRE, encoding="utf-8"))
    bcat = {b["id"]: b for b in json.load(open(BCAT, encoding="utf-8"))["buildings"]}
    pcat = {p["id"]: p for p in json.load(open(PCAT, encoding="utf-8"))["items"]}
    ins = layout["instances"]
    RUNS = wall_runs(ins)   # before any swap: the gaps of the generated rows
    if any(x.get("identity_swap") for x in ins):
        raise SystemExit("already applied: run on the shipped layout (git checkout the layout first)")
    if any(x.get("kind") == "prop" and x.get("asset", "").startswith("dd_retaining_wall") for x in ins):
        raise SystemExit("already applied (retaining walls in the layout)")
    # a layout regenerated after the variants joined the make_config pool (three-lane rebuild 2026-12-08) already has them
    # with their own signs from the generator: then only the retaining walls (step 5) are added
    regenerated = any(x.get("asset") in NEW for x in ins)
    names = ["irmak", "viraj", "yokus", "inis"]
    S, E, SP, LAP = cl["samples"], cl["edges"], cl["sample_spacing_m"], cl["lap_length"]
    report = {"swapped_first_row": {}, "swapped_second_row": {}, "signs_removed": 0, "signs_added": 0, "blades_added": 0, "ac_removed": 0,
              "lights_moved": 0, "walls": {}, "skipped_walls": []}

    # ---- 1. choose the blocks to swap (first row, then second row), same pose
    swap = {}                     # instance index -> new asset
    for row_kind in (() if regenerated else ("building", "building_lod2_only")):
        for old, new, every, rem in SWAPS:
            idx = sorted((x["s_offset_m"], i) for i, x in enumerate(ins) if x["kind"] == row_kind and x["asset"] == old)
            ob, nb = bcat[old], bcat[new]
            assert nb["width"] <= ob["width"] + 0.1 and nb["depth"] <= ob["depth"] + 0.1, (old, new)
            chosen = [i for k, (_, i) in enumerate(idx) if k % every == rem]
            for i in chosen:
                swap[i] = new
            key = "swapped_first_row" if row_kind == "building" else "swapped_second_row"
            report[key]["%s->%s" % (old, new)] = "%d of %d" % (len(chosen), len(idx))
    # ---- 2. props that belonged to the swapped first-row blocks: box signs, blades, facade ACs on the facade plane
    props = [(j, x) for j, x in enumerate(ins) if x["kind"] == "prop"]
    drop = set()
    removed_sign_pos = []
    for i, new in swap.items():
        b = ins[i]
        if b["kind"] != "building":
            continue
        for j, p in props:
            lx, ly, lz = world_to_local(b["position"], b["yaw"], p["position"])
            if abs(lx) > b["width_m"] / 2 + 0.2 or not (-1.0 <= lz <= 1.8) or p["side"] != b["side"]:
                continue
            if p.get("sign") or (p["asset"] == "street_ac_unit" and ly > 1.0):
                drop.add(j)
                if p.get("sign"):
                    removed_sign_pos.append(p["position"])
                    report["signs_removed"] += 1
                else:
                    report["ac_removed"] += 1
    # ---- 3. rebuild the swapped instances
    new_props = []
    new_signs_meta = []           # (area, position, yaw, colour, district) for the neon fills
    for i, new in sorted(swap.items()):
        b = ins[i]
        nb = bcat[new]
        b["asset"] = new
        b["identity_swap"] = True
        b["file"] = BLD_DIR + new + ".glb"
        b["height_m"] = nb["height"]
        b["width_m"] = nb["width"]
        b["depth_m"] = nb["depth"]
        if b["kind"] == "building":
            b["storeys"] = nb["storeys"]
        else:
            b["tris_lod2"] = nb["tris"]["LOD2"]
        if b["kind"] != "building":
            continue
        r = lcg(int(round(b["s_offset_m"] * 10.0)))                                          # per-instance, order independent
        prob = SIGN_P[b["district"]]
        anchors = {a["name"]: a["position"] for a in nb["anchors"]}
        placements = []
        if new == "bld_dd_f4":
            if r() < prob:
                if r() < 0.5:
                    placements.append(("anchor_sign_wide", SIGNS_F4_WIDE[int(r() * len(SIGNS_F4_WIDE)) % len(SIGNS_F4_WIDE)]))
                else:
                    placements += [("anchor_sign_01", SIGNS_F4_PAIR[int(r() * 2) % 2]), ("anchor_sign_02", SIGNS_F4_PAIR[int(r() * 2) % 2])]
        elif new == "bld_dd_f5":
            if r() < prob:
                placements.append(("anchor_sign_01", SIGNS_F5_BIG[int(r() * len(SIGNS_F5_BIG)) % len(SIGNS_F5_BIG)]))
            if r() < prob:
                placements.append(("anchor_sign_02", SIGN_F5_SMALL))
        else:
            if r() < prob:
                placements.append(("anchor_sign_01", SIGN_G3))
        for an, asset in placements:
            ax, ay, az = anchors[an]
            wide = pcat[asset]["size"][0]
            if abs(ax) + wide / 2 > nb["width"] / 2 - 0.5:
                continue
            pos = local_to_world([b["position"][0], b["position"][1], b["position"][2]], b["yaw"], [ax, ay, az])
            p = pcat[asset]
            new_props.append({"kind": "prop", "asset": asset, "file": PROP_DIR + p["file"], "position": [round(v, 3) for v in pos],
                              "yaw": b["yaw"], "district": b["district"], "side": b["side"],
                              "s_offset_m": round(b["s_offset_m"] + ax + nb["width"] / 2, 2), "category": "sign", "tris_lod0": p["tris"],
                              "tris_lod1": p.get("lod1_tris"), "materials": len(p["materials"]), "sign": True})
            new_signs_meta.append((p["size"][0] * p["size"][1], pos, b["yaw"], p, b["district"], b["s_offset_m"]))
            report["signs_added"] += 1
        if "anchor_blade_01" in anchors and r() < prob:
            ax, ay, az = anchors["anchor_blade_01"]
            asset = BLADES[int(r() * len(BLADES)) % len(BLADES)]
            flip = r() < 0.5
            yaw = b["yaw"] + (math.pi if flip else 0.0)
            pos = local_to_world(b["position"], b["yaw"], [ax, ay, az])
            if flip:
                pos = [pos[0] + math.sin(b["yaw"]) * 1.4, pos[1], pos[2] + math.cos(b["yaw"]) * 1.4]
            tmpl = next(x for _, x in props if x["asset"] == asset)
            rec = {k: v for k, v in tmpl.items() if k not in ("position", "yaw", "district", "side", "s_offset_m", "flipped")}
            rec.update({"position": [round(v, 3) for v in pos], "yaw": round(yaw, 5), "district": b["district"], "side": b["side"],
                        "s_offset_m": round(b["s_offset_m"] + ax + nb["width"] / 2, 2), "flipped": flip})
            new_props.append(rec)
            report["blades_added"] += 1
    # blades of swapped blocks that sit on the old stone / shed fronts are dropped above only when "sign"; the g3 blade replaces them

    # ---- 4. neon fill lights: drop the ones that sat on removed signs, add the same number on the new signs (largest first)
    lights = layout["lights"]
    keep, gone = [], 0
    for l in lights:
        if l["source"] == "neon_fill" and any(math.dist(l["position"], [pp[0], pp[1] + 0.5 + 0.0, pp[2]]) < 2.0 for pp in removed_sign_pos):
            gone += 1
            continue
        keep.append(l)
    adds = sorted(new_signs_meta, key=lambda m: -m[0])[:gone]
    for area, pos, yaw, p, dist, s0 in adds:
        fp = local_to_world(pos, yaw, (0.0, 0.5, 0.6))
        c = p["lights"][0]["color"] if p.get("lights") else [1, 1, 1]
        keep.append({"type": "omni", "source": "neon_fill", "district": dist, "position": [round(v, 3) for v in fp], "direction": None,
                     "color": "#%02X%02X%02X" % tuple(int(round(v * 255)) for v in c), "energy": 2.0, "range": 12.0, "shadows": False,
                     "s_offset_m": round(s0, 2)})
        report["lights_moved"] += 1
    layout["lights"] = keep
    # ---- 5. retaining walls
    walls = []
    cpos = [(s["pos"][0], s["pos"][2]) for s in S]
    for side, s0, s1, asset in RUNS:
        n = int((s1 - s0 - 1.0) // (WALL_L + WALL_GAP))
        used = n * WALL_L + (n - 1) * WALL_GAP
        start = s0 + 0.5 + 0.5 * (s1 - s0 - 1.0 - used)
        wp = pcat[asset]
        for k in range(n):
            sc = start + WALL_L / 2 + k * (WALL_L + WALL_GAP)
            ia, ib, ic = (min(len(S) - 1, max(0, int(round((sc + d) / SP)))) for d in (-WALL_L / 2, 0.0, WALL_L / 2))
            pa, pc = (E[i]["%s_building" % side] for i in (ia, ic))
            pm = E[ib]["%s_building" % side]
            tx, tz = pc[0] - pa[0], pc[2] - pa[2]
            tl = math.hypot(tx, tz)
            tx, tz = tx / tl, tz / tl
            nx, nz = -tz, tx                                           # candidate normal, then point it at the road
            cx, cz = S[ib]["pos"][0], S[ib]["pos"][2]
            if (cx - pm[0]) * nx + (cz - pm[2]) * nz < 0:
                nx, nz = -nx, -nz
            yaw = math.atan2(nx, nz)
            ok, off = False, 0.0
            while off <= 1.6 and not ok:
                ox, oz = pm[0] - nx * off, pm[2] - nz * off
                ends = [(ox + tx * WALL_L / 2 * q, oz + tz * WALL_L / 2 * q) for q in (-1, 0, 1)]
                dmin = min(math.dist(e, cp) for e in ends for j, cp in enumerate(cpos) if abs(j - ib) * SP < 45.0 or abs(j - ib) * SP > LAP - 45.0)
                dother = min([math.dist(e, cp) for e in ends for j, cp in enumerate(cpos) if 45.0 < abs(j - ib) * SP < LAP - 45.0] or [99.0])
                ok = dmin - 0.3 >= WALL_MIN_ROAD_M and dother >= WALL_MIN_OTHER_LEG_M
                if not ok:
                    off += 0.2
            if not ok:
                report["skipped_walls"].append([side, round(sc, 1), asset, "clearance"])
                continue
            pos = [round(ox, 3), round(pm[1] - 0.02, 3), round(oz, 3)]
            # props that would stand inside the wall (street clutter on the empty stretch) are dropped
            for j, p in props:
                if p["category"] in ("lamp",):
                    continue
                lx, ly, lz = world_to_local(pos, yaw, p["position"])
                if abs(lx) < WALL_L / 2 + 0.3 and -0.9 - wp["size"][2] < lz < 0.5 and ly < wp["size"][1] + 1.0:
                    drop.add(j)
            walls.append({"kind": "prop", "asset": asset, "file": PROP_DIR + wp["file"], "position": pos, "yaw": round(yaw, 5),
                          "district": names[S[ib]["district"]], "side": side, "s_offset_m": round(sc, 2), "category": wp["category"],
                          "tris_lod0": wp["tris"], "tris_lod1": wp.get("lod1_tris"), "materials": len(wp["materials"])})
            report["walls"][asset] = report["walls"].get(asset, 0) + 1
    ins[:] = [x for j, x in enumerate(ins) if j not in drop] + new_props + walls
    report["props_dropped"] = len(drop)
    print(json.dumps(report, indent=1))
    if dry:
        return
    with open(LAYOUT, "w", encoding="utf-8", newline="") as fh:
        fh.write(json.dumps(layout, separators=(",", ":"), ensure_ascii=False))


if __name__ == "__main__":
    main()
