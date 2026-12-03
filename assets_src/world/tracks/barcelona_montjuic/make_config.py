"""configs/barcelona_montjuic.json - Montjuic: technical park-hill loop (python3 .../make_config.py from the repo root).
Inspired by the winding park roads of a city hill (stone walls, terraces, gardens, a castle above the city). Not a survey.
Elevation (2026-12-01): the terrain-following road pipeline and the grade-aware AI profile of the Istanbul lane (PR #13,
road.terrain_follow, road.grade_max, Track.grade_profile) give the loop a real climb: a smooth ESTIMATED profile, about 28 m
from the stadium avenue up to the Mirador / Cami del Castell section and back down Passeig de Miramar (at most about 6.4 %).
The heights are a design estimate, not survey data.
Clockwise; tight corners (R 22-30) and one 30 m-radius hairpin."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import barcelona_common as bc

# (x, y, corner radius, district of the leg leaving the corner)
P = [(0, 0, 30, 0), (240, -10, 26, 1), (330, 70, 30, 1), (300, 190, 24, 2), (380, 260, 26, 2), (330, 360, 30, 3),
     (160, 330, 24, 3), (90, 230, 28, 4), (-30, 250, 30, 4), (-90, 120, 26, 0)]
cp, dist = bc.polyline_cps(P, step=80.0)
import math
RISE_M, PEAK_AT = 28.0, 0.55  # estimated hill: peak about 28 m above the start, a little past half the lap
_seg = [math.dist(cp[i][:2], cp[(i + 1) % len(cp)][:2]) for i in range(len(cp))]
_s, _L = 0.0, sum(_seg)
for i in range(len(cp)):
    f = _s / _L
    g = f / PEAK_AT * 0.5 if f < PEAK_AT else 0.5 + (f - PEAK_AT) / (1.0 - PEAK_AT) * 0.5  # peak lands at PEAK_AT
    cp[i] = [cp[i][0], cp[i][1], round(RISE_M * 0.5 * (1.0 - math.cos(2.0 * math.pi * g)), 2)]
    _s += _seg[i]
c = bc.base_config("barcelona_montjuic", "Barcelona - Montjuic: park hill roads, stone walls, castle panorama",
                   cp, dist, ["Avinguda de l'Estadi", "Jardins", "Mirador", "Camí del Castell", "Passeig de Miramar"],
                   ["estadi", "jardins", "mirador", "castell", "miramar"], [1300.0, 1800.0], 20261202)
c["road"]["road_w"] = 12.0
c["road"]["lane_lines"] = [-3.0, 0.0, 3.0]
c["road"]["rmin_m"] = 18.0
c["road"]["terrain_follow"] = True
c["road"]["grade_max"] = 0.08
c["layout"]["min_cl_m"] = 8.5  # 12 m road: the building line sits 9.8 m from the centreline
c["layout"]["canopy_min_m"] = 7.0
c["layout"]["bld_pool"] = {str(i): ["bld_bcn_villa_a", "bld_bcn_med_white_a", "bld_bcn_eixample_b"] for i in range(5)}
c["layout"]["second_row"] = [[40.0, [0, 4], 0.5]]
# Park hill: gardens and terraces instead of continuous frontage on the hill legs.
c["layout"]["no_build"] = [{"side": "right", "s": [260.0, 700.0]}, {"side": "left", "s": [650.0, 1050.0]}]
c["layout"]["second_row_districts"] = [0, 4]
c["layout"]["sign_p"] = {str(i): 0.25 for i in range(5)}
c["layout"]["furniture"] = c["layout"]["furniture"] + [["palm", 0.05, 2.4]]  # park palms between the planes and cypresses
bc.retaining_walls(c, [("right", 250.0, 710.0), ("left", 640.0, 1060.0)])  # hill legs: terraces held by stone walls
bc.write(c)
