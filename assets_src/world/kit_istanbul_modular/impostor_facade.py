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
from specs_modular import CITY_MATS, FH, SHOPS, SPECS  # noqa: E402

SIZE = 1024                    # atlas edge; a quadrant is SIZE / 2 (was 512 / 256: a 13 m facade got 20 px a metre)
SEED = 20261201                # build_modular.SEED
PIER = 0.55                    # build_modular.build_apt
KIT_MATS = os.path.join(HERE, "..", "..", "..", "game", "assets", "world", "yildirim", "kit", "materials.json")
FIXED = {                      # impostor tints of the shared materials (building kit tint column)
    "M_Concrete_Smooth": "#8A8882", "M_Concrete_Stained": "#7A766E", "M_Brick_Painted": "#B9B1A3",
    "M_Awning_Red": "#8E2A24", "M_Awning_Teal": "#22646A", "M_Paint_Door_Blue": "#34495A",
    # Dolapdere families (bld_dd_*): tints of build_modular.NEW (same values) and two shared materials the old blocks never paint
    "M_Brick_Red": "#8A4A3A", "M_Paint_Shutter_Green": "#2F5B4A",
    "M_Plaster_Apt_Faded": "#B79E68", "M_Plaster_Apt_Rust": "#A56A55", "M_Plaster_Apt_Wash": "#8FA087",
    "M_Stone_Ashlar": "#A99E8A", "M_Stone_Dark": "#8A7D6B", "M_Dd_ShutterGrey": "#7C8286", "M_Dd_ShutterGreen": "#46705A",
    "M_Dd_ShutterBlue": "#46638A", "M_Dd_ShutterRust": "#8C5236", "M_Dd_RoofCorrug": "#8E9193",
}


FIXED.update({k: v[2] for k, v in CITY_MATS.items()})   # Taksim / Nisantasi materials (not yet in the shipped materials.json while building)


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


def frame(f, rng, zs, ze, base_top, wall, trim, edge_pier, mats):
    """Concrete frame and finish shared by every face: slab bands, party columns, cornice, plinth, grime."""
    conc = rgb("#A9A59C")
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
            if st == "g":
                window(f, rng, cu - 0.62, cu + 0.62, z0 + 0.12, z0 + 2.45, wall, trim, 0.0)
            elif st == ".":
                window(f, rng, cu - 0.55, cu + 0.55, z0 + 0.5, z0 + 2.4, wall, trim, 0.35)
    frame(f, rng, zs, ze, GH, wall, trim, PIER, mats)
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
        sh_top = 3.05 if kind != "shato" else 2.95
        v0 = 0.15 if cfg[1] else 0.55
        a0, c0 = a + 0.15, c - 0.15
        f.fill(a0, c0, v0, sh_top, rgb("#151B20"))                                  # dark shop glass
        interior = rng.random()
        for j in range(int((c0 - a0) / 0.45)):                                      # shelves and goods behind the glass
            uu = a0 + 0.1 + j * 0.45
            col = rgb(rng.choice(["#6B4A2F", "#3F5E4A", "#7A3A30", "#8C7A4A", "#40506A"])) * (0.35 + 0.2 * interior)
            f.fill(uu, uu + 0.32, v0 + 0.3, v0 + 0.3 + rng.uniform(0.5, 1.6), col)
        f.emit(a0, c0, v0, sh_top, WARM * 0.75)
        f.fill(a0, c0, sh_top - f.min_px_v(0.1), sh_top, wall * 0.25)
        if cfg[1]:                                                                  # roll-down shutter, half down
            f.fill(a0, c0, 1.6, sh_top, rgb("#8A8C8E"))
            k = 1.6
            while k < sh_top:
                f.fill(a0, c0, k, k + f.min_px_v(0.03), rgb("#5E6062"))
                k += 0.12
        f.fill(a - 0.1, c + 0.1, sh_top + 0.12, GH - 0.3, rgb("#2A2B2F"))           # fascia band (sign board sits here)
        f.fill(a - 0.12, a, 0.0, GH - 0.3, trim)                                    # pilasters
        f.fill(c, c + 0.12, 0.0, GH - 0.3, trim * 0.85)
        if kind != "shato":                                                         # awning, striped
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
    frame(f, rng, zs, ze, 0.9, wall, trim, 0.3, mats)
    return f


# ----------------------------------------------------------------------------- Dolapdere families (shed, stone, apt70)
def dd_heights(sp):
    """(floor z list, eave z) exactly as build_modular's build_shed / build_stone / build_apt70 lay them out."""
    fam, F, GH = sp["family"], sp["F"], sp["GH"]
    if fam == "shed":
        return ([0.0] if F == 1 else [0.0, GH]), (GH + 0.4 if F == 1 else GH + 3.0)
    if fam == "metal":
        return [0.0], GH + 1.5
    fh = sp.get("FH", FH)
    return [0.0] + [GH + i * fh for i in range(F - 1)], GH + (F - 1) * fh


def ground_paint(f, rng, sp, mats, W, GH, PIER, trim, base, wall, sh_top):
    """Lobby door and shop fronts with fascia band, pilasters and awning (the apt front() ground floor, shop top as a parameter)."""
    lw = 1.5
    lobby_u = {"L": PIER + 0.2, "R": W - PIER - 0.2 - lw, "C": 0.5 * (W - lw)}[sp["lobby"]]
    door = tint("M_Paint_Door_Blue", mats)
    f.fill(lobby_u - 0.14, lobby_u + lw + 0.14, 2.5, 2.64, trim * 1.05)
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
        cfg = SHOPS.get(sp["shop"][si], SHOPS["mixed"])
        v0 = 0.15 if cfg[1] else 0.55
        a0, c0 = a + 0.15, c - 0.15
        f.fill(a0, c0, v0, sh_top, rgb("#151B20"))
        interior = rng.random()
        for j in range(int((c0 - a0) / 0.45)):
            uu = a0 + 0.1 + j * 0.45
            col = rgb(rng.choice(["#6B4A2F", "#3F5E4A", "#7A3A30", "#8C7A4A", "#40506A"])) * (0.35 + 0.2 * interior)
            f.fill(uu, uu + 0.32, v0 + 0.3, v0 + 0.3 + rng.uniform(0.5, 1.6), col)
        f.emit(a0, c0, v0, sh_top, WARM * 0.75)
        f.fill(a0, c0, sh_top - f.min_px_v(0.1), sh_top, wall * 0.25)
        if cfg[1]:
            shut = tint("M_Dd_ShutterGrey", mats)
            f.fill(a0, c0, 1.6, sh_top, shut)
            k = 1.6
            while k < sh_top:
                f.fill(a0, c0, k, k + f.min_px_v(0.03), shut * 0.7)
                k += 0.12
        f.fill(a - 0.1, c + 0.1, sh_top + 0.12, GH - 0.3, rgb("#2A2B2F"))
        f.fill(a - 0.12, a, 0.0, GH - 0.3, trim)
        f.fill(c, c + 0.12, 0.0, GH - 0.3, trim * 0.85)
        c1, c2 = tint(cfg[0][0], mats), tint(cfg[0][1], mats)
        y = 2.45
        stripes = max(4, int((c - a) / 0.35))
        for j in range(stripes):
            f.fill(a + (c - a) * j / stripes, a + (c - a) * (j + 1) / stripes, y, sh_top + 0.1, c1 if j % 2 == 0 else c2)
        f.fill(a, c, y - f.min_px_v(0.25), y, wall * 0.3)


def shed_front(sp, rng, mats, q):
    W, F, GH, bays = sp["W"], sp["F"], sp["GH"], sp["bays"]
    zs, ze = dd_heights(sp)
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(W, ze, q)
    _plaster(f, rng, wall)
    n = len(bays)
    OH, PE, PM = 3.3, 0.6, 0.5
    bw = (W - 2 * PE - (n - 1) * PM) / n
    FB = OH + 0.18
    FT = FB + 1.3
    conc = rgb("#A9A59C")
    f.fill(0.0, W, 0.0, 1.0, base)
    if F == 2:
        for k in range(n):
            u0 = PE + k * (bw + PM)
            cu = u0 + bw / 2
            for du in (-0.95, 0.95):
                window(f, rng, cu + du - 0.65, cu + du + 0.65, GH + 0.8, GH + 2.35, wall, trim, 0.4)
    for k in range(n + 1):                                              # concrete piers
        a = 0.0 if k == 0 else PE + (k - 1) * (bw + PM) + bw
        c = PE if k == 0 else (W if k == n else a + PM)
        if k == n:
            a, c = W - PE, W
        f.fill(a, c, 0.0, ze if F == 1 else GH, conc * (0.95 if k % 2 else 1.0))
    for k in range(n):
        u0 = PE + k * (bw + PM)
        u1 = u0 + bw
        sh = tint(sp["shutters"][k], mats)
        if bays[k] == "c":
            f.fill(u0, u1, 0.0, OH, sh)
            v = 0.1
            while v < OH - 0.4:
                f.fill(u0, u1, v, v + f.min_px_v(0.04), sh * 0.62)
                v += 0.2
        else:
            f.fill(u0, u1, 0.0, OH, rgb("#1A1916"))
            f.vgrad(u0, u1, 0.0, 0.5, rgb("#3C3A36"), rgb("#2A2927"))                                # lit floor
            f.fill(u0 + 0.08, u0 + 0.5, 0.0, 2.1, rgb("#2F4E7A") * 0.8)                              # parts shelf
            for j in range(4):
                f.fill(u0 + 0.1, u0 + 0.46, 0.3 + j * 0.55, 0.3 + j * 0.55 + 0.35, rgb("#9A7650") * 0.7)
            cu = 0.5 * (u0 + u1)
            for ux in (cu - 1.25, cu + 1.25):
                f.fill(ux - 0.11, ux + 0.11, 0.0, 2.75, rgb("#D8A21C") * 0.85)                      # lift posts
            f.fill(cu - 1.2, cu + 1.2, 1.15 if bays[k] == "o" else 0.55, 1.3 if bays[k] == "o" else 0.7, rgb("#D8A21C") * 0.7)
            f.fill(u1 - 0.9, u1 - 0.25, 0.0, 1.0, rgb("#131315"))                                    # tyre stacks
            f.fill(u1 - 1.55, u1 - 1.0, 0.0, 0.6, rgb("#131315"))
            f.emit(u0 + 0.2, u1 - 0.2, OH - 0.62, OH - 0.5, WARM * 0.9)
            f.emit(u0 + 0.2, u1 - 0.2, 0.0, OH - 0.62, WARM * 0.22)
            if bays[k] == "h":
                f.fill(u0, u1, 1.5, OH, sh)
                v = 1.66
                while v < OH - 0.4:
                    f.fill(u0, u1, v, v + f.min_px_v(0.04), sh * 0.62)
                    v += 0.2
                f.fill(u0, u1, 1.4, 1.5, rgb("#2B2E31"))
                f.emit(u0, u1, 1.5, OH, rgb("#000000"))
        f.fill(u0, u1, OH - 0.42, OH, sh * 0.8)                                                     # curtain housing
        f.fill(u0, u1, OH - 0.46, OH - 0.42, rgb("#2B2F38"))
        f.fill(u0, u0 + f.min_px_u(0.08), 0.0, OH, rgb("#2B2F38"))
        f.fill(u1 - f.min_px_u(0.08), u1, 0.0, OH, rgb("#2B2F38"))
    f.fill(0.0, W, OH, OH + 0.18, conc)
    f.fill(0.0, W, OH - f.min_px_v(0.1), OH, wall * 0.3)
    f.fill(0.0, W, FB, FT, rgb("#2A2B2F"))                                                          # fascia band
    f.fill(0.0, W, FT, FT + 0.14, trim * 1.05)
    f.fill(0.0, W, FT - f.min_px_v(0.1), FT, rgb("#17181B"))
    if F == 2:
        f.fill(0.0, W, GH - 0.12, GH + 0.1, conc)
        for k in range(n + 1):
            uc = 0.0 if k == 0 else (W if k == n else PE + (k - 1) * (bw + PM) + bw + PM / 2)
            f.fill(max(0.0, uc - 0.2), min(W, uc + 0.2), GH, ze, conc * 0.95)
        for _ in range(sp["ac"]):
            k = rng.randrange(n)
            u0 = PE + k * (bw + PM)
            uu = rng.choice((u0 + 0.3, u0 + bw - 1.15))
            f.fill(uu, uu + 0.82, GH + 0.2, GH + 0.75, rgb("#C9CDCF"))
    f.fill(0.0, W, ze - 0.22, ze, trim * 1.05)
    f.fill(0.0, W, 0.0, 0.16, tint("M_Concrete_Smooth", mats))
    for uu in (0.12, W - 0.21):
        f.fill(uu, uu + f.min_px_u(0.09), 0.16, ze - 0.25 if F == 1 else GH - 0.2, rgb("#6D6F70"))
    f.mul(0.0, W, 0.0, 0.7, 0.9)
    return f


def stone_front(sp, rng, mats, q):
    W, F, N, GH = sp["W"], sp["F"], sp["N"], sp["GH"]
    FHs = sp["FH"]
    zs, ze = dd_heights(sp)
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(W, ze, q)
    _plaster(f, rng, wall)
    if sp["wall"] == "M_Brick_Red":                                                  # brick courses read as fine horizontal lines
        v = 0.0
        while v < ze:
            f.mul(0.0, W, v, v + f.min_px_v(0.02), 0.88)
            v += 0.31
    f.fill(0.0, W, 0.0, GH, base)
    v = 0.18
    while v < GH - 0.34:
        f.fill(0.0, W, v, v + f.min_px_v(0.04), base * 0.72)
        v += 0.42
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    shut = tint("M_Paint_Shutter_Green", mats)
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            if row[k % len(row)] == "b":
                continue
            u0, u1, v0, v1 = cu - 0.55, cu + 0.55, z0 + 0.45, z0 + FHs - 0.55
            window(f, rng, u0, u1, v0, v1, wall, trim, 0.35)
            if (fl + k) % 3 != 2:                                                      # closed shutter leaves on both sides
                f.fill(u0 - 0.6, u0 - 0.1, v0, v1, shut)
                f.fill(u1 + 0.1, u1 + 0.6, v0, v1, shut * 0.9)
                s = v0 + 0.12
                while s < v1:
                    f.fill(u0 - 0.6, u0 - 0.1, s, s + f.min_px_v(0.03), shut * 0.6)
                    f.fill(u1 + 0.1, u1 + 0.6, s, s + f.min_px_v(0.03), shut * 0.55)
                    s += 0.16
    f.fill(0.0, W, GH - 0.34, GH + 0.1, trim * 1.05)                                    # belt course
    f.fill(0.0, W, GH - 0.34 - f.min_px_v(0.12), GH - 0.34, wall * 0.45)
    for fl in range(2, F):
        f.fill(0.0, W, zs[fl] - 0.12, zs[fl] + 0.08, trim * 1.02)
    for fl in range(1, F):                                                              # corner quoins
        z = zs[fl] + 0.05
        top = ze - 0.45 if fl == F - 1 else zs[fl + 1] - 0.05
        k = 0
        while z < top - 0.1:
            h = 0.55 if k % 2 == 0 else 0.4
            wq = 0.55 if k % 2 == 0 else 0.35
            f.fill(0.0, wq, z, min(z + h, top), trim * 1.0)
            f.fill(W - wq, W, z, min(z + h, top), trim * 0.9)
            z += h + 0.04
            k += 1
    f.fill(0.0, W, ze - 0.45, ze - 0.2, trim * 0.95)                                    # cornice, frieze and corona with modillion shadows
    u = 0.3
    while u < W - 0.3:
        f.fill(u, u + 0.18, ze - 0.45, ze - 0.2, trim * 1.1)
        f.fill(u + 0.18, u + 0.3, ze - 0.45, ze - 0.2, trim * 0.6)
        u += 0.62
    f.fill(0.0, W, ze - 0.2, ze + 0.0, trim * 1.12)
    f.fill(0.0, W, ze - 0.2 - f.min_px_v(0.2), ze - 0.2, wall * 0.35)
    sh_top = 3.2
    ground_paint(f, rng, sp, mats, W, GH, PIER, trim, base, wall, sh_top)
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            if row[k % len(row)] == "b":
                bay(f, rng, PIER + (k + 0.5) * bw, min(2.3, bw - 0.7), z0 + 0.1, FHs - 0.3, wall, trim, 0.4)
    for _ in range(sp["ac"]):
        fl, k = rng.randrange(1, F), rng.randrange(N)
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        if row[k % len(row)] == "b":
            continue
        cu = PIER + (k + 0.5) * bw + 0.6
        f.fill(cu, cu + 0.8, zs[fl] + 0.12, zs[fl] + 0.67, rgb("#C9CDCF"))
    for uu in (0.18, W - 0.27):
        f.fill(uu, uu + f.min_px_u(0.09), 0.18, ze - 0.45, rgb("#6D6F70"))
    return f


def balcony70(f, rng, u0, u1, z0, wall, trim, accent, laundry, p_lit):
    """Concrete cantilever balcony seen from the front: French window behind, slab edge and shadow, accent-render upstand, rail, laundry."""
    cu = 0.5 * (u0 + u1)
    window(f, rng, cu - 0.62, cu + 0.62, z0 + 0.1, z0 + 2.4, wall, trim, p_lit, surround=False, sill=False)
    f.mul(u0, u1, z0 + 0.1, z0 + 2.4, 0.9)
    f.fill(u0, u1, z0 - 0.2, z0, rgb("#A9A59C"))
    f.fill(u0, u1, z0 - 0.2 - f.min_px_v(0.2), z0 - 0.2, wall * 0.42)
    f.fill(u0, u1, z0, z0 + 0.5, accent)
    f.fill(u0, u1, z0 + 0.5 - f.min_px_v(0.04), z0 + 0.5, accent * 0.7)
    rail = rgb("#2B2E31")
    f.fill(u0, u1, z0 + 1.02, z0 + 1.02 + f.min_px_v(0.05), rail)
    f.fill(u0, u1, z0 + 0.78, z0 + 0.78 + f.min_px_v(0.03), rail)
    k = u0 + 0.05
    while k < u1 - 0.02:
        f.fill(k, k + f.min_px_u(0.03), z0 + 0.5, z0 + 1.02, rail)
        k += 0.5
    if laundry:
        top = z0 + 2.55
        f.fill(u0 + 0.12, u0 + 0.12 + f.min_px_u(0.03), z0, top, rail)
        f.fill(u1 - 0.15, u1 - 0.15 + f.min_px_u(0.03), z0, top, rail)
        f.fill(u0 + 0.12, u1 - 0.12, top - 0.35, top - 0.35 + f.min_px_v(0.03), rail)
        x = u0 + 0.3
        while x < u1 - 0.55:
            w = rng.uniform(0.28, 0.5)
            h = rng.uniform(0.45, 0.9)
            col = rgb(rng.choice(["#E8E5DB", "#4C78AA", "#C4566A", "#D8B545"])) * 0.95
            f.fill(x, x + w, top - 0.35 - h, top - 0.36, col)
            x += w + rng.uniform(0.08, 0.2)


def apt70_front(sp, rng, mats, q):
    W, F, N, GH = sp["W"], sp["F"], sp["N"], sp["GH"]
    zs, ze = dd_heights(sp)
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    accent = tint(sp["accent"], mats)
    f = Face(W, ze, q)
    _plaster(f, rng, wall)
    f.fill(0.0, W, 0.0, GH, base)
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    conc = rgb("#A9A59C")
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            if row[k % len(row)] != "o":
                window(f, rng, cu - 0.62, cu + 0.62, z0 + 0.8, z0 + 2.25, wall, trim, 0.35)
    frame(f, rng, zs, ze, GH, wall, trim, 0.0, mats)
    for k in range(N + 1):
        uc = PIER + k * bw
        f.fill(uc - 0.17, uc + 0.17, GH - 0.2, ze - 0.3, conc * (0.96 if k % 2 else 1.04))
        f.fill(uc + 0.17 - f.min_px_u(0.05), uc + 0.17, GH - 0.2, ze - 0.3, wall * 0.5)
    f.fill(0.0, W, GH - 0.28, GH + 0.1, conc)
    ground_paint(f, rng, sp, mats, W, GH, PIER, trim, base, wall, 3.05)
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        lrow = sp["laundry"][min(fl - 1, len(sp["laundry"]) - 1)]
        for k in range(N):
            if row[k % len(row)] == "o":
                cu = PIER + (k + 0.5) * bw
                balcony70(f, rng, cu - bw / 2 + 0.28, cu + bw / 2 - 0.28, z0, wall, trim, accent, lrow[k % len(lrow)] == "1", 0.35)
    for _ in range(sp["ac"]):
        fl, k = rng.randrange(1, F), rng.randrange(N)
        row = sp["bal"][min(fl - 1, len(sp["bal"]) - 1)]
        if row[k % len(row)] == "o":
            continue
        cu = PIER + (k + 0.5) * bw + 0.62
        f.fill(cu, cu + 0.8, zs[fl] + 0.12, zs[fl] + 0.67, rgb("#C9CDCF"))
    for uu in (0.12, W - 0.21):
        f.fill(uu, uu + f.min_px_u(0.09), 0.18, ze - 0.3, rgb("#6D6F70"))
    return f


def metal_front(sp, rng, mats, q):
    """bld_dd_f5 metalworks front: brick over a stained render plinth, half-open sliding door with the lit interior, loading dock with its
    roller door and canopy, office door and windows, the saw-tooth glazing band along the top (as build_modular / dd_families lays them out)."""
    W, GH, HW = sp["W"], sp["GH"], sp["HW"]
    zs, ze = dd_heights(sp)
    brick, render, trim = tint(sp["wall"], mats), tint(sp["base"], mats), tint(sp["trim"], mats)
    conc = rgb("#7A766E")
    OH, DO0, DO1, JB = 4.4, 2.9, HW - 1.5, 0.38
    f = Face(W, ze, q)
    _plaster(f, rng, brick)
    f.fill(0.0, W, 0.0, 2.7, render * 0.97)
    for _ in range(5):                                                  # flaked render: brick showing through, soot streaks under the eaves
        uu, vv = rng.uniform(0.3, W - 0.6), rng.uniform(0.5, 2.5)
        f.fill(uu, uu + rng.uniform(0.4, 1.1), vv, vv + rng.uniform(0.3, 0.8), brick * 0.95)
    for _ in range(6):
        uu = rng.uniform(1.0, W - 1.0)
        f.mul(uu, uu + rng.uniform(0.1, 0.25), ze - 4.0, ze - 0.4, 0.78)
    f.fill(0.0, W, 2.62, 2.72, conc)
    f.fill(DO0, DO1, 0.0, OH, rgb("#1A1916"))
    f.emit(DO0 + 0.2, DO1 - 0.2, OH - 0.8, OH - 0.6, WARM * 0.9)
    f.emit(DO0 + 0.2, DO1 - 0.2, 0.0, OH - 0.8, WARM * 0.2)
    f.fill(DO0 + 0.1, DO0 + 0.8, 0.0, 2.6, rgb("#2F4E7A") * 0.8)       # profile rack
    f.fill(DO0 + 2.2, DO0 + 2.7, 0.9, 1.05, rgb("#3A3A3A"))
    f.emit(DO0 + 3.2, DO0 + 3.45, 0.95, 1.0, WARM)                       # weld glow
    ls = DO0 + 0.42 * (DO1 - DO0)
    sh = tint("M_Dd_ShutterGrey", mats)
    f.fill(ls, DO1 + 1.1, 0.05, OH + 0.1, sh)                            # sliding leaf
    v = 0.25
    while v < OH:
        f.fill(ls, DO1 + 1.1, v, v + f.min_px_v(0.05), sh * 0.62)
        v += 0.3
    f.fill(DO0 - 0.2, DO1 + 1.9, OH + 0.12, OH + 0.35, rgb("#2B2F38"))   # rail
    for (a, c, top) in ((0.0, 0.3, ze), (HW - 0.1, HW + 0.2, ze), (DO0 - JB, DO0, OH + 0.5), (DO1, DO1 + JB, OH + 0.5)):
        f.fill(a, c, 0.0, top, conc * 1.05)
    f.fill(DO0 - JB, DO1 + JB, OH, OH + 0.5, conc)
    f.fill(DO0 - JB, DO1 + JB, OH + 0.5, OH + 1.15, rgb("#1A1E2A"))     # fascia
    window(f, rng, DO1 + 0.55, HW - 0.35, 3.0, 4.4, brick, trim, 0.5, surround=False, sill=False)
    window(f, rng, 0.8, 2.25, 3.0, 4.4, brick, trim, 0.4, surround=False, sill=False)
    f.fill(0.95, 2.1, 0.0, 2.3, tint("M_Paint_Door_Blue", mats))
    f.fill(HW + 0.3, W - 0.2, 4.75, 5.8, rgb("#1A1E2A"))
    f.fill(W - 4.3, W - 0.1, 0.0, 1.15, conc * 0.95)                     # dock
    f.fill(W - 3.9, W - 0.5, 1.15, 3.9, tint("M_Dd_ShutterRust", mats))
    v = 1.3
    while v < 3.7:
        f.fill(W - 3.9, W - 0.5, v, v + f.min_px_v(0.04), tint("M_Dd_ShutterRust", mats) * 0.62)
        v += 0.2
    f.fill(W - 4.4, W - 0.1, 4.35, 4.7, tint("M_Dd_RoofCorrug", mats) * 0.8)
    f.fill(0.0, W, ze, ze + 1.5, rgb("#1B2630"))                         # saw-tooth glazing band above the eaves
    for k in range(1, 6):
        f.fill(k * W / 6.0 - 0.04, k * W / 6.0 + 0.04, ze, ze + 1.5, rgb("#2B2F38"))
    f.fill(0.0, W, ze - 0.28, ze, trim)
    f.fill(0.0, W, 0.0, 0.18, tint("M_Concrete_Smooth", mats))
    f.mul(0.0, W, 0.0, 0.7, 0.9)
    return f


def plain_dd(sp, rng, mats, q, Wm, side):
    """Back and side faces of the Dolapdere families: plain windows where build_modular puts them."""
    fam, F, GH = sp["family"], sp["F"], sp["GH"]
    zs, ze = dd_heights(sp)
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(Wm, ze, q)
    _plaster(f, rng, wall)
    f.fill(0.0, Wm, 0.0, 1.0, base)
    if fam == "metal":
        nb = max(3, int(round(Wm / 4.2)))
        for k in range(nb):
            cu = (k + 0.5) * Wm / nb
            window(f, rng, cu - 0.7, cu + 0.7, 4.5, 5.5, wall, trim, 0.4, surround=False, sill=False)
        return f
    if fam == "shed":
        nb = max(2, int(round(Wm / 4.4)))
        bw = Wm / nb
        for k in range(nb):
            cu = (k + 0.5) * bw
            window(f, rng, cu - 0.6, cu + 0.6, 2.3, 3.2, wall, trim, 0.3, surround=False, sill=False)
            if F == 2:
                window(f, rng, cu - 0.55, cu + 0.55, GH + 0.9, GH + 2.3, wall, trim, 0.3, surround=False)
        frame(f, rng, zs, ze, 1.0, wall, trim, 0.3, mats)
        return f
    fh = sp.get("FH", FH)
    nb = max(2, int(round(Wm / (3.8 if fam == "stone" else 3.5))))
    bw = Wm / nb
    for z0 in [1.0] + [z + (0.45 if fam == "stone" else 0.55) for z in zs[1:]]:
        for k in range(nb):
            cu = (k + 0.5) * bw
            ww, hh = (0.475, fh - 1.0) if fam == "stone" else (0.55, 1.5)
            window(f, rng, cu - ww, cu + ww, z0 + 0.6, z0 + 0.6 + hh, wall, trim, 0.3, surround=False)
    frame(f, rng, zs, ze, 1.0, wall, trim, 0.3, mats)
    return f



# ----------------------------------------------------------------------------- Taksim and Nisantasi families (plans from city_plan.py)
import city_plan  # noqa: E402

CITY_FAMILIES = ("tkstone", "tkslab", "tkhotel", "nsbelle", "nsdeco", "nsshow", "nslandmark")
GOLD = rgb("#C99A3F")


def _mat(sp, name):
    return {"wall": sp["wall"], "trim": sp["trim"], "base": sp["base"], "spand": sp.get("spand", "M_Metal_Dark")}.get(name, name)


def paint_items(f, items, sp, rng, mats, du=0.0, su=1.0):
    """Paint a plan's items (facade metres) onto a Face: same bays, balconies, shop fronts and bands as the modelled block.
    du/su shift and scale u (the chamfer is painted squeezed into its projected width)."""
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    its = []
    for it in items:
        o = dict(it)
        for k in ("u0", "u1", "uc"):
            if k in o:
                o[k] = o[k] * su + du
        if "w" in o and it["k"] == "bay":
            o["w"] = o["w"] * su
        its.append(o)
    shut = tint(sp.get("shutter", "M_Paint_Shutter_Green"), mats)
    first = [i for i in its if i["k"] in ("win", "ribbon", "shop", "showroom", "door", "bay", "iron")]
    second = [i for i in its if i["k"] not in ("win", "ribbon", "shop", "showroom", "door", "bay", "iron")]
    for it in first:
        k = it["k"]
        if k == "win":
            st = it["style"]
            window(f, rng, it["u0"], it["u1"], it["v0"], it["v1"], wall, trim, it["p"], surround=st in ("sash", "french"), sill=st == "sash")
            if it.get("head") in ("pedi", "seg"):
                um = 0.5 * (it["u0"] + it["u1"])
                for j in range(4):
                    hw = (0.5 * (it["u1"] - it["u0"]) + 0.34) * (1.0 - j / 4.0)
                    f.fill(um - hw, um + hw, it["v1"] + 0.2 + j * 0.1, it["v1"] + 0.3 + j * 0.1, trim * (1.04 - 0.03 * j))
            if it.get("shut") and st in ("sash", "french"):
                for sgn in (-1, 1):
                    a = it["u0"] - 0.6 if sgn < 0 else it["u1"] + 0.1
                    f.fill(a, a + 0.5, it["v0"], it["v1"], shut * (1.0 if sgn < 0 else 0.9))
                    f.mul(a, a + 0.5, it["v0"], it["v1"], 0.9)
        elif k == "ribbon":
            n = max(1, int(round((it["u1"] - it["u0"]) / it["mull"])))
            w = (it["u1"] - it["u0"]) / n
            f.fill(it["u0"] - 0.05, it["u1"] + 0.05, it["v0"] - 0.05, it["v1"] + 0.05, rgb("#2B2F38"))
            for j in range(n):
                a, c = it["u0"] + j * w + 0.03, it["u0"] + (j + 1) * w - 0.03
                f.vgrad(a, c, it["v0"], it["v1"], SKY_TOP * rng.uniform(0.8, 1.1), SKY_LOW)
                if it.get("lit") or rng.random() < it["p"]:
                    f.emit(a, c, it["v0"], it["v1"], (WARM if rng.random() < 0.6 else COOL) * 0.9)
            vt = it["v0"] + 0.64 * (it["v1"] - it["v0"])
            f.fill(it["u0"], it["u1"], vt - f.min_px_v(0.025), vt + f.min_px_v(0.025), rgb("#2B2F38"))
            f.fill(it["u0"], it["u1"], it["v1"] - f.min_px_v(0.12), it["v1"], wall * 0.35)
        elif k in ("shop", "showroom"):
            premium = k == "showroom" or it.get("style") in ("boutique", "lobby")
            a0, c0, v0, v1 = it["u0"], it["u1"], it["v0"], it["v1"]
            f.fill(a0, c0, v0, v1, rgb("#2B1F16") if premium else rgb("#151B20"))
            f.emit(a0, c0, v0, v1, WARM * (0.85 if premium else 0.7))
            if k == "showroom":                                         # two car silhouettes under the lit back wall
                f.fill(a0, c0, 1.6, 2.1, WARM * 0.0 + rgb("#2B2E33"))
                f.emit(a0 + 1.0, c0 - 1.0, 1.6, 2.1, WARM)
                for cx, col in ((a0 + (c0 - a0) * 0.3, rgb("#B9BEC4")), (a0 + (c0 - a0) * 0.7, rgb("#1D3A66"))):
                    f.fill(cx - 2.0, cx + 2.0, 0.3, 1.0, col)
                    f.fill(cx - 1.1, cx + 1.1, 1.0, 1.4, col * 0.6)
                    f.emit(cx - 2.0, cx + 2.0, 0.3, 1.0, col * 0.5)
                    f.fill(cx - 1.7, cx - 1.1, 0.3, 0.65, rgb("#111111"))
                    f.fill(cx + 1.1, cx + 1.7, 0.3, 0.65, rgb("#111111"))
            elif premium:
                for j in range(int((c0 - a0) / 1.2)):
                    uu = a0 + 0.6 + j * 1.2
                    f.fill(uu - 0.14, uu + 0.14, v0 + 0.3, v0 + 1.7, rgb("#D9D3C7") * 0.8)
                f.fill(a0, c0, v1 - f.min_px_v(0.12), v1, rgb("#FFE7B0"))
                f.emit(a0, c0, v1 - f.min_px_v(0.12), v1, WARM)
                f.fill(a0 - 0.12, a0, 0.0, v1 + 0.12, GOLD)
                f.fill(c0, c0 + 0.12, 0.0, v1 + 0.12, GOLD)
                f.fill(a0 - 0.12, c0 + 0.12, v1, v1 + 0.12, GOLD)
            else:
                interior = rng.random()
                for j in range(int((c0 - a0) / 0.45)):
                    uu = a0 + 0.1 + j * 0.45
                    col = rgb(rng.choice(["#6B4A2F", "#3F5E4A", "#7A3A30", "#8C7A4A", "#40506A"])) * (0.35 + 0.2 * interior)
                    f.fill(uu, uu + 0.32, v0 + 0.3, v0 + 0.3 + rng.uniform(0.5, 1.6), col)
                cfg = SHOPS.get(it.get("name", ""), SHOPS["mixed"])
                c1, c2 = tint(cfg[0][0], mats), tint(cfg[0][1], mats)
                stripes = max(4, int((c0 - a0) / 0.35))
                for j in range(stripes):
                    f.fill(a0 + (c0 - a0) * j / stripes, a0 + (c0 - a0) * (j + 1) / stripes, 2.45, v1 + 0.1, c1 if j % 2 == 0 else c2)
                f.fill(a0, c0, 2.45 - f.min_px_v(0.25), 2.45, wall * 0.3)
                f.fill(a0 - 0.12, a0, 0.0, v1 + 0.12, trim)
                f.fill(c0, c0 + 0.12, 0.0, v1 + 0.12, trim * 0.85)
            f.fill(a0, c0, v1 - f.min_px_v(0.1), v1, wall * 0.25)
        elif k == "door":
            prem = it.get("style") == "premium"
            dc = tint("M_Door_Dark", mats) if prem else tint("M_Paint_Door_Blue", mats)
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], dc)
            f.vgrad(it["u0"] + 0.15, it["u1"] - 0.15, 1.1, it["v1"] - 0.3, SKY_TOP * 0.7, SKY_LOW)
            f.emit(it["u0"] + 0.15, it["u1"] - 0.15, 1.1, it["v1"] - 0.3, WARM * 0.6)
            if prem:
                f.fill(it["u0"], it["u1"], it["v1"] - 0.12, it["v1"], rgb("#FFE7B0"))
                f.emit(it["u0"], it["u1"], it["v1"] - 0.12, it["v1"], WARM)
                f.fill(it["u0"] - 0.2, it["u0"], 0.0, it["v1"] + 0.2, trim)
                f.fill(it["u1"], it["u1"] + 0.2, 0.0, it["v1"] + 0.2, trim * 0.9)
                f.fill(0.5 * (it["u0"] + it["u1"]) - 0.03, 0.5 * (it["u0"] + it["u1"]) + 0.03, it["v0"], it["v1"], GOLD)
            else:
                f.fill(it["u0"] - 0.14, it["u1"] + 0.14, it["v1"], it["v1"] + 0.14, trim * 1.05)
        elif k == "bay":
            bay(f, rng, it["uc"], it["w"], it["v"], it["h"], wall, trim, 0.4)
        elif k == "iron":
            u0, u1, v = it["u0"], it["u1"], it["v"]
            rail = rgb("#1D1E22")
            if it["kind"] == "juliet":
                f.mul(u0, u1, v + 0.1, v + 0.96, 0.82)
                f.fill(u0, u1, v + 0.96, v + 0.96 + f.min_px_v(0.05), rail)
            else:
                f.fill(u0 - 0.12, u1 + 0.12, v - 0.17, v, trim * 1.02)
                f.fill(u0 - 0.12, u1 + 0.12, v - 0.17 - f.min_px_v(0.2), v - 0.17, wall * 0.5)
                f.mul(u0 - 0.1, u1 + 0.1, v + 0.1, v + 1.0, 0.7)
                f.fill(u0 - 0.1, u1 + 0.1, v + 0.98, v + 0.98 + f.min_px_v(0.06), rail)
                f.fill(u0 - 0.1, u1 + 0.1, v + 0.1, v + 0.1 + f.min_px_v(0.05), rail)
                x = u0
                while x < u1:
                    f.fill(x, x + f.min_px_u(0.02), v + 0.1, v + 0.98, rail)
                    x += 0.17
    for it in second:
        k = it["k"]
        mat = tint(_mat(sp, it.get("mat", "trim")), mats)
        if k == "band":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], mat * 1.03)
            f.fill(it["u0"], it["u1"], it["v1"] - f.min_px_v(0.03), it["v1"], mat * 1.15)
            f.fill(it["u0"], it["u1"], it["v0"] - f.min_px_v(0.08 + 0.12 * it["proud"]), it["v0"], wall * 0.5)
        elif k == "panel":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], mat)
            f.mul(it["u1"] - f.min_px_u(0.08), it["u1"], it["v0"], it["v1"], 0.78)
            f.mul(it["u0"], it["u0"] + f.min_px_u(0.05), it["v0"], it["v1"], 1.08)
        elif k == "rust":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], mat)
            v = it["v0"]
            while v < it["v1"]:
                f.fill(it["u0"], it["u1"], v, v + f.min_px_v(0.04), mat * 0.7)
                v += 0.42
        elif k == "dentil":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], mat * 0.9)
            u = it["u0"]
            while u < it["u1"]:
                f.fill(u, u + it["w"], it["v0"], it["v1"], mat * 1.12)
                u += it["pitch"]
        elif k == "quoin":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], mat * 0.98)
        elif k == "fascia":
            f.fill(it["u0"], it["u1"], it["v0"], it["v1"], tint(_mat(sp, it.get("mat", "M_SignBand")), mats) if it.get("mat") else rgb("#2A2B2F"))
        elif k == "canopy":
            f.fill(it["u0"], it["u1"], it["v"] - it["thick"], it["v"], tint(sp["trim"], mats))
            f.fill(it["u0"], it["u1"], it["v"] - it["thick"] - f.min_px_v(0.1), it["v"] - it["thick"], rgb("#FFE0A0"))
            f.emit(it["u0"], it["u1"], it["v"] - it["thick"] - f.min_px_v(0.1), it["v"] - it["thick"], WARM)
            f.mul(it["u0"], it["u1"], it["v"] - it["thick"] - 0.9, it["v"] - it["thick"] - 0.1, 0.8)
        elif k == "balust":
            f.fill(it["u0"], it["u1"], it["v0"], it["v0"] + it["h"], trim * 0.9)
            u = it["u0"] + 0.05
            while u < it["u1"]:
                f.fill(u, u + f.min_px_u(0.1), it["v0"] + 0.12, it["v0"] + it["h"] - 0.12, trim * 1.1)
                u += 0.42
        elif k == "text":
            f.fill(it["u0"] - 0.4, it["u1"] + 0.4, it["v0"] - 0.25, it["v1"] + 0.25, rgb("#20242A"))
            u = it["u0"]
            n = len(it["text"])
            for j, ch in enumerate(it["text"]):
                a = it["u0"] + (it["u1"] - it["u0"]) * j / n
                if ch != " ":
                    f.fill(a + 0.05, a + (it["u1"] - it["u0"]) / n - 0.08, it["v0"] + 0.1, it["v1"] - 0.1, GOLD * 0.9)
                    f.emit(a + 0.05, a + (it["u1"] - it["u0"]) / n - 0.08, it["v0"] + 0.1, it["v1"] - 0.1, rgb("#FFD08A"))


def city_front(sp, rng, mats, q):
    plan = city_plan.PLANS[sp["family"]](sp)
    ze = plan["ze"]
    W = sp["W"]
    wall, base = tint(sp["wall"], mats), tint(sp["base"], mats)
    f = Face(W, ze, q)
    _plaster(f, rng, wall)
    GH = sp["GH"]
    if sp["family"] != "nsshow" or True:
        f.fill(0.0, W, 0.0, GH if sp["family"] not in ("tkhotel",) else GH, base)
    if sp["family"] == "tkhotel":                      # tower walls above the podium only; the rest of the atlas is never sampled
        pass
    paint_items(f, plan["items"], sp, rng, mats)
    if sp["family"] in ("nsdeco", "nslandmark"):        # chamfer squeezed into the corner, projected width c
        c = sp["chamfer"]
        Wf = plan["Wf"]
        paint_items(f, plan["chamfer_items"], sp, rng, mats, du=Wf, su=c / plan["cw"])
    return f


def city_side(sp, rng, mats, q, span, side):
    plan = city_plan.PLANS[sp["family"]](sp)
    ze = plan["ze"]
    wall, trim, base = tint(sp["wall"], mats), tint(sp["trim"], mats), tint(sp["base"], mats)
    f = Face(span, ze, q)
    _plaster(f, rng, wall)
    f.fill(0.0, span, 0.0, 0.9, base)
    fam = sp["family"]
    GH = sp["GH"]
    if fam == "tkhotel":
        zl = [GH + i * sp["FHp"] for i in range(sp["Fp"] - 1)]
        wins = city_plan.side_windows(sp, span, zl, sp["FHp"], (1.3, 3.4))
        zt = [plan["ze_p"] + i * sp["FHt"] for i in range(sp["Ft"] - 1)]
        wins += city_plan.side_windows(sp, span, zt, sp["FHt"], None)
    elif fam == "nsshow":
        wins = city_plan.side_windows(sp, span, [GH], 3.0, None)
    elif fam == "nslandmark":
        wins = city_plan.lm_side_windows(sp, span)
    else:
        zs = plan["zs"]
        wins = city_plan.side_windows(sp, span, zs[1:], sp["FH"])
    for (u0, u1, v0, v1) in wins:
        window(f, rng, u0, u1, v0, v1, wall, trim, 0.3, surround=False)
    if fam in ("nsdeco", "nslandmark") and side == "right":
        paint_items(f, plan["right_items"], sp, rng, mats, du=sp["chamfer"])
    f.fill(0.0, span, ze - 0.3, ze + 0.1, trim * 1.05)
    f.fill(0.0, span, ze - 0.3 - f.min_px_v(0.1), ze - 0.3, wall * 0.5)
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
    fam = sp.get("family", "apt")
    if fam == "apt":
        faces = [front(sp, rng, mats, q), plain(sp, rng, mats, q, sp["W"], False),
                 plain(sp, rng, mats, q, sp["D"], True), plain(sp, rng, mats, q, sp["D"], True)]
    elif fam in CITY_FAMILIES:
        faces = [city_front(sp, rng, mats, q), city_side(sp, rng, mats, q, sp["W"], "back"),
                 city_side(sp, rng, mats, q, sp["D"], "left"), city_side(sp, rng, mats, q, sp["D"], "right")]
    else:
        frontp = {"shed": shed_front, "stone": stone_front, "apt70": apt70_front, "metal": metal_front}[fam]
        faces = [frontp(sp, rng, mats, q), plain_dd(sp, rng, mats, q, sp["W"], False),
                 plain_dd(sp, rng, mats, q, sp["D"], True), plain_dd(sp, rng, mats, q, sp["D"], True)]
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
