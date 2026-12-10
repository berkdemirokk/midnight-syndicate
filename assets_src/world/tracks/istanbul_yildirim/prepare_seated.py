"""Seated café figures for Yildirim: one vinish.dev casual-people GLB (CC BY 4.0, rigged) posed sitting at a table,
then the shared crowd pipeline (prepare_figure.py): decimated LOD0/LOD1, albedo x baked AO in COLOR_0, one material,
feet on the ground, facing Godot -Z, credit kept with ", modified".

Pose (armature space, before the armature modifier is applied): thighs forward to horizontal, shins back to vertical,
upper arms forward and forearms resting forward on the table.

Run (Blender, headless; one figure per run):
  blender.exe -b --factory-startup -P assets_src/world/tracks/istanbul_yildirim/prepare_seated.py -- <source.glb> <id> <out_dir>
"""
import math
import os
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "pipeline"))
import prepare_figure as pf  # noqa: E402

# bone -> degrees about the armature X axis. The sources face Blender -Y: a negative angle swings a hanging limb forward.
POSE = [("UpperLeg_L", -88.0), ("UpperLeg_R", -88.0), ("LowerLeg_L", 86.0), ("LowerLeg_R", 86.0),
        ("UpperArm_L", -30.0), ("UpperArm_R", -30.0), ("LowerArm_L", -55.0), ("LowerArm_R", -55.0)]


def pose_seated():
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    bpy.context.view_layer.update()
    for name, deg in POSE:
        pb = arm.pose.bones.get(name)
        if pb is None:
            raise RuntimeError("bone %s missing: not a vinish casual-people rig" % name)
        head = pb.head.copy()
        rot = Matrix.Translation(head) @ Matrix.Rotation(math.radians(deg), 4, "X") @ Matrix.Translation(-head)
        pb.matrix = rot @ pb.matrix
        bpy.context.view_layer.update()  # children read the parent's new matrix


def main():
    """prepare_figure.main with the pose step between the import and the armature apply (seated LOD budgets 900/260)."""
    import bmesh
    import json
    from mathutils import Vector
    argv = sys.argv[sys.argv.index("--") + 1:]
    src, fig_id, out_dir = argv[0], argv[1], argv[2]
    credit = pf.source_copyright(src)
    if not credit:
        raise RuntimeError("source has no asset.copyright: refuse to ship without the credit line")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    pose_seated()
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    body = max(meshes, key=lambda o: len(o.data.polygons))
    bpy.context.view_layer.objects.active = body
    for mod in list(body.modifiers):
        if mod.type == "ARMATURE":
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for o in list(bpy.data.objects):
        if o is not body:
            bpy.data.objects.remove(o, do_unlink=True)
    pf.bake_world(body)
    body.parent = None
    for v in body.data.vertices:  # face Godot -Z (see prepare_figure)
        v.co = Vector((-v.co.x, -v.co.y, v.co.z))
    zs = [v.co.z for v in body.data.vertices]
    # Origin under the hips (the seat point), not the bbox centre: the game places it on the chair.
    # The knees reach forward of the seat: the torso band (0.75-1.05 m) sits straight above the seat point.
    torso = [v.co for v in body.data.vertices if 0.75 < v.co.z - min(zs) < 1.05]
    hx = sum(c.x for c in torso) / len(torso)
    hy = sum(c.y for c in torso) / len(torso)
    off = Vector((-hx, -hy, -min(zs)))
    for v in body.data.vertices:
        v.co = v.co + off
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(body.data)
    bm.free()
    base_mesh = body.data.copy()
    os.makedirs(out_dir, exist_ok=True)
    result = {"id": fig_id, "source": os.path.basename(src), "height_m": round(max(zs) - min(zs), 3)}
    for lod, target in (("lod0", 900), ("lod1", 260)):
        obj = bpy.data.objects.new("crowd_%s_%s" % (fig_id, lod), base_mesh.copy())
        bpy.context.collection.objects.link(obj)
        result["%s_tris" % lod] = pf.decimate_to(obj, target)
        pf.sample_albedo(obj)
        pf.bake_ao([obj], cell_m=None, samples=48, distance_m=0.5, floor=pf.SAMPLE_AO_FLOOR)
        pf.combine_with_ao(obj)
        pf.one_material(obj, "crowd_%s" % fig_id)
        out = os.path.join(out_dir, "crowd_%s_%s.glb" % (fig_id, lod))
        pf.export_glb_ao(out, [obj])
        pf.rewrite_copyright(out, credit + ", modified (seated cafe figure %s, %s)" % (fig_id, lod))
        result["%s_file" % lod] = out
        bpy.data.objects.remove(obj, do_unlink=True)
    print("RESULT " + json.dumps(result))


if __name__ == "__main__":
    main()
