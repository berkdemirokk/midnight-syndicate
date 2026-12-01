"""QA contact sheets of the Dolapdere props (Cycles on the CPU, day light; EEVEE needs a GPU this machine has not).
  blender --background --factory-startup --python render_props_dd.py
Reads props_out/*.glb, writes props_renders/{signs,workshop,walls_lane}.png (each a grid of small tiles). QA only: the game binds the real
CC0 textures; here every material is the flat colour the GLB carries."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.environ.get("DD_PROPS_OUT") or os.path.join(HERE, "props_out")
REN = os.environ.get("DD_PROPS_REN") or os.path.join(HERE, "props_renders")
os.makedirs(REN, exist_ok=True)
SAMPLES = int(os.environ.get("QA_SAMPLES", "24"))

SHEETS = {
    "workshop": (["prop_dd_tyre_stack_3.glb", "prop_dd_tyre_stack_5.glb", "prop_dd_tyre_stack_8.glb", "prop_dd_oil_drum_group.glb",
                  "prop_dd_parts_shelf.glb", "prop_dd_hand_cart.glb", "prop_dd_engine_block_pallet.glb"], 4, (0.5, -1.0, 0.45)),
    "walls_lane": (["prop_dd_retaining_wall_2m.glb", "prop_dd_retaining_wall_4m.glb", "prop_dd_stepped_lane.glb"], 2, None),
}


def scene(w, h):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.view_settings.view_transform = "Standard"
    wd = bpy.data.worlds.new("w")
    wd.use_nodes = True
    wd.node_tree.nodes["Background"].inputs["Color"].default_value = (0.42, 0.62, 0.92, 1)
    sc.world = wd
    s = bpy.data.lights.new("sun", "SUN")
    s.energy = 3.5
    ob = bpy.data.objects.new("sun", s)
    ob.rotation_euler = (math.radians(50), 0, math.radians(35))
    sc.collection.objects.link(ob)
    return sc


def ground(size=60.0, col=(0.18, 0.18, 0.19)):
    me = bpy.data.meshes.new("g")
    me.from_pydata([(-size, -size, 0), (size, -size, 0), (size, size, 0), (-size, size, 0)], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new("g", me)
    m = bpy.data.materials.new("g")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = list(col) + [1]
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(ob)


def bounds(objs):
    pts = []
    for o in objs:
        if o.type == "MESH":
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def tile(fn, path, w=480, h=360, view=None):
    sc = scene(w, h)
    ground()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, fn))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == "MESH" and ("colonly" in o.name or "LOD1" in o.name or "_lod1" in o.name):
            o.hide_render = True
    vis = [o for o in new if o.type == "MESH" and not o.hide_render]
    mn, mx = bounds(vis)
    c = (mn + mx) / 2
    r = max((mx - mn).length, 0.8)
    # props face -Y: look from the front, a little to the left and above
    d = r * 1.05
    eye = Vector((c.x - 0.45 * d, c.y - 0.85 * d, c.z + 0.35 * d + 0.4))
    cam = bpy.data.cameras.new("c")
    cam.lens = 32
    co = bpy.data.objects.new("c", cam)
    co.location = eye
    co.rotation_euler = (c - eye).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def sign_sheet(files, path):
    """All signs on one dark wall, as seen from the street (night-ish neon on a dark band, lit by the sun for the board only)."""
    sc = scene(1600, 1500)
    ground()
    sc.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.02, 0.03, 0.06, 1)
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6
    for o in bpy.data.objects:
        if o.type == "LIGHT":
            o.data.energy = 1.0
    wall = bpy.data.meshes.new("wall")
    wall.from_pydata([(-30, 0.02, 0), (30, 0.02, 0), (30, 0.02, 40), (-30, 0.02, 40)], [], [(0, 1, 2, 3)])
    wo = bpy.data.objects.new("wall", wall)
    m = bpy.data.materials.new("wall")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.08, 0.075, 0.07, 1)
    wall.materials.append(m)
    sc.collection.objects.link(wo)
    n = len(files)
    for i, fn in enumerate(files):
        row, col = divmod(i, 2)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, fn))
        for o in [o for o in bpy.data.objects if o not in before]:
            if o.type == "MESH" and ("LOD1" in o.name or "_lod1" in o.name):
                o.hide_render = True
            if o.parent is None:
                o.location = (-4.7 + col * 9.6, 0.0, 0.6 + (5 - row) * 1.55)
    cam = bpy.data.cameras.new("c")
    cam.lens = 40
    co = bpy.data.objects.new("c", cam)
    co.location = (0, -24.0, 6.2)
    co.rotation_euler = (Vector((0, 0, 5.9)) - Vector(co.location)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def sheet(tiles, cols, path):
    imgs = [bpy.data.images.load(t) for t in tiles]
    w, h = imgs[0].size
    rows = (len(imgs) + cols - 1) // cols
    out = np.ones((rows * h, cols * w, 4), np.float32) * 0.1
    for i, im in enumerate(imgs):
        a = np.array(im.pixels[:], np.float32).reshape(h, w, 4)
        r, c = divmod(i, cols)
        y0 = (rows - 1 - r) * h
        out[y0:y0 + h, c * w:(c + 1) * w] = a
    res = bpy.data.images.new("sheet", cols * w, rows * h)
    res.pixels.foreach_set(out.ravel())
    res.filepath_raw = path
    res.file_format = "PNG"
    res.save()


def main():
    which = [a for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else list(SHEETS) + ["signs"]
    for name in which:
        if name == "signs":
            files = sorted(f for f in os.listdir(SRC) if f.startswith("prop_sign_box_dd_") and not f.endswith("_lod1.glb"))
            sign_sheet(files, os.path.join(REN, "signs.png"))
            continue
        files, cols, _v = SHEETS[name]
        tiles = []
        for fn in files:
            p = os.path.join(REN, "tile_" + fn.replace(".glb", ".png"))
            tile(fn, p)
            tiles.append(p)
        sheet(tiles, cols, os.path.join(REN, name + ".png"))
        for p in tiles:
            os.remove(p)


main()
