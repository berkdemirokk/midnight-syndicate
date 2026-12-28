/**
 * Aerovane Lumessa: rounded grand tourer. Original design.
 * Measured from the project's own design sheet (five views). S/F/R turn sheet pixels into metres. The sheet's side view is drawn
 * about 14 % too tall (its wheels are ovals), so height uses the scale that makes the wheels round: 4.45 m long, 1.35 m high.
 *
 * The body is lofted from lengthwise guide curves with few knots, not from hand-written sections, so highlights run without ripples.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_lumessa';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, union, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { dressed, type Detail } from './detail';

export const S = (x: number, y: number): P2 => [(x - 336) * 0.00786, (459 - y) * 0.00687];
export const F = (x: number, y: number): P2 => [(168 - x) * 0.0068, (458.5 - y) * 0.00683];
export const R = (x: number, y: number): P2 => [(1085.5 - x) * 0.0068, (458.5 - y) * 0.0068];
const DIM = FLEET.lumessa.dim, GAP = 0.036, ARCH = DIM.wheelR + GAP, AY = DIM.wheelR + 0.008;

const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
/** Natural cubic spline through the knots: curvature changes evenly between them. */
const guide = (k: P2[]): ((x: number) => number) => {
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

// Plan shape: both ends are superellipses, which keeps the corners full and round.
const round = (z: number, p: number): number => 1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, Math.abs(z) / 1.005), p)), 1 / 2.2);
const sweep = (s: number, z: number, y: number): number => {
  const nose = 0.55 * round(z, 3.5) * (1 - smooth(0.05, 1.15, s)), tail = -0.27 * round(z, 4.4) * smooth(3.55, 4.38, s);
  // Nose leans back above and below the grille; the tail stands out at the lip and the bumper and rolls under at the valance.
  const lean = (0.03 * smooth(0.4, 0.16, y)) * (1 - smooth(0.05, 0.5, s));
  const roll = (0.022 * smooth(0.88, 0.98, y) - 0.012 * smooth(0.62, 0.8, y) - 0.045 * smooth(0.46, 0.25, y) - 0.19 * smooth(0.28, 0.1, y)) * smooth(4.1, 4.4, s);
  return nose + tail + lean + roll;
};

const floor = guide([[0, 0.125], [0.6, 0.118], [2.2, 0.115], [3.6, 0.118], [4.45, 0.15]]);
const crestY = guide([[0, 0.42], [0.12, 0.545], [0.2, 0.67], [0.32, 0.79], [0.58, 0.935], [0.93, 1.008], [1.35, 0.957], [1.75, 0.925], [2.3, 0.945], [2.9, 1.012], [3.5, 1.108], [3.8, 1.112], [4.1, 1.062], [4.3, 1.008], [4.45, 0.955]]);
const crestZ = guide([[0, 0.78], [0.9, 0.78], [1.7, 0.815], [2.4, 0.805], [3.0, 0.775], [3.7, 0.745], [4.45, 0.74]]);
const wide = guide([[0, 0.985], [0.93, 0.988], [1.7, 0.962], [2.4, 0.958], [3.1, 0.98], [3.75, 0.998], [4.45, 0.98]]);
const baseZ = guide([[0, 0.52], [1.0, 0.525], [1.45, 0.61], [1.9, 0.685], [2.5, 0.708], [3.0, 0.672], [3.5, 0.565], [4.0, 0.485], [4.45, 0.47]]);
const baseY = guide([[0, 0.52], [0.2, 0.632], [0.5, 0.735], [0.85, 0.806], [1.25, 0.87], [1.7, 0.928], [2.3, 0.972], [2.9, 1.036], [3.4, 1.098], [3.75, 1.1], [4.1, 1.05], [4.3, 1.038], [4.45, 1.0]]);
const roofY = guide([[0, 0.5], [0.06, 0.56], [0.22, 0.65], [0.5, 0.742], [0.85, 0.815], [1.15, 0.868], [1.32, 0.945], [1.55, 1.09], [1.85, 1.232], [2.15, 1.32], [2.5, 1.355], [2.85, 1.34], [3.25, 1.274], [3.65, 1.175], [3.95, 1.085], [4.14, 1.043], [4.32, 1.06], [4.45, 1.02]]);

/** Section, floor centre round the sill and the flank, over the fender crest, up the glass to the roof centre. */
const section = (s: number): [number, number][] => {
  const at = (z: number): number => s + sweep(s, z, 0.6), W = wide(s), fl = floor(s), cz = crestZ(s), cy = crestY(at(cz)), bz = baseZ(s), by = baseY(at(bz)), H = roofY(s), up = (f: number): number => fl + (cy - fl) * f;
  const cab = smooth(1.2, 1.9, s) * (1 - smooth(3.3, 4.0, s)), glass = (z: number, f: number, flat: number): [number, number] => [bz * mix(flat, z, cab), mix(by, H, f)]; // flat: even spacing where the section is bonnet or deck
  const valley: [number, number] = [mix(mix(cz, bz, 0.52), bz + 0.045, cab), 0];
  valley[1] = mix(by + (cy - by) * 0.56, by - 0.012, cab);
  return [[0, fl], [0.46, fl], [0.78, fl], [W - 0.085, fl + 0.022], [W - 0.022, up(0.215)], [W, up(0.45)], [W - 0.008 - 0.02 * cab, up(0.735)], [mix(W, cz, 0.3), up(0.9)], [cz, cy],
    valley, [bz, by], glass(0.955, 0.17, 0.84), glass(0.845, 0.47, 0.68), glass(0.7, 0.75, 0.51), glass(0.51, 0.93, 0.34), glass(0.26, 0.992, 0.17), [0, H]];
};
const plan = [0.025, 0.08, 0.16, 0.28, 0.42, 0.6, 0.78, 0.96, 1.14, 1.3, 1.45, 1.62, 1.82, 2.04, 2.28, 2.54, 2.8, 3.06, 3.3, 3.52, 3.74, 3.94, 4.12, 4.28, 4.43];
const raw = plan.map(section);
/** A B-spline runs inside its control points; push the net out so the surface passes through the measured sections. */
const net = raw.map(r => r.map(p => [...p] as [number, number]));
for (let pass = 0; pass < 3; pass++) {
  const row = (i: number, j: number, k: number): number => {
    const A = net[i], n = A.length; if (j < 0) return k ? A[1][1] : -A[1][0]; if (j >= n) return k ? A[n - 2][1] : -A[n - 2][0]; return A[j][k];
  };
  const sec = (i: number, j: number, k: number): number => (row(i, j - 1, k) + 4 * row(i, j, k) + row(i, j + 1, k)) / 6;
  const err = raw.map((r, i) => r.map((p, j) => [0, 1].map(k => {
    if (i === 0 || i === raw.length - 1) return p[k] - sec(i, j, k);
    return p[k] - (sec(i - 1, j, k) + 4 * sec(i, j, k) + sec(i + 1, j, k)) / 6;
  })));
  net.forEach((r, i) => r.forEach((p, j) => { p[0] += err[i][j][0] * 0.9; p[1] += err[i][j][1] * 0.9; }));
  net.forEach(r => { r[0][0] = 0; r[r.length - 1][0] = 0; });
}
/** End caps: rings that turn from the section outline into an oval, so the closed nose and tail have no folds running to their corners. */
const ring = (r: [number, number][], s: number, k: number, a: number, b: number, cy: number, keep = 0): Station => ({ s, pts: r.map(([z, y], i) => {
  const t = i === 0 ? Math.PI : i === r.length - 1 ? 0 : Math.atan2(z / a, (y - cy) / b); return [mix(a * k * Math.sin(t), z, keep), mix(cy + b * k * Math.cos(t), y, keep)];
}) });
const first = net[0], last = net[net.length - 1];
export const body: BodyDef = {
  sweep, crease: [3], creaseStations: [plan.length + 3],
  stations: [ring(first, -0.018, 0, 0.6, 0.165, 0.345), ring(first, -0.018, 0.5, 0.6, 0.165, 0.345), ring(first, -0.016, 1, 0.6, 0.165, 0.345), ring(first, 0.0, 1.1, 0.64, 0.152, 0.345, 0.45), ...net.map((pts, i) => ({ s: plan[i], pts })),
    ring(last, 4.45, 1, 0.8, 0.38, 0.56, 0.86), ring(last, 4.45, 0.72, 0.8, 0.36, 0.56), ring(last, 4.45, 0.36, 0.8, 0.36, 0.56), ring(last, 4.45, 0, 0.8, 0.36, 0.56)],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const up = (min: number) => (p: V3): number => min - p[1];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const oval = (a: number, b: number, cy: number, n: number, cx = 0): P2[] => Array.from({ length: 72 }, (_, i) => {
  const t = (i / 72) * Math.PI * 2, c = Math.cos(t), d = Math.sin(t); return [cx + a * Math.sign(c) * Math.abs(c) ** (2 / n), cy + b * Math.sign(d) * Math.abs(d) ** (2 / n)] as P2;
});
const grow = (f: Field, d: number): Field => (a, b) => f(a, b) - d;

const archF = circle(DIM.axleF, AY, ARCH), archR = circle(DIM.axleR, AY, ARCH);
/** Rolled arch lip: the last 26 mm of the panel turn in towards the tyre. */
const lip = (f: Field) => (p: V3): V3 => { const t = Math.max(0, 1 - f(p[0], p[1]) / 0.026); return [p[0], p[1], p[2] - 0.014 * t * t]; };

// Door scoop: two creases leave the front of the door, open like a leaf and end in the intake ahead of the rear wheel.
const along = (k: P2[]) => { const p = k.map(([x, y]) => S(x, y)), g = guide(p); return Object.assign(g, { p }); };
const upper = along([[528, 371], [570, 358.5], [620, 344], [660, 335], [700, 327], [735, 322.3], [752, 323.5], [761, 330]]);
const lower = along([[540, 422.5], [575, 420.5], [620, 414.5], [660, 406], [695, 394.5], [722, 378], [742, 356], [755, 341], [761, 330]]);
const run = (g: (x: number) => number, a: number, b: number, n: number): P2[] => Array.from({ length: n + 1 }, (_, i) => { const s = mix(a, b, i / n); return [s, g(s)] as P2; });
const leafPts: P2[] = [...run(upper, S(528, 0)[0], S(760.6, 0)[0], 40), ...run(lower, S(540, 0)[0], S(760.6, 0)[0], 40).reverse()], leaf = polygon(leafPts);
const scoop = (p: V3): number => {
  const a = upper(p[0]), b = lower(Math.max(p[0], S(540, 0)[0])), v = (p[1] - b) / Math.max(0.02, a - b) /* runs on past the edge, so normals on the crease are the scoop's own */, m = 0.46;
  const q = v < m ? 1 - ((m - v) / m) ** 2 : 1 - ((v - m) / (1 - m)) ** 2; return 0.145 * Math.pow(smooth(1.5, 3.45, p[0]), 1.15) * q;
};
const inScoop = (p: V3): V3 => [p[0], p[1], p[2] - scoop(p)];
const throat = polygon(smoothLoop([S(708, 386), S(717, 372), S(729, 354), S(741, 337), S(753, 322), S(768, 318), S(768, 345), S(745, 372), S(728, 384)], 5));

// Tail panel under the lip, sunk between lip and bumper; lamps stand in it.
const panel = polygon(smoothLoop([R(1210, 320), R(1150, 315.5), R(1085, 314.5), R(1021, 315.5), R(961, 320), R(953, 330), R(955, 346), R(968, 357), R(1000, 363), R(1085, 364.5), R(1171, 363), R(1203, 357), R(1216, 346), R(1218, 330)]));
const sunk = (p: V3): number => { const d = Math.min(1, -panel(p[2], p[1]) / 0.05); return 0.03 * (1 - (1 - d) ** 2); };
const inPanel = (d: number) => (p: V3): V3 => [p[0] - sunk(p) - d, p[1], p[2]];

const half: P2[] = [[1.312, 0.2], [1.35, 0.4], [1.425, 0.54], [1.56, 0.628], ...run(s => baseZ(s) - 0.004, 1.8, 3.3, 7), [3.52, 0.545], [3.7, 0.46], [3.85, 0.34], [3.94, 0.185]];
const base = polygon(smoothLoop([[1.3, 0], ...half, [3.97, 0], ...half.map(([a, b]): P2 => [a, -b]).reverse()], 4));
const dlo = smoothLoop([S(549, 322.5), S(572, 308), S(598, 290), S(625, 278.5), S(652, 275), S(678, 276.5), S(704, 282.5), S(722, 289), S(731, 295), S(724, 301), S(698, 306.5), S(660, 312), S(620, 316.5), S(580, 321)]);
const pillar = (sign: number) => (a: number): number => sign * (a - S(692, 0)[0]) + 0.014;
const grille = polygon(oval(0.585, 0.166, 0.342, 2.45));
const square = (cx: number, cy: number, r: number, n: number): Field => polygon(oval(r, r, cy, n, cx));
const lampAt: P2[] = [F(53, 360.5), F(53, 381.5), F(53, 402)];
const lampPod = polygon(smoothLoop([F(53, 347), F(59.5, 350.5), F(61.5, 360), F(61.5, 380), F(61, 400), F(58.5, 413), F(53.5, 419), F(49, 414), F(46, 400), F(45, 380), F(45, 360), F(47, 351)]));
const tailAt: P2[] = [R(976, 340), R(1001, 340)], pipeAt: P2[] = [R(980.5, 414), R(1001.5, 414)];
const rings = (c: P2[], r: number): Field => union(...c.map(([a, b]) => circle(a, b, r)));

export const regions: Region[] = [
  ...([['front', archF], ['rear', archR]] as const).flatMap(([n, f]): Region[] => [
    { name: `arch ${n}`, view: 'side', field: f, where: flank(0.55), material: null, wall: 'trim', detail: 0.03, warp: p => [p[0], p[1], p[2] - 0.085], wallFrom: p => [p[0], p[1], p[2] - 0.014] },
    { name: `arch lip ${n}`, view: 'side', field: grow(f, 0.026), where: box(flank(0.55), up(n === 'rear' ? 0.23 : 0.145)), material: 'paint', warp: lip(f), detail: 0.03 },
  ]),
  // Headlamps: bright square, dark gap, bright square ring, then the black pod takes the rest
  { name: 'lamp core', view: 'front', field: union(...lampAt.map(([a, b]) => square(a, b, 0.0225, 5))), where: front(1), material: 'drl', inset: [0.006, 0, 0], detail: 0.008 },
  { name: 'lamp gap', view: 'front', field: union(...lampAt.map(([a, b]) => square(a, b, 0.031, 4.5))), where: front(1), material: 'gloss', inset: [0.009, 0, 0], detail: 0.008 },
  { name: 'lamp ring', view: 'front', field: union(...lampAt.map(([a, b]) => square(a, b, 0.0425, 4))), where: front(1), material: 'drl', inset: [0.005, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'lamp pod', view: 'front', field: lampPod, where: front(1), material: 'gloss', inset: [0.016, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'grille', view: 'front', field: grille, where: front(0.6), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.02, tile: 2.6 },
  { name: 'grille rim', view: 'front', field: grow(grille, 0.011), where: front(0.6), material: 'gloss', detail: 0.014 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.137, where: front(0.56), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.132, floor(p[0]) + 0.018), material: 'trim', detail: 0.12 },
  // Glasshouse: black from the cowl to the tail deck, glass inside it
  { name: 'windscreen', view: 'front', field: polygon([F(240, 317), F(76, 317), F(84, 303), F(94, 288.5), F(105, 277), F(118, 270.5), F(140, 268), F(168, 267.3), F(240, 268)], 0.006), where: box(rear(1.2), front(2.45), up(0.9)), material: 'glass', detail: 0.016 },
  { name: 'rear glass', view: 'top', field: polygon(smoothLoop([[2.86, -0.3], [2.83, 0], [2.86, 0.3], [2.98, 0.375], [3.25, 0.365], [3.55, 0.31], [3.78, 0.22], [3.89, 0.1], [3.905, 0], [3.89, -0.1], [3.7, -0.3], [3.2, -0.4]])), where: up(1.0), material: 'glass', detail: 0.02 },
  { name: 'door glass', view: 'side', field: intersect(polygon(dlo, -0.012), pillar(1)), where: box(flank(0.38), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(dlo, -0.012), pillar(-1)), where: box(flank(0.38), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.002), where: box(flank(0.38), up(0.88)), material: 'trim', detail: 0.014 },
  { name: 'glasshouse', view: 'top', field: base, where: up(0.85), material: 'gloss', detail: 0.022 },
  // Flank
  { name: 'throat', view: 'side', field: intersect(throat, leaf), where: flank(0.6), material: 'mesh', tile: 2.6, warp: p => [p[0] + 0.06, p[1], p[2] - 0.22], wall: 'trim', wallFrom: p => (Math.abs(leaf(p[0], p[1])) < 0.004 ? p : inScoop(p)), detail: 0.012 },
  { name: 'scoop', view: 'side', field: leaf, where: flank(0.6), material: 'paint', warp: inScoop, detail: 0.02 },
  { name: 'sill', view: 'side', field: polygon([S(505, 439), S(560, 436), S(620, 432.5), S(685, 430.5), S(715, 432), S(745, 439), S(745, 460), S(505, 460)]), where: flank(0.6), material: 'trim', detail: 0.02 },
  // Tail
  { name: 'tail core', view: 'front', field: rings(tailAt, 0.047), where: rear(4), material: 'gloss', warp: inPanel(0.03), detail: 0.009 },
  { name: 'tail ring', view: 'front', field: rings(tailAt, 0.066), where: rear(4), material: 'tail', warp: inPanel(0.012), wall: 'gloss', wallFrom: inPanel(0.03), detail: 0.009 },
  { name: 'tail pod', view: 'front', field: rings(tailAt, 0.083), where: rear(4), material: 'gloss', warp: inPanel(0.026), wall: 'gloss', wallFrom: inPanel(-0.004), detail: 0.01 },
  // Nested contours give the slope at the panel's edge clean mesh lines to follow.
  ...[0.05, 0.022, 0.007, 0].map((d): Region => ({ name: `tail panel ${d}`, view: 'front', field: grow(panel, -d), where: rear(4), material: 'paint', warp: inPanel(0), detail: 0.018 })),
  { name: 'exhaust bay', view: 'front', field: polygon(smoothLoop([R(970, 404), R(990, 401), R(1010, 403), R(1016, 414), R(1010, 426), R(990, 428.5), R(972, 425), R(966, 414)])), where: rear(3.9), material: 'cabin', inset: [-0.12, 0, 0], wall: 'cabin', detail: 0.014 },
  { name: 'valance', view: 'front', field: polygon([R(1300, 392), R(1085, 391.5), R(1010, 392), R(985, 393.5), R(973, 397), R(966, 404), R(962, 415), R(960, 421), R(957, 424), R(930, 424), R(930, 480), R(1300, 480)], 0.004), where: rear(3.95), material: 'trim', inset: [-0.022, 0, 0], wall: 'gloss', detail: 0.022 },
];

const doorWarp = (p: V3): V3 => { const q = leaf(p[0], p[1]) < 0 ? inScoop(p) : p; return [q[0], q[1], q[2] + 0.0015]; };
const side = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true; warp?: (p: V3) => V3 }[] = [
  { view: 'side', pts: [S(546, 328), S(533, 332), S(525, 349), S(523, 366), S(526, 392), S(531, 412), S(537, 422), S(548, 425.5), S(575, 423.3), S(620, 417.3), S(655, 410), S(670, 402), S(682, 391), S(690, 374), S(698, 353), S(706, 335), S(708.5, 325), S(705, 317), S(697, 312)], where: side, warp: doorWarp },
  { view: 'side', pts: [S(856, 340.5), S(872, 334.5), S(883, 330.5)], where: side },
  { view: 'top', pts: [[0.31, 0.755], [0.42, 0.7], [0.6, 0.63], [0.85, 0.585], [1.05, 0.578], [1.22, 0.588]], where: p => p[1] > 0.5 && p[0] < 2 },
];

function extras({ put, plate, tube, blob, proj, mid, q }: Kit): void {
  const hero = q === 'hero';
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.6, proj.find('front', 0, 0.6, p => p[0] > 3.9).p[0] + 0.014 - mid); put('plate', pl, false);
  // Splitter follows the plan shape of the nose
  put('trim', plate([[0.03, 0], [0.042, 0.3], [0.085, 0.55], [0.18, 0.76], [0.3, 0.88], [0.4, 0.93], [0.47, 0.935], [0.5, 0.9], [0.5, 0]], 'top', 0.108, 0.016, 0.004));
  // Wheel housings: only the part above the floor
  for (const s of [DIM.axleF, DIM.axleR]) {
    const a0 = Math.asin((AY - (s === DIM.axleR ? 0.15 : 0.115)) / (ARCH + 0.012)), seg = hero ? 40 : 20, c = new THREE.CylinderGeometry(ARCH + 0.012, ARCH + 0.012, 0.3, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.rotateX(0); c.translate(0.73, AY, s - mid); put('cabin', c);
    const d = new THREE.CircleGeometry(ARCH + 0.012, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.58, AY, s - mid); put('cabin', d);
    const e = new THREE.CircleGeometry(0.3, seg); e.rotateY(Math.PI / 2); e.translate(0.61, AY, s - mid); put('cabin', e); // closes the view through the wheel under the floor
  }
  // Exhausts, diffuser fins
  for (const [z, y] of pipeAt) {
    const ring = (r: number, t: number, x: number): THREE.BufferGeometry => { const g = new THREE.TorusGeometry(r, t, hero ? 12 : 6, hero ? 40 : 18); g.translate(z, y, x - mid); return g; };
    put('chrome', ring(0.061, 0.006, 4.305));
    const p = new THREE.CylinderGeometry(0.059, 0.053, 0.14, hero ? 36 : 16, 1, true); p.rotateX(Math.PI / 2); p.translate(z, y, 4.235 - mid); put('chrome', p);
    const e = new THREE.CircleGeometry(0.055, hero ? 28 : 14); e.translate(z, y, 4.2 - mid); put('cabin', e);
  }
  // Diffuser: a gloss bead frames the middle, fins stand under it
  const bead = [R(1085, 411), R(1045, 411), R(1029, 412), R(1021, 416.5), R(1015, 424), R(1007, 429), R(990, 431), R(975, 430)].map(([a, b]): V3 => { const h = proj.find('front', a, b, p => p[0] > 4); return [h.p[0] - 0.02, b, a]; });
  put('gloss', tube(bead, 0.0045));
  for (const z of [0, 0.255]) put('gloss', plate([[4.0, 0.128], [4.2, 0.13], [4.3, 0.165], [4.36, 0.29], [4.2, 0.27], [4.0, 0.2]], 'side', z - 0.004, 0.008, 0.002), z > 0);
}

function cabin(kit: Kit): void {
  const { put, plate, blob, mid, q } = kit;
  driver(kit, 2.2, 0.93, -0.35);
  put('cabin', plate([[1.45, 0.62], [1.62, 0.86], [1.98, 0.9], [2.1, 0.72], [2.12, 0.5], [3.1, 0.45], [3.28, 0.86], [3.75, 0.93], [3.75, 0.4], [1.45, 0.4]], 'side', -0.62, 1.24, 0), false);
  // Seats: one-piece shells, the back pinched at the shoulders and running up into the headrest, raised bolsters at the sides
  const N = q === 'hero' ? 22 : 10;
  for (const z of [0.36, -0.36]) for (const part of ['back', 'base'] as const) {
    const g = new THREE.SphereGeometry(1, N, N), p = g.getAttribute('position');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), d = p.getZ(i), k = Math.pow(Math.abs(x) ** 3.4 + Math.abs(y) ** 3.4 + Math.abs(d) ** 3.4, -1 / 3.4), a = x * k, b = y * k, c = d * k;
      if (part === 'back') { const w = 0.235 - 0.115 * smooth(0.3, 0.72, b), bol = 0.05 * smooth(0.5, 0.95, Math.abs(a)) * (1 - smooth(0.2, 0.6, b)); p.setXYZ(i, a * w + z, 0.86 + b * 0.375, 2.93 - mid + b * 0.1 + c * 0.07 - bol * (c < 0 ? 1 : 0)); }
      else p.setXYZ(i, a * 0.24 + z, 0.55 + b * 0.09 + 0.045 * smooth(0.55, 0.95, Math.abs(a)) * (b > 0 ? 1 : 0), 2.62 - mid + c * 0.27);
    }
    g.computeVertexNormals(); put('hide', g, false);
  }
  const hero = q === 'hero', sw = new THREE.TorusGeometry(0.175, 0.014, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.35, 0.93, 2.2 - mid); put('hide', sw, false);
  put('cabin', blob([2.18, 0.92, -0.35], [0.03, 0.05, 0.06], 2.4), false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'cup' }, handles: [S(696, 345)], wipers: 2, fuel: [3.7, 0.935, 0.058], repeater: [1.4, 0.7],
  reflector: [0.6, 0.78, 0.45],
};
export const design: CarDesign = { id: 'lumessa', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, wheel: dressed(wheelParts), detail: KIT };
