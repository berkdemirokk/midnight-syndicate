"""Writes configs/istanbul_yildirim.json from the Galata config (same prop tables) with the Yildirim Loop road,
districts and the modular apartment pools. Run from the repo root:
  py -3.10 assets_src/world/tracks/istanbul_yildirim/make_config.py

Centreline: yildirim_centerline_design.json (docs/design/expansion on agent/expansion-design). It is a hand-simplified
ESTIMATE from OpenStreetMap street names and SRTM height samples, NOT a measurement. Design frame [x_east, z_south, height];
the road pipeline wants [x, y_north, height] so y = -z_south.

Clockwise loop: Sehit Kamil Balkan Cd (start straight is Ali Fuat Basgil Cd, the last 250 m before the line) -> west on
Balkan -> Sehit Sadullah Balkan Sk (the one hairpin, cp 31) -> Millet Cd north-east along the ridge (+17.4 m) ->
Ali Fuat Basgil Cd back down to the line.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = os.path.join(HERE, "..", "configs")
design = json.load(open(os.path.join(HERE, "yildirim_centerline_design.json"), encoding="utf-8"))
c = json.load(open(os.path.join(CFG, "istanbul_galata.json"), encoding="utf-8"))
c["id"] = "istanbul_yildirim"
c["name"] = "Bayrampasa - Yildirim Mahallesi: apartment streets and Millet ridge loop"
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/istanbul_yildirim/road_out"
r["render_dir"] = "assets_src/world/tracks/istanbul_yildirim/road_renders"
r["cp"] = [[p[0], -p[1], p[2]] for p in design["points"]]
# Playability: the design apex points of the hairpin (31) and the Millet/Basgil right angle (54) give 5-6 m radii on the
# spline. Each apex is pulled toward the chord of its neighbours (CORNER_PULL) so the tightest bend stays near 9 m.
CORNER_PULL = {31: 0.42, 54: 0.42}
for _i, _f in CORNER_PULL.items():
    _a, _b, _c = r["cp"][_i - 1], r["cp"][_i], r["cp"][(_i + 1) % len(r["cp"])]
    for _k in (0, 1):
        r["cp"][_i][_k] = round(_b[_k] + _f * (0.5 * (_a[_k] + _c[_k]) - _b[_k]), 1)
# Feel-first pass (owner after the iPhone test, 2026-12-08): the long straights read as dark canyons. Each run below gets a
# sweep: control points i0..i1 move sideways by amp * sin(pi * k * t), t 0..1 along the run (k=1 one sweep, k=2 an S,
# k=3 the curving Millet hill street), so the run ends stay where they were and the corners at its ends keep their shape.
# Radii stay above 190 m: sweepers, not corners. Basgil (cp 54-63) holds the start grid and stays straight.
SWEEPS = [(1, 11, 9.0, 2), (13, 18, 6.0, 1), (31, 53, 18.0, 3)]


def _sweep(cp, i0, i1, amp, k):
    base = [list(p) for p in cp]
    for i in range(i0 + 1, i1):
        a, b = base[i - 1], base[i + 1]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = (dx * dx + dy * dy) ** 0.5
        off = amp * math.sin(math.pi * k * (i - i0) / (i1 - i0))
        cp[i][0] = round(base[i][0] - dy / n * off, 1)
        cp[i][1] = round(base[i][1] + dx / n * off, 1)


for _sw in SWEEPS:
    _sweep(r["cp"], *_sw)
r["terrain_follow"] = True
# three lanes of 4.2 m on the main streets, the Sadullah hairpin street stays a two-lane 10.5 m
r["road_w"] = 12.6
r["edge_barrier"] = 0.5
r["edge_barrier_material"] = None
r["narrow_w"] = 10.5
r["narrow_cp"] = [25, 32]
r["cobble_cp"] = None
r["prom_cp"] = None
r["piers"] = []
r["dist_names"] = ["Sehit Kamil Balkan Caddesi", "Sehit Sadullah Balkan Sokagi", "Millet Caddesi", "Ali Fuat Basgil Caddesi"]
r["dist_of_pt"] = [0] * 24 + [1] * 8 + [2] * 23 + [3] * 9
assert len(r["dist_of_pt"]) == len(r["cp"]) == 64
r["start_cp"] = 60            # on the straight Basgil run, 75 m before the Balkan right-hander; grid behind it stays straight
r["gate_cps"] = [12, 31, 43, 54]
r["arrow_cp"] = 1
r["arrow_lanes"] = [-4.2, 0.0, 4.2]
r["zebra"] = [[6, 5.0], [40, 8.0], [52, 6.0], [62, 10.0]]
r["lane_lines"] = [-2.1, 2.1]
r["hairpin_cp"] = [29, 33]
r["lap_range"] = [1500.0, 1750.0]
r["rmin_m"] = 9.0
r["qa"]["start_label"] = [0.0, 0.0]
r["qa"]["top_center"] = [-170.0, 220.0]
r["qa"]["top_scale"] = 700.0
L = c["layout"]
L["out_dir"] = "assets_src/world/tracks/istanbul_yildirim/layout_out"
L["seed"] = 20261201
L["lap_range"] = [1500.0, 1750.0]
L["racing_line_max_shift_m"] = 3.2   # 12.6 m road (10.5 in the hairpin): 1.6 was for the old 9.5 m street; the line must stay off the kerb barrier
L["min_cl_m"] = 8.3
L["canopy_min_m"] = 6.2
L["districts"] = {"0": "balkan", "1": "sadullah", "2": "millet", "3": "basgil"}
L["district_names"] = {str(i): n for i, n in enumerate(r["dist_names"])}
L["extra_building_catalogs"] = ["assets_src/world/kit_istanbul_modular/out/catalog.json"]
L["extra_prop_catalogs"] = ["assets_src/world/kit_istanbul/out/catalog.json",
                            "assets_src/world/tracks/istanbul_maslak/props_out/catalog.json",
                            "assets_src/world/tracks/istanbul_bogaz/props_out/catalog.json",
                            "assets_src/world/tracks/istanbul_yildirim/props_out/catalog.json",
                            "assets_src/world/kit_signs_owner/out/catalog.json"]
A, B, C, D, E = ("bld_apt_a1", "bld_apt_a2"), ("bld_apt_b1", "bld_apt_b2"), ("bld_apt_c1", "bld_apt_c2"), \
    ("bld_apt_d1", "bld_apt_d2"), ("bld_apt_e1", "bld_apt_e2")
# every pool holds all five families (blocks differ by 1-3 storeys, balcony rhythm and colour); the packer never repeats the last pick
L["bld_pool"] = {
    "0": [A[0], B[0], C[0], D[0], E[0], A[1], B[1], C[1], D[1], E[1]],
    "1": [C[0], A[1], E[0], B[1], D[0], C[1], A[0]],
    "2": [B[1], D[1], A[0], E[1], C[0], B[0], D[0], A[1], C[1], E[0]],
    "3": [D[0], E[1], B[0], A[1], C[1], D[1], E[0], A[0]],
}
L["sign_box"] = {str(i): ["sign_box_firin_kara_simit_8m", "sign_box_cumba_cay_ocagi_8m", "sign_box_kir_kahvesi_yildiz_8m",
                          "sign_box_bakkal_gulizar_4m", "sign_box_manav_taze_dal_4m", "sign_box_hirdavat_cekic_4m",
                          "sign_box_tamirci_yilmaz_usta_8m", "sign_box_pide_salonu_ocak_8m"] for i in range(4)}
L["sign_blade"] = ["sign_blade_eczane_sefa", "sign_blade_berber_sinan_abi", "sign_blade_kuafor_nergis", "sign_blade_terzi_hatice"]
L["sign_p"] = {"0": 0.8, "1": 0.7, "2": 0.9, "3": 0.8}
L["furniture"] = [["bench", 0.012, 2.0], ["litter_bin", 0.05, 1.6], ["planter_shrub", 0.02, 1.8],
                  ["newspaper_box", 0.01, 2.0], ["fire_hydrant", 0.012, 2.4]]
L["lamp_default"] = "promenade_lamp"
L["lamp_step_m"] = [28.0, 34.0]
L["second_row"] = [[28.0, [0, 1, 2, 3], 0.9], [56.0, [0, 1, 2, 3], 0.8]]
L["second_row_districts"] = [0, 1, 2, 3]
L["sign_districts"] = [0, 1, 2, 3]
L["no_build"] = []
for k in ("quay", "tram", "pier_lights"):
    L.pop(k, None)
L["plaza"] = []
L["skylines"] = []
# the owner's restaurant: SHATO STEAK HOUSE on Sehit Kamil Balkan Caddesi (sector 1, about 390 m after the start line at the
# Ali Fuat Basgil junction). Left side, s=300 on the line: the outside of the 22 degree right-hander, so the fascia is turned
# toward a car coming up the street (cos 0.49 of incidence from 35 m back, a facade on a straight gives 0.25)
L["fixed_buildings"] = [
    {"bid": "bld_apt_e2", "side": "left", "s": 300.0, "sign": "sign_shato", "anchor": "anchor_shato"}]
# Shop fascia bays of the kit (build_modular.py: PIER 0.55, lobby 1.5 m, shops fill the free wall between lobby and piers) and
# the ground floor height GH: a box sign is scaled to fit the bay and the band between shop glass (3.17 m) and the first floor
# window sills (GH + 0.12), so it is neither wider than its shop nor clipped by a bay window or the next facade.
L["sign_fit"] = {"fascia_z": 3.22, "max_scale": 0.75, "bays": {
    "bld_apt_a1": {"gh": 3.9, "free": [7.85]}, "bld_apt_a2": {"gh": 4.1, "free": [8.45]},
    "bld_apt_b1": {"gh": 3.8, "free": [3.35]}, "bld_apt_b2": {"gh": 4.0, "free": [9.25]},
    "bld_apt_c1": {"gh": 3.7, "free": [8.85]}, "bld_apt_c2": {"gh": 3.7, "free": [7.45]},
    "bld_apt_d1": {"gh": 3.9, "free": [6.05]}, "bld_apt_d2": {"gh": 3.9, "free": [3.55, 3.55]},
    "bld_apt_e1": {"gh": 4.2, "free": [4.85, 4.85]}}}
L["street"]["lanes"].update({"districts": [0, 1, 2, 3], "step_m": [70.0, 110.0], "width_m": [5.0, 7.0], "max_len_m": 26.0})
L["street"]["facade"].update({"districts": [0, 1, 2, 3], "ac": 0.25, "ac_max": 1, "ac_zmax": 14.0})
L["street"]["sidewalk"]["districts"] = [0, 1, 2, 3]
json.dump(c, open(os.path.join(CFG, "istanbul_yildirim.json"), "w", encoding="utf-8"), indent=2)
print("wrote configs/istanbul_yildirim.json")
