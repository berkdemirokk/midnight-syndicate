"""Nisantasi Belle Epoque trim sheet: one 2K texture of stone mouldings, baked high-poly to low-poly.

Run:  blender -b -P trim_sheet.py -- [--res=2048] [--samples=64]
Out:  out/textures/ns_trim_{basecolor,normal,orm}.png  (+ out/trim_layout.json, out/trim_preview.png)

The sheet covers 2.0 x 2.0 m of stone (1024 px per metre at 2K). Every band runs along U and tiles in U, so a
moulding of any length maps by u = metres / 2.0. Bands, bottom (v=0) to top, are listed in BANDS and written to
trim_layout.json for the facade kit. Normal map is OpenGL (Y+), which is what Godot expects.

Albedo source: Poly Haven beige_wall_001 (CC0-1.0, already in game/assets/textures/cc0/, recorded in
THIRD_PARTY_LICENSES.md), tinted to Nisantasi cream limestone. Everything else is generated here.
"""
import bpy, bmesh, math, os, sys, json
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(HERE, "out")
TEX = os.path.join(OUT, "textures")
ALBEDO_SRC = os.path.join(REPO, "game", "assets", "textures", "cc0", "beige_wall_001", "basecolor.jpg")

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ARG = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
RES = int(ARG.get("res", 2048))
SAMPLES = int(ARG.get("samples", 64))

S = 2.0          # sheet size in metres
W0, W1 = -0.15, S + 0.15   # high-poly spans past the edges so the bake tiles in U

# name: (v0, v1) in metres from the bottom of the sheet
BANDS = {
    "plain":   (0.00, 0.16),   # smooth stone with edge beads: sills, reveals, soffits
    "ashlar":  (0.16, 0.56),   # two 0.2 m courses, fine V joints: piers, plinths
    "rustic":  (0.56, 0.96),   # one 0.4 m rusticated course, deep channels: ground-floor piers
    "flute":   (0.96, 1.20),   # pilaster face, five flutes (rotate UVs for vertical pilasters)
    "frame":   (1.20, 1.38),   # architrave: two fascias and a bead, window and door surrounds
    "egg":     (1.38, 1.50),   # egg-and-dart moulding
    "dentil":  (1.50, 1.62),   # dentil course, 0.1 m period
    "cornice": (1.62, 2.00),   # crown: fascia, cyma, corona, bed mould
}


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def new_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def extrude_profile(bm, prof, v0):
    """prof: list of (y, z) bottom->top inside the band (y metres above v0, z proud of the plane); sweep along X."""
    rows = []
    for x in (W0, W1):
        rows.append([bm.verts.new((x, v0 + y, z)) for (y, z) in prof])
    for i in range(len(prof) - 1):
        bm.faces.new((rows[0][i], rows[1][i], rows[1][i + 1], rows[0][i + 1]))


def box(bm, x0, x1, y0, y1, z0, z1, bevel=0.0):
    """Axis box; bevel>0 chamfers the front edges (z1) by that amount."""
    b = bevel
    if b <= 0:
        pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        back = [bm.verts.new((x, y, z0)) for x, y in pts]
        front = [bm.verts.new((x, y, z1)) for x, y in pts]
        bm.faces.new(front)
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((back[i], back[j], front[j], front[i]))
        return
    pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    inner = [(x0 + b, y0 + b), (x1 - b, y0 + b), (x1 - b, y1 - b), (x0 + b, y1 - b)]
    back = [bm.verts.new((x, y, z0)) for x, y in pts]
    mid = [bm.verts.new((x, y, z1 - b)) for x, y in pts]
    front = [bm.verts.new((x, y, z1)) for x, y in inner]
    bm.faces.new(front)
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((back[i], back[j], mid[j], mid[i]))
        bm.faces.new((mid[i], mid[j], front[j], front[i]))


def ogee(n, h, d, reverse=False):
    """Cyma recta from (0,0) to (h, d): S-curve, returned as (y, z)."""
    out = []
    for i in range(n + 1):
        t = i / n
        s = 0.5 - 0.5 * math.cos(math.pi * t)
        s = s + 0.18 * math.sin(2 * math.pi * t) * (-1 if reverse else 1)
        out.append((h * t, d * s))
    return out


def build_high():
    bm = bmesh.new()
    # backing plane slightly below z=0 so every texel ray hits something
    box(bm, W0, W1, -0.05, S + 0.05, -0.06, -0.02)

    # plain: flat face with a small bead at both edges
    v0, v1 = BANDS["plain"]
    extrude_profile(bm, [(0, 0.0), (0.012, 0.012), (0.024, 0.018), (0.036, 0.012), (0.044, 0.006),
                         (0.116, 0.006), (0.124, 0.012), (0.136, 0.018), (0.148, 0.012), (0.16, 0.0)], v0)

    # ashlar: two courses, blocks 0.5 m staggered, chamfered faces, joint 0.012
    v0, v1 = BANDS["ashlar"]
    for c in range(2):
        y0 = v0 + c * 0.2
        off = 0.25 * c
        for k in range(-1, 5):
            x0 = k * 0.5 + off
            box(bm, x0 + 0.006, x0 + 0.5 - 0.006, y0 + 0.006, y0 + 0.2 - 0.006, -0.02, 0.012, bevel=0.008)

    # rustic: one 0.4 m course, 0.5 m stones, deep 0.03 channel, bigger chamfer, slightly domed face
    v0, v1 = BANDS["rustic"]
    for k in range(-1, 5):
        x0 = k * 0.5
        box(bm, x0 + 0.018, x0 + 0.5 - 0.018, v0 + 0.018, v1 - 0.018, -0.02, 0.03, bevel=0.022)
        box(bm, x0 + 0.06, x0 + 0.44, v0 + 0.06, v1 - 0.06, 0.03, 0.036)

    # flute: fillets with concave flutes (sampled half circles cut into the face)
    v0, v1 = BANDS["flute"]
    prof = [(0, 0.0), (0.012, 0.02)]
    n_fl, fil, fw = 5, 0.012, (0.24 - 0.024 - 6 * 0.012) / 5
    y = 0.012
    for f in range(n_fl):
        y += fil
        prof.append((y, 0.02))
        for i in range(1, 8):
            a = math.pi * i / 8
            prof.append((y + fw * (1 - math.cos(a)) / 2, 0.02 - 0.45 * fw / 2 * math.sin(a)))
        y += fw
        prof.append((y, 0.02))
    prof += [(0.228 - 0.0, 0.02), (0.24, 0.0)]
    extrude_profile(bm, prof, v0)

    # frame (architrave): outer bead, two stepped fascias, inner cyma
    v0, v1 = BANDS["frame"]
    prof = [(0, 0.0), (0.01, 0.03), (0.075, 0.03), (0.08, 0.04), (0.13, 0.04)]
    prof += [(0.13 + y, 0.04 + z) for (y, z) in ogee(6, 0.03, 0.015)[1:]]
    prof += [(0.165, 0.062), (0.172, 0.064), (0.18, 0.0)]
    extrude_profile(bm, prof, v0)

    # egg-and-dart: half-ellipsoid eggs in a frame, darts between
    v0, v1 = BANDS["egg"]
    extrude_profile(bm, [(0, 0.0), (0.004, 0.03), (0.016, 0.03), (0.02, 0.012), (0.1, 0.012),
                         (0.104, 0.03), (0.116, 0.03), (0.12, 0.0)], v0)
    period = 0.1
    for k in range(-2, 22):
        cx = k * period + period / 2
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1, location=(cx, v0 + 0.06, 0.012))
        egg = bpy.context.active_object
        egg.scale = (0.034, 0.04, 0.022)
        egg.name = "egg_%d" % k
        box(bm, k * period - 0.004, k * period + 0.004, v0 + 0.03, v0 + 0.09, 0.0, 0.026, bevel=0.003)

    # dentil: blocks 0.06 wide, 0.04 gap
    v0, v1 = BANDS["dentil"]
    extrude_profile(bm, [(0, 0.0), (0.006, 0.01), (0.114, 0.01), (0.12, 0.0)], v0)
    for k in range(-2, 22):
        x0 = k * 0.1 + 0.02
        box(bm, x0, x0 + 0.06, v0 + 0.012, v0 + 0.104, 0.0, 0.045, bevel=0.004)

    # cornice crown: bed mould, corona (drip), cyma recta, top fillet
    v0, v1 = BANDS["cornice"]
    prof = [(0, 0.0), (0.02, 0.02)]
    prof += [(0.02 + y, 0.02 + z) for (y, z) in ogee(6, 0.06, 0.03, reverse=True)[1:]]
    prof += [(0.085, 0.05), (0.09, 0.075), (0.19, 0.075), (0.195, 0.06), (0.205, 0.06)]
    prof += [(0.205 + y, 0.06 + z) for (y, z) in ogee(10, 0.13, 0.05)[1:]]
    prof += [(0.345, 0.115), (0.36, 0.115), (0.37, 0.06), (0.38, 0.0)]
    extrude_profile(bm, prof, v0)

    ob = new_obj("trim_high", bm)
    eggs = [o for o in bpy.context.scene.objects if o.name.startswith("egg_")]
    for o in eggs:
        o.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    ob.data.validate()
    return ob


def build_low():
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in ((0, 0, 0), (S, 0, 0), (S, S, 0), (0, S, 0))]
    f = bm.faces.new(vs)
    uv = bm.loops.layers.uv.new("UVMap")
    for loop, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        loop[uv].uv = c
    return new_obj("trim_low", bm)


def stone_material():
    m = bpy.data.materials.new("M_NS_TrimHigh")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.7, 0.7, 0.7)
    img = nt.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(ALBEDO_SRC)
    img.projection = "BOX"
    img.projection_blend = 0.3
    tint = nt.nodes.new("ShaderNodeMix")
    tint.data_type = "RGBA"
    tint.blend_type = "MULTIPLY"
    tint.inputs["Factor"].default_value = 1.0
    tint.inputs[7].default_value = (1.08, 1.0, 0.86, 1.0)   # cream limestone
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], img.inputs["Vector"])
    nt.links.new(img.outputs["Color"], tint.inputs[6])
    nt.links.new(tint.outputs[2], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return m


def bake(low, high, kind, name, colorspace):
    img = bpy.data.images.new(name, RES, RES, alpha=False, float_buffer=(kind == "NORMAL"))
    img.colorspace_settings.name = colorspace
    m = low.data.materials[0]
    node = m.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    m.node_tree.nodes.active = node
    bpy.ops.object.select_all(action="DESELECT")
    high.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    sc = bpy.context.scene
    kw = dict(type=kind, use_selected_to_active=True, cage_extrusion=0.2, max_ray_distance=0.4, margin=0)
    if kind == "DIFFUSE":
        kw["pass_filter"] = {"COLOR"}
    bpy.ops.object.bake(**kw)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(RES, RES, 4)
    m.node_tree.nodes.remove(node)
    return a


def save(arr, path, colorspace="sRGB"):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    img.colorspace_settings.name = colorspace
    img.pixels[:] = np.clip(arr, 0, 1).ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()


def main():
    os.makedirs(TEX, exist_ok=True)
    clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = SAMPLES
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        prefs.compute_device_type = "CUDA"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception as e:
        print("[trim] GPU not set:", e)
    high = build_high()
    low = build_low()
    high.data.materials.append(stone_material())
    lm = bpy.data.materials.new("M_NS_TrimLow")
    lm.use_nodes = True
    low.data.materials.append(lm)

    nrm = bake(low, high, "NORMAL", "nrm", "Non-Color")
    sc.world = bpy.data.worlds.new("w")
    ao = bake(low, high, "AO", "ao", "Non-Color")
    col = bake(low, high, "DIFFUSE", "col", "sRGB")

    aoc = ao[..., :3].mean(axis=2, keepdims=True)
    # lift the source to Nisantasi cream limestone: target mean about sRGB (0.80, 0.74, 0.63)
    lin = col[..., :3]
    target = np.array([0.80, 0.74, 0.63])   # byte image pixels are sRGB-encoded values
    lin = lin / lin.reshape(-1, 3).mean(axis=0) * target
    col = col.copy()
    col[..., :3] = lin
    base = col.copy()
    base[..., :3] = col[..., :3] * (0.3 + 0.7 * aoc ** 1.4)   # cavity darkening in the albedo so mouldings read at 10-30 m
    # glTF ORM packing: R occlusion, G roughness, B metallic (0: stone is never metal)
    rough = np.ones_like(col)
    rough[..., 0:1] = aoc
    rough[..., 1:2] = np.clip(0.72 + 0.2 * (1.0 - aoc), 0, 1)
    rough[..., 2:3] = 0.0
    save(nrm, os.path.join(TEX, "ns_trim_normal.png"), "Non-Color")
    # final cream grade on the written values: mean sRGB (0.78, 0.71, 0.58), warm limestone as in the concept
    m3 = base[..., :3].reshape(-1, 3).mean(axis=0)
    base[..., :3] = base[..., :3] / m3 * np.array([0.78, 0.71, 0.58])
    save(base, os.path.join(TEX, "ns_trim_basecolor.png"), "sRGB")
    save(rough, os.path.join(TEX, "ns_trim_orm.png"), "Non-Color")

    layout = {"sheet_m": S, "res": RES, "u_per_m": 1.0 / S,
              "bands": {k: {"v0": v0 / S, "v1": v1 / S, "height_m": round(v1 - v0, 3)} for k, (v0, v1) in BANDS.items()},
              "source_albedo": "polyhaven beige_wall_001 (CC0-1.0)",
              "tris_high": sum(len(p.vertices) - 2 for p in high.data.polygons)}
    with open(os.path.join(OUT, "trim_layout.json"), "w") as f:
        json.dump(layout, f, indent=1)
    # quick sanity: normal map must not be flat (bake really hit the high poly)
    dev = float(np.abs(nrm[..., 2] - 1.0).mean())
    print("[trim] done res=%d high_tris=%d normal_dev=%.4f" % (RES, layout["tris_high"], dev))
    assert dev > 0.005, "normal bake looks flat"


main()
