"""Splits the faces of a texture-atlas material into solid-colour source materials, for sources whose one atlas carries
body trim, lamps, plate and wheel parts (prepare_vehicle.py carries one colour per material, never a texture).
Each face samples the atlas at its UV; the first rule that matches names its new material, whose colour is the mean
of its faces. Faces of the atlas that lie under a separate paint shell are deleted (hidden, and they would fight it).

blender -b --factory-startup --disable-autoexec -P assets_src/pipeline/split_atlas.py -- <split.json>
Config (paths relative to the repo root):
  source, out       GLB in, GLB out (feed out to ingest_vehicle.py)
  atlas_material    name of the atlas material
  nose              "+Y" or "-Y" in the source: rules use f = 0 at the nose .. 1 at the tail, h = 0 floor .. 1 roof,
                    s = 0 centre line .. 1 side
  shell             optional: paint shell object name part; atlas faces within shell_gap (fraction of the length)
                    of it, facing the same way, are deleted
  shell_subd        optional: {"crease_deg", "quads", "tris"}: triangles of the shell joined into quads (angle limit),
                    one Catmull-Clark level with edges sharper than crease_deg creased, then collapsed to tris
  drop              optional: object name parts to delete
  rules             [{"name", "objects": [name parts], "lum": [lo, hi], "sat": [lo, hi], "hue": [lo, hi] (0..1),
                      "f": [lo, hi], "h": [lo, hi], "s": [lo, hi], "uv": [u0, v0, u1, v1]}], first match wins;
                    a face no rule takes keeps the atlas material
"""
import colorsys
import json
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
cfg = json.load(open(os.path.join(ROOT, sys.argv[sys.argv.index("--") + 1])))
rel = lambda p: p if os.path.isabs(p) else os.path.join(ROOT, p)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=rel(cfg["source"]))
for o in [o for o in bpy.context.scene.objects if o.type == "MESH" and any(k in o.name for k in cfg.get("drop", []))]:
    bpy.data.objects.remove(o, do_unlink=True)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in meshes:  # bake node transforms
    mw = o.matrix_world.copy()
    o.parent = None
    o.data = o.data.copy()
    o.data.transform(mw)
    o.matrix_world = Matrix.Identity(4)
for o in [o for o in bpy.context.scene.objects if o.type != "MESH"]:
    bpy.data.objects.remove(o, do_unlink=True)

pts = [v.co for o in meshes for v in o.data.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)])
hi = Vector([max(p[i] for p in pts) for i in range(3)])
shift = Matrix.Translation(Vector(((lo.x + hi.x) / -2, (lo.y + hi.y) / -2, 0.0)))  # ingest_vehicle only floors Z
for o in meshes:
    o.data.transform(shift)
lo, hi = shift @ lo, shift @ hi
L = hi.y - lo.y
nose_plus = cfg.get("nose", "-Y") == "+Y"
cx = (lo.x + hi.x) / 2


def norm_pos(c):
    f = (hi.y - c.y) / L if nose_plus else (c.y - lo.y) / L
    return f, (c.z - lo.z) / (hi.z - lo.z), abs(c.x - cx) / ((hi.x - lo.x) / 2)


atlas = bpy.data.materials[cfg["atlas_material"]]
img = next(n.image for n in atlas.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and
           any(l.to_socket.name == "Base Color" for l in n.outputs["Color"].links))
W, H = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, img.channels)[:, :, :3]  # sRGB-encoded, row 0 = v 0
print("ATLAS", img.name, W, H)


def sample(uvs):
    c = sum(uvs, Vector((0, 0))) / len(uvs)
    acc = np.zeros(3)
    pts_uv = [c] + [c.lerp(u, 0.5) for u in uvs]
    for u in pts_uv:
        x = int((u.x % 1.0) * W) % W
        y = int((u.y % 1.0) * H) % H
        acc += px[y, x]
    return acc / len(pts_uv), c


shell_tree, shell_bm = None, None
if cfg.get("shell"):
    sh = next(o for o in meshes if cfg["shell"] in o.name)
    shell_bm = bmesh.new()
    shell_bm.from_mesh(sh.data)
    shell_tree = BVHTree.FromBMesh(shell_bm)
gap = cfg.get("shell_gap", 0.003) * L


def matches(r, obj, lum, sat, hue, pos, uvc):
    if "objects" in r and not any(k in obj for k in r["objects"]):
        return False
    for key, val in (("lum", lum), ("sat", sat), ("hue", hue), ("f", pos[0]), ("h", pos[1]), ("s", pos[2])):
        if key in r and not (r[key][0] <= val <= r[key][1]):
            return False
    if "uv" in r:
        u0, v0, u1, v1 = r["uv"]
        if not (u0 <= uvc.x <= u1 and v0 <= uvc.y <= v1):
            return False
    return True


new_mats, sums = {}, {}
removed = kept = 0
for o in meshes:
    names = [s.material.name if s.material else "" for s in o.material_slots]
    if cfg["atlas_material"] not in names:
        continue
    ai = names.index(cfg["atlas_material"])
    bm = bmesh.new()
    bm.from_mesh(o.data)
    uvl = bm.loops.layers.uv.active
    doomed = []
    for f in bm.faces:
        if f.material_index != ai:
            continue
        c = f.calc_center_median()
        if shell_tree is not None:
            hit, hn, _i, d = shell_tree.find_nearest(c, gap)
            if hit is not None and hn.dot(f.normal) > 0.6:
                doomed.append(f)
                continue
        col, uvc = sample([l[uvl].uv.copy() for l in f.loops])
        h, s, v = colorsys.rgb_to_hsv(*col)
        lum = 0.2126 * col[0] + 0.7152 * col[1] + 0.0722 * col[2]
        pos = norm_pos(c)
        for r in cfg["rules"]:
            if matches(r, o.name, lum, s, h, pos, uvc):
                if r["name"] not in new_mats:
                    m = bpy.data.materials.new(r["name"])
                    m.use_nodes = True
                    new_mats[r["name"]] = m
                    sums[r["name"]] = [np.zeros(3), 0]
                m = new_mats[r["name"]]
                if m.name not in o.data.materials:
                    o.data.materials.append(m)
                f.material_index = list(o.data.materials).index(m)
                lin = np.where(col <= 0.04045, col / 12.92, ((col + 0.055) / 1.055) ** 2.4)
                sums[r["name"]][0] += lin
                sums[r["name"]][1] += 1
                break
        kept += 1
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    removed += len(doomed)
    bm.to_mesh(o.data)
    bm.free()
if cfg.get("shell_subd"):
    # One Catmull-Clark level: the one-triangle chamfer strips along the shell's creases become rounded fillets
    # (edges sharper than crease_deg stay creased), then a collapse back to the triangle budget.
    ss = cfg["shell_subd"]
    sh = next(o for o in meshes if cfg["shell"] in o.name)
    bm = bmesh.new()
    bm.from_mesh(sh.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5 * L)
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    lim = np.radians(ss.get("crease_deg", 40))
    for e in bm.edges:
        if len(e.link_faces) != 2 or e.link_faces[0].normal.angle(e.link_faces[1].normal, 0) > lim:
            e[cl] = 1.0
    if ss.get("quads"):  # pairs of triangles become quads first: a quad cage subdivides cleaner than a triangle one
        bmesh.ops.join_triangles(bm, faces=bm.faces, angle_face_threshold=np.radians(ss["quads"]),
                                 angle_shape_threshold=np.radians(ss["quads"]), cmp_seam=False, cmp_sharp=False,
                                 cmp_uvs=False, cmp_vcols=False, cmp_materials=True)
    bm.to_mesh(sh.data)
    bm.free()
    with bpy.context.temp_override(object=sh, active_object=sh, selected_objects=[sh]):
        try:
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        except RuntimeError:
            pass
        m = sh.modifiers.new("subd", "SUBSURF")
        m.levels = m.render_levels = 1
        m.boundary_smooth = "PRESERVE_CORNERS"
        bpy.ops.object.modifier_apply(modifier=m.name)
        tris = sum(len(p.vertices) - 2 for p in sh.data.polygons)
        d = sh.modifiers.new("dec", "DECIMATE")
        d.ratio = min(1.0, ss.get("tris", 40000) / tris)
        d.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=d.name)
    for p in sh.data.polygons:
        p.use_smooth = True
    print("SUBD shell %d tris -> %d" % (tris, sum(len(p.vertices) - 2 for p in sh.data.polygons)))
for name, (acc, n) in sums.items():
    c = acc / max(n, 1)
    b = new_mats[name].node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (c[0], c[1], c[2], 1.0)
    print("CLASS %-16s faces %6d  linear rgb %.3f %.3f %.3f" % (name, n, c[0], c[1], c[2]))
print("SPLIT removed under shell %d, atlas faces kept %d" % (removed, kept))
bpy.ops.export_scene.gltf(filepath=rel(cfg["out"]), export_format="GLB", export_normals=True)
print("SPLIT_DONE", cfg["out"])
