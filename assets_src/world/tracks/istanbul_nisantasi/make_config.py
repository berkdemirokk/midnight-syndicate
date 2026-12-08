"""Writes configs/istanbul_nisantasi.json (Nisantasi Prestige Loop) from the Taksim config. Run from the repo root:
  python3 assets_src/world/tracks/istanbul_nisantasi/make_config.py

Centreline: nisantasi_centerline_design.json (agent/expansion-design 4c5ba2c4): closed, counter-clockwise, about 1.24 km,
hand-simplified ESTIMATE from OpenStreetMap street names (ODbL, reference only), heights estimated (-2.9 to +5 m, near
flat). Start on Tesvikiye Caddesi, easy left past the mosque, the double-left hairpin through Valikonagi / Rumeli (the
signature corner), the long Abdi Ipekci sweeper down, left into Bronz Sokagi past the gallery corner, left home on an
invented link. Real one-way rules are ignored (closed fictional event route). Premium district: wider pavements,
stone fronts, no neon; the pools take the Nisantasi families (bld_ns_*) when the kit has them.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
CFG = os.path.join(HERE, "..", "configs")
design = json.load(open(os.path.join(HERE, "nisantasi_centerline_design.json"), encoding="utf-8"))
PTS = design["points"]
BASE_H = -2.9

c = json.load(open(os.path.join(CFG, "istanbul_taksim.json"), encoding="utf-8"))
c["id"] = "istanbul_nisantasi"
c["name"] = "Nisantasi Prestige Loop: Tesvikiye, Valikonagi hairpin, Abdi Ipekci sweeper, Bronz Sokagi (fictional closed route)"
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/istanbul_nisantasi/road_out"
r["render_dir"] = "assets_src/world/tracks/istanbul_nisantasi/road_renders"
r["cp"] = [[float(p[0]), float(-p[1]), round(float(p[2]) - BASE_H, 2)] for p in PTS]
# Playability: the design apexes of the gallery corner (cp 40) and the Bronz -> home link corner (cp 44) give 5.9-6 m radii, and the two hairpin lefts (cp 17, 21) 7.5 m on the spline; pulled toward
# the chord of its neighbours (as Yildirim's CORNER_PULL) so the tightest bend stays near 9-10 m.
CORNER_PULL = {17: 0.35, 21: 0.35, 40: 0.5, 44: 0.5}
for _i, _f in CORNER_PULL.items():
    _a, _b, _c = r["cp"][_i - 1], r["cp"][_i], r["cp"][(_i + 1) % len(r["cp"])]
    for _k in (0, 1):
        r["cp"][_i][_k] = round(_b[_k] + _f * (0.5 * (_a[_k] + _c[_k]) - _b[_k]), 1)
# Feel-first pass (owner after the iPhone test, 2026-12-08): open, fast boulevards. Tesvikiye after the grid (cp 5-16) and the
# Abdi Ipekci run (cp 21-36) become S sweepers: control points i0..i1 move sideways by amp * sin(pi * k * t), t 0..1 along the
# run, so the run ends, the grid (cp 0-4) and the hairpin keep their shape. Radii stay above 190 m.
SWEEPS = [(6, 16, 10.0, 2), (22, 36, 16.0, 2)]  # from cp 6: the start line (cp 4, s 101) stays on the straight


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
n = len(r["cp"])
# three lanes of 4.2 m; the Valikonagi double-left keeps two lanes at 10.5 m
r["road_w"] = 12.6
r["narrow_w"] = 10.5
r["narrow_cp"] = [16, 23]
r["arrow_lanes"] = [-4.2, 0.0, 4.2]
r["grade_max"] = 0.04
r["dist_names"] = ["Teşvikiye Caddesi", "Valikonağı Virajı", "Abdi İpekçi Caddesi", "Bronz Sokağı"]
r["dist_of_pt"] = [0] * 17 + [1] * 5 + [2] * 15 + [3] * (n - 37)
assert len(r["dist_of_pt"]) == n
r["start_cp"] = 4            # on Tesvikiye, the grid behind it on the straight from the home link
r["gate_cps"] = [9, 21, 30, 41]
r["arrow_cp"] = 6
r["hairpin_cp"] = [17, 21]
r["zebra"] = [[2, 6.0], [14, 6.0], [33, 6.0], [47, 6.0]]
r["lane_lines"] = [-2.1, 2.1]
r["lap_range"] = [1100.0, 1400.0]
r["rmin_m"] = 9.0
r["qa"]["start_label"] = [0.0, 0.0]
r["qa"]["top_center"] = [-150.0, 100.0]
r["qa"]["top_scale"] = 600.0
Ly = c["layout"]
Ly["out_dir"] = "assets_src/world/tracks/istanbul_nisantasi/layout_out"
Ly["seed"] = 20261204
Ly["lap_range"] = [1100.0, 1400.0]
Ly["min_cl_m"] = 8.0
Ly["canopy_min_m"] = 6.0
Ly["racing_line_max_shift_m"] = 3.2
Ly["districts"] = {"0": "tesvikiye", "1": "valikonagi", "2": "abdiipekci", "3": "bronz"}
Ly["district_names"] = {str(i): nm for i, nm in enumerate(r["dist_names"])}
Ly["sign_p"] = {"0": 0.9, "1": 0.7, "2": 0.9, "3": 0.8}
# the Beyaz Konak landmark (bld_ns_l1) at the Valikonagi hairpin, right side; it was a hand swap of one bld_ns_b1 in the old
# layout (b72646d6), a fixed block since the three-lane rebuild (2026-12-08) so a rebuild keeps it
Ly["fixed_buildings"] = [{"bid": "bld_ns_l1", "side": "right", "s": 432.0}]
Ly["extra_building_catalogs"] = ["assets_src/world/kit_istanbul/out/catalog.json", "assets_src/world/kit_istanbul_modular/out/catalog.json"]
KIT = os.path.join(HERE, "..", "..", "kit_istanbul_modular", "out", "catalog.json")
cat = json.load(open(KIT, encoding="utf-8"))
items = cat.get("buildings") if isinstance(cat.get("buildings"), list) else list(cat.get("items", {}).values())
ids = sorted(str(b["id"]) for b in items)
ns = [i for i in ids if i.startswith("bld_ns_")]
stone = [i for i in ids if i.startswith("bld_dd_g") or i.startswith("bld_tk_")]
if len(ns) >= 7:
    # Nisantasi families: Belle-Epoque a1-a3, Art Deco corner block b1, the Hunkar Motor Salonu showroom s1 (once in the two main streets);
    # one existing apartman per pool only for variety.
    Ly["bld_pool"] = {"0": ["bld_ns_a1", "bld_ns_a2", "bld_ns_a3", "bld_ns_a4", "bld_ns_b1", "bld_ns_b2", "bld_ns_s1", "bld_apt_c1"],
                      "1": ["bld_ns_a1", "bld_ns_a2", "bld_ns_a3", "bld_ns_a4", "bld_ns_b1", "bld_ns_b2", "bld_apt_c2"],
                      "2": ["bld_ns_a1", "bld_ns_b1", "bld_ns_b2", "bld_ns_s1", "bld_ns_a3", "bld_ns_a4", "bld_ns_a2"],
                      "3": ["bld_ns_a2", "bld_ns_a3", "bld_ns_a1", "bld_ns_a4", "bld_ns_b1", "bld_ns_b2"]}
    import city_sign_fit
    Ly["sign_fit"]["bays"].update(city_sign_fit.sign_fit_bays())
else:
    # Until the Nisantasi families exist: the stone ahsap rows first, then all ten apartman blocks (mixed widths and heights).
    base = ns or stone or ["bld_ahsap_row_a", "bld_ahsap_row_b", "bld_ahsap_row_c", "bld_apt_a1", "bld_apt_a2", "bld_apt_b1", "bld_apt_b2",
                           "bld_apt_c1", "bld_apt_c2", "bld_apt_d1", "bld_apt_d2", "bld_apt_e1"]
    Ly["bld_pool"] = {str(i): base for i in range(4)}
PCAT = os.path.join(HERE, "props_out", "catalog.json")
if os.path.exists(PCAT):
    pit = json.load(open(PCAT, encoding="utf-8")).get("items", {})
    signs = sorted(k for k in (pit.keys() if isinstance(pit, dict) else [x.get("id") for x in pit]) if "sign_box" in str(k))
    rel = "assets_src/world/tracks/istanbul_nisantasi/props_out/catalog.json"
    if rel not in Ly["extra_prop_catalogs"]:
        Ly["extra_prop_catalogs"].append(rel)
    if signs:
        Ly["sign_box"] = {str(i): signs for i in range(4)}
json.dump(c, open(os.path.join(CFG, "istanbul_nisantasi.json"), "w", encoding="utf-8"), indent=2)
length = sum(math.dist(PTS[i][:2], PTS[(i + 1) % len(PTS)][:2]) for i in range(len(PTS)))
print("wrote configs/istanbul_nisantasi.json: %d cp, polyline %.0f m, pool %s" % (n, length, "ns" if ns else ("stone" if stone else "apt")))
