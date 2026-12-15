"""Aurelion (bosfor_yildirim) exhaust tips, round 4 (R3-CAR-06): they read as closed white cups. After aurelion_exhaust_tone.py
the lip carried a vertex colour of 0.17 linear (white under the garage lamps) and the bore disc sat at the lip plane
(z -2.27) in mid grey, so there was no depth. This sets absolute colours per part of each tip (found as in the tone script):
lip and shell 0.022 (dark satin titanium), inner wall 0.004 (normals toward the axis), bore disc 0.003 moved 9 cm into the tube (z -2.18, the end of the inner wall).
Positions of the disc and vertex colours only. A GLB already done is skipped. LOD0 and LOD1 (LOD2/3 have no tips).
Run:  py -3.10 assets_src/vehicles/hero_reshape/aurelion_exhaust_bore.py [directory]      (numpy only)
"""
import json
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aurelion_exhaust_tone import CAR, parts, view  # noqa: E402

LIP, WALL, DISC = 0.022, 0.004, 0.002
DISC_Z = -2.18


def bore(path):
    buf = bytearray(open(path, "rb").read())
    size = struct.unpack("<I", buf[12:16])[0]
    gltf = json.loads(buf[20:20 + size])
    start = 20 + size + 8
    names = [m.get("name") for m in gltf["materials"]]
    node = next(n for n in gltf["nodes"] if n.get("name") == "trim")
    prim = next(p for p in gltf["meshes"][node["mesh"]]["primitives"] if names[p["material"]] == "M_Trim")
    pos = view(buf, gltf, start, prim["attributes"]["POSITION"])
    nor = view(buf, gltf, start, prim["attributes"]["NORMAL"])
    col = view(buf, gltf, start, prim["attributes"]["COLOR_0"])
    lab = parts(pos, view(buf, gltf, start, prim["indices"]).reshape(-1))
    done = 0
    for part in np.unique(lab[(pos[:, 2] < -2.12) & (np.abs(pos[:, 0]) < 0.17)]):
        own = lab == part
        lo, hi = pos[own].min(axis=0), pos[own].max(axis=0)
        disc_part = hi[2] - lo[2] < 0.001 and (abs(lo[2] + 2.271) < 0.005 or abs(lo[2] - DISC_Z) < 0.001) and lo[1] > 0.43 and hi[1] < 0.56 and 0.04 < abs(lo[0]) and abs(hi[0]) < 0.17
        tube = lo[2] > -2.30 and hi[2] < -2.12 and hi[2] - lo[2] > 0.05 and lo[1] > 0.42 and hi[1] < 0.56 and max(abs(lo[0]), abs(hi[0])) < 0.17
        if disc_part:  # the bore floor: a flat disc at the lip plane, its own part
            col[own, :3] = np.uint16(round(DISC * 65535))
            pos[own, 2] = DISC_Z
            done += 1
        elif tube:
            # inner wall = normals turned to the tube axis (found from the part's own box), lip and outer shell = the rest
            cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
            inward = (nor[:, 0] * (pos[:, 0] - cx) + nor[:, 1] * (pos[:, 1] - cy)) < 0
            wall = own & inward & (nor[:, 2] > -0.6)
            lip = own & ~wall
            for sel, level in ((lip, LIP), (wall, WALL)):  # idempotent: absolute colours
                col[sel, :3] = np.uint16(round(level * 65535))
            print("[bore] %s: lip %d wall %d vertices" % (os.path.basename(path), lip.sum(), wall.sum()))
            done += 1
    assert done == 4, done  # two tubes, two discs
    open(path, "wb").write(buf)
    return True


if __name__ == "__main__":
    args = sys.argv[1:]
    here = os.path.dirname(os.path.abspath(__file__))
    folder = args[0] if args else os.path.join(here, "..", "..", "..", "game", "assets", "vehicles", CAR)
    for lod in (0, 1):
        bore(os.path.join(folder, "%s_lod%d.glb" % (CAR, lod)))
