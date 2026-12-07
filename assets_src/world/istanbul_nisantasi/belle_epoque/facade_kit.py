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
    """Cream limestone wall: beige_wall_001 (CC0) with its grain contrast doubled, graded to the trim sheet's colour,
    plus ashlar joints (0.6 m courses, 1.2 m stones staggered, 1 cm joints) in colour and normal."""
    _, a = load_rgb(os.path.join(CC0, "beige_wall_001", "basecolor.jpg"))
    _, n = load_rgb(os.path.join(CC0, "beige_wall_001", "normal.jpg"))
    h, w = a.shape[:2]
    mean = a.reshape(-1, 3).mean(axis=0)
    a = mean + (a - mean) * 2.2
    a = a / a.reshape(-1, 3).mean(axis=0) * np.array([0.80, 0.73, 0.60])
    px = w / nf.WALL_TILE                         # pixels per metre
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    zm, xm = yy / px, xx / px
    course = np.floor(zm / 0.6)
    xs = (xm + 0.6 * (course % 2)) % 1.2
    dz = np.minimum(zm % 0.6, 0.6 - zm % 0.6)
    dx = np.minimum(xs, 1.2 - xs)
    d = np.minimum(dz, dx)
    groove = np.clip(1.0 - d / 0.008, 0, 1)        # 1 in the joint, 0 on the stone
    a = a * (1.0 - 0.38 * groove[..., None])
    hgt = -groove
    gy, gx = np.gradient(hgt)
    nj = np.stack([-gx * 0.5, -gy * 0.5, np.ones_like(gx)], -1)
    nj /= np.linalg.norm(nj, axis=-1, keepdims=True)
    nb = n * 2 - 1
    nn = nb + nj * np.array([1, 1, 0])
    nn[..., 2] = nb[..., 2]
    nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    return (np_image("ns_wall_basecolor", a, "sRGB", os.path.join(TEX, "ns_wall_basecolor.png")),
            np_image("ns_wall_normal", nn * 0.5 + 0.5, "Non-Color", os.path.join(TEX, "ns_wall_normal.png")))


def mat(name, color=(0.8, 0.8, 0.8), rough=0.6, metal=0.0, img=None, nrm=None, rgh=None, emi=None, emi_strength=0.0,
        vcol=False, wash=0.0):
    """vcol: multiply base colour by the vertex colour (tint x AO x base grime). wash: night emission from the
    vertex alpha (baked uplight mask) times the base colour, warm 2700 K."""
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
        col = tex(img, "sRGB").outputs["Color"]
        if vcol:
            va = nt.nodes.new("ShaderNodeVertexColor")
            va.layer_name = "Col"
            mul = nt.nodes.new("ShaderNodeMix")
            mul.data_type = "RGBA"
            mul.blend_type = "MULTIPLY"
            mul.inputs["Factor"].default_value = 1.0
            nt.links.new(col, mul.inputs[6])
            nt.links.new(va.outputs["Color"], mul.inputs[7])
            col = mul.outputs[2]
            if wash:
                tint = nt.nodes.new("ShaderNodeMix")
                tint.data_type = "RGBA"
                tint.blend_type = "MULTIPLY"
                tint.inputs["Factor"].default_value = 1.0
                tint.inputs[7].default_value = (1.0, 0.62, 0.32, 1)
                nt.links.new(col, tint.inputs[6])
                nt.links.new(tint.outputs[2], b.inputs["Emission Color"])
                nt.links.new(va.outputs["Alpha"], b.inputs["Emission Strength"])
                ms = nt.nodes.new("ShaderNodeMath")
                ms.operation = "MULTIPLY"
                ms.inputs[1].default_value = wash
                nt.links.new(va.outputs["Alpha"], ms.inputs[0])
                nt.links.new(ms.outputs[0], b.inputs["Emission Strength"])
        nt.links.new(col, b.inputs["Base Color"])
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


def card(name, file, rough, metal):
    """Alpha-tested card (Beyoglu scroll railing, flower boxes); a dark plain material until the texture exists."""
    m = mat(name, (0.03, 0.03, 0.03), rough, metal)
    path = os.path.join(TEX, file)
    if os.path.exists(path):
        nt = m.node_tree
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(path, check_existing=True)
        b = nt.nodes["Principled BSDF"]
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    return m


def build_materials(night):
    L = lambda f: bpy.data.images.load(os.path.join(TEX, f), check_existing=True)
    wcol, wnrm = wall_texture()
    wash = 1.4 if night else 0.0
    ms = {
        "M_NS_Trim": mat("M_NS_Trim", img=L("ns_trim_basecolor.png"), nrm=L("ns_trim_normal.png"), rgh=L("ns_trim_orm.png"),
                         vcol=True, wash=wash),
        "M_NS_Wall": mat("M_NS_Wall", rough=0.85, img=wcol, nrm=wnrm, vcol=True, wash=wash),
        "M_WindowAtlas": mat("M_WindowAtlas", rough=0.08, img=L("ns_window_atlas_basecolor.png"),
                             emi=L("ns_window_atlas_emission.png"), emi_strength=3.0 if night else 0.03),
        "M_ShopInterior": mat("M_ShopInterior", rough=0.1, img=L("ns_boutique_cards.png"), emi=L("ns_boutique_cards.png"),
                              emi_strength=2.2 if night else 0.5),
        "M_NS_Awning": mat("M_NS_Awning", (0.16, 0.025, 0.04), 0.85),
        "M_SignText": mat("M_SignText", (0.75, 0.6, 0.38), 0.35, 1.0),
        "M_Frame": mat("M_Frame", (0.02, 0.02, 0.022), 0.35, 0.6),
        "M_SignBand": mat("M_SignBand", (0.015, 0.015, 0.018), 0.4),
        "M_Metal_Painted": mat("M_Metal_Painted", (0.02, 0.02, 0.022), 0.45, 0.5),
        "M_NS_Roof": mat("M_NS_Roof", (0.16, 0.17, 0.19), 0.45, 0.7),
        "M_NS_IronCard": card("M_NS_IronCard", "ns_iron_scroll.png", 0.5, 0.6),
        "M_NS_Flowers": card("M_NS_Flowers", "ns_flowers.png", 0.8, 0.0),
    }
    return [ms[n] for n in nf.MATS] + [ms["M_SignText"]]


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


TINTS = {"cream": (1.0, 1.0, 1.0), "ochre": (1.08, 0.86, 0.62), "grey": (0.84, 0.88, 0.94), "dark": (0.58, 0.53, 0.47),
         "rose": (1.05, 0.84, 0.8)}


def add_signs(ob, m, mats):
    """Fascia lettering as mesh (Blender's bundled font), joined into the block. Invented names only."""
    parts = []
    for (cx, d, cz, width, name) in m.signs:
        cu = bpy.data.curves.new("sign", "FONT")
        cu.body = name
        cu.align_x = "CENTER"
        cu.align_y = "CENTER"
        cu.size = 0.26
        cu.extrude = 0.008
        cu.resolution_u = 3
        t = bpy.data.objects.new("sign", cu)
        bpy.context.scene.collection.objects.link(t)
        t.rotation_euler = (math.radians(90), 0, 0)
        t.location = (ob.location.x + cx, -d - 0.012, cz)
        bpy.context.view_layer.update()
        if t.dimensions.x > width:
            s = width / t.dimensions.x
            t.scale = (s, s, 1)
        bpy.ops.object.select_all(action="DESELECT")
        t.select_set(True)
        bpy.context.view_layer.objects.active = t
        bpy.ops.object.convert(target="MESH")
        t = bpy.context.active_object
        t.data.materials.clear()
        t.data.materials.append(mats[-1])
        parts.append(t)
    if not parts:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for t in parts:
        t.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()


def bake_vertex_colours(ob, m, tint):
    """Col attribute (per corner): RGB = tint x AO (Cycles, 32 spp) x base grime; A = uplight wash mask.
    Wash: in-ground lights at the pier feet, lateral sigma 0.5 m, fading to zero at the second floor (8.5 m)."""
    me = ob.data
    ao = me.color_attributes.new("ao", "BYTE_COLOR", "CORNER")
    me.color_attributes.active_color = ao
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 32
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    n = len(me.loops)
    a = np.zeros(n * 4, np.float32)
    ao.data.foreach_get("color", a)
    aov = a.reshape(n, 4)[:, 0]
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    vi = np.zeros(n, np.int64)
    me.loops.foreach_get("vertex_index", vi)
    p = co[vi]
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    base = np.clip(0.72 + 0.28 * z / 1.6, 0.72, 1.0)                        # splash and dirt at the foot
    shade = 0.5 + 0.5 * aov ** 0.8
    rgb = np.outer(shade * base, np.array(tint, np.float32))
    wash = np.zeros(n, np.float32)
    for (lx, ld) in m.uplights:
        dx = x - lx
        dist_y = np.abs(-y - 0.0)                                             # facade plane is y = 0 (proud = -y)
        wash += np.exp(-dx * dx / (2 * 0.5 ** 2)) * np.clip(1.0 - dist_y / 1.2, 0, 1)
    wash *= np.clip(1.0 - z / 8.5, 0, 1) ** 1.3 * np.clip(z / 0.4, 0, 1)
    wash = np.clip(wash, 0, 1)
    out = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    data = np.concatenate([np.clip(rgb, 0, 1), wash[:, None]], axis=1).astype(np.float32)
    out.data.foreach_set("color", data.ravel())
    me.color_attributes.remove(me.color_attributes["ao"])
    me.color_attributes.active_color = me.color_attributes["Col"]
    me.color_attributes.render_color_index = me.color_attributes.find("Col")


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def export(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_apply=True,
                              export_image_format="AUTO", export_vertex_color="ACTIVE")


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
    # name: (bays, upper floors, seed, oriel bay, balcony floors, full-width balcony floor, tint)
    "ns_block_a": (5, 4, 11, 2, (1,), None, "cream"),
    "ns_block_b": (4, 5, 23, None, (1, 3), 5, "ochre"),
    "ns_block_c": (6, 4, 37, 1, (2,), None, "grey"),
    "ns_block_d": (4, 4, 41, None, (1,), 4, "cream"),
    "ns_block_e": (5, 5, 53, 3, (2,), None, "dark"),
}


def make_block(name, spec, mats, x, export_path=None):
    bays, floors, seed, oriel, balc, full, tint = spec
    m = nf.Mesh()
    top = nf.block(m, 0.0, bays, floors, seed, oriel, balc, full)
    ob = to_object(name, m, mats, loc=(x, 0, 0))
    add_signs(ob, m, mats)
    bake_vertex_colours(ob, m, TINTS[tint])
    if export_path:
        export(ob, export_path)
    return ob, top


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
    for name, spec in BLOCKS.items():
        ob, top = make_block(name, spec, mats, x, os.path.join(KIT, name + ".glb"))
        rep["blocks"][name] = {"tris": tris(ob), "width_m": spec[0] * nf.BAY_W, "height_m": round(top, 2), "tint": spec[6]}
        blocks.append(ob)
        x += spec[0] * nf.BAY_W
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
    # the facade wash is the baked vertex-alpha mask (see bake_vertex_colours); only the fixtures are drawn here
    fx = mat("uplight_fixture", (1, 0.8, 0.5), 0.3)
    fx.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1, 0.75, 0.45, 1)
    fx.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 20
    x = 0.0
    while x <= length + 0.1:
        for px in (x + 0.18, x + nf.BAY_W - 0.18):
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.07, depth=0.02, location=(px, -0.25, 0.01))
            bpy.context.active_object.data.materials.append(fx)
        x += nf.BAY_W
    for lx in np.arange(4.0, length, 12.0):
        pl = bpy.data.lights.new("lamp", "POINT")
        pl.energy = 220
        pl.color = (1.0, 0.78, 0.5)
        pl.shadow_soft_size = 0.3
        po = bpy.data.objects.new("lamp", pl)
        po.location = (lx, -5.0, 5.5)
        sc.collection.objects.link(po)


def render(tod, length):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"  # set back after the Cycles vertex AO bakes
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
        "elevation": ((length * 0.5, -66.0, 13.0), (88, 0, 0), 24),    # whole height: cornice, oriels, mansard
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
            for name, spec in BLOCKS.items():
                make_block(name, spec, mats, x)
                x += spec[0] * nf.BAY_W
            length = x
        street(length, night)
        lights(length, night)
        render(tod, length)


if __name__ == "__main__" and "impostor_lod" not in " ".join(sys.argv) and "ship_kit" not in " ".join(sys.argv):
    main()
