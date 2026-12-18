"""Tenryu R (kestrel_lynx), rear 3/4: the two chrome tail pipes hung at x +-0.32 m, 0.29 m inside the real outlets (the
dark octagonal mouths of the underbody pipes at x +-0.609, y 0.290, z -2.091), so they floated under the diffuser.
This moves the two pipe parts of node "exhaust" (LOD0 only) and the exhaust_tip_* empties (flame and smoke anchors)
onto those outlets: x +-0.609, y +0.05. Positions and accessor bounds only; same byte size. A GLB already done is skipped.
Plain Python:  py -3.10 assets_src/vehicles/hero_reshape/lynx_pipes.py
"""
import json
import os
import struct

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
PATH = os.path.join(ROOT, "game", "assets", "vehicles", "kestrel_lynx", "kestrel_lynx_lod0.glb")
OUTLET_X, OUTLET_Y, OLD_X, OLD_Y = 0.609, 0.290, 0.32, 0.24

raw = bytearray(open(PATH, "rb").read())
jl = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + jl])
bin_off = 20 + jl + 8
node = next(n for n in j["nodes"] if n["name"] == "exhaust")
acc = j["accessors"][j["meshes"][node["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
bv = j["bufferViews"][acc["bufferView"]]
off = bin_off + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
pos = np.frombuffer(raw, dtype=np.float32, count=acc["count"] * 3, offset=off).reshape(-1, 3)
moved = 0
for side in (-1.0, 1.0):
    m = (pos[:, 2] < -2.10) & (pos[:, 0] * side > 0.27) & (pos[:, 0] * side < 0.37) & (pos[:, 1] < 0.30)
    if m.sum() == 72:
        pos[m, 0] += side * (OUTLET_X - OLD_X)
        pos[m, 1] += OUTLET_Y - OLD_Y
        moved += 1
if moved == 0:
    raise SystemExit("already done")
assert moved == 2, moved
acc["min"], acc["max"] = [float(x) for x in pos.min(0)], [float(x) for x in pos.max(0)]
for n in j["nodes"]:
    if n["name"].startswith("exhaust_tip_"):
        t = n["translation"]
        n["translation"] = [OUTLET_X if t[0] > 0 else -OUTLET_X, OUTLET_Y, t[2]]
new_json = json.dumps(j, separators=(",", ":")).encode()
if len(new_json) > jl:
    raise SystemExit("json grew")
raw[20:20 + jl] = new_json + b" " * (jl - len(new_json))
open(PATH, "wb").write(raw)
print("pipes moved to the outlets")
