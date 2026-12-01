"""Writes configs/barcelona_eixample.json (Barcelona - Eixample). Run from the repo root:
  python3 assets_src/world/tracks/barcelona_eixample/make_config.py

Geometry is INSPIRED by the Eixample grid (public knowledge: ~113 m block pitch, 20 m streets, chamfered "xamfra"
junctions, one long diagonal avenue). It is not a survey of real streets and follows no real street one to one.
Grid is axis aligned in Blender (the real grid is rotated about 45 degrees; irrelevant in game).
Loop (clockwise seen from above, Blender X east, Y north):
  Gran Via-like boulevard east (4 blocks) -> chamfer right turn north (3 blocks) -> chamfer left west (1 block)
  -> diagonal avenue south-west (~32 degrees off the grid) -> west (1 block) -> chamfer south back to the boulevard.
Corners are 26 m radius arcs (the chamfer octagon lets a car carry speed); three arc points per corner keep the
Catmull-Rom road on the arc.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
CFG = os.path.join(HERE, "..", "configs")
c = json.load(open(os.path.join(CFG, "istanbul_galata.json"), encoding="utf-8"))
c["id"] = "barcelona_eixample"
c["name"] = "Barcelona - Eixample: boulevard, chamfered grid and diagonal avenue loop"

B = 113.3      # block pitch (m)
R = 32.0       # corner arc radius (chamfered junction; the CR spline tightens it by ~25 %)
# Polyline corners of the loop (clockwise), with district of the leg that LEAVES each corner.
corners = [(0.0, 0.0), (4 * B, 0.0), (4 * B, 3 * B), (3 * B, 3 * B), (1 * B, 1.75 * B), (0.0, 1.75 * B)]
leg_dist = [0, 1, 2, 3, 4, 4]  # boulevard, dreta, upper street, diagonal, esquerra, esquerra (back down)


def unit(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy)
    return dx / n, dy / n, n


cp, dist = [], []
n = len(corners)
for i in range(n):
    p0, p1, p2 = corners[i - 1], corners[i], corners[(i + 1) % n]
    ux, uy, _ = unit(p0, p1)
    vx, vy, _ = unit(p1, p2)
    turn = math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)  # signed turn angle
    t = R * math.tan(abs(turn) / 2.0)  # tangent length from the corner
    a = (p1[0] - ux * t, p1[1] - uy * t)
    b = (p1[0] + vx * t, p1[1] + vy * t)
    # arc mid point: corner pulled toward the inside
    bis_x, bis_y = (vx - ux), (vy - uy)
    bn = math.hypot(bis_x, bis_y)
    off = R / math.cos(abs(turn) / 2.0) - R
    mid = (p1[0] + bis_x / bn * off, p1[1] + bis_y / bn * off)
    for q, d in ((a, leg_dist[i - 1]), (mid, leg_dist[i - 1]), (b, leg_dist[i])):
        cp.append([round(q[0], 2), round(q[1], 2), 0])
        dist.append(d)
    # straight filler points every <= 95 m along the leg
    ex, ey = corners[(i + 1) % n]
    nx, ny, L = unit(p1, (ex, ey))
    t2 = R * math.tan(abs(math.atan2(
        nx * unit((ex, ey), corners[(i + 2) % n])[1] - ny * unit((ex, ey), corners[(i + 2) % n])[0],
        nx * unit((ex, ey), corners[(i + 2) % n])[0] + ny * unit((ex, ey), corners[(i + 2) % n])[1])) / 2.0)
    span = L - t - t2
    k = max(0, int(math.ceil(span / 95.0)) - 1)
    for j in range(1, k + 1):
        s = t + span * j / (k + 1)
        cp.append([round(p1[0] + nx * s, 2), round(p1[1] + ny * s, 2), 0])
        dist.append(leg_dist[i])

# Start on the boulevard: index of the first straight filler after corner 0 (cp 3).
r = c["road"]
r["out_dir"] = "assets_src/world/tracks/barcelona_eixample/road_out"
r["render_dir"] = "assets_src/world/tracks/barcelona_eixample/road_renders"
r["cp"] = cp
r["helper"] = None
r["road_w"] = 16.0           # Eixample carriageway (20 m street minus parking/bike lane)
r["wide_w"] = 20.0
r["narrow_w"] = 12.0
r["edge_barrier"] = 0.55
r["edge_barrier_material"] = "M_Stone_Plinth"
r["narrow_cp"] = None
r["cobble_cp"] = None
r["wide_cp"] = None
r["prom_cp"] = None
r["bank_cp"] = None
r["tube_cp"] = None
r["piers"] = []
r["dist_names"] = ["Gran Via", "Eixample Dreta", "Carrer Alt", "Diagonal", "Eixample Esquerra"]
r["dist_of_pt"] = dist
r["start_cp"] = 4 if len(cp) > 4 else 1
r["gate_cps"] = [min(len(cp) - 1, x) for x in (8, 13, 18, len(cp) - 3)]
r["arrow_cp"] = 2
r["arrow_lanes"] = [-6.0, -2.0, 2.0, 6.0]
r["zebra"] = [[6, 30.0], [11, 20.0], [16, 25.0]]
r["hairpin_cp"] = None
r["lane_lines"] = [-4.0, 0.0, 4.0]
r["lap_range"] = [1300.0, 1700.0]
r["rmin_m"] = 22.0  # tight chamfer junction; CR samples measure 22.5 m at the first corner
r["qa"]["start_label"] = [200.0, -40.0]
r["qa"]["top_center"] = [226.0, 170.0]
r["qa"]["district_labels"] = []
r["qa"]["views"] = []

L = c["layout"]
L["out_dir"] = "assets_src/world/tracks/barcelona_eixample/layout_out"
L["seed"] = 20261201
L["lap_range"] = r["lap_range"]
L["min_cl_m"] = 10.0
L["canopy_min_m"] = 8.0
L["districts"] = {"0": "granvia", "1": "dreta", "2": "alt", "3": "diagonal", "4": "esquerra"}
L["district_names"] = {str(i): nme for i, nme in enumerate(r["dist_names"])}
L["extra_building_catalogs"] = ["assets_src/world/kit_barcelona/out/catalog.json"]
L["extra_prop_catalogs"] = ["assets_src/world/kit_barcelona/out/catalog.json"]
EIX = ["bld_bcn_eixample_a", "bld_bcn_eixample_b", "bld_bcn_eixample_c", "bld_bcn_eixample_d"]
L["bld_pool"] = {
    "0": [EIX[0], EIX[2], EIX[1], EIX[3]],
    "1": [EIX[1], EIX[3], EIX[0], EIX[2]],
    "2": [EIX[2], EIX[0], EIX[3], EIX[1]],
    "3": [EIX[3], EIX[1], EIX[2], EIX[0]],
    "4": [EIX[0], EIX[3], EIX[1], EIX[2]],
}
L["min_storeys"] = {}
# Istanbul sign names are Turkish: no signs here until an original Catalan sign set exists.
L["sign_box"] = {str(i): [] for i in range(5)}
L["sign_blade"] = []
L["sign_p"] = {str(i): 0.0 for i in range(5)}
L["sign_districts"] = []
L["billboard"] = []
L["billboard_count"] = 0
L["tram"] = None
L["quay"] = None
L["pier_lights"] = None
L["plaza"] = []
L["skylines"] = []
L["no_build"] = []
L["lamp_default"] = "lamp_led_double"  # generic kit lamp until an original Barcelona lamp exists
L["lamp_asset"] = {}
L["lamp_on_deck"] = False
L["second_row"] = [[30.0, [0, 1, 2, 3, 4], 0.9], [60.0, [0, 1, 2, 3, 4], 0.7]]
L["second_row_districts"] = [0, 1, 2, 3, 4]
L["furniture"] = [["bcn_bench", 0.04, 2.0], ["bcn_bollard", 0.05, 1.2], ["bcn_planter", 0.03, 2.0], ["litter_bin", 0.04, 1.8]]
# Original Catalan shop signs, Barcelona side-street dressing (shared with the other Barcelona tracks).
import sys  # noqa: E402
sys.path.insert(0, os.path.join(HERE, ".."))
import barcelona_common as bc  # noqa: E402
L["extra_prop_catalogs"] = [bc.KIT_CATALOG, bc.SIGN_CATALOG]
L["sign_box"] = {str(i): bc.SHOP_SIGNS for i in range(5)}
L["sign_blade"] = bc.BLADES
L["sign_p"] = {str(i): 0.2 for i in range(5)}
L["sign_districts"] = [0, 1, 2, 3, 4]
L["neon_cap"] = 0  # no sign fill lights (8-light mesh budget)
bc.street_bcn(c)
# Chamfered "xamfra" corner blocks on the inside of the four right-angle junction turns: the chamfer face fronts the arc apex
# and its two 45 degree wings follow the streets (arc mid offsets from the road's control_offsets_m; inside side measured on
# the centreline tangents). The packer fills the frontage around them.
L["fixed_buildings"] = [{"bid": bid, "side": "left", "s": round(apex - 15.0, 1), "apex": True}
                        for apex, bid in ((24.865, "bld_bcn_xamfra_a"), (464.038, "bld_bcn_xamfra_b"),
                                          (789.945, "bld_bcn_xamfra_a"), (1268.758, "bld_bcn_xamfra_b"))]
out = os.path.join(CFG, "barcelona_eixample.json")
json.dump(c, open(out, "w", encoding="utf-8"), indent=2)
print("wrote", out, "cps", len(cp))
