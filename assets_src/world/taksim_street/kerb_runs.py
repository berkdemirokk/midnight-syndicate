"""Where the Taksim road GLB has its low concrete kerb wall (structure_* meshes, M_Concrete_Wall), per side, as runs of
track offset: game/world/istanbul_taksim/taksim_kerb_runs.json. taksim_street.gd hides the wall meshes (their colliders
stay) and stands cast-iron bollards with a chain along these runs.
py -3.10 assets_src/world/taksim_street/kerb_runs.py
"""
import json
import math
import os
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
GLB = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_road.glb")
CL = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_centerline.json")
OUT = os.path.join(REPO, "game", "world", "istanbul_taksim", "taksim_kerb_runs.json")
BUCKET = 2.0


def main():
    f = open(GLB, "rb").read()
    n = struct.unpack("<I", f[12:16])[0]
    j = json.loads(f[20:20 + n])
    bin_off = 20 + n + 8
    samples = json.load(open(CL))["samples"]
    grid = {}
    for k, s in enumerate(samples):
        grid.setdefault((int(s["pos"][0] // 20), int(s["pos"][2] // 20)), []).append(k)
    hit = {-1: set(), 1: set()}
    lats = []
    for nd in j["nodes"]:
        if not nd.get("name", "").startswith("structure_") or "mesh" not in nd:
            continue
        t = nd.get("translation", [0, 0, 0])
        for p in j["meshes"][nd["mesh"]]["primitives"]:
            a = j["accessors"][p["attributes"]["POSITION"]]
            bv = j["bufferViews"][a["bufferView"]]
            o = bin_off + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
            st = bv.get("byteStride", 12)
            for i in range(a["count"]):
                x, y, z = struct.unpack("<fff", f[o + i * st:o + i * st + 12])
                x, z = x + t[0], z + t[2]
                gx, gz = int(x // 20), int(z // 20)
                cand = [k for dx in (-1, 0, 1) for dz in (-1, 0, 1) for k in grid.get((gx + dx, gz + dz), [])]
                if not cand:
                    continue
                k = min(cand, key=lambda q: (samples[q]["pos"][0] - x) ** 2 + (samples[q]["pos"][2] - z) ** 2)
                s = samples[k]
                lat = (x - s["pos"][0]) * s["right"][0] + (z - s["pos"][2]) * s["right"][2]
                if 4.5 < abs(lat) < 7.5:
                    along = s["offset_m"] + (x - s["pos"][0]) * s["tangent"][0] + (z - s["pos"][2]) * s["tangent"][2]
                    hit[1 if lat > 0 else -1].add(int(along // BUCKET))
                    lats.append(abs(lat))
    runs = []
    for side, b in hit.items():
        b = sorted(b)
        start = prev = None
        for k in b:
            if start is None:
                start = prev = k
            elif k <= prev + 2:  # bridge a one-bucket hole
                prev = k
            else:
                runs.append([side, start * BUCKET, (prev + 1) * BUCKET])
                start = prev = k
        if start is not None:
            runs.append([side, start * BUCKET, (prev + 1) * BUCKET])
    runs = [r for r in runs if r[2] - r[1] >= 4.0]
    lats.sort()
    out = {"generator": "assets_src/world/taksim_street/kerb_runs.py", "wall_lat_median_m": round(lats[len(lats) // 2], 2),
           "runs": runs}
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(out, fh, indent=1)
    print("[kerb] %d runs, %.0f m, wall lat median %.2f" % (len(runs), sum(r[2] - r[1] for r in runs), out["wall_lat_median_m"]))


if __name__ == "__main__":
    main()
