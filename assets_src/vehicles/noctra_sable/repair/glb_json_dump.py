"""Dump the JSON chunk of a GLB: nodes, meshes, materials, scenes, accessor summary.

Usage: py -3.10 glb_json_dump.py <file.glb>
"""
import json
import struct
import sys


def read_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, version, length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67, "not a GLB"
    off = 12
    chunks = []
    while off < length:
        clen, ctype = struct.unpack_from("<II", data, off)
        off += 8
        chunks.append((ctype, data[off:off + clen]))
        off += clen
    js = next(c for t, c in chunks if t == 0x4E4F534A)
    bin_ = next((c for t, c in chunks if t == 0x004E4942), b"")
    return json.loads(js.decode("utf-8")), bin_, len(data)


def main(path):
    j, bin_, total = read_glb(path)
    print(f"file: {path}  ({total} bytes, BIN {len(bin_)})")
    print(f"generator: {j.get('asset')}")
    print(f"scenes: {j.get('scenes')}")
    print(f"scene: {j.get('scene')}")
    print("\nNODES:")
    for i, n in enumerate(j.get("nodes", [])):
        keys = {k: v for k, v in n.items() if k not in ("name",)}
        print(f"  [{i}] {n.get('name')!r} {keys}")
    print("\nMESHES:")
    for i, m in enumerate(j.get("meshes", [])):
        prims = m.get("primitives", [])
        print(f"  [{i}] {m.get('name')!r} primitives={len(prims)}")
        for p in prims:
            attrs = p.get("attributes", {})
            idx = p.get("indices")
            cnt = j["accessors"][idx]["count"] if idx is not None else j["accessors"][list(attrs.values())[0]]["count"]
            print(f"      mat={p.get('material')} tris={cnt // 3} attrs={sorted(attrs)} mode={p.get('mode', 4)}")
    print("\nMATERIALS:")
    for i, m in enumerate(j.get("materials", [])):
        pbr = m.get("pbrMetallicRoughness", {})
        print(f"  [{i}] {m.get('name')!r} alpha={m.get('alphaMode')} doubleSided={m.get('doubleSided')} "
              f"baseColor={pbr.get('baseColorFactor')} tex={pbr.get('baseColorTexture')} "
              f"ext={sorted(m.get('extensions', {}))}")
    print("\nIMAGES:")
    for i, im in enumerate(j.get("images", [])):
        print(f"  [{i}] {im.get('name')!r} {im.get('mimeType')} bufferView={im.get('bufferView')}")
    print(f"\nextensionsUsed: {j.get('extensionsUsed')}")
    print(f"extensionsRequired: {j.get('extensionsRequired')}")
    print(f"accessors: {len(j.get('accessors', []))} bufferViews: {len(j.get('bufferViews', []))}")


if __name__ == "__main__":
    main(sys.argv[1])
