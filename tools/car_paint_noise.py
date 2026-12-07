"""Paint normal noise of a car LOD0 in Blender: stored normals vs plain smooth normals vs face dihedral (geometry).
blender -b --factory-startup --python tools/car_paint_noise.py -- <car_lod0.glb>
Car quality round diagnosis, docs/superpowers/plans/2026-12-07-car-and-road-quality.md (Task 1)."""
import bpy, sys, math, bmesh
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=argv[0])
COSP = math.cos(math.radians(30))
def p99(v):
    v = sorted(v); return v[min(len(v)-1, int(len(v)*0.99))] if v else -1
def noise_of(me, loopn):
    # per corner: angle to mean of neighbour corners (same face's other corners) within panel; mirrors the GDScript metric
    out = []
    for p in me.polygons:
        if not me.materials or not me.materials[p.material_index].name.startswith("M_Paint"): continue
        ls = list(p.loop_indices)
        for i, li in enumerate(ls):
            acc = Vector()
            for lj in ls:
                if lj != li and loopn[li].dot(loopn[lj]) >= COSP: acc += loopn[lj]
            if acc.length > 0: out.append(math.degrees(loopn[li].angle(acc.normalized())))
    return out
for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
    me = o.data
    if not any(m and m.name.startswith("M_Paint") for m in me.materials): continue
    stored = [Vector(c.vector) for c in me.corner_normals]
    a = p99(noise_of(me, stored))
    # plain smooth: weld by position, area-weighted vertex normals, crease split at 30 deg via auto smooth
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001); bm.to_mesh(me); bm.free()
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for p in me.polygons: p.use_smooth = True
    for e in me.edges: e.use_edge_sharp = False
    bm = bmesh.new(); bm.from_mesh(me)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.link_faces[0].normal.length > 0 and e.link_faces[1].normal.length > 0 and e.link_faces[0].normal.angle(e.link_faces[1].normal) > math.radians(30): e.smooth = False
    bm.to_mesh(me); bm.free()
    plain = [Vector(c.vector) for c in me.corner_normals]
    b = p99(noise_of(me, plain))
    # face-normal flatness: angle between adjacent paint faces (geometry waviness, normal-independent)
    bm = bmesh.new(); bm.from_mesh(me); fa = []
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.link_faces[0].normal.length > 0 and e.link_faces[1].normal.length > 0:
            ang = math.degrees(e.link_faces[0].normal.angle(e.link_faces[1].normal))
            if ang < 30: fa.append(ang)
    print("NOISE", o.name, "stored_p99 %.1f plain_smooth_p99 %.1f face_dihedral_p99 %.1f p50 %.1f" % (a, b, p99(fa), sorted(fa)[len(fa)//2]))
