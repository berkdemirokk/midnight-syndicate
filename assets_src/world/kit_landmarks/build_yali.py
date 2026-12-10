"""Waterside yali kit (Blender 5.3, deterministic, procedural only, no downloads). Round 2, lane bogaz.

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_yali.py

Original design, not a copy of any real house: a three-storey Bosphorus waterside timber house (yali) on a stone
plinth at the water. Ground floor stone with two arched boat sheds (kayik hane) opening onto the water, two timber
storeys above that overhang on corbels, a projecting bay window (cumba) on corbels over the road side, a two-storey
bay on brackets on each end wall (the one the road meets head-on), rows of tall framed windows (some lit at night,
amber, dimmer toward the head), a belt course, corner boards, a deep-eaved hipped tile roof with rafter tails
and a chimney, and a stone quay shelf with coping and mooring bollards in front of the house.

Frame (Blender metres, Z up; the glTF export turns Z into Godot Y, Blender Y into -Godot Z), the same as the mosque:
  origin  the quay's landward edge (Blender Y 0) at the module centre, ground level
  +X      forward along the road
  +Y      seaward: quay shelf Y 0..3.2, house body Y 3.2..3.2+depth, the sea front stands in the water
  Quay top Z 0.15 (the road kerbs sit at 0.15), the water is at Z -1.2.

Output (game/assets/world/kits/landmarks/):
  landmark_yali_<a|b|c|d>_lod0.glb  full detail          landmark_yali_<v>_lod1.glb  simplified (windows are panes)
  landmark_yali_<v>_lod2.glb        a few boxes and the roof
  landmark_quay_lod0.glb / lod1.glb a 12 m stone quay module: shelf, coping, steps down to the water, bollards
  landmark_yali_report.json         triangle counts per file and material

Materials (names are read by game/world/istanbul_bogaz/bogaz_waterfront.gd):
  M_Timber  painted timber boards (tinted per variant, triplanar planks)   M_Trim  white painted trim, frames, eaves
  M_Stone   plinth and ground floor        M_Paving  quay top      M_Roof  tiles
  M_Glass   every pane, shed interior and door leaf: the vertex colour is the window's light (black = unlit), so lit
            and dark windows share one draw   M_Iron  grilles, rails
  M_Photo   LOD2 only: the timber storeys and the end bays as one photo elevation (UV 0..1 over the two storeys;
            textures from build_yali_photo.py, picked per variant by bogaz_waterfront.gd). It replaces the timber box,
            the window boxes, belts and corner boards of that LOD: the far house read as a pale box with dark holes,
            and it costs fewer triangles and draws. LOD1 keeps the kit: at 60 to 160 m the mipmapped photo blurred its
            trim into the paint and the oxblood house read pink-white.
Shutters are M_Trim faces with a dark green vertex colour. M_Dark, M_GlassB/C and M_Shutter exist only while building:
recolour() folds them into M_Glass and M_Trim after the AO bake.
"""
import json
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_landmark as bl  # noqa: E402  (Part, Frame, arch_loop: shared drawing helpers)
ao = bl.ao
REPO = bl.REPO
OUT_DIR = bl.OUT_DIR

MATS = ["M_Timber", "M_Trim", "M_Stone", "M_Paving", "M_Roof", "M_Glass", "M_Dark", "M_Iron", "M_GlassB", "M_GlassC", "M_Shutter",
        "M_Photo"]
TIM, TRIM, STONE, PAVE, ROOF, GLASS, DARK, IRON, GLASSB, GLASSC, SHUT, PHOTO = range(12)
MAT_COLOURS = [(0.62, 0.52, 0.38, 1), (0.9, 0.88, 0.82, 1), (0.6, 0.57, 0.5, 1), (0.5, 0.48, 0.44, 1),
               (0.45, 0.2, 0.12, 1), (1.0, 0.8, 0.5, 1), (0.04, 0.05, 0.06, 1), (0.1, 0.1, 0.11, 1),
               (1.0, 0.8, 0.5, 1), (1.0, 0.8, 0.5, 1), (0.1, 0.2, 0.15, 1), (0.6, 0.3, 0.25, 1)]
# after the AO bake: building material -> (shipped material, vertex colour; None keeps the AO and multiplies by it)
WINDOW_LIGHT = {GLASS: (1.0, 0.5, 0.14), GLASSB: (0.95, 0.62, 0.26), GLASSC: (0.5, 0.24, 0.08), DARK: (0.0, 0.0, 0.0)}
PANE_HEAD_DIM = 0.55   # a lit pane loses this share of its light from sill to head (the room behind, not a flat card)
LIT_SHARE = 0.42       # of the storey windows; more than half lit read as a lantern, not a house
SHUTTER_TINT = (0.035, 0.085, 0.055)  # dark green louvres, multiplied into the white trim paint

SHELF_D = 3.2          # quay shelf depth (Y 0..3.2)
Z0 = 0.15              # quay top
WATER = -1.2
Z_F1, Z_F2, Z_EAVE = 3.75, 7.3, 10.75   # floor levels (top of ground floor, top of floor 1, eave)
OVER = 0.55            # overhang of the timber storeys

# variant: width along the road, depth, windows per floor, roof pitch rise, cumba on the road side
# Photo elevation per variant (build_yali_photo.py VARIANT_PHOTO) and its u ranges in the crop: the end wall's two side
# parts (pilaster and windows), the bay front and a plain strip for the bay cheeks
PHOTO_OF = {"a": "01", "b": "01", "c": "02", "d": "02"}
PHOTO_U = {"01": dict(left=(0.0, 0.265), bay=(0.377, 0.623), right=(0.735, 1.0), cheek=(0.377, 0.41)),
           "02": dict(left=(0.0, 0.168), bay=(0.168, 0.357), right=(0.832, 1.0), cheek=(0.168, 0.2))}

VARIANTS = {
    "a": dict(w=17.0, d=11.0, nwin=5, rise=3.9, cumba=-3.2, chimney=5.0, seed=11),
    "b": dict(w=14.0, d=10.0, nwin=4, rise=3.5, cumba=3.0, chimney=-4.0, seed=23),
    "c": dict(w=21.0, d=11.5, nwin=6, rise=4.1, cumba=-5.0, chimney=7.0, seed=37),
    "d": dict(w=12.0, d=9.5, nwin=3, rise=3.3, cumba=0.0, chimney=3.0, seed=41),
}


class P(bl.Part):
    def face(self, fr, u0, u1, v0, v1, off, mat):
        """One quad in a wall frame, facing out (far LOD window parts: no sides, no back)."""
        return self.poly([fr.at(u0, v0, off), fr.at(u1, v0, off), fr.at(u1, v1, off), fr.at(u0, v1, off)], mat, fr.n3)

    def bracket(self, fr, u, half_w, v_top, drop, reach, mat):
        """Eave bracket on a wall frame: a triangle (down the wall by drop, out under the soffit by reach) of width 2 half_w."""
        a = [fr.at(u - half_w, v_top, 0.0), fr.at(u - half_w, v_top - drop, 0.0), fr.at(u - half_w, v_top, reach)]
        b = [fr.at(u + half_w, v_top, 0.0), fr.at(u + half_w, v_top - drop, 0.0), fr.at(u + half_w, v_top, reach)]
        self.poly(a, mat, -fr.t3)
        self.poly(b, mat, fr.t3)
        self.poly([a[1], b[1], b[2], a[2]], mat, fr.n3 - Vector((0.0, 0.0, 1.0)))

    def photo(self, fr, u0, u1, z0, z1, off, c0, c1):
        """Photo quad on a wall frame: the picture's u range c0..c1 runs left to right as seen from outside, its v is the
        height over the two timber storeys (Z_F1 at the bottom, Z_EAVE at the top)."""
        f = self.face(fr, u0, u1, z0, z1, off, PHOTO)
        uv = self.bm.loops.layers.uv.verify()
        flip = (-fr.ny * fr.tx + fr.nx * fr.ty) < 0.0  # the frame's u runs right to left for a viewer outside
        for lp in f.loops:
            co = lp.vert.co
            u = (co.x - fr.cx) * fr.tx + (co.y - fr.cy) * fr.ty
            k = (u - u0) / (u1 - u0)
            lp[uv].uv = (c0 + ((1.0 - k) if flip else k) * (c1 - c0), (co.z - Z_F1) / (Z_EAVE - Z_F1))
        return f

    def tri(self, a, b, c, mat, outward):
        return self.poly([a, b, c], mat, outward)

    def prism_x(self, x0, x1, prof, mat):
        """Extrude a (y, z) profile (convex, counter-clockwise seen from +X) along X."""
        n = len(prof)
        cy = sum(p[0] for p in prof) / n
        cz = sum(p[1] for p in prof) / n
        for i in range(n):
            j = (i + 1) % n
            (ya, za), (yb, zb) = prof[i], prof[j]
            out = (0.0, (ya + yb) / 2 - cy, (za + zb) / 2 - cz)
            self.poly([(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], mat, out)
        self.poly([(x0, y, z) for y, z in prof], mat, (-1, 0, 0))
        self.poly([(x1, y, z) for y, z in prof], mat, (1, 0, 0))


def frames(x0, x1, y0, y1, base):
    """Four wall frames of a box body, outward normals +Y (sea), -Y (road), +X, -X. u runs along each wall."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    return {
        "sea": bl.Frame(cx, y1, 1, 0, 0, 1, base),
        "road": bl.Frame(cx, y0, 1, 0, 0, -1, base),
        "east": bl.Frame(x1, cy, 0, 1, 1, 0, base),
        "west": bl.Frame(x0, cy, 0, 1, -1, 0, base),
    }


def window(p, fr, u, v, w, h, pane, detail, sill=True, shutters=True):
    """Tall sash window. pane is the pane material (GLASS/GLASSB/GLASSC lit, DARK unlit). detail 0: framed box work;
    1: flat quads that do not overlap (casing, two sashes, meeting rail, proud sill, shutters); 2: pane on a casing card."""
    if detail == 2:
        p.face(fr, u - w / 2 - 0.13, u + w / 2 + 0.13, v - 0.13, v + h + 0.16, 0.04, TRIM)
        p.face(fr, u - w / 2, u + w / 2, v, v + h, 0.1, pane)
        return
    if detail == 0:
        p.lbox(fr, u - w / 2, u + w / 2, v, v + h, 0.0, 0.04, pane)
        f = 0.09
        p.lbox(fr, u - w / 2 - f, u - w / 2, v - f, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u + w / 2, u + w / 2 + f, v - f, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u - w / 2, u + w / 2, v + h, v + h + f, 0.0, 0.14, TRIM)
        p.lbox(fr, u - w / 2, u + w / 2, v - f, v, 0.0, 0.14, TRIM)
        p.lbox(fr, u - 0.025, u + 0.025, v, v + h, 0.04, 0.1, TRIM)                       # mullion
        p.lbox(fr, u - w / 2, u + w / 2, v + h * 0.5, v + h * 0.5 + 0.06, 0.04, 0.1, TRIM)  # meeting rail of the sash
        p.lbox(fr, u - w / 2 - 0.2, u + w / 2 + 0.2, v + h + f, v + h + f + 0.12, 0.0, 0.26, TRIM)  # head cap
        if sill:
            p.lbox(fr, u - w / 2 - 0.15, u + w / 2 + 0.15, v - f - 0.1, v - f, 0.0, 0.3, TRIM)
        for s in (-1.0, 1.0) if shutters else ():  # louvred shutters folded back beside the frame
            us = u + s * (w / 2 + f + 0.22)
            p.lbox(fr, us - 0.19, us + 0.19, v - 0.05, v + h + 0.05, 0.0, 0.07, SHUT)
    else:
        f, o, vm = 0.12, 0.06, v + h * 0.5
        p.face(fr, u - w / 2, u + w / 2, v, vm - 0.04, 0.04, pane)
        p.face(fr, u - w / 2, u + w / 2, vm + 0.04, v + h, 0.04, pane)
        p.face(fr, u - w / 2, u + w / 2, vm - 0.04, vm + 0.04, o, TRIM)
        p.face(fr, u - w / 2 - f, u - w / 2, v, v + h, o, TRIM)
        p.face(fr, u + w / 2, u + w / 2 + f, v, v + h, o, TRIM)
        p.lbox(fr, u - w / 2 - f - 0.08, u + w / 2 + f + 0.08, v + h, v + h + 0.16, 0.0, 0.2, TRIM)  # head cap
        if sill:
            p.lbox(fr, u - w / 2 - f - 0.05, u + w / 2 + f + 0.05, v - 0.12, v, 0.0, 0.24, TRIM)
        for s in (-1.0, 1.0) if shutters else ():
            us = u + s * (w / 2 + f + 0.23)
            p.face(fr, us - 0.2, us + 0.2, v - 0.03, v + h + 0.03, o, SHUT)


def pane_of(r, share):
    """Pane material from one random number: lit below share (three light tones), else dark."""
    return DARK if r >= share else (GLASS, GLASSB, GLASSC)[min(2, int(r / share * 3.0))]


def storey_windows(p, v, rnd, detail):
    """Windows of the two timber storeys, on all four faces. The same random sequence at every LOD."""
    hx, y0, y1 = v["w"] / 2, SHELF_D, SHELF_D + v["d"]
    ox0, ox1, oy0, oy1 = -hx - OVER, hx + OVER, y0 - 0.25, y1 + OVER
    for fname, fr0 in frames(ox0, ox1, oy0, oy1, 0.0).items():
        n, span = (v["nwin"], (ox1 - ox0) - 2.4) if fname in ("sea", "road") else (2, (oy1 - oy0) - 3.0)
        step = span / max(n - 1, 1) if n > 1 else 0.0
        for fl, (zb, hgt) in enumerate(((Z_F1 + 0.45, 2.15), (Z_F2 + 0.4, 2.15))):
            for k in range(n):
                u = -span / 2 + k * step if n > 1 else 0.0
                if fname == "road" and fl == 0 and abs(u - v["cumba"]) < 2.3:
                    continue  # the cumba stands here
                window(p, fr0, u, zb, 0.95, hgt, pane_of(rnd.random(), LIT_SHARE), detail)


BAY_W, BAY_D = 4.4, 1.0   # the main eave overhangs 1.2 m: the bay stays under it


def end_bays(p, v, rnd, detail):
    """Two-storey bay (cumba) in the middle of each end wall, under the main eave: the wall the road meets head-on was
    a flat panel with two windows. Timber box, three sashes a storey on its front and one on the cheek the road sees,
    corner boards, belt and cornice, and long brackets from the stone ground floor (LOD0 and LOD1)."""
    hx, cy = v["w"] / 2, SHELF_D + (v["d"] + OVER - 0.25) / 2
    zb0, zb1 = Z_F1 + 0.05, Z_EAVE - 0.22
    for fu in (-1.0, 1.0):
        xw = fu * (hx + OVER)            # the timber wall
        xf = xw + fu * BAY_D             # the bay front
        p.box(min(xw, xf), max(xw, xf), cy - BAY_W / 2, cy + BAY_W / 2, zb0, zb1, TIM)
        front = bl.Frame(xf, cy, 0, 1, fu, 0, 0.0)
        for zb in (Z_F1 + 0.45, Z_F2 + 0.4):
            for k in (-1, 0, 1):
                window(p, front, k * 1.35, zb, 0.95, 2.15, pane_of(rnd.random(), 0.5), detail, sill=False, shutters=False)
            pane = pane_of(rnd.random(), 0.5)  # drawn at every LOD: the same windows are lit near and far
            if detail < 2:
                cheek = bl.Frame((xw + xf) / 2, cy - BAY_W / 2, 1, 0, 0, -1, 0.0)
                window(p, cheek, 0.0, zb, 0.6, 2.15, pane, detail, sill=False, shutters=False)
        x0, x1 = min(xw, xf) - 0.08, max(xw, xf) + 0.08
        p.box(x0, x1, cy - BAY_W / 2 - 0.08, cy + BAY_W / 2 + 0.08, Z_F2 - 0.1, Z_F2 + 0.08, TRIM)   # belt
        p.box(x0 - 0.05, x1 + 0.05, cy - BAY_W / 2 - 0.13, cy + BAY_W / 2 + 0.13, zb1 - 0.2, zb1, TRIM)  # cornice
        p.box(x0 - 0.05, x1 + 0.05, cy - BAY_W / 2 - 0.13, cy + BAY_W / 2 + 0.13, zb0 - 0.14, zb0 + 0.1, TRIM)  # base moulding
        if detail < 2:
            for side in (-1.0, 1.0):
                yc = cy + side * BAY_W / 2
                p.box(xf - 0.1, xf + 0.1, yc - 0.1, yc + 0.1, zb0, zb1, TRIM)  # corner boards
            stone = bl.Frame(fu * hx, cy, 0, 1, fu, 0, 0.0)
            for u in (-1.8, -0.6, 0.6, 1.8):
                p.bracket(stone, u, 0.09, zb0 - 0.14, 1.25, OVER + BAY_D - 0.1, TRIM)


def photo_body(p, v, vname):
    """LOD2: the two timber storeys and the end bays as the photo elevation. Sea and road faces carry the whole
    picture, each end wall its side parts left and right of the bay, the bay its bay front; the overhang soffit is trim."""
    pu = PHOTO_U[PHOTO_OF[vname]]
    hx = v["w"] / 2
    ox0, ox1, oy0, oy1 = -hx - OVER, hx + OVER, SHELF_D - 0.25, SHELF_D + v["d"] + OVER
    half_u = {"sea": (ox1 - ox0) / 2, "road": (ox1 - ox0) / 2, "east": (oy1 - oy0) / 2, "west": (oy1 - oy0) / 2}
    for fname, fr in frames(ox0, ox1, oy0, oy1, 0.0).items():
        hu = half_u[fname]
        if fname in ("sea", "road"):
            p.photo(fr, -hu, hu, Z_F1, Z_EAVE, 0.0, 0.0, 1.0)
            continue
        # seen from outside the left part is at the frame's -u when it runs left to right
        flip = (-fr.ny * fr.tx + fr.nx * fr.ty) < 0.0
        lo, hi = (pu["right"], pu["left"]) if flip else (pu["left"], pu["right"])
        p.photo(fr, -hu, -BAY_W / 2, Z_F1, Z_EAVE, 0.0, *lo)
        p.photo(fr, -BAY_W / 2, BAY_W / 2, Z_F1, Z_EAVE, 0.0, *pu["bay"])
        p.photo(fr, BAY_W / 2, hu, Z_F1, Z_EAVE, 0.0, *hi)
    p.poly([(ox0, oy0, Z_F1), (ox1, oy0, Z_F1), (ox1, oy1, Z_F1), (ox0, oy1, Z_F1)], TRIM, (0, 0, -1))  # overhang soffit
    cy = (oy0 + oy1) / 2
    zb0, zb1 = Z_F1 + 0.05, Z_EAVE - 0.22
    for fu in (-1.0, 1.0):
        xw = fu * (hx + OVER)
        xf = xw + fu * BAY_D
        x0, x1 = min(xw, xf), max(xw, xf)
        p.photo(bl.Frame(xf, cy, 0, 1, fu, 0, 0.0), -BAY_W / 2, BAY_W / 2, zb0, zb1, 0.0, *pu["bay"])
        for side in (-1.0, 1.0):
            p.photo(bl.Frame((xw + xf) / 2, cy + side * BAY_W / 2, 1, 0, 0, side, 0.0), -BAY_D / 2, BAY_D / 2, zb0, zb1, 0.0, *pu["cheek"])
        p.poly([(x0, cy - BAY_W / 2, zb0), (x1, cy - BAY_W / 2, zb0), (x1, cy + BAY_W / 2, zb0), (x0, cy + BAY_W / 2, zb0)], TRIM, (0, 0, -1))
        p.box(x0 - 0.13, x1 + 0.13, cy - BAY_W / 2 - 0.13, cy + BAY_W / 2 + 0.13, zb1 - 0.2, zb1, TRIM)  # cornice: the bay's edge against the sky


TUNNEL = 1.2


def arch_wall(p, fr, half_w, z_bot, z_top, arches, mat):
    """Wall panel (sea or road face, outward fr.n3) as one polygon whose bottom edge has arched openings.
    arches: list of (centre u, width, spring v above z_bot). The reveal of each opening is a tunnel of depth TUNNEL."""
    pts = [(-half_w, z_bot), (-half_w, z_top), (half_w, z_top), (half_w, z_bot)]
    for cu, w, spring in sorted(arches, key=lambda a: -a[0]):
        r = w / 2
        pts.append((cu + r, z_bot))
        pts.append((cu + r, z_bot + spring))
        for j in range(1, 7):
            a = math.pi * j / 7
            pts.append((cu + r * math.cos(a), z_bot + spring + r * math.sin(a)))
        pts.append((cu - r, z_bot + spring))
        pts.append((cu - r, z_bot))
    p.poly([fr.at(u, v, 0.0) for u, v in pts], mat, fr.n3)
    for cu, w, spring in arches:  # tunnel, dark interior behind
        r = w / 2
        loop = [(cu + r, z_bot), (cu + r, z_bot + spring)]
        for j in range(1, 7):
            a = math.pi * j / 7
            loop.append((cu + r * math.cos(a), z_bot + spring + r * math.sin(a)))
        loop += [(cu - r, z_bot + spring), (cu - r, z_bot)]
        for k in range(len(loop) - 1):
            a, b = loop[k], loop[k + 1]
            mid = fr.at(0.5 * (a[0] + b[0]), 0.5 * (a[1] + b[1]), -0.6)
            inward = fr.at(cu, z_bot + spring * 0.5, -0.6) - mid  # the reveal faces into the opening
            p.poly([fr.at(a[0], a[1], 0.0), fr.at(b[0], b[1], 0.0), fr.at(b[0], b[1], -TUNNEL), fr.at(a[0], a[1], -TUNNEL)],
                   mat, inward)
        p.poly([fr.at(u, vv, -TUNNEL) for u, vv in loop], DARK, fr.n3)


def hip_roof(p, x0, x1, y0, y1, z, rise, ridge_gap):
    """Hipped roof over a rectangle at eave height z; apex ridge along X, shortened by ridge_gap at each end."""
    ya = (y0 + y1) / 2
    rx0, rx1 = x0 + ridge_gap, x1 - ridge_gap
    zt = z + rise
    P0, P1, P2, P3 = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
    R0, R1 = (rx0, ya, zt), (rx1, ya, zt)
    p.poly([P0, P1, R1, R0], ROOF, (0, -1, 0.7))
    p.poly([P2, P3, R0, R1], ROOF, (0, 1, 0.7))
    p.poly([P3, P0, R0], ROOF, (-1, 0, 0.6))
    p.poly([P1, P2, R1], ROOF, (1, 0, 0.6))
    # soffit plate under the eave overhang
    p.poly([(x0, y0, z - 0.05), (x0, y1, z - 0.05), (x1, y1, z - 0.05), (x1, y0, z - 0.05)], TRIM, (0, 0, -1))
    # fascia board around the eave and the ridge cap
    for (a, b, out) in (((x0, y0), (x1, y0), (0, -1, 0)), ((x1, y1), (x0, y1), (0, 1, 0))):
        p.poly([(a[0], a[1], z - 0.05), (b[0], b[1], z - 0.05), (b[0], b[1], z + 0.16), (a[0], a[1], z + 0.16)], TRIM, out)
    for (a, b, out) in (((x0, y1), (x0, y0), (-1, 0, 0)), ((x1, y0), (x1, y1), (1, 0, 0))):
        p.poly([(a[0], a[1], z - 0.05), (b[0], b[1], z - 0.05), (b[0], b[1], z + 0.16), (a[0], a[1], z + 0.16)], TRIM, out)
    p.box(rx0 - 0.2, rx1 + 0.2, ya - 0.14, ya + 0.14, zt - 0.02, zt + 0.22, TRIM)


def build_yali(detail, vname):
    v = VARIANTS[vname]
    rnd = random.Random(v["seed"])
    p = P(detail)
    W, D = v["w"], v["d"]
    hx = W / 2
    y0, y1 = SHELF_D, SHELF_D + D
    # --- quay shelf: stone block, paving top, coping and bollards
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0 + 0.2, -1.6, Z0, STONE)
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0, Z0, Z0 + 0.02, PAVE)
    if detail == 0:
        p.box(-hx - 3.0, hx + 3.0, 0.0, 0.25, Z0, Z0 + 0.14, STONE)  # kerb stone along the railing side
        for x in (-hx - 2.0, hx + 2.0):
            p.lathe([(0.15, Z0), (0.12, Z0 + 0.3), (0.19, Z0 + 0.5), (0.0, Z0 + 0.58)], 8, IRON, x, 1.5)
    # --- ground floor: stone body with boat sheds on the sea front, door and grilled windows on the road side
    zg1 = Z_F1
    # plinth and solid ground floor stop TUNNEL short of the sea wall, so the shed tunnels are open to the water
    p.box(-hx, hx, y0, y1 - TUNNEL, -1.6, Z0, STONE)
    sea = bl.Frame(0, y1, 1, 0, 0, 1, 0.0)
    sheds = [(-hx * 0.5, 3.3, 2.6), (hx * 0.5, 3.3, 2.6)] if W > 13 else [(0.0, 3.4, 2.6)]
    arch_wall(p, sea, hx, WATER, zg1, sheds, STONE)
    p.box(-hx, hx, y0, y1 - TUNNEL, Z0, zg1, STONE)
    road = bl.Frame(0, y0, 1, 0, 0, -1, 0.0)
    p.poly([road.at(u, vv, 0.0) for u, vv in ((-hx, Z0), (-hx, zg1), (hx, zg1), (hx, Z0))], STONE, road.n3)
    for fu in (1, -1):
        fr = bl.Frame(fu * hx, (y0 + y1) / 2, 0, 1, fu, 0, 0.0)
        p.poly([fr.at(u, vv, 0.0) for u, vv in ((-D / 2, -1.6), (-D / 2, zg1), (D / 2, zg1), (D / 2, -1.6))], STONE, fr.n3)
    # road side door (arched, dark leaf, stone surround) and two grilled windows each side
    rf = bl.Frame(0, y0, 1, 0, 0, -1, 0.0)
    loop = bl.arch_loop(1.5, 2.1, 8)
    p.poly([rf.at(u, vv + Z0, 0.04) for u, vv in loop], DARK, rf.n3)
    if detail == 0:
        outer = bl.arch_loop(1.5, 2.1, 8, 0.22)
        for i in range(len(loop)):
            j = (i + 1) % len(loop)
            p.poly([rf.at(loop[i][0], loop[i][1] + Z0, 0.16), rf.at(loop[j][0], loop[j][1] + Z0, 0.16),
                    rf.at(outer[j][0], outer[j][1] + Z0, 0.16), rf.at(outer[i][0], outer[i][1] + Z0, 0.16)], TRIM, rf.n3)
        p.lbox(rf, -1.0, 1.0, 0.0 + Z0 - 0.15, Z0 + 0.0, 0.0, 0.5, STONE)  # threshold step
    for sx in (-1.0, 1.0):
        for k in range(max(1, int(W / 8.5))):
            u = sx * (3.4 + 3.6 * k)
            if abs(u) > hx - 1.2:
                continue
            p.lbox(rf, u - 0.55, u + 0.55, Z0 + 1.1, Z0 + 2.3, 0.0, 0.04, DARK)
            if detail == 0:
                p.lbox(rf, u - 0.65, u + 0.65, Z0 + 1.0, Z0 + 1.1, 0.0, 0.2, TRIM)
                p.lbox(rf, u - 0.65, u + 0.65, Z0 + 2.3, Z0 + 2.42, 0.0, 0.2, TRIM)
                for b in range(-2, 3):  # window grille bars
                    p.lbox(rf, u + b * 0.2 - 0.015, u + b * 0.2 + 0.015, Z0 + 1.1, Z0 + 2.3, 0.04, 0.09, IRON)
    # string course on top of the ground floor, all round
    p.box(-hx - 0.1, hx + 0.1, y0 - 0.1, y1 + 0.1, zg1 - 0.18, zg1, TRIM)
    # --- two timber storeys with the overhang
    ox0, ox1, oy0, oy1 = -hx - OVER, hx + OVER, y0 - 0.25, y1 + OVER
    tb = frames(ox0, ox1, oy0, oy1, 0.0)
    p.box(ox0, ox1, oy0, oy1, zg1, Z_EAVE, TIM)
    # corbels under the overhang (angled braces)
    if detail == 0:
        for xx in [ox0 + 0.5 + k * (ox1 - ox0 - 1.0) / 8.0 for k in range(9)]:
            p.prism_x(xx - 0.09, xx + 0.09, [(y1, zg1 - 0.2), (y1 + OVER, zg1 - 0.2), (y1 + OVER, zg1)], TRIM)
        for yy in (y0 + 1.8, y1 - 1.8):
            for sx in (-1.0, 1.0):
                xc = sx * (hx + OVER)
                p.box(xc - (0.0 if sx > 0 else OVER), xc + (OVER if sx > 0 else 0.0), yy - 0.09, yy + 0.09, zg1 - 0.2, zg1, TRIM)
    # belt course between the floors and under the eave, corner boards
    p.box(ox0 - 0.07, ox1 + 0.07, oy0 - 0.07, oy1 + 0.07, Z_F2 - 0.1, Z_F2 + 0.08, TRIM)
    p.box(ox0 - 0.12, ox1 + 0.12, oy0 - 0.12, oy1 + 0.12, Z_EAVE - 0.22, Z_EAVE, TRIM)
    for cxp in (ox0, ox1):
        for cyp in (oy0, oy1):
            p.box(cxp - 0.12, cxp + 0.12, cyp - 0.12, cyp + 0.12, zg1, Z_EAVE, TRIM)
    # windows on the sea and road faces of both storeys, side faces get two per storey
    storey_windows(p, v, rnd, detail)
    end_bays(p, v, rnd, detail)
    # cumba: three-faceted bay on corbels on the road side, floor 1
    cu = v["cumba"]
    if cu != 0.0 or vname == "d":
        bw, bd = 3.4, 1.25
        zb0, zb1 = zg1 + 0.05, Z_F2 - 0.1
        yb = oy0
        p.box(cu - bw / 2, cu + bw / 2, yb - bd + 0.35, yb, zb0, zb1, TIM)
        bf = bl.Frame(cu, yb - bd + 0.35, 1, 0, 0, -1, 0.0)
        for k in (-1, 0, 1):
            window(p, bf, k * 1.05, zb0 + 0.4, 0.78, 1.95, pane_of(rnd.random(), 0.5), detail, sill=False, shutters=False)
        p.box(cu - bw / 2 - 0.12, cu + bw / 2 + 0.12, yb - bd + 0.2, yb + 0.05, zb1, zb1 + 0.16, TRIM)  # cornice
        if detail == 0:
            for kx in (-1.4, -0.5, 0.5, 1.4):
                p.prism_x(cu + kx - 0.07, cu + kx + 0.07, [(yb - bd + 0.35, zb0 - 0.7), (yb - bd + 0.35, zb0), (yb, zb0)], TRIM)
            p.prism_x(cu - bw / 2 - 0.1, cu + bw / 2 + 0.1, [(yb - bd + 0.2, zb1 + 0.16), (yb, zb1 + 0.16), (yb, zb1 + 0.7)], ROOF)
    # sea front cumba on floor 2, centred, on corbels: the bay the boats pass under
    if detail < 2 and W > 13:
        bw, bd = 4.2, 1.1
        zb0, zb1 = Z_F2 + 0.05, Z_EAVE - 0.3
        p.box(-bw / 2, bw / 2, oy1, oy1 + bd, zb0, zb1, TIM)
        bf2 = bl.Frame(0, oy1 + bd, 1, 0, 0, 1, 0.0)
        for k in (-1, 0, 1):
            window(p, bf2, k * 1.25, zb0 + 0.45, 0.85, 1.8, pane_of(rnd.random(), 0.5), detail, sill=False, shutters=False)
        p.box(-bw / 2 - 0.12, bw / 2 + 0.12, oy1 - 0.05, oy1 + bd + 0.12, zb1, zb1 + 0.16, TRIM)
        if detail == 0:
            for kx in (-1.7, -0.6, 0.6, 1.7):
                p.prism_x(kx - 0.07, kx + 0.07, [(oy1 + bd, zb0 - 0.8), (oy1 + bd, zb0), (oy1, zb0)], TRIM)
            p.prism_x(-bw / 2 - 0.1, bw / 2 + 0.1, [(oy1 - 0.05, zb1 + 0.16), (oy1 + bd + 0.12, zb1 + 0.16), (oy1 - 0.05, zb1 + 0.8)], ROOF)
    # --- roof, chimney
    hip_roof(p, ox0 - 1.2, ox1 + 1.2, oy0 - 1.2, oy1 + 1.2, Z_EAVE, v["rise"], 1.0 + (oy1 - oy0) * 0.5)
    ch = v["chimney"]
    p.box(ch - 0.45, ch + 0.45, (y0 + y1) / 2 - 0.4, (y0 + y1) / 2 + 0.4, Z_EAVE + 1.2, Z_EAVE + v["rise"] + 1.6, STONE)
    p.box(ch - 0.6, ch + 0.6, (y0 + y1) / 2 - 0.55, (y0 + y1) / 2 + 0.55, Z_EAVE + v["rise"] + 1.6, Z_EAVE + v["rise"] + 1.85, TRIM)
    for fname, fr0 in tb.items():  # eave brackets (furus) under the soffit, all round
        length = (ox1 - ox0) if fname in ("sea", "road") else (oy1 - oy0)
        nb = max(2, int(round(length / 1.6)))
        for k in range(nb):
            u = -length / 2 + 0.45 + k * (length - 0.9) / (nb - 1)
            if fname in ("east", "west") and abs(u) < BAY_W / 2 + 0.2:
                continue  # the end bay stands here
            p.bracket(fr0, u, 0.1, Z_EAVE - 0.05, 0.9, 1.0, TRIM)
    if detail == 0:  # rafter tails under the eave on the long faces
        for k in range(int((ox1 - ox0 + 2.4) / 0.9)):
            xx = ox0 - 1.2 + 0.45 + k * 0.9
            p.box(xx - 0.05, xx + 0.05, oy0 - 1.2, oy0 - 0.9, Z_EAVE - 0.18, Z_EAVE - 0.05, TIM)
            p.box(xx - 0.05, xx + 0.05, oy1 + 0.9, oy1 + 1.2, Z_EAVE - 0.18, Z_EAVE - 0.05, TIM)
    return p


def build_quay_module(detail):
    """12 m stone quay module, centred on X 0: shelf, coping, two steps down to the water, bollards, a mooring ring."""
    p = P(detail)
    L = 12.0
    hx = L / 2
    p.box(-hx, hx, 0.0, 3.4, -1.6, Z0, STONE)
    p.box(-hx, hx, 0.0, 3.2, Z0, Z0 + 0.02, PAVE)
    p.box(-hx, hx, 3.2, 3.9, -1.6, -0.45, STONE)
    p.box(-hx, hx, 3.9, 4.5, -1.6, -0.9, STONE)
    p.box(-hx, hx, 3.0, 3.55, Z0, Z0 + 0.24, PAVE)  # dressed coping at the sea edge, proud of the wall: a shadow line under it
    if detail == 0:
        p.box(-hx, hx, 0.0, 0.25, Z0, Z0 + 0.14, STONE)
        for x in (-4.5, 0.0, 4.5):
            p.lathe([(0.15, Z0), (0.12, Z0 + 0.3), (0.19, Z0 + 0.5), (0.0, Z0 + 0.58)], 8, IRON, x, 2.7)
        for x in (-hx + 1.0, 0.0, hx - 1.0):  # joint lines of the paving slabs
            p.box(x - 0.02, x + 0.02, 0.3, 3.1, Z0 + 0.02, Z0 + 0.04, STONE)
    return p


def build_lod2(vname):
    v = VARIANTS[vname]
    p = P(2)
    W, D = v["w"], v["d"]
    hx = W / 2
    y0, y1 = SHELF_D, SHELF_D + D
    p.box(-hx - 3.0, hx + 3.0, 0.0, y0, -1.6, Z0, STONE)
    p.box(-hx, hx, y0, y1, -1.6, Z_F1, STONE)
    # white string course over the stone; the storeys, their windows and the end bays are the photo elevation
    p.box(-hx - 0.1, hx + 0.1, y0 - 0.1, y1 + 0.1, Z_F1 - 0.18, Z_F1, TRIM)
    photo_body(p, v, vname)
    hip_roof(p, -hx - OVER - 1.2, hx + OVER + 1.2, y0 - 1.45, y1 + OVER + 1.2, Z_EAVE, v["rise"], 1.0 + (y1 - y0) * 0.5)
    return p


def recolour(mesh):
    """Fold the building-only materials into the shipped ones: window light and shutter paint go to the vertex colour."""
    ca = mesh.color_attributes.active_color
    if ca is None:  # LOD2 has no AO bake
        ca = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        ca.data.foreach_set("color", [1.0] * (len(mesh.loops) * 4))
        mesh.color_attributes.active_color = ca
    for poly in mesh.polygons:
        mi = poly.material_index
        if mi in WINDOW_LIGHT:
            r, g, b = WINDOW_LIGHT[mi]
            for li in poly.loop_indices:
                z = mesh.vertices[mesh.loops[li].vertex_index].co.z
                t = min(max((z - (Z_F2 if z >= Z_F2 else Z_F1) - 0.4) / 2.2, 0.0), 1.0)  # sill to head of its storey
                k = 1.0 - PANE_HEAD_DIM * t
                ca.data[li].color = (r * k, g * k, b * k, 1.0)
            poly.material_index = GLASS
        elif mi == SHUT:
            for li in poly.loop_indices:
                k = ca.data[li].color[0]
                ca.data[li].color = (SHUTTER_TINT[0] * k, SHUTTER_TINT[1] * k, SHUTTER_TINT[2] * k, 1.0)
            poly.material_index = TRIM


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, MAT_COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col
        mats.append(m)
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/build_yali.py", "files": {}}
    jobs = []
    for vn in VARIANTS:
        jobs.append(("landmark_yali_%s_lod0" % vn, lambda vn=vn: build_yali(0, vn), 8.0))
        jobs.append(("landmark_yali_%s_lod1" % vn, lambda vn=vn: build_yali(1, vn), None))
        jobs.append(("landmark_yali_%s_lod2" % vn, lambda vn=vn: build_lod2(vn), None))
    jobs.append(("landmark_quay_lod0", lambda: build_quay_module(0), 6.0))
    jobs.append(("landmark_quay_lod1", lambda: build_quay_module(1), None))
    for name, fn, cell in jobs:
        p = fn()
        bmesh.ops.triangulate(p.bm, faces=list(p.bm.faces))
        per = {}
        fold = {DARK: GLASS, GLASSB: GLASS, GLASSC: GLASS, SHUT: TRIM}  # M_Photo stays its own surface
        for f in p.bm.faces:
            nm = MATS[fold.get(f.material_index, f.material_index)]
            per[nm] = per.get(nm, 0) + 1
        mesh = bpy.data.meshes.new(name)
        p.bm.normal_update()
        p.bm.to_mesh(mesh)
        p.bm.free()
        for m in mats:
            mesh.materials.append(m)
        # drop unused material slots so a surface exists only where it has faces
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, name + ".glb")
        if "_lod2" not in name:
            ao.bake_ao([obj], cell_m=cell)
        recolour(mesh)
        ao.export_glb_ao(path, [obj])
        mesh.calc_loop_triangles()
        used = sorted(k for k, v in per.items() if v)
        report["files"][name] = {"tris": len(mesh.loop_triangles), "tris_before_ao": sum(per.values()),
                                 "materials": used, "tris_per_material": per,
                                 "file": os.path.relpath(path, REPO).replace("\\", "/")}
        print("[yali] %s tris=%d draws(surfaces)=%d" % (name, len(mesh.loop_triangles), len(used)))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    with open(os.path.join(OUT_DIR, "landmark_yali_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
