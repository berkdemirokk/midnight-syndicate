"""Taksim crowd impostor cards: render the eight rigged vinish.dev people (CC BY 4.0, already in the project:
assets_src/third_party/vinish_env/*.glb, each with Idle/Walk/Run) to sprite cells, 8 view angles x 8 frames
(6 walk frames over one stride cycle + 2 idle frames).

Blender 5.3:  blender -b --factory-startup -P build_crowd_cards.py -- <out_dir> [--test]
Writes <out_dir>/p<person>_f<frame>_a<angle>.png at 128 x 256 (2 x the atlas cell); pack_crowd_atlas.py
packs and downsizes them. Angle a = the camera seen from the person, a * 45 degrees counter-clockwise from the
person's front (seen from above). The cell is 1.0 m wide and 2.0 m tall, feet at the bottom edge."""
import bpy, math, os, sys
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
TEST = "--test" in ARGS
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
SRC = os.path.join(REPO, "assets_src", "third_party", "vinish_env")
PEOPLE = ["man-in-hoodie", "woman-in-summer-dress", "man-in-flannel-shirt", "woman-in-denim-jacket",
          "man-with-backpack", "woman-in-puffer-jacket", "man-in-shorts-and-cap", "woman-in-tracksuit"]
FRONT_YAW = 0.0  # rotation (radians, about Z) that turns the imported person to face the camera at angle 0
W, H = 128, 256
WALK_FRAMES = 6


def setup_scene():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.78, 0.78, 0.8, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 1.6
    sun.data.angle = math.radians(30)
    sun.rotation_euler = (math.radians(35), 0.0, math.radians(20))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.0
    el = math.radians(4.0)
    cam.location = (0.0, -12.0 * math.cos(el), 0.98 + 12.0 * math.sin(el))
    cam.rotation_euler = (math.pi / 2 - el, 0.0, 0.0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc


def load_person(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    arm = [o for o in new if o.type == "ARMATURE"][0]
    for o in new:  # the icosphere helper is not part of the person
        if o.type == "MESH" and len(o.data.polygons) < 500:
            o.hide_render = True
    root = bpy.data.objects.new("root_" + name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    return root, arm, new


def unload(objs, root):
    for o in objs + [root]:
        bpy.data.objects.remove(o, do_unlink=True)


def render_person(sc, pi, name):
    root, arm, objs = load_person(name)
    acts = {a.name: a for a in bpy.data.actions}
    walk, idle = acts["Walk"], acts["Idle"]
    frames = [(walk, walk.frame_range[0] + (walk.frame_range[1] - walk.frame_range[0]) * k / WALK_FRAMES)
              for k in range(WALK_FRAMES)]
    frames += [(idle, idle.frame_range[0]), (idle, idle.frame_range[0] + 48.0)]
    angles = range(8) if not TEST else (0, 2, 4, 6)
    for fi, (act, f) in enumerate(frames if not TEST else frames[:1]):
        arm.animation_data.action = act
        sc.frame_set(int(f), subframe=f - int(f))
        for a in angles:
            # The camera looks along +Y; turning the person by -a*45 deg shows it from angle a.
            root.rotation_euler = (0.0, 0.0, FRONT_YAW - math.radians(45.0 * a))
            sc.render.filepath = os.path.join(OUT, "p%d_f%d_a%d.png" % (pi, fi, a))
            bpy.ops.render.render(write_still=True)
    # actions stay in bpy.data; drop them so the next person's names are clean
    unload(objs, root)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
sc = setup_scene()
for pi, name in enumerate(PEOPLE if not TEST else PEOPLE[:1]):
    render_person(sc, pi, name)
print("CROWD_CARDS_DONE", OUT)
