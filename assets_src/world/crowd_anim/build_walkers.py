"""Animated crowd walkers: the CC BY crowd figures (game/assets/world/kits/crowd/crowd_*_lod0.glb, vinish.dev) skinned to
the CC0 Quaternius Universal Animation Library skeleton, with its walk, idle and talking-idle loops (Blender 5.3).

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_walkers.py [-- <UAL1_Standard.glb>]

The UAL file (CC0, from the free "Standard" zip of https://quaternius.itch.io/universal-animation-library) is committed
at assets_src/third_party/quaternius_ual/UAL1_Standard.glb with its licence and hashes (source.json, ASSET_MANIFEST.json).

How:
1. Import the UAL armature (A) and its clips. Copy it (B), pose B in the first frame of Idle_Loop (arms down, like the
   crowd figures) and apply that pose as B's rest pose. Delete B's finger and leaf bones: 22 deform bones, cheap skinning.
2. Each figure is turned to face the skeleton's forward, scaled to its height and skinned to B with nearest-bone
   weights: a vertex takes its nearest bone segment and blends only with that bone's parent and children, so a hand
   hanging beside the thigh never picks up the leg.
3. B copies A's world-space bone transforms (constraints) while A plays each clip; the result is baked into B actions
   "walk", "idle" and "talk" (in place, no root motion). A is deleted.
4. Export one glb per figure (skin, its COLOR_0 albedo x AO, the three clips) to game/assets/world/crowd_anim/.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FIG_DIR = os.path.join(REPO, "game", "assets", "world", "kits", "crowd")
OUT_DIR = os.path.join(REPO, "game", "assets", "world", "crowd_anim")
FIGURES = ["hoodie", "summer_dress", "shorts_cap", "denim_jacket", "flannel", "puffer", "backpack", "tracksuit"]
CLIPS = {"walk": "Walk_Loop", "idle": "Idle_Loop", "talk": "Idle_Talking_Loop"}
DROP = ("index_", "middle_", "pinky_", "ring_", "thumb_", "_leaf_")  # bone name parts removed from the skeleton
RIG_HEIGHT = 1.8  # set from the UAL mannequin mesh on load
BLEND_M = 0.06  # distance band (m) over which a vertex blends from its nearest bone into a parent/child bone


def ual_path():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    path = args[0] if args else os.path.join(REPO, "assets_src", "third_party", "quaternius_ual", "UAL1_Standard.glb")
    if not os.path.isfile(path):
        sys.exit("UAL1_Standard.glb not found: " + path)
    return path


def select_only(objs, active=None):
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active or objs[0]


def load_skeleton(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    global RIG_HEIGHT
    man = bpy.data.objects["Mannequin"]
    RIG_HEIGHT = max((man.matrix_world @ v.co).z for v in man.data.vertices)  # top of the mannequin's head
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(o)
    arm.name = "UAL_A"
    if arm.animation_data is None:
        arm.animation_data_create()
    print("[walkers] armature matrix", [list(map(lambda v: round(v, 3), r)) for r in arm.matrix_world])
    return arm


def make_rest_copy(a):
    b = a.copy()
    b.data = a.data.copy()
    b.name = "Walker"
    b.data.name = "Walker"
    bpy.context.scene.collection.objects.link(b)
    b.animation_data_clear()
    b.animation_data_create()
    b.animation_data.action = bpy.data.actions[CLIPS["idle"]]
    bpy.context.scene.frame_set(0)
    select_only([b])
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    b.animation_data.action = None
    for pb in b.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)
    select_only([b])
    bpy.ops.object.mode_set(mode="EDIT")
    eb = b.data.edit_bones
    for bone in [e for e in eb if any(k in e.name for k in DROP)]:
        eb.remove(bone)
    bpy.ops.object.mode_set(mode="OBJECT")
    return b


def bone_segments(arm):
    mw = arm.matrix_world
    segs = {}
    for bone in arm.data.bones:
        if not bone.use_deform or bone.name == "root":
            continue
        segs[bone.name] = (mw @ bone.head_local, mw @ bone.tail_local)
    return segs


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def forward_of(arm):
    """Skeleton forward on the ground plane: from the foot toward the ball of the foot."""
    mw = arm.matrix_world
    f = mw @ arm.data.bones["ball_l"].head_local - mw @ arm.data.bones["foot_l"].head_local
    f.z = 0.0
    return f.normalized()


def figure_forward(obj):
    """Shoes reach forward of the shins: centroid of the lowest band minus centroid of the shin band."""
    ws = [obj.matrix_world @ v.co for v in obj.data.vertices]
    h = max(w.z for w in ws)
    low = [w for w in ws if w.z < 0.04 * h]
    shin = [w for w in ws if 0.18 * h < w.z < 0.25 * h]
    c0 = sum(low, Vector()) / len(low)
    c1 = sum(shin, Vector()) / len(shin)
    d = c0 - c1
    d.z = 0.0
    if abs(d.x) > abs(d.y):
        return Vector((math.copysign(1.0, d.x), 0.0, 0.0))
    return Vector((0.0, math.copysign(1.0, d.y), 0.0))


def skin(obj, arm, height):
    # face the skeleton, stand at its origin, scale to its height
    f_fig, f_arm = figure_forward(obj), forward_of(arm)
    ang = math.atan2(f_arm.y, f_arm.x) - math.atan2(f_fig.y, f_fig.x)
    ws = [obj.matrix_world @ v.co for v in obj.data.vertices]
    h = max(w.z for w in ws) - min(w.z for w in ws)
    obj.matrix_world = Matrix.Scale(height / h, 4) @ Matrix.Rotation(ang, 4, "Z") @ obj.matrix_world
    select_only([obj])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    segs = bone_segments(arm)
    bones = {b.name: b for b in arm.data.bones}
    groups = {n: obj.vertex_groups.new(name=n) for n in segs}
    for v in obj.data.vertices:
        d = {n: seg_dist(v.co, a, b) for n, (a, b) in segs.items()}
        near = min(d, key=d.get)
        kin = [near] + [c.name for c in bones[near].children if c.name in segs]
        par = bones[near].parent
        if par is not None and par.name in segs:
            kin.append(par.name)
        w = {n: max(0.0, 1.0 - (d[n] - d[near]) / BLEND_M) for n in kin}
        tot = sum(w.values())
        for n, wv in w.items():
            if wv > 0.0:
                groups[n].add([v.index], wv / tot, "REPLACE")
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    obj.parent = arm
    return h


def bake(a, b):
    for pb in b.pose.bones:
        c = pb.constraints.new("COPY_TRANSFORMS")
        c.target = a
        c.subtarget = pb.name
    out = {}
    for name, src in CLIPS.items():
        act = bpy.data.actions[src]
        a.animation_data.action = act
        f0, f1 = int(act.frame_range[0]), int(round(act.frame_range[1]))
        select_only([b])
        bpy.ops.object.mode_set(mode="POSE")
        bpy.ops.pose.select_all(action="SELECT")
        bpy.ops.nla.bake(frame_start=f0, frame_end=f1, only_selected=False, visual_keying=True,
                         clear_constraints=False, use_current_action=False, bake_types={"POSE"})
        bpy.ops.object.mode_set(mode="OBJECT")
        baked = b.animation_data.action
        baked.name = name
        baked.use_fake_user = True
        out[name] = (f0, f1)
        b.animation_data.action = None
    for pb in b.pose.bones:
        for c in list(pb.constraints):
            pb.constraints.remove(c)
    return out


def export(b, fig_obj, path):
    # every baked action as its own NLA track so the glTF exporter writes them all
    for tr in list(b.animation_data.nla_tracks):
        b.animation_data.nla_tracks.remove(tr)
    for name in CLIPS:
        tr = b.animation_data.nla_tracks.new()
        tr.name = name
        tr.strips.new(name, 0, bpy.data.actions[name])
    select_only([b, fig_obj], b)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_skins=True, export_def_bones=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_force_sampling=True, export_optimize_animation_size=True, export_yup=True)


def main():
    a = load_skeleton(ual_path())
    b = make_rest_copy(a)
    clips = bake(a, b)
    bpy.data.objects.remove(a)
    height = RIG_HEIGHT
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/crowd_anim/build_walkers.py", "skeleton": "Quaternius UAL (CC0), fingers dropped",
              "bones": [bn.name for bn in b.data.bones], "clips": clips, "fps": bpy.context.scene.render.fps,
              "figures": {}}
    for fig in FIGURES:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(FIG_DIR, "crowd_%s_lod0.glb" % fig))
        new = [o for o in bpy.data.objects if o not in before]
        mesh = next(o for o in new if o.type == "MESH")
        for o in new:
            if o is not mesh:
                bpy.data.objects.remove(o)
        mesh.name = "walker_" + fig
        src_h = skin(mesh, b, height)
        path = os.path.join(OUT_DIR, "walker_%s.glb" % fig)
        export(b, mesh, path)
        report["figures"][fig] = {"file": os.path.relpath(path, REPO).replace("\\", "/"), "tris": len(mesh.data.polygons),
                                  "source_height_m": round(src_h, 3), "rig_height_m": round(height, 3)}
        print("[walkers] %s tris=%d src_h=%.2f -> %.2f" % (fig, len(mesh.data.polygons), src_h, height))
        bpy.data.objects.remove(mesh)
    with open(os.path.join(OUT_DIR, "walkers_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
