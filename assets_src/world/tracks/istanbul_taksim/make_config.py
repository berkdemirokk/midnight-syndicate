"""Writes configs/istanbul_taksim.json (Taksim Ridge Loop) from the Dolapdere config (same tables, terrain following).
Run from the repo root:  python3 assets_src/world/tracks/istanbul_taksim/make_config.py

Centreline: taksim_centerline_design.json (agent/expansion-design 4c5ba2c4) is a schematic ESTIMATE (Wikipedia facts,
OSM street names as reference only, no OSM geometry; heights estimated 88-103.5 m). Its return carriageway runs only
14 m beside the outbound one, which the road pipeline cannot build (pavements and walls of the two carriageways would
overlap, and both 180-degree turns would be about 7 m in radius). This loop keeps the design's outbound line (square
apron north-east up Cumhuriyet Caddesi toward Harbiye, design points 4-37, +14 m at 2 %) and returns on a parallel
street OFFSET_M to the south-east (a closed fictional route through the hotel and office blocks, as the directive asks:
closed routes inspired by the area, not the real street network), joined by a Harbiye sweeper at the north end and a
turn across the square's south apron at the start end, both of radius OFFSET_M / 2.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
CFG = os.path.join(HERE, "..", "configs")
design = json.load(open(os.path.join(HERE, "taksim_centerline_design.json"), encoding="utf-8"))
P = design["points"]
OFFSET_M = 130.0
ROAD_W = 12.6  ## three 4.2 m lanes (was 10.5): lead brief 2026-12-08, open and fast; every lateral constant moves out WIDEN_M
WIDEN_M = (ROAD_W - 10.5) / 2.0
OUT = [P[i] for i in range(4, 38)]  # design frame [x_east, z_south, height]
d = (OUT[-1][0] - OUT[0][0], OUT[-1][1] - OUT[0][1])
L = math.hypot(*d)
fwd = (d[0] / L, d[1] / L)
perp = (-fwd[1], fwd[0])  # to the right of the outbound direction in the x-east / z-south frame (south-east)
off = (perp[0] * OFFSET_M, perp[1] * OFFSET_M)
RET = [[p[0] + off[0], p[1] + off[1], p[2]] for p in reversed(OUT)]


def arc(a, b, bulge_dir, h0, h1, n):
    """Points strictly between a and b on the semicircle through the side bulge_dir."""
    c = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
    r = math.hypot(a[0] - c[0], a[1] - c[1])
    a0 = math.atan2(a[1] - c[1], a[0] - c[0])
    a1 = math.atan2(b[1] - c[1], b[0] - c[0])
    am = math.atan2(bulge_dir[1], bulge_dir[0])
    # go from a0 to a1 through am
    def norm(x):
        return (x + math.pi) % (2 * math.pi) - math.pi
    s = 1.0 if norm(am - a0) > 0 else -1.0
    span = norm(a1 - a0)
    if s > 0 and span < 0:
        span += 2 * math.pi
    if s < 0 and span > 0:
        span -= 2 * math.pi
    pts = []
    for k in range(1, n):
        t = k / n
        ang = a0 + span * t
        pts.append([round(c[0] + r * math.cos(ang), 1), round(c[1] + r * math.sin(ang), 1), round(h0 + (h1 - h0) * t, 2)])
    return pts


# Feel pass (lead brief 2026-12-08, owner iPhone test: "fast and open, not a dark canyon"): the outbound avenue's long
# straight gets one gentle S-bend, a lateral sine of S_AMP_M over one S_WAVE_M between S_FROM_M and S_FROM_M + S_WAVE_M,
# eased in and out (smoothstep window), so the start grid before it and the tram stop (s 650) and the arch (s 764)
# after it stay on the straight. Min radius ~300 m: flat out at 200+ km/h, but it reads as a sweeping street.
S_AMP_M, S_WAVE_M, S_FROM_M = 12.0, 360.0, 250.0
acc = [0.0]
for i in range(1, len(OUT)):
    acc.append(acc[-1] + math.dist(OUT[i - 1][:2], OUT[i][:2]))
for i, a in enumerate(acc):
    u = (a - S_FROM_M) / S_WAVE_M
    if u <= 0.0 or u >= 1.0:
        continue
    win = math.sin(math.pi * u) ** 2  # zero slope at both ends of the bend
    dl = S_AMP_M * win * math.sin(2.0 * math.pi * u)
    OUT[i] = [round(OUT[i][0] + perp[0] * dl, 1), round(OUT[i][1] + perp[1] * dl, 1), OUT[i][2]]
north = arc(OUT[-1], RET[0], fwd, OUT[-1][2], RET[0][2], 8)
# Hotel street chicane: a left-right kink of 11 m toward the avenue in the middle of the return (RET 13-19).
for k, dl in zip(range(13, 20), [0.0, 4.0, 9.0, 11.0, 9.0, 4.0, 0.0]):
    RET[k] = [round(RET[k][0] - perp[0] * dl, 1), round(RET[k][1] - perp[1] * dl, 1), RET[k][2]]
# Square apron turn: two tight 90-degree corners and a straight across the apron (drift zone), not a semicircle.
re_, os_ = RET[-1], OUT[0]
h = re_[2]


def at(p, along, side):
    return [round(p[0] - fwd[0] * along + perp[0] * side, 1), round(p[1] - fwd[1] * along + perp[1] * side, 1), h]


south = [at(re_, 22, 0), at(re_, 36, -6), at(re_, 44, -20), at(re_, 46, -40), at(re_, 46, -65), at(re_, 46, -90),
         at(re_, 44, -110), at(re_, 36, -124), at(re_, 22, -130)]
PTS = OUT + north + RET + south
BASE_H = 88.0

c = json.load(open(os.path.join(CFG, "istanbul_dolapdere.json"), encoding="utf-8"))
c["id"] = "istanbul_taksim"
c["name"] = "Taksim Ridge Loop: Cumhuriyet avenue, Harbiye sweeper, hotel street and the square apron (fictional closed route)"
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/istanbul_taksim/road_out"
r["render_dir"] = "assets_src/world/tracks/istanbul_taksim/road_renders"
r["cp"] = [[float(p[0]), float(-p[1]), round(float(p[2]) - BASE_H, 2)] for p in PTS]
n = len(r["cp"])
r["road_w"] = ROAD_W
r["narrow_w"] = ROAD_W
r["grade_max"] = 0.06
r["dist_names"] = ["Cumhuriyet Caddesi", "Harbiye Virajı", "Otel Sokağı", "Meydan Apronu"]
no, nn, nr, ns = len(OUT), len(north), len(RET), len(south)
r["dist_of_pt"] = [0] * no + [1] * nn + [2] * nr + [3] * ns
assert len(r["dist_of_pt"]) == n
r["start_cp"] = 5            # on Cumhuriyet, the grid behind it on the straight out of the apron turn
r["gate_cps"] = [16, no + 3, no + nn + 14, no + nn + nr + 3]
r["arrow_cp"] = 7
r["hairpin_cp"] = [no, no + nn]
r["zebra"] = [[3, 8.0], [20, 8.0], [no + nn + 10, 8.0], [no + nn + 25, 8.0]]
r["lane_lines"] = [0.0]
r["lap_range"] = [1900.0, 2400.0]
r["rmin_m"] = 9.0
r["qa"]["start_label"] = [100.0, 85.0]
r["qa"]["top_center"] = [260.0, 330.0]
r["qa"]["top_scale"] = 1000.0
Ly = c["layout"]
Ly["out_dir"] = "assets_src/world/tracks/istanbul_taksim/layout_out"
Ly["seed"] = 20261203
Ly["lap_range"] = [1900.0, 2400.0]
Ly["min_cl_m"] = round(8.8 + WIDEN_M, 2)
Ly["canopy_min_m"] = round(6.6 + WIDEN_M, 2)
Ly["racing_line_max_shift_m"] = 2.2
Ly["districts"] = {"0": "cumhuriyet", "1": "harbiye", "2": "otel", "3": "meydan"}
Ly["district_names"] = {str(i): nm for i, nm in enumerate(r["dist_names"])}
Ly["sign_p"] = {"0": 0.8, "1": 0.6, "2": 0.7, "3": 0.5}
Ly["fixed_buildings"] = []
Ly["extra_building_catalogs"] = ["assets_src/world/kit_istanbul/out/catalog.json", "assets_src/world/kit_istanbul_modular/out/catalog.json"]
# Pools: the Taksim families (bld_tk_*: pre-1950 stone apartments a1-a3, travertine slab b1, hotels c1-c2) carry every district;
# Taksim variants a4-a6 (cumba sand stucco, cream stucco, red brick) replaced the Yildirim apartman blocks d1/d2/e1 one for one
# (same widths; the shipped layout was swapped in place); one Dolapdere stone block stays for variety. Falls back to the Dolapdere families, then
# to the apartman kit, when the Taksim families are not built.
KIT = os.path.join(HERE, "..", "..", "kit_istanbul_modular", "out", "catalog.json")
cat = json.load(open(KIT, encoding="utf-8"))
items = cat.get("buildings") if isinstance(cat.get("buildings"), list) else list(cat.get("items", {}).values())
ids = sorted(str(b["id"]) for b in items)
tk = [i for i in ids if i.startswith("bld_tk_")]
stone = [i for i in ids if i.startswith("bld_dd_g")]
conc = [i for i in ids if i.startswith("bld_dd_h")]
APT = ["bld_apt_a1", "bld_apt_a2", "bld_apt_b1", "bld_apt_b2", "bld_apt_c1", "bld_apt_c2", "bld_apt_d1", "bld_apt_d2", "bld_apt_e1",
       "bld_ahsap_row_a", "bld_ahsap_row_b", "bld_ahsap_row_c"]
if len(tk) >= 6:
    # (weights by repetition) avenue: stone apartments and slabs; Harbiye bend: mostly stone; hotel street: hotels and slabs; square apron: slabs and hotels
    Ly["bld_pool"] = {"0": ["bld_tk_a1", "bld_tk_a2", "bld_tk_a3", "bld_tk_b1", "bld_tk_c2", "bld_tk_a1", "bld_tk_a4"],
                      "1": ["bld_tk_a1", "bld_tk_a2", "bld_tk_a3", "bld_tk_a3", "bld_tk_b1", "bld_dd_g1"],
                      "2": ["bld_tk_c1", "bld_tk_c2", "bld_tk_b1", "bld_tk_a3", "bld_tk_a1", "bld_tk_c1", "bld_tk_a5"],
                      "3": ["bld_tk_b1", "bld_tk_c1", "bld_tk_c2", "bld_tk_a3", "bld_tk_a2", "bld_tk_a6"]}
    import city_sign_fit
    Ly["sign_fit"]["bays"].update(city_sign_fit.sign_fit_bays())
else:
    base = tk or (stone + conc) or APT
    Ly["bld_pool"] = {"0": base + stone[:1], "1": base, "2": base + conc[:1], "3": base}
PCAT = os.path.join(HERE, "props_out", "catalog.json")
if os.path.exists(PCAT):
    pit = json.load(open(PCAT, encoding="utf-8")).get("items", {})
    signs = sorted(k for k in (pit.keys() if isinstance(pit, dict) else [x.get("id") for x in pit]) if "sign_box" in str(k))
    rel = "assets_src/world/tracks/istanbul_taksim/props_out/catalog.json"
    if rel not in Ly["extra_prop_catalogs"]:
        Ly["extra_prop_catalogs"].append(rel)
    if signs:
        Ly["sign_box"] = {str(i): signs for i in range(4)}
json.dump(c, open(os.path.join(CFG, "istanbul_taksim.json"), "w", encoding="utf-8"), indent=2)
length = sum(math.dist(PTS[i][:2], PTS[(i + 1) % len(PTS)][:2]) for i in range(len(PTS)))
print("wrote configs/istanbul_taksim.json: %d cp, polyline %.0f m, pool %s" % (n, length, "tk" if tk else ("dd" if stone else "apt")))
