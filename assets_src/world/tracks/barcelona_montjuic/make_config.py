"""configs/barcelona_montjuic.json - Montjuic: technical park-hill loop (python3 .../make_config.py from the repo root).
Inspired by the winding park roads of a city hill (stone walls, terraces, gardens, a castle above the city). Not a survey.
LIMIT: the road pipeline is flat (height only as viaduct/trench), so the hill is told by retaining walls, terraced
gardens and the panorama, not by gradient. A real climb needs pipeline elevation work (BLOCKERS.md).
Clockwise; tight corners (R 22-30) and one 30 m-radius hairpin."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import barcelona_common as bc

# (x, y, corner radius, district of the leg leaving the corner)
P = [(0, 0, 30, 0), (240, -10, 26, 1), (330, 70, 30, 1), (300, 190, 24, 2), (380, 260, 26, 2), (330, 360, 30, 3),
     (160, 330, 24, 3), (90, 230, 28, 4), (-30, 250, 30, 4), (-90, 120, 26, 0)]
cp, dist = bc.polyline_cps(P, step=80.0)
c = bc.base_config("barcelona_montjuic", "Barcelona - Montjuic: park hill roads, stone walls, castle panorama",
                   cp, dist, ["Avinguda de l'Estadi", "Jardins", "Mirador", "Camí del Castell", "Passeig de Miramar"],
                   ["estadi", "jardins", "mirador", "castell", "miramar"], [1300.0, 1800.0], 20261202)
c["road"]["road_w"] = 12.0
c["road"]["lane_lines"] = [-3.0, 0.0, 3.0]
c["road"]["rmin_m"] = 18.0
c["layout"]["min_cl_m"] = 8.5  # 12 m road: the building line sits 9.8 m from the centreline
c["layout"]["canopy_min_m"] = 7.0
c["layout"]["bld_pool"] = {str(i): ["bld_bcn_villa_a", "bld_bcn_med_white_a", "bld_bcn_eixample_b"] for i in range(5)}
c["layout"]["second_row"] = [[40.0, [0, 4], 0.5]]
# Park hill: gardens and terraces instead of continuous frontage on the hill legs.
c["layout"]["no_build"] = [{"side": "right", "s": [260.0, 700.0]}, {"side": "left", "s": [650.0, 1050.0]}]
c["layout"]["second_row_districts"] = [0, 4]
bc.write(c)
