/**
 * Vexron Funke S: front-engined rear-drive six-cylinder coupe. Original design, drawn in sheets/funke.svg (400 px per metre).
 *
 * Long bonnet, cabin set back, short tail, boxed arches under a hard shoulder line. The nose has one wide low mouth, two slanted
 * trapezoids split by a bar, each lamp is two stacked light bars, the rear side window ends in a step. Sizes in metres.
 * The loft and outline helpers are shared with furore.ts.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_funke';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';

export const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
export const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
/** Natural cubic spline through the knots: curvature changes evenly between them. */
export const guide = (k: P2[]): ((x: number) => number) => {
  const n = k.length, h = k.slice(1).map((p, i) => p[0] - k[i][0]), m = new Array<number>(n).fill(0), c = new Array<number>(n).fill(0), d = new Array<number>(n).fill(0);
  for (let i = 1; i < n - 1; i++) {
    const r = 6 * ((k[i + 1][1] - k[i][1]) / h[i] - (k[i][1] - k[i - 1][1]) / h[i - 1]), q = 2 * (h[i - 1] + h[i]) - h[i - 1] * c[i - 1];
    c[i] = h[i] / q; d[i] = (r - h[i - 1] * d[i - 1]) / q;
  }
  for (let i = n - 2; i > 0; i--) m[i] = d[i] - c[i] * m[i + 1];
  return x => {
    let i = 0; while (i < n - 2 && x > k[i + 1][0]) i++;
    const t = x - k[i][0], s = (k[i + 1][1] - k[i][1]) / h[i] - (h[i] * (2 * m[i] + m[i + 1])) / 6;
    if (t < 0) return k[0][1] + s * t; // straight on beyond the first knot
    return k[i][1] + t * (s + t * (m[i] / 2 + (t * (m[i + 1] - m[i])) / (6 * h[i])));
  };
};

export type G = (x: number) => number;
export interface Guides { floor: G; roof: G; crestY: G; crestZ: G; wide: G; baseZ: G; baseY: G; }
export interface LoftDef {
  g: Guides; plan: number[]; END: number; sweep: (s: number, z: number, y: number) => number;
  cab: G; // 0 where the section is bonnet or deck, 1 where it carries glass
  flare: (s: number, y: number) => number; // extra half-width of the boxed arches
  door?: G; crease?: number[];
  lift?: (s: number, z: number) => number; // raises the upper half, for buttresses either side of a low engine deck
  tail?: [k: number, keep: number][]; // end-cap rings of the tail: size and how much of the section outline they keep
}
/** Loft from lengthwise guide curves: floor, sill, flank, the shoulder crest, the window base and the roof. */
export const loft = (d: LoftDef): BodyDef => {
  const { g, plan, END, sweep } = d;
  const section = (s: number): [number, number][] => {
    const at = (z: number, y: number): number => s + sweep(s, z, y), W = g.wide(at(0.9, 0.5)), fl = g.floor(s), cz = g.crestZ(s), cy = g.crestY(at(cz, 0.7)), bz = g.baseZ(s), by = g.baseY(at(bz, 0.75)), H = g.roof(at(0, 0.8));
    const up = (f: number): number => fl + (cy - fl) * f, cab = d.cab(s), door = d.door?.(s) ?? 0, F = (y: number): number => d.flare(s, y);
    const glass = (z: number, f: number, flat: number): [number, number] => { const x = bz * mix(flat, z, cab); return [x, mix(by, H, f) + (d.lift?.(s, x) ?? 0)]; };
    const valley: [number, number] = [mix(cz, bz, 0.52), mix(by + (cy - by) * 0.34, mix(by, cy, 0.44), cab)];
    const row = (z: number, y: number): [number, number] => [z + F(y), y];
    return [[0, fl], [0.46, fl], [0.76, fl], row(W - 0.075, fl + 0.02), row(W - 0.028 + 0.026 * door, up(0.2)), row(W - 0.02 * door, up(0.45)), row(W, up(0.73)), row(mix(W, cz, 0.35), up(0.92)), [cz + F(cy) * 0.5, cy],
      valley, [bz, by], glass(0.95, 0.17, 0.84), glass(0.86, 0.45, 0.68), glass(0.74, 0.75, 0.51), glass(0.56, 0.925, 0.34), glass(0.29, 0.99, 0.17), [0, H + (d.lift?.(s, 0) ?? 0)]];
  };
  const raw = plan.map(section);
  // A B-spline runs inside its control points; push the net out so the surface passes through the drawn sections.
  const net = raw.map(r => r.map(p => [...p] as [number, number]));
  for (let pass = 0; pass < 3; pass++) {
    const row = (i: number, j: number, k: number): number => {
      const A = net[i], n = A.length; if (j < 0) return k ? A[1][1] : -A[1][0]; if (j >= n) return k ? A[n - 2][1] : -A[n - 2][0]; return A[j][k];
    };
    const sec = (i: number, j: number, k: number): number => (row(i, j - 1, k) + 4 * row(i, j, k) + row(i, j + 1, k)) / 6;
    const err = raw.map((r, i) => r.map((p, j) => [0, 1].map(k => (i === 0 || i === raw.length - 1 ? p[k] - sec(i, j, k) : p[k] - (sec(i - 1, j, k) + 4 * sec(i, j, k) + sec(i + 1, j, k)) / 6))));
    net.forEach((r, i) => r.forEach((p, j) => { p[0] += err[i][j][0] * 0.9; p[1] += err[i][j][1] * 0.9; }));
    net.forEach(r => { r[0][0] = 0; r[r.length - 1][0] = 0; });
  }
  /** End caps: rings that turn from the section outline into an oval, so the closed nose and tail have no folds in their corners. */
  const ring = (r: [number, number][], s: number, k: number, a: number, b: number, cy: number, keep = 0): Station => ({ s, pts: r.map(([z, y], i) => {
    const t = i === 0 ? Math.PI : i === r.length - 1 ? 0 : Math.atan2(z / a, (y - cy) / b); return [mix(a * k * Math.sin(t), z, keep), mix(cy + b * k * Math.cos(t), y, keep)];
  }) });
  const first = net[0], last = net[net.length - 1];
  const nose = (i: number): [number, number] => [first[i][0], first[i][1]];
  const span = (n: [number, number][]) => ({ a: Math.max(...n.map(p => p[0])), lo: n[0][1], hi: n[n.length - 1][1] });
  const F = span(first.map((_, i) => nose(i))), L = span(last as [number, number][]);
  const cyF = (F.lo + F.hi) / 2, bF = (F.hi - F.lo) / 2, cyL = (L.lo + L.hi) / 2, bL = (L.hi - L.lo) / 2;
  return {
    sweep, crease: d.crease,
    stations: [...[0, 0.28, 0.56].map(k => ring(first, plan[0], k, F.a * 0.93, bF * 0.92, cyF)), ring(first, plan[0], 0.82, F.a * 0.97, bF * 0.96, cyF, 0.3), ...net.map((pts, i) => ({ s: plan[i], pts })),
      ...(d.tail ?? [[0.93, 0.45], [0.7, 0], [0.36, 0], [0, 0]]).map(([k, keep], i) => ring(last, END, k, L.a * (i ? 0.94 : 0.96), bL * (i ? 0.94 : 0.96), cyL, keep))],
  };
};

/**
 * A bumper standing proud of the tail below `line(|z|)`: its top edge is a hard crease with a shadow under it. The named regions (plate
 * recess, pipes, diffuser) are cut first and ride on the bumper's face, so their depth is measured from it.
 */
export const bumperStep = (regions: Region[], names: string[], line: (z: number) => number, from: number, push = 0.032, clear: (p: V3) => number = () => 1): Region[] => {
  const face = (p: V3): V3 => [p[0] + push * (1 - 0.7 * smooth(0.78, 0.92, Math.abs(p[2]))) * clear(p), p[1], p[2]];
  const riding = regions.filter(r => names.includes(r.name)).map((r): Region => { const [d, y, z] = r.inset ?? [0, 0, 0]; return { ...r, inset: undefined, warp: p => { const q = face(p); return [q[0] + d, q[1] + y, q[2] + z]; }, wallFrom: face }; });
  return [...regions.filter(r => !names.includes(r.name)), ...riding, { name: 'bumper', view: 'front', field: (a, b) => b - line(Math.abs(a)), where: rear(from), material: 'paint', warp: face, wall: 'paint', detail: 0.032, exact: true }];
};
/**
 * Where a backward step must fade to nothing: on the flank the bumper's step only slides the skin along itself, but at the bumper's front
 * edge and around the rear arch lip that slide opens a sideways-facing sliver and a crack, which read as a white stroke behind the arch.
 */
export const clearOf = (from: number, arches: { s: number; r: number }[], ay: number) => (p: V3): number =>
  smooth(from, from + 0.05, p[0]) * arches.reduce((k, { s, r }) => k * smooth(r + 0.026, r + 0.08, Math.hypot(p[0] - s, p[1] - ay)), 1);
export const front = (max: number) => (p: V3): number => p[0] - max;
export const rear = (min: number) => (p: V3): number => min - p[0];
export const flank = (min: number) => (p: V3): number => min - p[2];
export const up = (min: number) => (p: V3): number => min - p[1];
export const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
export const grow = (f: Field, d: number): Field => (a, b) => f(a, b) - d;
/** Mirrored outline: half given on the z > 0 side, closed across the centre line. */
export const across = (half: P2[], view: 'front' | 'top' = 'front'): P2[] => [...half, ...half.map(([a, b]): P2 => (view === 'front' ? [-a, b] : [a, -b])).reverse()];
export const curve = (pts: P2[]): P2[] => new THREE.CatmullRomCurve3(pts.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'centripetal').getPoints((pts.length - 1) * 5).map((p): P2 => [p.x, p.y]);
export const oval = (c: P2, a: number, b: number, n = 2): P2[] => Array.from({ length: 48 }, (_, i) => {
  const t = (i / 48) * Math.PI * 2, x = a * Math.sign(Math.cos(t)) * Math.abs(Math.cos(t)) ** (2 / n), y = b * Math.sign(Math.sin(t)) * Math.abs(Math.sin(t)) ** (2 / n);
  return [c[0] + x, c[1] + y] as P2;
});
/** Arches: the cut and its rolled lip, which turns the last 26 mm of panel in towards the tyre. */
export const archRegions = (arches: { s: number; r: number }[], ay: number, sill: number[]): Region[] => arches.flatMap(({ s, r }, i): Region[] => {
  const f = circle(s, ay, r);
  return [
    { name: `arch ${i}`, view: 'side', field: f, where: flank(0.55), material: null, wall: 'trim', detail: 0.03, warp: p => [p[0], p[1], p[2] - 0.085], wallFrom: p => [p[0], p[1], p[2] - 0.013] },
    { name: `arch lip ${i}`, view: 'side', field: grow(f, 0.026), where: box(flank(0.55), up(sill[i])), material: 'paint', warp: p => { const t = Math.max(0, 1 - f(p[0], p[1]) / 0.026); return [p[0], p[1], p[2] - 0.013 * t * t]; }, detail: 0.03 },
  ];
});
/** Wheel housings above the floor, and a disc that closes the view through the wheel underneath. */
export const housings = ({ put, mid, q }: Kit, arches: { s: number; r: number }[], ay: number, floorAt: number[]): void => {
  const seg = q === 'hero' ? 40 : 20;
  arches.forEach(({ s, r: ar }, i) => {
    const r = ar + 0.012, a0 = Math.asin((ay - floorAt[i]) / r), c = new THREE.CylinderGeometry(r, r, 0.32, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.73, ay, s - mid); put('cabin', c);
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.57, ay, s - mid); put('cabin', d);
    const e = new THREE.CircleGeometry(0.29, seg); e.rotateY(Math.PI / 2); e.translate(0.6, ay, s - mid); put('cabin', e);
  });
};
/** Seat shell as a rounded box squeezed into a bucket: backrest with side bolsters, then the base. */
export const seats = ({ put, mid, q }: Kit, s: number, z0: number, mat: 'seat' | 'hide', h = 0): void => {
  const N = q === 'hero' ? 22 : 10;
  for (const z of [z0, -z0]) for (const part of ['back', 'base'] as const) {
    const g = new THREE.SphereGeometry(1, N, N), p = g.getAttribute('position');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), d = p.getZ(i), k = Math.pow(Math.abs(x) ** 3.4 + Math.abs(y) ** 3.4 + Math.abs(d) ** 3.4, -1 / 3.4), a = x * k, b = y * k, c = d * k;
      if (part === 'back') { const w = 0.235 - 0.115 * smooth(0.3, 0.72, b), bol = 0.05 * smooth(0.5, 0.95, Math.abs(a)) * (1 - smooth(0.2, 0.6, b)); p.setXYZ(i, a * w + z, h + 0.8 + b * 0.35, s - mid + b * 0.1 + c * 0.07 - bol * (c < 0 ? 1 : 0)); }
      else p.setXYZ(i, a * 0.24 + z, h + 0.5 + b * 0.09 + 0.045 * smooth(0.55, 0.95, Math.abs(a)) * (b > 0 ? 1 : 0), s - 0.31 - mid + c * 0.27);
    }
    g.computeVertexNormals(); put(mat, g, false);
  }
};
/** Door mirror: shell, dark glass face and a short stalk off the door. */
export const mirrorArm = ({ put, blob, tube }: Kit, m: V3, root: V3): void => {
  put('paint', blob([m[0], m[1] + 0.004, m[2]], [0.082, 0.048, 0.105], 2.7)); put('gloss', blob([m[0] + 0.016, m[1] - 0.004, m[2]], [0.076, 0.045, 0.098], 2.8));
  put('gloss', tube([root, [(root[0] + m[0]) / 2 - 0.02, (root[1] + m[1]) / 2 - 0.004, (root[2] + m[2]) / 2], [m[0] - 0.02, m[1] - 0.022, m[2] - 0.06]], 0.017));
};
/** Wipers parked along the foot of the screen; two polylines in (s, z). */
export const wipers = ({ put, tube, proj }: Kit, lines: P2[][]): void => {
  for (const pts of lines) put('trim', tube(pts.map(([s, z]): V3 => { const h = proj.find('top', s, Math.abs(z), p => p[1] > 0.7 && p[0] < 2.6); return [h.p[0], h.p[1] + 0.008, z]; }), 0.008), false);
};
/** Round tail pipe: polished lip, a sleeve running back into the diffuser and a dark bore. */
export const pipe = ({ put, w, mid }: Kit, s: number, y: number, z: number, r: number): void => {
  const seg = 24;
  // A rolled lip with real wall thickness, a polished outside and a sooty bore that runs deep
  const at = <T extends THREE.BufferGeometry>(g: T, back: number): T => { g.translate(z, y, s - back - mid); return g; }, barrel = (a: number, b: number, len: number): THREE.BufferGeometry => new THREE.CylinderGeometry(a, b, len, seg, 1, true).rotateX(Math.PI / 2);
  put('chrome', at(new THREE.TorusGeometry(r - 0.004, 0.011, 8, seg), 0), false); put('chrome', at(barrel(r + 0.007, r, 0.17), 0.085), false);
  put('trim', at(barrel(r - 0.013, r * 0.7, 0.12), 0.06), false); put('line', at(new THREE.CircleGeometry(r * 0.75, seg), 0.115), false);
};

// ---- Funke ----
const DIM = FLEET.funke.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.384 }, { s: DIM.axleR, r: 0.386 }];
const END = 4.49;
const noseLine = guide([[0.1, 0.11], [0.22, 0.042], [0.4, 0.008], [0.58, -0.004], [0.68, 0.024], [0.76, 0.085]]);
const tailLine = guide([[0.12, -0.14], [0.22, -0.03], [0.35, 0.045], [0.52, 0.07], [0.7, 0.045], [0.85, 0.02], [1.02, 0.015], [1.08, 0.04]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.36 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.95), 3.4)), 1 / 2.4)) * (1 - smooth(0.1, 1.1, s));
  const tail = -0.17 * Math.pow(k / 0.95, 3.8) * smooth(3.9, END, s);
  return nose + tail + noseLine(Math.min(y, 0.74)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 1.06)) * smooth(4.0, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.16], [0.5, 0.118], [2.2, 0.116], [3.6, 0.125], [3.95, 0.2], [4.49, 0.345]]),
  roof: guide([[0.02, 0.66], [0.14, 0.715], [0.4, 0.758], [0.8, 0.815], [1.3, 0.882], [1.62, 0.928], [1.95, 1.085], [2.2, 1.232], [2.48, 1.338], [2.75, 1.375], [3.02, 1.362], [3.32, 1.298], [3.6, 1.188], [3.86, 1.05], [4.05, 0.995], [4.3, 0.998], [4.49, 1.04]]),
  crestY: guide([[0.05, 0.64], [0.18, 0.715], [0.42, 0.778], [0.86, 0.845], [1.3, 0.87], [1.8, 0.884], [2.4, 0.9], [3.0, 0.928], [3.7, 1.028], [4.1, 1.025], [4.49, 0.985]]),
  crestZ: guide([[0, 0.72], [0.5, 0.79], [1.0, 0.822], [1.7, 0.815], [2.5, 0.818], [3.2, 0.83], [3.7, 0.838], [4.49, 0.775]]),
  wide: guide([[0, 0.87], [0.4, 0.918], [0.86, 0.935], [1.4, 0.905], [2.2, 0.892], [2.9, 0.906], [3.4, 0.938], [3.72, 0.955], [4.15, 0.93], [4.49, 0.868]]),
  baseZ: guide([[0, 0.45], [0.6, 0.5], [1.2, 0.62], [1.65, 0.735], [2.1, 0.752], [2.6, 0.748], [3.2, 0.705], [3.6, 0.645], [3.95, 0.58], [4.49, 0.54]]),
  baseY: guide([[0.02, 0.655], [0.14, 0.71], [0.4, 0.752], [0.8, 0.808], [1.3, 0.875], [1.65, 0.925], [2.0, 0.945], [2.6, 0.968], [3.2, 0.996], [3.6, 1.018], [3.9, 1.002], [4.2, 0.982], [4.49, 0.99]]),
};
/** Boxed arches: flat along the top of the wheel, then a quick step back into the flank. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.022 : 0.018) * (1 - smooth(0.34, 0.62, Math.abs(s - c))) * (1 - smooth(0.76, 0.9, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, crease: [3, 7, 8], tail: [[0.975, 0.86], [0.86, 0.45], [0.45, 0], [0, 0]],
  plan: [0.02, 0.08, 0.17, 0.3, 0.45, 0.62, 0.8, 0.98, 1.16, 1.34, 1.52, 1.68, 1.86, 2.06, 2.28, 2.52, 2.76, 2.98, 3.18, 3.4, 3.58, 3.76, 3.94, 4.12, 4.27, 4.4, END],
  cab: s => smooth(1.4, 1.95, s) * (1 - smooth(3.45, 4.1, s)),
  door: s => smooth(1.4, 1.95, s) * (1 - smooth(2.7, 3.2, s)),
});

// The shoulder is a narrow hard ledge: the point under the crest is pushed out, along the doors and rear arch.
for (const st of body.stations.slice(4, -4)) st.pts[7][0] += 0.03 * smooth(0.5, 1.3, st.s) * (1 - smooth(3.8, 4.3, st.s));

// Lamps: a slim housing that rises towards the corner, two light bars stacked in it.
const HOUSING: P2[] = [[0.49, 0.588], [0.66, 0.594], [0.84, 0.612], [0.875, 0.705], [0.7, 0.698], [0.49, 0.682]];
const lampBox = polygon(HOUSING, 0.006);
const BARS: Field[] = [stroke([[0.515, 0.66], [0.68, 0.668], [0.85, 0.682]], 0.017), stroke([[0.54, 0.615], [0.68, 0.622], [0.825, 0.638]], 0.015)];
const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Nose: one wide, low mouth well under the lamps. Two slanted trapezoids, split only by a body-colour bar.
const openings = mirrorF(polygon([[0.04, 0.496], [0.545, 0.49], [0.43, 0.326], [0.06, 0.322]], 0.012));
const mouth = polygon(across([[0, 0.517], [0.578, 0.508], [0.445, 0.307], [0, 0.302]]), 0.008);
const bar = polygon(across([[0, 0.496], [0.038, 0.496], [0.058, 0.322], [0, 0.322]]));
const LAMP: P2[] = [[0.335, 0.822], [0.7, 0.826], [0.835, 0.84], [0.845, 0.93], [0.66, 0.944], [0.35, 0.93]];
const clear = clearOf(4.05, ARCH, AY);
function bumper(p: V3): V3 { return [p[0] + (0.034 * (1 - smooth(0.78, 0.92, Math.abs(p[2]))) + 0.01) * clear(p), p[1], p[2]]; }
const sunk = (d: number) => (p: V3): V3 => { const q = bumper(p); return [q[0] - d * clear(p), q[1], q[2]]; };
/** Lip spoiler pulled up out of the boot lid: flush along its front and ends, so no seam can gap. */
const lipUp = (p: V3): V3 => { const t = smooth(4.27, 4.47, p[0]) * (1 - smooth(0.5, 0.7, Math.abs(p[2]))); return [p[0] + 0.025 * t, p[1] + 0.052 * t * t, p[2]]; };
const nostril = mirrorF(polygon([[0.63, 0.44], [0.815, 0.48], [0.795, 0.2], [0.57, 0.198]], 0.01)); // corner intakes
const chin = polygon(across([[0, 0.258], [0.42, 0.258], [0.375, 0.192], [0, 0.19]]), 0.006);
// Side glass: the lower rear corner steps in once before it meets the sill.
const dlo: P2[] = [...curve([[1.735, 0.968], [1.95, 1.104], [2.2, 1.242], [2.5, 1.31], [2.8, 1.318], [3.08, 1.285], [3.26, 1.21], [3.5, 1.095]]), [3.26, 1.08], [3.23, 1.02], ...curve([[3.23, 1.02], [2.9, 0.998], [2.3, 0.978], [1.735, 0.968]]).slice(1, -1)];
const pillar = (sign: number) => (a: number, b: number): number => sign * (a + (b - 0.98) * 0.22 - 2.85) + 0.02;
const windscreen = polygon(smoothLoop(across([[1.64, 0], [1.645, 0.25], [1.68, 0.5], [1.74, 0.63], [1.84, 0.675], [1.95, 0.64], [2.15, 0.595], [2.38, 0.545], [2.44, 0.45], [2.47, 0.25], [2.48, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[3.22, 0], [3.225, 0.26], [3.245, 0.38], [3.34, 0.43], [3.55, 0.43], [3.76, 0.415], [3.88, 0.39], [3.91, 0.26], [3.92, 0]], 'top'), 4));

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.17, 0.2]),
  // Lamps
  ...BARS.map((f, i): Region => ({ name: `bar ${i}`, view: 'front', field: mirrorF(f), where: front(1), material: 'drl', inset: [0.006, 0, 0], detail: 0.012 })),
  { name: 'projector', view: 'front', field: mirrorF(polygon(oval([0.575, 0.637], 0.024, 0.017, 3))), where: front(1), material: 'lens', inset: [0.012, 0, 0], detail: 0.012 },
  { name: 'projector 2', view: 'front', field: mirrorF(polygon(oval([0.775, 0.657], 0.026, 0.018, 3))), where: front(1), material: 'lens', inset: [0.012, 0, 0], detail: 0.012 },
  { name: 'lamp', view: 'front', field: mirrorF(lampBox), where: front(1), material: 'gloss', inset: [0.024, 0, 0], wall: 'gloss', detail: 0.016 },
  // Nose: the bar first, so the openings around it keep it standing forward
  { name: 'nose bar', view: 'front', field: bar, where: front(0.5), material: 'paint', inset: [0.004, 0, 0], wall: 'paint', detail: 0.008 },
  { name: 'openings', view: 'front', field: openings, where: front(0.5), material: 'mesh', inset: [0.09, 0, 0], wall: 'trim', detail: 0.015, tile: 1.6 },
  { name: 'mouth frame', view: 'front', field: mouth, where: front(0.5), material: 'gloss', detail: 0.015 },
  { name: 'corner intake', view: 'front', field: nostril, where: front(0.75), material: 'mesh', inset: [0.08, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin intake', view: 'front', field: chin, where: front(0.6), material: 'mesh', inset: [0.06, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.165, where: front(0.6), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.135, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.22 },
  // Glass
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.8), front(2.7)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.8), front(2.7)), material: 'gloss', detail: 0.016 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.95), rear(2.9)), material: 'glass', detail: 0.016 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.02), where: box(up(0.95), rear(2.9)), material: 'gloss', detail: 0.016 },
  { name: 'door glass', view: 'side', field: intersect(polygon(dlo, -0.014), pillar(1)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(dlo, -0.014), pillar(-1)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.9)), material: 'gloss', detail: 0.012 },
  // Flank
  { name: 'wing vent', view: 'side', field: polygon([[1.335, 0.7], [1.39, 0.715], [1.47, 0.46], [1.43, 0.45]], 0.008), where: flank(0.7), material: 'mesh', inset: [0, 0, -0.04], wall: 'gloss', detail: 0.01, tile: 2 },
  { name: 'sill', view: 'side', field: polygon([[1.3, 0.158], [3.0, 0.172], [3.3, 0.215], [3.36, 0.05], [1.24, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  { name: 'lip spoiler', view: 'top', field: polygon(across([[4.24, 0], [4.24, 0.72], [4.8, 0.72], [4.8, 0]], 'top')), where: box(up(0.98), rear(4.2)), material: 'paint', warp: lipUp, wall: 'paint', detail: 0.02 },
  // Tail. Bumper: a full-width step that stands proud of the body under the lamps, its top edge a hard crease
  // Lamps: a deep bucket, dark red reflector floor, light guides standing in it (drawn in extras)
  { name: 'tail lamp', view: 'front', field: mirrorF(polygon(LAMP, 0.008)), where: rear(4), material: 'seat', inset: [-0.062, 0, 0], wall: 'gloss', detail: 0.012 },
  { name: 'tail bezel', view: 'front', field: grow(mirrorF(polygon(LAMP, 0.008)), 0.016), where: rear(4), material: 'gloss', detail: 0.012 },
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.722], [0.3, 0.722], [0.268, 0.562], [0, 0.562]]), 0.006), where: rear(4), material: 'trim', warp: sunk(0.055), wallFrom: bumper, wall: 'paint', detail: 0.016 },
  { name: 'valance', view: 'front', field: polygon(across([[0, 0.47], [0.56, 0.47], [0.66, 0.445], [0.9, 0.455], [0.9, 0.05], [0, 0.05]]), 0.004), where: rear(3.9), material: 'trim', warp: sunk(0.035), wallFrom: bumper, wall: 'gloss', detail: 0.016 },
  { name: 'bumper', view: 'front', field: (a, b) => b - (0.775 - 0.05 * smooth(0.3, 0.42, Math.abs(a)) + 0.045 * smooth(0.6, 0.85, Math.abs(a))), where: rear(4.05), material: 'paint', warp: bumper, wall: 'paint', detail: 0.016 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.73, 0.96], [1.68, 0.84], [1.65, 0.6], [1.67, 0.34], [1.71, 0.26], [1.8, 0.232], [2.9, 0.232], [3.0, 0.27], [3.06, 0.37], [3.13, 0.62], [3.16, 0.8], [3.14, 0.92], [3.09, 1.0]], where: sideOn },
  { view: 'top', pts: [[0.2, 0], [0.205, 0.3], [0.25, 0.47], [0.34, 0.545], [0.6, 0.605], [1.0, 0.66], [1.4, 0.7], [1.6, 0.715]], where: p => p[1] > 0.6 && p[0] < 2 },
  { view: 'top', pts: [[3.985, 0], [3.985, 0.4], [4.0, 0.51], [4.1, 0.555], [4.3, 0.58], [4.46, 0.58]], where: p => p[1] > 0.85 && p[0] > 3.5, race: true },
  { view: 'front', pts: [[0.312, 0.99], [0.31, 0.82], [0.28, 0.775], [0, 0.772]], where: p => p[0] > 4.2, race: true }, // boot lid across the tail
  { view: 'front', pts: [[0.875, 0.8], [0.8, 0.772], [0.62, 0.755], [0.585, 0.77]], where: p => p[0] > 4.05 && p[2] > 0.4, race: true }, // bumper to wing
  { view: 'front', pts: [[0, 0.49], [0.5, 0.49], [0.8, 0.5]], where: p => p[0] > 4 }, // one half, mirrored
];

function extras(k: Kit): void {
  const { put, plate, blob, tube, proj, mid } = k;
  // Splitter follows the plan shape of the nose
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.87; return [proj.find('front', z, 0.18, p => p[0] < 0.7).p[0] - 0.026, z]; });
  put('trim', plate([...lip, [0.45, 0.92], [0.52, 0.915], [0.53, 0.87], [0.53, 0]], 'top', 0.135, 0.028, 0.003));
  put('gloss', plate([[1.34, 0.85], [1.4, 0.89], [2.3, 0.903], [3.18, 0.925], [3.24, 0.85]], 'top', 0.114, 0.01, 0.003)); // sill blade
  housings(k, ARCH, AY, [0.118, 0.12]);
  mirrorArm(k, [1.9, 1.035, 0.945], [1.82, 0.945, 0.78]);
  wipers(k, [[[1.74, 0.55], [1.69, 0.33], [1.665, 0.06]], [[1.675, -0.02], [1.69, -0.24], [1.73, -0.46]]]);
  const h = proj.find('side', 2.92, 0.83, p => p[2] > 0.7); put('paint', blob([h.p[0], h.p[1], h.p[2] + 0.001], [0.095, 0.015, 0.011], 3));
  // Vane across each corner intake
  put('paint', tube([0.56, 0.65, 0.74, 0.825].map((z, i): V3 => { const y = 0.29 + i * 0.01; return [proj.find('front', z, y, p => p[0] < 0.75).p[0] + 0.012, y, z]; }), 0.0085));
  // Four pipes in two oval surrounds, and a finned diffuser hanging below the valance
  const end = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 4).p[0] + 0.011;
  const face = end(0.45, 0.4) - 0.011; // the body's skin behind the tail panel
  for (const z of [0.39, 0.535]) for (const s of [1, -1]) pipe(k, face + 0.034, 0.385, z * s, 0.056);
  put('gloss', plate([[0.3, 0.335], [0.6, 0.33], [0.63, 0.385], [0.6, 0.44], [0.3, 0.445], [0.28, 0.39]], 'front', face, 0.02, 0.008));
  put('trim', plate([[3.95, 0.21], [4.2, 0.25], [4.42, 0.335], [4.42, 0.365], [3.95, 0.3]], 'side', -0.54, 1.08, 0), false);
  for (const z of [0.09, 0.235]) put('gloss', plate([[4.08, 0.21], [4.4, 0.22], [4.54, 0.262], [4.53, 0.34], [4.3, 0.33]], 'side', z - 0.008, 0.016, 0.004));
  put('gloss', plate([[4.08, 0.21], [4.4, 0.22], [4.54, 0.262], [4.53, 0.34], [4.3, 0.33]], 'side', -0.008, 0.016, 0.004), false);
  // Light guides inside the lamps: two bars and a hooked outer end, each standing on its own depth
  const floor = end(0.6, 0.88) - 0.062;
  const guideBar = (pts: P2[], d: number, r: number): void => put('tail', tube(pts.map(([z, y]): V3 => [end(z, y) - d, y, z]), r));
  guideBar([[0.37, 0.907], [0.56, 0.912], [0.74, 0.916], [0.812, 0.905]], 0.018, 0.0105);
  guideBar([[0.812, 0.905], [0.818, 0.875], [0.8, 0.852]], 0.018, 0.0105);
  guideBar([[0.38, 0.858], [0.55, 0.857], [0.72, 0.86]], 0.034, 0.0095);
  put('chrome', tube([[floor + 0.02, 0.835, 0.37], [floor + 0.025, 0.836, 0.6], [floor + 0.02, 0.842, 0.76]], 0.004));
  for (const z of [0.44, 0.55, 0.66]) put('chrome', plate([[z - 0.02, 0.874], [z + 0.02, 0.874], [z + 0.015, 0.892], [z - 0.015, 0.892]], 'front', floor, 0.008, 0.003));
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.643, end(0, 0.643) - 0.014 - mid); put('plate', pl, false);
  put('chrome', tube([[end(0.13, 0.708) - 0.001, 0.705, -0.14], [end(0, 0.708) - 0.001, 0.708, 0], [end(0.13, 0.708) - 0.001, 0.705, 0.14]], 0.006), false); // plate lamp bar
  // Rear window: heater lines and the third brake light
  const onTop = (s: number, z: number, up = 0.0025): V3 => { const h = proj.find('top', s, Math.abs(z), p => p[1] > 0.95 && p[0] > 2.9); return [h.p[0], h.p[1] + up, z]; };
  for (const s of [3.44, 3.56, 3.68, 3.8]) put('seat', tube([-0.34, -0.17, 0, 0.17, 0.34].map(z => onTop(s, z)), 0.0016), false);
  put('tail', tube([-0.11, 0, 0.11].map(z => onTop(3.2, z, 0.008)), 0.01), false);
}

function cabin(k: Kit): void {
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.72, 0.6], [1.86, 0.9], [2.2, 0.93], [2.32, 0.72], [2.34, 0.45], [3.25, 0.42], [3.4, 0.9], [3.95, 0.98], [3.95, 0.4], [1.72, 0.4]], 'side', -0.66, 1.32, 0), false);
  put('cabin', plate([[2.46, 1.255], [2.75, 1.31], [3.0, 1.3], [3.24, 1.23], [3.24, 1.2], [3.0, 1.268], [2.75, 1.28], [2.48, 1.228]], 'side', -0.4, 0.8, 0), false); // headliner
  seats(k, 2.99, 0.37, 'hide', 0.02);
  const sw = new THREE.TorusGeometry(0.175, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.37, 0.93, 2.37 - mid); put('trim', sw, false);
  put('cabin', blob([2.34, 0.92, -0.37], [0.03, 0.05, 0.06], 2.4), false);
  put('cabin', plate([[3.2, 0.94], [3.22, 0.99], [3.9, 1.0], [3.9, 0.96]], 'side', -0.6, 1.2, 0), false); // parcel shelf
}

export const design: CarDesign = { id: 'funke', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: wheelParts };
