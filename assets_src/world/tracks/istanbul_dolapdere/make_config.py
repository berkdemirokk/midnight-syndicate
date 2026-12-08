"""Writes configs/istanbul_dolapdere.json from the Yildirim config (same prop tables, terrain following) with the
Dolapdere hill loop. Run from the repo root:
  python3 assets_src/world/tracks/istanbul_dolapdere/make_config.py

Centreline: dolapdere_centerline_design.json (docs/design/expansion on agent/expansion-design, 4c5ba2c4). It is a
hand-simplified ESTIMATE from OpenStreetMap street names (ODbL, reference only) and published height descriptions,
NOT a measurement, vertically adapted by 0.7 (steepest 40 m window about 8 %). Design frame [x_east, z_south, height];
the road pipeline wants [x, y_north, height] so y = -z_south.

The design line is point to point (Irmak valley foot -> R=14 m hairpin -> climb to the Taksim end, 1.36 km). The race
contract needs one closed RacingLine per scene, so the loop returns by an authored descent ("inis", RETURN below, the
Tarlabasi down-link idea of the design README): west along the southern flank, 47 m down at 4-7.5 %, a wide bottom
turn back onto the valley straight. Whole loop about 2.5 km, 28 to 75 m.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = os.path.join(HERE, "..", "configs")
design = json.load(open(os.path.join(HERE, "dolapdere_centerline_design.json"), encoding="utf-8"))
UP = design["points"]  # 60 points, climb
# Descent back to the valley foot (design frame x_east, z_south, height). Spacing about 28 m like the design points;
# grades stay under 8 %; the bottom turn (cp 95-102) is flat with a radius of about 35 m.
RETURN = [
    [940, 203, 75.0], [930, 226, 74.9], [906, 238, 74.6], [878, 242, 74.0], [850, 244, 73.0], [822, 245, 71.6],
    [794, 245, 70.0], [766, 244, 68.3], [738, 242, 66.6], [710, 239, 64.8], [682, 236, 63.0], [654, 232, 61.2],
    [626, 228, 59.4], [598, 223, 57.6], [570, 218, 55.6], [542, 212, 53.5], [514, 206, 51.4], [486, 200, 49.3],
    [458, 193, 47.2], [430, 186, 45.2], [402, 178, 43.3], [374, 170, 41.5], [346, 162, 39.9], [318, 153, 38.4],
    [290, 144, 37.0], [262, 135, 35.6], [234, 126, 34.3], [206, 117, 33.1], [178, 108, 32.0], [150, 99, 31.0],
    [122, 90, 30.1], [94, 82, 29.4], [66, 74, 28.9], [38, 66, 28.5], [12, 60, 28.3], [-12, 56, 28.1],
    [-36, 54, 28.0], [-58, 48, 28.0], [-74, 36, 28.0], [-80, 20, 28.0], [-72, 6, 28.0], [-50, 2, 28.0], [-25, 0, 28.0],
]
PTS = UP + RETURN
BASE_H = 28.0  # heights are local to the valley foot (global offset +13.1 m lives in the network table, README)

c = json.load(open(os.path.join(CFG, "istanbul_yildirim.json"), encoding="utf-8"))
c["id"] = "istanbul_dolapdere"
c["name"] = "Dolapdere: Irmak valley workshops, hairpin and climb toward Taksim (hill loop)"
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/istanbul_dolapdere/road_out"
r["render_dir"] = "assets_src/world/tracks/istanbul_dolapdere/road_renders"
r["cp"] = [[float(p[0]), float(-p[1]), round(float(p[2]) - BASE_H, 2)] for p in PTS]
n = len(r["cp"])
# Feel-first pass (owner after the iPhone test, 2026-12-08): open, fast streets instead of dark canyons. The long runs become
# sweepers: control points i0..i1 move sideways by amp * sin(pi * k * t) (t 0..1 along the run), so the run ends, the start
# grid (cp 0-4), the hairpin (cp 30-36) and the bottom turn stay where they were. Radii stay above 230 m.
SWEEPS = [(12, 30, 18.0, 2), (37, 54, 14.0, 2), (63, 96, 22.0, 3)]


def _sweep(cp, i0, i1, amp, k):
    base = [list(p) for p in cp]
    for i in range(i0 + 1, i1):
        a, b = base[i - 1], base[i + 1]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = (dx * dx + dy * dy) ** 0.5
        off = amp * math.sin(math.pi * k * (i - i0) / (i1 - i0))
        cp[i][0] = round(base[i][0] - dy / d * off, 1)
        cp[i][1] = round(base[i][1] + dx / d * off, 1)


for _sw in SWEEPS:
    _sweep(r["cp"], *_sw)
r["terrain_follow"] = True
# three lanes of 4.2 m; the hairpin keeps two lanes at 10.5 m (set here, not inherited from the Yildirim config)
r["road_w"] = 12.6
r["narrow_w"] = 10.5
r["narrow_cp"] = [29, 37]
r["edge_barrier"] = 0.5
r["dist_names"] = ["Irmak Caddesi", "Dolapdere Virajı", "Dolapdere - Taksim Caddesi", "Feridiye İnişi"]
# 0 valley floor (workshops), 1 hairpin and sett section, 2 the climb to the Taksim end, 3 the authored descent
r["dist_of_pt"] = [0] * 24 + [1] * 14 + [2] * 22 + [3] * (n - 60)
assert len(r["dist_of_pt"]) == n
r["start_cp"] = 4             # on the Irmak valley straight: the grid behind it covers cp 0-3, all straight and flat
r["gate_cps"] = [24, 45, 70, 92]
r["arrow_cp"] = 6
r["arrow_lanes"] = [-4.2, 0.0, 4.2]
r["zebra"] = [[2, 6.0], [21, 6.0], [50, 8.0], [88, 6.0]]
r["lane_lines"] = [-2.1, 2.1]
r["hairpin_cp"] = [29, 36]
r["lap_range"] = [2300.0, 2800.0]
r["rmin_m"] = 9.0
r["grade_max"] = 0.085  # the adapted climb peaks at 8.3 % over 40 m (design file); phase 1 cap from ENGINE_ELEVATION.md
r["qa"]["start_label"] = [100.0, 13.0]
r["qa"]["top_center"] = [430.0, 60.0]
r["qa"]["top_scale"] = 1100.0
L = c["layout"]
L["out_dir"] = "assets_src/world/tracks/istanbul_dolapdere/layout_out"
L["seed"] = 20261202
L["lap_range"] = [2300.0, 2800.0]
L["racing_line_max_shift_m"] = 3.2
L["min_cl_m"] = 8.0
L["canopy_min_m"] = 6.0
L["districts"] = {"0": "irmak", "1": "viraj", "2": "yokus", "3": "inis"}
L["district_names"] = {str(i): nm for i, nm in enumerate(r["dist_names"])}
L["fixed_buildings"] = []  # the SHATO block belongs to Yildirim only
L["sign_p"] = {"0": 0.9, "1": 0.6, "2": 0.8, "3": 0.7}

# Kit pools: filled by the Dolapdere families (bld_dd_*) when their catalog exists, else the Yildirim apartman kit.
KIT = os.path.join(HERE, "..", "..", "kit_istanbul_modular", "out", "catalog.json")
ids = []
if os.path.exists(KIT):
    ids = [b["id"] for b in json.load(open(KIT, encoding="utf-8")).get("buildings", [])] if isinstance(
        json.load(open(KIT, encoding="utf-8")).get("buildings"), list) else list(
        json.load(open(KIT, encoding="utf-8")).get("items", {}).keys())
dd = sorted(i for i in ids if str(i).startswith("bld_dd_"))
APT = ["bld_apt_a1", "bld_apt_b1", "bld_apt_c1", "bld_apt_d1", "bld_apt_e1", "bld_apt_a2", "bld_apt_b2", "bld_apt_c2", "bld_apt_d2"]
if dd:
    shed = [i for i in dd if "_f" in i] or dd
    stone = [i for i in dd if "_g" in i] or dd
    conc = [i for i in dd if "_h" in i] or dd
    L["bld_pool"] = {
        "0": shed + conc[:1] + shed + stone[:1],          # valley floor: workshop rows with the odd apartman
        "1": stone + conc + shed[:1] + ["bld_apt_c1"],      # hairpin: old stone blocks, concrete apartman and a workshop row
        "2": conc + stone + shed[:1] + ["bld_apt_d1"],      # climb: stacked apartman toward the Taksim end, a workshop row
        "3": conc + stone[:1] + shed[:1] + APT[:2],         # descent: mixed housing
    }
else:
    L["bld_pool"] = {str(i): APT for i in range(4)}

PCAT = os.path.join(HERE, "props_out", "catalog.json")
dd_signs = []
if os.path.exists(PCAT):
    items = json.load(open(PCAT, encoding="utf-8")).get("items", {})
    dd_signs = sorted(k for k in (items.keys() if isinstance(items, dict) else [x.get("id") for x in items]) if "sign_box" in str(k))
    cats = L["extra_prop_catalogs"]
    rel = "assets_src/world/tracks/istanbul_dolapdere/props_out/catalog.json"
    if rel not in cats:
        cats.append(rel)
if dd_signs:
    L["sign_box"] = {str(i): dd_signs for i in range(4)}
json.dump(c, open(os.path.join(CFG, "istanbul_dolapdere.json"), "w", encoding="utf-8"), indent=2)
length = sum(math.dist(PTS[i][:2], PTS[(i + 1) % len(PTS)][:2]) for i in range(len(PTS)))
print("wrote configs/istanbul_dolapdere.json: %d cp, polyline %.0f m, kit %s, dd signs %d" % (n, length, "dd" if dd else "yildirim", len(dd_signs)))
