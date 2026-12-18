"""Aurelion (bosfor_yildirim): the two exhaust tips get a metal tone (directive #036, 2026-12-14). Last "post" step of
vehicle_configs/bosfor_yildirim.json, after aurelion_front.py; edits the shipped LOD0 and LOD1 GLBs in place.

The tips are tubes inside the black trim surface (node "trim", M_Trim) with a vertex colour of 0.003 to 0.012 linear: from
behind, the diffuser, the tips and the paint round them were one black mass, and no material value can reach them alone.
This multiplies the vertex colour of the two tubes by GAIN, so their baked shade stays (lit lip, darker inside). The discs
in their bores stay black. Nothing else in the file changes: same size, same positions, normals, indices and materials.
LOD2 and LOD3 have no tips. A GLB already done is skipped.
Run:  py -3.10 assets_src/vehicles/hero_reshape/aurelion_exhaust_tone.py [directory]      (numpy only; also runs in Blender)
"""
import json
import os
import struct
import sys

import numpy as np

CAR = "bosfor_yildirim"
GAIN = 14.0  # 0.012 -> 0.17 linear at the lip: satin titanium (at 24 the day sun made white rings of them)
TYPES = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}


def view(buf, gltf, start, index):
    """Accessor `index` as a writable array over the GLB's own bytes (packed accessors only, which is what the exporter writes)."""
    a = gltf["accessors"][index]
    v = gltf["bufferViews"][a["bufferView"]]
    t, n = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
    assert v.get("byteStride", t.itemsize * n) == t.itemsize * n, "interleaved accessor"
    at = start + v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(buf, t, a["count"] * n, at).reshape(-1, n)


def parts(pos, idx):
    """Label per vertex of its connected part; vertices at the same place are one (split normals do not cut a part)."""
    _, weld = np.unique(np.round(pos.astype(np.float64) * 5000).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.reshape(-1)
    lab = np.arange(weld.max() + 1)
    tri = weld[idx.reshape(-1, 3)]
    while True:  # label propagation: every triangle takes its lowest label until nothing moves
        low = lab[tri].min(axis=1)
        new = lab.copy()
        for k in range(3):
            np.minimum.at(new, tri[:, k], low)
        if np.array_equal(new, lab):
            return lab[weld]
        lab = new


def tone(path):
    buf = bytearray(open(path, "rb").read())
    size = struct.unpack("<I", buf[12:16])[0]
    gltf = json.loads(buf[20:20 + size])
    start = 20 + size + 8
    names = [m.get("name") for m in gltf["materials"]]
    node = next(n for n in gltf["nodes"] if n.get("name") == "trim")
    prim = next(p for p in gltf["meshes"][node["mesh"]]["primitives"] if names[p["material"]] == "M_Trim")
    pos = view(buf, gltf, start, prim["attributes"]["POSITION"])
    col = view(buf, gltf, start, prim["attributes"]["COLOR_0"])
    lab = parts(pos, view(buf, gltf, start, prim["indices"]).reshape(-1))
    done = 0
    for part in np.unique(lab[(pos[:, 2] < -2.12) & (np.abs(pos[:, 0]) < 0.17)]):
        own = lab == part
        lo, hi = pos[own].min(axis=0), pos[own].max(axis=0)
        tube = lo[2] > -2.30 and hi[2] < -2.12 and hi[2] - lo[2] > 0.05 and lo[1] > 0.42 and hi[1] < 0.56 and max(abs(lo[0]), abs(hi[0])) < 0.17
        if not tube:
            continue
        if col[own, :3].max() > 0.1 * 65535:
            print("[tone] %s: done before, skipped" % os.path.basename(path))
            return False
        col[own, :3] = np.minimum(np.round(col[own, :3] * GAIN), 65535).astype(np.uint16)
        done += 1
        print("[tone] %s: tube x %.3f..%.3f, %d vertices, colour now %.3f..%.3f" % (
            os.path.basename(path), lo[0], hi[0], own.sum(), col[own, 0].min() / 65535, col[own, 0].max() / 65535))
    assert done == 2, "expected the two exhaust tips, found %d" % done
    open(path, "wb").write(buf)
    return True


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    here = os.path.dirname(os.path.abspath(__file__))
    folder = args[0] if args else os.path.join(here, "..", "..", "..", "game", "assets", "vehicles", CAR)
    for lod in (0, 1):
        tone(os.path.join(folder, "%s_lod%d.glb" % (CAR, lod)))
