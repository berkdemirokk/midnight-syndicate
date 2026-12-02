"""Shared helpers for the Barcelona track configs (Eixample, Montjuic, Garraf, Sitges, later districts).

polyline_cps(): a closed polyline of corners (x, y, radius, district of the leg leaving the corner) becomes Catmull-Rom
control points: three points on each corner arc (tangent in, mid, tangent out) plus straight fillers every <= step m.
Geometry built from this is INSPIRED by public maps of the area, never a survey (docs/design/BARCELONA.md).
base_config(): a track config (road + layout) started from the Galata config with every Istanbul-only feature off.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
CFG_DIR = os.path.join(HERE, "configs")
KIT_CATALOG = "assets_src/world/kit_barcelona/out/catalog.json"
SIGN_CATALOG = "assets_src/world/kit_barcelona/signs_out/catalog.json"   # original Catalan shop/hotel signs (build_signs_bcn.py)
SHOP_SIGNS = ["sign_bcn_forn_8m", "sign_bcn_llibreria_8m", "sign_bcn_cafe_8m", "sign_bcn_farmacia_4m", "sign_bcn_celler_4m",
              "sign_bcn_tapes_4m", "sign_bcn_merceria_4m"]
COAST_SIGNS = ["sign_bcn_peix_8m", "sign_bcn_xiringuito_8m", "sign_bcn_gelats_4m", "sign_bcn_tapes_4m", "sign_bcn_cafe_8m"]
BLADES = ["sign_bcn_blade_forn", "sign_bcn_blade_bar"]


def _unit(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy)
    return dx / n, dy / n, n


def polyline_cps(corners, step=95.0):
    n = len(corners)
    tangents = []
    for i in range(n):
        p0, p1, p2 = corners[i - 1], corners[i], corners[(i + 1) % n]
        ux, uy, _ = _unit(p0, p1)
        vx, vy, _ = _unit(p1, p2)
        turn = math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)
        tangents.append((ux, uy, vx, vy, turn, p1[2] * math.tan(abs(turn) / 2.0)))
    cp, dist = [], []
    for i in range(n):
        p1 = corners[i]
        ux, uy, vx, vy, turn, t = tangents[i]
        r = p1[2]
        d_in, d_out = corners[i - 1][3], p1[3]
        a = (p1[0] - ux * t, p1[1] - uy * t)
        b = (p1[0] + vx * t, p1[1] + vy * t)
        bx, by = vx - ux, vy - uy
        bn = math.hypot(bx, by) or 1.0
        off = r / math.cos(abs(turn) / 2.0) - r
        mid = (p1[0] + bx / bn * off, p1[1] + by / bn * off)
        pts = [(a, d_in), (mid, d_in), (b, d_out)] if abs(turn) > math.radians(12) else [(p1[:2], d_out)]
        for q, d in pts:
            cp.append([round(q[0], 2), round(q[1], 2), 0])
            dist.append(d)
        nxt = corners[(i + 1) % n]
        nx, ny, L = _unit(p1, nxt)
        t2 = tangents[(i + 1) % n][5] if abs(tangents[(i + 1) % n][4]) > math.radians(12) else 0.0
        t1 = t if abs(turn) > math.radians(12) else 0.0
        span = L - t1 - t2
        k = max(0, int(math.ceil(span / step)) - 1)
        for j in range(1, k + 1):
            s = t1 + span * j / (k + 1)
            cp.append([round(p1[0] + nx * s, 2), round(p1[1] + ny * s, 2), 0])
            dist.append(d_out)
    return cp, dist


def base_config(track_id, name, cp, dist, dist_names, districts, lap_range, seed):
    c = json.load(open(os.path.join(CFG_DIR, "istanbul_galata.json"), encoding="utf-8"))
    c["id"], c["name"] = track_id, name
    r = c["road"]
    r.update({
        "out_dir": "assets_src/world/tracks/%s/road_out" % track_id,
        "render_dir": "assets_src/world/tracks/%s/road_renders" % track_id,
        "cp": cp, "helper": None, "road_w": 14.0, "wide_w": 16.0, "narrow_w": 11.0,
        "edge_barrier": 0.55, "edge_barrier_material": "M_Stone_Plinth",
        "narrow_cp": None, "cobble_cp": None, "wide_cp": None, "prom_cp": None, "bank_cp": None, "tube_cp": None,
        "piers": [], "dist_names": dist_names, "dist_of_pt": dist, "start_cp": 1,
        "gate_cps": [min(len(cp) - 1, x) for x in (len(cp) // 5, 2 * len(cp) // 5, 3 * len(cp) // 5, 4 * len(cp) // 5)],
        "arrow_cp": 2, "arrow_lanes": [-5.25, -1.75, 1.75, 5.25], "zebra": [], "hairpin_cp": None,
        "lane_lines": [-3.5, 0.0, 3.5], "lap_range": lap_range, "rmin_m": 20.0,
    })
    r["qa"].update({"district_labels": [], "views": []})
    L = c["layout"]
    L.update({
        "out_dir": "assets_src/world/tracks/%s/layout_out" % track_id, "seed": seed, "lap_range": lap_range,
        "min_cl_m": 10.0, "canopy_min_m": 8.0, "min_storeys": {},
        "districts": {str(i): k for i, k in enumerate(districts)},
        "district_names": {str(i): v for i, v in enumerate(dist_names)},
        "extra_building_catalogs": [KIT_CATALOG], "extra_prop_catalogs": [KIT_CATALOG, SIGN_CATALOG],
        # shopfront signs on the kit anchors: about every third shop bay, warm letters (no neon strip)
        "sign_box": {str(i): SHOP_SIGNS for i in range(len(districts))}, "sign_blade": BLADES,
        "sign_p": {str(i): 0.35 for i in range(len(districts))}, "sign_districts": list(range(len(districts))),
        "blade_keep": {str(i): 0.4 for i in range(len(districts))},
        # no fill lights for the signs: extra omni lights push road meshes over the 8-light budget and MeshSplitter breaks them
        "neon_cap": 0,
        "billboard": [], "billboard_count": 0, "tram": None, "quay": None, "pier_lights": None, "plaza": [],
        "skylines": [], "no_build": [], "lamp_default": "lamp_led_double", "lamp_asset": {}, "lamp_on_deck": False,
        "second_row": [[30.0, list(range(len(districts))), 0.8]],
        # Barcelona street furniture from the kit (bench, bollard, planter) plus the shared litter bin.
        "furniture": [["bcn_bench", 0.04, 2.0], ["bcn_bollard", 0.05, 1.2], ["bcn_planter", 0.03, 2.0], ["litter_bin", 0.04, 1.8]],
        "second_row_districts": list(range(len(districts))),
    })
    street_bcn(c)
    return c


def street_bcn(c):
    """Side-street dressing without the Istanbul look: no cables strung over the street, no steam vents, no rubbish heaps on
    the pavement; motor scooters, newsstands and hydrants stay (all common on Barcelona pavements)."""
    st = c["layout"].get("street")
    if not st:
        return
    st["lanes"].update({"cables_p": 0.0, "steam_p": 0.0, "barrier_p": 0.1, "fire_escape_p": 0.0})
    st["sidewalk"]["items"] = [x for x in st["sidewalk"]["items"] if x[0] not in ("street_crate_stack", "street_trash_bags")]


def coast_quay(c, palm_p):
    """Seaside promenade on the water side (prom_cp band, quay face 6 m outside the building line): the kit's blue-grey sea railing
    on a stone kerb in 6 m runs instead of the Istanbul quay railing and jersey barriers, palms and benches (no extra lamps: light budget)."""
    c["layout"]["quay"] = {"railing": "sea_railing_segment", "railing_step": 3, "railing_k": -6.0, "lamp": None,
                           "furniture": [["palm", palm_p, -2.6], ["bcn_bench", 0.25, -4.0], ["litter_bin", 0.1, -4.4]]}


def retaining_walls(c, runs):
    """Dry-laid stone retaining walls (kit, 12 m segments) on the building line where no house stands: [(side, s0, s1)]."""
    c["layout"]["edge_runs"] = [{"asset": "stone_retaining_wall_segment", "side": sd, "s": [a, b], "step_m": 12.0, "k": 0.0,
                                 "yoff": -1.0} for sd, a, b in runs]


def write(c):
    out = os.path.join(CFG_DIR, c["id"] + ".json")
    json.dump(c, open(out, "w", encoding="utf-8"), indent=2)
    print("wrote", out, "cps", len(c["road"]["cp"]))
