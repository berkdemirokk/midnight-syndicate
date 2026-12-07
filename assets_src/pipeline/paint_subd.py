"""Smooth clearcoat from a faceted paint body: the paint faces of each object are split off, welded, paired into quads,
creased (edges sharper than crease_deg, open borders, paint-to-paint material borders) and given one Catmull-Clark
level, then joined back. Positions change, not just normals: the reflections follow a rounder surface.

Called by rebuild_vehicles.py when the vehicle config has "paint_subd": {"materials": [names or prefixes ending in *],
"crease_deg": 35}. Writes <source>-subd.glb next to the source and prepare_vehicle.py reads that file instead.

  blender -b --factory-startup --disable-autoexec -P assets_src/pipeline/paint_subd.py -- <src.glb> <out.glb> <json>

Why no collapse afterwards (2026-12-07, noctra_sable, Godot paint gate): CC alone 8.9 deg noise; CC then collapse to
the old 90k LOD0 cap 12.3-12.7; protected borders 14.1; collapse before CC 13.4; planar dissolve 13.8. Every collapse
leaves slivers at the panel borders. The owner raised the LOD0 cap to 150k instead (docs/art/CAR_SLOTS.md).
"""
import json
import math
import sys

import bmesh
import bpy

a = sys.argv[sys.argv.index("--") + 1:]
src, out, cfg = a[0], a[1], json.loads(a[2])
names = cfg["materials"]
crease = math.radians(cfg.get("crease_deg", 35))
smooth_border = cfg.get("border") == "smooth"  # open panel borders follow the CC limit curve instead of the cage polyline


def is_paint(m):
    return m is not None and any(m.name.startswith(n[:-1]) if n.endswith("*") else m.name == n for n in names)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
bpy.context.view_layer.update()
before = after = 0
for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
    idx = {i for i, m in enumerate(o.data.materials) if is_paint(m)}
    if not idx:
        continue
    whole = len(idx) == len(o.data.materials)
    if whole:
        sh = o
    else:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="DESELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        for p in o.data.polygons:
            p.select = p.material_index in idx
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.separate(type="SELECTED")
        bpy.ops.object.mode_set(mode="OBJECT")
        sh = [x for x in bpy.context.selected_objects if x != o][0]
    bm = bmesh.new()
    bm.from_mesh(sh.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    q = math.radians(40)
    bmesh.ops.join_triangles(bm, faces=bm.faces, angle_face_threshold=q, angle_shape_threshold=q, cmp_materials=True)
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    for e in bm.edges:
        f = e.link_faces
        if (len(f) != 2 and not smooth_border) or (len(f) == 2 and (f[0].normal.angle(f[1].normal, 0) > crease or f[0].material_index != f[1].material_index)):
            e[cl] = 1.0
    before += sum(len(f.verts) - 2 for f in bm.faces)
    bm.to_mesh(sh.data)
    bm.free()
    with bpy.context.temp_override(object=sh, active_object=sh, selected_objects=[sh]):
        try:
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        except RuntimeError:
            pass
        m = sh.modifiers.new("subd", "SUBSURF")
        m.levels = m.render_levels = 1
        m.boundary_smooth = "ALL" if smooth_border else "PRESERVE_CORNERS"
        bpy.ops.object.modifier_apply(modifier=m.name)
    for p in sh.data.polygons:
        p.use_smooth = True
    after += sum(len(p.vertices) - 2 for p in sh.data.polygons)
    if not whole:
        with bpy.context.temp_override(active_object=o, selected_editable_objects=[o, sh], selected_objects=[o, sh]):
            bpy.ops.object.join()
if not before:
    raise SystemExit("paint_subd: no face uses %s" % names)
print("PAINT_SUBD paint tris %d -> %d" % (before, after))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_yup=True)
