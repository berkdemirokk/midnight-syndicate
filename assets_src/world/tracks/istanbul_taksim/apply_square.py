"""Patches the shipped Taksim layout with the meydan city square (idempotent; run after build_layout.py, from the repo root):

  python3 assets_src/world/tracks/istanbul_taksim/apply_square.py

build_layout.py has no option to keep one side of a span free of buildings, so the square is applied to the finished
game/assets/world/istanbul_taksim/istanbul_taksim_layout.json:
  1. removes the left-side meydan buildings between the two kept corner blocks (s 1915..2030, first row and the LOD2-only
     rows behind them) and the shop signs / street details / alley props that hung on their fronts (s 1903..2032.5);
  2. inserts the square props of assets_src/world/kit_landmarks/build_taksim_square.py (apron tiles, monument, tram line,
     tram car, lamp standards, benches, tree planters), flagged "square": true, and re-inserts the removed blocks as a
     backdrop on the far side of the square (same assets, front-on to the plaza);
  3. adds two accent spot lights on the monument.
The road, centreline and road GLB are not touched. The square plan (taksim_square_plan.py) is the single source of positions.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import taksim_square_plan as plan  # noqa: E402

# the shipped layout, and its source (tools/ship_world.py copies layout_out over the shipped file: patch both, or a ship would undo the square)
LAYOUTS = [os.path.join(plan.REPO, "assets_src", "world", "tracks", "istanbul_taksim", "layout_out", "istanbul_taksim_layout.json"),
           os.path.join(plan.REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_layout.json")]
REPORT = os.path.join(plan.REPO, "game", "assets", "world", "kits", "landmarks", "landmark_taksim_square_report.json")
KIT = "game/assets/world/kits/istanbul/"
BLD_REMOVE_S = (1916.5, 2048.4)  # re-measured on the 2026-12-08 layout (was 1915..2046)
PROP_REMOVE_S = (plan.PLAZA_S0 - 0.5, plan.PLAZA_S1)
PROP_REMOVE_CATS = ("sign", "street", "street_far", "street_wall")


def rnd(x, n=3):
    return round(float(x), n)


ROAD_HALF_M = 6.3  # make_config.py ROAD_W / 2
ROAD_CLEAR_M = 0.5  # a building box must stay this far outside the road edge


def _over_road(inst):
    """True for a building whose footprint box (front at its origin, body back along -local Z) reaches the road. The
    12.6 m road of 2026-12-08 put one rear-row block of the south apron turn over the asphalt (world AO bake: 65 faces
    under occluder boxes); build_layout.py checks the first row only."""
    if inst.get("kind") not in ("building", "building_lod2_only"):
        return False
    x, _y, z = inst["position"]
    yaw = inst["yaw"]
    w, d = float(inst.get("width_m") or 10.0) / 2.0, float(inst.get("depth_m") or 15.0)
    fx, fz, lx, lz = math.sin(yaw), math.cos(yaw), math.cos(yaw), -math.sin(yaw)
    lim = ROAD_HALF_M + ROAD_CLEAR_M
    for smp in plan.SAMPLES:
        dx, dz = smp["pos"][0] - x, smp["pos"][2] - z
        if abs(dx) > 80.0 or abs(dz) > 80.0:
            continue
        u, v = dx * lx + dz * lz, dx * fx + dz * fz
        if math.hypot(max(abs(u) - w, 0.0), max(-d - v, 0.0, v)) < lim:
            return True
    return False


def patch(layout_path):
    lay = json.load(open(layout_path, encoding="utf-8"))
    rep = json.load(open(REPORT, encoding="utf-8"))["assets"]
    inst = [i for i in lay["instances"] if not i.get("square")]
    lights = [lt for lt in lay["lights"] if lt.get("source") != "square_accent"]
    first_row = {}
    for i in inst:
        if i["kind"] == "building" and i["asset"] not in first_row:
            first_row[i["asset"]] = i
    kept, removed = [], {"building": 0, "building_lod2_only": 0, "prop": 0}
    for i in inst:
        if i.get("district") == "meydan" and i.get("side") == "left":
            s = float(i["s_offset_m"])
            if i["kind"] in ("building", "building_lod2_only") and BLD_REMOVE_S[0] <= s <= BLD_REMOVE_S[1]:
                removed[i["kind"]] += 1
                continue
            if i["kind"] == "prop" and i.get("category") in PROP_REMOVE_CATS and PROP_REMOVE_S[0] <= s <= PROP_REMOVE_S[1]:
                removed["prop"] += 1
                continue
        kept.append(i)

    def prop(asset, origin, yaw, cat, s, extra=None):
        r = rep[asset]
        rec = {"kind": "prop", "asset": "taksim_square_" + asset, "file": KIT + "prop_taksim_square_%s.glb" % asset,
               "position": [rnd(origin[0]), rnd(origin[1]), rnd(origin[2])], "yaw": rnd(yaw, 5), "district": "meydan",
               "side": "left", "s_offset_m": rnd(s, 2), "category": cat, "tris_lod0": r["lod0"]["tris"],
               "tris_lod1": r["lod1"]["tris"] if "lod1" in r else None, "materials": len(r["lod0"]["tris_per_material"]), "square": True}
        if "lod1" in r:
            rec["lod1_file"] = KIT + "prop_taksim_square_%s_lod1.glb" % asset
        if extra:
            rec.update(extra)
        return rec

    def s_of(p):
        best, bd = 0.0, 1e18
        s = plan.PLAZA_S0 - 20
        while s < plan.PLAZA_S1 + 20:
            q = plan.pt(s, 0.0)
            d = (q[0] - p[0]) ** 2 + (q[2] - p[2]) ** 2
            if d < bd:
                best, bd = s, d
            s += 1.0
        return best

    new = []
    for k, (a, b) in enumerate(plan.tile_ranges()):
        new.append(prop("apron_%02d" % k, plan.tile_origin(k), 0.0, "skyline", (a + b) / 2))
    mon = plan.monument()
    new.append(prop("monument", mon["origin"], mon["yaw"], "skyline", s_of(mon["origin"])))
    tl = plan.tram_line()
    new.append(prop("tramline", tl["origin"], tl["yaw"], "tram", s_of(tl["origin"])))
    tc = plan.tram_car()
    new.append(prop("tram", tc["origin"], tc["yaw"], "tram", s_of(tc["origin"])))
    for pnt, yaw in plan.lamp_spots():
        new.append(prop("lamp", pnt, yaw, "furniture", s_of(pnt)))
    for n, pnt in enumerate(plan.planter_spots()):
        new.append(prop("planter", pnt, 0.7 * n, "furniture", s_of(pnt)))
    for pnt, yaw in plan.bench_spots():
        new.append(prop("bench", pnt, yaw, "furniture", s_of(pnt)))

    for pnt, yaw in plan.kiosk_spots():
        new.append(prop("kiosk", pnt, yaw, "furniture", s_of(pnt)))

    widths = {a: float(first_row[a]["width_m"]) for a in plan.BACKDROP_ASSETS + plan.BACKDROP2_ASSETS}
    n_back = 0
    rows = plan.backdrop(widths) + plan.backdrop(widths, plan.BACKDROP2_LAT, plan.BACKDROP2_ASSETS, 3.0, 9.0)
    for asset, s, p, yaw in rows:
        rec = dict(first_row[asset])
        rec.update({"position": [rnd(p[0]), rnd(1.63), rnd(p[2])], "yaw": rnd(yaw, 5), "district": "meydan", "side": "left",
                    "s_offset_m": rnd(s, 2), "square": True, "backdrop": True})
        new.append(rec)
        n_back += 1

    m = mon["origin"]
    for ang in (math.radians(215.0), math.radians(35.0)):
        pos = [m[0] + 10.5 * math.cos(ang), m[1] + 0.6, m[2] + 10.5 * math.sin(ang)]
        tgt = [m[0], m[1] + 8.0, m[2]]
        d = [tgt[0] - pos[0], tgt[1] - pos[1], tgt[2] - pos[2]]
        n = math.sqrt(sum(x * x for x in d))
        lights.append({"type": "spot", "source": "square_accent", "district": "meydan", "position": [rnd(x) for x in pos],
                       "direction": [rnd(x / n, 4) for x in d], "color": "#FFE9C8", "energy": 22.0, "range": 30.0,
                       "shadows": False, "s_offset_m": rnd(s_of(m), 2)})

    lay["instances"] = [i for i in kept + new if not _over_road(i)]
    lay["lights"] = lights
    prev = (lay["checks"].get("taksim_square") or {}).get("removed")
    if not any(removed.values()) and prev:
        removed = prev  # a re-run on an already patched file removed nothing: keep the counts of the first run
    lay["checks"]["taksim_square"] = {"removed": removed, "props": len(new) - n_back, "backdrop_blocks": n_back,
                                      "plaza_s": [plan.PLAZA_S0, plan.PLAZA_S1], "side": "left", "applied_by": "assets_src/world/tracks/istanbul_taksim/apply_square.py"}
    with open(layout_path, "w", encoding="utf-8") as fh:
        json.dump(lay, fh, separators=(",", ":"))
    print(os.path.relpath(layout_path, plan.REPO), "square applied: removed", removed, "inserted props", len(new) - n_back, "backdrop blocks", n_back, "lights +2")


def main():
    for path in LAYOUTS:
        patch(path)


if __name__ == "__main__":
    main()
