"""Facade plans of the Taksim (bld_tk_*) and Nisantasi (bld_ns_*) families. Plain Python, no Blender.

One plan per block is the single source of truth for BOTH the modelled facade (city_families.py, Blender) and the painted LOD2 impostor
(impostor_facade.py), so the distant card shows the same bays, balconies, shop fronts and bands as the near model.

Coordinates are facade metres: u across from the left edge of the footprint, v up from the pavement. Items are dicts with a kind "k":
  win     window  (style sash|french|deco|slot, head none|pedi|seg, shut, p = lit chance)
  iron    balcony (u0,u1,v = slab top, proj, kind cast|wrought|juliet)
  band    horizontal band proud of the wall (mat = "wall"|"trim"|"base"|material name)
  panel   vertical or free panel proud of the wall
  rust    rusticated stone courses
  dentil  evenly spaced small blocks (dentils / modillions)
  ribbon  continuous window strip with mullions
  shop    shop opening with a real room behind the glass (card = interior card 0-3, awn = awning kind, deep = room depth)
  door    entrance (recess = reveal depth)
  fascia  sign band over a shop (anchor True: anchor_sign_NN)
  bay     angled cumba bay
  balust  roof-edge balustrade
  quoin   corner quoins
  canopy  projecting slab (hotel lobby canopy, showroom canopy)
  text    lit name letters (text, height)
"""
import math

SHOP_TOP_TK = 3.4


def floors(sp):
    GH, FH, F = sp["GH"], sp["FH"], sp["F"]
    zs = [0.0] + [GH + i * FH for i in range(F - 1)]
    return zs, GH + (F - 1) * FH


def ground_layout(sp, W=None, PE=None):
    """Left-to-right ground floor: [(kind, name, u0, u1)], kind shop or door. Tokens 'shop:kind[:width]' and 'door'."""
    W = W or sp["W"]
    PE = sp.get("PE", 0.55) if PE is None else PE
    PM, DW = 0.5, sp.get("DW", 1.9)
    toks = [t.split(":") for t in sp["ground"]]
    fixed = sum(DW if t[0] == "door" else (float(t[2]) if len(t) > 2 else 0.0) for t in toks)
    free_n = sum(1 for t in toks if t[0] == "shop" and len(t) <= 2)
    free = W - 2 * PE - PM * (len(toks) - 1) - fixed
    sw = free / max(1, free_n)
    out, u = [], PE
    for t in toks:
        w = DW if t[0] == "door" else (float(t[2]) if len(t) > 2 else sw)
        out.append((t[0], t[1] if len(t) > 1 else "", u, u + w))
        u += w + PM
    return out


def rust_gaps(segs, W, v0, v1, edge=0.0):
    """Rusticated courses on the piers between the openings."""
    items, cur = [], edge
    for (_k, _n, a, c) in segs:
        if a - cur > 0.2:
            items.append(dict(k="rust", u0=cur, u1=a - 0.0, v0=v0, v1=v1, mat="base"))
        cur = c
    if W - edge - cur > 0.2:
        items.append(dict(k="rust", u0=cur, u1=W - edge, v0=v0, v1=v1, mat="base"))
    return items


def side_windows(sp, span, zlist, fh, ground=(1.3, 2.7)):
    """Plain windows of the back and side faces (global facade metres): [(u0, u1, v0, v1)]. zlist: floor levels with a window row,
    fh: their storey height, ground: (v0, v1) of the small ground-floor row or None."""
    nb = max(2, int(round(span / sp.get("side_pitch", 3.8))))
    bw = span / nb
    ww = sp.get("side_w", 0.52)
    out = []
    for k in range(nb):
        cu = (k + 0.5) * bw
        if ground is not None:
            out.append((cu - ww, cu + ww, ground[0], ground[1]))
        for z0 in zlist:
            out.append((cu - ww, cu + ww, z0 + 0.55, z0 + fh - 0.65))
    return out


# ----------------------------------------------------------------------------- Taksim: pre-1950 stone apartment
def plan_tkstone(sp):
    W, F, N, GH, FH = sp["W"], sp["F"], sp["N"], sp["GH"], sp["FH"]
    zs, ze = floors(sp)
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    items = []
    segs = ground_layout(sp)
    st = SHOP_TOP_TK
    for (kind, name, a, c) in segs:
        if kind == "shop":
            items.append(dict(k="shop", u0=a, u1=c, v0=0.5, v1=st, name=name, deep=3.4))
            items.append(dict(k="fascia", u0=a - 0.1, u1=c + 0.1, v0=st + 0.12, v1=GH - 0.3, anchor=True))
        else:
            items.append(dict(k="door", u0=a, u1=c, v0=0.0, v1=2.9, recess=0.3))
    items += rust_gaps(segs, W, 0.18, GH - 0.34)
    items.append(dict(k="band", u0=-0.05, u1=W + 0.05, v0=GH - 0.34, v1=GH + 0.1, proud=0.3, mat="trim"))
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["rows"][min(fl - 1, len(sp["rows"]) - 1)]
        cont = [k for k in range(N) if row[k % len(row)] == "F"]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            ch = row[k % len(row)]
            if ch in ("f", "F"):
                items.append(dict(k="win", u0=cu - 0.62, u1=cu + 0.62, v0=z0 + 0.08, v1=z0 + FH - 0.38, style="french", head="seg" if fl % 2 else "pedi",
                                  shut=True, p=0.45))
                if ch == "f":
                    items.append(dict(k="iron", u0=cu - 0.9, u1=cu + 0.9, v=z0, proj=0.95, kind="cast", flowers=(1 <= fl <= 4 and (k + fl) % 2 == 0)))
            elif ch == "b":
                items.append(dict(k="bay", uc=cu, w=min(2.3, bw - 0.7), proj=0.85, v=z0 + 0.1, h=FH - 0.3))
            else:
                items.append(dict(k="win", u0=cu - 0.58, u1=cu + 0.58, v0=z0 + 0.5, v1=z0 + FH - 0.5, style="sash",
                                  head="pedi" if ch == "p" else "none", shut=True, p=0.4))
                if ch == "j":
                    items.append(dict(k="iron", u0=cu - 0.7, u1=cu + 0.7, v=z0 + 0.5 - 0.02, proj=0.22, kind="juliet"))
                elif 2 <= fl <= 4 and (k + fl) % 2 == 1:      # window guard with a flower box on about half the sash bays of floors 2-4
                    items.append(dict(k="iron", u0=cu - 0.7, u1=cu + 0.7, v=z0 + 0.5 - 0.06, proj=0.4, kind="winbox", flowers=True))
        if cont:
            a = PIER + cont[0] * bw + 0.2
            c = PIER + (cont[-1] + 1) * bw - 0.2
            items.append(dict(k="iron", u0=a, u1=c, v=z0, proj=1.05, kind="cast", flowers=(1 <= fl <= 4)))
    for fl in range(2, F):                                   # floor cornice: 0.27 m slab, 0.32 m drip bead under it, small cap
        items.append(dict(k="band", u0=-0.03, u1=W + 0.03, v0=zs[fl] - 0.16, v1=zs[fl] + 0.06, proud=0.27, mat="trim"))
        items.append(dict(k="band", u0=-0.02, u1=W + 0.02, v0=zs[fl] - 0.23, v1=zs[fl] - 0.16, proud=0.32, mat="trim"))
    for k in range(1, N):                                    # pilasters between the bays, with a capital under the cornice
        u = PIER + k * bw
        items.append(dict(k="panel", u0=u - 0.17, u1=u + 0.17, v0=GH + 0.1, v1=ze - 0.5, proud=0.17, mat="trim"))
    items += cornice(W, ze, 0.9)
    items += quoins(W, zs, ze, F, 0.6)
    return dict(items=items, ze=ze, zs=zs)


def cornice(W, ze, big=1.0):
    return [dict(k="band", u0=-0.06, u1=W + 0.06, v0=ze - 0.45, v1=ze - 0.2, proud=0.18, mat="trim"),
            dict(k="dentil", u0=0.3, u1=W - 0.3, v0=ze - 0.45, v1=ze - 0.2, pitch=0.62, w=0.18, proud=0.36, mat="trim"),
            dict(k="band", u0=-0.1, u1=W + 0.1, v0=ze - 0.2, v1=ze - 0.02, proud=0.38 * big, mat="trim"),
            dict(k="band", u0=-0.14, u1=W + 0.14, v0=ze - 0.02, v1=ze + 0.18, proud=0.52 * big, mat="trim"),
            dict(k="balust", u0=0.0, u1=W, v0=ze + 0.18, h=0.8)]


def quoins(W, zs, ze, F, wq0):
    out = []
    for fl in range(1, F):
        z = zs[fl] + 0.05
        top = ze - 0.45 if fl == F - 1 else zs[fl + 1] - 0.05
        k = 0
        while z < top - 0.1:
            h = 0.55 if k % 2 == 0 else 0.4
            wq = wq0 if k % 2 == 0 else wq0 - 0.2
            out.append(dict(k="quoin", u0=0.0, u1=wq, v0=z, v1=min(z + h, top)))
            out.append(dict(k="quoin", u0=W - wq, u1=W, v0=z, v1=min(z + h, top)))
            z += h + 0.04
            k += 1
    return out


# ----------------------------------------------------------------------------- Taksim: travertine slab
def plan_tkslab(sp):
    W, F, GH, FH = sp["W"], sp["F"], sp["GH"], sp["FH"]
    zs, ze = floors(sp)
    items = []
    segs = ground_layout(sp)
    st = 3.6
    for (kind, name, a, c) in segs:
        if kind == "shop":
            items.append(dict(k="shop", u0=a, u1=c, v0=0.25, v1=st, name=name, deep=3.6))
            items.append(dict(k="fascia", u0=a - 0.1, u1=c + 0.1, v0=st + 0.12, v1=GH - 0.35, anchor=True))
        else:
            items.append(dict(k="door", u0=a, u1=c, v0=0.0, v1=3.0, recess=0.5))
    # travertine-clad columns between the shops
    cur = 0.0
    for (_k, _n, a, c) in segs + [("end", "", W, W)]:
        if a - cur > 0.2:
            items.append(dict(k="panel", u0=cur, u1=a, v0=0.0, v1=GH - 0.35, proud=0.14, mat="wall"))
        cur = c
    items.append(dict(k="band", u0=0.0, u1=W, v0=GH - 0.35, v1=GH + 0.05, proud=0.5, mat="trim"))      # deep slab edge over the arcade
    for fl in range(1, F):
        z0 = zs[fl]
        items.append(dict(k="ribbon", u0=0.9, u1=W - 0.9, v0=z0 + 0.85, v1=z0 + 2.45, mull=1.05, p=0.32))
        items.append(dict(k="band", u0=0.0, u1=W, v0=z0 + 2.5, v1=z0 + 2.64, proud=0.62, mat="trim"))   # brise-soleil slab
        items.append(dict(k="band", u0=0.85, u1=W - 0.85, v0=z0 + 0.7, v1=z0 + 0.85, proud=0.14, mat="trim"))   # sill
    nfin = sp.get("fins", 5)
    for k in range(nfin):
        uc = 0.9 + (k + 0.5) * (W - 1.8) / nfin if k else 0.55
        items.append(dict(k="panel", u0=uc - 0.12, u1=uc + 0.12, v0=GH + 0.05, v1=ze, proud=0.42, mat="trim"))
    items.append(dict(k="panel", u0=W - 0.67, u1=W - 0.43, v0=GH + 0.05, v1=ze, proud=0.42, mat="trim"))
    items.append(dict(k="band", u0=-0.05, u1=W + 0.05, v0=ze - 0.25, v1=ze + 0.2, proud=0.45, mat="trim"))
    items.append(dict(k="fascia", u0=W * 0.5 - 3.0, u1=W * 0.5 + 3.0, v0=ze - 1.5, v1=ze - 0.4, anchor=False, mat="M_Frame"))
    return dict(items=items, ze=ze, zs=zs)


# ----------------------------------------------------------------------------- Taksim: hotel (podium + tower)
def plan_tkhotel(sp):
    W, Wt, tx = sp["W"], sp["Wt"], sp["tx"]          # podium width, tower width, tower left edge (u)
    GH, FHp, Fp = sp["GH"], sp["FHp"], sp["Fp"]
    Ft, FHt = sp["Ft"], sp["FHt"]
    ze_p = GH + (Fp - 1) * FHp
    ze = ze_p + Ft * FHt
    items = []
    cx = 0.5 * W
    lw = sp["lobby_w"]
    # podium ground: lit lobby in the middle, one shop at each end
    items.append(dict(k="shop", u0=cx - lw / 2, u1=cx + lw / 2, v0=0.0, v1=4.5, name="lobby", deep=7.0, style="lobby"))
    sw = cx - lw / 2 - 0.6 - 1.0
    items.append(dict(k="shop", u0=1.0, u1=1.0 + sw, v0=0.4, v1=3.7, name=sp["shops"][0], deep=3.8))
    items.append(dict(k="shop", u0=W - 1.0 - sw, u1=W - 1.0, v0=0.4, v1=3.7, name=sp["shops"][1], deep=3.8))
    items.append(dict(k="fascia", u0=1.0 - 0.1, u1=1.0 + sw + 0.1, v0=3.82, v1=4.6, anchor=True))
    items.append(dict(k="fascia", u0=W - 1.0 - sw - 0.1, u1=W - 0.9, v0=3.82, v1=4.6, anchor=True))
    for (a, c) in ((0.0, 1.0), (1.0 + sw, cx - lw / 2), (cx + lw / 2, W - 1.0 - sw), (W - 1.0, W)):
        items.append(dict(k="panel", u0=a, u1=c, v0=0.0, v1=GH - 0.1, proud=0.12, mat="base"))
    items.append(dict(k="canopy", u0=cx - lw / 2 - 1.2, u1=cx + lw / 2 + 1.2, v=5.0, proj=2.6, thick=0.5))
    items.append(dict(k="band", u0=0.0, u1=W, v0=GH - 0.1, v1=GH + 0.3, proud=0.35, mat="trim"))
    for fl in range(1, Fp):
        z0 = GH + (fl - 1) * FHp
        items.append(dict(k="ribbon", u0=1.2, u1=W - 1.2, v0=z0 + 0.8, v1=z0 + FHp - 0.55, mull=1.4, p=0.34))
        items.append(dict(k="band", u0=0.0, u1=W, v0=z0 + FHp - 0.45, v1=z0 + FHp - 0.3, proud=0.4, mat="trim"))
    items.append(dict(k="band", u0=-0.1, u1=W + 0.1, v0=ze_p - 0.2, v1=ze_p + 0.25, proud=0.55, mat="trim"))
    # tower
    nb = sp["Nt"]
    bwt = (Wt - 1.6) / nb
    for fl in range(Ft):
        z0 = ze_p + fl * FHt
        top = fl == Ft - 1
        for k in range(nb):
            cu = tx + 0.8 + (k + 0.5) * bwt
            if top:
                continue
            items.append(dict(k="win", u0=cu - 0.78, u1=cu + 0.78, v0=z0 + 0.62, v1=z0 + FHt - 0.5, style="deco", head="none", shut=False, p=0.4))
        items.append(dict(k="band", u0=tx, u1=tx + Wt, v0=z0 + FHt - 0.28, v1=z0 + FHt - 0.1, proud=0.3, mat="trim"))
    for k in range(nb + 1):
        uc = tx + 0.8 + k * bwt
        items.append(dict(k="panel", u0=uc - 0.2, u1=uc + 0.2, v0=ze_p + 0.25, v1=ze_p + (Ft - 1) * FHt + 0.3, proud=0.38, mat="trim"))
    zt = ze_p + (Ft - 1) * FHt
    items.append(dict(k="panel", u0=tx + 0.6, u1=tx + Wt - 0.6, v0=zt + 0.35, v1=ze - 0.3, proud=0.14, mat="spand"))      # crown storey: dark board
    items.append(dict(k="band", u0=tx - 0.1, u1=tx + Wt + 0.1, v0=ze - 0.1, v1=ze + 0.4, proud=0.6, mat="trim"))
    items.append(dict(k="text", u0=tx + 1.0, u1=tx + Wt - 1.0, v0=zt + 0.75, v1=ze - 0.75, text=sp["sign"], lit=True, board=0.2))
    return dict(items=items, ze=ze, ze_p=ze_p, zs=[0.0])


# ----------------------------------------------------------------------------- Nisantasi: Belle-Epoque apartment
def plan_nsbelle(sp):
    W, F, N, GH, FH = sp["W"], sp["F"], sp["N"], sp["GH"], sp["FH"]
    zs, ze = floors(sp)
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    items = []
    segs = ground_layout(sp)
    bt = sp.get("btop", 3.75)
    for (kind, name, a, c) in segs:
        if kind == "shop":
            items.append(dict(k="shop", u0=a, u1=c, v0=0.45, v1=bt, name=name, deep=4.2, style="boutique"))
            items.append(dict(k="fascia", u0=a - 0.12, u1=c + 0.12, v0=bt + 0.12, v1=GH - 0.35, anchor=True))
        else:
            items.append(dict(k="door", u0=a, u1=c, v0=0.0, v1=3.1, recess=1.1, style="premium"))
    cur = 0.0
    for (_k, _n, a, c) in segs + [("end", "", W, W)]:
        if a - cur > 0.2:
            items.append(dict(k="panel", u0=cur, u1=a, v0=0.0, v1=GH - 0.35, proud=0.12, mat="trim"))
        cur = c
    items.append(dict(k="band", u0=-0.05, u1=W + 0.05, v0=GH - 0.35, v1=GH + 0.1, proud=0.26, mat="trim"))
    for fl in range(1, F):
        z0 = zs[fl]
        row = sp["rows"][min(fl - 1, len(sp["rows"]) - 1)]
        cont = [k for k in range(N) if row[k % len(row)] == "F"]
        for k in range(N):
            cu = PIER + (k + 0.5) * bw
            ch = row[k % len(row)]
            if ch in ("f", "F"):
                items.append(dict(k="win", u0=cu - 0.66, u1=cu + 0.66, v0=z0 + 0.08, v1=z0 + FH - 0.35, style="french", head="pedi" if fl % 2 else "seg",
                                  shut=False, p=0.5))
                if ch == "f":
                    items.append(dict(k="iron", u0=cu - 0.9, u1=cu + 0.9, v=z0, proj=0.85, kind="wrought"))
            elif ch == "b":
                items.append(dict(k="bay", uc=cu, w=min(2.3, bw - 0.7), proj=0.8, v=z0 + 0.1, h=FH - 0.3))
            else:
                items.append(dict(k="win", u0=cu - 0.6, u1=cu + 0.6, v0=z0 + 0.45, v1=z0 + FH - 0.5, style="sash",
                                  head="seg" if ch == "p" else "none", shut=False, p=0.45))
                if ch == "j":
                    items.append(dict(k="iron", u0=cu - 0.72, u1=cu + 0.72, v=z0 + 0.43, proj=0.22, kind="juliet"))
        if cont:
            a = PIER + cont[0] * bw + 0.15
            c = PIER + (cont[-1] + 1) * bw - 0.15
            items.append(dict(k="iron", u0=a, u1=c, v=z0, proj=1.0, kind="wrought"))
    for fl in range(2, F):
        items.append(dict(k="band", u0=-0.03, u1=W + 0.03, v0=zs[fl] - 0.14, v1=zs[fl] + 0.08, proud=0.12, mat="trim"))
    items += [dict(k="band", u0=-0.06, u1=W + 0.06, v0=ze - 0.5, v1=ze - 0.3, proud=0.16, mat="trim"),
              dict(k="dentil", u0=0.25, u1=W - 0.25, v0=ze - 0.3, v1=ze - 0.14, pitch=0.2, w=0.1, proud=0.3, mat="trim"),
              dict(k="band", u0=-0.1, u1=W + 0.1, v0=ze - 0.14, v1=ze + 0.0, proud=0.42, mat="trim"),
              dict(k="band", u0=-0.14, u1=W + 0.14, v0=ze, v1=ze + 0.2, proud=0.56, mat="trim")]
    items += quoins(W, zs, ze, F, 0.5)
    return dict(items=items, ze=ze, zs=zs)


def mansard_dims(sp):
    """Mansard attic of the Belle-Epoque blocks: inset of the steep face, its height, dormer centres (u)."""
    W = sp["W"]
    N = sp["N"]
    PIER = 0.6
    bw = (W - 2 * PIER) / N
    return dict(inset=1.5, h=sp.get("mans_h", 2.7), dormers=[PIER + (k + 0.5) * bw for k in range(N)])


# ----------------------------------------------------------------------------- Nisantasi: Art Deco corner block
def deco_bays(span, GH, FH, F, zs, ze, shops=None, W0=0.0):
    """Windows and piers of an Art Deco face of the given span: groups of three tall windows with spandrels between brick-stone piers."""
    items = []
    nb = max(2, int(round((span - 1.0) / 3.5)))
    bw = (span - 1.0) / nb
    pw = 0.55
    for k in range(nb + 1):
        uc = 0.5 + k * bw
        items.append(dict(k="panel", u0=max(0.0, uc - pw / 2), u1=min(span, uc + pw / 2), v0=GH, v1=ze + (1.1 if k % 2 == 0 else 0.5), proud=0.34, mat="trim"))
    for fl in range(1, F):
        z0 = zs[fl]
        for k in range(nb):
            cu = 0.5 + (k + 0.5) * bw
            for d in (-0.78, 0.0, 0.78):
                items.append(dict(k="win", u0=cu + d - 0.32, u1=cu + d + 0.32, v0=z0 + 0.72, v1=z0 + FH - 0.45, style="deco", head="none", shut=False, p=0.45))
            items.append(dict(k="panel", u0=cu - 1.2, u1=cu + 1.2, v0=z0 + 0.1, v1=z0 + 0.62, proud=0.1, mat="spand"))
        items.append(dict(k="band", u0=0.0, u1=span, v0=z0 - 0.1, v1=z0 + 0.1, proud=0.2, mat="trim"))
    return items


def plan_nsdeco(sp):
    W, c, F, GH, FH = sp["W"], sp["chamfer"], sp["F"], sp["GH"], sp["FH"]
    zs, ze = floors(sp)
    Wf = W - c
    items = []
    segs = ground_layout(sp, Wf, 0.6)
    st = 3.5
    for (kind, name, a, cc) in segs:
        if kind == "shop":
            items.append(dict(k="shop", u0=a, u1=cc, v0=0.3, v1=st, name=name, deep=4.0, style="boutique"))
            items.append(dict(k="fascia", u0=a - 0.1, u1=cc + 0.1, v0=st + 0.1, v1=GH - 0.4, anchor=True))
        else:
            items.append(dict(k="door", u0=a, u1=cc, v0=0.0, v1=3.0, recess=0.9, style="premium"))
    cur = 0.0
    for (_k, _n, a, cc) in segs + [("end", "", Wf, Wf)]:
        if a - cur > 0.2:
            items.append(dict(k="panel", u0=cur, u1=a, v0=0.0, v1=GH - 0.4, proud=0.1, mat="base"))
        cur = cc
    items.append(dict(k="band", u0=0.0, u1=Wf, v0=GH - 0.4, v1=GH + 0.05, proud=0.3, mat="trim"))
    items += deco_bays(Wf, GH, FH, F, zs, ze)
    items.append(dict(k="band", u0=-0.05, u1=Wf + 0.05, v0=ze - 0.3, v1=ze + 0.35, proud=0.4, mat="trim"))
    # chamfer face (own coordinates, u across the 45-degree face)
    cw = c * math.sqrt(2.0)
    ch = []
    ch.append(dict(k="shop", u0=0.4, u1=cw - 0.4, v0=0.3, v1=st, name=sp["corner_shop"], deep=4.0, style="boutique"))
    ch.append(dict(k="fascia", u0=0.3, u1=cw - 0.3, v0=st + 0.1, v1=GH - 0.4, anchor=False))
    ch.append(dict(k="band", u0=0.0, u1=cw, v0=GH - 0.4, v1=GH + 0.05, proud=0.3, mat="trim"))
    for fl in range(1, F):
        z0 = zs[fl]
        ch.append(dict(k="win", u0=cw / 2 - 0.55, u1=cw / 2 + 0.55, v0=z0 + 0.5, v1=z0 + FH - 0.35, style="slot", head="none", shut=False, p=0.5))
        ch.append(dict(k="band", u0=0.0, u1=cw, v0=z0 - 0.1, v1=z0 + 0.1, proud=0.18, mat="trim"))
    for uc in (0.25, cw - 0.25):
        ch.append(dict(k="panel", u0=uc - 0.25, u1=uc + 0.25, v0=GH, v1=ze + 2.6, proud=0.34, mat="trim"))
    ch.append(dict(k="band", u0=-0.05, u1=cw + 0.05, v0=ze - 0.3, v1=ze + 0.35, proud=0.4, mat="trim"))
    # right face
    Dr = sp["D"] - c
    rt = []
    rsegs = [("shop", sp["right_shop"], 0.8, Dr * 0.5 - 0.3), ("door", "", Dr * 0.5 + 0.3, Dr * 0.5 + 0.3 + 1.9)]
    for (kind, name, a, cc) in rsegs:
        if kind == "shop":
            rt.append(dict(k="shop", u0=a, u1=cc, v0=0.3, v1=st, name=name, deep=3.6, style="boutique"))
        else:
            rt.append(dict(k="door", u0=a, u1=cc, v0=0.0, v1=3.0, recess=0.9, style="premium"))
    rt.append(dict(k="band", u0=0.0, u1=Dr, v0=GH - 0.4, v1=GH + 0.05, proud=0.3, mat="trim"))
    rt += deco_bays(Dr, GH, FH, F, zs, ze)
    rt.append(dict(k="band", u0=-0.05, u1=Dr + 0.05, v0=ze - 0.3, v1=ze + 0.35, proud=0.4, mat="trim"))
    return dict(items=items, ze=ze, zs=zs, chamfer_items=ch, right_items=rt, cw=cw, Wf=Wf, Dr=Dr)


# ----------------------------------------------------------------------------- Nisantasi: car showroom
def plan_nsshow(sp):
    W, GH = sp["W"], sp["GH"]
    ze = sp["ZE"]
    items = [dict(k="showroom", u0=0.6, u1=W - 0.6, v0=0.0, v1=GH - 0.5, depth=sp["D"] - 1.5),
             dict(k="panel", u0=0.0, u1=0.6, v0=0.0, v1=ze, proud=0.2, mat="base"),
             dict(k="panel", u0=W - 0.6, u1=W, v0=0.0, v1=ze, proud=0.2, mat="base"),
             dict(k="canopy", u0=0.0, u1=W, v=GH - 0.3, proj=1.5, thick=0.28),
             dict(k="ribbon", u0=0.6, u1=W - 0.6, v0=GH + 0.55, v1=GH + 2.15, mull=1.5, p=0.6),
             dict(k="band", u0=0.0, u1=W, v0=GH + 2.35, v1=ze, proud=0.18, mat="spand"),
             dict(k="band", u0=-0.05, u1=W + 0.05, v0=ze - 0.12, v1=ze + 0.3, proud=0.32, mat="trim"),
             dict(k="text", u0=1.0, u1=W - 1.0, v0=GH + 2.5, v1=ze - 0.4, text=sp["sign"], lit=True, board=0.27)]
    return dict(items=items, ze=ze, zs=[0.0])


# ----------------------------------------------------------------------------- Nisantasi landmark: corner limestone mansion block
def lm_floors(sp):
    zs = [0.0, sp["GH"]]
    for fh in sp["FHs"][:-1]:
        zs.append(zs[-1] + fh)
    return zs, sp["GH"] + sum(sp["FHs"])


def lm_layout(span, toks, PE=0.8, PM=1.0, DW=2.1):
    """Ground floor of a landmark face: [(kind, name, u0, u1)]; shops share the free width, doors are DW wide."""
    toks = [t.split(":") for t in toks]
    nfree = sum(1 for t in toks if t[0] == "shop")
    fixed = DW * sum(1 for t in toks if t[0] == "door")
    sw = (span - 2 * PE - PM * (len(toks) - 1) - fixed) / max(1, nfree)
    out, u = [], PE
    for t in toks:
        w = DW if t[0] == "door" else sw
        out.append((t[0], t[1] if len(t) > 1 else "", u, u + w))
        u += w + PM
    return out


def lm_cornice(W, ze):
    """Heavy bracketed cornice: architrave band, dentils, frieze, projecting corona and a thin cap."""
    return [dict(k="band", u0=-0.06, u1=W + 0.06, v0=ze - 0.62, v1=ze - 0.4, proud=0.2, mat="trim"),
            dict(k="dentil", u0=0.3, u1=W - 0.3, v0=ze - 0.4, v1=ze - 0.22, pitch=0.5, w=0.25, proud=0.34, mat="trim"),
            dict(k="band", u0=-0.1, u1=W + 0.1, v0=ze - 0.22, v1=ze - 0.04, proud=0.46, mat="trim"),
            dict(k="band", u0=-0.16, u1=W + 0.16, v0=ze, v1=ze + 0.24, proud=0.7, mat="trim")]


def lm_face(sp, span, toks, zs, ze, corner=False, ends="lr"):
    """Items of one landmark face (street front, cross-street face or the chamfer): arched ground floor, piano nobile, upper floors."""
    GH, crown, fhs = sp["GH"], sp["crown"], sp["FHs"]
    F = sp["F"]
    items = []
    if corner:
        segs = [("shop", sp["corner_shop"], 0.85, span - 0.85)]
    else:
        segs = lm_layout(span, toks)
    for (kind, name, a, c) in segs:
        if kind == "shop":
            items.append(dict(k="shop", u0=a, u1=c, v0=0.5, v1=crown, name=name, deep=4.8, style="arcade", arch=True))
        else:
            items.append(dict(k="door", u0=a, u1=c, v0=0.0, v1=crown, recess=1.0, style="premium", arch=True))
    items += [dict(i, course=0.62) for i in rust_gaps([(k_, n_, a - 0.18, c + 0.18) for (k_, n_, a, c) in segs], span, 0.0, GH - 0.62, edge=0.0)]
    items.append(dict(k="band", u0=-0.08, u1=span + 0.08, v0=GH - 0.62, v1=GH - 0.4, proud=0.2, mat="trim"))
    items.append(dict(k="band", u0=-0.14, u1=span + 0.14, v0=GH - 0.4, v1=GH + 0.14, proud=0.44, mat="trim"))
    for k in range(len(segs) - 1):                          # flat pilasters in the piers between the bays, above the entablature
        um = 0.5 * (segs[k][3] + segs[k + 1][2])
        items.append(dict(k="panel", u0=um - 0.2, u1=um + 0.2, v0=GH + 0.14, v1=ze - 0.62, proud=0.16, mat="trim"))
    for fl in range(1, F):
        z0 = zs[fl]
        fh = fhs[fl - 1]
        for si, (kind, name, a, c) in enumerate(segs):
            cu = 0.5 * (a + c)
            if corner:
                ww = 0.95
            else:
                ww = 0.85
            if fl == 1:
                items.append(dict(k="win", u0=cu - ww, u1=cu + ww, v0=z0 + 0.1, v1=z0 + fh - 0.5, style="french", head="none", shut=False, p=0.55,
                                  arch=True, r=0.46))
            elif fl in (2, 3):
                items.append(dict(k="win", u0=cu - 0.72, u1=cu + 0.72, v0=z0 + 0.1, v1=z0 + fh - 0.5, style="french",
                                  head=("pedi" if si % 2 else "seg") if fl == 2 else "none", shut=False, p=0.5, r=0.36, lite=fl == 3))
                if fl == 2:
                    items.append(dict(k="iron", u0=cu - 0.82, u1=cu + 0.82, v=z0 + 0.1, proj=0.22, kind="juliet", lite=True))
            elif fl == 4:
                items.append(dict(k="win", u0=cu - 0.72, u1=cu + 0.72, v0=z0 + 0.35, v1=z0 + fh - 0.45, style="sash", head="none", shut=False, p=0.45, r=0.32, lite=True))
            else:
                items.append(dict(k="win", u0=cu - 0.68, u1=cu + 0.68, v0=z0 + 0.4, v1=z0 + fh - 0.42, style="sash", head="none", shut=False, p=0.45, r=0.3, lite=True))
        if fl >= 2:
            items.append(dict(k="band", u0=-0.05, u1=span + 0.05, v0=zs[fl] - 0.16, v1=zs[fl] + 0.08, proud=0.14, mat="trim"))
    items.append(dict(k="iron", u0=0.55 if not corner else 0.3, u1=span - (0.55 if not corner else 0.3), v=zs[1], proj=1.15, kind="wrought", pitch=0.3, cb=1.9))
    items += lm_cornice(span, ze)
    items += lm_quoins(span, zs, ze, F, 0.55, ends)
    return items


def lm_quoins(W, zs, ze, F, wq0, ends="lr"):
    """Corner quoins on the cornice-high corners: long and short stones alternating, in courses of about 0.85 m."""
    out = []
    z, k, top = zs[1] + 0.1, 0, ze - 0.7
    while z < top - 0.3:
        h = 1.1 if k % 2 == 0 else 0.75
        wq = wq0 if k % 2 == 0 else wq0 - 0.2
        if "l" in ends:
            out.append(dict(k="quoin", u0=0.0, u1=wq, v0=z, v1=min(z + h, top)))
        if "r" in ends:
            out.append(dict(k="quoin", u0=W - wq, u1=W, v0=z, v1=min(z + h, top)))
        z += h + 0.05
        k += 1
    return out


def lm_side_windows(sp, span):
    out = []
    zs, ze = lm_floors(sp)
    first = True
    for fl in range(1, sp["F"]):
        out += side_windows(sp, span, [zs[fl]], sp["FHs"][fl - 1], (1.3, 2.7) if first else None)
        first = False
    return out


def plan_nslandmark(sp):
    W, c = sp["W"], sp["chamfer"]
    zs, ze = lm_floors(sp)
    Wf = W - c
    Dr = sp["D"] - c
    cw = c * math.sqrt(2.0)
    return dict(items=lm_face(sp, Wf, sp["ground_front"], zs, ze, ends="l"), ze=ze, zs=zs, Wf=Wf, Dr=Dr, cw=cw,
                chamfer_items=lm_face(sp, cw, None, zs, ze, corner=True), right_items=lm_face(sp, Dr, sp["ground_right"], zs, ze, ends="r"))


PLANS = {"tkstone": plan_tkstone, "tkslab": plan_tkslab, "tkhotel": plan_tkhotel, "nsbelle": plan_nsbelle, "nsdeco": plan_nsdeco, "nsshow": plan_nsshow, "nslandmark": plan_nslandmark}
