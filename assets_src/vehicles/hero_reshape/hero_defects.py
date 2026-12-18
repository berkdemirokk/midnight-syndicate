"""Defects an independent reviewer found on the shipped hero cars (2026-12-14). Last "post" step of the vehicle configs of
kestrel_revenant, bosfor_yildirim and kestrel_vanta; edits their GLBs in place with numpy, no Blender round trip, so every
part that is not named here keeps its bytes.

  kestrel_revenant (Vantaro)   the source model's horned emblem leaves the grille (trim) and the tail lamp surface, where it
                               glowed under the game's own badge; the tail lamps lay behind two layers of black glass, so a
                               light blade now lies on that glass (LOD0 to LOD2); the number plate gets the 4:1 shape of its
                               picture (it was 1.8:1 and squeezed the text)
  bosfor_yildirim (Aurelion)   the two loose slivers above the wing go; the black tail panel becomes a dark grey, darker
                               with depth; LOD1 gets the LOD0 number plate
  kestrel_vanta (Lumessa)      LOD1 gets the LOD0 number plate

Running it twice changes nothing more.   py -3.10 assets_src/vehicles/hero_reshape/hero_defects.py [car_id ...]
"""
import copy
import json
import os
import struct
import sys

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "game", "assets", "vehicles"))
TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
CODES = {np.dtype(v): k for k, v in TYPES.items()}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
WIDTH_NAME = {v: k for k, v in WIDTH.items()}


class Glb:
    def __init__(self, path):
        self.path = path
        raw = open(path, "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.g = json.loads(raw[20:20 + size])
        self.bin = raw[20 + size + 8:]
        self.blobs = [self.bin[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in self.g["bufferViews"]]
        self.before = raw

    def get(self, i):
        a = self.g["accessors"][i]
        t, n = np.dtype(TYPES[a["componentType"]]), WIDTH[a["type"]]
        return np.frombuffer(self.blobs[a["bufferView"]], t, a["count"] * n, a.get("byteOffset", 0)).reshape(-1, n).copy()

    def put(self, i, arr):
        a = self.g["accessors"][i]
        a["componentType"], a["count"], a["type"] = CODES[arr.dtype], len(arr), WIDTH_NAME[arr.shape[1]]
        a.pop("byteOffset", None)
        self.blobs[a["bufferView"]] = arr.tobytes()
        if "min" in a:
            a["min"], a["max"] = [float(x) for x in arr.min(0)], [float(x) for x in arr.max(0)]

    def node(self, name):
        return next((n for n in self.g["nodes"] if n.get("name") == name), None)

    def prim(self, node, mat):
        names = [m.get("name") for m in self.g["materials"]]
        n = self.node(node)
        return next((p for p in self.g["meshes"][n["mesh"]]["primitives"] if "material" in p and names[p["material"]] == mat), None) if n else None

    def read(self, prim):
        return {k: self.get(i) for k, i in prim["attributes"].items()}, self.get(prim["indices"]).reshape(-1, 3).astype(np.int64)

    def write(self, prim, attrs, tris):
        """Stores the arrays back; vertices no triangle uses are left out."""
        used, inv = np.unique(tris.reshape(-1), return_inverse=True)
        for k, i in prim["attributes"].items():
            self.put(i, attrs[k][used])
        idx = inv.reshape(-1, 1)
        self.put(prim["indices"], idx.astype(np.uint16 if len(used) < 65535 else np.uint32))

    def blob(self, data, target=None):
        self.blobs.append(data)
        self.g["bufferViews"].append({"buffer": 0, **({"target": target} if target else {})})
        return len(self.blobs) - 1

    def save(self):
        out = b""
        for v, data in zip(self.g["bufferViews"], self.blobs):
            out += b"\0" * (-len(out) % 4)
            v["byteOffset"], v["byteLength"] = len(out), len(data)
            out += data
        out += b"\0" * (-len(out) % 4)
        self.g["buffers"][0]["byteLength"] = len(out)
        js = json.dumps(self.g, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        raw = struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(out)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(out), b"BIN\0") + out
        if raw != self.before:
            open(self.path, "wb").write(raw)
        print("[defects] %s: %d -> %d bytes" % (os.path.basename(self.path), len(self.before), len(raw)))


def drop(glb, node, mat, test):
    """Removes the triangles for which test(corner positions [n,3,3], corner colours [n,3,4]) is true."""
    p = glb.prim(node, mat)
    if p is None:
        return 0
    at, tri = glb.read(p)
    gone = test(at["POSITION"][tri], at["COLOR_0"][tri] / 65535.0)
    if gone.any():
        glb.write(p, at, tri[~gone])
    return int(gone.sum())


def add(glb, prim, quads):
    """Appends quads (4 corners each, counter-clockwise from outside) in full vertex colour."""
    at, tri = glb.read(prim)
    q = np.asarray(quads, np.float32)
    nrm = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
    base = len(at["POSITION"])
    new = {"POSITION": q.reshape(-1, 3), "NORMAL": np.repeat(nrm, 4, 0).astype(np.float32), "COLOR_0": np.full((len(q) * 4, 4), 65535, np.uint16)}
    at = {k: np.concatenate([at[k], new[k]]) for k in at}
    f = base + np.arange(len(q))[:, None] * 4
    glb.write(prim, at, np.concatenate([tri, np.concatenate([f + [0, 1, 2], f + [0, 2, 3]])]))


def copy_plate(src, dst):
    """The number plate of one LOD, with its picture, into another LOD that has none."""
    if dst.node("plate_rear") is not None:
        return
    p = src.prim("plate_rear", "M_Plate")
    at, tri = src.read(p)
    mat = copy.deepcopy(src.g["materials"][p["material"]])
    tex = src.g["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
    img = src.g["images"][tex["source"]]
    g = dst.g
    g.setdefault("images", []).append({**img, "bufferView": dst.blob(src.blobs[img["bufferView"]])})
    g.setdefault("samplers", []).append(src.g["samplers"][tex["sampler"]])
    g.setdefault("textures", []).append({"sampler": len(g["samplers"]) - 1, "source": len(g["images"]) - 1})
    mat["pbrMetallicRoughness"]["baseColorTexture"]["index"] = len(g["textures"]) - 1
    g["materials"].append(mat)

    def accessor(arr, target, **extra):
        g["accessors"].append({"bufferView": dst.blob(arr.tobytes(), target), "componentType": CODES[arr.dtype], "count": len(arr), "type": WIDTH_NAME[arr.shape[1]], **extra})
        return len(g["accessors"]) - 1
    pos = at["POSITION"]
    attrs = {k: accessor(v, 34962, **({"min": [float(x) for x in pos.min(0)], "max": [float(x) for x in pos.max(0)]} if k == "POSITION" else {"normalized": True} if k == "COLOR_0" else {})) for k, v in at.items()}
    g["meshes"].append({"name": "plate_rear", "primitives": [{"attributes": attrs, "indices": accessor(tri.reshape(-1, 1).astype(np.uint16), 34963), "material": len(g["materials"]) - 1}]})
    g["nodes"].append({**{k: v for k, v in src.node("plate_rear").items() if k != "mesh"}, "mesh": len(g["meshes"]) - 1})
    g["scenes"][0]["nodes"].append(len(g["nodes"]) - 1)


# ---------------------------------------------------------------- Vantaro
PLATE = (0.20, 0.497, 0.597, -2.246, -2.236)  # half width, bottom, top, z at the bottom and at the top: 0.40 x 0.10 m
GLASS = [(0.515, 2.168), (0.60, 2.141), (0.70, 2.110), (0.80, 2.075), (0.885, 2.028)]  # |x|, -z of the tail glass, measured


def vantaro(lod, glb):
    print("  emblem triangles removed: rear %d, front %d" % (
        sum(drop(glb, "lights_rear", m, lambda v, c: (np.abs(v[:, :, 0]) < 0.06).all(1)) for m in ("M_LightRear", "M_Glass")),
        drop(glb, "trim", "M_Trim", lambda v, c: (np.abs(v[:, :, 0]) < 0.042).all(1) & (v[:, :, 1] > 0.315).all(1) & (v[:, :, 1] < 0.39).all(1)
             & (v[:, :, 2] > 2.32).all(1) & (c[:, :, 0] > 0.1).all(1) & (c[:, :, 1] < 0.03).all(1))))
    p = glb.prim("plate_rear", "M_Plate")
    if p is not None:
        w, y0, y1, z0, z1 = PLATE
        n = np.array([0.0, (z1 - z0), -(y1 - y0)]) / np.hypot(z1 - z0, y1 - y0)
        at = {"POSITION": np.array([[w, y1, z1], [w, y0, z0], [-w, y0, z0], [-w, y1, z1]], np.float32), "NORMAL": np.array([n] * 4, np.float32),
              "TEXCOORD_0": np.array([[0, 0], [0, 1], [1, 1], [1, 0]], np.float32), "COLOR_0": np.full((4, 4), 65535, np.uint16)}
        glb.write(p, {k: at[k] for k in p["attributes"]}, np.array([[0, 1, 2], [0, 2, 3]]))
    p = glb.prim("lights_rear", "M_LightRear")
    if p is None or len(glb.read(p)[1]) > 60:  # LOD3 has no lit material; or done before
        return
    low = lambda x: 0.712 + (x - 0.515) * 0.335   # lower edge of the glass, 12 mm inside it
    high = lambda x: 0.776 + (x - 0.515) * 0.262  # upper edge
    quads = []
    for sx in (1.0, -1.0):
        def quad(x0, z0, x1, z1, a0, a1, b0, b1):
            """a0..b0 height span at x0, a1..b1 at x1."""
            c = [(sx * x0, a0, z0), (sx * x0, b0, z0), (sx * x1, b1, z1), (sx * x1, a1, z1)]
            quads.append(c if sx > 0 else c[::-1])
        for (x0, d0), (x1, d1) in zip(GLASS, GLASS[1:]):
            z0, z1 = -d0 - 0.008, -d1 - 0.008
            quad(x0, z0, x1, z1, high(x0) - 0.015, high(x1) - 0.015, high(x0), high(x1))
            quad(x0, z0, x1, z1, low(x0), low(x1), low(x0) + 0.007, low(x1) + 0.007)
        x, d = GLASS[0]
        quad(x, -d - 0.008, x + 0.012, -d - 0.005, low(x), low(x + 0.012), high(x), high(x + 0.012))
    add(glb, p, quads)


# ---------------------------------------------------------------- Aurelion
def aurelion(lod, glb):
    test = lambda v, c: ((np.abs(np.abs(v[:, :, 0]) - 0.34) < 0.02).all(1) & (v[:, :, 1] > 1.078).all(1) & (v[:, :, 1] < 1.095).all(1)
                         & (v[:, :, 2] > -2.14).all(1) & (v[:, :, 2] < -1.97).all(1))
    print("  slivers removed:", sum(drop(glb, "trim", m, test) for m in ("M_Carbon", "M_Trim")))
    p = glb.prim("trim", "M_Trim")
    at, tri = glb.read(p)
    v, c = at["POSITION"], at["COLOR_0"]
    depth = np.clip((-v[:, 2] - 2.00) / 0.20, 0.0, 1.0)  # 0 deep inside, 1 on the outer face
    own = (v[:, 2] < -1.95) & (v[:, 1] > 0.15) & (v[:, 1] < 0.78) & (c[:, 0] < 0.05 * 65535)  # not the metal exhaust tips
    grey = (0.006 + 0.034 * depth)[own, None] * np.array([0.95, 1.0, 1.06]) * 65535
    c[own, :3] = np.maximum(c[own, :3], grey.astype(np.uint16))
    glb.write(p, at, tri)
    if lod == 1:
        copy_plate(Glb(glb.path.replace("_lod1", "_lod0")), glb)


def lumessa(lod, glb):
    if lod == 1:
        copy_plate(Glb(glb.path.replace("_lod1", "_lod0")), glb)


CARS = {"kestrel_revenant": vantaro, "bosfor_yildirim": aurelion, "kestrel_vanta": lumessa}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for car in args or CARS:
        for lod in range(4):
            path = os.path.join(ROOT, car, "%s_lod%d.glb" % (car, lod))
            if os.path.exists(path):
                glb = Glb(path)
                CARS[car](lod, glb)
                glb.save()
