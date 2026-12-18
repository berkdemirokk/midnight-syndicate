"""Fills the holes of the world-space road AO maps (bake_road_ao_world.py leaves asphalt under a building box unbaked, 0).

The wet asphalt shader multiplies the road's albedo by this map, so a hole is a stretch of black road: Dolapdere s 692-728
was one, by day and by night. Every texel of up-facing M_Asphalt that reads 0 becomes open road (RIM beside a texel that is
not asphalt). Needs numpy and Pillow; run from the repo root: py -3.10 assets_src/pipeline/fill_road_ao_holes.py [--dry]
Updates the ASSET_MANIFEST records of the maps it changes.
"""
import glob
import hashlib
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw

COMP = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC3": 3}
OPEN, RIM, BLACK = 255, 240, 5


def accessor(j, blob, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t, n = np.dtype(COMP[a["componentType"]]), WIDTH[a["type"]]
    off, size = v.get("byteOffset", 0) + a.get("byteOffset", 0), t.itemsize * n
    stride = v.get("byteStride", 0) or size
    raw = np.frombuffer(blob, np.uint8, count=stride * (a["count"] - 1) + size, offset=off)
    at = np.arange(a["count"])[:, None] * stride + np.arange(size)[None]
    return np.frombuffer(raw[at].tobytes(), t).reshape(-1, n)


def asphalt_triangles(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, blob = json.loads(b[20:20 + n]), b[28 + n:]
    out = []
    for node in j["nodes"]:
        if "mesh" not in node:
            continue
        assert not set(node) & {"rotation", "scale", "matrix"}, node["name"]
        shift = np.array(node.get("translation", [0, 0, 0]), float)
        for pr in j["meshes"][node["mesh"]]["primitives"]:
            if j["materials"][pr["material"]]["name"] != "M_Asphalt":
                continue
            p = accessor(j, blob, pr["attributes"]["POSITION"]).astype(float) + shift
            idx = accessor(j, blob, pr["indices"]).astype(int).reshape(-1, 3) if "indices" in pr else np.arange(len(p)).reshape(-1, 3)
            t = p[idx]
            nrm = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
            up = np.abs(nrm[:, 1]) > 0.35 * np.linalg.norm(nrm, axis=1)
            out.append(t[up])
    return np.concatenate(out)


def main():
    manifest = open("ASSET_MANIFEST.json", "rb").read().decode("utf-8")
    for meta in sorted(glob.glob("game/assets/world/*/*_road_ao_world.json")):
        png, glb = meta[:-5] + ".png", meta.replace("_road_ao_world.json", "_road.glb")
        m = json.load(open(meta))
        old = open(png, "rb").read()
        ao = np.array(Image.open(png).convert("L"))
        mask = Image.new("L", (m["width"], m["height"]), 0)
        draw = ImageDraw.Draw(mask)
        for t in asphalt_triangles(glb):
            draw.polygon([((q[0] - m["x0"]) / m["size_x"] * m["width"], (q[2] - m["z0"]) / m["size_z"] * m["height"]) for q in t], fill=1)
        road = np.array(mask).astype(bool)
        inner = road.copy()
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            inner &= np.roll(road, d, axis=ax)
        hole = inner & (ao <= BLACK)
        area = hole.sum() * (m["size_x"] / m["width"]) * (m["size_z"] / m["height"])
        print("%-60s asphalt %7d texels, holes %5d = %.0f m2" % (os.path.basename(png), road.sum(), hole.sum(), area))
        if area < 1.0 or "--dry" in sys.argv:
            continue
        rim = road & ~inner & (ao <= BLACK)
        near = np.zeros_like(hole)
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            near |= np.roll(hole, d, axis=ax)
        ao[hole] = OPEN
        ao[rim & near] = RIM
        Image.fromarray(ao).save(png, optimize=True)
        new = open(png, "rb").read()
        h = hashlib.sha256(old).hexdigest()
        assert manifest.count(h) == 1, png
        at = manifest.index(h)
        head = manifest.rindex('"bytes": %d,' % len(old), 0, at)
        manifest = manifest[:head] + manifest[head:].replace('"bytes": %d,' % len(old), '"bytes": %d,' % len(new), 1).replace(h, hashlib.sha256(new).hexdigest(), 1)
    if "--dry" not in sys.argv:
        open("ASSET_MANIFEST.json", "wb").write(manifest.encode("utf-8"))


if __name__ == "__main__":
    main()
