#!/usr/bin/env python3
"""Place the Barcelona street-name plaques in the four Barcelona layouts: python3 place_plaques_bcn.py
For each track and side, walks the first-row buildings along the lap and puts a plaque on the facade edge of one building
about every 60-90 m (seeded gap), alternating the left/right facade edge, 3.5 m above the pavement, standing a few cm off the
wall (the Eixample pilasters, string courses and pier capitals stand 7-12 cm proud, so the plate is offset past them), facing
the road (same yaw as the building: local +Z is the front). Villas are skipped (their front is a low garden wall).
Idempotent: removes earlier plaque instances first. Writes game/assets/world/barcelona_<t>/barcelona_<t>_layout.json and the
same bytes to assets_src/world/tracks/barcelona_<t>/layout_out/ (ship_signs_bcn.py copies that one over the game one).
Layout instance format = the sign props: kind prop, asset, file, position, yaw, district, side, s_offset_m, category, tris,
materials. Category is "facade" (not "sign"): CityBuilder drops "sign" props that overlap a shop sign within 1.5 m of height."""
import json
import math
import os
import random

import plaques_bcn_spec as spec

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
TRACKS = ("eixample", "montjuic", "garraf", "sitges")
GAP = (60.0, 90.0)
# per facade type: (half-width of the wall to the corner, None = bbox width / 2, inset of the plate centre from the facade edge, offset off the wall plane)
# xamfra: the chamfer face is 16 m (a) / 18 m (b) wide, wings run off at 45 degrees
HOST = {
    "bld_bcn_eixample_a": (None, 0.66, 0.10), "bld_bcn_eixample_b": (None, 0.66, 0.10),
    "bld_bcn_eixample_c": (None, 0.66, 0.10), "bld_bcn_eixample_d": (None, 0.66, 0.10),
    "bld_bcn_xamfra_a": (8.0, 0.66, 0.10), "bld_bcn_xamfra_b": (9.0, 0.66, 0.10),
    "bld_bcn_med_white_a": (5.6, 0.50, 0.07), "bld_bcn_med_white_b": (7.8, 0.50, 0.14),   # wall width 11.2 / 15.6 (the bbox adds the 0.55 m eaves)
}
COAST = ("garraf", "sitges")
STREETS = [p[0] for p in spec.PLAQUES if p[3] == "street"]
PROMENADE = [p[0] for p in spec.PLAQUES if p[3] == "promenade"][0]


def plan(track, layout):
    inst = layout["instances"]
    out = []
    bld = [i for i in inst if i["kind"] == "building" and i["asset"] in HOST]
    n = 0
    rng = random.Random("plaques:" + track)
    for side in ("left", "right"):
        row = sorted([b for b in bld if b["side"] == side], key=lambda b: b["s_offset_m"])
        nxt = row[0]["s_offset_m"] + rng.uniform(*GAP) * 0.5 if row else 0.0
        edge = 1 if side == "left" else -1
        last_s = None
        for b in row:
            corner = b["asset"].startswith("bld_bcn_xamfra")   # an Eixample chamfer corner always gets its plaque (30 m after the last)
            if b["s_offset_m"] < nxt and not (corner and (last_s is None or b["s_offset_m"] - last_s >= 30.0)):
                continue
            half, inset, off = HOST[b["asset"]]
            half = b["width_m"] / 2.0 if half is None else half
            x = edge * (half - inset)
            edge = -edge
            yaw = b["yaw"]
            lx, lz = (math.cos(yaw), -math.sin(yaw)), (math.sin(yaw), math.cos(yaw))
            px = b["position"][0] + lx[0] * x + lz[0] * off
            pz = b["position"][2] + lx[1] * x + lz[1] * off
            py = b["position"][1] + spec.MOUNT_Z - spec.PLAQUE_H / 2.0
            if track in COAST and n % 3 == 2:
                pid = PROMENADE
            else:
                pid = STREETS[(n * 3 + (TRACKS.index(track) * 2)) % len(STREETS)]
            n += 1
            aid = spec.asset_id(pid)
            out.append({"kind": "prop", "asset": aid,
                        "file": "assets_src/world/kit_barcelona/plaques_out/prop_%s.glb" % aid,
                        "position": [round(px, 3), round(py, 3), round(pz, 3)], "yaw": yaw, "district": b["district"],
                        "side": side, "s_offset_m": b["s_offset_m"], "category": "facade", "tris_lod0": 24,
                        "tris_lod1": None, "materials": 1, "plaque": True, "host": b["asset"]})
            nxt = b["s_offset_m"] + rng.uniform(*GAP)
            last_s = b["s_offset_m"]
    return out


def main():
    for t in TRACKS:
        gp = os.path.join(REPO, "game", "assets", "world", "barcelona_" + t, "barcelona_%s_layout.json" % t)
        lay = json.load(open(gp, encoding="utf-8"))
        lay["instances"] = [i for i in lay["instances"] if not str(i.get("asset", "")).startswith("sign_bcn_plaque_")]
        new = plan(t, lay)
        lay["instances"].extend(new)
        txt = json.dumps(lay, separators=(",", ":"))
        for p in (gp, os.path.join(REPO, "assets_src", "world", "tracks", "barcelona_" + t, "layout_out", "barcelona_%s_layout.json" % t)):
            with open(p, "w", encoding="utf-8", newline="") as f:
                f.write(txt)
        print(t, len(new), "plaques", sum(1 for p in new if p["side"] == "left"), "left", sum(1 for p in new if p["side"] == "right"), "right")


main()
