"""Impostor atlases of the modular Istanbul kit, painted from the same parameters as the modelled blocks (plain Python,
numpy only, deterministic).

The LOD2 impostor of a block is a 10-triangle box: from 140 m on for the first row and at every distance for the back
rows. The generic building-kit atlas (flat dark rectangles on a gradient) read as a plain box with black holes, so this
painter lays out each facade the way build_modular.py models it (piers, N bays, ground floor of GH m then 3 m storeys,
the balcony rhythm per floor, shop fronts with sign band and awning, lobby door) and bakes the relief into the colour:
window reveals shaded on the top and left (light from the upper left), surrounds, sills with a lit top and a cast
shadow, slab-edge bands, party-wall columns, cornice with its shadow, glazed and open balconies, angled bays, AC units,
downpipes and a little grime. The emissive atlas lights the same window cells (warm or cool) and the shop fronts.

Run standalone (no Blender): py -3.10 impostor_facade.py  -> out/textures/impostor_<id>_{basecolor,emissive}.png
build_modular.py calls atlas() for the same files. ship_modular.py copies them to game/assets/world/kits/buildings/textures.
Layout (as build_istanbul.lod2_boxes maps it, image row 0 = top): TL front, TR back, BL left side, BR right side,
roof patch in the bottom-left corner.
"""
import json
import os
import random
import struct
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from specs_modular import FH, NO_AWNING, ROLLER, SHOPS, SPECS, shop_top  # noqa: E402

SIZE = 1024                    # atlas edge; a quadrant is SIZE / 2 (was 512 / 256: a 13 m facade got 20 px a metre)
SEED = 20261201                # build_modular.SEED
PIER = 0.55                    # build_modular.build_apt
KIT_MATS = os.path.join(HERE, "..", "..", "..", "game", "assets", "world", "yildirim", "kit", "materials.json")
FIXED = {                      # impostor tints of the shared materials (building kit tint column)
    "M_Concrete_Smooth": "#8A8882", "M_Concrete_Stained": "#7A766E", "M_Brick_Painted": "#B9B1A3",
    "M_Awning_Red": "#8E2A24", "M_Awning_Teal": "#22646A", "M_Paint_Door_Blue": "#34495A",
}


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def tint(name, mats):
    if name in FIXED:
        return rgb(FIXED[name])
    m = mats.get(name, {})
    return rgb(m.get("tint_for_impostor", m.get("base_color", "#999999")))


def write_png(path, arr):
    arr = np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8)
    h, w, _ = arr.shape
    raw = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    with open(path, "wb") as fh:
        fh.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                 + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def value_noise(rng, h, w, cells):
    """Smooth noise in 0..1, bilinear over a cells x cells grid."""
    g = np.array([[rng.random() for _ in range(cells + 1)] for _ in range(cells + 1)], np.float32)
    y = np.linspace(0, cells, h, endpoint=False, dtype=np.float32)
    x = np.linspace(0, cells, w, endpoint=False, dtype=np.float32)
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = (y - y0)[:, None], (x - x0)[None, :]
    a, b = g[y0][:, x0], g[y0][:, x0 + 1]
    c, d = g[y0 + 1][:, x0], g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


class Face:
    """One facade quadrant: metres (u across from the left edge, v up from the pavement) to pixels."""

    def __init__(self, Wm, Hm, q):
        self.W, self.H, self.q = Wm, Hm, q
        self.B = np.zeros((q, q, 3), np.float32)
        self.E = np.zeros((q, q, 3), np.float32)

    def px(self, u0, u1, v0, v1):
        x0 = int(round(u0 / self.W * self.q))
        x1 = int(round(u1 / self.W * self.q))
        y0 = int(round((self.H - v1) / self.H * self.q))
        y1 = int(round((self.H - v0) / self.H * self.q))
        x0, x1 = max(0, min(self.q, x0)), max(0, min(self.q, max(x1, x0 + 1)))
        y0, y1 = max(0, min(self.q, y0)), max(0, min(self.q, max(y1, y0 + 1)))
        return y0, y1, x0, x1

    def fill(self, u0, u1, v0, v1, col):
        y0, y1, x0, x1 = self.px(u0, u1, v0, v1)
        self.B[y0:y1, x0:x1] = col

    def mul(self, u0, u1, v0, v1, k):
        y0, y1, x0, x1 = self.px(u0, u1, v0, v1)
        self.B[y0:y1, x0:x1] *= k

    def vgrad(self, u0, u1, v0, v1, top, bottom):
        y0, y1, x0, x1 = self.px(u0, u1, v0, v1)
        t = np.linspace(0.0, 1.0, max(1, y1 - y0), dtype=np.float32)[:, None, None]
        self.B[y0:y1, x0:x1] = top * (1 - t) + bottom * t

    def emit(self, u0, u1, v0, v1, col):
        y0, y1, x0, x1 = self.px(u0, u1, v0, v1)
        self.E[y0:y1, x0:x1] = col

    def min_px_v(self, m):
        """at least one pixel tall, so a 6 cm shadow line survives on a tall facade"""
        return max(m, self.H / self.q)

    def min_px_u(self, m):
        return max(m, self.W / self.q)


SKY_TOP, SKY_LOW = rgb("#6E8296"), rgb("#1E2833")
FRAME_WHITE = rgb("#D9D6CC")
WARM, COOL = rgb("#FFB36B"), rgb("#BFD8FF")


def window(f, rng, u0, u1, v0, v1, wall, trim, p_lit, surround=True, sill=True, door=False):
    """Recessed window: surround, reveal shaded top/left, glass with sky reflection, mullion and transom, sill + shadow."""
    s = 0.09
    if surround:
        f.fill(u0 - s, u1 + s, v0 - (0 if sill else s), v1 + s, trim * 0.97)
        f.fill(u0 - s, u1 + s, v1 + s - f.min_px_v(0.03), v1 + s, trim * 1.08)   # lit top edge of the surround
    f.vgrad(u0, u1, v0, v1, SKY_TOP * rng.uniform(0.8, 1.1), SKY_LOW)
    if rng.random() < 0.45:                                               # curtain or blind behind the glass
        cur = rgb(rng.choice(["#C9B99A", "#D8D2C2", "#9C8B78", "#B7A58D"])) * 0.55
        f.fill(u0 + 0.05, u1 - 0.05, v0 + 0.1, v0 + (v1 - v0) * rng.uniform(0.35, 0.8), cur)
    lit = rng.random() < p_lit
    if lit:
        col = WARM if rng.random() < 0.6 else COOL
        f.emit(u0, u1, v0, v1, col * 0.9)
    um = 0.5 * (u0 + u1)
    f.fill(um - f.min_px_u(0.03), um + f.min_px_u(0.03), v0, v1, FRAME_WHITE * 0.85)                 # mullion
    vt = v0 + 0.62 * (v1 - v0)
    f.fill(u0, u1, vt - f.min_px_v(0.025), vt + f.min_px_v(0.025), FRAME_WHITE * 0.85)              # transom
    f.fill(u0, u1, v1 - f.min_px_v(0.14), v1, wall * 0.32)                                           # reveal shadow, head
    f.fill(u0, u0 + f.min_px_u(0.09), v0, v1, wall * 0.42)                                           # reveal shadow, left jamb
    f.fill(u1 - f.min_px_u(0.05), u1, v0, v1, wall * 0.8)                                            # lit right jamb
    if sill:
        f.fill(u0 - s - 0.05, u1 + s + 0.05, v0 - f.min_px_v(0.08), v0, trim * 1.12)                 # sill, lit top
        f.fill(u0 - s - 0.05, u1 + s + 0.05, v0 - f.min_px_v(0.08) - f.min_px_v(0.07), v0 - f.min_px_v(0.08), wall * 0.55)
        if rng.random() < 0.5:                                                                        # rain streak under the sill
            f.mul(u0 + 0.1, u1 - 0.1, max(0.0, v0 - 0.9), v0 - 0.15, 0.94)


def glass_balcony(f, rng, u0, u1, z0, h, wall, trim, p_lit):
    """Closed-glass balcony (projects 0.75 m): solid apron, glazed band with frame divisions, slab, cast shadows."""
    f.fill(u0, u1, z0, z0 + 1.0, wall * 1.04)                                       # apron
    f.fill(u0, u1, z0 + 1.0 - f.min_px_v(0.04), z0 + 1.0, trim * 1.1)
    f.vgrad(u0, u1, z0 + 1.0, z0 + h - 0.15, SKY_TOP * rng.uniform(0.85, 1.15), SKY_LOW * 1.2)
    n = max(2, int(round((u1 - u0) / 0.75)))
    for k in range(n + 1):
        uu = u0 + (u1 - u0) * k / n
        f.fill(uu - f.min_px_u(0.03), uu + f.min_px_u(0.03), z0 + 1.0, z0 + h - 0.15, FRAME_WHITE * 0.8)
    if rng.random() < p_lit:
        f.emit(u0 + 0.05, u1 - 0.05, z0 + 1.05, z0 + h - 0.2, (WARM if rng.random() < 0.6 else COOL) * 0.85)
    f.fill(u0 - 0.05, u1 + 0.05, z0 + h - 0.15, z0 + h, trim * 1.05)               # top slab
    f.fill(u0, u1, z0 - f.min_px_v(0.18), z0, wall * 0.5)                           # shadow under the box
    f.fill(u1, u1 + f.min_px_u(0.16), z0 - 0.1, z0 + h - 0.1, wall * 0.62)          # side shadow on the wall (light from the left)


def open_balcony(f, rng, u0, u1, z0, wall, trim, p_lit):
    """Open balcony: French window behind, slab edge with shadow, railing (top rail, balusters)."""
    cu = 0.5 * (u0 + u1)
    window(f, rng, cu - 0.62, cu + 0.62, z0 + 0.12, z0 + 2.45, wall, trim, p_lit, surround=False, sill=False)
    f.mul(u0, u1, z0 + 0.12, z0 + 2.45, 0.92)                                       # the balcony shades its back wall
    f.fill(u0, u1, z0 - 0.02, z0 + 0.14, rgb("#B9B6AE"))                            # slab edge
    f.fill(u0, u1, z0 - 0.02 - f.min_px_v(0.14), z0 - 0.02, wall * 0.48)            # slab shadow
    rail = rgb("#2B2E31")
    f.fill(u0, u1, z0 + 1.0, z0 + 1.0 + f.min_px_v(0.05), rail)
    f.fill(u0, u1, z0 + 0.2, z0 + 0.2 + f.min_px_v(0.03), rail)
    k = u0 + 0.05
    while k < u1 - 0.02:
        f.fill(k, k + f.min_px_u(0.02), z0 + 0.14, z0 + 1.0, rail)
        k += 0.12


def bay(f, rng, cu, w, z0, h, wall, trim, p_lit):
    """Angled bay window (cumba): wall-coloured box with a lit front and two shaded cheeks, cap and shadow."""
    u0, u1 = cu - w / 2, cu + w / 2
    cheek = w * 0.22
    f.fill(u0, u1, z0, z0 + h, wall * 1.02)
    f.mul(u0, u0 + cheek, z0, z0 + h, 0.95)
    f.mul(u1 - cheek, u1, z0, z0 + h, 0.78)
    for a, b, k in ((u0 + 0.08, u0 + cheek - 0.06, 0.9), (u0 + cheek + 0.12, u1 - cheek - 0.12, 1.0), (u1 - cheek + 0.06, u1 - 0.08, 0.75)):
        f.vgrad(a, b, z0 + 0.8, z0 + h - 0.35, SKY_TOP * k, SKY_LOW)
        f.fill(a, b, z0 + h - 0.35 - f.min_px_v(0.08), z0 + h - 0.35, wall * 0.4)
    if rng.random() < p_lit:
        f.emit(u0 + cheek + 0.12, u1 - cheek - 0.12, z0 + 0.8, z0 + h - 0.35, WARM * 0.85)
    f.fill(u0 - 0.08, u1 + 0.08, z0 + h, z0 + h + 0.12, trim * 1.05)                # cap
    f.fill(u0, u1, z0 - f.min_px_v(0.2), z0, wall * 0.5)


def frame(f, rng, zs, ze, base_top, wall, trim, edge_pier, mats, stone=False):
    """Concrete frame and finish shared by every face: slab bands, party columns, cornice, plinth, grime.
    Stone families: the bands and piers are the trim stone (string courses and quoins)."""
    conc = trim * 1.02 if stone else rgb("#A9A59C")
    for z in zs[1:]:
        f.fill(0.0, f.W, z - 0.2, z + 0.1, conc)
        f.fill(0.0, f.W, z + 0.1 - f.min_px_v(0.03), z + 0.1, conc * 1.12)          # lit top of the slab edge
        f.fill(0.0, f.W, z - 0.2 - f.min_px_v(0.07), z - 0.2, wall * 0.6)           # its shadow
    f.fill(0.0, edge_pier, base_top, ze - 0.3, conc * 0.95)
    f.fill(f.W - edge_pier, f.W, base_top, ze - 0.3, conc * 0.88)
    f.fill(edge_pier, edge_pier + f.min_px_u(0.06), base_top, ze - 0.3, wall * 0.7)
    f.fill(0.0, f.W, ze - 0.3, ze, trim * 1.05)                                     # cornice
    f.fill(0.0, f.W, ze - f.min_px_v(0.04), ze, trim * 1.2)
    f.fill(0.0, f.W, ze - 0.3 - f.min_px_v(0.12), ze - 0.3, wall * 0.5)
    f.fill(0.0, f.W, 0.0, 0.18, tint("M_Concrete_Smooth", mats))                    # plinth


def front(sp, rng, mats, q):
    W, F, N, GH = sp["W"], sp["F"], sp["N"], sp["GH"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    ze = GH + (F - 1) * FH
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(W, ze, q)
    _plaster(f, rng, wall)
    f.fill(0.0, W, 0.0, GH, base)                                                   # ground-floor base
    bw = (W - 2 * PIER) / N
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            st = row[k % len(row)]
            if st in ("g", "w"):
                window(f, rng, cu - 0.62, cu + 0.62, z0 + 0.12, z0 + 2.45, wall, trim, 0.0 if st == "g" else 0.35)
            elif st == ".":
                window(f, rng, cu - 0.55, cu + 0.55, z0 + 0.5, z0 + 2.4, wall, trim, 0.35)
    frame(f, rng, zs, ze, GH, wall, trim, PIER, mats, sp.get("stone", False))
    # ground floor: lobby door, shops with fascia band and awning
    lw = 1.5
    lobby_u = {"L": PIER + 0.2, "R": W - PIER - 0.2 - lw, "C": 0.5 * (W - lw)}[sp["lobby"]]
    door = tint("M_Paint_Door_Blue", mats)
    f.fill(lobby_u - 0.14, lobby_u + lw + 0.14, 2.5, 2.64, trim * 1.05)             # hood
    f.fill(lobby_u, lobby_u + lw, 0.0, 2.5, door)
    f.vgrad(lobby_u + 0.15, lobby_u + lw - 0.15, 1.2, 2.3, SKY_TOP * 0.7, SKY_LOW)
    f.fill(lobby_u, lobby_u + f.min_px_u(0.08), 0.0, 2.5, door * 0.5)
    f.emit(lobby_u + 0.15, lobby_u + lw - 0.15, 1.2, 2.3, WARM * 0.6)
    if sp["lobby"] == "L":
        free = [(lobby_u + lw + 0.35, W - PIER)]
    elif sp["lobby"] == "R":
        free = [(PIER, lobby_u - 0.35)]
    else:
        free = [(PIER, lobby_u - 0.35), (lobby_u + lw + 0.35, W - PIER)]
    for si, (a, c) in enumerate(free):
        if si >= len(sp["shop"]):
            continue
        kind = sp["shop"][si]
        cfg = SHOPS.get(kind, SHOPS["mixed"])
        sh_top = shop_top(kind, GH)
        v0 = 0.02 if kind in ROLLER else (0.15 if cfg[1] else (0.35 if kind in ("boutique", "otel") else 0.55))
        a0, c0 = a + 0.15, c - 0.15
        f.fill(a0, c0, v0, sh_top, rgb("#151B20"))                                  # dark shop glass
        interior = rng.random()
        for j in range(int((c0 - a0) / 0.45)):                                      # shelves and goods behind the glass
            uu = a0 + 0.1 + j * 0.45
            col = rgb(rng.choice(["#6B4A2F", "#3F5E4A", "#7A3A30", "#8C7A4A", "#40506A"])) * (0.35 + 0.2 * interior)
            f.fill(uu, uu + 0.32, v0 + 0.3, v0 + 0.3 + rng.uniform(0.5, 1.6), col)
        f.emit(a0, c0, v0, sh_top, WARM * 0.75)
        f.fill(a0, c0, sh_top - f.min_px_v(0.1), sh_top, wall * 0.25)
        if kind in ROLLER:                                                          # workshop roller door
            rb = ROLLER[kind]
            col = tint(cfg[0][0], mats)
            f.fill(a0, c0, rb, sh_top, col)
            k = rb
            while k < sh_top:
                f.fill(a0, c0, k, k + f.min_px_v(0.03), col * 0.6)
                k += 0.15
        elif cfg[1]:                                                                # roll-down shutter, half down
            f.fill(a0, c0, 1.6, sh_top, rgb("#8A8C8E"))
            k = 1.6
            while k < sh_top:
                f.fill(a0, c0, k, k + f.min_px_v(0.03), rgb("#5E6062"))
                k += 0.12
        f.fill(a - 0.1, c + 0.1, sh_top + 0.12, GH - 0.3, rgb("#2A2B2F"))           # fascia band (sign board sits here)
        f.fill(a - 0.12, a, 0.0, GH - 0.3, trim)                                    # pilasters
        f.fill(c, c + 0.12, 0.0, GH - 0.3, trim * 0.85)
        if kind not in NO_AWNING:                                                   # awning, striped
            c1, c2 = tint(cfg[0][0], mats), tint(cfg[0][1], mats)
            y = 2.45
            stripes = max(4, int((c - a) / 0.35))
            for j in range(stripes):
                f.fill(a + (c - a) * j / stripes, a + (c - a) * (j + 1) / stripes, y, sh_top + 0.1, c1 if j % 2 == 0 else c2)
            f.fill(a, c, y - f.min_px_v(0.25), y, wall * 0.3)
    # glazed and open balconies and bays project in front of the frame, so they go on top of it
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            st = row[k % len(row)]
            if st == "g":
                glass_balcony(f, rng, cu - bw / 2 + 0.2, cu + bw / 2 - 0.2, z0, FH - 0.2, wall, trim, 0.4)
            elif st == "o":
                open_balcony(f, rng, cu - bw / 2 + 0.25, cu + bw / 2 - 0.25, z0, wall, trim, 0.35)
            elif st == "b":
                bay(f, rng, cu, min(2.3, bw - 0.8), z0 + 0.12, FH - 0.3, wall, trim, 0.4)
            elif st == "w":                                                         # French balcony rail and sill
                f.fill(cu - 0.82, cu + 0.82, z0 + 1.08, z0 + 1.08 + f.min_px_v(0.05), rgb("#2B2C2E"))
                f.fill(cu - 0.82, cu + 0.82, z0 + 0.0, z0 + 0.12, trim * 1.05)
    for _ in range(sp["ac"]):                                                       # AC condensers
        fl, k = rng.randrange(1, F), rng.randrange(N)
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        if row[k % len(row)] != ".":
            continue
        cu = PIER + (k + 0.5) * bw + 0.62
        f.fill(cu, cu + 0.8, zs[fl] + 0.18, zs[fl] + 0.72, rgb("#C9CDCF"))
        f.fill(cu, cu + 0.8, zs[fl] + 0.18 - f.min_px_v(0.08), zs[fl] + 0.18, wall * 0.5)
        f.fill(cu + 0.1, cu + 0.45, zs[fl] + 0.25, zs[fl] + 0.65, rgb("#7E8386"))
    for uu in (0.12, W - 0.21):                                                     # downpipes
        f.fill(uu, uu + f.min_px_u(0.09), 0.18, ze - 0.3, rgb("#6D6F70"))
    return f


def plain(sp, rng, mats, q, Wm, side):
    """Back and side faces: plain_ops windows (build_istanbul.plain_ops), base band to 0.9 m, the same frame."""
    F, GH = sp["F"], sp["GH"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    ze = GH + (F - 1) * FH
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(Wm, ze, q)
    _plaster(f, rng, wall)
    f.fill(0.0, Wm, 0.0, 0.9, base)
    nb = max(2, int(round(Wm / (3.9 if side else 3.7))))
    bw = Wm / nb
    floors = [0.9] + [z + 0.6 for z in zs[1:]]
    for z0 in floors:
        for k in range(nb):
            cu = (k + 0.5) * bw
            window(f, rng, cu - 0.475, cu + 0.475, z0 + 0.6, z0 + 2.15, wall, trim, 0.3, surround=False)  # head kept clear of the slab band
    frame(f, rng, zs, ze, 0.9, wall, trim, 0.3, mats, sp.get("stone", False))
    return f


def _plaster(f, rng, wall):
    """Painted render: the tint with soft mottling, a slightly darker, dirtier lower half and a sun-faded top."""
    q = f.q
    n = value_noise(rng, q, q, 9) * 0.6 + value_noise(rng, q, q, 31) * 0.4
    k = 0.9 + 0.14 * n
    k *= (0.94 + 0.08 * np.linspace(1.0, 0.0, q, dtype=np.float32))[:, None]
    f.B[:] = wall[None, None, :] * k[:, :, None]


def atlas(sp, idx, mats=None):
    """(basecolor, emissive) float arrays SIZE x SIZE x 3 for one spec; idx is its 1-based position in SPECS."""
    if mats is None:
        mats = json.load(open(KIT_MATS, encoding="utf-8"))["materials"]
    rng = random.Random(SEED + idx * 13)
    q = SIZE // 2
    faces = [front(sp, rng, mats, q), plain(sp, rng, mats, q, sp["W"], False),
             plain(sp, rng, mats, q, sp["D"], True), plain(sp, rng, mats, q, sp["D"], True)]
    B = np.zeros((SIZE, SIZE, 3), np.float32)
    E = np.zeros((SIZE, SIZE, 3), np.float32)
    for (r0, c0), f in zip([(0, 0), (0, q), (q, 0), (q, q)], faces):
        B[r0:r0 + q, c0:c0 + q] = f.B
        E[r0:r0 + q, c0:c0 + q] = f.E
    roof = SIZE * 16 // 512                                                         # uv 0..0.03 in BL, as the kit atlas
    B[SIZE - roof:SIZE, 0:roof] = rgb("#2A2A2C")
    E[SIZE - roof:SIZE, 0:roof] = 0.0
    return np.clip(B, 0.0, 1.0), np.clip(E, 0.0, 1.0)


def main():
    out = os.path.join(HERE, "out", "textures")
    os.makedirs(out, exist_ok=True)
    only = set(sys.argv[1:])
    for idx, sp in enumerate(SPECS, start=1):
        name = "%s_%s" % (sp["id"], sp["variant"])
        if only and name not in only:
            continue
        b, e = atlas(sp, idx)
        write_png(os.path.join(out, "impostor_%s_basecolor.png" % name), b)
        write_png(os.path.join(out, "impostor_%s_emissive.png" % name), e)
        print("impostor", name)


if __name__ == "__main__":
    main()
