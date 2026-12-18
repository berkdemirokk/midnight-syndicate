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


def boutique(wood):
    """A warm fitting room with a hanging rail, folded stock and a stone plinth."""
    charcoal = mat("powder coat", (0.025, 0.029, 0.04), 0.34)
    brass = mat("brass trim", (0.50, 0.27, 0.075), 0.24)
    stone = mat("travertine", (0.68, 0.57, 0.45), 0.44)
    glow = mat("linear lamp", (1.0, 0.74, 0.42), emit=5.5)
    fabrics = [mat(name, col, 0.91) for name, col in [
        ("indigo", (0.025, 0.066, 0.155)), ("sand", (0.65, 0.44, 0.24)),
        ("wine", (0.40, 0.028, 0.035)), ("oat", (0.86, 0.81, 0.67)),
        ("spruce", (0.028, 0.17, 0.135))]]

    def piece(name, centre, size, material, bevel=0.0):
        mid, half = Vector(centre), Vector(size) * 0.5
        ob = box(mid - half, mid + half, material)
        ob.name = name
        if bevel:
            edge = ob.modifiers.new("Soft edge", "BEVEL")
            edge.width = bevel
            edge.segments = 3
        return ob

    # The atlas cameras sit at y=3 facing +Y and +X. Keep the aisle open.
    piece("Rear lining", (0, 5.92, 1.6), (3.98, 0.12, 3.18), charcoal)
    for i in range(25):
        piece("Walnut flute", ((i - 12) * 0.154, 5.82, 1.55), (0.115, 0.095, 3.08), wood, 0.009)
    for x in (-1.78, 1.78):
        piece("Upright", (x, 5.16, 1.47), (0.052, 0.055, 2.94), brass)
        piece("Cove", (x, 5.64, 1.63), (0.045, 0.04, 2.65), glow)
    piece("Clothes rail", (0, 5.15, 2.22), (3.58, 0.05, 0.045), brass)
    piece("Storage", (0, 5.42, 0.26), (3.68, 0.81, 0.52), wood, 0.025)
    piece("Kick light", (0, 5.01, 0.12), (3.52, 0.03, 0.027), glow)
    for i in range(5):
        x = (i - 2) * 0.68
        fabric = fabrics[i]
        piece("Hanger", (x, 5.15, 2.125), (0.022, 0.02, 0.19), brass)
        piece("Jacket", (x, 5.15, 1.53), (0.46, 0.18, 0.95), fabric, 0.068)
        piece("Collar", (x, 5.15, 2.0), (0.21, 0.16, 0.12), fabric, 0.035)
        piece("Zip", (x, 5.056, 1.55), (0.012, 0.009, 0.83), brass)
        for side in (-1, 1):
            sleeve = piece("Sleeve", (x + 0.25 * side, 5.15, 1.6), (0.125, 0.17, 0.73), fabric, 0.05)
            sleeve.rotation_euler.y = -side * 0.10
    for side in (-1, 1):
        piece("Side lining", (side * 1.94, 2.96, 1.55), (0.09, 3.78, 3.1), charcoal)
        for level in range(4):
            z = 0.44 + level * 0.58
            piece("Shelf", (side * 1.72, 2.96, z), (0.43, 3.55, 0.065), wood)
            piece("Shelf light", (side * 1.52, 2.96, z - 0.03), (0.022, 3.53, 0.02), glow)
            for j in range(5):
                for k in range(1 + (level + j) % 3):
                    piece("Folded fabric", (side * 1.7, 1.62 + j * 0.66, z + 0.093 + k * 0.10),
                          (0.36, 0.46, 0.11), fabrics[(j + level) % 5], 0.032)
        piece("Ceiling track", (0.94 * side, 3.0, 3.13), (0.115, 5.7, 0.09), charcoal)
        piece("Downlight", (0.94 * side, 3.0, 3.075), (0.065, 5.38, 0.025), glow)
    for j in range(8):
        piece("Floor joint", (0, 0.35 + 0.75 * j, 0.002), (3.96, 0.012, 0.004), charcoal)
    piece("Display plinth", (0, 3.25, 0.33), (1.52, 0.83, 0.66), stone, 0.04)
    for i in range(3):
        piece("Leather case", ((i - 1) * 0.44, 3.25, 0.765), (0.34, 0.24, 0.22), fabrics[2 * i], 0.04)
    lamp((0, 4.28, 2.64), (1, 0.87, 0.74), 95).name = "Rail key"
    lamp((1.12, 3.1, 2.8), (1, 0.77, 0.52), 42).name = "Shelf wash"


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
        boutique(wood)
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


selected = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
for room in selected or ROOMS:
    if room not in ROOMS:
        raise ValueError("Unknown room: " + room)
    new_scene()
    build_shell()
    props(room)
    paths = {}
    render_faces(room, paths)
    assemble(room, paths)
