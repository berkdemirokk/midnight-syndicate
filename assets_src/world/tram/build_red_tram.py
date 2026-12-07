"""Red heritage tram for the Taksim side spur: an original, simple model (no real operator livery or logos).

Run headless:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --python assets_src/world/tram/build_red_tram.py
Writes game/assets/world/props_real/tram/red_heritage_tram.glb. Units are metres; the front is -Z, the wheels touch y = 0.
Parts: crimson body with a brass pinstripe, dark glass band, dark green roof, windscreen, two bogies, pantograph.
The scheme is original (not a copy of any operator livery).
"""
import os
import bpy

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "world", "props_real", "tram", "red_heritage_tram.glb")


def material(name, rgb, rough=0.5, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


def box(name, centre, size, mat):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=centre)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    o.data.materials.append(mat)
    return o


bpy.ops.wm.read_factory_settings(use_empty=True)
red = material("Tram_Crimson", (0.42, 0.04, 0.09), 0.45)
brass = material("Tram_Brass", (0.75, 0.58, 0.22), 0.35, 0.6)
glass = material("Tram_Glass", (0.05, 0.07, 0.09), 0.08, 0.2)
black = material("Tram_Black", (0.02, 0.02, 0.02), 0.6)
grey = material("Tram_DarkGreenRoof", (0.06, 0.22, 0.16), 0.7)

L, W = 11.0, 2.4
parts = [
    ("lower_red", (0, 1.05, 0), (W, 1.1, L), red),
    ("stripe_brass", (0, 1.65, 0), (W + 0.02, 0.1, L + 0.02), brass),
    ("upper_crimson", (0, 2.325, 0), (W, 1.25, L), red),
    ("glass_band", (0, 2.3, 0), (W + 0.03, 0.6, L - 0.6), glass),
    ("roof", (0, 3.075, 0), (W - 0.2, 0.25, L - 0.6), grey),
    ("windscreen", (0, 2.3, -L / 2 - 0.01), (2.0, 1.0, 0.05), glass),
    ("bogie_front", (0, 0.25, -3.8), (2.0, 0.45, 1.0), black),
    ("bogie_rear", (0, 0.25, 3.8), (2.0, 0.45, 1.0), black),
    ("pantograph", (0, 3.9, 1.5), (0.05, 1.2, 0.05), black),
    ("pantograph_head", (0, 4.5, 1.5), (0.8, 0.05, 0.1), black),
]
for name, c, s, m in parts:
    box(name, c, s, m)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=False, export_apply=True)
print("wrote", OUT)
