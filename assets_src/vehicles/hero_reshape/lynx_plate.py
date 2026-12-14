"""Tenryu R (kestrel_lynx), seen from behind: the number plate was hidden behind its own bumper.

The plate quad of LOD0 sat at z = -2.203, 4 cm inside the bumper lip (the lip is at -2.245 to -2.26 across the plate's
width, y 0.40 to 0.52), so the lip cut the top of the number off at LOD0 and sliced through it at LOD1 (which copies the
LOD0 quad, see CarLod._plate_on_lod1). This moves the four plate vertices to z = -2.266, 6 mm outside the lip: a plate
bolted on the bumper, whole. Nothing else in the file changes (4 floats and the accessor bounds). CarLod.PLATE_LIFT_OWN
no longer needs its lynx entry (the old 4 cm lift cleared the bumper at LOD1).
Plain Python, no Blender:  py -3.10 assets_src/vehicles/hero_reshape/lynx_plate.py
"""
import json
import os
import struct

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
PATH = os.path.join(ROOT, "game", "assets", "vehicles", "kestrel_lynx", "kestrel_lynx_lod0.glb")
Z = -2.266

raw = bytearray(open(PATH, "rb").read())
jl = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + jl])
bin_off = 20 + jl + 8
node = next(n for n in j["nodes"] if n["name"] == "plate_rear")
acc = j["accessors"][j["meshes"][node["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
bv = j["bufferViews"][acc["bufferView"]]
off = bin_off + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
pos = np.frombuffer(raw, dtype=np.float32, count=acc["count"] * 3, offset=off).reshape(-1, 3)
pos[:, 2] = Z  # writes into raw
acc["min"][2] = acc["max"][2] = Z
new_json = json.dumps(j, separators=(",", ":")).encode()
old_json = bytes(raw[20:20 + jl])
# keep the JSON chunk length: pad with spaces (the original already is padded, and the bounds change by a few characters)
if len(new_json) > jl:
    raise SystemExit("json grew: rewrite the chunk instead")
raw[20:20 + jl] = new_json + b" " * (jl - len(new_json))
open(PATH, "wb").write(raw)
print("plate z ->", Z)
