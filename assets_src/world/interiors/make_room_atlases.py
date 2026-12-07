# Renders 8 simple shop-room atlases (512 px, 2x2 faces of 256 px: back wall TL, floor TR, ceiling BL, side wall BR).
# Run headless: blender.exe -b --factory-startup --python make_room_atlases.py -- <out_dir>
# Plain boxes, warm lamps and a few props. Original procedural geometry: no photos, no AI, no brands.
import bpy
import os
import sys
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.abspath("out")
os.makedirs(OUT, exist_ok=True)
FACE = 256  # atlas tile: the face plus a gutter ring on each side
GUTTER = 8  # replicated edge pixels around each face, so mip levels do not bleed across faces
CONTENT = FACE - 2 * GUTTER  # rendered face size
W, D, H = 4.0, 6.0, 3.2  # room: x in [-W/2, W/2], y in [0, D] (back wall at D), z up
ROOMS = ["cafe", "boutique", "bakery", "workshop", "office_lobby", "kiosk", "barber", "florist"]


def new_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 48
    s.cycles.use_denoising = True
    s.render.resolution_x = CONTENT
    s.render.resolution_y = CONTENT
    s.render.image_settings.file_format = "PNG"
    s.world = bpy.data.worlds.new("w")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.02, 0.015, 0.01, 1)
    return s


def mat(name, col, rough=0.8, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1)
    b.inputs["Roughness"].default_value = rough
    if emit > 0:
        b.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def box(lo, hi, m):
    lo = Vector(lo)
    hi = Vector(hi)
    bpy.ops.mesh.primitive_cube_add(location=(lo + hi) / 2)
    o = bpy.context.active_object
    o.scale = (hi - lo) / 2
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(m)
    return o


def ball(r, loc, m, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc)
    o = bpy.context.active_object
    o.scale = scale
    o.data.materials.append(m)
    return o


def lamp(pos, col, power):
    bpy.ops.object.light_add(type="POINT", location=pos)
    light = bpy.context.active_object
    light.data.energy = power
    light.data.color = col
    light.data.shadow_soft_size = 0.4
    return light


def build_shell():
    wall = mat("wall", (0.55, 0.45, 0.36), 0.9)
    floor = mat("floor", (0.32, 0.22, 0.15), 0.6)
    ceil = mat("ceil", (0.8, 0.74, 0.66), 0.9)
    box((-W / 2 - 0.1, 0, 0), (-W / 2, D, H), wall)
    box((W / 2, 0, 0), (W / 2 + 0.1, D, H), wall)
    box((-W / 2, D, 0), (W / 2, D + 0.1, H), wall)
    box((-W / 2, 0, -0.1), (W / 2, D, 0), floor)
    box((-W / 2, 0, H), (W / 2, D, H + 0.1), ceil)
    lamp((0, D * 0.4, H - 0.4), (1.0, 0.68, 0.38), 180)
    lamp((-W / 2 + 0.3, D * 0.8, H - 0.5), (1.0, 0.75, 0.5), 60)


def props(kind):
    wood = mat("wood", (0.3, 0.18, 0.1), 0.5)
    if kind == "cafe":
        for i in range(3):
            x = -1.2 + i * 1.2
            box((x - 0.35, 1.6, 0), (x + 0.35, 2.0, 0.75), wood)
            box((x - 0.5, 1.2, 0), (x + 0.5, 1.6, 0.05), mat("chair", (0.4, 0.12, 0.08)))
        box((-W / 2 + 0.2, D - 1.2, 0), (W / 2 - 0.2, D - 0.9, 1.0), wood)
        cup = mat("cup", (0.9, 0.85, 0.75), 0.2, 0.3)
        for i in range(4):
            box((-1.4 + i * 0.9, D - 0.9, 1.0), (-1.3 + i * 0.9, D - 0.8, 1.15), cup)
    elif kind == "boutique":
        pole = mat("pole", (0.6, 0.55, 0.5), 0.3)
        body = mat("mannequin", (0.85, 0.82, 0.78), 0.5)
        box((-W / 2 + 0.05, 0.7, 1.5), (W / 2 - 0.05, 0.72, 1.55), pole)
        for i in range(3):
            x = -1.2 + i * 1.2
            box((x - 0.2, 2.0, 0.4), (x + 0.2, 2.25, 1.35), body)
            box((x - 0.1, 2.05, 1.4), (x + 0.1, 2.2, 1.65), body)
        box((-W / 2 + 0.3, D - 0.8, 0.9), (W / 2 - 0.3, D - 0.7, 1.9), wood)
    elif kind == "bakery":
        counter = mat("counter", (0.7, 0.62, 0.5), 0.6)
        box((-W / 2 + 0.1, 0.4, 0), (W / 2 - 0.1, 0.9, 1.1), counter)
        for k in range(3):
            box((-1.6, D - 0.6 - k * 0.5, 1.5 + k * 0.55), (1.6, D - 0.3 - k * 0.5, 1.6 + k * 0.55), wood)
        bread = mat("bread", (0.78, 0.5, 0.2), 0.7)
        for k in range(10):
            ball(0.12, (-1.5 + (k % 5) * 0.6, D - 0.5 - (k // 5) * 0.4, 1.75), bread, (1.4, 1.0, 0.7))
    elif kind == "workshop":
        bench = mat("bench", (0.22, 0.22, 0.24), 0.4)
        box((-W / 2 + 0.1, D - 1.0, 0), (W / 2 - 0.1, D - 0.5, 1.0), bench)
        steel = mat("steel", (0.5, 0.5, 0.52), 0.35)
        for i in range(4):
            box((-1.8 + i * 1.2, D - 0.3, 1.6), (-1.6 + i * 1.2, D - 0.1, 2.6), steel)
        box((-W / 2 + 0.12, 2.0, 1.1), (-W / 2 + 0.2, 3.0, 2.1), mat("rack", (0.8, 0.3, 0.1), 0.5))
        box((0.6, 1.5, 0), (1.6, 2.5, 0.9), mat("tyre", (0.05, 0.05, 0.05), 0.9))
    elif kind == "office_lobby":
        box((-1.6, D - 1.4, 0), (1.6, D - 0.8, 0.75), mat("desk", (0.35, 0.3, 0.26), 0.35))
        box((-W / 2 + 0.1, 1.0, 0), (-W / 2 + 0.9, D - 2.0, 0.6), mat("sofa", (0.25, 0.14, 0.1), 0.7))
        box((-0.6, D - 0.75, 0.75), (0.6, D - 0.72, 1.3), mat("screen", (0.4, 0.55, 0.7), 0.2, 0.6))
        ball(0.45, (W / 2 - 0.5, 2.0, 0.9), mat("plant", (0.1, 0.35, 0.12), 0.8))
    elif kind == "kiosk":
        box((-1.2, 0.5, 0), (1.2, 0.95, 1.05), mat("kcounter", (0.35, 0.22, 0.1), 0.5))
        box((-1.1, D - 1.2, 1.0), (1.1, D - 1.1, 1.8), mat("kshelf", (0.8, 0.15, 0.1), 0.5))
        bott = mat("bottle", (0.1, 0.4, 0.2), 0.1, 0.4)
        for i in range(5):
            ball(0.07, (-0.9 + i * 0.45, D - 1.0, 1.3), bott, (1, 1, 2.2))
    elif kind == "barber":
        box((-0.4, 2.0, 0), (0.4, 2.8, 0.9), mat("bchair", (0.1, 0.1, 0.12), 0.4))
        box((-1.6, D - 0.1, 0.9), (1.6, D, 2.4), mat("mirror", (0.7, 0.75, 0.8), 0.05, 0.2))
        box((W / 2 - 0.5, 1.2, 0.0), (W / 2 - 0.4, 1.3, 1.8), mat("bpole", (0.8, 0.1, 0.1), 0.3, 0.5))
    elif kind == "florist":
        box((-W / 2 + 0.1, 0.5, 0), (W / 2 - 0.1, 1.2, 1.0), mat("ftable", (0.5, 0.42, 0.3), 0.6))
        blooms = [(0.9, 0.2, 0.3), (0.95, 0.85, 0.3), (0.8, 0.3, 0.6), (0.95, 0.5, 0.4)]
        for i in range(12):
            ball(0.18, (-1.6 + (i % 6) * 0.6, 0.85 + (i // 6) * 0.2, 1.15), mat(f"bloom{i % 4}", blooms[i % 4], 0.7))
        box((-W / 2 + 0.2, D - 0.8, 1.6), (W / 2 - 0.2, D - 0.6, 1.7), wood)


def camera_at(name, loc, rot):
    # Blender cameras look down -Z: floor (0,0,0), ceiling (pi,0,0), back wall +Y (pi/2,0,0), side wall +X (0,-pi/2,0).
    bpy.ops.object.camera_add(location=loc)
    c = bpy.context.active_object
    c.name = name
    c.rotation_euler = rot
    c.data.lens = 18
    c.data.sensor_width = 36
    fwd = c.rotation_euler.to_matrix() @ Vector((0.0, 0.0, -1.0))
    print("CAM %s forward=(%.2f, %.2f, %.2f)" % (name, fwd.x, fwd.y, fwd.z))
    return c


# Cameras at the room centre, lens 18 on a 36 mm sensor = 90 degree field: each view fills one face.
CENTRE = (0, D / 2, H / 2)
VIEWS = {
    "back": (CENTRE, (1.5707963, 0.0, 0.0)),
    "floor": (CENTRE, (0.0, 0.0, 0.0)),
    "ceil": (CENTRE, (3.1415927, 0.0, 0.0)),
    "side": (CENTRE, (0.0, -1.5707963, 0.0)),
}
# Tile position in the atlas (col, row from the bottom: Blender's pixel rows start at the bottom).
# Result in the PNG (verified by eye): ceil top-left, side top-right, back bottom-left, floor bottom-right.
SLOT = {"back": (0, 0), "floor": (1, 0), "ceil": (0, 1), "side": (1, 1)}


def render_faces(kind, paths):
    for key, (loc, rot) in VIEWS.items():
        cam = camera_at("cam_" + key, loc, rot)
        bpy.context.scene.camera = cam
        p = os.path.join(OUT, "_%s_%s.png" % (kind, key))
        bpy.context.scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths[key] = p
        bpy.data.objects.remove(cam, do_unlink=True)


def assemble(kind, paths):
    out_w = out_h = FACE * 2
    out_path = os.path.join(OUT, kind + ".png")
    out = bpy.data.images.new("atlas_" + kind, out_w, out_h, alpha=False)
    buf = [0.0] * (out_w * out_h * 4)
    for key, p in paths.items():
        t = bpy.data.images.load(p)
        tp = list(t.pixels)  # CONTENT x CONTENT, rows from the bottom
        col, row = SLOT[key]
        for y in range(FACE):
            sy = min(max(y - GUTTER, 0), CONTENT - 1)
            for x in range(FACE):
                sx = min(max(x - GUTTER, 0), CONTENT - 1)  # gutter repeats the nearest face edge
                si = (sy * CONTENT + sx) * 4
                di = ((row * FACE + y) * out_w + (col * FACE + x)) * 4
                buf[di:di + 4] = tp[si:si + 4]
        bpy.data.images.remove(t)
    out.pixels = buf
    out.filepath_raw = out_path
    out.file_format = "PNG"
    out.save()
    for p in paths.values():
        os.remove(p)
    print("ROOM_DONE", kind, out_path)


for room in ROOMS:
    new_scene()
    build_shell()
    props(room)
    paths = {}
    render_faces(room, paths)
    assemble(room, paths)
