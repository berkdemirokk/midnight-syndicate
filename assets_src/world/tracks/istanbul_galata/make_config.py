"""Writes configs/istanbul_galata.json from the Ortakoy config (same kit and prop tables) with the Karakoy - Galata
road, districts and building pools. Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_galata/make_config.py

Layout (clockwise, water on the left of the quay, as on the Ortakoy track so FarScenery's far shore lines up):
  Karakoy Rihtim (quay, promenade, pier, warehouses) -> Bankalar Caddesi (wide street, tram) -> Kule Meydani (cobbled
  right-hander around the tower square) -> Yuksek Kaldirim (narrow cobbled S-bends) -> Persembe Pazari (back to the quay).
The pipeline models height only as a viaduct or a trench, so the district is flat: the tower stands on a terrace.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = os.path.join(HERE, "..", "configs")
c = json.load(open(os.path.join(CFG, "istanbul_bogaz.json"), encoding="utf-8"))
c["id"] = "istanbul_galata"
c["name"] = "Karakoy - Galata: quay, bank street and tower square loop"
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/istanbul_galata/road_out"
r["render_dir"] = "assets_src/world/tracks/istanbul_galata/road_renders"
r["cp"] = [[150, 300, 0], [262, 285, 0], [305, 190, 0], [312, 70, 0], [305, -50, 0], [262, -140, 0], [160, -172, 0],
           [40, -168, 0], [-60, -130, 0], [-110, -60, 0], [-130, 30, 0], [-95, 115, 0], [-10, 165, 0], [60, 225, 0],
           [100, 285, 0]]
r["narrow_cp"] = [12, 14]
r["cobble_cp"] = [9, 14]
r["prom_cp"] = [1, 5]
r["piers"] = [{"cp": 3, "s": 10.0, "len": 34.0, "w": 7.0}]
r["dist_names"] = ["Karakoy Rihtim", "Bankalar Caddesi", "Kule Meydani", "Yuksek Kaldirim", "Persembe Pazari"]
r["dist_of_pt"] = [4, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 4]
# The grid stands on the cobbles before the tower square: the first frame of a race shows the tower over the open
# square and the tram wires, not barriers and open water (start_cp 2, the quay, was the first build).
r["start_cp"] = 9
r["gate_cps"] = [11, 13, 3, 6]
r["arrow_cp"] = 10
r["zebra"] = [[3, 55.0], [7, 25.0]]
r["lap_range"] = [1400.0, 1750.0]
r["qa"]["start_label"] = [-160.0, -60.0]
L = c["layout"]
L["out_dir"] = "assets_src/world/tracks/istanbul_galata/layout_out"
L["seed"] = 20261129
L["lap_range"] = [1400.0, 1750.0]
L["districts"] = {"0": "rihtim", "1": "bankalar", "2": "kule", "3": "kaldirim", "4": "pazar"}
L["district_names"] = {str(i): n for i, n in enumerate(r["dist_names"])}
# Pools pick the look: bld_market gets the brick apartment pictures, the wooden rows and the yali get the bay-window
# pictures (PhotoFronts.SETS["istanbul_galata"]). The kit warehouses (bld_waterfront) were tried on the quay and read
# as plain boxes beside the start grid, so the quay is brick apartments too.
# Second pass: the wooden bay-window rows (the Ortakoy pictures) stay only around the tower square and on part of the
# cobbled bends; the quay, the market and the bank street are brick and stone blocks (market and neon-sign pictures,
# and the modern office pictures on the yali slots of the bank street).
L["bld_pool"] = {
    "0": ["bld_market_02_b", "bld_market_02_a", "bld_market_01_a", "bld_yali_c", "bld_market_01_b"],
    "1": ["bld_yali_c", "bld_market_02_b", "bld_yali_c", "bld_market_02_a", "bld_market_01_a"],
    "2": ["bld_ahsap_row_a", "bld_ahsap_row_b", "bld_market_01_b", "bld_ahsap_row_c"],
    "3": ["bld_market_02_a", "bld_ahsap_row_b", "bld_market_01_a", "bld_market_01_b"],
    "4": ["bld_market_02_b", "bld_market_01_b", "bld_market_02_a", "bld_market_01_a"],
}
L["tram"] = {"asset": "tram_rail_segment", "cps": [5, 13], "pole_clear_m": 1.4, "u": 2.3, "step_m": 12.0}
L["plaza"] = [
    {"cp": 2, "s": 50, "side": "left", "off": 11.6, "asset": "simit_cart", "y": 0.15, "face": "road"},
    {"cp": 4, "s": 20, "side": "left", "off": 11.4, "asset": "fish_cart", "y": 0.15, "face": "road"},
]
L["skylines"] = []
L["no_build"] = [{"side": "right", "s": [935.0, 1152.0]}]  # the tower square: the landmark stands 38 m right of s 1080
json.dump(c, open(os.path.join(CFG, "istanbul_galata.json"), "w", encoding="utf-8"), indent=2)
print("wrote configs/istanbul_galata.json")
