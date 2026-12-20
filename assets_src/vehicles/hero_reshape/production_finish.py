"""Production finishing pass after atelier_five, build_windmere and build_vantaro.

From the repo root run python assets_src/vehicles/hero_reshape/production_finish.py.
The input is the existing authored GLBs (953181a0a). No DCC re-export. The marked
files are safe to run twice. Rehash changed rows with pipeline/rehash_vehicle_rows.py.
"""
from pathlib import Path
import struct
import zlib

import numpy as np

from hero_defects import ROOT, Glb, add, drop


CARS = ("noctra_sable", "arden_havoc", "noctra_azure", "kestrel_apex", "kestrel_revenant")
ADDITIONAL = ("kestrel_vanta", "bosfor_yildirim", "kestrel_marten", "kestrel_gtr", "noctra_meridian",
              "noctra_titan", "kestrel_strike")
# Enamel in linear RGB (Kairova crimson, Blackridge scarlet, Ravenholt silver, Aerovane gold).
ENAMEL = {
    "noctra_sable": (.71, .010, .027),
    "arden_havoc": (.69, .013, .010),
    "noctra_azure": (.265, .274, .296),
    "kestrel_apex": (.85, .477, .073),
    "kestrel_revenant": (.85, .477, .073),
    "kestrel_vanta": (.85, .477, .073),
    "bosfor_yildirim": (.85, .477, .073),
    "kestrel_marten": (.033, .342, .710),
    "kestrel_gtr": (.033, .342, .710),
    "noctra_meridian": (.265, .274, .296),
    "noctra_titan": (.033, .342, .710),
    "kestrel_strike": (.85, .477, .073),
}
STAMP = "machined_brakes_v1"
LEVELS = {"noctra_sable": 2, "noctra_azure": 2, "noctra_meridian": 2, "bosfor_yildirim": 3,
          "kestrel_strike": 2, "noctra_titan": 4}


def rotor_texture(path):
    """Generate one shared, mipmapped 256² albedo mask. Four subpixels per axis."""
    n = 256
    y, x = (np.mgrid[:4*n, :4*n] + .5) / (4*n)
    x, y = (x - .5) / .465, (y - .5) / .465
    r = np.hypot(x, y)
    # Brushed steel, the machined lips and the inset hat.
    v = 202 + 9*np.sin(r*405) + 6*np.sin(r*166) + 5*np.sin(r*1133)
    v[r < .51] = 115
    v[(r > .477) & (r < .50)] = 61
    v[(r > .518) & (r < .533)] = 249
    v[(r > .947) & (r < .967)] = 238
    v[r > .967] = 117
    # Twenty spiral groups of three vents. A narrow chamfer catches the light.
    a = np.arctan2(y, x)
    for j, track in enumerate((.617, .755, .892)):
        phase = (a - .055*j + np.pi/20) % (np.pi/10) - np.pi/20
        d = np.hypot(track*np.sin(phase), track*np.cos(phase) - r)
        v[d < .031] = 245
        v[d < .022] = 27
    # The stationary caliper samples the white corner. Interpolation at the
    # rim must not pull white into the outer band at the next mip level.
    v[r > 1.14] = 255
    pixels = np.rint(v.reshape(n, 4, n, 4).mean((1, 3))).astype(np.uint8)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    rows = b"".join(b"\0" + row.tobytes() for row in pixels)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", n, n, 8, 0, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b"")
    if not path.exists() or path.read_bytes() != png:
        path.write_bytes(png)


def separate_vantaro_rotor(g, corner, attrs, faces):
    # build_vantaro.wheel ends its rim with the 42-segment, five-band rotor.
    # Keep the original triangles, but rim resprays must never colour the disc.
    rim = g.prim("wheel_" + corner, "M_Rim")
    wheel, idx = g.read(rim)
    count = 42 * 5 * 2
    used, local = np.unique(idx[-count:].ravel(), return_inverse=True)
    assert len(idx) == 2028 and not np.intersect1d(idx[:-count], used).size
    assert np.isclose(np.unique(wheel["COLOR_0"][used, 0]) / 65535, [.10, .12, .19, .23, .53], atol=.0001).all()
    faces = np.vstack((faces, local.reshape(-1, 3) + len(attrs["POSITION"])))
    for key in attrs:
        attrs[key] = np.vstack((attrs[key], wheel[key][used]))
    g.write(rim, wheel, idx[:-count])
    return attrs, faces


def finish_brake(g, car, corner):
    prim = g.prim("brake_" + corner, "M_BrakeDisc")
    attrs, faces = g.read(prim)
    if car == "kestrel_revenant":
        attrs, faces = separate_vantaro_rotor(g, corner, attrs, faces)
    points = attrs["POSITION"]
    colours = attrs["COLOR_0"]
    linear = colours[:, :3] / 65535.
    # The original amber, crimson and lime calipers also have dark pads. The
    # pad metal is warm, while every rotor is neutral or blue-grey.
    enamel = np.ptp(linear, axis=1) > .07
    caliper = enamel | (linear[:, 0] > 1.01*linear[:, 2])
    # One surface, two motions. No triangle may straddle the moving boundary.
    assert caliper.any() and (~caliper).any()
    assert not np.ptp(caliper[faces].astype(int), axis=1).any()
    radial = points[:, 1:]
    radius = np.linalg.norm(radial[~caliper], axis=1).max()
    assert .145 < radius < .29, (car, corner, radius)
    uv = np.zeros((len(points), 2), dtype=np.float32)
    uv[~caliper] = .5 + .465 * radial[~caliper] / radius
    uv[:, 0] = np.where((~caliper) & corner.endswith("R"), 1.0 - uv[:, 0], uv[:, 0])
    uv_id = len(g.g["accessors"])
    g.g["accessors"].append({"bufferView": g.blob(uv.tobytes(), 34962), "componentType": 5126,
                             "count": len(uv), "type": "VEC2"})
    prim["attributes"]["TEXCOORD_0"] = uv_id
    attrs["TEXCOORD_0"] = uv
    # Separate the steel sweep from the enamel while retaining baked depth on the edges.
    face = np.abs(attrs["NORMAL"][:, 0])
    steel = .09 + .118*face + .027*np.clip(linear[:, 0] / .35, 0, 1)
    linear[~caliper] = steel[~caliper, None] * np.array([.93, .96, 1.])
    if not enamel.any():
        enamel = caliper
    linear[enamel] = np.array(ENAMEL[car]) * (.50 + .25*face[enamel, None])
    colours[:, :3] = np.rint(linear * 65535)
    if car == "kestrel_revenant":
        g.write(prim, attrs, faces)
    else:
        # Several Windmere corners share the same index buffer.
        g.put(prim["attributes"]["COLOR_0"], colours)


def shade_barrel(g, corner):
    # Preserve each spoke's AO, narrow the bright area to the machined face
    # and leave the inner barrel in shadow. Positions and normals do not move.
    rim = g.prim("wheel_" + corner, "M_Rim")
    attrs, _ = g.read(rim)
    p, normal = attrs["POSITION"], attrs["NORMAL"]
    paint = attrs["COLOR_0"]
    axis = p[:, 0] * (1 if corner.endswith("L") else -1)
    depth = (axis.max() - axis) / np.ptp(axis)
    radius = np.linalg.norm(p[:, 1:], axis=1)
    rr = radius / radius.max()
    light = np.clip(1. - 1.45*depth, .26, 1.) * (.47 + .53*np.abs(normal[:, 0]))
    light[(rr > .855) & (depth > .085)] *= .31
    light[rr < .105] *= .32
    light[(rr > .945) & (depth < .04)] = 1.
    paint[:, :3] = np.rint(paint[:, :3] * light[:, None])
    g.put(rim["attributes"]["COLOR_0"], paint)


def inset_lining(g):
    # The decimated cabin crosses the outer door skin by up to a centimetre.
    # Pull its door trims inboard. Lower the lining under the bonnet instead:
    # pulling the wheel wells sideways pushes them up through the creases.
    prim = g.prim("interior", "M_Interior")
    attrs, _ = g.read(prim)
    p = attrs["POSITION"]
    side = np.clip((np.abs(p[:, 0]) - .60) / .22, 0., 1.)
    ends = np.clip((np.abs(p[:, 2]) - .76) / .34, 0., 1.)
    p[:, 0] -= np.sign(p[:, 0]) * side * (.028 - .025*ends)
    p[:, 1] -= np.clip((p[:, 1] - .48) / .20, 0., 1.) * .024 * ends
    g.put(prim["attributes"]["POSITION"], p)


def seat_grille_lights(g, lod):
    # atelier_five.fascia lifts both edges of this light guide 14 mm off the
    # nose. Seat them 1 mm inside the paint, leaving a 6 mm convex lens.
    prim = g.prim("lights_front", "M_LightFront")
    attrs, tri = g.read(prim)
    p = attrs["POSITION"]
    selected = (np.abs(p[:, 0]) < .50) & (p[:, 2] > 2.10)
    assert selected[tri].all(1).sum() == (56 if lod == 0 else 40)
    assert not np.ptp(selected[tri].astype(int), axis=1).any()
    middle = attrs["COLOR_0"][:, 0] == 65535
    p[selected, 2] -= np.where(middle[selected], .019, .015)
    g.put(prim["attributes"]["POSITION"], p)


def halcyon_grille(g, lod):
    # The black intake has a centre bar at .465 m. Follow the two banks of the
    # convex opening and keep both banks inside the original chrome surround.
    corners = [(.330, 2.264, .396), (.366, 2.268, .414), (.400, 2.270, .428),
               (.434, 2.270, .440), (.496, 2.268, .437), (.530, 2.263, .402),
               (.563, 2.256, .372)]
    quads, tones = [], []
    for y, z, half in corners:
        x = np.linspace(-half, half, 8 if lod else 13)
        depth = z - .310*x*x - .180*x**4
        bands = [np.stack([x, np.full_like(x, y+dy), depth+dz], axis=1)
                 for dy, dz in ((-.008, .001), (-.001, .013), (.006, .007), (.010, -.005))]
        for lower, upper, colour in zip(bands, bands[1:], (.012, .040, .024)):
            for segment in range(len(x)-1):
                quads.append((lower[segment], lower[segment+1], upper[segment+1], upper[segment]))
                tones.append(colour)
    prim = g.prim("trim", "M_Trim")
    add(g, prim, quads)
    idx = prim["attributes"]["COLOR_0"]
    vc = g.get(idx)
    vc[-len(quads)*4:, :3] = np.rint(np.repeat(tones, 4)[:, None]*65535)
    g.put(idx, vc)


def shade_detail(g, prim, quads, tones):
    """Keep the new facets in the existing draw and preserve the baked shading elsewhere."""
    add(g, prim, quads)
    idx = prim["attributes"]["COLOR_0"]
    colours = g.get(idx)
    colours[-len(quads)*4:, :3] = np.rint(np.repeat(tones, 4)[:, None]*65535)
    g.put(idx, colours)


def stahl_wheel(g, corner):
    # A graphite inset along each of the five spokes, inside the bright
    # machined shoulders. Positions follow the three bends of the spoke.
    prim = g.prim("wheel_" + corner, "M_Rim")
    side = 1 if corner.endswith("L") else -1
    quads = []
    for angle in np.arange(5) * (2*np.pi/5):
        c, s = np.cos(angle), np.sin(angle)
        edge = []
        for x, r, width in ((.101, .136, .002), (.1108, .184, .011),
                            (.118, .252, .011), (.119, .262, .005)):
            edge.append([(side*x, r*c - t*s, r*s + t*c) for t in (-width, width)])
        for near, far in zip(edge, edge[1:]):
            quads.append([near[0], far[0], far[1], near[1]][::side])
    shade_detail(g, prim, quads, [.043]*len(quads))


def stahl_arch_clearance(g, lod):
    # A strip of the original undertray ran through all four rims. Recess
    # only its outboard edge behind the tyre. Split the long triangles at
    # the front and rear of each opening before moving their shared edge.
    prim = g.prim("trim" if lod else "underbody", "M_Trim")
    attrs, faces = g.read(prim)
    p = attrs["POSITION"]
    tri = p[faces]
    low = tri[:, :, 1].max(1) < .37
    outside = np.abs(tri[:, :, 0]).max(1) > .65
    cut = low & outside & (np.abs(tri[:, :, 2]).max(1) > 1.07)
    vertices = np.column_stack([attrs[k] for k in ("POSITION", "NORMAL", "COLOR_0")]).astype(float)
    parts = []
    for face in vertices[faces[cut]]:
        polys = [face]
        for z in (-1.92, -1.075, 1.075, 1.92):
            split = []
            for polygon in polys:
                if not polygon[:, 2].min() < z < polygon[:, 2].max():
                    split.append(polygon)
                    continue
                sides = [[], []]
                for a, b in zip(polygon, np.roll(polygon, -1, axis=0)):
                    if a[2] <= z:
                        sides[0].append(a)
                    if a[2] >= z:
                        sides[1].append(a)
                    if (a[2]-z)*(b[2]-z) < 0:
                        point = a + (b-a)*((z-a[2])/(b[2]-a[2]))
                        for pts in sides:
                            pts.append(point)
                split.extend(np.array(pts) for pts in sides)
            polys = split
        for polygon in polys:
            if 1.075 < abs(polygon[:, 2].mean()) < 1.92:
                polygon[:, 0] = np.clip(polygon[:, 0], -.64, .64)
            parts.extend(polygon[[0, i-1, i]] for i in range(2, len(polygon)))
    parts = np.array(parts)
    u, v = parts[:, 1, :3]-parts[:, 0, :3], parts[:, 2, :3]-parts[:, 0, :3]
    new = parts[np.linalg.norm(np.cross(u, v), axis=1) > 1.e-8].reshape(-1, 10)
    new[:, 3:6] /= np.maximum(np.linalg.norm(new[:, 3:6], axis=1, keepdims=True), 1.e-8)
    for k, cols in (("POSITION", slice(0, 3)), ("NORMAL", slice(3, 6)), ("COLOR_0", slice(6, 10))):
        attrs[k] = np.vstack([attrs[k], new[:, cols].astype(attrs[k].dtype)])
    g.write(prim, attrs, np.vstack([faces[~cut], len(p)+np.arange(len(new)).reshape(-1, 3)]))


def stahl_step(g):
    # Recessed sill with a stepped running board. A pale triangular fan on
    # the original sill picked up the studio strip under both doors.
    for node in ("underbody", "trim"):
        prim = g.prim(node, "M_Trim")
        a, _ = g.read(prim)
        x, y, z = a["POSITION"].T
        mask = (np.abs(x) > .85) & (y < .43) & (np.abs(z) < 1.07)
        colours = a["COLOR_0"]
        colours[mask, :3] = np.rint(.105*colours[mask, :3])
        g.put(prim["attributes"]["COLOR_0"], colours)
    quads, tones = [], []
    for side in (-1, 1):
        sections = []
        for z, x in [(-1.04, .955), (-.965, .995), (-.85, 1.0), (.85, 1.0), (.965, .995), (1.04, .955)]:
            sections.append([(side*r, y, z) for r, y in
                             ((.90, .349), (x-.006, .349), (x, .342), (x, .317),
                              (x-.007, .309), (.89, .309))])
        for a, b in zip(sections, sections[1:]):
            for i, value in enumerate((.006, .035, .005, .013, .003)):
                quads.append([a[i], b[i], b[i+1], a[i+1]][::side])
                tones.append(value)
    shade_detail(g, g.prim("trim", "M_Trim"), quads, tones)


def furore_seams(g):
    # Project narrow panel gaps onto the actual bonnet and door skins.
    # Work in YZ on the door and XZ on the bonnet. Select the outermost hit
    # so no part of a strip cuts through the cabin or an arch liner.
    attrs, faces = g.read(g.prim("body", "M_Paint"))
    tri = attrs["POSITION"][faces].astype(float)
    quads = []

    def seam(axis, controls):
        points = []
        for a, b in zip(controls, controls[1:]):
            count = int(np.ceil(np.linalg.norm(np.subtract(a, b))/.019))
            points.extend(np.linspace(a, b, count, endpoint=False))
        points = np.array(points + [controls[-1]])
        tangents = np.gradient(points, axis=0)
        offsets = tangents[:, ::-1] * [-1., 1.]
        offsets *= .00235 / np.linalg.norm(offsets, axis=1, keepdims=True)
        coords = [1-axis, 2]
        source = tri[tri[:, :, axis].max(1) > (.79 if axis == 0 else .49)]
        base, b, c = source.transpose(1, 0, 2)
        u, v = b - base, c - base
        det = u[:, coords[0]] * v[:, 2] - u[:, 2] * v[:, coords[0]]
        det[np.abs(det) < 1.e-11] = np.nan
        edges = []
        for uv in (points-offsets, points+offsets):
            out = np.empty((len(uv), 3))
            out[:, coords] = uv
            for i, p in enumerate(uv):
                x, z = (p-base[:, coords]).T
                s = (x*v[:, 2] - z*v[:, coords[0]]) / det
                t = (z*u[:, coords[0]] - x*u[:, 2]) / det
                hit = (s >= 0) & (t >= 0) & (s+t <= 1)
                h = base[:, axis] + s*u[:, axis] + t*v[:, axis]
                out[i, axis] = h[hit].max() if hit.any() else np.nan
            ok = np.flatnonzero(out[:, axis] > (.79 if axis == 0 else .49))
            assert len(ok) >= len(out)*.85
            out[:, axis] = np.interp(np.arange(len(out)), ok, out[ok, axis]) + .002
            edges.append(out)
        l, r = edges
        for i in range(len(l)-1):
            q = np.array([l[i], l[i+1], r[i+1], r[i]])[::1-2*axis]
            quads.extend([q, q[::-1] * (-1., 1., 1.)])

    seam(0, [(.852, .608), (.835, .625), (.754, .678), (.615, .701), (.577, .694),
             (.466, .603), (.350, .494), (.28, .441), (.269, .426), (.276, .155),
             (.274, -.11), (.265, -.267), (.294, -.289)])
    seam(0, [(.60, -.573), (.676, -.614), (.715, -.626), (.795, -.604), (.884, -.563)])
    seam(1, [(.757, .784), (.784, .969), (.780, 1.178), (.765, 1.38),
             (.749, 1.574), (.744, 1.681)])
    shade_detail(g, g.prim("trim", "M_Trim"), quads, [.004]*len(quads))


def furore_diffuser(g):
    # The floor ended 31 cm ahead of the two tailpipes. Close the open view
    # through the car, between the four existing carbon strakes and the tyres.
    # The back wall sits 43 mm inside the pipe bores. The lip follows the
    # rounded bumper and stays above the original underbody at 140 mm.
    section = [(-.63, -1.865, .167), (-.53, -1.965, .164), (-.40, -2.024, .166),
               (-.21, -2.024, .166), (.21, -2.024, .166), (.40, -2.024, .166),
               (.53, -1.965, .164), (.63, -1.865, .167)]
    quads, tones = [], []
    for (x, z, y), (u, w, v) in zip(section, section[1:]):
        quads.extend([
            [(x, y, -1.826), (x, .366, -1.826), (u, .366, -1.826), (u, v, -1.826)],
            [(x, y, z), (u, v, w), (u, v, -1.826), (x, y, -1.826)][::-1],
            [(x, y-.014, z+.008), (x, y, z), (u, v, w), (u, v-.014, w+.008)],
        ])
        tones.extend([.003, .008, .025])
    shade_detail(g, g.prim("trim", "M_Trim"), quads, tones)


def fill_plate_holder(g, car):
    # Reuse the plate surface on the empty front mounts. On the nose the
    # lettering reads towards +X and the holder follows the sloping bumper.
    y, z, height, slope = ((.2545, 2.287, .096, .265) if car == "noctra_meridian"
                           else (.4195, 2.235, .106, .038))
    prim = g.prim("plate_rear", "M_Plate")
    attrs, faces = g.read(prim)
    assert len(attrs["POSITION"]) == 4 and len(faces) == 2
    front = {key: values.copy() for key, values in attrs.items()}
    u, v = front["TEXCOORD_0"].T
    dy = (.5 - v) * height
    front["POSITION"][:] = np.stack([.508*(u-.5), y+dy, z+slope*dy], axis=1)
    front["NORMAL"][:] = np.array([0., -slope, 1.]) / np.hypot(1., slope)
    g.write(prim, {k: np.vstack((attrs[k], front[k])) for k in attrs}, np.vstack((faces, faces+4)))


def refine_hood(g):
    # A broad bonnet highlight exposes shading noise on the decimated panels.
    # Neighbouring normals only contribute inside an 18° cone, so the panel
    # seams, intake walls and fender breaks retain their sharp edges.
    prim = g.prim("body", "M_Paint")
    at, _ = g.read(prim)
    p, normal = at["POSITION"], at["NORMAL"]
    mask = (p[:, 1] > .60) & (np.abs(p[:, 0]) < .69) & (p[:, 2] > .74) & (normal[:, 1] > .70)
    hood, n = p[mask], normal[mask]
    fade = np.clip((hood[:, 2]-.74)/.22, 0., 1.) * np.clip((.69-np.abs(hood[:, 0]))/.11, 0., 1.)
    for start in range(0, len(hood), 64):
        batch = slice(start, start+64)
        d = hood[batch, None] - hood
        weight = np.exp(-np.sum(d*d, axis=2)/(.060**2))
        weight *= (n[batch] @ n.T) > .95
        avg = (weight @ n) / weight.sum(axis=1, keepdims=True)
        smooth = n[batch] + .84*fade[batch, None]*(avg-n[batch])
        normal[np.flatnonzero(mask)[batch]] = smooth / np.linalg.norm(smooth, axis=1, keepdims=True)
    g.put(prim["attributes"]["NORMAL"], normal)


def finish(g, car, lod):
    extras = g.g["asset"].setdefault("extras", {})
    if extras.get(STAMP):
        return
    assert (extras.get("street_atelier") or car in ADDITIONAL) and lod < LEVELS.get(car, 1)
    if car == "noctra_sable":
        seat_grille_lights(g, lod)
    elif car == "noctra_azure":
        inset_lining(g)
    elif car == "noctra_meridian":
        halcyon_grille(g, lod)
    elif car == "kestrel_strike":
        furore_diffuser(g)
    elif car == "noctra_titan":
        stahl_arch_clearance(g, lod)
    elif car == "bosfor_yildirim":
        # Four isolated wing remnants float below the outer endplates.
        def fragments(t, _):
            return ((np.abs(t[:, :, 0]).min(1) > .90) & (t[:, :, 1].min(1) > .92)
                    & (t[:, :, 1].min(1) < .975) & (t[:, :, 2].max(1) < -1.85))
        removed = drop(g, "trim", "M_Carbon" if lod == 0 else "M_Trim", fragments)
        assert removed == 4
    if lod == 0:
        if car == "kestrel_strike":
            furore_seams(g)
        elif car == "noctra_titan":
            stahl_step(g)
        if car in ("kestrel_marten", "kestrel_gtr", "noctra_meridian"):
            refine_hood(g)
        if car in ("kestrel_gtr", "noctra_meridian"):
            fill_plate_holder(g, car)
        for corner in ("FL", "FR", "RL", "RR"):
            finish_brake(g, car, corner)
            if car in ("arden_havoc", "kestrel_apex", "noctra_azure", "kestrel_vanta",
                       "kestrel_marten", "kestrel_gtr", "noctra_meridian", "noctra_titan", "kestrel_strike"):
                shade_barrel(g, corner)
            if car == "noctra_titan":
                stahl_wheel(g, corner)
    extras[STAMP] = 1
    g.save()


if __name__ == "__main__":
    rotor_texture(Path(ROOT) / "shared" / "car_rotor.png")
    for model in CARS + ADDITIONAL:
        for detail in range(LEVELS.get(model, 1)):
            finish(Glb(Path(ROOT) / model / f"{model}_lod{detail}.glb"), model, detail)
