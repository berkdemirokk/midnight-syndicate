"""configs/barcelona_garraf.json - Garraf: coastal cliff road loop (python3 .../make_config.py from the repo root).
Inspired by a Mediterranean cliff road between hills and sea: coastal bends with open sea on the left (clockwise loop,
promenade/water band from build_road prom_cp), stone retaining walls, few buildings. Not a survey."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import barcelona_common as bc

# Clockwise: the coast leg (sea outside = left of travel) runs from corner 0 to corner 4 along y ~ 0..-60.
P = [(0, 0, 40, 0), (180, 30, 45, 0), (360, -20, 40, 1), (520, 20, 45, 1), (640, -30, 35, 2), (600, -200, 30, 3),
     (420, -230, 40, 3), (220, -180, 35, 4), (40, -220, 30, 4), (-60, -110, 35, 0)]
# reverse direction so the travel is clockwise seen from above (sea on the left = north/outside)
P = [(x, -y, r, d) for (x, y, r, d) in P]
# Travel clockwise (sea on the left = south/outside): reverse, start at the east end of the coast (old corner 4),
# then each corner names the district of the leg it opens.
P = list(reversed(P))
k = [i for i, q in enumerate(P) if q[0] == 640][0]
P = P[k:] + P[:k]
DIST = [2, 1, 1, 0, 0, 4, 4, 3, 3, 2]  # coast legs first: cala, cliffs, cliffs, costa, costa, then inland
P = [(x, y, r, DIST[i]) for i, (x, y, r, _) in enumerate(P)]
cp, dist = bc.polyline_cps(P, step=90.0)
coast = [i for i, q in enumerate(cp) if q[1] < 45.0]
run = [coast[0]]
for i in coast[1:]:
    if i == run[-1] + 1:
        run.append(i)
coast = run  # first contiguous run of seaside points (cp 0 is the inland tangent of the first corner)
c = bc.base_config("barcelona_garraf", "Garraf coast: cliff bends, retaining walls, sea views", cp, dist,
                   ["Costa", "Penya-segats", "Cala", "Turó", "Pinars"], ["costa", "penyasegat", "cala", "turo", "pinar"],
                   [1700.0, 2200.0], 20261203)
c["road"]["prom_cp"] = [coast[0], coast[-1]]
c["road"]["lap_range"] = [1500.0, 2100.0]
c["layout"]["lap_range"] = [1500.0, 2100.0]
c["road"]["start_cp"] = 3
c["layout"]["bld_pool"] = {str(i): ["bld_bcn_med_white_a", "bld_bcn_med_white_b", "bld_bcn_villa_a"] for i in range(5)}
c["layout"]["second_row"] = []
c["layout"]["second_row_districts"] = []
c["layout"]["quay"] = None
c["layout"]["furniture"] = c["layout"]["furniture"] + [["palm", 0.06, 2.4]]
bc.coast_quay(c, 0.25)
bc.retaining_walls(c, [("right", 0.0, 1650.0)])  # landward cut of the cliff road wherever no house stands
c["layout"]["sign_box"] = {str(i): bc.COAST_SIGNS for i in range(5)}
c["layout"]["sign_p"] = {str(i): 0.3 for i in range(5)}
bc.write(c)
