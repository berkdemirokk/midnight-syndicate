"""One identical studio rig for before/after car renders.

Usage:
  blender.exe --background --factory-startup --python render_studio.py -- <in.glb> <out_dir> <tag>

Writes <out_dir>/<tag>_<view>.png for the views:
  front, rear, side, front34, rear34, zebra (striped reflection), daylight, night, normals
The rig (camera positions, lights, floor, resolution, samples) is fixed here, so a before and an
after run differ only by the GLB they import.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

RES = (1280, 720)
SAMPLES = 48

VIEWS = {
    # name: (camera location, target, lens, world/light setup)
    "front": ((0.0, -11.5, 1.55), (0.0, 0.0, 0.62), 55, "studio"),
    "rear": ((0.0, 11.5, 1.55), (0.0, 0.0, 0.62), 55, "studio"),
    "side": ((11.8, 0.0, 1.35), (0.0, 0.0, 0.62), 55, "studio"),
    "front34": ((-7.6, -8.4, 3.1), (0.0, 0.0, 0.58), 55, "studio"),
    "rear34": ((7.6, 8.4, 3.1), (0.0, 0.0, 0.58), 55, "studio"),
    "zebra": ((-6.4, -9.2, 2.0), (0.0, 0.0, 0.6), 60, "zebra"),
    "daylight": ((-7.6, -8.4, 3.1), (0.0, 0.0, 0.58), 55, "day"),
    "night": ((-7.6, -8.4, 3.1), (0.0, 0.0, 0.58), 55, "night"),
    "normals": ((-7.6, -8.4, 3.1), (0.0, 0.0, 0.58), 55, "normals"),
}


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def add_floor():
    bpy.ops.mesh.primitive_plane_add(size=40.0, location=(0.0, 0.0, 0.0))
    plane = bpy.context.active_object
    mat = bpy.data.materials.new("FloorStudio")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.02, 0.02, 0.022, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.45
    bsdf.inputs["Metallic"].default_value = 0.0
    plane.data.materials.append(mat)
    return plane


def add_area(name, loc, rot, size, energy, color=(1, 1, 1)):
    light = bpy.data.lights.new(name, "AREA")
    light.energy = energy
    light.shape = "RECTANGLE"
    light.size = float(size[0])
    light.size_y = float(size[1])
    light.color = color
    obj = bpy.data.objects.new(name, light)
    obj.location = loc
    obj.rotation_euler = rot
    bpy.context.scene.collection.objects.link(obj)
    return obj


def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def setup_world(mode):
    world = bpy.data.worlds.new("W")
    bpy.context.scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
    if mode == "studio":
        bg.inputs["Color"].default_value = (0.05, 0.05, 0.06, 1.0)
        bg.inputs["Strength"].default_value = 1.0
    elif mode == "zebra":
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
        mul = nt.nodes.new("ShaderNodeMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = 55.0
        nt.links.new(sep.outputs["Z"], mul.inputs[0])
        sine = nt.nodes.new("ShaderNodeMath")
        sine.operation = "SINE"
        nt.links.new(mul.outputs[0], sine.inputs[0])
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.45
        ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1)
        ramp.color_ramp.elements[1].position = 0.55
        ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1)
        nt.links.new(sine.outputs[0], ramp.inputs[0])
        nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
        bg.inputs["Strength"].default_value = 2.0
    elif mode == "day":
        sky = nt.nodes.new("ShaderNodeTexSky")
        sky.sky_type = "NISHITA"
        sky.sun_elevation = math.radians(38)
        sky.sun_rotation = math.radians(210)
        nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
        bg.inputs["Strength"].default_value = 0.9
    elif mode == "night":
        bg.inputs["Color"].default_value = (0.004, 0.006, 0.014, 1.0)
        bg.inputs["Strength"].default_value = 1.0
    elif mode == "normals":
        bg.inputs["Color"].default_value = (0.02, 0.02, 0.02, 1.0)
        bg.inputs["Strength"].default_value = 1.0


def style_paint(mode):
    """Studio paint: M_Paint's base colour comes from vertex colour (white, the engine paints it).
    Give the body a dark blue so reflections and shading read; identical for before and after."""
    mat = bpy.data.materials.get("M_Paint")
    if mat is None:
        return
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf is None:
        return
    socket = bsdf.inputs["Base Color"]
    for link in list(socket.links):
        nt.links.remove(link)
    socket.default_value = (0.35, 0.06, 0.02, 1.0) if mode != "zebra" else (0.012, 0.04, 0.19, 1.0)
    glossy = mode == "zebra"
    bsdf.inputs["Metallic"].default_value = 0.6 if glossy else 0.1
    bsdf.inputs["Roughness"].default_value = 0.18 if glossy else 0.5
    for coat in ("Coat Weight", "Clearcoat"):
        if coat in bsdf.inputs:
            bsdf.inputs[coat].default_value = 0.35 if glossy else 0.0
    print("STYLE_PAINT applied to", mat.name, "base", tuple(socket.default_value))


def setup_lights(mode):
    if mode in ("studio", "zebra", "normals"):
        add_area("Key", (-4.0, -5.0, 5.0), (math.radians(52), 0, math.radians(-38)), (6, 4), 220)
        add_area("Fill", (5.0, -3.0, 3.0), (math.radians(70), 0, math.radians(60)), (5, 5), 70)
        add_area("Rim", (2.0, 6.0, 4.5), (math.radians(120), 0, math.radians(-170)), (6, 3), 140)
        add_area("Top", (0.0, 0.0, 7.0), (0, 0, 0), (8, 8), 55)
    elif mode == "day":
        sun = bpy.data.lights.new("Sun", "SUN")
        sun.energy = 4.0
        sun.angle = math.radians(2.0)
        sun.color = (1.0, 0.96, 0.9)
        obj = bpy.data.objects.new("Sun", sun)
        obj.rotation_euler = (math.radians(50), 0, math.radians(35))
        bpy.context.scene.collection.objects.link(obj)
    elif mode == "night":
        add_area("NeonA", (-4.5, -2.0, 2.5), (math.radians(75), 0, math.radians(-65)), (4, 1), 220, (0.25, 0.5, 1.0))
        add_area("NeonB", (4.5, 2.5, 2.2), (math.radians(70), 0, math.radians(115)), (4, 1), 260, (1.0, 0.3, 0.45))
        add_area("Street", (0.0, -6.0, 4.5), (math.radians(45), 0, math.radians(180)), (5, 2), 380, (1.0, 0.82, 0.6))
        add_area("Rim", (0.0, 6.0, 3.0), (math.radians(115), 0, 0), (6, 2), 300, (0.55, 0.65, 1.0))


def setup_render():
    sc = bpy.context.scene
    for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = engine
            break
        except TypeError:
            continue
    sc.render.resolution_x, sc.render.resolution_y = RES
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    ee = sc.eevee
    for attr, val in (("taa_render_samples", SAMPLES), ("use_raytracing", True), ("use_shadows", True)):
        if hasattr(ee, attr):
            try:
                setattr(ee, attr, val)
            except Exception:
                pass
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"


def setup_camera(view):
    loc, target, lens, _mode = VIEWS[view]
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = lens
    cam = bpy.data.objects.new("Cam", cam_data)
    cam.location = loc
    look_at(cam, target)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    return cam


def override_normals_material():
    """A flat emission of the shading normal, for the normals view."""
    mat = bpy.data.materials.new("NormalsView")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = (0.5, 0.5, 0.5)
    add = nt.nodes.new("ShaderNodeVectorMath")
    add.operation = "ADD"
    add.inputs[1].default_value = (0.5, 0.5, 0.5)
    nt.links.new(geo.outputs["Normal"], mul.inputs[0])
    nt.links.new(mul.outputs["Vector"], add.inputs[0])
    nt.links.new(add.outputs["Vector"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    src, outdir, tag = argv[0], argv[1], argv[2]
    outdir = os.path.abspath(outdir)
    only = argv[3].split(",") if len(argv) > 3 else None
    os.makedirs(outdir, exist_ok=True)
    for view, (loc, target, lens, mode) in VIEWS.items():
        if only and view not in only:
            continue
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=src)
        add_floor()
        setup_world(mode)
        setup_lights(mode)
        setup_render()
        cam = setup_camera(view)
        if mode != "normals":
            style_paint(mode)
        if mode == "normals":
            nm = override_normals_material()
            for obj in bpy.context.scene.objects:
                if obj.type == "MESH" and obj.name != "Plane":
                    obj.data.materials.clear()
                    obj.data.materials.append(nm)
        sc = bpy.context.scene
        sc.render.filepath = os.path.join(outdir, "%s_%s.png" % (tag, view))
        bpy.ops.render.render(write_still=True)
        print("RENDERED", sc.render.filepath)


if __name__ == "__main__":
    main()
