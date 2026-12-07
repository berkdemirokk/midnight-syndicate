"""Nisantasi Belle Epoque facade family: modular pieces mapped onto the ns_trim sheet, and a block assembler.

Pure bmesh geometry, no bpy operators, so the same module can be imported by a later kit generator.
Conventions: metres, Z up, X along the facade, the street side faces -Y ("proud" means toward -Y).
Depth targets from CONCEPT_PARITY_PLAN P1: cornice >= 0.25 m proud, window surround >= 0.15 m,
balcony 0.8-1.0 m out, boutique glass >= 0.6 m behind the facade line.

Materials (slot names; the game side maps them later): M_NS_Trim (trim sheet), M_NS_Wall (tiling cream stone),
M_WindowAtlas, M_ShopInterior, M_Frame, M_SignBand, M_Metal_Painted, M_NS_Roof.
"""
import json, math, os, random
import bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
_LAYOUT = json.load(open(os.path.join(HERE, "out", "trim_layout.json")))
BANDS = {k: (b["v0"], b["v1"]) for k, b in _LAYOUT["bands"].items()}
SHEET = _LAYOUT["sheet_m"]
WALL_TILE = 2.4   # metres per tile of the wall texture

MATS = ["M_NS_Trim", "M_NS_Wall", "M_WindowAtlas", "M_ShopInterior", "M_Frame", "M_SignBand",
        "M_Metal_Painted", "M_NS_Roof", "M_NS_Awning", "M_NS_IronCard", "M_NS_Flowers"]

# "nisantasi" or "beyoglu" (Taksim/Istiklal: arched window heads, three-step corbels, scroll railing cards, flower boxes)
STYLE = "nisantasi"


def set_style(style):
    global STYLE
    STYLE = style

# invented shop names for the fascia (no real brands)
SHOP_NAMES = ["MAISON LERA", "ATELIER SEVAL", "KALEM & IPEK", "ROSE TERZI", "NOVA SOIE", "LIVA",
              "ARDEN COUTURE", "MIRA & DEFNE", "ESTEL", "SAFIR"]
STRIP_M = 0.7     # walls are cut into horizontal strips this tall so vertex AO and the wash mask have samples

# LOD level for everything built after set_lod(): 0 full, 1 distance version (cornice lines, openings, balcony slabs
# and rails stay as geometry; consoles, keystones, aprons, balusters, modillions and lettering go; thin boxes lose sides)
LOD = 0


def set_lod(level):
    global LOD, STRIP_M
    LOD = level
    STRIP_M = 0.7 if level == 0 else 1.8

# measured depths, written into the report so the targets are checked, not assumed
DEPTH = {"cornice": 0.42, "surround": 0.16, "hood": 0.24, "balcony": 0.9, "shop_recess": 0.7,
         "pilaster": 0.1, "string": 0.14, "oriel": 0.65, "window_reveal": 0.24}

FLOOR_H = 3.4
GROUND_H = 4.6
BAY_W = 3.0


class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.signs = []     # (x centre, d front, z centre, width, name) for fascia lettering
        self.uplights = []  # (x, d) in-ground uplight positions at the foot of the piers

    def quad(self, pts, mat, uvs):
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        f.material_index = MATS.index(mat)
        for loop, c in zip(f.loops, uvs):
            loop[self.uv].uv = c
        return f

    def poly(self, pts, mat, uvs):
        return self.quad(pts, mat, uvs)


def P(x, d, z):
    """x along facade, d proud of the wall line (toward the street), z up -> Blender coords."""
    return (x, -d, z)


def band_uv(band, u0, length, flip=False):
    v0, v1 = BANDS[band]
    u1 = u0 + length / SHEET
    if flip:
        return [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


def band_uv_vertical(band, u0, length):
    """Band runs up the element (pilasters, piers): u follows z."""
    v0, v1 = BANDS[band]
    u1 = u0 + length / SHEET
    return [(u0, v1), (u0, v0), (u1, v0), (u1, v1)]


def wall_uv(pts):
    return [(p[0] / WALL_TILE, p[2] / WALL_TILE) for p in pts]


# ---------------------------------------------------------------- primitives

def tbox(m, x0, x1, d0, d1, z0, z1, front="plain", vertical=False, mat="M_NS_Trim", sides=True, top=True, bottom=True):
    """Trim-mapped box proud of the wall from d0 to d1. Front face gets `front`, the rest `plain`."""
    w, h, dp = x1 - x0, z1 - z0, d1 - d0
    if LOD >= 1 and dp < 0.2:
        sides = top = False          # thin relief: front face only at distance
    fr = [P(x0, d1, z0), P(x1, d1, z0), P(x1, d1, z1), P(x0, d1, z1)]
    if mat != "M_NS_Trim":
        m.quad(fr, mat, [(0, 0), (1, 0), (1, 1), (0, 1)])
    elif vertical:
        m.quad(fr, mat, band_uv_vertical(front, x0 * 0.37, h))
    else:
        m.quad(fr, mat, band_uv(front, x0 / SHEET, w))
    pu = lambda L: band_uv("plain", x0 / SHEET, L)
    if top:
        m.quad([P(x0, d1, z1), P(x1, d1, z1), P(x1, d0, z1), P(x0, d0, z1)], mat if mat != "M_NS_Trim" else "M_NS_Trim", pu(w))
    if bottom:
        m.quad([P(x0, d0, z0), P(x1, d0, z0), P(x1, d1, z0), P(x0, d1, z0)], mat if mat != "M_NS_Trim" else "M_NS_Trim", pu(w))
    if sides:
        m.quad([P(x0, d0, z0), P(x0, d1, z0), P(x0, d1, z1), P(x0, d0, z1)], mat, band_uv_vertical("plain", 0, h))
        m.quad([P(x1, d1, z0), P(x1, d0, z0), P(x1, d0, z1), P(x1, d1, z1)], mat, band_uv_vertical("plain", 0, h))


def wall_with_opening(m, x0, x1, z0, z1, ox0, ox1, oz0, oz1, reveal):
    """Wall rectangle with one opening; reveal faces go back `reveal` metres (into the wall = negative d)."""
    rects = [(x0, ox0, z0, z1), (ox1, x1, z0, z1), (ox0, ox1, z0, oz0), (ox0, ox1, oz1, z1)]
    for a, b, c, e in rects:
        wall_rect(m, a, b, c, e)
    r = -reveal
    pu = lambda L: band_uv("plain", 0, L)
    m.quad([P(ox0, 0, oz0), P(ox0, r, oz0), P(ox0, r, oz1), P(ox0, 0, oz1)], "M_NS_Trim", band_uv_vertical("plain", 0, oz1 - oz0))
    m.quad([P(ox1, r, oz0), P(ox1, 0, oz0), P(ox1, 0, oz1), P(ox1, r, oz1)], "M_NS_Trim", band_uv_vertical("plain", 0, oz1 - oz0))
    m.quad([P(ox0, 0, oz1), P(ox1, 0, oz1), P(ox1, r, oz1), P(ox0, r, oz1)], "M_NS_Trim", pu(ox1 - ox0))
    m.quad([P(ox0, r, oz0), P(ox1, r, oz0), P(ox1, 0, oz0), P(ox0, 0, oz0)], "M_NS_Trim", pu(ox1 - ox0))


def wall_rect(m, x0, x1, z0, z1):
    if x1 - x0 < 1e-4 or z1 - z0 < 1e-4:
        return
    n = max(1, int(math.ceil((z1 - z0) / STRIP_M)))
    for i in range(n):
        a, b = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
        pts = [P(x0, 0, a), P(x1, 0, a), P(x1, 0, b), P(x0, 0, b)]
        m.quad(pts, "M_NS_Wall", wall_uv(pts))


def plain_wall(m, x0, x1, z0, z1):
    wall_rect(m, x0, x1, z0, z1)


def pane(m, x0, x1, z0, z1, d, mat, rng):
    """Glass at depth d (negative = behind the wall line). Atlas cell chosen per window."""
    if mat == "M_WindowAtlas":
        c = rng.randrange(16)
        cu, cv = (c % 4) / 4.0, (c // 4) / 4.0
        uvs = [(cu, cv), (cu + 0.25, cv), (cu + 0.25, cv + 0.25), (cu, cv + 0.25)]
    else:
        uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
    m.quad([P(x0, d, z0), P(x1, d, z0), P(x1, d, z1), P(x0, d, z1)], mat, uvs)


def surround(m, ox0, ox1, oz0, oz1, w=0.16, proud=DEPTH["surround"], sill_extra=True):
    """Architrave ring round an opening, frame band, >= 0.15 m proud."""
    tbox(m, ox0 - w, ox0, 0, proud, oz0, oz1 + w, front="frame", vertical=True)
    tbox(m, ox1, ox1 + w, 0, proud, oz0, oz1 + w, front="frame", vertical=True)
    tbox(m, ox0, ox1, 0, proud, oz1, oz1 + w, front="frame", sides=False)
    if sill_extra:
        tbox(m, ox0 - w - 0.08, ox1 + w + 0.08, 0, proud + 0.04, oz0 - 0.1, oz0, front="plain")


def hood(m, ox0, ox1, oz1, w=0.16):
    """Window cornice hood with consoles and a keystone."""
    z = oz1 + w
    tbox(m, ox0 - w - 0.12, ox1 + w + 0.12, 0, DEPTH["hood"], z + 0.04, z + 0.22, front="egg")
    if LOD >= 1:
        return
    for x in (ox0 - w - 0.06, ox1 + w - 0.06):
        tbox(m, x, x + 0.12, 0, DEPTH["hood"] - 0.04, z - 0.3, z + 0.04, front="flute", vertical=True)
    xc = (ox0 + ox1) / 2
    tbox(m, xc - 0.11, xc + 0.11, 0, DEPTH["surround"] + 0.04, oz1 - 0.06, z + 0.04, front="rustic", vertical=True)


def arch_hood(m, ox0, ox1, oz1, w=0.16):
    """Beyoglu: segmental arch over the opening (archivolt ring 0.18 m proud), carved tympanum, keystone."""
    cx = (ox0 + ox1) / 2
    half = (ox1 - ox0) / 2 + w
    rise = 0.42
    r = (half * half + rise * rise) / (2 * rise)
    cz = oz1 + w + rise - r
    a0 = math.asin(half / r)
    n = 7 if LOD == 0 else 4
    ring = 0.2
    u = 0.0
    for i in range(n):
        t0 = -a0 + 2 * a0 * i / n
        t1 = -a0 + 2 * a0 * (i + 1) / n
        p0 = (cx + r * math.sin(t0), cz + r * math.cos(t0))
        p1 = (cx + r * math.sin(t1), cz + r * math.cos(t1))
        q0 = (cx + (r + ring) * math.sin(t0), cz + (r + ring) * math.cos(t0))
        q1 = (cx + (r + ring) * math.sin(t1), cz + (r + ring) * math.cos(t1))
        L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        dd = 0.18
        m.quad([P(p0[0], dd, p0[1]), P(p1[0], dd, p1[1]), P(q1[0], dd, q1[1]), P(q0[0], dd, q0[1])], "M_NS_Trim", band_uv("frame", u, L))
        m.quad([P(p1[0], 0, p1[1]), P(p0[0], 0, p0[1]), P(p0[0], dd, p0[1]), P(p1[0], dd, p1[1])], "M_NS_Trim", band_uv("plain", u, L))
        if LOD == 0:
            m.quad([P(q0[0], dd, q0[1]), P(q1[0], dd, q1[1]), P(q1[0], 0, q1[1]), P(q0[0], 0, q0[1])], "M_NS_Trim", band_uv("plain", u, L))
        u += L / SHEET
    # carved tympanum between the opening head and the arch, slightly proud
    tbox(m, ox0, ox1, 0, 0.05, oz1 + w, oz1 + w + rise * 0.75, front="egg")
    if LOD == 0:
        tbox(m, cx - 0.12, cx + 0.12, 0, 0.24, oz1 + w + rise - 0.2, oz1 + w + rise + ring + 0.06, front="rustic", vertical=True)


def flower_box(m, x0, x1, d0, z):
    """Planter on the sill or balcony with crossed flower cards (alpha), 0.45 m tall."""
    tbox(m, x0, x1, d0, d0 + 0.22, z, z + 0.2, mat="M_Frame", top=False)
    for k in range(2):
        dd = d0 + 0.07 + 0.08 * k
        pts = [P(x0 + 0.02, dd, z + 0.12), P(x1 - 0.02, dd, z + 0.12), P(x1 - 0.02, dd, z + 0.55), P(x0 + 0.02, dd, z + 0.55)]
        L = (x1 - x0) / 1.2
        uvs = [(0, 0), (L, 0), (L, 1), (0, 1)]
        m.quad(pts, "M_NS_Flowers", uvs)
        m.quad(pts[::-1], "M_NS_Flowers", uvs[::-1])


def iron_card(m, x0, x1, d, z0, height=1.0):
    """Beyoglu scroll railing as an alpha card (front and back) with a solid top rail."""
    tbox(m, x0, x1, d - 0.035, d, z0 + height - 0.035, z0 + height, mat="M_Metal_Painted")
    L = (x1 - x0) / 1.0
    pts = [P(x0, d - 0.02, z0), P(x1, d - 0.02, z0), P(x1, d - 0.02, z0 + height - 0.035), P(x0, d - 0.02, z0 + height - 0.035)]
    uvs = [(0, 0), (L, 0), (L, 1), (0, 1)]
    m.quad(pts, "M_NS_IronCard", uvs)
    m.quad(pts[::-1], "M_NS_IronCard", uvs[::-1])


def iron_rail(m, x0, x1, d, z0, height=1.0, n=None):
    if STYLE == "beyoglu":
        return iron_card(m, x0, x1, d, z0, height)
    """Wrought-iron rail: rails, balusters and a scroll panel per metre (prisms, M_Metal_Painted)."""
    t = 0.035
    tbox(m, x0, x1, d - t, d, z0 + height - t, z0 + height, mat="M_Metal_Painted")
    tbox(m, x0, x1, d - t, d, z0 + 0.08, z0 + 0.08 + t, mat="M_Metal_Painted")
    if LOD >= 1:   # a few posts only
        for i in range(4):
            x = x0 + (x1 - x0) * i / 3 - 0.01
            m.quad([P(x, d, z0 + 0.08), P(x + 0.02, d, z0 + 0.08), P(x + 0.02, d, z0 + height), P(x, d, z0 + height)],
                   "M_Metal_Painted", [(0, 0), (1, 0), (1, 1), (0, 1)])
        return
    n = n or max(4, int((x1 - x0) / 0.12))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n - 0.008
        tbox(m, x, x + 0.016, d - 0.024, d - 0.008, z0 + 0.08, z0 + height, mat="M_Metal_Painted", top=False, bottom=False)
    # scroll hints: a diamond of bars in each metre
    k = max(1, int((x1 - x0) / 1.0))
    for j in range(k):
        cx = x0 + (j + 0.5) * (x1 - x0) / k
        cz = z0 + 0.08 + (height - 0.08) / 2
        for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
            a = (cx, cz)
            b = (cx + sx * 0.22, cz)
            c = (cx, cz + sz * 0.3)
            for (px, pz), (qx, qz) in ((b, c),):
                dx, dz = qx - px, qz - pz
                L = math.hypot(dx, dz)
                nx, nz = -dz / L * 0.009, dx / L * 0.009
                dd = d - 0.016
                m.quad([P(px - nx, dd, pz - nz), P(qx - nx, dd, qz - nz), P(qx + nx, dd, qz + nz), P(px + nx, dd, pz + nz)],
                       "M_Metal_Painted", [(0, 0), (1, 0), (1, 1), (0, 1)])
                m.quad([P(px + nx, dd, pz + nz), P(qx + nx, dd, qz + nz), P(qx - nx, dd, qz - nz), P(px - nx, dd, pz - nz)],
                       "M_Metal_Painted", [(0, 0), (1, 0), (1, 1), (0, 1)])


# ---------------------------------------------------------------- pieces

def piece_window(m, x, z, rng, w=BAY_W, h=FLOOR_H, ornate=True):
    ow, oh, sill = 1.25, 2.25, 0.85
    ox0, ox1 = x + (w - ow) / 2, x + (w + ow) / 2
    oz0, oz1 = z + sill, z + sill + oh
    wall_with_opening(m, x, x + w, z, z + h, ox0, ox1, oz0, oz1, DEPTH["window_reveal"])
    pane(m, ox0, ox1, oz0, oz1, -DEPTH["window_reveal"], "M_WindowAtlas", rng)
    if LOD == 0:
        tbox(m, (ox0 + ox1) / 2 - 0.03, (ox0 + ox1) / 2 + 0.03, -DEPTH["window_reveal"], -DEPTH["window_reveal"] + 0.05, oz0, oz1, mat="M_Frame")
    surround(m, ox0, ox1, oz0, oz1)
    if STYLE == "beyoglu":
        arch_hood(m, ox0, ox1, oz1)
        if rng.random() < 0.35:
            flower_box(m, ox0 - 0.05, ox1 + 0.05, DEPTH["surround"], oz0)
    elif ornate:
        hood(m, ox0, ox1, oz1)
    if LOD == 0:   # carved apron under the sill
        tbox(m, ox0 + 0.05, ox1 - 0.05, 0, 0.05, oz0 - 0.55, oz0 - 0.12, front="ashlar")


def piece_balcony(m, x, z, rng, w=BAY_W, h=FLOOR_H, full_width=False):
    ow, oh = 1.25, 2.6
    ox0, ox1 = x + (w - ow) / 2, x + (w + ow) / 2
    oz0, oz1 = z + 0.12, z + 0.12 + oh
    wall_with_opening(m, x, x + w, z, z + h, ox0, ox1, oz0, oz1, DEPTH["window_reveal"])
    pane(m, ox0, ox1, oz0, oz1, -DEPTH["window_reveal"], "M_WindowAtlas", rng)
    if LOD == 0:
        tbox(m, (ox0 + ox1) / 2 - 0.03, (ox0 + ox1) / 2 + 0.03, -DEPTH["window_reveal"], -DEPTH["window_reveal"] + 0.05, oz0, oz1, mat="M_Frame")
    surround(m, ox0, ox1, oz0, oz1, sill_extra=False)
    if STYLE == "beyoglu":
        arch_hood(m, ox0, ox1, oz1)
    else:
        hood(m, ox0, ox1, oz1)
    bx0, bx1 = (x + 0.05, x + w - 0.05) if full_width else (ox0 - 0.45, ox1 + 0.45)
    bd = DEPTH["balcony"]
    tbox(m, bx0, bx1, 0, bd, z - 0.06, z + 0.12, front="frame")
    for cx in ((bx0 + 0.25, bx1 - 0.25) if LOD == 0 else ()):
        # stone console under the slab, stepped taper
        tbox(m, cx - 0.1, cx + 0.1, 0, bd - 0.1, z - 0.3, z - 0.06, front="flute", vertical=True)
        tbox(m, cx - 0.08, cx + 0.08, 0, bd * 0.55, z - 0.6, z - 0.3, front="flute", vertical=True)
        if STYLE == "beyoglu":   # third step and a scroll drop: carved bracket
            tbox(m, cx - 0.06, cx + 0.06, 0, bd * 0.3, z - 0.85, z - 0.6, front="egg", vertical=True)
    iron_rail(m, bx0 + 0.04, bx1 - 0.04, bd - 0.02, z + 0.12)
    if STYLE == "beyoglu" and rng.random() < 0.6:
        flower_box(m, bx0 + 0.08, bx0 + 0.9, bd - 0.3, z + 0.12)
    for xs in ((bx0 + 0.04, bx1 - 0.04 - 0.035) if LOD == 0 else ()):
        tbox(m, xs, xs + 0.035, 0.05, bd - 0.02, z + 1.12 - 0.035, z + 1.12, mat="M_Metal_Painted", bottom=False)


def piece_oriel(m, x, z, rng, w=BAY_W, h=FLOOR_H):
    """Three-sided bay window, 0.65 m out, with a corbelled base and a cap."""
    plain_wall(m, x, x + 0.35, z, z + h)
    plain_wall(m, x + w - 0.35, x + w, z, z + h)
    od = DEPTH["oriel"]
    xa, xb = x + 0.35, x + w - 0.35
    xc0, xc1 = xa + od, xb - od
    zb, zt = z + 0.2, z + h - 0.15
    faces = [((xa, 0), (xc0, od)), ((xc0, od), (xc1, od)), ((xc1, od), (xb, 0))]
    u = 0.0
    for (ax, ad), (bx, bd_) in faces:
        L = math.hypot(bx - ax, bd_ - ad)
        # stone frame around a glass panel in each face
        fw = 0.14
        t = lambda s, dd=0.0: (ax + (bx - ax) * s, ad + (bd_ - ad) * s)
        s0, s1 = fw / L, 1 - fw / L
        pa, pb, pc, pd_ = t(0), t(s0), t(s1), t(1)
        for (p, q) in ((pa, pb), (pc, pd_)):
            m.quad([P(p[0], p[1], zb), P(q[0], q[1], zb), P(q[0], q[1], zt), P(p[0], p[1], zt)], "M_NS_Trim",
                   band_uv_vertical("frame", u, zt - zb))
        m.quad([P(pb[0], pb[1], zb), P(pc[0], pc[1], zb), P(pc[0], pc[1], zb + 0.85), P(pb[0], pb[1], zb + 0.85)],
               "M_NS_Trim", band_uv("ashlar", u, L))
        m.quad([P(pb[0], pb[1], zt - 0.3), P(pc[0], pc[1], zt - 0.3), P(pc[0], pc[1], zt), P(pb[0], pb[1], zt)],
               "M_NS_Trim", band_uv("frame", u, L))
        # recessed glass
        nx, nd = -(pd_[1] - pa[1]) / L * 0.07, (pd_[0] - pa[0]) / L * 0.07
        g0, g1 = (pb[0] + nx, pb[1] - nd), (pc[0] + nx, pc[1] - nd)
        c = rng.randrange(16)
        cu, cv = (c % 4) / 4.0, (c // 4) / 4.0
        m.quad([P(g0[0], g0[1], zb + 0.85), P(g1[0], g1[1], zb + 0.85), P(g1[0], g1[1], zt - 0.3), P(g0[0], g0[1], zt - 0.3)],
               "M_WindowAtlas", [(cu, cv), (cu + 0.25, cv), (cu + 0.25, cv + 0.25), (cu, cv + 0.25)])
        for (p, q, zz0, zz1) in (((pb, g0, zb + 0.85, zt - 0.3), (g1, pc, zb + 0.85, zt - 0.3)) if LOD == 0 else ()):
            m.quad([P(p[0], p[1], zz0), P(q[0], q[1], zz0), P(q[0], q[1], zz1), P(p[0], p[1], zz1)], "M_NS_Trim",
                   band_uv_vertical("plain", 0, zz1 - zz0))
        u += L / SHEET
    # base slab and cap (polygons over the footprint)
    foot = [(xa, 0), (xc0, od), (xc1, od), (xb, 0)]
    for zz, up in ((zb, False), (zt, True)):
        pts = [P(px, pd, zz) for px, pd in (foot if up else foot[::-1])]
        m.quad(pts, "M_NS_Trim", [(0, BANDS["plain"][0]), (0.3, BANDS["plain"][0]), (0.6, BANDS["plain"][1]), (0.9, BANDS["plain"][1])])
    # cap cornice and corbel below
    tbox(m, xa - 0.1, xb + 0.1, 0, od + 0.12, zt, zt + 0.22, front="dentil")
    tbox(m, xc0, xc1, 0, od - 0.05, zb - 0.35, zb, front="egg")
    if LOD == 0:
        tbox(m, xc0 + 0.3, xc1 - 0.3, 0, od * 0.6, zb - 0.75, zb - 0.35, front="flute")


def piece_boutique(m, x, z, rng, w=BAY_W, h=GROUND_H, name=None, awning=False):
    """Ground-floor boutique: rusticated piers, a 0.7 m deep recess, black frame, fascia sign band."""
    pw = 0.36
    rd = DEPTH["shop_recess"]
    ox0, ox1 = x + pw, x + w - pw
    oz0, oz1 = z + 0.12, z + 3.55
    wall_with_opening(m, x, x + w, z, z + h, ox0, ox1, oz0, oz1, rd)
    for px in (x, x + w - pw):
        tbox(m, px, px + pw, 0, 0.09, z, z + h - 0.3, front="rustic", vertical=True)
    # fascia sign band in the head of the opening and a black storefront frame at the glass line
    tbox(m, ox0, ox1, -0.25, 0.04, oz1 - 0.62, oz1, mat="M_SignBand", sides=False)
    g = -rd
    c = rng.randrange(4)
    cu, cv = (c % 2) / 2.0, (c // 2) / 2.0
    m.quad([P(ox0, g, oz0 + 0.35), P(ox1, g, oz0 + 0.35), P(ox1, g, oz1 - 0.62), P(ox0, g, oz1 - 0.62)], "M_ShopInterior",
           [(cu, cv), (cu + 0.5, cv), (cu + 0.5, cv + 0.5), (cu, cv + 0.5)])
    fr = 0.06
    tbox(m, ox0, ox1, g, g + 0.08, oz0, oz0 + 0.35, mat="M_Frame", sides=LOD == 0, top=LOD == 0)   # stall riser
    tbox(m, ox0, ox0 + fr, g, g + 0.1, oz0, oz1 - 0.62, mat="M_Frame")
    tbox(m, ox1 - fr, ox1, g, g + 0.1, oz0, oz1 - 0.62, mat="M_Frame")
    xm = (ox0 + ox1) / 2 + rng.choice((-0.35, 0.0, 0.35))
    if LOD == 0:
        tbox(m, xm - fr / 2, xm + fr / 2, g, g + 0.1, oz0 + 0.35, oz1 - 0.62, mat="M_Frame")
    tbox(m, ox0, ox1, g, g + 0.1, oz1 - 0.62 - fr, oz1 - 0.62, mat="M_Frame", bottom=False)
    # step / threshold stone
    tbox(m, ox0, ox1, 0, 0.12, z, z + 0.12, front="plain")
    if name and LOD == 0:
        m.signs.append(((ox0 + ox1) / 2, 0.04, oz1 - 0.31, ox1 - ox0 - 0.3, name))
    for px in (x + pw / 2, x + w - pw / 2):
        m.uplights.append((px, 0.25))
    if awning:
        # fixed fabric awning under the fascia: 1.1 m out, 0.55 m drop, valance
        az, ad, adrop = oz1 - 0.64, 1.1, 0.55
        u = lambda a, b: [(0, 0), (1, 0), (1, 1), (0, 1)]
        m.quad([P(ox0, 0.05, az), P(ox1, 0.05, az), P(ox1, ad, az - adrop), P(ox0, ad, az - adrop)][::-1], "M_NS_Awning", u(0, 0))
        m.quad([P(ox0, 0.05, az), P(ox1, 0.05, az), P(ox1, ad, az - adrop), P(ox0, ad, az - adrop)], "M_NS_Awning", u(0, 0))
        tbox(m, ox0, ox1, ad - 0.02, ad, az - adrop - 0.22, az - adrop, mat="M_NS_Awning")
        for xe in (ox0, ox1):
            tri = [P(xe, 0.05, az), P(xe, ad, az - adrop), P(xe, 0.05, az - adrop)]
            m.quad(tri, "M_NS_Awning", [(0, 1), (1, 0), (0, 0)])
            m.quad(tri[::-1], "M_NS_Awning", [(0, 0), (1, 0), (0, 1)])


def string_course(m, x0, x1, z, h=0.24):
    tbox(m, x0, x1, 0, DEPTH["string"], z, z + h, front="frame")


def cornice(m, x0, x1, z):
    """Main cornice: bed mould with dentils, modillions, corona, cyma crown. Top lip 0.42 m proud."""
    tbox(m, x0, x1, 0, 0.12, z, z + 0.12, front="dentil")
    if LOD == 0:
        tbox(m, x0, x1, 0, 0.18, z + 0.12, z + 0.24, front="egg")
    n = max(2, int((x1 - x0) / 0.6)) if LOD == 0 else 0
    for i in range(n):
        cx = x0 + (i + 0.5) * (x1 - x0) / n
        tbox(m, cx - 0.06, cx + 0.06, 0.18, 0.36, z + 0.1, z + 0.26, front="flute")
    tbox(m, x0 - 0.05, x1 + 0.05, 0, 0.38, z + 0.26, z + 0.48, front="frame")
    tbox(m, x0 - 0.08, x1 + 0.08, 0, DEPTH["cornice"], z + 0.48, z + 0.64, front="cornice")


def pilaster(m, x, z0, z1, w=0.42):
    if LOD >= 1:
        tbox(m, x - w / 2, x + w / 2, 0, DEPTH["pilaster"], z0, z1, front="flute", vertical=True)
        return
    tbox(m, x - w / 2 - 0.04, x + w / 2 + 0.04, 0, DEPTH["pilaster"] + 0.04, z0, z0 + 0.3, front="plain")
    tbox(m, x - w / 2, x + w / 2, 0, DEPTH["pilaster"], z0 + 0.3, z1 - 0.35, front="flute", vertical=True)
    tbox(m, x - w / 2 - 0.06, x + w / 2 + 0.06, 0, DEPTH["pilaster"] + 0.06, z1 - 0.35, z1 - 0.15, front="egg")
    tbox(m, x - w / 2 - 0.08, x + w / 2 + 0.08, 0, DEPTH["pilaster"] + 0.08, z1 - 0.15, z1, front="frame")


def mansard(m, x0, x1, z, rng, bays, depth=None):
    """Zinc mansard with one dormer per bay; slope steps back 1.1 m over 2.4 m."""
    back, hgt = 1.1, 2.4
    pts = [P(x0, 0, z), P(x1, 0, z), P(x1, -back, z + hgt), P(x0, -back, z + hgt)]
    m.quad(pts, "M_NS_Roof", [(p[0] / 2.0, (p[2] - z) / 2.0) for p in pts])
    for (xe, sgn) in ((x0, 1), (x1, -1)):
        tri = [P(xe, 0, z), P(xe, -back, z + hgt), P(xe, -back, z)]
        if sgn < 0:
            tri = tri[::-1]
        m.quad(tri, "M_NS_Roof", [(0, 0), (1, 1), (1, 0)])
    rear = -(depth if depth else back + 3)
    m.quad([P(x0, -back, z + hgt), P(x1, -back, z + hgt), P(x1, rear, z + hgt), P(x0, rear, z + hgt)],
           "M_NS_Roof", [(0, 0), (1, 0), (1, 1), (0, 1)])
    for b in range(bays):
        cx = x0 + (b + 0.5) * (x1 - x0) / bays
        dw, dh = 1.0, 1.5
        dz = z + 0.35
        dd = 0.15 - (dz - z) / hgt * back   # dormer face just ahead of the slope, behind the cornice
        dx0, dx1 = cx - dw / 2, cx + dw / 2
        tbox(m, dx0 - 0.12, dx1 + 0.12, -back, dd, dz, dz + dh, front="frame", top=False)
        pane(m, dx0 + 0.1, dx1 - 0.1, dz + 0.12, dz + dh - 0.12, dd + 0.005, "M_WindowAtlas", rng)
        if LOD == 0:   # pediment cap
            tbox(m, dx0 - 0.2, dx1 + 0.2, -back, dd + 0.08, dz + dh, dz + dh + 0.18, front="egg")


# ---------------------------------------------------------------- block assembler

def block(m, x0, bays, floors, seed=0, oriel_bay=None, balcony_floors=(1,), full_balcony_floor=None, depth=None):
    """One Nisantasi apartment block: boutique ground floor, `floors` upper floors, cornice, mansard.
    depth=None: facade with 8 m return walls (kit review). depth=metres: closed mass (sides, back, flat roof) for the game."""
    rng = random.Random(seed)
    w = bays * BAY_W
    z = 0.0
    names = rng.sample(SHOP_NAMES, min(len(SHOP_NAMES), bays))
    for b in range(bays):
        piece_boutique(m, x0 + b * BAY_W, z, rng, name=names[b] if b % 2 == 0 or rng.random() < 0.5 else None,
                       awning=rng.random() < 0.4)
    z = GROUND_H
    string_course(m, x0, x0 + w, z - 0.24)
    for f in range(1, floors + 1):
        for b in range(bays):
            bx = x0 + b * BAY_W
            if oriel_bay is not None and b == oriel_bay and 1 <= f < floors:
                piece_oriel(m, bx, z, rng)
            elif f in balcony_floors or f == full_balcony_floor:
                piece_balcony(m, bx, z, rng, full_width=(f == full_balcony_floor))
            else:
                piece_window(m, bx, z, rng, ornate=(f <= 2))
        if f == 1:
            string_course(m, x0, x0 + w, z + FLOOR_H - 0.12, h=0.16)
        z += FLOOR_H
    for px in (x0 + 0.21, x0 + w - 0.21):
        pilaster(m, px, GROUND_H, z)
    cornice(m, x0, x0 + w, z)
    mansard(m, x0, x0 + w, z + 0.64, rng, bays, depth)
    if depth:
        zc, H, back = z + 0.64, z + 0.64 + 2.4, 1.1
        for xe, flip in ((x0, False), (x0 + w, True)):
            pts = [P(xe, -depth, 0), P(xe, 0, 0), P(xe, 0, zc), P(xe, -back, H), P(xe, -depth, H)]
            if flip:
                pts = pts[::-1]
            m.quad(pts, "M_NS_Wall", [(-p[1] / WALL_TILE, p[2] / WALL_TILE) for p in pts])
        pts = [P(x0 + w, -depth, 0), P(x0, -depth, 0), P(x0, -depth, H), P(x0 + w, -depth, H)]
        m.quad(pts, "M_NS_Wall", [(-p[0] / WALL_TILE, p[2] / WALL_TILE) for p in pts])
        return H
    # parapet return walls so the block reads as a solid from an angle
    for xe, flip in ((x0, False), (x0 + w, True)):
        pts = [P(xe, -8, 0), P(xe, 0, 0), P(xe, 0, z), P(xe, -8, z)]
        if flip:
            pts = pts[::-1]
        m.quad(pts, "M_NS_Wall", [(p[1] / WALL_TILE, p[2] / WALL_TILE) for p in pts])
    return z + 0.64 + 2.4
