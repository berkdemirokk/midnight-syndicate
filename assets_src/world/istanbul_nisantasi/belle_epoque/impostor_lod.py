"""LOD1 and textured impostors for the Nisantasi sample blocks.

Run:  blender -b -P impostor_lod.py -- [--ppm=40] [--samples=32]
Out:  out/kit/ns_block_<x>_lod1.glb   LOD1 from ns_family.set_lod(1), same vertex colours; must be <= 40 % of LOD0 tris
      out/kit/ns_block_<x>_imp.glb    one quad, alpha-clipped roofline
      out/textures/imp/ns_block_<x>_imp_{basecolor,normal,emission}.png
        basecolor: Cycles DiffCol of LOD0 (stone, tint, AO, ornament), alpha from the film
        normal:    LOD0 world normals in the facade's tangent space (T = +X, B = +Z, N = -Y), OpenGL
        emission:  night emission pass (lit windows, boutiques, baked uplight wash), normalised to 1
      out/lod_report.json
"""
import bpy, os, sys, json, math
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ns_family as nf
import facade_kit as fk

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ARG = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
PPM = float(ARG.get("ppm", 40))
SAMPLES = int(ARG.get("samples", 32))
IMP = os.path.join(fk.TEX, "imp")


def fresh(night):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return fk.build_materials(night)


def save_png(arr, path, alpha=None):
    h, w = arr.shape[:2]
    out = np.ones((h, w, 4), np.float32)
    out[..., :3] = np.clip(arr, 0, 1)
    if alpha is not None:
        out[..., 3] = alpha
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.colorspace_settings.name = "Non-Color"     # values are written already encoded
    img.pixels[:] = out.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def to_srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, 12.92 * x, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def silhouette(width, height, s, res):
    """Alpha of the block seen head-on (ortho, square frame of side s centred on the facade)."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = res
    cam = bpy.data.cameras.new("imp")
    cam.type = "ORTHO"
    cam.ortho_scale = s
    co = bpy.data.objects.new("imp", cam)
    co.location = (width / 2, -60.0, height / 2)
    co.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(co)
    sc.camera = co
    path = os.path.join(IMP, "_alpha.png")
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path)
    a = np.array(img.pixels[:], np.float32).reshape(res, res, 4)[..., 3].copy()
    bpy.data.images.remove(img)
    os.remove(path)
    return a


def bake(low, high, kind, res, colorspace):
    img = bpy.data.images.new(kind, res, res, alpha=False, float_buffer=True)
    img.colorspace_settings.name = colorspace
    m = low.data.materials[0]
    node = m.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    m.node_tree.nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    high.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    kw = dict(type=kind, use_selected_to_active=True, cage_extrusion=1.4, max_ray_distance=3.0, margin=4)
    if kind == "DIFFUSE":
        kw["pass_filter"] = {"COLOR"}
    bpy.ops.object.bake(**kw)
    a = np.array(img.pixels[:], np.float32).reshape(res, res, 4)[..., :3].copy()
    m.node_tree.nodes.remove(node)
    return a


def impostor(name, spec):
    """Bake LOD0 (night materials) onto one quad: colour, tangent normal, emission. Alpha from a head-on render."""
    import bmesh
    mats = fresh(True)
    nf.set_lod(0)
    ob, top = fk.make_block(name, spec, mats, 0.0)
    width = spec[0] * nf.BAY_W
    height = top + 0.3
    s = max(width, height)
    res = int(2 ** round(math.log2(s * PPM)))
    x0, z0 = width / 2 - s / 2, height / 2 - s / 2
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    pts = [(0, 0), (width, 0), (width, height), (0, height)]
    f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in pts])
    for loop, (x, z) in zip(f.loops, pts):
        loop[uvl].uv = ((x - x0) / s, (z - z0) / s)
    me = bpy.data.meshes.new(name + "_imp")
    bm.to_mesh(me)
    q = bpy.data.objects.new(name + "_imp", me)
    bpy.context.scene.collection.objects.link(q)
    tmp = bpy.data.materials.new("bake_target")
    tmp.use_nodes = True
    me.materials.append(tmp)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = SAMPLES
    sc.world = bpy.data.worlds.new("w")
    dc = bake(q, ob, "DIFFUSE", res, "Linear Rec.709")
    nrm = bake(q, ob, "NORMAL", res, "Non-Color")
    em = bake(q, ob, "EMIT", res, "Linear Rec.709")
    alpha = silhouette(width, height, s, res)
    peak = max(1.0, float(np.percentile(em[alpha > 0.5], 99.5)))
    nrm[alpha < 0.5] = (0.5, 0.5, 1.0)
    os.makedirs(IMP, exist_ok=True)
    base = os.path.join(IMP, name + "_imp_")
    i_bc = save_png(to_srgb(dc), base + "basecolor.png", alpha)
    i_n = save_png(nrm, base + "normal.png")
    i_e = save_png(to_srgb(em / peak), base + "emission.png")
    bpy.data.objects.remove(ob)
    me.materials.clear()
    m = bpy.data.materials.new("M_NS_Impostor_" + name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    for img, cs in ((i_bc, "sRGB"), (i_n, "Non-Color"), (i_e, "sRGB")):
        img.colorspace_settings.name = cs
    t_bc = nt.nodes.new("ShaderNodeTexImage"); t_bc.image = i_bc
    t_n = nt.nodes.new("ShaderNodeTexImage"); t_n.image = i_n
    t_e = nt.nodes.new("ShaderNodeTexImage"); t_e.image = i_e
    nm = nt.nodes.new("ShaderNodeNormalMap")
    gt = nt.nodes.new("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.5
    nt.links.new(t_bc.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(t_bc.outputs["Alpha"], gt.inputs[0])
    nt.links.new(gt.outputs[0], b.inputs["Alpha"])
    nt.links.new(t_n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    nt.links.new(t_e.outputs["Color"], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 1.0
    b.inputs["Roughness"].default_value = 0.85
    me.materials.append(m)
    fk.export(q, os.path.join(fk.KIT, name + "_imp.glb"))
    return {"px": res, "ppm": round(res / s, 1), "emission_peak": round(peak, 2)}


def main():
    os.makedirs(fk.KIT, exist_ok=True)
    rep = {}
    for name, spec in fk.BLOCKS.items():
        mats = fresh(False)
        nf.set_lod(0)
        ob0, _ = fk.make_block(name, spec, mats, 0.0)
        t0 = fk.tris(ob0)
        bpy.data.objects.remove(ob0)
        nf.set_lod(1)
        ob1, _ = fk.make_block(name + "_lod1", spec, mats, 0.0, os.path.join(fk.KIT, name + "_lod1.glb"))
        t1 = fk.tris(ob1)
        nf.set_lod(0)
        rep[name] = {"lod0_tris": t0, "lod1_tris": t1, "lod1_ratio": round(t1 / t0, 3), "impostor_tris": 2}
        rep[name]["impostor"] = impostor(name, spec)
        print("[lod]", name, rep[name])
    with open(os.path.join(fk.OUT, "lod_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    bad = [n for n, r in rep.items() if r["lod1_ratio"] > 0.40]
    print("[lod] done, over 40 %:", bad)
    assert not bad, bad


if __name__ == "__main__" and "ship_kit" not in " ".join(sys.argv):
    main()
