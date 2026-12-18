"""Lowers the ground mesh of a shipped road GLB where it lies over the road (the mouths of the underpass, Maslak and City 01:
up to 0.44 m of bare ground across every lane for 12-24 m). Vertices of M_Ground within REACH_M of the road's edge that stand
between DROP_M under and OVER_M over the road surface go to DROP_M under it. Positions only, in place; needs numpy.

Run from the repo root: py -3.10 assets_src/pipeline/drop_ground_under_road.py istanbul_maslak city_01
Updates the ASSET_MANIFEST record of each GLB it changes.
"""
import hashlib
import json
import struct
import sys

import numpy as np

REACH_M, DROP_M, OVER_M = 5.0, 0.3, 1.5


def main():
    for track in sys.argv[1:]:
        base = "game/assets/world/%s/%s" % (track, track)
        old = open(base + "_road.glb", "rb").read()
        n = struct.unpack("<I", old[12:16])[0]
        j = json.loads(old[20:20 + n])
        data = bytearray(old[28 + n:])
        road = json.load(open(base + "_centerline.json", encoding="utf-8"))["samples"]
        p = np.array([s["pos"] for s in road])
        r = np.array([s["right"] for s in road])
        half = np.array([s["width"] for s in road]) / 2
        moved = 0
        for node in j["nodes"]:
            if "mesh" not in node:
                continue
            shift = np.array(node.get("translation", [0, 0, 0]), float)
            for pr in j["meshes"][node["mesh"]]["primitives"]:
                if j["materials"][pr["material"]]["name"] != "M_Ground":
                    continue
                a = j["accessors"][pr["attributes"]["POSITION"]]
                v = j["bufferViews"][a["bufferView"]]
                off, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or 12
                ys = []
                for i in range(a["count"]):
                    q = np.array(struct.unpack_from("<3f", data, off + i * step)) + shift
                    k = int(np.argmin((p[:, 0] - q[0]) ** 2 + (p[:, 2] - q[2]) ** 2))
                    lat = abs((q[0] - p[k, 0]) * r[k, 0] + (q[2] - p[k, 2]) * r[k, 2])
                    along = np.hypot(q[0] - p[k, 0], q[2] - p[k, 2])
                    if along < half[k] + REACH_M and lat < half[k] + REACH_M and p[k, 1] - DROP_M < q[1] < p[k, 1] + OVER_M:
                        q[1] = p[k, 1] - DROP_M
                        struct.pack_into("<f", data, off + i * step + 4, q[1] - shift[1])
                        moved += 1
                    ys.append(q[1] - shift[1])
                a["min"][1], a["max"][1] = float(np.float32(min(ys))), float(np.float32(max(ys)))
        head = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
        head += b" " * (-len(head) % 4)
        new = struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(data)) + struct.pack("<II", len(head), 0x4E4F534A) + head
        new += old[20 + n:28 + n] + bytes(data)
        print(track, "ground vertices lowered:", moved)
        open(base + "_road.glb", "wb").write(new)
        m = open("ASSET_MANIFEST.json", "rb").read().decode("utf-8")
        h = hashlib.sha256(old).hexdigest()
        assert m.count(h) == 1, track
        at = m.index(h)
        top = m.rindex('"bytes": %d,' % len(old), 0, at)
        m = m[:top] + m[top:].replace('"bytes": %d,' % len(old), '"bytes": %d,' % len(new), 1).replace(h, hashlib.sha256(new).hexdigest(), 1)
        open("ASSET_MANIFEST.json", "wb").write(m.encode("utf-8"))


if __name__ == "__main__":
    main()
