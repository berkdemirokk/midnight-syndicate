"""Neutralise ICC profiles inside the JPEG images embedded in .glb files.

Godot 4.7.2's libjpeg-turbo loader refuses some JPEGs that carry an APP2 ICC_PROFILE segment
(seen on Poly Haven props exported by Blender: "Couldn't load image index N with its given
mimetype: image/jpeg"), so the texture is dropped on import. The fix renames the APP2 marker to
COM (a comment) in place: same length, so no bufferView offset changes and pixels stay
bit-identical. Godot does not colour-manage textures, so the profile had no visible effect.

    py -3.10 tools/glb_strip_icc.py [--check] file.glb [...]
--check lists files that still carry an ICC segment and exits 1 if any do.
"""
import json
import struct
import sys


def icc_segments(data):
    """Offsets of APP2 ICC_PROFILE markers in one JPEG byte string (header part only)."""
    out, k = [], 2
    while k + 4 <= len(data) and data[k] == 0xFF:
        tag = data[k + 1]
        if tag == 0xDA:  # start of scan: header is over
            break
        length = struct.unpack(">H", data[k + 2:k + 4])[0]
        if tag == 0xE2 and data[k + 4:k + 15] == b"ICC_PROFILE":
            out.append(k)
        k += 2 + length
    return out


def process(path, check):
    buf = bytearray(open(path, "rb").read())
    if buf[:4] != b"glTF":
        return 0
    jlen = struct.unpack("<I", buf[12:16])[0]
    gltf = json.loads(bytes(buf[20:20 + jlen]))
    bin0 = 20 + jlen + 8
    hits = 0
    for img in gltf.get("images", []):
        if img.get("mimeType") != "image/jpeg" or "bufferView" not in img:
            continue
        view = gltf["bufferViews"][img["bufferView"]]
        start = bin0 + view.get("byteOffset", 0)
        for off in icc_segments(bytes(buf[start:start + view["byteLength"]])):
            buf[start + off + 1] = 0xFE  # APP2 -> COM
            hits += 1
    if hits and not check:
        open(path, "wb").write(buf)
    return hits


def main(argv):
    check = "--check" in argv
    files = [a for a in argv if a != "--check"]
    dirty = 0
    for f in files:
        n = process(f, check)
        if n:
            dirty += 1
            print("%s: %d ICC segment(s) %s" % (f, n, "found" if check else "neutralised"))
    return 1 if (check and dirty) else 0


if __name__ == "__main__":
    # self-check: a minimal JPEG header with one ICC segment is found once
    _t = b"\xff\xd8\xff\xe2\x00\x10ICC_PROFILE\x00\x01\xff\xda\x00\x02"
    assert icc_segments(_t) == [2], icc_segments(_t)
    sys.exit(main(sys.argv[1:]))
