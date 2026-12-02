"""configs/barcelona_sitges.json - Sitges: seaside boulevard, white town, marina (python3 .../make_config.py, repo root).
Inspired by a Mediterranean resort: a palm-lined seafront boulevard (open sea on the left, clockwise), white houses and
seaside mansions, a marina leg and a short old-town section. Not a survey."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import barcelona_common as bc

P = [(0, 0, 34, 0), (420, 0, 34, 1), (520, -60, 32, 1), (560, -180, 30, 2), (430, -240, 30, 2), (260, -200, 30, 3),
     (120, -250, 30, 3), (-40, -170, 32, 4), (-80, -60, 34, 0)]
P = [(x, -y, r, d) for (x, y, r, d) in P]
P = list(reversed(P))
P = [(x, y, r, P[(i + 1) % len(P)][3]) for i, (x, y, r, d) in enumerate(P)]
cp, dist = bc.polyline_cps(P, step=85.0)
c = bc.base_config("barcelona_sitges", "Sitges: palm boulevard, white town, marina", cp, dist,
                   ["Passeig Marítim", "Port", "Vila Blanca", "Cases d'Indians", "Platja"],
                   ["passeig", "port", "vila", "indians", "platja"], [1400.0, 1900.0], 20261204)
# Seafront: the y ~ 0 boulevard leg (sea on the left = south, outside of the clockwise loop).
sea = [i for i, q in enumerate(cp) if abs(q[1]) < 40.0 and -10.0 < q[0] < 430.0]
c["road"]["prom_cp"] = [min(sea), max(sea)]
print("seafront cps", sea)
c["road"]["road_w"] = 15.0
c["layout"]["bld_pool"] = {"0": ["bld_bcn_villa_a", "bld_bcn_med_white_a", "bld_bcn_med_white_b"],
                           "1": ["bld_bcn_med_white_b", "bld_bcn_med_white_a"],
                           "2": ["bld_bcn_med_white_a", "bld_bcn_med_white_b", "bld_bcn_eixample_d"],
                           "3": ["bld_bcn_villa_a", "bld_bcn_med_white_a"],
                           "4": ["bld_bcn_med_white_b", "bld_bcn_villa_a"]}
c["layout"]["furniture"] = c["layout"]["furniture"] + [["palm", 0.4, 2.2]]  # palm-lined boulevard
bc.coast_quay(c, 0.9)  # palm-lined seafront
c["layout"]["sign_box"] = {str(i): bc.COAST_SIGNS for i in range(5)}
# Seafront hotels on the land side of the boulevard (water side is the left, s ~ 980-1460 m on the shipped centreline)
c["layout"]["fixed_buildings"] = [
    {"bid": "bld_bcn_eixample_d", "side": "right", "s": 1010.0, "sign": "sign_bcn_hotel_ona_8m", "anchor": "anchor_sign_03"},
    {"bid": "bld_bcn_eixample_b", "side": "right", "s": 1180.0, "sign": "sign_bcn_hotel_salnitre_8m", "anchor": "anchor_sign_03"},
    {"bid": "bld_bcn_eixample_d", "side": "right", "s": 1350.0, "sign": "sign_bcn_hotel_vela_8m", "anchor": "anchor_sign_03"},
]
bc.write(c)
