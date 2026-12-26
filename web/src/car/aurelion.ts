/**
 * Aerovane Aurelion: mid-engined hypercar. Original design.
 * Measured from the project's own design sheet (five views). The sheet's side view is squeezed lengthways: its round rims are 0.83 as wide
 * as they are tall, so length and height have their own scale and the wheels come out round. S/F/R convert sheet pixels to metres.
 */
import * as THREE from 'three';
import { toCreasedNormals } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_aurelion';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, stroke, union, type P2 } from './field';
import type { Region, View } from './cutter';

const SX = 0.0081, SY = 0.00675, GROUND = 458;
export const S = (x: number, y: number): P2 => [(x - 332) * SX, (GROUND - y) * SY];
/** Front view: its roof is drawn 6 % taller than in the side view, so heights above the cowl are eased back. */
export const F = (x: number, y: number): P2 => [(171.5 - x) * 0.0069, y > 340 ? (GROUND - y) * SY : 0.7965 + (340 - y) * 0.0055];
export const R = (x: number, y: number): P2 => [(1090.5 - x) * 0.00673, (GROUND - y) * SY];

const DIM = FLEET.aurelion.dim;
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

/** Monotone cubic through [s, z, y] knots: feature lines never overshoot between two measurements. */
type Knot = [s: number, z: number, y: number];
const rail = (k: Knot[]) => {
  const n = k.length, slope = (c: 1 | 2): number[] => {
    const d = k.slice(1).map((p, i) => (p[c] - k[i][c]) / (p[0] - k[i][0]));
    return k.map((_, i) => {
      if (!i) return d[0]; if (i === n - 1) return d[n - 2]; if (d[i - 1] * d[i] <= 0) return 0;
      const a = k[i][0] - k[i - 1][0], b = k[i + 1][0] - k[i][0]; return (3 * (a + b)) / ((2 * b + a) / d[i - 1] + (b + 2 * a) / d[i]);
    });
  };
  const m = [slope(1), slope(2)];
  return (s: number): [number, number] => {
    const x = Math.min(k[n - 1][0], Math.max(k[0][0], s)); let i = 0; while (i < n - 2 && x > k[i + 1][0]) i++;
    const h = k[i + 1][0] - k[i][0], t = (x - k[i][0]) / h, t2 = t * t, t3 = t2 * t;
    const f = (c: 1 | 2): number => (2 * t3 - 3 * t2 + 1) * k[i][c] + (t3 - 2 * t2 + t) * h * m[c - 1][i] + (3 * t2 - 2 * t3) * k[i + 1][c] + (t3 - t2) * h * m[c - 1][i + 1];
    return [f(1), f(2)];
  };
};

/** Feature lines nose to tail, floor centre to roof centre. Knots are at their true distance from the nose. */
const RAILS: Knot[][] = [
  [[0, 0, 0.068], [3.6, 0, 0.068], [4.7, 0, 0.1]],
  [[0, 0.5, 0.068], [3.6, 0.5, 0.068], [4.7, 0.5, 0.1]],
  [[0, 0.82, 0.066], [3.6, 0.82, 0.066], [4.7, 0.78, 0.09]],
  // 3 skirt edge
  [[0.4, 0.93, 0.07], [0.8, 0.955, 0.065], [1.55, 0.955, 0.06], [1.9, 0.955, 0.06], [3.3, 0.965, 0.06], [3.7, 0.965, 0.065], [4.4, 0.95, 0.075], [4.69, 0.9, 0.08]],
  // 4 undercut above the skirt
  [[0.4, 0.93, 0.2], [0.8, 0.965, 0.18], [1.55, 0.91, 0.145], [1.9, 0.865, 0.14], [2.6, 0.845, 0.165], [3.1, 0.86, 0.17], [3.5, 0.95, 0.19], [4.4, 0.955, 0.2], [4.69, 0.92, 0.2]],
  // 5 lower edge of the diagonal blade, then haunch flank
  [[0.4, 0.94, 0.3], [0.8, 0.965, 0.29], [1.12, 0.985, 0.27], [1.55, 0.965, 0.2], [1.75, 0.95, 0.2], [2.1, 0.945, 0.232], [2.5, 0.955, 0.275], [2.8, 0.965, 0.32], [3.1, 0.975, 0.345], [3.6, 0.99, 0.35], [4.2, 0.985, 0.34], [4.5, 0.965, 0.33], [4.69, 0.93, 0.33]],
  // 6 upper edge of the blade, where the door face starts
  [[0.4, 0.94, 0.38], [0.8, 0.965, 0.4], [1.12, 0.985, 0.4], [1.55, 0.955, 0.25], [1.75, 0.93, 0.24], [2.1, 0.895, 0.3], [2.5, 0.87, 0.372], [2.72, 0.862, 0.415], [2.86, 0.9, 0.435], [3.0, 0.965, 0.445], [3.3, 0.985, 0.45], [3.8, 0.995, 0.45], [4.3, 0.985, 0.44], [4.69, 0.935, 0.43]],
  // 7 door face
  [[0.4, 0.93, 0.44], [0.8, 0.96, 0.52], [1.12, 0.985, 0.58], [1.55, 0.955, 0.46], [1.9, 0.92, 0.45], [2.4, 0.888, 0.49], [2.75, 0.868, 0.53], [2.9, 0.872, 0.55], [3.14, 0.965, 0.57], [3.4, 0.988, 0.59], [3.8, 0.998, 0.6], [4.3, 0.985, 0.6], [4.69, 0.935, 0.55]],
  // 8 shoulder crease: fender corner, door crease, haunch corner
  [[0.44, 0.89, 0.485], [0.59, 0.918, 0.585], [0.75, 0.945, 0.665], [0.95, 0.963, 0.735], [1.12, 0.97, 0.768], [1.3, 0.967, 0.75], [1.55, 0.952, 0.685], [1.9, 0.935, 0.642], [2.4, 0.918, 0.7], [2.9, 0.905, 0.76], [3.1, 0.925, 0.785], [3.35, 0.96, 0.808], [3.65, 0.978, 0.822], [3.95, 0.982, 0.83], [4.3, 0.965, 0.815], [4.5, 0.945, 0.785], [4.69, 0.915, 0.75]],
  // 9 fender and haunch crest
  [[0.38, 0.77, 0.497], [0.55, 0.78, 0.592], [0.75, 0.79, 0.7], [0.95, 0.8, 0.782], [1.12, 0.805, 0.828], [1.3, 0.805, 0.83], [1.5, 0.8, 0.797], [1.7, 0.795, 0.758], [1.95, 0.795, 0.75], [2.4, 0.79, 0.795], [2.8, 0.785, 0.845], [3.1, 0.795, 0.892], [3.4, 0.81, 0.935], [3.7, 0.82, 0.96], [3.95, 0.82, 0.962], [4.2, 0.815, 0.944], [4.45, 0.81, 0.905], [4.69, 0.79, 0.845]],
  // 10 valley beside the bonnet, then window base
  [[0.25, 0.61, 0.482], [0.55, 0.62, 0.622], [0.75, 0.625, 0.7], [0.95, 0.63, 0.757], [1.12, 0.635, 0.793], [1.3, 0.65, 0.797], [1.5, 0.662, 0.785], [1.73, 0.668, 0.783], [2.2, 0.665, 0.815], [2.55, 0.66, 0.84], [2.86, 0.65, 0.88], [3.1, 0.645, 0.902], [3.35, 0.645, 0.905], [3.65, 0.65, 0.886], [3.9, 0.65, 0.872], [4.2, 0.64, 0.862], [4.69, 0.6, 0.855]],
  // 11 window glass
  [[0.18, 0.46, 0.472], [0.55, 0.47, 0.635], [0.75, 0.48, 0.705], [0.95, 0.5, 0.757], [1.16, 0.53, 0.795], [1.36, 0.56, 0.808], [1.5, 0.585, 0.84], [1.73, 0.605, 0.885], [1.95, 0.605, 0.925], [2.2, 0.6, 0.94], [2.6, 0.59, 0.95], [2.9, 0.575, 0.958], [3.3, 0.55, 0.955], [3.65, 0.54, 0.93], [3.9, 0.53, 0.908], [4.2, 0.51, 0.89], [4.69, 0.45, 0.866]],
  // 12 A-pillar and roof rail
  [[0.12, 0.34, 0.468], [0.55, 0.35, 0.645], [0.75, 0.36, 0.708], [0.95, 0.4, 0.757], [1.16, 0.45, 0.8], [1.36, 0.485, 0.858], [1.56, 0.495, 0.93], [1.77, 0.485, 0.995], [1.97, 0.47, 1.042], [2.17, 0.455, 1.07], [2.4, 0.45, 1.078], [2.6, 0.45, 1.074], [2.8, 0.45, 1.058], [3.0, 0.45, 1.032], [3.2, 0.445, 1.0], [3.4, 0.435, 0.972], [3.65, 0.425, 0.942], [3.9, 0.415, 0.916], [4.2, 0.4, 0.893], [4.69, 0.34, 0.868]],
  // 13, 14, 15 bonnet, windscreen, roof
  [[0.08, 0.22, 0.464], [0.15, 0.22, 0.5], [0.35, 0.225, 0.584], [0.55, 0.23, 0.653], [0.75, 0.24, 0.712], [0.95, 0.27, 0.76], [1.16, 0.31, 0.81], [1.36, 0.33, 0.882], [1.56, 0.335, 0.956], [1.77, 0.33, 1.022], [1.97, 0.32, 1.071], [2.17, 0.31, 1.106], [2.4, 0.31, 1.116], [2.6, 0.31, 1.113], [2.8, 0.31, 1.099], [3.0, 0.31, 1.07], [3.2, 0.305, 1.035], [3.4, 0.3, 1.0], [3.65, 0.29, 0.962], [3.9, 0.28, 0.928], [4.2, 0.26, 0.898], [4.69, 0.22, 0.87]],
  [[0.06, 0.11, 0.462], [0.15, 0.11, 0.505], [0.35, 0.11, 0.59], [0.55, 0.115, 0.658], [0.75, 0.12, 0.716], [0.95, 0.135, 0.763], [1.16, 0.155, 0.818], [1.36, 0.165, 0.896], [1.56, 0.17, 0.968], [1.77, 0.165, 1.036], [1.97, 0.16, 1.086], [2.17, 0.155, 1.124], [2.4, 0.155, 1.135], [2.6, 0.155, 1.132], [2.8, 0.155, 1.116], [3.0, 0.155, 1.086], [3.2, 0.155, 1.05], [3.4, 0.15, 1.014], [3.65, 0.145, 0.972], [3.9, 0.14, 0.934], [4.2, 0.13, 0.9], [4.69, 0.11, 0.871]],
  [[0.06, 0, 0.462], [0.15, 0, 0.507], [0.35, 0, 0.592], [0.55, 0, 0.66], [0.75, 0, 0.717], [0.95, 0, 0.765], [1.16, 0, 0.822], [1.36, 0, 0.901], [1.56, 0, 0.973], [1.77, 0, 1.041], [1.97, 0, 1.091], [2.17, 0, 1.13], [2.4, 0, 1.141], [2.6, 0, 1.138], [2.8, 0, 1.122], [3.0, 0, 1.092], [3.2, 0, 1.055], [3.4, 0, 1.018], [3.65, 0, 0.975], [3.9, 0, 0.936], [4.2, 0, 0.901], [4.69, 0, 0.871]],
];
const NOSE = 0.062, TAIL = 4.688;
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z) / 0.84, atNose = 1 - smooth(NOSE, 1.25, s), atTail = smooth(3.9, TAIL, s);
  // Nose: strongly arrowed in plan; the chin falls back under the light bar and the lower blades come forward again.
  const chin = 0.12 * smooth(0.44, 0.3, y) * smooth(0.1, 0.26, y) * (1 - smooth(0.6, 0.84, Math.abs(z))) * (1 - smooth(NOSE, 0.3, s));
  const lean = (-0.06 * smooth(0.74, 0.88, y) - 0.015 * smooth(0.35, 0.12, y)) * smooth(4.4, TAIL, s);
  return 0.37 * k * k * atNose + chin - 0.055 * Math.pow(k, 4) * atTail + lean;
};
const rails = RAILS.map(rail);
/** One station: every feature line is read where the arrowed section really crosses it. */
const at = (s0: number): Station => ({ s: s0, pts: rails.map(r => { let s = s0, p = r(s); for (let i = 0; i < 12; i++) { s = s0 + sweep(s0, p[0], p[1]); p = r(s); } return p; }) });
const cap = (from: Station, k: number, cy: number): Station => ({ s: from.s, pts: from.pts.map(([z, y]): P2 => [z * k, cy + (y - cy) * k]) });
const nose = at(NOSE), tail = at(TAIL);

export const body: BodyDef = {
  crease: [3, 5, 6, 8], creaseStations: [4, 32], sweep,
  stations: [
    ...[0, 0.35, 0.7, 0.95].map(k => cap(nose, k, 0.24)), nose,
    ...[0.13, 0.25, 0.4, 0.57, 0.75, 0.93, 1.12, 1.31, 1.5, 1.7, 1.92, 2.16, 2.4, 2.62, 2.81, 2.96, 3.1, 3.24, 3.4, 3.58, 3.78, 3.98, 4.18, 4.36, 4.52, 4.615, 4.665].map(at),
    tail, ...[0.96, 0.7, 0.35, 0].map(k => cap(tail, k, 0.55)),
  ],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const up = (min: number) => (p: V3): number => min - p[1];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));

const ARCH = [{ s: DIM.axleF, r: 0.4 }, { s: DIM.axleR, r: 0.418 }], AY = DIM.wheelR + 0.004;
/** Open curve through the points; the outline keeps a real corner where two curves meet. */
const curve = (pts: P2[], sub = 5): P2[] => { const c = new THREE.CatmullRomCurve3(pts.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'centripetal'); return c.getPoints((pts.length - 1) * sub).map((p): P2 => [p.x, p.y]); };
const pointed = (inset: number): P2[] => { // the window tapers to a sharp tail, so its inner panes are drawn, not offset
  const top = [S(526, 344), S(546, 325), S(569, 309.5), S(590, 301.5), S(615, 299), S(650, 299.5), S(676, 302), S(702, 307.5), S(740, 316.8)], low = [S(740, 316.8), S(702, 323.5), S(680, 328.5), S(655, 332.6), S(625, 336), S(595, 338.8), S(565, 341.5), S(526, 344)];
  const n = top.length - 1, m = low.length - 1;
  return [...curve(top.map(([a, b], i): P2 => [a + (i ? i === n ? -5.5 * inset : 0 : 3.4 * inset), b - (i && i < n ? inset * 1.25 : i ? 0 : -0.1 * inset)])), ...curve(low.map(([a, b], i): P2 => [a + (i ? i === m ? 3.4 * inset : 0 : -5.5 * inset), b + (i && i < m ? inset * 0.8 : i ? 0.1 * inset : 0)])).slice(1, -1)];
};
const split = S(668, 0)[0], pane = (sign: number) => (a: number): number => sign * (a - split) + 0.014;
/** Side intake: blunt upper corner, the rear edge is the diagonal blade that runs forward under the door. */
const scoop = smoothLoop([S(706, 347.2), S(724, 343.4), S(737.5, 341.6), S(742.5, 345), S(739, 354), S(731, 367.5), S(722, 381), S(711, 393), S(699, 401.3), S(684, 403), S(668, 399.5), S(680, 385), S(694, 366)], 5);

export const regions: Region[] = ([
  ...ARCH.map((a, i): Region => ({ name: `arch ${i}`, view: 'side', field: circle(a.s, AY, a.r), where: flank(0.55), material: null, inset: [0, 0, -0.045], wall: 'trim', detail: 0.03 })),
  // Nose. Lights and housing share one depth, so no slit opens between them. The light bar and its end blades first, then the black lamp housing that also forms the corner air curtain.
  { name: 'light bar', view: 'front', field: stroke([F(48.5, 386.4), F(75, 389.4), F(100, 391.8), F(135, 394), F(180, 394.6)], 0.027), where: front(1), material: 'drl', inset: [0.01, 0, 0], wall: 'gloss', detail: 0.014 },
  { name: 'light blade', view: 'front', field: union(polygon([F(45.6, 367.5), F(47.4, 367.5), F(51, 384), F(48.4, 387)], 0.0005), polygon([F(48.4, 386), F(51, 387), F(48.6, 409), F(46.8, 410)], 0.0005)), where: front(1), material: 'drl', inset: [0.01, 0, 0], wall: 'gloss', detail: 0.011 },
  { name: 'lamp upper', view: 'front', field: polygon([F(46, 366.6), F(57.5, 367.6), F(64, 386.5), F(49, 385)], 0.002), where: front(1), material: 'gloss', inset: [0.01, 0, 0], wall: 'gloss', detail: 0.012 },
  { name: 'lamp lower', view: 'front', field: polygon([F(49, 385), F(66, 388), F(63.5, 410), F(62, 434), F(45.5, 437), F(46.2, 410)], 0.002), where: front(1), material: 'gloss', inset: [0.01, 0, 0], wall: 'gloss', detail: 0.012 },
  { name: 'side intake front', view: 'front', field: polygon([F(70, 403), F(96, 408.5), F(117.5, 416), F(104, 433), F(66, 433), F(65, 420)], 0.005), where: front(1), material: null, inset: [0.1, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'centre intake', view: 'front', field: polygon([F(182, 416), F(143, 416), F(131.5, 419.5), F(125, 438), F(117, 444), F(182, 444)], 0.004), where: front(1), material: null, inset: [0.1, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'lower lip', view: 'front', field: polygon([F(190, 445.5), F(47, 445), F(36, 438), F(20, 428), F(20, 470), F(190, 470)]), where: front(0.72), material: 'trim', detail: 0.03 },
  // Bonnet vents: open at the front, the floor drops under the rear edge.
  { name: 'bonnet vent', view: 'top', field: polygon([[0.58, 0.235], [0.62, 0.22], [0.93, 0.295], [0.965, 0.34], [0.955, 0.47], [0.9, 0.462], [0.7, 0.325]], 0.004), where: up(0.5), material: 'trim', inset: [0.03, -0.05, 0], wall: 'gloss', detail: 0.012 },
  { name: 'cowl vent', view: 'top', field: polygon([[1.04, 0.545], [1.3, 0.6], [1.34, 0.625], [1.08, 0.6]], 0.004), where: up(0.5), material: 'trim', inset: [0, -0.03, 0], wall: 'gloss', detail: 0.012 },
  // Glass
  { name: 'windscreen', view: 'top', field: polygon(curve([[1.17, -0.1], [1.17, 0], [1.177, 0.14], [1.202, 0.28], [1.255, 0.42], [1.31, 0.492], [1.37, 0.518], [1.44, 0.512], [1.6, 0.47], [1.8, 0.437], [1.94, 0.412], [2.005, 0.375], [2.045, 0.27], [2.063, 0.14], [2.07, 0], [2.07, -0.1]], 4), 0.008), where: up(0.7), material: 'glass', detail: 0.016 },
  { name: 'windscreen seal', view: 'top', field: polygon(curve([[1.145, -0.1], [1.145, 0], [1.152, 0.14], [1.178, 0.29], [1.232, 0.435], [1.292, 0.515], [1.365, 0.543], [1.445, 0.534], [1.6, 0.49], [1.8, 0.456], [1.955, 0.43], [2.027, 0.387], [2.07, 0.277], [2.088, 0.14], [2.095, 0], [2.095, -0.1]], 4), 0.008), where: up(0.7), material: 'trim', detail: 0.022 },
  { name: 'rear glass', view: 'top', field: polygon(curve([[3.02, -0.1], [3.02, 0], [3.027, 0.18], [3.05, 0.245], [3.11, 0.28], [3.25, 0.284], [3.5, 0.255], [3.75, 0.222], [3.825, 0.195], [3.862, 0.13], [3.87, 0], [3.87, -0.1]], 4), 0.008), where: up(0.8), material: 'glass', detail: 0.016 },
  { name: 'rear glass seal', view: 'top', field: polygon(curve([[2.99, -0.1], [2.99, 0], [2.999, 0.19], [3.027, 0.263], [3.1, 0.303], [3.25, 0.306], [3.5, 0.276], [3.76, 0.242], [3.845, 0.21], [3.89, 0.136], [3.9, 0], [3.9, -0.1]], 4), 0.008), where: up(0.8), material: 'trim', detail: 0.022 },
  { name: 'door glass', view: 'side', field: intersect(polygon(pointed(0.016)), pane(1)), where: box(flank(0.4), up(0.74)), material: 'glass', detail: 0.018 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(pointed(0.02)), pane(-1)), where: box(flank(0.4), up(0.74)), material: 'glass', detail: 0.014 },
  { name: 'window frame', view: 'side', field: polygon(pointed(0)), where: box(flank(0.4), up(0.74)), material: 'trim', detail: 0.02 },
  // Flank
  { name: 'side intake', view: 'side', field: polygon(scoop), where: flank(0.7), material: 'line', inset: [0.12, 0, -0.24], wall: 'line', detail: 0.012 },
  { name: 'mirror base', view: 'side', field: polygon([S(529, 347), S(540, 345.5), S(557, 351), S(568, 362), S(551, 363)], 0.002), where: flank(0.7), material: 'trim', detail: 0.014 },
  { name: 'sill', view: 'side', field: polygon([S(480, 434), S(548, 430.6), S(600, 424), S(640, 420), S(690, 418.6), S(713, 420), S(735, 428), S(758, 441), S(790, 446), S(790, 475), S(480, 475)], 0.002), where: flank(0.6), material: 'trim', detail: 0.03 },
  { name: 'front corner', view: 'side', field: polygon([S(380, 446), S(388, 435), S(403, 430), S(414, 430), S(430, 446), S(430, 475), S(380, 475)], 0.002), where: flank(0.7), material: 'trim', detail: 0.03 },
  { name: 'rear corner', view: 'side', field: polygon([S(855, 446), S(878, 430.5), S(901, 421), S(930, 421), S(930, 480), S(855, 480)], 0.002), where: flank(0.7), material: 'trim', detail: 0.03 },
  // Tail
  { name: 'tail light', view: 'front', field: stroke([R(973, 348), R(1030, 347), R(1100, 346.4)], 0.02), where: rear(4.2), material: 'tail', inset: [-0.012, 0, 0], wall: 'gloss', detail: 0.014 },
  { name: 'tail band', view: 'front', field: polygon([...curve([R(1100, 330.6), R(1045, 331.6), R(1010, 335.2), R(985, 341), R(970, 347)], 4), R(969, 353), R(1100, 353)], 0.003), where: rear(4.2), material: 'gloss', inset: [-0.012, 0, 0], wall: 'gloss', detail: 0.018 },
  { name: 'diffuser', view: 'front', field: polygon([R(1100, 396), R(1002, 398.5), R(990, 405), R(981, 420), R(972, 445), R(972, 470), R(1100, 470)], 0.004), where: rear(4.2), material: 'trim', inset: [-0.24, 0, 0], wall: 'trim', detail: 0.02 },
  { name: 'tail mesh', view: 'front', field: polygon([R(1100, 354), R(970, 354), R(967, 385), R(963.5, 418), R(976, 420), R(988, 402), R(1000, 394.5), R(1100, 392)], 0.003), where: rear(4.2), material: null, inset: [-0.035, 0, 0], wall: 'gloss', detail: 0.014 },
  { name: 'tail lower', view: 'front', field: polygon([R(1100, 392), R(1000, 394), R(976, 419), R(963, 418.5), R(952, 430.5), R(930, 432), R(930, 475), R(1100, 475)], 0.001), where: rear(4.25), material: 'trim', detail: 0.02 },
] as Region[]).map(r => ({ ...r, exact: true }));

export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [S(531, 344), S(527.5, 358), S(527.5, 375), S(531, 395), S(537, 418), S(541, 430)], where: p => p[2] > 0.66 },
  { view: 'side', pts: [S(672, 331), S(684, 337.5), S(690, 346), S(688, 359), S(680, 377), S(671, 393.5)], where: p => p[2] > 0.64 },
  { view: 'top', pts: [[0.34, 0], [0.355, 0.2], [0.42, 0.45], [0.53, 0.69], [0.575, 0.768]], where: p => p[1] > 0.5 && p[0] < 2 },
  { view: 'top', pts: [[2.93, 0], [2.935, 0.24], [2.98, 0.35], [3.12, 0.37], [3.6, 0.335], [4.02, 0.31]], where: p => p[1] > 0.8 && p[0] > 2, race: true },
  { view: 'top', pts: [[4.02, 0.31], [4.04, 0.2], [4.04, 0]], where: p => p[1] > 0.7 && p[0] > 3, race: true },
];

const indexed = (g: THREE.BufferGeometry): THREE.BufferGeometry => g.setIndex([...Array(g.getAttribute('position').count).keys()]);
/** Skin over matching cross-sections (design space), closed at both ends, hard edges kept above `deg` degrees. */
const skin = (k: Kit, rows: V3[][], deg = 38): THREE.BufferGeometry => {
  const n = rows[0].length, pos: number[] = [], idx: number[] = [];
  for (const r of rows) for (const p of r) pos.push(...k.w(p).toArray());
  for (let i = 0; i + 1 < rows.length; i++) for (let j = 0; j < n; j++) { const a = i * n + j, b = i * n + ((j + 1) % n); idx.push(a, b, a + n, b, b + n, a + n); }
  for (const [i, f] of [[0, 1], [rows.length - 1, -1]]) {
    const c = pos.length / 3, m = rows[i].reduce((q, p) => [q[0] + p[0] / n, q[1] + p[1] / n, q[2] + p[2] / n] as V3, [0, 0, 0] as V3); pos.push(...k.w(m).toArray());
    for (let j = 0; j < n; j++) { const a = i * n + j, b = i * n + ((j + 1) % n); if (f > 0) idx.push(c, b, a); else idx.push(c, a, b); }
  }
  let vol = 0; const P = (i: number): THREE.Vector3 => new THREE.Vector3().fromArray(pos, i * 3);
  for (let i = 0; i < idx.length; i += 3) vol += P(idx[i]).dot(P(idx[i + 1]).cross(P(idx[i + 2])));
  if (vol < 0) for (let i = 0; i < idx.length; i += 3) [idx[i + 1], idx[i + 2]] = [idx[i + 2], idx[i + 1]];
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
  return indexed(toCreasedNormals(g, (deg * Math.PI) / 180));
};
/** Closed aerofoil outline: leading edge at (s, y), trailing edge at (s + chord, y + rise). */
const foil = (s: number, y: number, chord: number, rise: number, thick: number, z: number, n = 9): V3[] => {
  const half = (sign: number) => Array.from({ length: n }, (_, i): V3 => {
    const t = 1 - (i / (n - 1)), u = sign > 0 ? t : 1 - t, x = u * u * (3 - 2 * u) * 0.35 + u * 0.65;
    const h = 1.5 * Math.sqrt(x) * (1 - x) + 0.05, camber = 0.05 * chord * Math.sin(Math.PI * x);
    return [s + chord * x, y + rise * Math.pow(x, 1.35) - camber + sign * h * thick * 0.5, z];
  });
  return [...half(1), ...half(-1)];
};

function wing(k: Kit, fine: boolean): void {
  // The blade is arched and lightly swept, as the sheet's rear and three-quarter views show it (its side view skews the far tip forward).
  const rows: V3[][] = [], N = fine ? 26 : k.q === 'far' ? 6 : 10;
  for (let i = 0; i <= N; i++) { const t = (i / N) * 2 - 1, q = t * t; rows.push(foil(4.19 + 0.14 * q, 1.092 - 0.02 * q, 0.41 - 0.03 * q, 0.082 - 0.014 * q, 0.042, 0.832 * t, fine ? 9 : 5)); }
  k.put('gloss', skin(k, rows, 50), false);
  k.put('gloss', k.plate(smoothLoop([S(866, 300), S(880, 290), S(898, 285.3), S(921, 282.5), S(919, 291), S(911, 299), S(898, 303.6), S(880, 303)], fine ? 4 : 1), 'side', 0.832, 0.012, 0.002));
  // Necks: rise from the deck, sweep back and flare where they take the blade
  const neck: [y: number, a: number, b: number, z: number, t: number, tilt: number][] = [[0.84, 4.02, 4.4, 0.432, 0.02, 0], [0.905, 4.05, 4.385, 0.428, 0.016, 0], [0.95, 4.12, 4.38, 0.42, 0.013, 0], [1.0, 4.2, 4.4, 0.41, 0.012, 0], [1.035, 4.245, 4.43, 0.4, 0.013, 0.04], [1.062, 4.268, 4.465, 0.392, 0.017, 0.1], [1.078, 4.262, 4.49, 0.386, 0.028, 0.17], [1.09, 4.262, 4.495, 0.384, 0.034, 0.18]];
  const M = fine ? 16 : k.q === 'far' ? 6 : 10;
  k.put('gloss', skin(k, neck.map(([y, a, b, z, t, tilt]) => Array.from({ length: M }, (_, i): V3 => { const c = Math.cos((i / M) * Math.PI * 2), d = Math.sin((i / M) * Math.PI * 2), u = ((b - a) / 2) * Math.sign(c) * Math.pow(Math.abs(c), 0.8); return [(a + b) / 2 + u, y + tilt * u, z + t * d]; })), 60));
}
function splitter(k: Kit): void {
  const edge = (z: number, off: number): number => off + 0.385 * (z / 0.84) ** 2, zs = [0, 0.15, 0.3, 0.45, 0.6, 0.72, 0.84, 0.93, 0.972];
  k.put('gloss', k.plate([...zs.map((z): P2 => [edge(z, 0.006), z]), [0.71, 0.985], [0.71, 0]], 'top', 0.05, 0.016, 0.003));
}

/** Fine black honeycomb behind the openings, and the dark engine bay under the rear glass. */
function panels(k: Kit): void {
  const sheet = (m: 'mesh' | 'line' | 'trim', nu: number, nv: number, p: (u: number, v: number) => V3, uv: number): void => {
    const pos: number[] = [], t: number[] = [], idx: number[] = [];
    for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { const q = p(i / nu, j / nv); pos.push(...k.w(q).toArray()); t.push(q[2] * uv, q[1] * uv); if (i && j) { const c = i * (nv + 1) + j; idx.push(c, c - 1, c - nv - 2, c, c - nv - 2, c - nv - 1); } }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(t, 2)); g.setIndex(m === 'line' ? idx.reverse() : idx); g.computeVertexNormals(); k.put(m, g); // 'line' is single-sided and must face up
  };
  sheet('mesh', 10, 8, (u, v) => { const z = 0.75 * u, y = 0.09 + 0.31 * v; return [NOSE + sweep(NOSE, z, y) + 0.085, y, z]; }, 2.4);
  const tail = (z: number, y: number): V3 => [TAIL + sweep(TAIL, z, y) - 0.04, y, z];
  sheet('mesh', 10, 1, (u, v) => tail(0.87 * u, 0.395 + 0.33 * v), 2.4);
  sheet('mesh', 2, 2, (u, v) => { const y = 0.22 + 0.18 * v, z = 0.76 - 0.08 * v; return tail(z + (0.88 - z) * u, y); }, 2.4);
  // Diffuser ramp: the floor climbs from behind the axle to the lip
  sheet('trim', 1, 6, (u, v) => [4.2 + 0.46 * v, 0.075 + 0.29 * Math.pow(v, 1.5), (0.8 - 0.12 * v) * u], 1);
  sheet('line', 6, 1, (u, v) => [2.96 + 1.0 * u, 0.98 - 0.16 * u, 0.5 * v], 1);
}

/** Below 'hero' the cutter's edges are longer than the lamps are tall and would break them into dashes; solid strips keep them whole. */
function lamps(k: Kit): void {
  const strip = (m: 'tail' | 'drl', line: P2[], half: number, nose: boolean, up = true): void => {
    const pos: number[] = [], idx: number[] = [], nrm: number[] = [];
    line.forEach(([z, y], i) => {
      const s = k.proj.find('front', z, y, p => (nose ? p[0] < 1 : p[0] > 4.2)).p[0] + (nose ? -0.012 : 0.012);
      for (const e of [-half, half]) { pos.push(...k.w([s, y + (up ? e : 0), z + (up ? 0 : e)]).toArray()); nrm.push(0, 0, nose ? -1 : 1); }
      if (i) { const a = i * 2 - 2; idx.push(...(nose === up ? [a, a + 1, a + 2, a + 2, a + 1, a + 3] : [a, a + 2, a + 1, a + 2, a + 3, a + 1])); }
    });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nrm, 3)); g.setIndex(idx); k.put(m, g);
  };
  strip('tail', [1090.5, 1075, 1050, 1025, 1000, 973].map(x => R(x, 346.4 + ((1090.5 - x) / 117.5) * 1.6)), 0.0105, false);
  strip('drl', [[171.5, 394.7], [150, 394.4], [125, 393.4], [100, 391.8], [75, 389.4], [49, 386.4]].map(([x, y]) => F(x, y)), 0.0135, true);
  strip('drl', [F(46.6, 368), F(48, 376), F(49.6, 385), F(48.8, 396), F(47.6, 409)], 0.007, true, false);
}

function extras(k: Kit): void {
  const { put, plate, proj, q } = k, fine = q === 'hero';
  splitter(k); wing(k, fine); panels(k); if (!fine) lamps(k);
  // Dive planes at the nose corners, skirt blade, rear corner plates
  put('gloss', plate([S(384, 446), S(389, 436), S(404, 430.5), S(414, 430.5), S(423, 446)], 'side', 0.955, 0.012, 0.002));
  put('gloss', plate([[1.53, 0.8], [1.53, 0.95], [1.62, 0.978], [3.3, 0.988], [3.57, 0.98], [3.6, 0.8]], 'top', 0.05, 0.018, 0.003));
  // Diffuser: a thick arched shell around the opening, fins
  const half = curve([R(969, 449), R(974, 433), R(981, 417), R(989.5, 403.5), R(1002, 396.6), R(1045, 394), R(1090.5, 393.3)], 4), whole = (l: P2[]): P2[] => [...l, ...l.slice(0, -1).reverse().map(([z, y]): P2 => [-z, y])];
  const thin = half.map(([z, y], i): P2 => { const a = half[Math.max(i - 1, 0)], b = half[Math.min(i + 1, half.length - 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]); return i === half.length - 1 ? [0, y - 0.024] : [z + ((b[1] - a[1]) / l) * -0.024, Math.max(0.061, y + ((b[0] - a[0]) / l) * 0.024)]; });
  // Its rear edge leans forward towards the road
  const shell = plate([...whole(half), ...whole(thin).reverse()], 'front', 4.42, 0.278, 0.006), sp = shell.getAttribute('position');
  for (let i = 0; i < sp.count; i++) if (sp.getZ(i) > 4.6 - k.mid) sp.setZ(i, sp.getZ(i) - 0.05 * smooth(0.4, 0.06, sp.getY(i)));
  shell.computeVertexNormals(); put('gloss', shell, false);
  const fin: P2[] = [[4.38, 0.085], [4.4, 0.33], [4.56, 0.4], [4.655, 0.4], [4.69, 0.37], [4.7, 0.3], [4.69, 0.075], [4.69, 0.06], [4.42, 0.06]];
  put('gloss', plate(fin, 'side', -0.005, 0.01, 0.002), false);
  for (const x of [1057, 1021]) put('gloss', plate(fin, 'side', R(x, 0)[0] - 0.005, 0.01, 0.002));
  put('gloss', plate(fin.map(([s, y]): P2 => [s - 0.02, 0.06 + (y - 0.06) * 0.84]), 'side', R(989, 0)[0] - 0.005, 0.01, 0.002));
  // Twin round exhausts through the mesh
  const seg = fine ? 40 : 20, [ez, ey] = R(1077.5, 373), T = (r: number, a: number, b: number): THREE.BufferGeometry => { const g = new THREE.CylinderGeometry(r, r, b - a, seg, 1, true); g.rotateX(Math.PI / 2); g.translate(ez, ey, (a + b) / 2 - k.mid); return g; };
  const ring = new THREE.TorusGeometry(0.0595, 0.0065, fine ? 10 : 6, seg); ring.translate(ez, ey, 4.712 - k.mid); put('chrome', ring);
  put('gloss', T(0.0655, 4.58, 4.712)); put('trim', T(0.054, 4.5, 4.712));
  const back = new THREE.CircleGeometry(0.056, seg); back.translate(ez, ey, 4.56 - k.mid); put('trim', back);
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, ey - 0.15, 4.72 - k.mid); put('plate', pl, false);
  // Lamp cells
  for (const [x, y, r] of [[52.4, 371.6, 0.011], [54.4, 378.8, 0.019], [54.4, 394.8, 0.02], [54.4, 404, 0.02]]) {
    const c = F(x, y), l = proj.find('front', c[0], c[1], p => p[0] < 1), sq = Array.from({ length: 16 }, (_, i): P2 => { const t = (i / 16) * Math.PI * 2, f = (v: number) => Math.sign(v) * Math.pow(Math.abs(v), 0.55); return [f(Math.cos(t)), f(Math.sin(t))]; });
    // Set into the housing: the face follows the slope of the lamp, so a cell never stands proud of it
    const dsy = -l.n[1] / l.n[0], dsz = -l.n[2] / l.n[0], face = (g: number, o: number): V3[] => sq.map(([a, b]) => [l.p[0] + o + dsz * a * r * g + dsy * b * r * g, c[1] + b * r * g, c[0] + a * r * g]);
    put('gloss', skin(k, [face(1.25, 0.05), face(1.25, 0.016), face(1.02, 0.014)], 30)); put('drl', skin(k, [face(1, 0.03), face(1, 0.013), face(0.8, 0.008)], 60));
  }
  // Mirrors: a pod that thins outwards on a blade stalk from the door corner
  const pod: [z: number, s: number, y: number, a: number, b: number][] = [[0.835, 1.79, 0.868, 0.085, 0.036], [0.845, 1.785, 0.869, 0.1, 0.045], [0.885, 1.778, 0.872, 0.108, 0.046], [0.935, 1.775, 0.876, 0.102, 0.039], [0.985, 1.785, 0.88, 0.085, 0.027], [1.02, 1.8, 0.882, 0.058, 0.014], [1.032, 1.81, 0.882, 0.03, 0.006]];
  const M = fine ? 22 : 10;
  put('paint', skin(k, pod.map(([z, s, y, a, b]) => Array.from({ length: M }, (_, i): V3 => { const t = (i / M) * Math.PI * 2, c = Math.cos(t), d = Math.sin(t); return [s + a * c * (c > 0 ? 0.75 : 1.1), y + b * Math.sign(d) * Math.pow(Math.abs(d), 0.85), z]; })), 50));
  put('gloss', skin(k, ([[1.73, 0.7, 0.8, 0.06], [1.745, 0.765, 0.82, 0.036], [1.765, 0.81, 0.84, 0.03], [1.78, 0.838, 0.865, 0.034], [1.785, 0.85, 0.885, 0.045]] as const).map(([s, y, z, a]) => Array.from({ length: 10 }, (_, i): V3 => { const t = (i / 10) * Math.PI * 2; return [s + a * Math.cos(t), y + 0.01 * Math.sin(t), z - 0.006 * Math.sin(t)]; })), 60));
  // Wheel housings: the tunnel starts exactly on the inner edge of the cut arch, so nothing shows between them
  for (const a of ARCH) {
    const n = fine ? 40 : 20, pos: number[] = [], idx: number[] = [];
    for (let i = 0; i <= n; i++) {
      const t = -0.75 + (i / n) * (Math.PI + 1.5), s = a.s + a.r * Math.cos(t), y = AY + a.r * Math.sin(t), h = proj.find('side', s, Math.max(y, 0.1), p => p[2] > 0.6);
      for (const p of [[s, y, h.p[2] - 0.044], [s, y, 0.55], [a.s, 0.1, 0.55]] as V3[]) pos.push(...k.w(p).toArray());
      if (i) { const c = i * 3; idx.push(c - 3, c - 2, c, c, c - 2, c + 1, c - 2, c - 1, c + 1); }
    }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); const f = indexed(g.toNonIndexed()); f.computeVertexNormals(); put('cabin', f);
  }
}

function cabin(k: Kit): void {
  const { put, plate, blob } = k;
  put('cabin', plate([[1.22, 0.45], [1.24, 0.74], [1.62, 0.78], [1.86, 0.79], [1.95, 0.74], [1.98, 0.5], [2.75, 0.42], [2.82, 0.86], [2.92, 0.9], [2.92, 0.3], [1.22, 0.3]], 'side', -0.56, 1.12, 0), false);
  put('cabin', plate([[1.95, 0.42], [1.95, 0.66], [2.4, 0.6], [2.8, 0.62], [2.8, 0.42]], 'side', -0.075, 0.15, 0.01), false);
  // Seats: leaning shell, bolsters and head rest in one curved back
  for (const c of [0.29, -0.29]) {
    const rows = ([[0.46, 2.36, 0.2, 0.05], [0.56, 2.42, 0.215, 0.06], [0.7, 2.49, 0.215, 0.058], [0.84, 2.56, 0.205, 0.05], [0.9, 2.59, 0.15, 0.046], [0.95, 2.61, 0.115, 0.044], [1.01, 2.635, 0.105, 0.036], [1.03, 2.645, 0.08, 0.02]] as const).map(([y, s, hw, t]) => Array.from({ length: 16 }, (_, i): V3 => {
      const a = (i / 16) * Math.PI * 2, x = Math.cos(a), d = Math.sin(a), e = Math.sign(x) * Math.pow(Math.abs(x), 0.7);
      return [s + t * d - 0.055 * e * e * (y < 0.88 ? 1 : 0.2), y, c + hw * e];
    }));
    put('seat', skin(k, rows, 60), false); put('seat', blob([2.24, 0.47, c], [0.24, 0.06, 0.2], 3), false);
  }
  const sw = new THREE.TorusGeometry(0.165, 0.014, 8, 28); sw.rotateX(-0.4); sw.translate(-0.29, 0.79, 2.04 - k.mid); put('cabin', sw, false);
}

export const design: CarDesign = {
  id: 'aurelion', dim: DIM, body, regions, shutLines, extras, cabin, wheel: wheelParts, housing: false, fineNormals: true,
  farExtras: k => { splitter(k); wing(k, false); panels(k); lamps(k); },
};
