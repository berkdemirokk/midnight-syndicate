"""Yildirim street depth (lane D, 2026-12-08): the start straight read as one straight canyon next to the concept
(docs/art/refs_local/districts/07_Yildirim.png). This pass breaks the two building lines without touching the road:

  - setbacks: some first-row blocks step back 1.5-4 m from the building line, their signs, wall props and shop lights
    with them, so the walls of the street are no longer one plane;
  - side alleys: four first-row blocks on the start straight are taken out and the dressing of an existing side lane of
    the generator (layout s 282.8 left: alley floor, wall lamps and glows, cables, AC units, bins, the LOD2 block that
    closes it) is copied into each gap, stretched to its width.

The road, centreline, kerb barrier and racing data are unchanged. Reads the generator output
(layout_out/istanbul_yildirim_layout.json, never edited) and writes the shipped game copy, so it can be run again:
  py -3.10 assets_src/world/tracks/istanbul_yildirim/place_depth.py
"""
import copy
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
SRC = os.path.join(HERE, "layout_out", "istanbul_yildirim_layout.json")
DST = os.path.join(ROOT, "game", "assets", "world", "istanbul_yildirim", "istanbul_yildirim_layout.json")

# (side, s of the block, metres back). Kept clear of the hero terraces (s 84-110), the bakeries and the Shato block.
# depths x1.6 in round 3: 2-3.5 m read only faintly down the race view (lead review 2026-12-08)
SETBACKS = [("left", 48.2, 4.8), ("left", 93.5, 3.2), ("left", 150.2, 5.6), ("left", 183.9, 3.2), ("left", 257.7, 4.8),
            ("right", 54.3, 4.8), ("right", 124.9, 4.0), ("right", 165.1, 5.6), ("right", 226.6, 3.2), ("right", 280.4, 4.8)]
ALLEYS = [("left", 120.6), ("right", 138.8), ("left", 231.4), ("right", 198.2)]
LANE_SRC = ("left", 282.81)       # the generator lane copied into each gap
ATTACHED = ("sign", "street_wall")  # prop categories that hang on a facade and move with it
S_NEAR = 9.0


def yaw_axes(yaw):
    """Front (toward the road) and along-street axes of a block in plan (x, z)."""
    return (math.sin(yaw), math.cos(yaw)), (math.cos(yaw), -math.sin(yaw))


def local(p, origin, yaw):
    f, u = yaw_axes(yaw)
    dx, dz = p[0] - origin[0], p[2] - origin[2]
    return dx * u[0] + dz * u[1], dx * f[0] + dz * f[1]


def world(x, z, origin, yaw):
    f, u = yaw_axes(yaw)
    return origin[0] + u[0] * x + f[0] * z, origin[2] + u[1] * x + f[1] * z


_taken = set()


def first_row(inst, side, s):
    """The first-row block nearest to s on that side (within S_NEAR), never the SHATO block or a block used already.
    Nearest, not exact: the road rebuild of 2026-12-08 (three lanes, sweepers) re-drew the rows, so the s targets are
    places on the street, not ids of blocks."""
    cand = [i for i in inst if i["kind"] == "building" and i["side"] == side and abs(i["s_offset_m"] - s) < S_NEAR
            and not i.get("fixed_sign") and not i.get("fixed") and id(i) not in _taken]
    if not cand:
        raise SystemExit("no first-row block near %s %.1f" % (side, s))
    b = min(cand, key=lambda i: abs(i["s_offset_m"] - s))
    _taken.add(id(b))
    return b


def on_facade(item, b, out_max=3.5):
    """True when a prop or light hangs on the front of block b: inside its width, within out_max of the facade."""
    x, z = local(item["position"], b["position"], b["yaw"])
    return abs(x) <= b["width_m"] / 2 + 0.3 and -1.0 < z < out_max


def main():
    lay = json.load(open(SRC, encoding="utf-8"))
    inst = lay["instances"]
    lights = lay["lights"]
    moved = 0
    for side, s, back in SETBACKS:
        b = first_row(inst, side, s)
        f, _ = yaw_axes(b["yaw"])
        followers = [i for i in inst if i["kind"] == "prop" and i["side"] == side and i.get("category") in ATTACHED and on_facade(i, b)]
        followers += [l for l in lights if l["source"] == "neon_fill" and on_facade(l, b)]
        for it in [b] + followers:
            it["position"][0] = round(it["position"][0] - f[0] * back, 3)
            it["position"][2] = round(it["position"][2] - f[1] * back, 3)
        b["setback_m"] = back
        moved += len(followers)

    # the source lane in its own frame: F = floor centre less 0.25 m toward the road, the block that closes it
    # the 14 m cable sets do not stretch: left out
    src_floor = min((i for i in inst if i["asset"] == "street_alley_floor" and i["side"] == LANE_SRC[0]),
                    key=lambda i: abs(i["s_offset_m"] - LANE_SRC[1]))
    lane_s = src_floor["s_offset_m"]
    lane = [i for i in inst if i["kind"] == "prop" and i["side"] == LANE_SRC[0] and abs(i["s_offset_m"] - lane_s) < 0.05 and i.get("street")
            and i["asset"] != "street_cables_hang"]
    floor = next(i for i in lane if i["asset"] == "street_alley_floor")
    yaw_s = floor["yaw"]
    fs, _ = yaw_axes(yaw_s)
    F_s = [floor["position"][0] - fs[0] * 0.25, floor["position"][1], floor["position"][2] - fs[1] * 0.25]
    end = min((i for i in inst if i.get("lane_end") and i["side"] == LANE_SRC[0]), key=lambda i: abs(i["s_offset_m"] - lane_s))
    lane.append(end)
    # gap of the source lane between its two first-row blocks
    srow = sorted((i for i in inst if i["kind"] == "building" and i["side"] == LANE_SRC[0]), key=lambda i: i["s_offset_m"])
    before = max((i for i in srow if i["s_offset_m"] < lane_s), key=lambda i: i["s_offset_m"])
    after = min((i for i in srow if i["s_offset_m"] > lane_s), key=lambda i: i["s_offset_m"])
    gw_s = (after["s_offset_m"] - after["width_m"] / 2) - (before["s_offset_m"] + before["width_m"] / 2)

    removed = []
    removed_kinds = {}
    added = []
    for side, s in ALLEYS:
        b = first_row(inst, side, s)
        hangers = [i for i in inst if i["kind"] == "prop" and i["side"] == side and i.get("category") in ATTACHED and on_facade(i, b)]
        lit = [l for l in lights if l["source"] == "neon_fill" and on_facade(l, b)]
        row = sorted((i for i in inst if i["kind"] == "building" and i["side"] == side), key=lambda i: i["s_offset_m"])
        k = row.index(b)
        prev, nxt = row[k - 1], row[k + 1]
        lo = prev["s_offset_m"] + prev["width_m"] / 2
        hi = nxt["s_offset_m"] - nxt["width_m"] / 2
        gw = hi - lo
        # along-street axis of the block runs with s or against it
        dirn = 1.0 if local(nxt["position"], b["position"], b["yaw"])[0] > 0 else -1.0
        cx = ((lo + hi) / 2 - s) * dirn
        tx, tz = world(cx, 0.0, b["position"], b["yaw"])
        F_t = [tx, b["position"][1], tz]
        for it in [b] + hangers:
            inst.remove(it)
            removed_kinds[it["kind"]] = removed_kinds.get(it["kind"], 0) + 1
        for l in lit:
            lights.remove(l)
        removed.append(b["asset"])
        stretch = gw / gw_s
        for p in lane:
            q = copy.deepcopy(p)
            x, z = local(p["position"], F_s, yaw_s)
            wx, wz = world(x * stretch, z, F_t, b["yaw"])
            q["position"] = [round(wx, 3), round(b["position"][1] + (p["position"][1] - F_s[1]), 3), round(wz, 3)]
            q["yaw"] = round(p["yaw"] - yaw_s + b["yaw"], 5)
            q["side"] = side
            q["s_offset_m"] = round((lo + hi) / 2, 2)
            q["district"] = b["district"]
            q["depth_alley"] = True
            inst.append(q)
            added.append(q["asset"])
        print("alley %s s %.1f: gap %.1f m, %s out, %d hangers and %d lights out, %d lane parts in" % (side, s, gw, b["asset"], len(hangers), len(lit), len(lane)))

    lay.setdefault("checks", {})["depth_pass"] = {"setbacks": len(SETBACKS), "setback_followers": moved, "alleys": len(ALLEYS),
                                                  "alley_parts": len(added), "removed": removed_kinds}
    json.dump(lay, open(DST, "w", encoding="utf-8"), separators=(",", ":"), ensure_ascii=False)
    print("setbacks %d (%d followers), alleys %d (%d parts), wrote %s" % (len(SETBACKS), moved, len(ALLEYS), len(added), DST))


if __name__ == "__main__":
    main()
