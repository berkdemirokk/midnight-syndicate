"""Gives the far LODs (lod1, lod2) of a car the shading normals of its LOD0, in place.

Collapse decimation keeps the normals of the vertices it happens to leave, and on a flat-shaded or relaxed LOD0 surface
that gives speckled creases and smears (a silver rival at 5 m looks like crumpled foil). This reads the GLB binary,
and rewrites only the NORMAL accessor data of lod1 and lod2: no other byte of the file changes (same size, same hash
except for those bytes).

For each triangle corner of the far LOD, a point moved 15 % toward the triangle's centre is looked up on the LOD0
surface (same node, or the node group: trim also reads underbody and exhaust), only LOD0 faces whose direction is
within 60 degrees of the far triangle count, and the LOD0 corner normals are interpolated there. Per vertex, the
samples of the triangles that use it are averaged (samples more than 45 degrees from the dominant one are dropped, so
a vertex shared across a crease keeps one side). If LOD0 has no surface within 8 cm, the old normal stays.

Run:  blender.exe -b --factory-startup -P assets_src/pipeline/fix_lod_normals.py -- <car_dir_or_glb_root> [--cars=a,b] [--lods=1,2] [--report] [--dry]
  --report: print how far the old normals are from LOD0 and from the new ones, write nothing.
"""
import glob
import json
import math
import os
import struct
import sys

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

NODE_GROUP = {"trim": ("trim", "underbody", "exhaust", "wing"), "wing": ("wing", "trim")}
SKIP_NODES = ("col_body",)
INSET = 0.15
FACE_COS = math.cos(math.radians(60.0))
RADII = (0.02, 0.05, 0.08)
CLUSTER_COS = math.cos(math.radians(45.0))


def read_glb(path):
    raw = open(path, "rb").read()
    jlen = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + jlen])
    boff = 20 + jlen + 8
    return j, bytearray(raw), boff


def accessor(j, raw, boff, idx):
    a = j["accessors"][idx]
    bv = j["bufferViews"][a["bufferView"]]
    off = boff + bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    ctype = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    arr = np.frombuffer(raw, dtype=ctype, count=a["count"] * n, offset=off)
    return arr.reshape(a["count"], n) if n > 1 else arr, off


def node_matrix(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
    t = np.array(n.get("translation", [0, 0, 0]), dtype=np.float64)
    q = n.get("rotation", [0, 0, 0, 1])
    s = np.array(n.get("scale", [1, 1, 1]), dtype=np.float64)
    x, y, z, w = q
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


def node_prims(j, raw, boff):
    """name -> [(world positions, world normals, triangles (n,3), normal accessor byte offset, normal array view)]"""
    out = {}
    for n in j["nodes"]:
        if "mesh" not in n:
            continue
        m = node_matrix(n)
        lin = np.linalg.inv(m[:3, :3]).T
        for p in j["meshes"][n["mesh"]]["primitives"]:
            at = p["attributes"]
            pos, _ = accessor(j, raw, boff, at["POSITION"])
            nor, noff = accessor(j, raw, boff, at["NORMAL"])
            idx, _ = accessor(j, raw, boff, p["indices"])
            wp = pos.astype(np.float64) @ m[:3, :3].T + m[:3, 3]
            wn = nor.astype(np.float64) @ lin.T
            wn /= np.maximum(np.linalg.norm(wn, axis=1, keepdims=True), 1e-12)
            out.setdefault(n["name"], []).append((wp, wn, idx.astype(np.int64).reshape(-1, 3), noff, nor, lin))
    return out


class Lod0Group:
    def __init__(self, prims):
        verts, norms, tris, base = [], [], [], 0
        for wp, wn, tr, _o, _n, _l in prims:
            verts.append(wp)
            norms.append(wn)
            tris.append(tr + base)
            base += len(wp)
        self.v = np.concatenate(verts)
        self.n = np.concatenate(norms)
        self.t = np.concatenate(tris)
        self.bvh = BVHTree.FromPolygons([Vector(x) for x in self.v.tolist()], [tuple(x) for x in self.t.tolist()])

    def sample(self, point, face_n):
        for r in RADII:
            best = None
            for loc, nrm, fi, dist in self.bvh.find_nearest_range(Vector(point), r):
                if nrm.dot(Vector(face_n)) < FACE_COS:
                    continue
                if best is None or dist < best[3]:
                    best = (loc, nrm, fi, dist)
            if best is not None:
                loc, _nrm, fi, dist = best
                a, b, c = self.t[fi]
                pa, pb, pc = self.v[a], self.v[b], self.v[c]
                v0, v1, v2 = pb - pa, pc - pa, np.array(loc) - pa
                d00, d01, d11 = v0 @ v0, v0 @ v1, v1 @ v1
                d20, d21 = v2 @ v0, v2 @ v1
                den = d00 * d11 - d01 * d01
                if abs(den) < 1e-18:
                    return self.n[a]
                bv = (d11 * d20 - d01 * d21) / den
                bw = (d00 * d21 - d01 * d20) / den
                bu = 1.0 - bv - bw
                w = np.clip(np.array([bu, bv, bw]), 0.0, None)
                w /= max(w.sum(), 1e-12)
                nn = w[0] * self.n[a] + w[1] * self.n[b] + w[2] * self.n[c]
                ln = np.linalg.norm(nn)
                return nn / ln if ln > 1e-9 else self.n[a]
        return None


def patch_lod(path, lod0_prims, report, dry):
    j, raw, boff = read_glb(path)
    prims = node_prims(j, raw, boff)
    groups = {}
    stats = []
    for name, plist in prims.items():
        if name in SKIP_NODES:
            continue
        names = [g for g in NODE_GROUP.get(name, (name,)) if g in lod0_prims]
        if not names:
            continue
        key = tuple(names)
        if key not in groups:
            groups[key] = Lod0Group([p for g in names for p in lod0_prims[g]])
        grp = groups[key]
        for wp, wn, tr, noff, nview, lin in plist:
            acc = [[] for _ in range(len(wp))]
            for t in tr:
                a, b, c = wp[t[0]], wp[t[1]], wp[t[2]]
                fn = np.cross(b - a, c - a)
                ln = np.linalg.norm(fn)
                if ln < 1e-14:
                    continue
                fn /= ln
                cen = (a + b + c) / 3.0
                for vi in t:
                    pt = wp[vi] + (cen - wp[vi]) * INSET
                    s = grp.sample(pt, fn)
                    if s is not None:
                        acc[vi].append((s, ln))
            new = wn.copy()
            hit = 0
            for vi, lst in enumerate(acc):
                if not lst:
                    continue
                dom = max(lst, key=lambda x: x[1])[0]
                keep = [s * w for s, w in lst if s @ dom >= CLUSTER_COS]
                m = np.sum(keep, axis=0)
                lm = np.linalg.norm(m)
                if lm > 1e-9:
                    new[vi] = m / lm
                    hit += 1
            before = np.degrees(np.arccos(np.clip(np.einsum("ij,ij->i", wn, new), -1, 1)))
            stats.append((name, len(wp), hit, float(before.mean()), float(np.percentile(before, 95)), float(before.max())))
            local = new @ np.linalg.inv(lin).T  # back to node space
            local /= np.maximum(np.linalg.norm(local, axis=1, keepdims=True), 1e-12)
            if not dry and not report:
                nview[:] = local.astype(np.float32)  # writes into raw: nview is a view of the bytearray
    if not dry and not report:
        open(path, "wb").write(raw)
    return stats


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = [a for a in args if not a.startswith("--")][0]
    cars = next((a[7:].split(",") for a in args if a.startswith("--cars=")), None)
    lods = [int(x) for x in next((a[7:].split(",") for a in args if a.startswith("--lods=")), ["1", "2"])]
    report, dry = "--report" in args, "--dry" in args
    for d in sorted(glob.glob(os.path.join(root, "*"))):
        car = os.path.basename(d)
        if cars and car not in cars:
            continue
        p0 = os.path.join(d, f"{car}_lod0.glb")
        if not os.path.exists(p0):
            continue
        j0, raw0, b0 = read_glb(p0)
        lod0 = node_prims(j0, raw0, b0)
        for lod in lods:
            p = os.path.join(d, f"{car}_lod{lod}.glb")
            if not os.path.exists(p):
                continue
            size = os.path.getsize(p)
            st = patch_lod(p, lod0, report, dry)
            assert os.path.getsize(p) == size
            tot = sum(s[1] for s in st) or 1
            hit = sum(s[2] for s in st)
            worst = max(st, key=lambda s: s[3] * s[1]) if st else None
            print(f"{car} lod{lod}: verts {tot} patched {hit} ({100 * hit / tot:.0f}%) | change mean/p95 deg of the biggest-change part {worst[0] if worst else '-'} "
                  f"{worst[3]:.1f}/{worst[4]:.1f}" if worst else f"{car} lod{lod}: nothing")
            if report:
                for s in st:
                    print(f"   {s[0]:12s} verts {s[1]:5d} hit {s[2]:5d} change mean {s[3]:5.1f} p95 {s[4]:5.1f} max {s[5]:5.1f}")


if __name__ == "__main__":
    main()
