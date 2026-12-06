"""Inspect a car GLB in Blender: topology, normals, seam splits, orientation.

Usage:
  blender.exe --background --factory-startup --python inspect_glb.py -- <in.glb> <out.json>

Reports per mesh object: verts/edges/polys/loops, materials, UV layers,
custom normals, boundary/non-manifold edges, coincident-seam edge pairs,
split-normal clusters (max angle between duplicate vertices at one position),
and face-orientation statistics (winding-inconsistent faces, inside-out islands).
"""
import json
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

EPS_POS = 1e-5


def angle_deg(a, b):
    la, lb = a.length, b.length
    if la < 1e-9 or lb < 1e-9:
        return 0.0
    d = max(-1.0, min(1.0, a.dot(b) / (la * lb)))
    return math.degrees(math.acos(d))


def mesh_report(obj, me):
    rep = {
        "object": obj.name,
        "verts": len(me.vertices),
        "edges": len(me.edges),
        "polys": len(me.polygons),
        "loops": len(me.loops),
        "materials": [s.material.name if s.material else None for s in obj.material_slots],
        "uv_layers": [u.name for u in me.uv_layers],
        "color_attrs": [a.name for a in me.color_attributes],
        "has_custom_normals": bool(me.has_custom_normals),
        "parent": obj.parent.name if obj.parent else None,
        "matrix_world_translation": [round(v, 6) for v in obj.matrix_world.translation],
    }
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.edges.ensure_lookup_table()
    boundary = [e for e in bm.edges if len(e.link_faces) == 1]
    nonmanifold = [e for e in bm.edges if len(e.link_faces) > 2]
    loose = [e for e in bm.edges if len(e.link_faces) == 0]
    rep["boundary_edges"] = len(boundary)
    rep["nonmanifold_edges"] = len(nonmanifold)
    rep["wire_edges"] = len(loose)

    # Coincident boundary seam pairs: a boundary edge whose both endpoints have a
    # mirror boundary edge (same position pair, different verts) = an unwelded seam.
    key = {}
    for e in boundary:
        p = tuple(sorted(tuple(round(c, 5) for c in v.co) for v in e.verts))
        key.setdefault(p, []).append(e)
    seam_pairs = sum(len(v) // 2 for v in key.values() if len(v) >= 2)
    coincident_groups = [len(v) for v in key.values() if len(v) >= 2]
    rep["boundary_coincident_groups"] = len(coincident_groups)
    rep["boundary_seam_pairs"] = seam_pairs
    bm.free()

    # ---- split normals across coincident positions
    me.update()
    cn = me.corner_normals  # per-loop normals
    loops = me.loops
    vpos = [v.co.copy() for v in me.vertices]
    clusters = {}
    for v in me.vertices:
        k = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
        clusters.setdefault(k, []).append(v.index)
    # per-vertex averaged loop normal
    per_vert = {}
    for li, lp in enumerate(loops):
        per_vert.setdefault(lp.vertex_index, []).append(Vector(cn[li].vector))
    vnorm = {vi: (sum(ns, Vector()) / len(ns)) for vi, ns in per_vert.items()}
    max_angles = []
    multi = 0
    for k, vis in clusters.items():
        if len(vis) < 2:
            continue
        multi += 1
        mx = 0.0
        for i in range(len(vis)):
            for j in range(i + 1, len(vis)):
                mx = max(mx, angle_deg(vnorm[vis[i]], vnorm[vis[j]]))
        max_angles.append(mx)
    rep["dup_positions"] = multi
    rep["split_gt60"] = sum(1 for a in max_angles if a > 60.0)
    rep["split_30_60"] = sum(1 for a in max_angles if 30.0 < a <= 60.0)
    rep["split_max"] = round(max(max_angles), 2) if max_angles else 0.0

    # ---- orientation: winding consistency per island + signed volume / parity
    polys = list(me.polygons)
    edge_faces = {}
    for p in polys:
        vs = list(p.vertices)
        for i in range(len(vs)):
            a, b = vs[i], vs[(i + 1) % len(vs)]
            edge_faces.setdefault((min(a, b), max(a, b)), []).append(p.index)
    adj = {}
    for e, fs in edge_faces.items():
        if len(fs) == 2:
            adj.setdefault(fs[0], []).append(fs[1])
            adj.setdefault(fs[1], []).append(fs[0])
    flip = {p.index: 1 for p in polys}  # +1 consistent with island seed
    island = {}
    islands = []
    for p in polys:
        if p.index in island:
            continue
        iid = len(islands)
        members = [p.index]
        island[p.index] = iid
        stack = [p.index]
        while stack:
            f = stack.pop()
            for g in adj.get(f, []):
                if g not in island:
                    island[g] = iid
                    # same edge traversal direction for neighbours = inconsistent winding
                    # determine via geometric normal agreement across shared edge
                    members.append(g)
                    stack.append(g)
                elif island[g] == iid:
                    pass
        islands.append(members)
    # classify each island by signed volume (closed) or normal-vs-centroid parity
    vol = [0.0] * len(islands)
    for p in polys:
        vs = [me.vertices[i].co for i in p.vertices]
        for t in range(1, len(vs) - 1):
            a, b, c = vs[0], vs[t], vs[t + 1]
            vol[island[p.index]] += a.dot(b.cross(c)) / 6.0
    # winding inconsistency inside an island: neighbour normals disagree across a shared edge
    incons = 0
    for e, fs in edge_faces.items():
        if len(fs) != 2:
            continue
        f0, f1 = fs
        if island[f0] != island[f1]:
            continue
        # consistent winding means the shared edge runs opposite ways in both loops
        def edge_dir(fi):
            vs = list(polys[fi].vertices)
            for i in range(len(vs)):
                a, b = vs[i], vs[(i + 1) % len(vs)]
                if (min(a, b), max(a, b)) == e:
                    return 1 if a < b else -1
            return 0
        if edge_dir(f0) == edge_dir(f1):
            incons += 1
    rep["islands"] = len(islands)
    rep["island_sizes_gt1"] = sum(1 for m in islands if len(m) > 1)
    rep["winding_inconsistent_edges"] = incons
    rep["islands_negative_volume"] = sum(1 for v in vol if v < 0)
    rep["islands_positive_volume"] = sum(1 for v in vol if v > 0)
    rep["island_volume_abs_total"] = round(sum(abs(v) for v in vol), 6)
    return rep


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    src, dst = argv[0], argv[1]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    report = {"file": src, "blender": bpy.app.version_string, "objects": []}
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            report["objects"].append(mesh_report(obj, obj.data))
        else:
            report["objects"].append({"object": obj.name, "type": obj.type})
    total = {
        "verts": sum(o.get("verts", 0) for o in report["objects"]),
        "polys": sum(o.get("polys", 0) for o in report["objects"]),
        "split_gt60": sum(o.get("split_gt60", 0) for o in report["objects"]),
        "split_30_60": sum(o.get("split_30_60", 0) for o in report["objects"]),
        "boundary_edges": sum(o.get("boundary_edges", 0) for o in report["objects"]),
    }
    report["total"] = total
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w") as f:
        json.dump(report, f, indent=1)
    print("REPORT", json.dumps(total))
    for o in report["objects"]:
        if o.get("polys"):
            print(f"  {o['object']}: v={o['verts']} p={o['polys']} bnd={o['boundary_edges']} "
                  f"nm={o['nonmanifold_edges']} seam_pairs={o['boundary_seam_pairs']} "
                  f"split>60={o['split_gt60']} split30-60={o['split_30_60']} "
                  f"incons_edges={o['winding_inconsistent_edges']} neg_vol_islands={o['islands_negative_volume']} "
                  f"islands={o['islands']} custom={o['has_custom_normals']} uvs={o['uv_layers']} mats={o['materials']}")


main()
