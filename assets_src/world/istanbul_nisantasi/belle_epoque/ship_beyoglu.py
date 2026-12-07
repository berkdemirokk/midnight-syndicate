"""Beyoglu variant set of the Belle Epoque kit (Taksim / Istiklal): 5-6 upper floors, segmental arch window heads with
carved tympana, three-step balcony brackets, scroll railing alpha cards, flower boxes with flower cards, five tints
(cream, ochre, grey stone, pale rose, dark).

Run:  blender -b -P ship_beyoglu.py -- [--render]
Out:  game/assets/world/istanbul_nisantasi/kit/beyoglu/ns_by_<v>_{lod0,lod1,imp}.glb, kit_beyoglu.json
      game/assets/world/istanbul_nisantasi/kit/textures/ns_iron_scroll.png, ns_flowers.png (+ ns_by_<v>_imp_*.png)
      --render: out/renders/by_elevation_{day,night}.png (Blender review)
Budget (lead, 2026-12-07): LOD0 <= 9.5k tris per block, LOD1 <= 40 %, impostor box 10 tris.
Same origin, axes and materials as ship_kit.py; the game binds them with world/istanbul_nisantasi/ns_kit.gd's
material table (two extra names: M_NS_IronCard and M_NS_Flowers, alpha scissor).
"""
import bpy, os, sys, json, math, shutil
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ns_family as nf
import facade_kit as fk
import impostor_lod as il
import ship_kit as sk

OUT_DIR = os.path.join(sk.GAME_KIT, "beyoglu")
RENDER = "--render" in sys.argv

# id -> (bays, upper floors, seed, oriel bay, balcony floors, full-width balcony floor, tint, width, depth)
VARIANTS = {
    "a": (5, 5, 201, None, (1, 3), None, "cream", 15.0, 15.0),
    "b": (4, 6, 202, 1, (2,), 6, "rose", 12.0, 14.0),
    "c": (5, 5, 203, None, (1,), 5, "ochre", 15.0, 15.0),
    "d": (4, 5, 204, 2, (1, 4), None, "grey", 12.0, 14.0),
    "e": (4, 6, 205, None, (1, 3, 5), None, "dark", 12.0, 14.0),
}

# old Taksim block -> (width_m, depth_m, Beyoglu variants side by side); ns_kit.gd squeezes them to the old footprint
TAKSIM = {"bld_tk_a1": (11.12, 15.31, "b"), "bld_tk_a2": (8.97, 14.31, "d"), "bld_tk_a3": (13.32, 15.31, "a"),
          "bld_tk_a4": (9.6, 15.31, "e"), "bld_tk_a5": (10.8, 15.31, "d"), "bld_tk_a6": (13.4, 15.31, "c"),
          "bld_tk_b1": (21.32, 16.31, "bd"), "bld_tk_c1": (26.2, 20.82, "ae"), "bld_tk_c2": (22.2, 19.82, "eb")}


def taksim_map():
    out = {}
    for old, (w, d, vs) in TAKSIM.items():
        tot = sum(VARIANTS[v][7] for v in vs)
        s, x, parts = w / tot, -tot / 2, []
        for v in vs:
            vw = VARIANTS[v][7]
            parts.append({"kit": "beyoglu/ns_by_" + v, "x": round((x + vw / 2) * s, 3), "sx": round(s, 4),
                          "sz": round(d / VARIANTS[v][8], 4)})
            x += vw
        out[old] = {"parts": parts}
    return out


def disc_mask(h, w, cx, cy, r):
    yy, xx = np.ogrid[0:h, 0:w]
    return (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r


def iron_scroll(n=512):
    """1 m of railing (u) by 1 m (v): rails, balusters every 1/8 m, a pair of C-scrolls per half metre."""
    a = np.zeros((n, n), np.float32)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    lw = 0.012
    a[(yy < 0.04) | (yy > 0.96)] = 1
    for i in range(9):
        a[np.abs(xx - i / 8) < lw] = 1
    for cx in (0.25, 0.75):
        for cy, sgn in ((0.36, 1), (0.64, -1)):
            r = np.hypot(xx - cx, (yy - cy) * 1.0)
            ring = np.abs(r - 0.1) < lw
            ang = np.arctan2(yy - cy, xx - cx) * sgn
            a[ring & (ang > -2.6)] = 1
            a[np.hypot(xx - cx - 0.02, yy - cy) < 0.025] = 1
        a[(np.abs(yy - 0.5) < lw) & (np.abs(xx - cx) < 0.13)] = 1
    rgb = np.zeros((n, n, 3), np.float32) + 0.035
    return rgb, a


def flowers(w=512, h=256, seed=9):
    """1.2 m by 0.43 m of planting: leaf blobs below, blossom clusters above (geranium red, pink, white, violet)."""
    rng = np.random.default_rng(seed)
    rgb = np.zeros((h, w, 3), np.float32)
    a = np.zeros((h, w), np.float32)
    for _ in range(260):
        cx, cy = rng.uniform(0, w), rng.uniform(0, h * 0.75)
        r = rng.uniform(6, 16)
        m = disc_mask(h, w, cx, cy, r)
        g = rng.uniform(0.18, 0.38)
        rgb[m] = (g * 0.35, g, g * 0.3)
        a[m] = 1
    palette = [(0.75, 0.06, 0.08), (0.9, 0.35, 0.5), (0.92, 0.9, 0.86), (0.5, 0.25, 0.65), (0.95, 0.55, 0.15)]
    for _ in range(46):
        col = palette[rng.integers(len(palette))]
        cx, cy = rng.uniform(0, w), rng.uniform(h * 0.35, h * 0.92)
        for _ in range(9):
            m = disc_mask(h, w, cx + rng.normal(0, 7), cy + rng.normal(0, 6), rng.uniform(3, 6))
            rgb[m] = np.array(col) * rng.uniform(0.8, 1.1)
            a[m] = 1
    return rgb, a


def save_rgba(rgb, a, path):
    h, w = a.shape
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    out = np.ones((h, w, 4), np.float32)
    out[..., :3] = rgb
    out[..., 3] = a
    img.pixels[:] = out[::-1].ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(fk.TEX, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for file, (rgb, a) in (("ns_iron_scroll.png", iron_scroll()), ("ns_flowers.png", flowers())):
        save_rgba(rgb, a, os.path.join(fk.TEX, file))
        shutil.copyfile(os.path.join(fk.TEX, file), os.path.join(sk.GAME_TEX, file))
    nf.set_style("beyoglu")
    sk.GAME_KIT = OUT_DIR   # impostor box GLBs beside the LODs; their maps stay in the shared kit/textures
    rep = {"variants": {}, "lod0_max_tris": sk.LOD0_MAX, "style": "beyoglu"}
    for vid, spec in VARIANTS.items():
        kid = "by_" + vid
        mats = il.fresh(True)
        ob0, top = sk.build(kid, spec, mats, 0)
        t0 = fk.tris(ob0)
        sk.export(ob0, os.path.join(OUT_DIR, "ns_%s_lod0.glb" % kid))
        ob1, _ = sk.build(kid, spec, mats, 1)
        t1 = fk.tris(ob1)
        sk.export(ob1, os.path.join(OUT_DIR, "ns_%s_lod1.glb" % kid))
        bpy.data.objects.remove(ob1)
        imp = sk.impostor_box(kid, ob0, spec[7], spec[8], top)
        rep["variants"]["ns_" + kid] = {"width": spec[7], "depth": spec[8], "height": round(top, 2), "tint": spec[6],
                                        "upper_floors": spec[1], "lod0_tris": t0, "lod1_tris": t1,
                                        "lod1_ratio": round(t1 / t0, 3), "impostor": imp,
                                        "surfaces_lod0": len(ob0.data.materials)}
        print("[beyoglu]", kid, rep["variants"]["ns_" + kid])
        assert t0 <= sk.LOD0_MAX and t1 <= 0.4 * t0, (vid, t0, t1)
    rep["taksim"] = taksim_map()
    with open(os.path.join(OUT_DIR, "kit_beyoglu.json"), "w", newline="\n") as f:
        json.dump(rep, f, indent=1)
    if RENDER:
        for tod in ("day", "night"):
            mats = il.fresh(tod == "night")
            x = 0.0
            for vid, spec in VARIANTS.items():
                ob, _ = sk.build("by_" + vid, spec, mats, 0)
                ob.location.x = x + spec[7] / 2
                x += spec[7]
            fk.street(x, tod == "night")
            fk.lights(x, tod == "night")
            fk.render(tod, x)
            for shot in ("street", "elevation"):
                src = os.path.join(fk.REN, "ns_%s_%s.png" % (shot, tod))
                os.replace(src, os.path.join(fk.REN, "by_%s_%s.png" % (shot, tod)))


if __name__ == "__main__":
    main()
