"""Neon Wharf street kit: crate stack, steam vent, neon totem, cable reel. Procedural, no downloads.

Run: "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python assets_src/world/kit_wharf/build_wharf.py
Writes LOD0 and LOD1 GLBs to game/assets/world/wharf_kit/ (Godot local +Z = Blender -Y = front of each prop).
Material names are the existing MaterialLibrary names (city_01 / kits materials.json): an unknown name renders magenta.
Units: metres, origin at the footing centre. Neon tubes are emissive meshes (glTF emissive factor, strength > 1).
"""
import math
import os

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "world", "wharf_kit")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough=0.6, metal=0.0, emit=None, strength=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = strength
    return m


def box(name, size, loc, m, bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        mod = o.modifiers.new("bev", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.materials.append(m)
    return o


def cyl(name, r, h, loc, m, verts=16, r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=(r if r2 is None else r2), depth=h, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    return o


def torus(name, major, minor, loc, m, segs=24, rings=8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_segments=segs, minor_segments=rings, major_radius=major,
                                     minor_radius=minor, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    return o


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    return o


def export(root_obj, fname):
    bpy.ops.object.select_all(action="DESELECT")
    root_obj.select_set(True)
    bpy.context.view_layer.objects.active = root_obj
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fname), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)


# --- pieces (lod 0 = full, lod 1 = fewer segments, no small parts) -------------------------------------

def crate_stack(lod):
    wood = mat("M_Wood_Planks", (0.42, 0.29, 0.16), 0.8)
    dark = mat("M_Wood_Dark", (0.25, 0.17, 0.10), 0.85)
    parts = []
    for ix, x in enumerate([-0.55, 0.55]):
        for iy, z in enumerate([0.5, 1.5]):
            for cz in [0.0]:
                parts.append(box(f"crate_{ix}{iy}", (1.0, 0.95, 0.9), (x, 0, z), wood, 0.04 if lod == 0 else 0.0))
    if lod == 0:
        for x in [-0.55, 0.55]:
            for z in [0.5, 1.5]:
                for sx in [-0.3, 0.0, 0.3]:
                    parts.append(box("slat", (0.06, 0.97, 0.92), (x + sx * 0.8, 0.0, z), dark, 0.0))
    parts.append(box("pallet", (2.3, 1.2, 0.12), (0, 0, 0.06), dark, 0.0))
    return join(parts, "prop_wharf_crate_stack")


def steam_vent(lod):
    steel = mat("M_Metal_Grey", (0.22, 0.23, 0.25), 0.45, 0.8)
    rust = mat("M_Metal_Rusty", (0.36, 0.22, 0.12), 0.75, 0.4)
    parts = [cyl("vent_base", 0.45, 0.5, (0, 0, 0.25), steel, 16 if lod == 0 else 8, 0.5)]
    parts.append(cyl("vent_stack", 0.22, 1.9, (0, 0, 1.45), rust, 16 if lod == 0 else 8, 0.2))
    parts.append(cyl("vent_cap", 0.3, 0.12, (0, 0, 2.47), steel, 16 if lod == 0 else 8))
    if lod == 0:
        parts.append(torus("vent_collar", 0.23, 0.035, (0, 0, 0.6), steel, 16, 6))
    return join(parts, "prop_wharf_steam_vent")


def neon_totem(lod):
    frame = mat("M_Metal_Dark", (0.08, 0.08, 0.10), 0.5, 0.7)
    magenta = mat("M_Neon_Magenta", (1.0, 0.15, 0.55), 0.3, 0.0, (1.0, 0.1, 0.5), 6.0)
    cyan = mat("M_Neon_Cyan", (0.1, 0.9, 1.0), 0.3, 0.0, (0.1, 0.9, 1.0), 6.0)
    segs = 24 if lod == 0 else 12
    parts = [box("post", (0.12, 0.12, 3.2), (0, 0, 1.6), frame, 0.0),
             box("panel", (0.9, 0.06, 1.6), (0, -0.06, 2.6), frame, 0.02)]
    # two neon loops on the front face (-Y), a tube per loop
    parts.append(torus("neon_loop_a", 0.32, 0.028, (0, -0.1, 2.85), magenta, segs, 6, (math.pi / 2, 0, 0)))
    parts.append(torus("neon_loop_b", 0.22, 0.028, (0, -0.1, 2.3), cyan, segs, 6, (math.pi / 2, 0, 0)))
    parts.append(box("neon_bar", (0.7, 0.03, 0.04), (0, -0.1, 2.6), magenta, 0.0))
    return join(parts, "prop_wharf_neon_totem")


def cable_reel(lod):
    wood = mat("M_Wood_Dark", (0.50, 0.36, 0.20), 0.85)
    cable = mat("M_Rubber", (0.10, 0.10, 0.10), 0.7)
    n = 16 if lod == 0 else 8
    parts = [cyl("reel_core", 0.42, 0.9, (0, 0, 0.5), cable, n, 0.42)]
    parts.append(cyl("reel_flange_a", 0.7, 0.06, (0, 0, 0.05), wood, n))
    parts.append(cyl("reel_flange_b", 0.7, 0.06, (0, 0, 0.95), wood, n))
    return join(parts, "prop_wharf_cable_reel")


PIECES = {
    "prop_wharf_crate_stack": crate_stack,
    "prop_wharf_steam_vent": steam_vent,
    "prop_wharf_neon_totem": neon_totem,
    "prop_wharf_cable_reel": cable_reel,
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in PIECES.items():
        for lod in (0, 1):
            reset()
            root = fn(lod)
            fname = name + ("" if lod == 0 else "_lod1") + ".glb"
            export(root, fname)
            print("WHARF wrote", fname, "tris", sum(len(p.data.polygons) for p in bpy.data.objects if p.type == "MESH"))


if __name__ == "__main__":
    main()
