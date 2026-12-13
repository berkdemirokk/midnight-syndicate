"""Shape Lumessa's belt after simplification so all four LODs share one profile.
Run once on fresh make_lod3 output via the kestrel_vanta post steps. Coordinates
are glTF metres, +Y up and +Z forward. Keep the existing smoothed paint normals.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def shoulder(x, y, z):
    # Sweep upwards over the rear wheel, feather out before the lamps, glass
    # and mirrors. The broad lower return rolls into the side intake.
    rear = smooth(0.1, -1.15, z)
    height = 0.744 + 0.11 * rear + 0.05 * smooth(0.45, 1.25, z)
    flank = smooth(0.805, 0.855, abs(x)) * smooth(0.98, 0.94, abs(x))
    ends = smooth(-1.85, -1.35, z) * smooth(1.35, 0.85, z)
    band = smooth(0.15, 0.0, abs(y - height)) * smooth(0.69, 0.755, y)
    return np.sign(x) * flank * ends * band * (0.005 + 0.004 * rear)


def refine(path):
    data = bytearray(path.read_bytes())
    size = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20:20 + size])

    def vectors(index):
        acc = gltf["accessors"][index]
        view = gltf["bufferViews"][acc["bufferView"]]
        assert acc["type"] == "VEC3" and acc["componentType"] == 5126
        assert view.get("byteStride", 12) == 12
        start = 28 + size + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        return np.frombuffer(data, "<f4", 3 * acc["count"], start).reshape(-1, 3)

    seen = set()
    for node in gltf["nodes"]:
        if node["name"] not in ("body", "trim", "glass", "interior", "underbody"):
            continue
        # The shipped parts have a common origin. Never warp a transformed part in local space.
        assert not {"matrix", "translation", "rotation", "scale"}.intersection(node)
        for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
            attrs = primitive["attributes"]
            assert attrs["POSITION"] not in seen
            seen.add(attrs["POSITION"])
            pos, norm = vectors(attrs["POSITION"]), vectors(attrs["NORMAL"])
            delta = shoulder(*pos.T.astype(float))
            mask = delta != 0
            if not mask.any():
                continue
            p = pos[mask].astype(float)
            # Inverse-transpose of the Jacobian for (x + displacement, y, z).
            grad = np.column_stack([(shoulder(*(p + d).T) - shoulder(*(p - d).T)) / 0.0002
                                    for d in np.eye(3) * 0.0001])
            n = norm[mask].astype(float)
            n -= grad * (n[:, 0] / (1 + grad[:, 0]))[:, None]
            norm[mask] = n / np.linalg.norm(n, axis=1)[:, None]
            bounds = (pos[:, 0].min(), pos[:, 0].max())
            pos[mask, 0] += delta[mask]
            assert bounds == (pos[:, 0].min(), pos[:, 0].max()), node["name"]
    path.write_bytes(data)


if __name__ == "__main__":
    folder = Path(sys.argv[sys.argv.index("--") + 1])
    for lod in range(4):
        refine(folder / f"kestrel_vanta_lod{lod}.glb")
