"""Istanbul Bogaz land-side cafe terrace and promenade props (Blender 5.3, deterministic, procedural, no downloads).

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_bogaz_real.py

Frame (Godot-ready, Y up): X along the road (race direction), +Z landward (toward the shops), origin on the ground.
Blender authoring: Blender X = Godot X, Blender Z = Godot Y, Blender -Y = Godot +Z (landward). The glTF exporter
(export_yup) performs that mapping, so the Godot side sees +Z landward, matching the bogaz waterfront kit.

Output: assets_src/world/props_real/bogaz/out/*.glb, copied by hand (or by the asset factory) to
game/assets/world/props_real/bogaz/. Each file has one surface per material name.
  bogaz_cafe_awning.glb   3.6 m deep red canvas canopy on four iron posts, 6 m wide
  bogaz_cafe_set.glb      round bistro table with two chairs, one piece (instanced)
  bogaz_flower_box.glb    stone trough with pink and white bloom and leaves (1.2 m)
  bogaz_lantern_post.glb  period lantern on an iron post, emissive glass (2.7 m)
"""
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

COLOURS = {
    "M_Awning": ((0.42, 0.03, 0.03, 1.0), 0.78, 0.0),
    "M_Iron": ((0.035, 0.035, 0.04, 1.0), 0.5, 0.0),
    "M_Wood": ((0.22, 0.11, 0.05, 1.0), 0.6, 0.0),
    "M_Stone": ((0.5, 0.47, 0.42, 1.0), 0.85, 0.0),
    "M_Soil": ((0.07, 0.05, 0.035, 1.0), 0.95, 0.0),
    "M_Leaf": ((0.05, 0.16, 0.05, 1.0), 0.7, 0.0),
    "M_Bloom": ((0.78, 0.3, 0.45, 1.0), 0.6, 0.0),
    "M_Bloom_White": ((0.82, 0.8, 0.76, 1.0), 0.6, 0.0),
    "M_Lamp": ((1.0, 0.62, 0.25, 1.0), 0.3, 6.0),
}


def make_material(name):
    colour, rough, emit = COLOURS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = colour
    bsdf.inputs["Roughness"].default_value = rough
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = colour
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = colour
    return m


def part(kind, mat, loc, scale=(1, 1, 1), rot=(0, 0, 0), **kw):
    """Creates one primitive at loc (Blender coords) with the named material, returns the object."""
    if kind == "box":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=kw.get("verts", 8), radius=kw.get("r", 0.05), depth=kw.get("h", 1.0), location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=kw.get("verts", 4), radius1=kw.get("r", 0.2), depth=kw.get("h", 0.3), location=loc)
    elif kind == "ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=kw.get("r", 0.1), location=loc)
    ob = bpy.context.active_object
    ob.scale = scale
    ob.rotation_euler = rot
    ob.data.materials.append(bpy.data.materials[mat])
    return ob


def join_all(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    ## bake the active part's origin and tilt into the vertices: the game places the mesh with no node transform
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def export(ob, file_name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    path = os.path.join(OUT, file_name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_image_format="NONE", export_materials="EXPORT",
                              export_cameras=False, export_lights=False, export_extras=False)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("[bogaz_real] %s tris~%d surfaces=%d" % (file_name, tris, len(ob.data.materials)))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for n in COLOURS:
        make_material(n)


def awning():
    # Blender: Y = -landward. Canopy 6 m wide (X), 3.6 m deep (landward), tilted down toward the street edge.
    parts = []
    parts.append(part("box", "M_Awning", (0, -1.8, 2.66), (6.0, 3.6, 0.05), rot=(0.12, 0, 0)))  # canopy slab
    parts.append(part("box", "M_Awning", (0, -3.66, 2.25), (6.0, 0.05, 0.8)))  # valance, front edge
    for x in (-2.9, 2.9):
        parts.append(part("cyl", "M_Iron", (x, -0.25, 1.35), h=2.7, r=0.035, verts=6))
        parts.append(part("cyl", "M_Iron", (x, -3.5, 1.35), h=2.7, r=0.035, verts=6))
    parts.append(part("box", "M_Iron", (0, -3.5, 2.6), (6.0, 0.06, 0.06)))  # front rail
    return join_all(parts, "bogaz_cafe_awning")


def chair(y, facing):
    """A bistro chair at Blender y, back toward -facing (the back rests away from the table)."""
    p = []
    p.append(part("box", "M_Wood", (0, y, 0.46), (0.42, 0.42, 0.04)))  # seat
    p.append(part("box", "M_Iron", (0, y + facing * 0.2, 0.72), (0.42, 0.03, 0.5)))  # back
    for dx in (-0.18, 0.18):
        for dy in (-0.18, 0.18):
            p.append(part("cyl", "M_Iron", (dx, y + dy, 0.22), h=0.44, r=0.018, verts=5))
    return p


def cafe_set():
    p = []
    p.append(part("cyl", "M_Wood", (0, 0, 0.75), h=0.04, r=0.4, verts=12))  # table top
    p.append(part("cyl", "M_Iron", (0, 0, 0.37), h=0.72, r=0.045, verts=6))  # pedestal
    p.append(part("cyl", "M_Iron", (0, 0, 0.012), h=0.024, r=0.26, verts=12))  # foot
    p += chair(-0.85, -1.0)  # landward chair, back to the shops
    p += chair(0.85, 1.0)  # sea-side chair, back to the water
    return join_all(p, "bogaz_cafe_set")


def flower_box():
    p = []
    p.append(part("box", "M_Stone", (0, 0, 0.3), (1.2, 0.42, 0.6)))
    p.append(part("box", "M_Soil", (0, 0, 0.6), (1.14, 0.36, 0.04)))
    for i, x in enumerate((-0.45, -0.2, 0.05, 0.3, 0.5)):
        for j, (y, z) in enumerate(((0.02, 0.85), (-0.06, 0.98))):
            p.append(part("ball", "M_Leaf", (x + 0.05 * j, y, z), r=0.16))
            mat = "M_Bloom" if (i + j) % 3 else "M_Bloom_White"
            p.append(part("ball", mat, (x, y - 0.12, z + 0.07), r=0.075))
    return join_all(p, "bogaz_flower_box")


def lantern_post():
    p = []
    p.append(part("cyl", "M_Iron", (0, 0, 0.05), h=0.1, r=0.12, verts=8))  # base
    p.append(part("cyl", "M_Iron", (0, 0, 1.35), h=2.7, r=0.03, verts=6))  # post
    p.append(part("box", "M_Iron", (0, 0, 2.52), (0.26, 0.26, 0.03)))  # plate
    p.append(part("box", "M_Lamp", (0, 0, 2.7), (0.2, 0.2, 0.26)))  # lit glass
    p.append(part("cone", "M_Iron", (0, 0, 2.9), verts=4, r=0.19, h=0.2))  # hood
    return join_all(p, "bogaz_lantern_post")


def main():
    reset()
    export(awning(), "bogaz_cafe_awning.glb")
    export(cafe_set(), "bogaz_cafe_set.glb")
    export(flower_box(), "bogaz_flower_box.glb")
    export(lantern_post(), "bogaz_lantern_post.glb")


main()
