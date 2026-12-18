"""Gives the far wheels (lod2) a bright rim instead of a black disc, with no extra draw call.

In every lod2 the wheel node holds one primitive, M_Tire, that carries the rim faces too (the decimation merged them);
the tyre material is a near-black rubber picture, so a wheel read as a black disc from 32 m on. This rewrites each lod2
wheel primitive: faces whose centre lies inside the LOD0 tyre's inner radius are rim faces. Rim and tyre faces get
their own vertex copies (so a colour does not bleed over the tyre edge), the rim vertices take the nearest LOD0 M_Rim
shade (spokes against gaps, the baked occlusion) times the car's rim colour (CarBrands.MODEL_RIM, else silver), the
tyre vertices a dark rubber grey. The primitive's material is renamed M_TireFar: CarMaterials gives that name one shared
material that reads the vertex colour (the tyre routing of CarWheelBatch is unchanged: it is still one tyre draw).
Triangle count and draws do not change. The new vertex data is appended to the BIN chunk (the old data stays as dead
bytes: a few KB per car). Idempotent: a file whose wheels already use M_TireFar is skipped.

Run:  blender.exe -b --factory-startup -P assets_src/pipeline/fix_lod2_rims.py -- game/assets/vehicles [--cars=a,b] [--dry]
"""
import glob
import json
import os
import re
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from fix_lod_normals import accessor, read_glb  # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
WHEELS = ("wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR")
TYRE_LINEAR = 0.012  # rubber: darker than any rim, lighter than the black it was
TYRE_LINEAR_LIGHT = 0.04  # the Kagero's tyres wear a lighter tint in the game (CarMaterials.TIRE_ALBEDO_KAGERO)
LIGHT_TYRE_CARS = ("noctra_sable", "kestrel_vanta")
RIM_MARGIN_M = 0.004
SILVER = (0.753, 0.753, 0.753)  # CarMaterials.DEFAULT_RIM, sRGB


def srgb_to_linear(c):
    c = np.asarray(c, dtype=np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def model_rims():
    txt = open(os.path.join(ROOT, "game", "vehicles", "car_brands.gd"), encoding="utf-8").read()
    block = txt[txt.index("const MODEL_RIM"):]
    block = block[:block.index("\n}")]
    return {m.group(1): tuple(float(x) for x in m.group(2).split(",")) for m in re.finditer(r'"([a-z_]+)": Color\(([^)]*)\)', block)}


def wheel_prims(j, raw, boff, name):
    out = []
    for n in j["nodes"]:
        if n.get("name") == name and "mesh" in n:
            for p in j["meshes"][n["mesh"]]["primitives"]:
                out.append((n, p))
    return out


def load_prim(j, raw, boff, p):
    at = p["attributes"]
    pos = accessor(j, raw, boff, at["POSITION"])[0].astype(np.float64)
    nor = accessor(j, raw, boff, at["NORMAL"])[0].astype(np.float32)
    col = accessor(j, raw, boff, at["COLOR_0"])[0] if "COLOR_0" in at else None
    idx = accessor(j, raw, boff, p["indices"])[0].astype(np.int64).reshape(-1, 3)
    return pos, nor, col, idx


def lod0_rim_info(path, wheel):
    """tyre inner radius, rim vertex positions and shades (in the wheel's own frame) of one wheel in LOD0"""
    j, raw, boff = read_glb(path)
    rim_p, rim_c, tyre_r = [], [], 1e9
    for _n, p in wheel_prims(j, raw, boff, wheel):
        pos, _nor, col, _idx = load_prim(j, raw, boff, p)
        mat = j["materials"][p["material"]]["name"]
        r = np.hypot(pos[:, 1], pos[:, 2])
        if mat == "M_Rim":
            rim_p.append(pos)
            rim_c.append(col[:, :3].astype(np.float64) / 65535.0 if col is not None and col.dtype == np.uint16 else np.ones((len(pos), 3)))
        elif mat == "M_Tire":
            tyre_r = min(tyre_r, float(r.min()))
    if not rim_p:
        return None
    return tyre_r, np.concatenate(rim_p), np.concatenate(rim_c)


def process(car, d, rims, dry):
    p0 = os.path.join(d, f"{car}_lod0.glb")
    p2 = os.path.join(d, f"{car}_lod2.glb")
    if not (os.path.exists(p0) and os.path.exists(p2)):
        return "no lod0/lod2"
    infos = {wn: lod0_rim_info(p0, wn) for wn in WHEELS}
    if any(v is None for v in infos.values()):
        return "no LOD0 rim"
    j, raw, boff = read_glb(p2)
    if any(m.get("name") == "M_TireFar" for m in j["materials"]):
        return "already done"
    rim_srgb = rims.get(car, SILVER)
    rim_lin = srgb_to_linear(rim_srgb)
    tyre_lin = TYRE_LINEAR_LIGHT if car in LIGHT_TYRE_CARS else TYRE_LINEAR
    tire_mat = next((i for i, m in enumerate(j["materials"]) if m["name"] == "M_Tire"), None)
    if tire_mat is None:
        return "no M_Tire in lod2"
    binary = bytearray(raw[boff:boff + j["buffers"][0]["byteLength"]])
    new_views, new_accs, done, rimfaces = [], [], 0, 0
    # LOD2 wheels of one car can differ in their local frame (mirrored sides): use each wheel's own centre line (X axis)
    for wn in WHEELS:
        tyre_r, rim_p, rim_c = infos[wn]
        for _n, p in wheel_prims(j, raw, boff, wn):
            if p.get("material") != tire_mat:
                continue
            pos, nor, col, idx = load_prim(j, raw, boff, p)
            cen = pos[idx].mean(axis=1)
            rad = np.hypot(cen[:, 1], cen[:, 2])
            is_rim = rad < tyre_r + RIM_MARGIN_M
            if not is_rim.any():
                continue
            rimfaces += int(is_rim.sum())
            # vertex copies per (vertex, class)
            remap, vp, vn, vc = {}, [], [], []
            new_idx = np.zeros_like(idx)
            for t in range(len(idx)):
                for k in range(3):
                    key = (int(idx[t, k]), bool(is_rim[t]))
                    if key not in remap:
                        remap[key] = len(vp)
                        v = pos[key[0]]
                        vp.append(v)
                        vn.append(nor[key[0]])
                        if key[1]:
                            dd = np.sum((rim_p - v) ** 2, axis=1)
                            shade = rim_c[int(np.argmin(dd))]
                            vc.append(np.clip(shade * rim_lin, 0, 1))
                        else:
                            vc.append(np.full(3, tyre_lin))
                    new_idx[t, k] = remap[key]
            vp = np.array(vp, dtype=np.float32)
            vn = np.array(vn, dtype=np.float32)
            vc = np.array(vc)
            vc16 = np.concatenate([np.round(vc * 65535.0), np.full((len(vc), 1), 65535.0)], axis=1).astype(np.uint16)
            ix = new_idx.reshape(-1).astype(np.uint16 if len(vp) < 65535 else np.uint32)
            at = p["attributes"]
            for name, arr, ctype, typ, tgt, norm in (("POSITION", vp, 5126, "VEC3", 34962, False), ("NORMAL", vn, 5126, "VEC3", 34962, False),
                                                      ("COLOR_0", vc16, 5123, "VEC4", 34962, True), ("indices", ix, 5123 if ix.dtype == np.uint16 else 5125, "SCALAR", 34963, False)):
                while len(binary) % 4:
                    binary.append(0)
                bv = {"buffer": 0, "byteLength": arr.nbytes, "byteOffset": len(binary), "target": tgt}
                binary.extend(arr.tobytes())
                j["bufferViews"].append(bv)
                acc = {"bufferView": len(j["bufferViews"]) - 1, "componentType": ctype, "count": int(len(arr) if name != "indices" else ix.size), "type": typ}
                if norm:
                    acc["normalized"] = True
                if name == "POSITION":
                    acc["min"] = vp.min(axis=0).tolist()
                    acc["max"] = vp.max(axis=0).tolist()
                j["accessors"].append(acc)
                if name == "indices":
                    p["indices"] = len(j["accessors"]) - 1
                else:
                    at[name] = len(j["accessors"]) - 1
            done += 1
    if done == 0:
        return "no rim faces found"
    j["materials"][tire_mat]["name"] = "M_TireFar"
    while len(binary) % 4:
        binary.append(0)
    j["buffers"][0]["byteLength"] = len(binary)
    js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    js += b" " * (-len(js) % 4)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binary))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(binary), 0x004E4942) + bytes(binary)
    if not dry:
        open(p2, "wb").write(out)
    return f"{done} wheels, {rimfaces} rim faces, {len(raw)} -> {len(out)} bytes"


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = [a for a in args if not a.startswith("--")][0]
    cars = next((a[7:].split(",") for a in args if a.startswith("--cars=")), None)
    rims = model_rims()
    for d in sorted(glob.glob(os.path.join(root, "*"))):
        car = os.path.basename(d)
        if cars and car not in cars:
            continue
        print(car, process(car, d, rims, "--dry" in args))


if __name__ == "__main__":
    main()
