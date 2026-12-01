"""LOD3 (very far, about 2k triangles, 3 materials) of one car, made from its shipped LOD2 GLB. The LOD0-2 files are
not touched. Run (Blender, headless):
  blender.exe -b --factory-startup -P assets_src/pipeline/make_lod3.py -- <car_lod2.glb> <car_lod3.glb> [--tris=2200]

Materials: M_Paint stays, glass and every lamp become M_Glass, everything else (trim, tyres) becomes M_Trim with a
dark vertex colour on parts that had none (the engine paints M_Trim by vertex colour). Node names, origins and the
wheel pivots of LOD2 stay, so CarVisual drives the LOD3 wheels like any other LOD. Each node is collapse-decimated
to a share of the budget; the wheels get a fixed small budget.
"""
import json
import struct
import sys

import bpy

KEEP_PAINT = "M_Paint"
GLASS = ("M_Glass", "M_Lens", "M_LightFront", "M_LightRear")
WHEEL_TRIS = 90
DARK = (0.02, 0.02, 0.02, 1.0)


def glb_copyright(path):
    with open(path, "rb") as fh:
        fh.read(12)
        n, _t = struct.unpack("<II", fh.read(8))
        meta = json.loads(fh.read(n))
    return meta.get("asset", {}).get("copyright", "")


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def get_mat(name):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
    return m


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    src, dst = argv[0], argv[1]
    budget = 2200
    for a in argv[2:]:
        if a.startswith("--tris="):
            budget = int(a[7:])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    paint, glass, trim = get_mat(KEEP_PAINT), get_mat("M_Glass"), get_mat("M_Trim")
    for ob in meshes:
        old = [s.material.name if s.material else "" for s in ob.material_slots]
        had_colour = len(ob.data.color_attributes) > 0
        for s, name in zip(ob.material_slots, old):
            s.material = paint if name == KEEP_PAINT else (glass if name in GLASS else trim)
        if ob.name.startswith("wheel_") and had_colour:  # LOD2 wheels carry white (tyre) and rim shades: the folded wheel is one dark part
            for attr in ob.data.color_attributes:
                for d in attr.data:
                    d.color = DARK
        elif any(s.material == trim for s in ob.material_slots) and not had_colour:
            attr = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
            for d in attr.data:
                d.color = DARK
            ob.data.color_attributes.active_color = attr
            ob.data.color_attributes.render_color_index = ob.data.color_attributes.find(attr.name)
    for m in list(bpy.data.materials):
        if m not in (paint, glass, trim):
            bpy.data.materials.remove(m)
    wheels = [o for o in meshes if o.name.startswith("wheel_")]
    col = [o for o in meshes if o.name.startswith("col_")]
    rest = [o for o in meshes if o not in wheels and o not in col]
    rest_tris = sum(tris(o) for o in rest)
    wheel_budget = sum(min(WHEEL_TRIS, tris(o)) for o in wheels)
    ratio = min(1.0, max(0.05, (budget - wheel_budget) / max(rest_tris, 1)))
    lo, hi = [1e9] * 3, [-1e9] * 3  # LOD2 box: decimation may not push a vertex beyond it (the LOD0 box test)
    for ob in rest + wheels:
        for v in ob.data.vertices:
            w = ob.matrix_world @ v.co
            for k in range(3):
                lo[k], hi[k] = min(lo[k], w[k]), max(hi[k], w[k])
    for ob in meshes:
        if ob in col:
            continue
        r = ratio if ob in rest else min(1.0, WHEEL_TRIS / max(tris(ob), 1))
        if r >= 1.0:
            continue
        bpy.context.view_layer.objects.active = ob
        mod = ob.modifiers.new("lod3", "DECIMATE")
        mod.ratio = r
        bpy.ops.object.modifier_apply(modifier=mod.name)
        inv = ob.matrix_world.inverted()
        for v in ob.data.vertices:
            w = ob.matrix_world @ v.co
            v.co = inv @ type(w)([min(max(w[k], lo[k]), hi[k]) for k in range(3)])
    total = sum(tris(o) for o in meshes)
    used = sorted({s.material.name for o in meshes for s in o.material_slots if s.material})
    print("LOD3 tris=%d materials=%s" % (total, used))
    bpy.ops.object.select_all(action="DESELECT")
    for ob in bpy.data.objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=dst, export_format="GLB", use_selection=True, export_copyright=glb_copyright(src),
        export_materials="EXPORT", export_extras=False, export_apply=False, export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORTED", dst)


main()
