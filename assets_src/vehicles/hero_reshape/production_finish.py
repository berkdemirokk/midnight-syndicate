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
ADDITIONAL = ("kestrel_vanta", "bosfor_yildirim", "kestrel_marten", "kestrel_gtr", "noctra_meridian")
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
}
STAMP = "machined_brakes_v1"
LEVELS = {"noctra_sable": 2, "noctra_azure": 2, "noctra_meridian": 2, "bosfor_yildirim": 3}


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
    elif car == "bosfor_yildirim":
        # Four isolated wing remnants float below the outer endplates.
        def fragments(t, _):
            return ((np.abs(t[:, :, 0]).min(1) > .90) & (t[:, :, 1].min(1) > .92)
                    & (t[:, :, 1].min(1) < .975) & (t[:, :, 2].max(1) < -1.85))
        removed = drop(g, "trim", "M_Carbon" if lod == 0 else "M_Trim", fragments)
        assert removed == 4
    if lod == 0:
        if car in ("kestrel_marten", "kestrel_gtr", "noctra_meridian"):
            refine_hood(g)
        if car in ("kestrel_gtr", "noctra_meridian"):
            fill_plate_holder(g, car)
        for corner in ("FL", "FR", "RL", "RR"):
            finish_brake(g, car, corner)
            if car in ("arden_havoc", "kestrel_apex", "noctra_azure", "kestrel_vanta",
                       "kestrel_marten", "kestrel_gtr", "noctra_meridian"):
                shade_barrel(g, corner)
    extras[STAMP] = 1
    g.save()


if __name__ == "__main__":
    rotor_texture(Path(ROOT) / "shared" / "car_rotor.png")
    for model in CARS + ADDITIONAL:
        for detail in range(LEVELS.get(model, 1)):
            finish(Glb(Path(ROOT) / model / f"{model}_lod{detail}.glb"), model, detail)
