"""Interior cards for the Nisantasi kit, rendered in Cycles from simple original geometry (no photos, no AI, no brands).

Run:  blender -b -P make_cards.py -- [--samples=48] [--only=boutique]
Out:  out/textures/ns_window_atlas_basecolor.png / _emission.png  (4x4 cells, 256 px each, 7 of 16 lit)
      out/textures/ns_boutique_cards.png                        (2x2 cells, 512 px each, used as colour and emission)

Window cells: a room seen through the glass, sheer curtain and side drapes; lit cells have a table or floor lamp,
warmth 2400-3400 K; unlit cells are dim rooms with the curtains half drawn. Boutique cells: lit display with shelves,
handbags, shoe plinths, a clothes rack and dress forms, warm downlights.
"""
import bpy, bmesh, math, os, sys, random
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "out", "textures")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ARG = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
SAMPLES = int(ARG.get("samples", 48))


def kelvin(k):
    """Approximate blackbody colour (linear RGB) for 1900-6500 K."""
    t = k / 100.0
    r = 1.0 if t <= 66 else min(1, 1.29 * (t - 60) ** -0.1332)
    g = (0.39 * math.log(t) - 0.63) if t <= 66 else 1.13 * (t - 60) ** -0.0755
    b = 0 if t <= 19 else (1.0 if t >= 66 else 0.543 * math.log(t - 10) - 1.19)
    return tuple(max(0, min(1, c)) ** 2.2 for c in (r, g, b))


def scene(res):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = SAMPLES
    s.cycles.use_denoising = True
    try:
        p = bpy.context.preferences.addons["cycles"].preferences
        p.compute_device_type = "CUDA"
        p.get_devices()
        for d in p.devices:
            d.use = True
        s.cycles.device = "GPU"
    except Exception:
        pass
    s.render.resolution_x = s.render.resolution_y = res
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("w")
    s.world.use_nodes = True
    s.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0, 0, 0, 1)
    return s


def mat(name, col, rough=0.7, emit=0.0, ecol=None, metal=0.0, sheen=0.0, trans=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if trans:
        b.inputs["Transmission Weight"].default_value = trans
    if emit:
        b.inputs["Emission Color"].default_value = (*(ecol or col), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def box(name, loc, size, m, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    o.data.materials.append(m)
    if bevel:
        bpy.ops.object.transform_apply(scale=True)
        mod = o.modifiers.new("b", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    return o


def curtain(name, x0, x1, y, z0, z1, m, folds=9, amp=0.05, seed=0):
    rng = random.Random(seed)
    bm = bmesh.new()
    nx, nz = 40, 2
    ph = rng.random() * 6
    grid = []
    for j in range(nz):
        row = []
        z = z0 + (z1 - z0) * j / (nz - 1)
        for i in range(nx):
            t = i / (nx - 1)
            x = x0 + (x1 - x0) * t
            row.append(bm.verts.new((x, y + amp * math.sin(t * folds * 2 * math.pi + ph), z)))
        grid.append(row)
    for j in range(nz - 1):
        for i in range(nx - 1):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT")
    return o


def camera(fov_w, dist=0.0):
    """Orthographic-ish view through the window: camera at the glass, looking into +Y."""
    c = bpy.data.cameras.new("c")
    c.type = "PERSP"
    c.lens = 24
    o = bpy.data.objects.new("c", c)
    o.location = (0, -0.9 - dist, 1.35)
    o.rotation_euler = (math.radians(90), 0, 0)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.scene.camera = o


def light(kind, loc, energy, k, size=0.1, rot=None):
    l = bpy.data.lights.new("l", kind)
    l.energy = energy
    l.color = kelvin(k)
    l.shadow_soft_size = size
    if kind == "SPOT":
        l.spot_size = math.radians(70)
        l.spot_blend = 0.8
    o = bpy.data.objects.new("l", l)
    o.location = loc
    if rot:
        o.rotation_euler = rot
    bpy.context.scene.collection.objects.link(o)


def room_cell(seed, lit):
    rng = random.Random(seed)
    s = scene(256)
    wall_col = rng.choice([(0.75, 0.66, 0.52), (0.62, 0.56, 0.48), (0.7, 0.6, 0.55), (0.55, 0.6, 0.6)])
    W, D, H = 3.6, 4.0, 2.9
    box("back", (0, D, H / 2), (W, 0.05, H), mat("wall", wall_col))
    box("left", (-W / 2, D / 2, H / 2), (0.05, D, H), mat("wl", tuple(c * 0.9 for c in wall_col)))
    box("right", (W / 2, D / 2, H / 2), (0.05, D, H), mat("wr", tuple(c * 0.9 for c in wall_col)))
    box("floor", (0, D / 2, 0), (W, D, 0.05), mat("floor", (0.32, 0.2, 0.12), 0.4))
    box("ceil", (0, D / 2, H), (W, D, 0.05), mat("ceil", (0.85, 0.82, 0.76)))
    # furniture: a sofa or a bookcase, a picture frame
    if rng.random() < 0.5:
        box("sofa", (rng.uniform(-0.6, 0.6), D - 0.5, 0.4), (1.8, 0.8, 0.8), mat("sofa", rng.choice([(0.35, 0.12, 0.1), (0.15, 0.2, 0.28), (0.4, 0.35, 0.25)])), 0.08)
    else:
        box("shelf", (rng.uniform(-0.8, 0.8), D - 0.2, 1.0), (1.4, 0.35, 2.0), mat("shelf", (0.28, 0.17, 0.1)), 0.02)
        for i in range(12):
            box("book%d" % i, (rng.uniform(-0.6, 0.6) + 0, D - 0.3, rng.choice((0.4, 0.9, 1.4, 1.85))), (0.08, 0.2, 0.26),
                mat("bk%d" % i, (rng.random() * 0.5, rng.random() * 0.4, rng.random() * 0.3)))
    box("frame", (rng.uniform(-1.0, 1.0), D - 0.04, 1.7), (0.7, 0.03, 0.5), mat("pic", (rng.random() * 0.6, 0.4, 0.3), 0.5))
    k = rng.choice([2400, 2600, 2800, 3000, 3400])
    if lit:
        lx = rng.uniform(-1.1, 1.1)
        box("lampshade", (lx, D - 1.0, 1.35), (0.4, 0.4, 0.35), mat("shade", (1, 0.9, 0.7), emit=6.0, ecol=kelvin(k)))
        light("POINT", (lx, D - 1.0, 1.35), rng.uniform(60, 110), k, 0.2)
        light("POINT", (0, D / 2, H - 0.3), rng.uniform(20, 60), k, 0.6)
    else:
        light("POINT", (0, D / 2, H - 0.3), 3.0, 4500, 1.0)    # faint spill from the hall
    sheer = mat("sheer", (0.95, 0.92, 0.85), 0.9, trans=0.6)
    drape_col = rng.choice([(0.45, 0.08, 0.08), (0.6, 0.5, 0.35), (0.2, 0.22, 0.3), (0.75, 0.7, 0.6)])
    drape = mat("drape", drape_col, 0.9)
    if rng.random() < 0.35:
        sx = rng.choice((-1, 1))
        curtain("sheer", min(0, sx * 0.9), max(0, sx * 0.9), 0.15, 0, 2.6, sheer, folds=8, amp=0.03, seed=seed)
    close = rng.uniform(0.15, 0.35) if lit else rng.uniform(0.35, 0.7)
    curtain("dl", -1.2, -1.2 + close * 1.2, 0.05, 0, 2.7, drape, folds=5, amp=0.06, seed=seed + 1)
    curtain("dr", 1.2 - close * 1.2, 1.2, 0.05, 0, 2.7, drape, folds=5, amp=0.06, seed=seed + 2)
    camera(2.4)
    return render_np(s)


# (radius, height) profile of a dress form, hem to neck top; the garment ends at the shoulders, the neck is skin
FORM = [(0.0, 0.62), (0.2, 0.62), (0.235, 0.8), (0.2, 1.0), (0.15, 1.12), (0.19, 1.3), (0.2, 1.42), (0.17, 1.5),
        (0.07, 1.54)]
NECK = [(0.07, 1.54), (0.055, 1.62), (0.06, 1.66), (0.0, 1.67)]


def lathe(name, prof, x, y, m, seg=28, depth=0.72):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for r, z in prof:
        rings.append([bm.verts.new((x + r * math.cos(a), y + r * depth * math.sin(a), z))
                      for a in (2 * math.pi * k / seg for k in range(seg))])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    o.data.materials.append(m)
    bpy.context.scene.collection.objects.link(o)


def dress_form(x, y, gm, skin):
    lathe("form", FORM, x, y, gm)
    lathe("neck", NECK, x, y, skin)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.1, location=(x, y, 1.78))
    t = bpy.context.active_object
    t.scale = (0.85, 0.95, 1.15)
    t.data.materials.append(skin)
    bpy.ops.object.shade_smooth()


def boutique_cell(seed):
    rng = random.Random(seed)
    s = scene(512)
    W, D, H = 5.0, 3.5, 3.4
    wall = rng.choice([(0.86, 0.84, 0.8), (0.2, 0.18, 0.17), (0.7, 0.66, 0.6)])
    box("back", (0, D, H / 2), (W, 0.05, H), mat("wall", wall, 0.6))
    box("l", (-W / 2, D / 2, H / 2), (0.05, D, H), mat("wl", wall))
    box("r", (W / 2, D / 2, H / 2), (0.05, D, H), mat("wr", wall))
    box("floor", (0, D / 2, 0), (W, D, 0.05), mat("fl", (0.75, 0.72, 0.68), 0.15))
    box("ceil", (0, D / 2, H), (W, D, 0.05), mat("c", (0.9, 0.88, 0.85)))
    gold = mat("gold", (0.8, 0.6, 0.3), 0.3, metal=1.0)
    # back shelves with handbags and shoes
    for z in (1.0, 1.6, 2.2):
        box("sh", (0, D - 0.18, z), (3.0, 0.3, 0.04), mat("glass", (0.9, 0.9, 0.9), 0.05))
        box("strip", (0, D - 0.05, z + 0.02), (3.0, 0.02, 0.02), mat("led", (1, 0.9, 0.7), emit=8, ecol=kelvin(3000)))
        for i in range(rng.randint(3, 5)):
            x = -1.3 + i * 0.7 + rng.uniform(-0.1, 0.1)
            col = rng.choice([(0.45, 0.05, 0.08), (0.1, 0.08, 0.07), (0.7, 0.55, 0.4), (0.85, 0.8, 0.72), (0.2, 0.25, 0.35)])
            if z < 1.3:
                box("shoe", (x, D - 0.2, z + 0.06), (0.26, 0.1, 0.1), mat("sh%d" % i, col, 0.3), 0.03)
            else:
                box("bag", (x, D - 0.2, z + 0.15), (0.32, 0.14, 0.26), mat("bg%d" % i, col, 0.35), 0.05)
                box("handle", (x, D - 0.2, z + 0.33), (0.2, 0.02, 0.1), gold, 0.0)
    # clothes rack with garments
    rx = rng.choice((-1.6, 1.6))
    box("rail", (rx, D - 1.2, 1.6), (1.2, 0.03, 0.03), gold)
    for i in range(8):
        col = rng.choice([(0.9, 0.88, 0.82), (0.08, 0.07, 0.07), (0.5, 0.08, 0.1), (0.75, 0.65, 0.5)])
        box("g%d" % i, (rx - 0.5 + i * 0.14, D - 1.2, 1.05), (0.05, 0.45, 1.05), mat("gm%d" % i, col, 0.85), 0.02)
    # mannequins: a turned dress-form body (hem, hip, waist, bust, shoulders, neck) on a gold stand, each under its own
    # display spot so the figure is the brightest thing in the window
    for j, fx in enumerate(rng.sample([-0.9, -0.2, 0.5, 1.0], 2)):
        col = rng.choice([(0.92, 0.9, 0.86), (0.5, 0.05, 0.08), (0.06, 0.06, 0.06), (0.75, 0.62, 0.45)])
        y = 0.9 + j * 0.4
        box("pole", (fx, y, 0.3), (0.03, 0.03, 0.6), gold)
        box("base", (fx, y, 0.02), (0.35, 0.35, 0.03), gold)
        dress_form(fx, y, mat("dress%d" % j, col, 0.7), mat("skin%d" % j, (0.88, 0.86, 0.83), 0.35))
        light("SPOT", (fx, y - 1.0, H - 0.1), 160, 3600, 0.05, rot=(math.radians(-28), 0, 0))
    box("table", (rng.uniform(-0.4, 0.4), 1.6, 0.4), (1.0, 0.6, 0.8), mat("tb", (0.12, 0.1, 0.09), 0.3), 0.02)
    for i in range(4):
        light("SPOT", (-1.5 + i, D / 2 - 0.4, H - 0.05), 120, 2900, 0.05, rot=(0, 0, 0))
    light("AREA", (0, 0.4, H - 0.1), 120, 3500, 2.0)
    c = bpy.data.cameras.new("c")
    c.lens = 20
    o = bpy.data.objects.new("c", c)
    o.location = (0, -1.0, 1.4)
    o.rotation_euler = (math.radians(90), 0, 0)
    s.collection.objects.link(o)
    s.camera = o
    return render_np(s)


def render_np(s):
    path = os.path.join(TEX, "_tmp_card.png")
    s.render.filepath = path
    s.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    w, h = img.size
    a = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[..., :3].copy()
    bpy.data.images.remove(img)
    os.remove(path)
    return a


def save(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h)
    a = np.ones((h, w, 4), np.float32)
    a[..., :3] = np.clip(arr, 0, 1)
    img.pixels[:] = a.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()


def main():
    os.makedirs(TEX, exist_ok=True)
    lit_cells = {0, 3, 5, 6, 9, 12, 14}          # 7 of 16 (44 %)
    atlas = np.zeros((1024, 1024, 3), np.float32)
    emis = np.zeros_like(atlas)
    for c in range(16 if ARG.get("only") != "boutique" else 0):
        lit = c in lit_cells
        a = room_cell(100 + c, lit)
        cy, cx = divmod(c, 4)
        sl = (slice(cy * 256, (cy + 1) * 256), slice(cx * 256, (cx + 1) * 256))
        atlas[sl] = a
        emis[sl] = a if lit else a * 0.15
    if ARG.get("only") != "boutique":
        save(atlas, os.path.join(TEX, "ns_window_atlas_basecolor.png"))
        save(emis, os.path.join(TEX, "ns_window_atlas_emission.png"))
    shop = np.zeros((1024, 1024, 3), np.float32)
    for c in range(4):
        cy, cx = divmod(c, 2)
        shop[cy * 512:(cy + 1) * 512, cx * 512:(cx + 1) * 512] = boutique_cell(200 + c)
    save(shop, os.path.join(TEX, "ns_boutique_cards.png"))
    print("[cards] done")


main()
