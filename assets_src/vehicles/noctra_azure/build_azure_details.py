"""Fit mirrors and recessed pulls to the CC0 Azure. Run from the repository root.

Read unmodified meshes from the recorded revision so repeated builds never stack
parts. Preserve every node, original vertex, texture and surface assignment.
"""
import json
from pathlib import Path
import struct
import subprocess

import numpy as np

BASE = "ddbc6597b880341a8350db88e793f76ed5e9f788"
ROOT = Path("game/assets/vehicles/noctra_azure")


def loft(rings, sides, transform, colour):
    """Rounded rectangular sections along local Z, including both end caps."""
    angle = np.arange(sides) * (2 * np.pi / sides)
    circle = np.array([np.cos(angle), np.sin(angle)]).T
    circle = np.sign(circle) * np.abs(circle) ** 0.76
    points, faces = [], []
    for j, (depth, width, height) in enumerate(rings):
        points.extend(transform(x * width, y * height, depth) for x, y in circle)
        if j:
            for i in range(sides):
                a = (j - 1) * sides + i
                b = (j - 1) * sides + (i + 1) % sides
                faces.extend(((a, b, b + sides), (a, b + sides, a + sides)))
    last = (len(rings) - 1) * sides
    for i in range(1, sides - 1):
        faces.extend(((0, i + 1, i), (last, last + i, last + i + 1)))
    vertices = np.asarray(points)
    faces = np.asarray(faces)
    a, b, c = vertices[faces].transpose(1, 0, 2)
    normals = np.zeros_like(vertices)
    for idx in faces.T:
        np.add.at(normals, idx, np.cross(b - a, c - a))
    norms = np.linalg.norm(normals, axis=1)
    assert np.min(norms) > 1e-10
    normals /= norms[:, None]
    colors = np.tile([*colour, 65535], (len(points), 1))
    return vertices, normals, colors, faces


def details(level):
    dark = (490, 556, 670)
    paint = (65535, 65535, 65535)
    count = (16, 10, 6)[level]

    def pod(x, y, z):
        return (.95 + x, .837 + y + .09 * x, .555 + z + .19 * x)

    shell = [(-.044, .089, .041), (-.015, .095, .044), (.031, .083, .037), (.061, .048, .021)]
    if level == 2:
        shell.pop(1)
    yield "body", loft(shell, count, pod, paint)
    # The support starts inside the upper door skin, not on the window.
    def stem(x, y, z):
        return (.817 + .104 * z - .63 * x, .730 + .085 * z + .77 * x, .586 - .026 * z + y)

    yield "trim", loft([(0, .026, .05), (1, .018, .029)], 8 if not level else 5, stem, dark)
    yield "trim", loft([(-.056, .083, .036), (-.043, .09, .041)], count, pod, dark)
    if level < 2:
        yield "trim", loft([(-.059, .075, .029), (-.055, .077, .03)], count, pod, (12800, 16900, 20500))
        # Tapered handle follows the slope of the shoulder. Positive Z is the nose.
        def pull(x, y, z):
            return (.932 + x - .83 * y + .018 * z, .679 + y, -.381 + z)

        yield "trim", loft([(-.094, .013, .008), (-.071, .02, .019), (.068, .02, .019),
                            (.094, .013, .007)], 8, pull, dark)
        yield "body", loft([(-.078, .021, .004), (-.063, .024, .011), (.064, .024, .011),
                            (.08, .02, .004)], 8, pull, paint)


def glaze(doc, blocks):
    """Side-window normals from a quadratic fit to the outer pane, in metres."""
    attrs = next(m for m in doc["meshes"] if m["name"] == "glass")["primitives"][0]["attributes"]
    pos, norm = [doc["accessors"][attrs[k]] for k in ("POSITION", "NORMAL")]
    assert all(a["componentType"] == 5126 and a["type"] == "VEC3" and not a.get("byteOffset") for a in (pos, norm))
    x, y, z = np.frombuffer(blocks[pos["bufferView"]], "<f4").reshape(-1, 3).T
    n = np.frombuffer(blocks[norm["bufferView"]], "<f4").reshape(-1, 3).copy()
    u = y - .9
    # Preserve the hard edges, windshield, quarter lights and the glass return.
    surface = .758 - .671*u - .0165*z - .491*u*u - .046*z*z + .034*u*z
    side = (np.abs(np.abs(x) - surface) < .018) & (z > -.56) & (z < .75)
    side &= (np.abs(n[:, 0]) > .63) & (np.sign(x * n[:, 0]) * n[:, 1] > .22)
    fitted = np.stack([np.sign(x), .671 + .982*u - .034*z, .0165 + .092*z - .034*u], axis=1)
    fitted *= np.sign(x * n[:, 0])[:, None]
    n[side] = fitted[side] / np.linalg.norm(fitted[side], axis=1, keepdims=True)
    blocks[norm["bufferView"]] = n.tobytes()


def build(level):
    path = ROOT / f"noctra_azure_lod{level}.glb"
    raw = subprocess.check_output(["git", "show", f"{BASE}:{path.as_posix()}"])
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    blob = raw[28 + size:]
    views = doc["bufferViews"]
    blocks = [blob[v["byteOffset"]:v["byteOffset"] + v["byteLength"]] for v in views]
    glaze(doc, blocks)
    if level == 0:
        # A folded sliver at the right B-pillar left an open triangle on the
        # outside pane. Weld its 5 mm edge and reuse the face to close the gap.
        glass = next(m for m in doc["meshes"] if m["name"] == "glass")["primitives"][0]
        index = doc["accessors"][glass["indices"]]
        assert index["componentType"] == 5123 and not index.get("byteOffset")
        faces = np.frombuffer(blocks[index["bufferView"]], "<u2").reshape(-1, 3).copy()
        assert faces[2372].tolist() == [2244, 2203, 2247]
        faces[faces == 2247] = 2244
        faces[2372] = [2248, 2240, 2244]
        # Close the driver-side seam on both panes, preserving opposite winding.
        assert faces[2070].tolist() == [1899, 1877, 1886]
        patch = [[1876, 1899, 1865], [1865, 1899, 1848],
                 [2299, 2325, 2302], [2299, 2334, 2325]]
        faces = np.vstack((faces, np.array(patch, dtype="<u2")))
        index["count"] = faces.size
        blocks[index["bufferView"]] = faces.tobytes()
    for name in ("body", "trim"):
        primitive = next(m for m in doc["meshes"] if m["name"] == name)["primitives"][0]
        attrs = primitive["attributes"]
        refs = [doc["accessors"][i] for i in (attrs["POSITION"], attrs["NORMAL"], attrs["COLOR_0"], primitive["indices"])]
        assert [a["componentType"] for a in refs] == [5126, 5126, 5123, 5123]
        assert all(not a.get("byteOffset") and "byteStride" not in views[a["bufferView"]] for a in refs)
        for kind, (v, n, col, triangles) in details(level):
            if kind != name:
                continue
            for side in (-1, 1):
                flip = [side, 1, 1]
                positions = v * flip
                indices = (triangles if side == 1 else triangles[:, ::-1]) + refs[0]["count"]
                assert indices.max() < 65536
                for a, data, fmt in zip(refs, (positions, n * flip, col, indices.ravel()), ("<f4", "<f4", "<u2", "<u2")):
                    blocks[a["bufferView"]] += data.astype(fmt).tobytes()
                    a["count"] += len(data)
                    if "min" in a:
                        a["min"] = np.minimum(a["min"], data.min(axis=0)).tolist()
                        a["max"] = np.maximum(a["max"], data.max(axis=0)).tolist()
    contents = bytearray()
    for view, block in zip(views, blocks):
        view.update(byteOffset=len(contents), byteLength=len(block))
        contents.extend(block)
        contents.extend(bytes(-len(contents) % 4))
    doc["buffers"][0]["byteLength"] = len(contents)
    meta = json.dumps(doc, separators=(",", ":")).encode()
    meta += b" " * (-len(meta) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(meta) + len(contents), len(meta), b"JSON")
    path.write_bytes(header + meta + struct.pack("<I4s", len(contents), b"BIN\0") + contents)


if __name__ == "__main__":
    for lod in range(3):
        build(lod)
