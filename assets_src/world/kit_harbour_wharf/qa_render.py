"""QA renders of kit GLBs (towers or harbour): flat tint per M_ slot, window atlas for panes. Not shipped, preview only.

blender.exe --background --factory-startup --python qa_render.py -- <glb_dir> <out_png_dir> <id1,id2,...> [night]
Each id renders two views (street level three-quarter, and a 40 m back view) into <out_png_dir>/<id>_{street,wide}.png.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GLB_DIR, OUT_DIR, IDS = sys.argv[sys.argv.index("--") + 1], sys.argv[sys.argv.index("--") + 2], sys.argv[sys.argv.index("--") + 3].split(",")
NIGHT = "night" in sys.argv[sys.argv.index("--") + 4:]
ATLAS = os.path.join(HERE, "..", "kit_buildings", "out", "window_atlas_basecolor.png")
EMIT = os.path.join(HERE, "..", "kit_buildings", "out", "window_atlas_emissive.png")
TINT = {"M_Concrete_Smooth": "#8A8884", "M_Concrete_Stained": "#6E6A62", "M_Concrete_Panels": "#98968F", "M_Brick_Red": "#8A4A3A",
        "M_Brick_Dark": "#5A3A33", "M_Brick_Painted": "#D9D2C4", "M_Plaster_Clay": "#B08D6E", "M_Plaster_Beige": "#CDBFA5",
        "M_Plaster_Ochre": "#B9914F", "M_Plaster_Cream": "#E3D7BB", "M_Metal_Painted": "#3B4A5C", "M_Metal_Corrugated": "#8A8F96",
        "M_Metal_Rusty": "#7A5238", "M_Metal_Grey": "#6A6E73", "M_Metal_Dark": "#15171C", "M_Frame": "#2B2F38", "M_Roof_Bitumen": "#2A2A2C",
        "M_Roof_Tile": "#8A4A32", "M_Wood_Dark": "#3A2A1E", "M_SignBand": "#1A1E2A", "M_ShopGlass": "#27384C", "M_ShopInterior": "#6A4A30",
        "M_Aircraft_Red": "#FF3B30", "M_CeilingStrip": "#DDEBFF", "M_ImpostorAtlas": "#808080", "M_Facade_Tile": "#9A9A96"}


def srgb(h):
    h = h.lstrip("#")
    return [(int(h[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)] + [1.0]


def mat_for(m):
    name = m.name.split(".")[0]
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if name == "M_WindowAtlas":
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(ATLAS)
        nt.links.new(t.outputs[0], bsdf.inputs["Base Color"])
        e = nt.nodes.new("ShaderNodeTexImage")
        e.image = bpy.data.images.load(EMIT)
        nt.links.new(e.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 2.0 if NIGHT else 0.15
        bsdf.inputs["Roughness"].default_value = 0.15
    else:
        bsdf.inputs["Base Color"].default_value = srgb(TINT.get(name, "#808080"))
        if name in ("M_Aircraft_Red", "M_CeilingStrip"):
            bsdf.inputs["Emission Color"].default_value = srgb(TINT[name])
            bsdf.inputs["Emission Strength"].default_value = 4.0
        if name == "M_ShopGlass":
            bsdf.inputs["Emission Color"].default_value = srgb("#FFB36B")
            bsdf.inputs["Emission Strength"].default_value = 1.2 if NIGHT else 0.0
        if name.startswith("M_Metal"):
            bsdf.inputs["Metallic"].default_value = 0.4


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1280, 800
    w = bpy.data.worlds.new("w") if not sc.world else sc.world
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = srgb("#0B1020") if NIGHT else srgb("#9DB4D0")
    bg.inputs[1].default_value = 0.6 if NIGHT else 1.0
    for iid in IDS:
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(GLB_DIR, iid + ".glb"))
        for o in bpy.data.objects:
            if o.type == "MESH":
                n = o.name
                if "colonly" in n or n.startswith("LOD1") or n.startswith("LOD2"):
                    o.hide_render = True
                for s in o.material_slots:
                    if s.material:
                        mat_for(s.material)
        # ground
        bpy.ops.mesh.primitive_plane_add(size=300, location=(0, 0, -0.02))
        g = bpy.context.object
        gm = bpy.data.materials.new("gnd")
        gm.use_nodes = True
        gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = srgb("#303236")
        g.data.materials.append(gm)
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 1.2 if NIGHT else 4.0
        so = bpy.data.objects.new("sun", sun)
        so.rotation_euler = (math.radians(55), 0, math.radians(-35))
        sc.collection.objects.link(so)
        lod0 = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render and o.name != "Plane" and o.name != g.name]
        lo = Vector((1e9, 1e9, 1e9))
        hi = Vector((-1e9, -1e9, -1e9))
        for o in lod0:
            for c in o.bound_box:
                v = o.matrix_world @ Vector(c)
                lo = Vector((min(lo.x, v.x), min(lo.y, v.y), min(lo.z, v.z)))
                hi = Vector((max(hi.x, v.x), max(hi.y, v.y), max(hi.z, v.z)))
        H = hi.z
        cx, cy = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2
        cam = bpy.data.cameras.new("c")
        cam.lens = 24
        co = bpy.data.objects.new("c", cam)
        sc.collection.objects.link(co)
        sc.camera = co
        for tag, pos, tgt in (("street", Vector((cx + 28, lo.y - 22, 1.7)), Vector((cx - 6, cy, H * 0.45))),
                              ("wide", Vector((cx + max(60, H * 1.2), lo.y - max(80, H * 1.5), H * 0.4)), Vector((cx, cy, H * 0.45)))):
            co.location = pos
            d = tgt - pos
            co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(OUT_DIR, "%s_%s.png" % (iid, tag))
            bpy.ops.render.render(write_still=True)


main()
