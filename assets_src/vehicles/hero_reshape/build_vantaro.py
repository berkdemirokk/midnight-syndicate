"""Blender 5.3, --background --factory-startup --python build_vantaro.py.
Feed the original hero_defects output (9a0bf939d) through atelier_five.
Use Blender for the forged wheels, retaining the original tyre, brake, AO and GLB slots.
"""
from pathlib import Path
import sys
import math
import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hero_defects import ROOT, Glb, add
from atelier_five import ramp, reshape

CAR = "kestrel_revenant"


def finish_tail(g):
    # Blend normals along connected paint faces only. Keep hard splits and lamp seams.
    prim = g.prim("body", "M_Paint")
    attrs, faces = g.read(prim)
    p, n = attrs["POSITION"], attrs["NORMAL"].copy()
    i, j = faces.ravel(), np.roll(faces, 1, axis=1).ravel()
    i, j = np.r_[i, j], np.r_[j, i]
    keep = (p[i, 2] < -1.15) & ((n[i] * n[j]).sum(axis=1) > .89)
    i, j = i[keep], j[keep]
    weight = ramp(1.15, 1.85, -p[:, 2])[:, None] * .55
    for _ in range(3):
        avg = n.copy()
        np.add.at(avg, i, n[j])
        avg /= np.maximum(1e-8, np.linalg.norm(avg, axis=1, keepdims=True))
        n += weight * (avg - n)
        n /= np.maximum(1e-8, np.linalg.norm(n, axis=1, keepdims=True))
    # Fair the lower bumper across triangulation seams, without blending the diffuser lip.
    x, y, z = p.T
    region = (np.abs(x) > .49) & (z < -1.85) & (y < .55) & (n[:, 2] < -.4)
    for k in np.flatnonzero(region):
        delta = p[region] - p[k]
        weights = np.exp(-np.sum(delta**2, axis=1) / .012) * ramp(.68, .92, n[region] @ n[k])
        mean = weights @ n[region]
        mix = ramp(.14, .23, y[k]) * ramp(.54, .395, y[k]) * ramp(.52, .64, abs(x[k]))
        n[k] += mix * (mean / np.linalg.norm(mean) - n[k])
        n[k] /= np.linalg.norm(n[k])
    assert np.allclose(np.linalg.norm(n, axis=1), 1, atol=.001)
    g.put(prim["attributes"]["NORMAL"], n)


def wheel(g, corner, lod):
    slot = g.prim("wheel_" + corner, "M_Rim")
    old, old_faces = g.read(slot)
    scale = .305 if corner[0] == "R" else .289
    sign = 1 if corner[1] == "L" else -1
    points, faces, shades, smooth = [], [], [], []

    def polar(r, angle, x):
        return (scale * sign * x, scale * r * math.cos(angle), scale * r * math.sin(angle))

    def loft(rows, tones, curved=False):
        count = len(rows[0])
        base = len(points)
        for row in rows:
            points.extend(row)
        for j in range(len(rows)-1):
            for k in range(count):
                a = base + j*count + k
                b = base + j*count + (k+1) % count
                face = (a, a+count, b+count, b)
                faces.append(face if sign > 0 else face[::-1])
                shades.append(tones[j if curved else k])
                smooth.append(curved)

    def lathe(profile, tones, n, offset=(0, 0, 0)):
        loft([[np.add(polar(r, math.tau*i/n, x), offset) for i in range(n)]
              for r, x in profile], tones, True)

    # The open barrel, rolled flange and turned edge follow the tyre bead.
    if lod == 0:
        lathe([(.94,-.59),(.891,.48),(.90,.57),(.94,.615),(.963,.613),(.976,.59),(1,.57)],
              [.15,.25,.78,1,.33,.38], 48)
        lathe([(.001,.31),(.10,.31),(.118,.296),(.126,.26),(.218,.26),(.248,.23),(.248,.078)],
              [.28,.95,.19,.56,.7,.28], 28)
        for k in range(5):
            lathe([(.001,.28),(.027,.28),(.037,.26)], [.92,.18], 6, polar(.174, math.tau*k/5, 0))
    else:
        lathe([(.916,-.50),(.90,.54),(.94,.61),(1,.57)], [.16,.72,.55], 24)
        lathe([(.001,.29),(.24,.27),(.24,.10)], [.55,.28], 12)

    # Paired tapered spars twist into a Y. Separate machined faces and shadowed webs.
    for i in range(6):
        for branch in (-1, 1):
            rows = []
            stations = [( .215,.24,.10,.11),(.39,.263,.074,.143),(.64,.348,.054,.213),
                        (.81,.46,.045,.278),(.921,.545,.055,.33)]
            for r, x, w, fork in (stations if not lod else stations[::2]):
                angle = math.tau*i/6 + branch*fork*.83 + (r-.2)*.13
                edge = [(-1,-.113),(-1,-.026),(-.66,0),(.64,0),(1,-.026),(1,-.113)]
                if lod:
                    edge = [(-1,-.11),(-1,0),(1,0),(1,-.11)]
                rows.append([polar(r, angle + a*w*.71/r, x+b) for a,b in edge])
            loft(rows, [.10,.92,.48,1,.15,.08] if not lod else [.2,.79,.2,.13])

    # Brake rotor behind the spokes. Its recessed hat and outer band rotate with the wheel.
    if not lod:
        lathe([(.21,.078),(.30,.078),(.35,-.09),(.67,-.09),(.70,-.10),(.70,-.15)],
              [.19,.10,.23,.53,.12], 42)
    else:
        lathe([(.20,-.09),(.70,-.09)], [.23], 18)

    # The source brake node is the stationary caliper, previously hidden behind the rotor.
    caliper = g.prim("brake_" + corner, "M_BrakeDisc")
    attrs, indices = g.read(caliper)
    xyz = attrs["POSITION"].copy()
    xyz[:, 0] += sign * (scale * .11 - (xyz[:, 0] * sign).max())
    xyz[:, 1:] *= .86
    normal = attrs["NORMAL"].copy()
    normal[:, 1:] /= .86
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    attrs.update(POSITION=xyz, NORMAL=normal)
    attrs["COLOR_0"] = np.full_like(attrs["COLOR_0"], [56000, 2300, 720, 65535])
    assert np.linalg.norm(xyz[:, 1:], axis=1).max() < scale * .89
    g.write(caliper, attrs, indices)

    mesh = bpy.data.meshes.new("Forged_" + corner)
    mesh.from_pydata(points, [], faces)
    assert not mesh.validate(), "invalid rim topology"
    for poly, value in zip(mesh.polygons, smooth):
        poly.use_smooth = value
    mesh.update()
    mesh.calc_loop_triangles()
    normals = np.array([v.vector[:] for v in mesh.corner_normals], np.float32)
    pos = np.array([points[l.vertex_index] for l in mesh.loops], np.float32)
    color = np.array([[round(65535*s)]*3+[65535] for s in shades for _ in range(4)], np.uint16)
    tris = np.array([t.loops[:] for t in mesh.loop_triangles])
    assert len(tris) <= (2100 if not lod else 550)
    assert np.isfinite(normals).all() and np.linalg.norm(normals, axis=1).min() > .99
    # Share identical corners only. Keep sharp edges and AO discontinuities.
    corners = np.column_stack((pos, normals, color))
    _, keep, inverse = np.unique(corners, axis=0, return_index=True, return_inverse=True)
    indexed = inverse.reshape(-1)[tris]
    assert np.array_equal(corners[keep][indexed], corners[tris])
    g.write(slot, {"POSITION":pos[keep], "NORMAL":normals[keep], "COLOR_0":color[keep]}, indexed)
    print(corner, lod, len(old_faces), "->", len(tris))
    bpy.data.meshes.remove(mesh)


def optics(g, lod):
    # Bent light guides seated on the lens, with a narrow lower return at the inner corner.
    for node, mat, stations in [
        ("lights_front","M_LightFront",[(.451,.515,2.36),(.52,.537,2.326),(.61,.573,2.263),(.70,.611,2.185),(.788,.643,2.102)]),
        ("lights_rear","M_LightRear",[(.509,.77,-2.19),(.61,.799,-2.151),(.71,.837,-2.108),(.80,.87,-2.073),(.90,.911,-2.016)])]:
        prim = g.prim(node, mat)
        if prim is None:
            continue
        quads = []
        for side in (-1, 1):
            for i, (a,b) in enumerate(zip(stations, stations[1:])):
                def edge(p, step, lower):
                    x,y,z = p
                    return (x*side,y - (.019 - step*.003) * lower,z)
                q = [edge(a,i,1),edge(b,i+1,1),edge(b,i+1,0),edge(a,i,0)]
                quads.append(q if side * a[2] > 0 else q[::-1])
        add(g, prim, quads)


for lod in range(4):
    path = Path(ROOT) / CAR / f"{CAR}_lod{lod}.glb"
    g = Glb(path)
    extras = g.g["asset"].setdefault("extras", {})
    if extras.get("vantaro_forged"):
        continue
    assert not extras.get("street_atelier"), "start with the pre-atelier GLBs"
    reshape(g, CAR)
    finish_tail(g)
    if lod <= 2:
        optics(g, lod)
    if lod < 2:
        for corner in ("FL", "FR", "RL", "RR"):
            wheel(g, corner, lod)
    extras.update(street_atelier=1, vantaro_forged=1)
    g.save()
