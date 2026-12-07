"""Build the Nisantasi Belle Epoque facade kit (pieces + sample blocks), export GLBs, render a review street.

Run:  blender -b -P facade_kit.py -- [--render=day,night] [--samples=64]
Needs out/textures/ns_trim_* from trim_sheet.py.
Out:  out/kit/ns_*.glb, out/kit_report.json, out/renders/ns_street_<tod>.png
The review render is a Blender frame for judging the kit, not game evidence (game frames come from the capture harness).
"""
import bpy, bmesh, os, sys, json, math, random
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ns_family as nf

REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(HERE, "out")
TEX = os.path.join(OUT, "textures")
KIT = os.path.join(OUT, "kit")
REN = os.path.join(OUT, "renders")
CC0 = os.path.join(REPO, "game", "assets", "textures", "cc0")

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ARG = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
RENDERS = [t for t in ARG.get("render", "day,night").split(",") if t]
SAMPLES = int(ARG.get("samples", 64))


# ---------------------------------------------------------------- textures and materials

def np_image(name, arr, colorspace="sRGB", path=None):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.colorspace_settings.name = colorspace
    a = np.ones((h, w, 4), np.float32)
    a[..., :arr.shape[2]] = arr
    img.pixels[:] = np.clip(a, 0, 1).ravel()
    if path:
        img.filepath_raw = path
        img.file_format = "PNG"
        img.save()
    return img


def load_rgb(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    a = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[..., :3]
    return img, a


def wall_texture():
    """Cream limestone wall: beige_wall_001 (CC0) graded to the trim sheet's mean colour."""
    path = os.path.join(TEX, "ns_wall_basecolor.png")
    _, a = load_rgb(os.path.join(CC0, "beige_wall_001", "basecolor.jpg"))
    a = a / a.reshape(-1, 3).mean(axis=0) * np.array([0.80, 0.73, 0.60])
    return np_image("ns_wall_basecolor", a, "sRGB", path)


def window_atlas():
    """4x4 cells: lit rooms (warm, curtain fold shading) and dark rooms; procedural, review only."""
    n = 256
    rng = np.random.default_rng(7)
    a = np.zeros((n * 4, n * 4, 3), np.float32)
    e = np.zeros_like(a)
    yy, xx = np.mgrid[0:n, 0:n] / n
    for c in range(16):
        cy, cx = divmod(c, 4)
        lit = rng.random() < 0.55
        fold = 0.85 + 0.15 * np.sin(xx * 40 + rng.random() * 6)
        if lit:
            base = np.stack([0.95 * fold, 0.72 * fold, 0.45 * fold], -1) * (0.7 + 0.3 * yy[..., None])
            a[cy * n:(cy + 1) * n, cx * n:(cx + 1) * n] = base * 0.4
            e[cy * n:(cy + 1) * n, cx * n:(cx + 1) * n] = base
        else:
            a[cy * n:(cy + 1) * n, cx * n:(cx + 1) * n] = np.stack([0.05 * fold, 0.06 * fold, 0.08 * fold], -1)
    return (np_image("ns_win_col", a, "sRGB", os.path.join(TEX, "review_window_atlas.png")),
            np_image("ns_win_emi", e, "sRGB", os.path.join(TEX, "review_window_emission.png")))


def shop_interior():
    """Boutique back wall: warm wall, display shelves, mannequin silhouettes. Procedural, review only."""
    h, w = 256, 512
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    a = np.stack([0.85 + 0 * xx, 0.7 + 0 * xx, 0.55 + 0 * xx], -1) * (0.55 + 0.45 * yy[..., None])
    for k in range(3):
        sy = 0.35 + k * 0.2
        a[(yy > sy) & (yy < sy + 0.02)] = (0.3, 0.2, 0.12)
    for cx in (0.22, 0.5, 0.78):
        body = ((xx - cx) ** 2 / 0.0025 + (yy - 0.45) ** 2 / 0.09) < 1
        head = ((xx - cx) ** 2 + ((yy - 0.82) * 0.5) ** 2) < 0.0007
        a[body | head] = (0.92, 0.9, 0.86) if cx != 0.5 else (0.45, 0.06, 0.1)
    return np_image("ns_shop", a, "sRGB", os.path.join(TEX, "review_shop_interior.png"))


def mat(name, color=(0.8, 0.8, 0.8), rough=0.6, metal=0.0, img=None, nrm=None, rgh=None, emi=None, emi_strength=0.0, uv_scale=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    def tex(image, cs):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = image
        image.colorspace_settings.name = cs
        return t
    if img:
        nt.links.new(tex(img, "sRGB").outputs["Color"], b.inputs["Base Color"])
    if nrm:
        n = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tex(nrm, "Non-Color").outputs["Color"], n.inputs["Color"])
        nt.links.new(n.outputs["Normal"], b.inputs["Normal"])
    if rgh:   # glTF ORM image: G roughness, B metallic
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(tex(rgh, "Non-Color").outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], b.inputs["Metallic"])
    if emi:
        nt.links.new(tex(emi, "sRGB").outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emi_strength
    return m


def build_materials(night):
    L = lambda f: bpy.data.images.load(os.path.join(TEX, f), check_existing=True)
    wcol, wemi = window_atlas()
    shop = shop_interior()
    ms = {
        "M_NS_Trim": mat("M_NS_Trim", img=L("ns_trim_basecolor.png"), nrm=L("ns_trim_normal.png"), rgh=L("ns_trim_orm.png")),
        "M_NS_Wall": mat("M_NS_Wall", rough=0.85, img=wall_texture(),
                         nrm=bpy.data.images.load(os.path.join(CC0, "beige_wall_001", "normal.jpg"))),
        "M_WindowAtlas": mat("M_WindowAtlas", rough=0.08, img=wcol, emi=wemi, emi_strength=2.5 if night else 0.0),
        "M_ShopInterior": mat("M_ShopInterior", rough=0.1, img=shop, emi=shop, emi_strength=1.6 if night else 0.3),
        "M_Frame": mat("M_Frame", (0.02, 0.02, 0.022), 0.35, 0.6),
        "M_SignBand": mat("M_SignBand", (0.015, 0.015, 0.018), 0.4),
        "M_Metal_Painted": mat("M_Metal_Painted", (0.02, 0.02, 0.022), 0.45, 0.5),
        "M_NS_Roof": mat("M_NS_Roof", (0.16, 0.17, 0.19), 0.45, 0.7),
    }
    return [ms[n] for n in nf.MATS]


# ---------------------------------------------------------------- geometry

def to_object(name, m, mats, loc=(0, 0, 0)):
    bm = m.bm
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for mt in mats:
        me.materials.append(mt)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def export(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_apply=True,
                              export_image_format="AUTO")


PIECES = {
    "ns_window": lambda m, r: nf.piece_window(m, 0, 0, r),
    "ns_balcony": lambda m, r: nf.piece_balcony(m, 0, 0, r),
    "ns_oriel": lambda m, r: nf.piece_oriel(m, 0, 0, r),
    "ns_boutique": lambda m, r: nf.piece_boutique(m, 0, 0, r),
    "ns_string_3m": lambda m, r: nf.string_course(m, 0, nf.BAY_W, 0),
    "ns_cornice_3m": lambda m, r: nf.cornice(m, 0, nf.BAY_W, 0),
    "ns_pilaster_3p4": lambda m, r: nf.pilaster(m, 0, 0, nf.FLOOR_H),
    "ns_mansard_3m": lambda m, r: nf.mansard(m, 0, nf.BAY_W, 0, r, 1),
}

BLOCKS = {
    # name: (bays, upper floors, seed, oriel bay, balcony floors, full-width balcony floor)
    "ns_block_a": (5, 4, 11, 2, (1,), None),
    "ns_block_b": (4, 5, 23, None, (1, 3), 5),
    "ns_block_c": (6, 4, 37, 1, (2,), None),
}


def build_kit(mats):
    os.makedirs(KIT, exist_ok=True)
    rep = {"pieces": {}, "blocks": {}, "depth_m": nf.DEPTH, "trim": nf._LAYOUT}
    for name, fn in PIECES.items():
        m = nf.Mesh()
        fn(m, random.Random(1))
        ob = to_object(name, m, mats)
        rep["pieces"][name] = tris(ob)
        export(ob, os.path.join(KIT, name + ".glb"))
        bpy.data.objects.remove(ob)
    blocks = []
    x = 0.0
    for name, (bays, floors, seed, oriel, balc, full) in BLOCKS.items():
        m = nf.Mesh()
        top = nf.block(m, 0.0, bays, floors, seed, oriel, balc, full)
        ob = to_object(name, m, mats, loc=(x, 0, 0))
        rep["blocks"][name] = {"tris": tris(ob), "width_m": bays * nf.BAY_W, "height_m": round(top, 2)}
        export(ob, os.path.join(KIT, name + ".glb"))
        blocks.append(ob)
        x += bays * nf.BAY_W
    with open(os.path.join(OUT, "kit_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print("[kit]", json.dumps({k: v for k, v in rep.items() if k in ("pieces", "blocks")}))
    return blocks, x


# ---------------------------------------------------------------- review render

def street(length, night):
    def plane(name, x0, x1, y0, y1, z, color, rough):
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in ((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))]
        bm.faces.new(vs)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.data.materials.append(mat(name, color, rough))
    plane("sidewalk", -5, length + 5, -5.5, 0, 0.0, (0.32, 0.3, 0.28), 0.25 if night else 0.5)
    plane("road", -5, length + 5, -16, -5.5, -0.15, (0.03, 0.03, 0.035), 0.18 if night else 0.6)


def lights(length, night):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    if not night:
        bg.inputs["Color"].default_value = (0.55, 0.68, 0.9, 1)
        bg.inputs["Strength"].default_value = 1.0
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 4.0
        sun.angle = math.radians(1.5)
        so = bpy.data.objects.new("sun", sun)
        so.rotation_euler = (math.radians(52), 0, math.radians(-35))
        sc.collection.objects.link(so)
        return
    bg.inputs["Color"].default_value = (0.012, 0.016, 0.035, 1)
    bg.inputs["Strength"].default_value = 1.0
    x = 0.0
    while x <= length:
        # facade uplight at the foot of every bay pier, warm 2700 K
        sp = bpy.data.lights.new("up", "SPOT")
        sp.energy = 260
        sp.color = (1.0, 0.72, 0.42)
        sp.spot_size = math.radians(55)
        sp.spot_blend = 0.6
        so = bpy.data.objects.new("up", sp)
        so.location = (x + 0.18, -0.55, 0.15)
        so.rotation_euler = (math.radians(-12), 0, 0)
        sc.collection.objects.link(so)
        x += nf.BAY_W
    for lx in np.arange(4.0, length, 12.0):
        pl = bpy.data.lights.new("lamp", "POINT")
        pl.energy = 900
        pl.color = (1.0, 0.78, 0.5)
        pl.shadow_soft_size = 0.3
        po = bpy.data.objects.new("lamp", pl)
        po.location = (lx, -5.0, 5.5)
        sc.collection.objects.link(po)


def render(tod, length):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = SAMPLES
    try:
        sc.eevee.use_raytracing = True
        sc.eevee.use_shadows = True
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = 1672, 941
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    sc.view_settings.exposure = 0.0 if tod == "day" else 0.4
    os.makedirs(REN, exist_ok=True)
    shots = {
        "street": ((length * 0.88, -9.5, 1.6), (92, 0, 64), 22),     # driver's eye, facade on the right
        "elevation": ((length * 0.5, -46.0, 13.0), (88, 0, 0), 24),    # whole height: cornice, oriels, mansard
    }
    for shot, (loc, rot, lens) in shots.items():
        cam = bpy.data.cameras.new(shot)
        cam.lens = lens
        co = bpy.data.objects.new(shot, cam)
        co.location = loc
        co.rotation_euler = tuple(math.radians(r) for r in rot)
        sc.collection.objects.link(co)
        sc.camera = co
        sc.render.filepath = os.path.join(REN, "ns_%s_%s.png" % (shot, tod))
        bpy.ops.render.render(write_still=True)
        print("[kit] render", sc.render.filepath)


def main():
    first = True
    for tod in (RENDERS or ["day"]):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        night = tod == "night"
        mats = build_materials(night)
        if first:
            blocks, length = build_kit(mats)
            first = False
        else:
            blocks, length = [], 0.0
            x = 0.0
            for name, (bays, floors, seed, oriel, balc, full) in BLOCKS.items():
                m = nf.Mesh()
                nf.block(m, 0.0, bays, floors, seed, oriel, balc, full)
                to_object(name, m, mats, loc=(x, 0, 0))
                x += bays * nf.BAY_W
            length = x
        street(length, night)
        lights(length, night)
        render(tod, length)


main()
