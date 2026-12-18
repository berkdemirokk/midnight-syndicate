"""Adds one projector headlamp per side under the Strike's light blade, on the shipped LOD0 GLB in place.

The Firestorm source .blend that redesign.py edits is not on the build machine, so this works on the shipped mesh
(like pipeline/repaint_lod0.py). Per side: a dark M_Trim housing ring set on the body (raycast), a hot M_LightFront
core and a clear M_Glass cover dome. Every part joins an existing node and material (core -> lights_front, ring ->
trim, dome -> glass), so the LOD0 surface ratchet (test_car_validation) does not grow; LampGlow builds its halo and
beam from the lights_front vertices, so the halo takes in the projector. Mesh work only, no rendering.

Run (Blender, headless, one process):
  blender.exe -b --factory-startup -P assets_src/vehicles/redesign_firestorm/add_projectors.py
Refuses to run twice (lights_front must still have the shipped 240 vertices).
"""
import json
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
CAR = "kestrel_strike"
PATH = os.path.join(ROOT, "game", "assets", "vehicles", CAR, CAR + "_lod0.glb")
CFG = os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json")

X_BAND = (0.40, 0.64)   # |x| of the blade stretch the projector sits under, m
CENTRE_X = 0.52         # |x| of the projector centre
DROP = 0.035            # centre this far below the blade's lowest point in the band
FACE_FWD = 0.25         # small lean of the lens axis toward straight ahead (more would lift the bezel off the sloped nose)
R_CORE = 0.030
R_LENS = 0.036
R_BEZEL_IN = 0.036
R_BEZEL_OUT = 0.050
SEG = 24
PROUD = 0.004           # bezel off the paint
DOME_H = 0.014


def mat(name):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
    return m


def frame(p, n):
    """Matrix with local Z along n at p."""
    z = n.normalized()
    x = Vector((0, 0, 1)).cross(z)
    if x.length < 1e-4:
        x = Vector((1, 0, 0))
    x.normalize()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Identity(4), p


def ring(bm, m, p, r_in, r_out, z):
    inner, outer = [], []
    for i in range(SEG):
        a = 2 * math.pi * i / SEG
        c, s = math.cos(a), math.sin(a)
        inner.append(bm.verts.new(p + m @ Vector((c * r_in, s * r_in, z))))
        outer.append(bm.verts.new(p + m @ Vector((c * r_out, s * r_out, z - 0.002))))
    for i in range(SEG):
        j = (i + 1) % SEG
        bm.faces.new((outer[i], outer[j], inner[j], inner[i]))


def disc(bm, m, p, r, z, dome=0.0):
    rings = 3 if dome > 0 else 1
    centre = bm.verts.new(p + m @ Vector((0, 0, z + dome)))
    prev = None
    for k in range(rings, 0, -1):
        t = k / rings
        h = z + dome * (1.0 - t * t)
        cur = [bm.verts.new(p + m @ Vector((math.cos(2 * math.pi * i / SEG) * r * t, math.sin(2 * math.pi * i / SEG) * r * t, h))) for i in range(SEG)]
        if prev is not None:
            for i in range(SEG):
                j = (i + 1) % SEG
                bm.faces.new((prev[i], prev[j], cur[j], cur[i]))
        prev = cur
    for i in range(SEG):
        bm.faces.new((prev[i], prev[(i + 1) % SEG], centre))


def add_part(target, build, m_name):
    """Builds into a world-space bmesh, then appends to target (object-local) with its own material slot."""
    bm = bmesh.new()
    build(bm)
    inv = target.matrix_world.inverted()
    bm.transform(inv)
    me = target.data
    if m_name not in [m.name for m in me.materials if m]:
        me.materials.append(mat(m_name))
    idx = [m.name if m else "" for m in me.materials].index(m_name)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = True
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    bpy.data.meshes.remove(tmp)


def main():
    cfg = json.load(open(CFG, encoding="utf-8"))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=PATH)
    objs = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
    body, lights, trim, glass = objs["body"], objs["lights_front"], objs["trim"], objs["glass"]
    if len(lights.data.vertices) != 240:
        raise SystemExit("[projectors] lights_front has %d vertices, not the shipped 240: already applied?" % len(lights.data.vertices))
    deps = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(body, deps)
    inv_b = body.matrix_world.inverted()
    blade = [lights.matrix_world @ v.co for v in lights.data.vertices]
    # glTF +Z forward is Blender -Y; up is +Z
    for side in (-1.0, 1.0):
        band = [p for p in blade if X_BAND[0] <= side * p.x <= X_BAND[1]]
        z_lo = min(p.z for p in band)
        y_front = min(p.y for p in band)
        origin = inv_b @ Vector((side * CENTRE_X, y_front - 1.0, z_lo - DROP))
        hit, n, _, _ = bvh.ray_cast(origin, (inv_b.to_3x3() @ Vector((0, 1, 0))).normalized(), 3.0)
        if hit is None:
            raise SystemExit("[projectors] no body hit on side %g" % side)
        p = body.matrix_world @ hit
        n = (body.matrix_world.to_3x3() @ n).normalized()
        if n.y > 0:
            n = -n
        n = (n + Vector((0, -FACE_FWD, 0))).normalized()
        rot, _ = frame(p, n)
        m3 = rot.to_3x3()
        print("[projectors] blade low z %.3f" % z_lo)
        print("[projectors] side %+g at %s normal %s" % (side, tuple(round(c, 3) for c in p), tuple(round(c, 2) for c in n)))
        add_part(trim, lambda bm: ring(bm, m3, p, R_BEZEL_IN, R_BEZEL_OUT, PROUD + 0.003), "M_Trim")
        add_part(lights, lambda bm: disc(bm, m3, p, R_CORE, PROUD - 0.002), "M_LightFront")
        add_part(glass, lambda bm: disc(bm, m3, p, R_LENS, PROUD, DOME_H), "M_Glass")
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.data.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=PATH, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
        export_materials="EXPORT", export_extras=False, export_apply=False, export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print("[projectors] wrote", PATH)


main()
