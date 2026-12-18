"""Blender 5.3 --background --factory-startup --python build_windmere.py
Run after atelier_five.py (input d485bd772). Only Windmere LOD0 has brakes.
"""
from pathlib import Path
import math
import sys
import bmesh
import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "redesign_firestorm")]
from hero_defects import ROOT, Glb
from wheels import lathe


def free_lamp_budget(g):
    # Dissolve near-planar interior edges of the solid emissive lens, locking its outline.
    prim = g.prim("lights_front", "M_LightFront")
    attrs, faces = g.read(prim)
    assert (attrs["COLOR_0"] == attrs["COLOR_0"][0]).all()
    mesh = bpy.data.meshes.new("WindmereLens")
    mesh.from_pydata(attrs["POSITION"].tolist(), [], faces.tolist())
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bpy.data.meshes.remove(mesh)
    key = bm.verts.layers.int.new("original")
    for v in bm.verts:
        v[key] = v.index

    def outline():
        return {tuple(sorted(v[key] for v in e.verts)) for e in bm.edges if e.is_boundary}

    boundary = outline()
    bm.normal_update()
    n = attrs["NORMAL"][faces]
    smooth = np.linalg.norm(n - np.roll(n, 1, axis=1), axis=2).max(1) < .04
    interior = [e for e in bm.edges if e.is_manifold and all(smooth[f.index] for f in e.link_faces)]
    bmesh.ops.dissolve_limit(bm, angle_limit=np.radians(.5), verts=[v for v in bm.verts if not v.is_boundary],
                             edges=interior, use_dissolve_boundaries=False)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    assert boundary == outline()
    indices = np.array([[v[key] for v in f.verts] for f in bm.faces])
    bm.free()
    g.write(prim, attrs, indices)
    return len(faces) - len(indices)


def brake(radius):
    # Kagero's swept caliper, with the Lumessa taper and a shallow bevel to clear these spokes.
    bm = bmesh.new()
    rows = []
    for deg in (24, 39, 54, 69):
        a = math.radians(deg)
        end = deg in (24, 69)
        lo, hi = (.139, .189) if end else (.126, .200)
        profile = [(.014, lo), (.014, hi), (.034, hi), (.041, hi - .007), (.041, lo + .007), (.034, lo)]
        rows.append([bm.verts.new((x, r * math.cos(a), r * math.sin(a))) for x, r in profile])
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            bm.faces.new((a[i - 1], a[i], b[i], b[i - 1]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    for f in bm.faces:
        f.material_index = 1
    lathe(bm, [(.042, 0), (.010, .085), (.010, radius), (-.014, radius), (-.014, 0)], 24, 0)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.normal_update()
    corners = []
    for tri in bm.calc_loop_triangles():
        for loop in tri:
            f = loop.face
            x, y, z = loop.vert.co
            nx, ny, nz = f.normal
            if f.material_index:
                rgb = (.62, .018, .012)
            elif nx > .99:
                k = .30 if y * y + z * z > .01 else .14
                rgb = (k, k, k * 1.06)
            else:
                rgb = (.062, .066, .075)
            corners.append((x, z, -y, nx, nz, -ny, *rgb, 1))
    bm.free()
    verts, inv = np.unique(np.array(corners, np.float32), axis=0, return_inverse=True)
    return verts, inv.reshape(-1, 3)


def finish(g):
    extras = g.g["asset"]["extras"]
    if extras.get("windmere_brakes"):
        return
    first = g.prim("brake_FL", "M_BrakeDisc")
    attrs, original = g.read(first)
    assert extras.get("street_atelier") and len(original) == 16
    verts, faces = brake(np.linalg.norm(attrs["POSITION"][:, 1:], axis=1).max())
    saved = free_lamp_budget(g)
    # The four flat source discs share one index buffer. Mirrored corners need reversed winding.
    accessors = g.g["accessors"]
    right_indices = len(accessors)
    accessors.append(dict(accessors[first["indices"]], bufferView=g.blob(b"", 34963)))
    for corner in ("FL", "FR", "RL", "RR"):
        prim = g.prim("brake_" + corner, "M_BrakeDisc")
        xyz, normals = verts[:, :3].copy(), verts[:, 3:6].copy()
        right = corner.endswith("R")
        if right:
            prim["indices"] = right_indices
            xyz[:, 0] *= -1
            normals[:, 0] *= -1
        g.write(prim, {"POSITION": xyz, "NORMAL": normals, "COLOR_0": np.rint(verts[:, 6:] * 65535).astype(np.uint16)},
                faces[:, ::-1] if right else faces)
    # test_car_licensed counts the batched mesh, excluding the collision hull and MultiMesh tyres.
    drawn = sum(accessors[p["indices"]]["count"] // 3 for m in g.g["meshes"] if m["name"] != "col_body"
                for p in m["primitives"] if g.g["materials"][p["material"]]["name"] != "M_Tire")
    assert drawn <= 90000, drawn
    print("Windmere brakes per corner", len(faces), "lamp triangles saved", saved, "drawn", drawn)
    extras["windmere_brakes"] = 1
    g.save()


if __name__ == "__main__":
    finish(Glb(Path(ROOT) / "noctra_azure" / "noctra_azure_lod0.glb"))
