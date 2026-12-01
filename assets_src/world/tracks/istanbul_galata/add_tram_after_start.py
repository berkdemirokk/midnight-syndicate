"""Adds tram_rail_segment instances on the Galata road AFTER the start line (race s 990 to 1392), so the rails and the
catenary are in the chase view from GO. The generator (build_layout.py place_tram) only lays rails over control points
5..9 (s 576 to 984), which are behind the grid. Idempotent: segments with s_offset_m >= FIRST_S are replaced.
Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_galata/add_tram_after_start.py [--check]
Same maths as build_layout.place_tram: segment origin at its far end, local -Z (pole side) right of travel, u = 2.3 m."""
import json
import math
import sys

LAYOUT = "game/assets/world/istanbul_galata/istanbul_galata_layout.json"
CENTRE = "game/assets/world/istanbul_galata/istanbul_galata_centerline.json"
FIRST_S = 990.0
LAST_S = 1392.0
STEP = 12.0
U = 2.3
Y = 0.03

lay = json.load(open(LAYOUT))
cl = json.load(open(CENTRE))
samples = cl["samples"]
n = len(samples)
sp = cl["sample_spacing_m"]
ref = [i for i in lay["instances"] if i.get("asset") == "tram_rail_segment" and i["s_offset_m"] < FIRST_S - 1.0]
lay["instances"] = [i for i in lay["instances"] if not (i.get("asset") == "tram_rail_segment" and i["s_offset_m"] >= FIRST_S - 1.0)]
proto = dict(ref[-1])
new = []
s = FIRST_S
while s + STEP <= LAST_S:
    j = int(round((s + STEP) / sp)) % n  # s_offset_m of an instance is its far end, as in the generator
    sm = samples[j]
    tx, tz = sm["tangent"][0], sm["tangent"][2]
    rx, rz = sm["right"][0], sm["right"][2]
    px = sm["pos"][0] + rx * U
    pz = sm["pos"][2] + rz * U
    yaw = math.atan2(-rx, -rz)
    inst = dict(proto)
    inst.update(position=[round(px, 3), Y, round(pz, 3)], yaw=round(yaw, 5), s_offset_m=round(j * sp, 2), side="right")
    new.append(inst)
    s += STEP
# self-check against an existing generator-placed segment: re-derive the last reference one
r = ref[-1]
j = int(round(r["s_offset_m"] / sp)) % n
sm = samples[j]
chk = (sm["pos"][0] + sm["right"][0] * U, sm["pos"][2] + sm["right"][2] * U, math.atan2(-sm["right"][0], -sm["right"][2]))
print("self-check pos err %.3f %.3f yaw err %.4f" % (chk[0] - r["position"][0], chk[1] - r["position"][2],
      ((chk[2] - r["yaw"] + math.pi) % (2 * math.pi)) - math.pi))
if "--check" in sys.argv:
    sys.exit(0)
lay["instances"].extend(new)
json.dump(lay, open(LAYOUT, "w"), separators=(",", ":"))
print("added", len(new), "segments")
