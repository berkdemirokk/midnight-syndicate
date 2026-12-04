"""Body kits that give the Ardore Vampa and Rombo their own silhouette on the shared vinish.dev hypercar shell.

Hypercar (Vampa), Mid-Engine Supercar (Rombo) and Track Day Coupe (Shinryu Tenko R) are one body with small changes, so
in the garage the three read as one car in three colours. Like deform_vehicle.py (the Gallatin cars), this script
reshapes the Body vertices with smooth warps (wheels, brakes and axles untouched) and adds kit parts to the Body mesh
using the body's own materials (paint, Carbon, Mesh_Hex), then writes the GLB that is the car's source_file for
prepare_vehicle.py. No material slot is added, so the config's material map, the LOD rules and the paint shader apply
unchanged. Source and result are CC BY 4.0 (vinish.dev), "modified".

Run (Blender, headless; rebuild_vehicles.py does this from the config's "deform" block with "script": "kit_vehicle.py"):
  blender.exe -b --factory-startup --disable-autoexec -P assets_src/pipeline/kit_vehicle.py -- <preset> <source.glb> <out.glb>
Presets:
  vampa  (bosfor_yildirim): shark nose, roof snorkel, the raised engine deck sloped into a fastback with a dorsal
         fin along it, wider rear haunches, long
         tail with a ducktail, bonnet S-duct, carbon splitter with canards. No wing: the fin and snorkel carry the side view.
  rombo  (kestrel_vanta): widebody (flared arches front and rear, carbon side skirts), louvred engine cover, bonnet
         vents, a deeper splitter. Keeps its stock wing.
Space: Blender, Z up, nose -Y. Front axle y -1.30, rear axle y +1.34, roof peak z 1.11 at y 0.2, nose y -2.22, tail y 2.23.
test_car_licensed allows 5 % on each axis of the source bounding box: the kits stay inside it (height <= 1.16 m).
"""
import bmesh
import bpy
import numpy as np
import sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


def sm(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def flare(a, amount, y0, wy, z_lo=0.28, z_hi=0.95):
    """Pushes the outer shell around one axle outwards (a smooth bump in y, outer skin only, between z_lo and z_hi)."""
    k = np.exp(-((a[:, 1] - y0) / wy) ** 2)
    outer = sm((np.abs(a[:, 0]) - 0.70) / 0.12)
    height = sm((a[:, 2] - z_lo) / 0.12) * (1.0 - sm((a[:, 2] - z_hi) / 0.15))
    a[:, 0] += np.sign(a[:, 0]) * amount * k * outer * height


def lower_roof(a, share):
    cabin = sm((a[:, 1] + 1.25) / 0.3) * (1.0 - sm((a[:, 1] - 1.15) / 0.3))
    up = a[:, 2] > 0.80
    a[up, 2] = 0.80 + (a[up, 2] - 0.80) * (1.0 - share * cabin[up])


def vampa(a):
    y, z = a[:, 1].copy(), a[:, 2].copy()
    a[:, 2] -= 0.04 * sm((-y - 1.55) / 0.6) * sm((z - 0.32) / 0.2)  # a lower, sharper nose
    a[:, 1] -= 0.04 * sm((-y - 1.70) / 0.50)  # and longer
    a[:, 1] += 0.05 * sm((y - 1.70) / 0.45)  # a longer tail
    flare(a, 0.045, 1.38, 0.62)  # wide rear haunches over the engine
    lower_roof(a, 0.05)
    # the raised carbon engine deck that carries the Tenko R wing slopes down instead: a long fastback tail under the fin
    k = 0.6 * sm((y - 1.10) / 0.80) * (1.0 - sm((y - 2.05) / 0.10))
    hi = a[:, 2] > 0.90
    a[hi, 2] = 0.90 + (a[hi, 2] - 0.90) * (1.0 - k[hi])
    a[:, 2] += 0.035 * sm((y - 1.98) / 0.16) * sm((z - 0.78) / 0.06)  # ducktail lip on the rear deck
    return a


def rombo(a):
    y, z = a[:, 1].copy(), a[:, 2].copy()
    flare(a, 0.07, -1.30, 0.55, 0.25, 0.80)  # widebody: front and rear arches flared, the doors between stay
    flare(a, 0.08, 1.36, 0.60, 0.25, 0.95)
    a[:, 2] -= 0.025 * sm((-y - 1.70) / 0.5) * sm((z - 0.3) / 0.2)
    lower_roof(a, 0.03)
    return a


PRESETS = {"vampa": vampa, "rombo": rombo}


class Kit:
    """Adds kit parts to the Body bmesh; every part is placed by ray casts against the reshaped shell."""

    def __init__(self, body):
        self.mats = [m.name if m else "" for m in body.data.materials]
        self.bm = bmesh.new()
        self.bm.from_mesh(body.data)
        self.tree = BVHTree.FromBMesh(self.bm)
        self.paint = next(i for i, n in enumerate(self.mats) if n.startswith("Paint_") and n != "Paint_Black")
        self.carbon = self.mats.index("Carbon")
        self.black = self.mats.index("Mesh_Hex")
        self.new_faces = []

    def _ray(self, origin, direction, axis):
        hit = self.tree.ray_cast(Vector(origin), Vector(direction), 6.0)
        return hit[0][axis] if hit[0] is not None else None

    def top(self, x, y):
        return self._ray((x, y, 3.0), (0, 0, -1), 2)

    def front(self, x, z):
        return self._ray((x, -4.0, z), (0, 1, 0), 1)

    def back(self, x, z):
        return self._ray((x, 4.0, z), (0, -1, 0), 1)

    def side(self, sgn, y, z):
        return self._ray((2.5 * sgn, y, z), (-sgn, 0, 0), 0)

    def _faces(self, faces, mat, smooth):
        for f in faces:
            f.material_index = mat
            f.smooth = smooth
        self.new_faces.extend(faces)

    def loft(self, rings, mat, smooth=False):
        """rings: a list of 4-point cross sections; joined in order and capped at both ends."""
        vr = [[self.bm.verts.new(p) for p in ring] for ring in rings]
        faces = [self.bm.faces.new(vr[0][::-1]), self.bm.faces.new(vr[-1])]
        for r0, r1 in zip(vr, vr[1:]):
            for i in range(4):
                faces.append(self.bm.faces.new((r0[i], r0[(i + 1) % 4], r1[(i + 1) % 4], r1[i])))
        self._faces(faces, mat, smooth)

    def plate(self, pts, thick, mat, axis=(0, 0, 1)):
        """A flat plate: polygon pts extruded by thick along axis."""
        n = Vector(axis) * thick
        lo = [self.bm.verts.new(Vector(p)) for p in pts]
        hi = [self.bm.verts.new(Vector(p) + n) for p in pts]
        faces = [self.bm.faces.new(lo[::-1]), self.bm.faces.new(hi)]
        k = len(pts)
        for i in range(k):
            faces.append(self.bm.faces.new((lo[i], lo[(i + 1) % k], hi[(i + 1) % k], hi[i])))
        self._faces(faces, mat, False)

    # ---- parts ----
    def snorkel(self, y0, y1, w0, w1, h):
        """Roof intake: a wedge on the roof, open (black mouth) at the front, fading into the roof at the back."""
        rings = []
        for i in range(9):
            t = i / 8
            y = y0 + (y1 - y0) * t
            w = w0 + (w1 - w0) * t
            zc, ze = self.top(0.0, y), self.top(w * 0.5, y)
            if zc is None or ze is None:
                continue
            top = zc + max(h * (1.0 - t ** 1.6), 0.004)
            rings.append([(-w / 2, y, ze - 0.012), (w / 2, y, ze - 0.012), (w / 2 * 0.86, y, top), (-w / 2 * 0.86, y, top)])
        self.loft(rings, self.paint, smooth=True)
        yf = rings[0][0][1]
        zc = self.top(0.0, yf)
        self.plate([(-w0 * 0.40, yf - 0.002, zc + 0.008), (w0 * 0.40, yf - 0.002, zc + 0.008),
                    (w0 * 0.36, yf - 0.002, zc + h - 0.012), (-w0 * 0.36, yf - 0.002, zc + h - 0.012)], 0.004, self.black, axis=(0, 1, 0))
        self.plate([(-w0 * 0.46, yf - 0.015, zc + h), (w0 * 0.46, yf - 0.015, zc + h), (w0 * 0.43, yf + 0.06, zc + h),
                    (-w0 * 0.43, yf + 0.06, zc + h)], 0.006, self.carbon)  # carbon lip over the mouth

    def fin(self, y0, y1, z_top0, z_top1, thick, mat):
        """Dorsal fin: a thin blade on the centre line; the root follows the shell, the top is a straight raked line."""
        steps = 16
        rings = []
        for i in range(steps + 1):
            t = i / steps
            y = y0 + (y1 - y0) * t
            base = self.top(0.0, y)
            if base is None:
                continue
            top = z_top0 + (z_top1 - z_top0) * t
            if i == 0:
                top = base + 0.004  # the leading edge rises out of the snorkel
            elif i == 1:
                top = base + (top - base) * 0.55
            top = max(top, base + 0.004)
            h = thick * (0.6 if i in (0, steps) else 1.0)
            rings.append([(-h / 2, y, base - 0.015), (h / 2, y, base - 0.015), (h / 2 * 0.7, y, top), (-h / 2 * 0.7, y, top)])
        self.loft(rings, mat)

    def splitter(self, z, reach, depth, half_w, mat):
        """Front splitter: follows the bumper outline in plan, sticks out reach metres, with end plates."""
        edge = []
        for x in np.linspace(-half_w, half_w, 17):
            yf = self.front(x, z + 0.06)
            if yf is None:
                yf = self.front(x * 0.9, z + 0.12)
            edge.append((float(x), (yf if yf is not None else -2.1) - reach))
        outline = [(x, y, z) for x, y in edge] + [(x, y + depth, z) for x, y in reversed(edge)]
        self.plate(outline[::-1], 0.014, mat)
        for x, y in (edge[0], edge[-1]):
            self.plate([(x, y, z), (x, y + depth * 0.8, z), (x, y + depth * 0.7, z + 0.09), (x, y + 0.05, z + 0.07)], 0.012,
                       mat, axis=(1, 0, 0))

    def canards(self, mat):
        for sgn in (-1, 1):
            for z, y, ln in ((0.30, -1.93, 0.16), (0.39, -1.86, 0.12)):
                x = self.side(sgn, y, z)
                if x is None:
                    continue
                x0 = x - sgn * 0.03
                pts = [(x0, y - 0.05, z), (x0 + sgn * ln, y + 0.02, z + 0.035), (x0 + sgn * ln, y + 0.10, z + 0.045), (x0, y + 0.12, z + 0.01)]
                self.plate(pts if sgn > 0 else pts[::-1], 0.008, mat)

    def patch(self, x0, x1, y0, y1, lift, mat, nx=6, ny=3):
        """A thin panel laid on the shell (a duct opening or a vent slat): a grid that follows the surface, lift metres above it."""
        grid = []
        for j in range(ny + 1):
            y = y0 + (y1 - y0) * j / ny
            row = []
            for i in range(nx + 1):
                x = x0 + (x1 - x0) * i / nx
                z = self.top(x, y)
                row.append(self.bm.verts.new((x, y, (z if z is not None else 0.6) + lift)))
            grid.append(row)
        faces = []
        for j in range(ny):
            for i in range(nx):
                faces.append(self.bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])))
        self._faces(faces, mat, True)

    def louvres(self, y0, y1, n, half_w, mat):
        """Raised slats across the engine cover (Rombo) that follow the cover's height."""
        for y in np.linspace(y0, y1, n):
            pts = []
            for x in np.linspace(-half_w, half_w, 9):
                zt = self.top(float(x), float(y))
                pts.append((float(x), zt if zt is not None else 1.0))
            for (xa, za), (xb, zb) in zip(pts, pts[1:]):
                self.loft([[(xa, y, za - 0.01), (xb, y, zb - 0.01), (xb, y, zb + 0.022), (xa, y, za + 0.022)],
                           [(xa, y + 0.035, za - 0.01), (xb, y + 0.035, zb - 0.01), (xb, y + 0.035, zb + 0.006), (xa, y + 0.035, za + 0.006)]], mat)

    def bonnet_vents(self, mat):
        for sgn in (-1, 1):
            for y in np.linspace(-1.62, -1.38, 4):
                self.patch(min(sgn * 0.20, sgn * 0.46), max(sgn * 0.20, sgn * 0.46), y, y + 0.03, 0.004, mat, nx=4, ny=1)

    def skirts(self, mat):
        for sgn in (-1, 1):
            rings = []
            for y in np.linspace(-0.85, 0.85, 7):
                x = self.side(sgn, float(y), 0.24)
                x = x if x is not None else sgn * 0.95
                rings.append([(x + sgn * 0.035, y, 0.13), (x - sgn * 0.01, y, 0.25), (x - sgn * 0.05, y, 0.25), (x - sgn * 0.03, y, 0.13)])
            self.loft(rings, mat)


def add_parts(preset, body):
    kit = Kit(body)
    if preset == "vampa":
        kit.snorkel(-0.18, 0.52, 0.34, 0.24, 0.085)
        kit.fin(0.45, 2.02, 1.15, 1.11, 0.026, kit.paint)
        kit.patch(-0.30, 0.30, -1.86, -1.66, 0.004, kit.black)  # S-duct opening across the front of the bonnet
        kit.splitter(0.105, 0.035, 0.34, 0.86, kit.carbon)
        kit.canards(kit.carbon)
    elif preset == "rombo":
        kit.louvres(1.30, 1.80, 7, 0.40, kit.black)
        kit.bonnet_vents(kit.black)
        kit.splitter(0.10, 0.04, 0.30, 0.90, kit.carbon)
        kit.skirts(kit.carbon)
    bmesh.ops.recalc_face_normals(kit.bm, faces=kit.new_faces)  # the added parts are closed solids: outward normals
    kit.bm.to_mesh(body.data)
    kit.bm.free()
    print("kit %s: %d faces added" % (preset, len(kit.new_faces)))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preset, src, out = argv[0], argv[1], argv[2]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    for o in bpy.data.objects:
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        o.parent = None
    body = bpy.data.objects["Body"]
    me = body.data
    n = len(me.vertices)
    a = np.empty(n * 3, dtype=np.float32)
    me.vertices.foreach_get("co", a)
    a = a.reshape(n, 3).astype(np.float64)
    orig = a.copy()
    a = PRESETS[preset](a)
    me.vertices.foreach_set("co", a.astype(np.float32).reshape(-1))
    me.update()
    add_parts(preset, body)
    me.update()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False)
    print("KIT %s -> %s (body moved %.3f m at most)" % (preset, out, float(np.abs(a - orig).max())))


main()
