"""Finish the five production shells after the existing GLB exporters.
Run on freshly built LODs (baseline 9a0bf939d). Wheels, collision, existing AO and pivots stay intact.
"""
from pathlib import Path
import numpy as np
from hero_defects import ROOT, Glb

CARS = ("noctra_sable", "arden_havoc", "noctra_azure", "kestrel_apex", "kestrel_revenant")


def ramp(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def shell(car, p):
    x, y, z = p.T
    side = np.abs(x)
    roof = ramp(.76, 1.22, y)
    shoulder = ramp(.28, .78, y) * (1 - roof)
    rear = ramp(.45, 1.55, -z)
    bonnet = ramp(.58, 1.43, z)
    arch = np.exp(-((np.abs(z) - 1.37) / .52)**2) * ramp(.56, .94, side)
    if car == "noctra_sable":
        # Pronounced shoulders rising over the two axles, cab carried aft.
        return np.column_stack((x * (1 + .027 * arch * shoulder - .036 * roof),
                                y + .035 * arch * shoulder * rear + .024 * roof,
                                z - .092 * roof * (1 - rear)))
    if car == "arden_havoc":
        # Upright greenhouse and raised centre of the bonnet, horizontal rear deck.
        cowl = np.exp(-(x / .36)**4) * bonnet * ramp(.65, .86, y)
        return np.column_stack((x * (1 + .025 * roof), y + .085 * roof + .055 * cowl
                                + .042 * rear * shoulder, z + .072 * roof))
    if car == "noctra_azure":
        # Retain the sculpted Windmere panels. Taller arc, longer bonnet and softer screen rake.
        crown = ramp(.76, 1.10, y) * np.exp(-((z + .24) / 1.38)**4)
        return np.column_stack((x, y + .049 * crown, z - .145 * crown + .057 * ramp(1.82, 2.36, z)))
    if car == "kestrel_apex":
        # Cab-forward wedge, rising buttresses, narrow glasshouse.
        return np.column_stack((x * (1 - .092 * roof + .034 * rear * shoulder),
                                y - .052 * roof + .078 * rear * ramp(.36, .95, y)
                                - .041 * bonnet * shoulder, z + .124 * roof))
    # Central spine and high rear wings separated by two valleys.
    spine = np.exp(-(x / .19)**2) - .7 * np.exp(-((side - .43) / .18)**2)
    canopy = ramp(.74, 1.13, y) * (1 - rear)
    channel = np.exp(-((side - .48) / .155)**2) * bonnet * ramp(.35, .77, y)
    # Roll the shoulders into the tail and tuck the lower valance above the diffuser.
    tail = ramp(1.73, 2.12, -z)
    # Keep the roll convex down to the lip so the reflection never doubles back.
    valance = tail * (np.maximum(.52 - y, 0) / .37)**1.5 * ramp(.48, .83, side)
    crown = tail * ramp(.27, .95, side) * ramp(.47, .88, y)
    return np.column_stack((x * (1 + .032 * rear * shoulder - .077 * roof - .055 * valance),
                            y + .035 * rear * ramp(.58, 1.04, y) * (spine + ramp(.58, .97, side))
                            + .082 * valance - .058 * crown
                            + .036 * bonnet * spine * shoulder - .051 * channel - .031 * canopy,
                            z - .064 * rear * roof + .112 * canopy + .085 * crown + .048 * valance))


def reshape(g, car):
    seen = set()
    for node in g.g["nodes"]:
        if "mesh" not in node or node["name"].startswith(("wheel", "brake", "col")):
            continue
        offset = np.array(node.get("translation", [0, 0, 0]))
        for prim in g.g["meshes"][node["mesh"]]["primitives"]:
            a = prim["attributes"]
            if "material" not in prim or a["POSITION"] in seen:
                continue
            seen.add(a["POSITION"])
            p = g.get(a["POSITION"]) + offset
            g.put(a["POSITION"], (shell(car, p) - offset).astype(np.float32))
            if "NORMAL" in a:
                # Inverse transpose of the local deformation, including the window seals.
                jac = np.stack([(shell(car, p + d) - shell(car, p - d)) / .002
                                for d in np.eye(3) * .001], axis=1)
                assert np.linalg.det(jac).min() > .15
                normal = np.linalg.solve(jac, g.get(a["NORMAL"])[..., None])[..., 0]
                normal /= np.maximum(1e-9, np.linalg.norm(normal, axis=1, keepdims=True))
                g.put(a["NORMAL"], normal.astype(np.float32))


def skin(g, sign):
    # Project the bezel onto the outer paint triangles along the longitudinal axis.
    attrs, idx = g.read(g.prim("body", "M_Paint"))
    t = attrs["POSITION"][idx].astype(float)
    t = t[(sign * t[:, :, 2]).max(axis=1) > 1.55]
    a, b, c = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    det = b[:, 0] * c[:, 1] - c[:, 0] * b[:, 1]
    det[abs(det) < 1e-10] = np.nan

    def depth(x, y):
        dx, dy = x - a[:, 0], y - a[:, 1]
        u = (dx * c[:, 1] - dy * c[:, 0]) / det
        v = (dy * b[:, 0] - dx * b[:, 1]) / det
        hit = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1.000001)
        return np.max(sign * (a[hit, 2] + u[hit] * b[hit, 2] + v[hit] * c[hit, 2]), initial=0)
    return depth


def fascia(g, car, lod, sign):
    depth = skin(g, sign)
    trim = g.prim("trim", "M_Trim")
    led = g.prim("lights_rear", "M_LightRear") if sign < 0 else g.prim("lights_front", "M_LightFront")
    panels = []
    def sweep(start, end, rows, light=False):
        # Cross section of a recessed blade. Each station carries x, lower y and upper y.
        steps = (7, 5, 3)[lod] if car != "kestrel_apex" else (5, 4, 3)[lod]
        stations = np.linspace(start, end, steps + 1)
        grid = []
        for index, (x, low, high) in enumerate(stations):
            if index in (0, steps) and x > 0:
                # Close the blade into the surrounding paint at its ends.
                inset = min(.025, (high - low) * .19)
                low += inset
                high -= inset
            line = []
            for f, lift, tone in rows:
                y = low + (high - low) * f
                d = depth(x, y)
                if d < 1.58:
                    if lod < 2:
                        raise ValueError((car, lod, sign, x, y))
                    return  # A decimated edge may no longer cover the whole insert.
                line.append((x, y, (d + lift) * sign, tone))
            grid.append(line)
        for i in range(steps):
            for j in range(len(rows) - 1):
                q = np.array([grid[i][j], grid[i+1][j], grid[i+1][j+1], grid[i][j+1]])
                for mirror in (-1, 1):
                    p = q.copy()
                    p[:, 0] *= mirror
                    panels.append((light, p if sign == mirror else p[::-1]))

    vent = [(0, .004, 660), (.065, .022, 4300), (.14, .011, 360),
            (.87, .011, 140), (.95, .019, 1600), (1, .003, 580)]
    lens = [(0, .014, 20000), (.4, .025, 65535), (1, .014, 38000)]
    fin = [(0, .014, 380), (.46, .031, 8100), (1, .014, 1100)]
    if sign < 0:
        if car == "noctra_azure":
            sweep((.31, .39, .556), (.874, .366, .635), vent)
            if lod < 2:
                for h in (.43, .477, .524):
                    sweep((.35, h, h+.014), (.82, h+.019, h+.039), fin)
            sweep((.35, .581, .593), (.85, .65, .678), lens, True)
        elif car == "kestrel_apex":
            sweep((.10, .599, .696), (.83, .491, .745), vent)
            sweep((.12, .635, .66), (.80, .56, .598), lens, True)
            if lod < 2:
                sweep((.37, .594, .616), (.81, .531, .548), lens, True)
        elif car == "arden_havoc":
            sweep((.31, .43, .60), (.866, .478, .61), vent)
            if lod < 2:
                for x in (.45, .58, .71):
                    sweep((x, .49, .58), (x+.033, .49, .58), fin)
        elif car == "noctra_sable":
            sweep((.41, .728, .742), (.76, .722, .752), lens, True)
        else:
            sweep((.585, .48, .52), (.836, .375, .405), lens, True)
    elif car == "kestrel_apex":
        sweep((.05, .339, .44), (.808, .314, .522), vent)
        sweep((.39, .447, .456), (.80, .473, .496), lens, True)
    elif car == "noctra_azure":
        sweep((0, .246, .352), (.378, .218, .281), vent)
    elif car == "arden_havoc":
        sweep((.14, .529, .545), (.50, .529, .542), lens, True)
    elif car == "noctra_sable":
        sweep((.16, .527, .538), (.49, .533, .56), lens, True)
    else:
        sweep((.692, .40, .426), (.833, .292, .325), lens, True)

    for light, prim in [(False, trim), (True, led)]:
        quads = [q for lit, q in panels if light == lit]
        if not quads or not prim:
            continue
        at, tri = g.read(prim)
        q = np.array(quads)
        pos = q[:, :, :3]
        n = np.cross(pos[:, 1]-pos[:, 0], pos[:, 2]-pos[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        assert np.isfinite(n).all() and np.min(n[:, 2] * sign) > 0
        rgba = np.repeat(q[:, :, 3].reshape(-1, 1), 4, axis=1)
        rgba[:, 3] = 65535
        base = len(at["POSITION"])
        extra = {"POSITION": pos.reshape(-1, 3), "NORMAL": np.repeat(n, 4, axis=0), "COLOR_0": rgba}
        for k in at:
            at[k] = np.concatenate([at[k], extra[k].astype(at[k].dtype)])
        f = base + np.arange(len(q))[:, None] * 4
        g.write(prim, at, np.concatenate([tri, f + [0, 1, 2], f + [0, 2, 3]]))
        print(car, lod, sign, "LED" if light else "trim", len(q)*2)


if __name__ == "__main__":
    for car in CARS[:-1]:  # build_vantaro.py owns the forged wheels and optics.
        for lod in range(4):
            g = Glb(Path(ROOT) / car / f"{car}_lod{lod}.glb")
            extras = g.g["asset"].setdefault("extras", {})
            if extras.get("street_atelier"):
                continue
            reshape(g, car)
            if lod <= 2:
                fascia(g, car, lod, -1)
            if lod < 2:
                fascia(g, car, lod, 1)
            extras["street_atelier"] = 1
            g.save()
