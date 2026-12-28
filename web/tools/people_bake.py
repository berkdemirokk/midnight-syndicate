"""Bakes the crowd for web/public/people: eight vinish.dev figures (CC BY 4.0) on the Quaternius UAL clips (CC0).

  git show 79c944e7a:assets_src/third_party/vinish_env/<name>.glb > <src>/<name>.glb      (the eight man-* / woman-* files)
  git show 79c944e7a:assets_src/third_party/quaternius_ual/UAL1_Standard.glb > <src>/ual.glb
  blender --background --factory-startup --python web/tools/people_bake.py -- <src> web/public/people

Nothing is skinned at run time through three.js: the game fetches corners, vertices and bone matrices from data textures,
so all eight people of one level of detail are a single draw. Clips are retargeted by world rotation, which keeps every
figure's own proportions. Legs, arms and dresses bared for summer are repainted as trousers, sleeves and coats.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SRC, OUT = [os.path.abspath(a) for a in sys.argv[sys.argv.index("--") + 1:][:2]]
FIGURES = [  # file, target height m, repaint: (bare legs, bare arms, dress/top) linear colours or None
    ("man-in-flannel-shirt", 1.79, None, None, None),
    ("man-in-hoodie", 1.82, None, None, None),
    ("man-in-shorts-and-cap", 1.77, (0.030, 0.030, 0.022), (0.014, 0.024, 0.016), None),
    ("man-with-backpack", 1.76, None, (0.012, 0.016, 0.035), None),
    ("woman-in-denim-jacket", 1.69, None, None, None),
    ("woman-in-puffer-jacket", 1.67, None, None, None),
    ("woman-in-summer-dress", 1.65, (0.012, 0.012, 0.016), (0.075, 0.020, 0.022), (0.075, 0.020, 0.022)),
    ("woman-in-tracksuit", 1.70, None, None, None),
]
# vinish bone -> UAL bone
BONES = [("Hips", "pelvis", None), ("Spine", "spine_01", "Hips"), ("Chest", "spine_03", "Spine"), ("Neck", "neck_01", "Chest"),
         ("Head", "Head", "Neck")]
for side, s in (("L", "l"), ("R", "r")):
    BONES += [("UpperArm_" + side, "upperarm_" + s, "Chest"), ("LowerArm_" + side, "lowerarm_" + s, "UpperArm_" + side),
              ("Hand_" + side, "hand_" + s, "LowerArm_" + side), ("UpperLeg_" + side, "thigh_" + s, "Hips"),
              ("LowerLeg_" + side, "calf_" + s, "UpperLeg_" + side), ("Foot_" + side, "foot_" + s, "LowerLeg_" + side)]
NAMES = [b[0] for b in BONES]
BI = {n: i for i, n in enumerate(NAMES)}
PARENT = [BI[b[2]] if b[2] else -1 for b in BONES]
CHILD = {}  # limb bone -> the joint that gives its direction
for side in "LR":
    CHILD.update({"UpperArm_" + side: "LowerArm_" + side, "LowerArm_" + side: "Hand_" + side,
                  "UpperLeg_" + side: "LowerLeg_" + side, "LowerLeg_" + side: "Foot_" + side})


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- clips from the UAL mannequin
def load_clips():
    """{clip: (rot[F,B,3,3] world delta from the arms-down idle pose, pelvis[F,3] offset)}, ref joint positions, hip height."""
    reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, "ual.glb"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    arm.animation_data_create()
    sc = bpy.context.scene

    def sample(action, frame):
        arm.animation_data.action = bpy.data.actions[action]
        sc.frame_set(int(frame), subframe=frame % 1)
        bpy.context.view_layer.update()
        out = []
        for _, u, _p in BONES:
            m = arm.matrix_world @ arm.pose.bones[u].matrix
            out.append((np.array(m.to_3x3().normalized()), np.array(m.translation)))
        return out

    ref = sample("Idle_Loop", 0)
    ref_pos = {n: ref[i][1] for i, n in enumerate(NAMES)}
    clips = {}
    for name, action, n in (("walk", "Walk_Loop", 24), ("idle", "Idle_Loop", 16), ("talk", "Idle_Talking_Loop", 32),
                            ("sit", "Sitting_Idle_Loop", 12), ("sittalk", "Sitting_Talking_Loop", 24)):
        f0, f1 = bpy.data.actions[action].frame_range
        rot = np.empty((n, len(BONES), 3, 3))
        hips = np.empty((n, 3))
        for k in range(n):
            p = sample(action, f0 + (f1 - f0) * k / n)
            for i in range(len(BONES)):
                rot[k, i] = p[i][0] @ ref[i][0].T
            hips[k] = p[0][1] - ref[0][1]
        clips[name] = (rot, hips, (f1 - f0) / sc.render.fps)
    return clips, ref_pos


def rot_to(a, b):
    a = Vector(a).normalized()
    return np.array(a.rotation_difference(Vector(b).normalized()).to_matrix())


def rx(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "X"))


def rz(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "Z"))


def ry(deg):
    return np.array(Matrix.Rotation(math.radians(deg), 3, "Y"))


def poses(clips, ref):
    """Composed clips. Figures face -Y, right hand at -X, Z up."""
    rest_dir = {n: ref[c] - ref[n] for n, c in CHILD.items()}

    def arm_to(rot, side, upper, fore):
        u, l, h = BI["UpperArm_" + side], BI["LowerArm_" + side], BI["Hand_" + side]
        rot[u] = rot_to(rest_dir["UpperArm_" + side], upper)
        rot[l] = rot_to(rest_dir["LowerArm_" + side], fore)
        rot[h] = rot[l]

    def compose(base, n, edit):
        rot, hips, dur = clips[base]
        idx = [int(k * len(rot) / n) for k in range(n)]
        r, p = rot[idx].copy(), hips[idx].copy()
        for k in range(n):
            edit(r[k], p[k], k / n)
        return (r, p, dur)

    upper = [BI[n] for n in ("Spine", "Chest", "Neck", "Head")]

    def lead(r, side):  # how far that thigh points forward, -1..1
        d = r[BI["UpperLeg_" + side]] @ rest_dir["UpperLeg_" + side]
        return -d[1] / np.linalg.norm(d)

    def walk(r, p, t):
        swing = lead(r, "L") - lead(r, "R")  # positive: left foot ahead
        for side, k in (("R", 1), ("L", -1)):  # an arm goes forward with the opposite leg, and the elbow folds on the way
            for part, gain in (("UpperArm_", 17), ("LowerArm_", 27), ("Hand_", 27)):
                i = BI[part + side]
                r[i] = rx(-k * swing * (gain if k * swing > 0 else 14)) @ r[i]
        # the pelvis rides over the standing leg and drops on the swinging side; the shoulders answer the other way
        stance = 1 if lead(r, "L") > lead(r, "R") else -1
        sway = math.sin(t * math.tau) * 0.022
        p[0] += sway
        r[BI["Hips"]] = ry(sway * 190) @ rz(swing * 5) @ r[BI["Hips"]]
        r[BI["Chest"]] = rz(-swing * 6) @ r[BI["Chest"]]

    def shift(side, amount):  # standing on one leg, the other knee loose
        def edit(r, p, t):
            s = side * amount * (1 + 0.22 * math.sin(t * math.tau))
            p[0] += s
            for n in ("UpperLeg_L", "LowerLeg_L", "UpperLeg_R", "LowerLeg_R"):
                r[BI[n]] = ry(math.degrees(math.asin(s / 0.85))) @ r[BI[n]]
            loose = "R" if side > 0 else "L"  # +x is the figure's left
            r[BI["UpperLeg_" + loose]] = rx(-7) @ r[BI["UpperLeg_" + loose]]
            r[BI["LowerLeg_" + loose]] = rx(9) @ r[BI["LowerLeg_" + loose]]
            r[BI["Foot_" + loose]] = rz(-side * 14) @ r[BI["Foot_" + loose]]
            r[BI["Hips"]] = ry(side * 6) @ r[BI["Hips"]]
            r[BI["Spine"]] = ry(-side * 2) @ r[BI["Spine"]]
            r[BI["Chest"]] = ry(-side * 3) @ r[BI["Chest"]]
            r[BI["Head"]] = ry(side * 3) @ rz(side * 5 * math.sin(t * math.tau)) @ r[BI["Head"]]
        return edit

    def bend(rot, deg):
        for i in upper:
            rot[i] = rx(deg) @ rot[i]  # +X rotation tips +Z toward -Y: forward

    def phone(r, p, t):
        arm_to(r, "R", (-0.12, -0.28, -0.95), (0.42, -0.72, 0.55))
        for n, d in (("Neck", 14), ("Head", 30)):
            r[BI[n]] = rx(d) @ r[BI[n]]

    def lean(r, p, t):
        bend(r, 22)
        r[BI["Head"]] = rx(-12) @ r[BI["Head"]]
        arm_to(r, "R", (-0.12, -0.62, -0.78), (0.62, -0.78, 0.02))
        arm_to(r, "L", (0.12, -0.62, -0.78), (-0.55, -0.83, -0.02))

    def umbrella(r, p, t):
        arm_to(r, "R", (-0.16, -0.16, -0.97), (0.10, -0.55, 0.83))

    def play(r, p, t):
        strum = math.sin(t * math.tau * 4) * 0.14
        arm_to(r, "R", (-0.30, -0.10, -0.95), (0.62, -0.72, -0.18 + strum))
        arm_to(r, "L", (0.50, -0.22, -0.84), (0.20, -0.86, 0.46))
        r[BI["Head"]] = rx(10) @ rz(8) @ r[BI["Head"]]

    clips["walk"] = compose("walk", 24, walk)
    clips["umbrella"] = compose("walk", 24, umbrella)
    clips["lean"] = compose("idle", 16, lean)
    clips["play"] = compose("idle", 32, play)
    clips["idle"] = compose("idle", 16, shift(1, 0.045))
    clips["talk"] = compose("talk", 32, shift(-1, 0.038))
    clips["phone"] = compose("idle", 16, phone)


# ---------------------------------------------------------------- the figures
def load_figure(name):
    reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
    joints = {n: np.array(arm.matrix_world @ arm.data.bones[n].head_local) for n in NAMES}
    for m in list(body.modifiers):
        body.modifiers.remove(m)
    w = body.matrix_world.copy()
    body.parent = None
    body.data.transform(w)
    body.matrix_world = Matrix()
    return body, joints


def decimated(body, neck_z, body_tris, head_tris):
    """A copy with head and body thinned separately, so faces keep their share."""
    out = []
    for head, target in ((False, body_tris), (True, head_tris)):
        o = body.copy()
        o.data = body.data.copy()
        bpy.context.collection.objects.link(o)
        bm = __import__("bmesh").new()
        bm.from_mesh(o.data)
        drop = [f for f in bm.faces if (f.calc_center_median().z > neck_z) != head]
        __import__("bmesh").ops.delete(bm, geom=drop, context="FACES")
        __import__("bmesh").ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        __import__("bmesh").ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        have = len(o.data.polygons)
        if have > target:
            mod = o.modifiers.new("d", "DECIMATE")
            mod.ratio = target / have
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)
        out.append(o)
    return out


LAYERS = [np.ones((256, 256, 4), np.float32)]
LAYER_OF = {}


def layer_of(mat):
    """(texture layer, linear colour factor) of a material."""
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = bsdf.inputs["Base Color"]
    factor = list(col.default_value)[:3]
    if not col.is_linked:
        return 0, factor
    todo, img, factor = [col.links[0].from_node], None, [1.0, 1.0, 1.0]
    while todo:
        n = todo.pop()
        if n.type == "TEX_IMAGE":
            img = n.image
        for s in n.inputs:
            if s.is_linked:
                todo.append(s.links[0].from_node)
            elif s.type == "RGBA" and n.type in ("MIX", "MIX_RGB"):
                factor = list(s.default_value)[:3] if sum(s.default_value[:3]) not in (0.0, 1.5) else factor
    px = np.array(img.pixels[:], np.float32).reshape(img.size[1], img.size[0], 4)
    key = hash(px.tobytes())
    if key not in LAYER_OF:
        small = img.copy()
        small.scale(256, 256)
        LAYER_OF[key] = len(LAYERS)
        LAYERS.append(np.array(small.pixels[:], np.float32).reshape(256, 256, 4))
    return LAYER_OF[key], factor


TOPS = ("Flannel", "Hoodie", "Tee", "Stripe", "Jacket", "Puffer", "Dress", "Track")
SKIN = (0.80, 0.70, 0.64)  # the sources are studio-pale; warmer and lower so faces are not masks under the lamps


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def rays():
    out = []
    for i in range(24):
        z, a = 1 - (i + 0.5) / 24, i * 2.399963
        r = math.sqrt(1 - z * z)
        out.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    return out


RAYS = rays()


def occlusion(tree, p, n):
    q = n.to_track_quat("Z", "Y")
    hit = sum(1 for d in RAYS if tree.ray_cast(p + n * 0.004, q @ d, 0.22)[0] is not None)
    return 1.0 - 0.72 * hit / len(RAYS)


def extract(objs, tree, spec, neck_z):
    """Corner-welded vertices: position, normal, uv, linear colour, layer, part flag, two bones and weights."""
    _, _, legs, arms, top = spec
    verts, index, seen = [], [], {}
    cloth = [0.05, 0.03, 0.03]  # the top's average colour, for skin that shows below the neck of a shirt
    for o in objs:
        for m in o.data.materials:
            if m.name.split("_")[0] in TOPS:
                layer, factor = layer_of(m)
                cloth = [float(f) * float(c) for f, c in zip(factor, linear(LAYERS[layer][..., :3]).mean((0, 1)))]
    for o in objs:
        me = o.data
        groups = [g.name for g in o.vertex_groups]
        uv = me.uv_layers.active
        mats = [layer_of(m) for m in me.materials]
        names = [m.name for m in me.materials]
        ao = {}
        for poly in me.polygons:
            name = names[poly.material_index]
            layer, factor = mats[poly.material_index]
            for li in poly.loop_indices:
                vi = me.loops[li].vertex_index
                v = me.vertices[vi]
                w = sorted(((g.weight, BI[groups[g.group]]) for g in v.groups if g.weight > 0 and groups[g.group] in BI), reverse=True)[:2]
                w = w or [(1.0, 0)]
                if len(w) == 1:
                    w.append((0.0, w[0][1]))
                n = Vector(me.corner_normals[li].vector)
                co = v.co - v.normal * 0.014 if top and name.startswith("Skin") and "UpperLeg" in NAMES[w[0][1]] else v.co  # or the thighs poke through the thinned coat
                t = tuple(uv.data[li].uv) if uv and layer else (0.0, 0.0)
                if vi not in ao:
                    ao[vi] = occlusion(tree, v.co, v.normal)
                col, lay, flag = list(factor), layer, 0
                dom = NAMES[w[0][1]]
                kind = name.split("_")[0]
                if kind == "Skin":
                    covered = (dom in ("Spine", "Chest") or ("UpperArm" in dom and v.co.z > neck_z - 0.2 and abs(v.co.x) < 0.25)) and (v.co.z < neck_z - 0.02 or abs(v.co.x) > 0.062)  # buttoned up: only the neck shows
                    paint = arms if "Arm" in dom else legs if "Leg" in dom else None
                    paint = paint or (cloth if covered else None)
                    if paint:
                        col, lay, flag = list(paint), 0, 2 if "Leg" in dom else 1
                    else:
                        col = [c * t for c, t in zip(col, SKIN)]
                elif kind in ("Denim", "Jeans", "Jogger", "Cargo"):
                    flag = 2
                elif kind == "Face":
                    col = [c * t for c, t in zip(col, SKIN)]
                elif kind == "Hair":
                    col = [c * 0.6 for c in col]
                elif kind in TOPS:
                    flag = 1
                    if kind == "Dress" and top:
                        col, lay = list(top), 0
                rec = (*co, *n, *t, *[c * ao[vi] for c in col], lay, flag, w[0][1], w[1][1], w[0][0] / max(w[0][0] + w[1][0], 1e-6))
                key = tuple(round(x, 4) for x in rec)
                j = seen.get(key)
                if j is None:
                    j = seen[key] = len(verts)
                    verts.append(rec)
                index.append(j)
    return verts, index


class Prop:
    """Small rigid things carried by one bone, already in the aligned rest frame."""

    def __init__(self, verts, index, bone, flag):
        self.v, self.i, self.bone, self.flag = verts, index, BI[bone], flag

    def tri(self, a, b, c, col):
        a, b, c = Vector(a), Vector(b), Vector(c)
        n = (b - a).cross(c - a).normalized()
        for p in (a, b, c):
            self.i.append(len(self.v))
            self.v.append((*p, *n, 0, 0, *col, 0, self.flag, self.bone, self.bone, 1.0))

    def quad(self, a, b, c, d, col):
        self.tri(a, b, c, col)
        self.tri(a, c, d, col)


def box(p, c, sx, sy, sz, col):
    c = Vector(c)
    v = [c + Vector((x * sx, y * sy, z * sz)) / 2 for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
    for f in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
        p.quad(v[f[0]], v[f[1]], v[f[2]], v[f[3]], col)


def props(verts, index, fk, clips, lod):
    """Phone (flag 3), umbrella (4), long-necked lute (5). fk(clip, frame) gives (joint positions, rotations) of this figure."""
    rest = fk(None, 0)[0]

    def local(clip, bone, world):  # world point in a posed frame -> the bone's rest frame
        pos, rot = fk(clip, 0)
        i = BI[bone]
        return Vector(rest[i] + rot[i].T @ (np.array(world) - pos[i]))

    pos, rot = fk("phone", 0)
    h = pos[BI["Hand_R"]] + rot[BI["Hand_R"]] @ np.array((0.0, 0.0, -0.09))
    p = Prop(verts, index, "Hand_R", 3)
    c = Vector(h) + Vector((0.02, -0.025, 0.03))
    corners = [c + Vector((x * 0.04, z * 0.035, z * 0.072)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    a = [local("phone", "Hand_R", q) for q in corners]
    p.quad(a[0], a[1], a[2], a[3], (0.008, 0.008, 0.010))
    b = [local("phone", "Hand_R", q + Vector((0, 0.008, -0.004))) for q in corners]
    p.quad(b[0], b[1], b[2], b[3], (-1.0, -1.0, -1.0))  # negative colour: the lit screen, toward the face

    pos, rot = fk("umbrella", 0)
    h = Vector(pos[BI["Hand_R"]] + rot[BI["Hand_R"]] @ np.array((0.0, 0.0, -0.07)))
    p = Prop(verts, index, "Chest", 4)
    head = Vector(pos[BI["Head"]])
    apex = Vector((h.x * 0.45, h.y, head.z + 0.56))
    L = lambda q: local("umbrella", "Chest", q)
    seg = 10 if lod == 0 else 6
    rim = [apex + Vector((math.cos(k / seg * math.tau) * 0.58, math.sin(k / seg * math.tau) * 0.58, -0.22)) for k in range(seg)]
    mid = [apex + Vector((math.cos(k / seg * math.tau) * 0.34, math.sin(k / seg * math.tau) * 0.34, -0.065)) for k in range(seg)]
    for k in range(seg):
        j = (k + 1) % seg
        shade = 1.0 if k % 2 else 0.72
        col = (0.030 * shade, 0.032 * shade, 0.040 * shade)
        p.tri(L(mid[k]), L(mid[j]), L(apex), col)
        p.quad(L(rim[k]), L(rim[j]), L(mid[j]), L(mid[k]), col)
    foot = h + Vector((0, 0, -0.10))
    for k in range(3):
        d0 = Vector((math.cos(k / 3 * math.tau), math.sin(k / 3 * math.tau), 0)) * 0.009
        d1 = Vector((math.cos((k + 1) / 3 * math.tau), math.sin((k + 1) / 3 * math.tau), 0)) * 0.009
        p.quad(L(foot + d0), L(foot + d1), L(apex + d1), L(apex + d0), (0.10, 0.10, 0.11))

    pos, rot = fk("play", 0)
    belly = Vector(pos[BI["Spine"]]) + Vector((-0.09, -0.21, 0.02))
    nut = Vector(pos[BI["Hand_L"]]) + Vector((0.02, -0.04, -0.02))
    p = Prop(verts, index, "Chest", 5)
    L = lambda q: local("play", "Chest", q)
    axis = (nut - belly).normalized()
    side = axis.cross(Vector((0, -1, 0))).normalized()
    wood, dark = (0.19, 0.075, 0.022), (0.045, 0.018, 0.008)
    seg = 12 if lod == 0 else 6
    face = [belly + side * math.cos(k / seg * math.tau) * 0.13 + axis * math.sin(k / seg * math.tau) * 0.17 for k in range(seg)]
    back = belly + Vector((0, 0.10, 0))
    for k in range(seg):
        j = (k + 1) % seg
        p.tri(L(face[k]), L(face[j]), L(belly + Vector((0, -0.012, 0))), wood)
        p.tri(L(face[j]), L(face[k]), L(back), dark)
    w = side * 0.018
    a, b = belly + axis * 0.13 + Vector((0, -0.02, 0)), nut + axis * 0.12
    p.quad(L(a - w), L(a + w), L(b + w), L(b - w), dark)
    p.quad(L(b - w * 1.9), L(b + w * 1.9), L(b + axis * 0.09 + w * 1.6), L(b + axis * 0.09 - w * 1.6), wood)


def three(a):
    """Blender (facing -Y, Z up) -> three.js (facing -Z, Y up)."""
    return np.stack([-a[..., 0], a[..., 2], a[..., 1]], -1)


def main():
    clips, ref = load_clips()
    poses(clips, ref)
    order = ["walk", "idle", "talk", "sit", "sittalk", "phone", "lean", "umbrella", "play"]
    total = sum(len(clips[c][0]) for c in order)
    bat = np.zeros((len(FIGURES), total, len(BONES), 3, 4))
    lods = [[], []]
    meta = {"bones": len(BONES), "frames": total, "clips": {}, "stride": [], "figures": [f[0] for f in FIGURES]}
    f = 0
    for c in order:
        meta["clips"][c] = [f, len(clips[c][0]), round(clips[c][2], 3)]
        f += len(clips[c][0])
    for k, spec in enumerate(FIGURES):
        body, joints = load_figure(spec[0])
        co = np.array([v.co for v in body.data.vertices])
        h0 = co[:, 2].max() - co[:, 2].min()
        scale, z0 = spec[1] / h0, co[:, 2].min()
        body.data.transform(Matrix.Scale(scale, 4) @ Matrix.Translation((0, 0, -z0)))
        joints = {n: (p - (0, 0, z0)) * scale for n, p in joints.items()}
        # align the figure's A pose with the mannequin's arms-down pose
        align = np.array([np.eye(3)] * len(BONES))
        for n, c in CHILD.items():
            align[BI[n]] = rot_to(joints[c] - joints[n], ref[c] - ref[n])
        for s in "LR":
            align[BI["Hand_" + s]] = align[BI["LowerArm_" + s]]
        j0 = np.array([joints[n] for n in NAMES])

        def chain(rot, hips, base):  # joint positions when every bone is turned by rot around its parent's frame
            pos = np.empty_like(base)
            pos[0] = base[0] + hips
            for i in range(1, len(BONES)):
                q = PARENT[i]
                pos[i] = pos[q] + rot[q] @ (base[i] - base[q])
            return pos

        a_pos = chain(align, np.zeros(3), j0)
        neck = joints["Neck"][2]
        parts = [decimated(body, neck, 2500, 900), decimated(body, neck, 340, 90)]
        bm = __import__("bmesh").new()
        bm.from_mesh(body.data)
        tree = BVHTree.FromBMesh(bm)
        data = [extract(p, tree, spec, neck) for p in parts]
        bm.free()
        # apply the alignment with the figure's own weights
        for li, (verts, index) in enumerate(data):
            out = []
            for r in verts:
                p, n = np.array(r[0:3]), np.array(r[3:6])
                b0, b1, w = int(r[13]), int(r[14]), r[15]
                q = w * (a_pos[b0] + align[b0] @ (p - j0[b0])) + (1 - w) * (a_pos[b1] + align[b1] @ (p - j0[b1]))
                m = w * (align[b0] @ n) + (1 - w) * (align[b1] @ n)
                out.append((*q, *(m / (np.linalg.norm(m) or 1)), *r[6:]))
            data[li] = (out, index)
        low = min(r[2] for r in data[0][0])
        a_pos[:, 2] -= low
        data = [([(r[0], r[1], r[2] - low, *r[3:]) for r in v], i) for v, i in data]
        hip = a_pos[0][2] / ref["Hips"][2]

        def fk(clip, frame):
            if clip is None:
                return a_pos, np.array([np.eye(3)] * len(BONES))
            rot, hips, _ = clips[clip]
            return chain(rot[frame], hips[frame] * hip, a_pos), rot[frame]

        for li, (verts, index) in enumerate(data):
            props(verts, index, fk, clips, li)
            lods[li].append((verts, index))
        feet = [BI["Foot_L"], BI["Foot_R"]]
        for c in order:
            start, n, _ = meta["clips"][c]
            poss = [fk(c, i) for i in range(n)]
            if c.startswith("sit"):  # hips on a chair seat
                lift = np.array([0, 0, 0.57 - np.mean([p[0][0][2] for p in poss])])
            else:  # the lower sole stays on the ground over the whole clip
                lift = np.array([0, 0, a_pos[feet[0]][2] - min(p[0][i][2] for p in poss for i in feet)])
            for i, (pos, rot) in enumerate(poss):
                for b in range(len(BONES)):
                    # skin matrix in three.js space: v' = M v + t
                    M = three(three(rot[b]).T).T
                    bat[k, start + i, b, :, :3] = M
                    bat[k, start + i, b, :, 3] = three(pos[b] + lift) - M @ three(a_pos[b])
        # ground covered in one walk cycle: how far the planted foot travels backward
        walk = [fk("walk", i)[0] for i in range(24)]
        dist = 0.0
        for i in range(24):
            a, b = walk[i], walk[(i + 1) % 24]
            foot = min(feet, key=lambda j: a[j][2] + b[j][2])
            dist += max(0.0, b[foot][1] - a[foot][1])  # facing -Y, so backward is +Y
        meta["stride"].append(round(float(dist), 3))
        print("[people] %s verts %s tris %s stride %.2f" % (spec[0], [len(l[-1][0]) for l in lods], [len(l[-1][1]) // 3 for l in lods], dist))

    blobs, meta["lods"] = [], []
    for li in range(2):
        nv = max(len(v) for v, _ in lods[li])
        nt = max(len(i) // 3 for _, i in lods[li])
        assert nv < 65536
        vt = np.zeros((len(FIGURES), nv, 16), np.float32)
        it = np.zeros((len(FIGURES), nt * 3), np.uint16)
        for k, (verts, index) in enumerate(lods[li]):
            a = np.array(verts, np.float32)
            p, n = three(a[:, 0:3]), three(a[:, 3:6])
            uv, col, layer, flag, b0, b1, w = a[:, 6:8], a[:, 8:11], a[:, 11], a[:, 12], a[:, 13], a[:, 14], a[:, 15]
            vt[k, :len(a)] = np.column_stack([p, b0, n, b1, uv[:, 0], uv[:, 1], w, layer, col, flag])
            it[k, :len(index)] = index
        meta["lods"].append({"verts": nv, "tris": nt})
        blobs += [vt.astype(np.float16).tobytes(), it.tobytes()]
    blobs.append(bat.astype(np.float16).tobytes())
    meta["layers"] = len(LAYERS)
    meta["bytes"] = [len(b) for b in blobs]
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "people.bin"), "wb") as fh:
        fh.write(b"".join(blobs))
    with open(os.path.join(OUT, "people.json"), "w") as fh:
        json.dump(meta, fh, separators=(",", ":"))
    # texture layers as one vertical strip (rows bottom-up, so layer 0 is at the bottom of the picture)
    strip = bpy.data.images.new("strip", 256, 256 * len(LAYERS), alpha=True)
    strip.pixels = np.concatenate(LAYERS, 0).ravel().tolist()
    strip.filepath_raw = os.path.join(OUT, "people.webp")
    strip.file_format = "WEBP"
    strip.save(quality=82)
    print("[people] bin %d bytes, %d layers, lods %s" % (sum(meta["bytes"]), len(LAYERS), meta["lods"]))


main()
