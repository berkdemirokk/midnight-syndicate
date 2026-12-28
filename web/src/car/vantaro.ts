/**
 * Aerovane Vantaro: mid-engined V12 wedge. Original design, drawn first as sheets/vantaro.svg from the numbers in this file.
 * The body is a net of flat facets: every long line below is a true corner, and what lies between two lines is a taut, nearly flat panel.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_vantaro';
import type { CarDesign, Kit, Mat } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, type P2 } from './field';
import type { Region, View } from './cutter';
import { dressed, type Detail } from './detail';

const DIM = FLEET.vantaro.dim, AY = DIM.wheelR + 0.005, ARCH_F = 0.398, ARCH_R = 0.405;
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// Long lines, floor to roof: sill edge, lower crease, waist (the deep line of the door), shoulder, belt or wing crest, rail (bonnet crease, cant rail, buttress), inner crease, centre height.
type Z2 = [z: number, y: number];
const st = (s: number, floor: number, sill: Z2, low: Z2, waist: Z2, shoulder: Z2, belt: Z2, rail: Z2, inner: Z2, top: number): Station => ({ s, pts: [[0, floor], [0.6, floor], sill, low, waist, shoulder, belt, rail, inner, [0, top]] });
const cap = (r: Station, s: number, k: number, cy: number): Station => ({ s, pts: r.pts.map(([z, y]): Z2 => [z * k, cy + (y - cy) * k]) });
export const LINES = ['floor centre', 'floor edge', 'sill', 'lower crease', 'waist', 'shoulder', 'belt', 'rail', 'inner', 'centre'];
export const MAIN: Station[] = [
  st(0.03, 0.12, [0.84, 0.125], [0.91, 0.22], [0.925, 0.36], [0.915, 0.47], [0.76, 0.505], [0.5, 0.478], [0.24, 0.462], 0.458),
  st(0.3, 0.115, [0.88, 0.12], [0.95, 0.24], [0.965, 0.44], [0.95, 0.6], [0.78, 0.655], [0.52, 0.568], [0.26, 0.545], 0.54),
  st(0.68, 0.115, [0.9, 0.12], [0.97, 0.28], [0.988, 0.52], [0.975, 0.715], [0.795, 0.765], [0.55, 0.665], [0.28, 0.638], 0.632),
  st(1.05, 0.115, [0.9, 0.12], [0.972, 0.3], [0.992, 0.55], [0.985, 0.79], [0.8, 0.838], [0.585, 0.752], [0.31, 0.728], 0.722),
  st(1.38, 0.115, [0.9, 0.12], [0.968, 0.29], [0.955, 0.55], [0.972, 0.792], [0.785, 0.853], [0.64, 0.818], [0.36, 0.818], 0.818),
  st(1.8, 0.115, [0.9, 0.12], [0.966, 0.29], [0.9, 0.56], [0.955, 0.79], [0.775, 0.856], [0.615, 0.957], [0.355, 0.977], 0.982),
  st(2.2, 0.115, [0.9, 0.12], [0.968, 0.305], [0.872, 0.575], [0.95, 0.8], [0.775, 0.868], [0.565, 1.085], [0.34, 1.117], 1.124),
  st(2.6, 0.115, [0.9, 0.12], [0.973, 0.335], [0.858, 0.595], [0.952, 0.825], [0.785, 0.89], [0.55, 1.098], [0.325, 1.132], 1.139),
  st(2.95, 0.118, [0.905, 0.125], [0.985, 0.37], [0.868, 0.62], [0.965, 0.858], [0.805, 0.925], [0.53, 1.068], [0.31, 1.112], 1.12),
  st(3.3, 0.125, [0.91, 0.135], [1.005, 0.4], [0.995, 0.65], [0.995, 0.893], [0.835, 0.962], [0.5, 1.018], [0.3, 1.052], 1.06),
  st(3.78, 0.15, [0.91, 0.17], [1.012, 0.43], [1.026, 0.68], [1.015, 0.918], [0.855, 0.985], [0.475, 0.97], [0.29, 0.985], 0.99),
  st(4.25, 0.24, [0.89, 0.3], [0.985, 0.5], [1.012, 0.72], [0.995, 0.928], [0.84, 0.975], [0.465, 0.935], [0.28, 0.94], 0.942),
  st(4.72, 0.42, [0.8, 0.45], [0.9, 0.585], [0.955, 0.75], [0.945, 0.918], [0.81, 0.95], [0.46, 0.925], [0.27, 0.925], 0.925),
];
const nose = MAIN[0], tail = MAIN[MAIN.length - 1];
const CY = 0.32;
/** Plan view: the nose is a blunt arrow. Side view: the tail face leans forward towards the diffuser. */
const sweep = (s: number, z: number, y: number): number => {
  const a = Math.abs(z), n = 1 - smooth(0.05, 1.05, s), t = smooth(4.2, 4.72, s); // straight in z and y away from the cap's centre, so the fascia is made of true planes
  return 0.31 * a * n + (0.3 * Math.max(0, CY - y) + 0.3 * Math.max(0, y - CY)) * (1 - smooth(0.03, 0.3, s)) - (0.1 * a * a + 0.42 * Math.max(0, 0.8 - y)) * t;
};
export const body: BodyDef = {
  crease: [1, 2, 3, 4, 5, 6, 7, 8], creaseStations: [2, 6, 8, MAIN.length + 1], sweep,
  stations: [cap(nose, 0.03, 0, 0.2), cap(nose, 0.03, 0.5, 0.26), ...MAIN, cap(tail, 4.72, 0.5, 0.68), cap(tail, 4.72, 0, 0.68)],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const up = (min: number) => (p: V3): number => min - p[1];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const mir = (h: P2[]): P2[] => [...h, ...h.map(([a, b]): P2 => [a, -b]).reverse()]; // top view half outline, closed over the centre line
const mirF = (h: P2[]): P2[] => [...h, ...h.map(([a, b]): P2 => [-a, b]).reverse()]; // the same in a front view

/** A chevron: two arms of constant width that meet at `tip`; the point aims towards the arms' far side. */
const chevron = (tip: P2, dx: number, up_: number, down: number, w: number): P2[] => { const k = Math.sign(dx) * w * 1.5; return [tip, [tip[0] + dx, tip[1] + up_], [tip[0] + dx + k, tip[1] + up_], [tip[0] + k, tip[1]], [tip[0] + dx * 0.8 + k, tip[1] - down], [tip[0] + dx * 0.8, tip[1] - down]]; };
export const OUT = {
  lamp: [[0.49, 0.492], [0.75, 0.523], [0.9, 0.5], [0.94, 0.61], [0.86, 0.68], [0.68, 0.615]] as P2[],
  chevA: chevron([0.625, 0.548], 0.13, 0.055, 0.016, 0.026), chevB: chevron([0.752, 0.566], 0.13, 0.062, 0.03, 0.026),
  intake: [[0.33, 0.21], [0.43, 0.39], [0.62, 0.425], [0.85, 0.415], [0.875, 0.27], [0.8, 0.165], [0.4, 0.165]] as P2[],
  slot: mirF([[0.2, 0.165], [0.265, 0.24], [0.2, 0.318]]),
  screen: mirF([[0.63, 0.836], [0.6, 0.95], [0.535, 1.085], [0.32, 1.108]]),
  dlo: [[1.66, 0.882], [2.15, 1.052], [2.62, 1.07], [2.9, 1.02], [3.02, 0.955], [2.9, 0.932], [2.6, 0.91], [2.2, 0.888]] as P2[],
  intakeSide: [[2.93, 0.41], [2.81, 0.6], [2.97, 0.805], [3.23, 0.85], [3.31, 0.71], [3.22, 0.455]] as P2[],
  shoulderDuct: [[3.04, 0.905], [3.12, 0.94], [3.46, 0.955], [3.4, 0.925]] as P2[],
  tailMesh: [[0.3, 0.53], [0.36, 0.63], [0.84, 0.645], [0.86, 0.6], [0.78, 0.5], [0.34, 0.49]] as P2[],
  vent: [[1.475, 0.4], [1.545, 0.56], [1.5, 0.71], [1.545, 0.71], [1.6, 0.56], [1.53, 0.4]] as P2[],
  deck: mir([[3.02, 0.0], [3.06, 0.29], [3.3, 0.345], [3.95, 0.33], [4.3, 0.275]]),
  bonnet: [[0.34, 0.0], [0.42, 0.3], [0.62, 0.44], [1.2, 0.6]] as P2[],
  tailPanel: mirF([[0.68, 0.665], [0.88, 0.69], [0.915, 0.79], [0.84, 0.885], [0.3, 0.875]]),
  tailA: chevron([0.885, 0.79], -0.15, 0.056, 0.056, 0.028), tailB: chevron([0.775, 0.79], -0.15, 0.056, 0.056, 0.028),
  door: [[1.63, 0.862], [1.6, 0.79], [1.665, 0.56], [1.62, 0.3], [1.7, 0.235], [2.72, 0.245], [2.84, 0.38], [2.755, 0.6], [2.9, 0.83], [2.89, 0.905]] as P2[],
};

const nosey = front(1.2), stern = rear(4.3);
export const regions: Region[] = [
  { name: 'arch front', view: 'side', field: circle(DIM.axleF, AY, ARCH_F), where: flank(0.67), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.022 },
  { name: 'arch rear', view: 'side', field: circle(DIM.axleR, AY, ARCH_R), where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.022 },
  // Lamps: two light chevrons, one inside the other, in a dark blade under the wing
  ...(['chevA', 'chevB'] as const).map((k): Region => ({ name: k, view: 'front', field: polygon(OUT[k]), where: nosey, material: 'drl', inset: [0.009, -0.009, 0], wall: 'gloss', detail: 0.008 })),
  { name: 'lamp', view: 'front', field: polygon(OUT.lamp), where: nosey, material: 'gloss', inset: [0.013, -0.013, 0], wall: 'gloss', detail: 0.014 },
  { name: 'corner intake', view: 'front', field: polygon(OUT.intake), where: front(0.6), material: 'mesh', inset: [0.13, 0, 0], wall: 'trim', detail: 0.018, tile: 1.6 },
  { name: 'corner frame', view: 'front', field: polygon(OUT.intake, 0.012), where: front(0.6), material: 'gloss', detail: 0.022 },
  { name: 'slot', view: 'front', field: polygon(OUT.slot), where: front(0.6), material: 'mesh', inset: [0.1, 0, 0], wall: 'trim', detail: 0.018, tile: 1.6 },
  { name: 'slot frame', view: 'front', field: polygon(OUT.slot, 0.012), where: front(0.6), material: 'gloss', detail: 0.022 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.122, where: front(0.6), material: 'trim', detail: 0.02 },
  // Glass
  { name: 'windscreen', view: 'front', field: polygon(OUT.screen), where: box(rear(1.3), front(2.4), up(0.8)), material: 'glass', detail: 0.022 },
  { name: 'windscreen seal', view: 'front', field: polygon(OUT.screen, 0.012), where: box(rear(1.3), front(2.4), up(0.8)), material: 'gloss', detail: 0.022 },
  { name: 'door glass', view: 'side', field: intersect(polygon(OUT.dlo, -0.014), a => a - 2.64), where: box(flank(0.45), up(0.86)), material: 'glass', detail: 0.018 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(OUT.dlo, -0.014), a => 2.668 - a), where: box(flank(0.45), up(0.86)), material: 'glass', detail: 0.018 },
  { name: 'window frame', view: 'side', field: polygon(OUT.dlo, 0.002), where: box(flank(0.45), up(0.86)), material: 'gloss', detail: 0.018 },
  // Flank
  { name: 'wing vent', view: 'side', field: polygon(OUT.vent), where: flank(0.7), material: 'trim', inset: [0, 0, -0.07], wall: 'gloss', detail: 0.012 },
  { name: 'side intake', view: 'side', field: polygon(OUT.intakeSide), where: flank(0.7), material: 'mesh', inset: [0.05, 0, -0.17], wall: 'trim', detail: 0.018, tile: 1.6 },
  { name: 'shoulder duct', view: 'side', field: polygon(OUT.shoulderDuct), where: box(flank(0.6), up(0.88)), material: 'trim', inset: [0.03, -0.06, -0.04], wall: 'gloss', detail: 0.012 },
  // Engine bay under the stepped cover
  { name: 'engine bay', view: 'top', field: polygon(OUT.deck), where: up(0.85), material: 'trim', inset: [0, -0.085, 0], wall: 'gloss', detail: 0.03 },
  // Tail
  ...(['tailA', 'tailB'] as const).map((k): Region => ({ name: k, view: 'front', field: polygon(OUT[k]), where: stern, material: 'tail', inset: [-0.033, 0, 0], wall: 'gloss', detail: 0.008 })),
  { name: 'tail panel', view: 'front', field: polygon(OUT.tailPanel), where: stern, material: 'gloss', inset: [-0.04, 0, 0], wall: 'gloss', detail: 0.022 },
  { name: 'tail mesh', view: 'front', field: polygon(OUT.tailMesh), where: rear(4), material: 'mesh', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.02, tile: 1.6 },
];

const side = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean }[] = [
  ...OUT.door.slice(1).map((b, i) => ({ view: 'side' as View, pts: [OUT.door[i], b], where: side })), // one piece per edge: the corners stay sharp
  ...OUT.bonnet.slice(1).map((b, i) => ({ view: 'top' as View, pts: [OUT.bonnet[i], b], where: (p: V3) => p[1] > 0.45 && p[0] < 1.5 })),
];

/** Loose triangles with flat shading. */
const soup = (v: THREE.Vector3[]): THREE.BufferGeometry => { const g = new THREE.BufferGeometry().setFromPoints(v); g.setIndex(v.map((_, i) => i)); g.computeVertexNormals(); return g; };
/** Solid through a run of matching outlines, flat-shaded; the first and last are closed. Two outlines a few millimetres apart make a chamfer. */
const loft = (w: Kit['w'], rings: V3[][]): THREE.BufferGeometry => {
  const v = rings.map(r => r.map(w)), n = v[0].length, tri: THREE.Vector3[] = [];
  const e = new THREE.Vector3(), nrm = new THREE.Vector3(); // cap triangulation runs in the plane the outline mostly lies in
  v[0].forEach((p, i) => nrm.add(e.copy(p).sub(v[0][0]).cross(v[0][(i + 1) % n].clone().sub(v[0][0]))));
  const a = [Math.abs(nrm.x), Math.abs(nrm.y), Math.abs(nrm.z)], drop = a.indexOf(Math.max(...a)), flat = (p: THREE.Vector3): THREE.Vector2 => (drop === 0 ? new THREE.Vector2(p.y, p.z) : drop === 1 ? new THREE.Vector2(p.x, p.z) : new THREE.Vector2(p.x, p.y));
  const c2 = v[0].map(flat), cw = THREE.ShapeUtils.isClockWise(c2), L = v.length - 1;
  for (const [i, j, k] of THREE.ShapeUtils.triangulateShape(c2, [])) { const [p, q, r] = cw ? [i, k, j] : [i, j, k]; tri.push(v[0][r], v[0][q], v[0][p], v[L][p], v[L][q], v[L][r]); }
  for (let l = 0; l < L; l++) for (let i = 0; i < n; i++) { const j = (i + 1) % n, [p, q] = cw ? [j, i] : [i, j]; tri.push(v[l][p], v[l][q], v[l + 1][q], v[l][p], v[l + 1][q], v[l + 1][p]); }
  let vol = 0; for (let i = 0; i < tri.length; i += 3) vol += tri[i].dot(e.copy(tri[i + 1]).cross(tri[i + 2]));
  if (vol < 0) for (let i = 0; i < tri.length; i += 3) [tri[i + 1], tri[i + 2]] = [tri[i + 2], tri[i + 1]];
  return soup(tri);
};
const move = (r: V3[], d: V3): V3[] => r.map(p => [p[0] + d[0], p[1] + d[1], p[2] + d[2]]);
const shrink = (r: V3[], k: number): V3[] => { const c = [0, 1, 2].map(i => r.reduce((s, p) => s + p[i], 0) / r.length); return r.map(p => { const d = Math.hypot(p[0] - c[0], p[1] - c[1], p[2] - c[2]), t = (d - k) / d; return [0, 1, 2].map(i => c[i] + (p[i] - c[i]) * t) as V3; }); };

function extras({ put, plate, tube, proj, w, mid, q }: Kit): void {
  const hero = q === 'hero', add = (m: Mat, r: V3[][], both = true): void => put(m, loft(w, r), both);
  /** Slab with a chamfered face: `r` is the outer face, `d` points inwards. */
  const slab = (m: Mat, r: V3[], d: V3, ch = 0.005, both = true): void => { const l = Math.hypot(...d), n = d.map(x => (x / l) * ch) as V3; add(m, ch ? [shrink(r, ch), move(r, n), move(r, d)] : [r, move(r, d)], both); };
  const at = (view: View, a: number, b: number, where: (p: V3) => boolean, d: V3 = [0, 0, 0]): V3 => { const p = proj.find(view, a, b, where).p; return [p[0] + d[0], p[1] + d[1], p[2] + d[2]]; };
  const nosed = (p: V3): boolean => p[0] < 0.6, tailed = (p: V3): boolean => p[0] > 4;

  // Splitter: an arrow in plan, with an upright blade at each end
  const lip = (z: number): number => 0.095 + 0.31 * z;
  put('trim', plate([[lip(0) - 0.045, -0.12], [lip(0.12) - 0.05, 0.12], [lip(0.3) - 0.035, 0.3], [lip(0.72) - 0.05, 0.72], [lip(0.9) - 0.03, 0.9], [0.56, 0.955], [0.62, 0.9], [0.62, -0.12]], 'top', 0.09, 0.024, 0.003)); // reaches the nose floor
  slab('gloss', [[0.38, 0.1, 0.915], [0.6, 0.1, 0.955], [0.6, 0.19, 0.972], [0.48, 0.16, 0.945]], [0, 0, -0.012], 0.002);
  // Slanted blade across each corner intake
  const F = (z: number, y: number, d: number): V3 => at('front', z, y, nosed, [d, 0, 0]);
  { const o: P2[] = [[0.56, 0.425], [0.62, 0.43], [0.545, 0.29], [0.6, 0.16], [0.545, 0.16], [0.49, 0.29]]; slab('paint', o.map(([z, y]) => F(z, y, 0.012)), [0.09, 0, 0], 0.004); }
  // ...crossed low down by a level gloss strake
  { const o: P2[] = [[0.39, 0.252], [0.62, 0.252], [0.85, 0.25], [0.85, 0.232], [0.62, 0.234], [0.4, 0.234]]; slab('gloss', o.map(([z, y]) => F(z, y, 0.03)), [0.07, 0, 0], 0.003); }
  // Saw-tooth sill
  { const teeth: P2[] = [[1.5, 0.08]]; for (let i = 0; i < 7; i++) { const s = 1.52 + i * 0.25; teeth.push([s, 0.118], [s + 0.215, 0.162]); } teeth.push([3.27, 0.118], [3.29, 0.08]);
    const at2 = (z: number): V3[] => teeth.map(([a, b]) => [a, b, z + (b - 0.08) * 0.16]); add('trim', [at2(0.88), at2(0.957), shrink(at2(0.96), 0.002)]); }
  // Body-colour blade through the side intake
  slab('paint', [[2.8, 0.585, 0.862], [2.84, 0.655, 0.872], [3.33, 0.7, 0.99], [3.32, 0.64, 0.995]], [0.02, 0, -0.03], 0.004);

  // Engine cover: four slats, each an arrow in plan, stepping down towards the tail
  for (let i = 0; i < 4; i++) {
    const s = 3.04 + i * 0.3, zf = 0.3 - 0.012 * i, zr = 0.325 - 0.016 * i, yf = at('top', s + 0.03, 0.1, p => p[1] > 0.8)[1] - 0.012 - i * 0.004, yr = yf - 0.018;
    const r: V3[] = [[s, yf, -1e-4], [s + 0.06, yf - 0.003, zf], [s + 0.2, yr + 0.004, zr], [s + 0.27, yr, zr - 0.05], [s + 0.215, yr, -1e-4]];
    slab('paint', r, [0.004, -0.03, 0], 0);
    slab('gloss', move([[s + 0.03, yf - 0.03, -1e-4], [s + 0.08, yf - 0.03, zf - 0.01], [s + 0.3, yr - 0.03, zr - 0.05], [s + 0.25, yr - 0.03, -1e-4]], [0, 0, 0]), [0, -0.02, 0], 0);
  }

  // Tail blade: a second trailing edge that follows the first, on two feet
  { const y = 0.962, r: V3[] = [[4.6, y, -1e-4], [4.585, y, 0.55], [4.55, y - 0.002, 0.79], [4.655, y + 0.024, 0.8], [4.72, y + 0.03, 0.55], [4.745, y + 0.03, -1e-4]]; slab('paint', r, [0.004, -0.02, 0], 0); }
  slab('gloss', [[4.56, 0.92, 0.5], [4.69, 0.91, 0.5], [4.7, 0.972, 0.5], [4.6, 0.955, 0.5]], [0, 0, 0.02], 0);

  // Diffuser: rising floor, five fins a side and the twin exhausts one above the other
  add('trim', [[[4.0, 0.14, -1e-4], [4.0, 0.14, 0.61], [4.5, 0.33, 0.66], [4.54, 0.33, -1e-4]], [[4.0, 0.4, -1e-4], [4.0, 0.4, 0.61], [4.46, 0.485, 0.7], [4.56, 0.485, -1e-4]]]);
  for (const z of [0.21, 0.32, 0.43, 0.54, 0.65]) slab('trim', [[4.1, 0.125, z - 0.03], [4.48, 0.175, z], [4.6, 0.25, z + 0.004], [4.53, 0.435, z + 0.012], [4.4, 0.44, z], [4.1, 0.24, z - 0.03]], [0, 0, 0.012], 0);
  const hex = (y: number, a: number, b: number, s: number): V3[] => ([[y, a], [y + b, a * 0.56], [y + b, -a * 0.56], [y, -a], [y - b, -a * 0.56], [y - b, a * 0.56]] as P2[]).map(([v, z]) => [s + 0.42 * (v - 0.47), v, z]); // leans with the tail face
  add('gloss', [hex(0.455, 0.2, 0.17, 4.4), hex(0.455, 0.2, 0.17, 4.606), hex(0.455, 0.188, 0.16, 4.616)], false); add('trim', [hex(0.455, 0.165, 0.138, 4.6), hex(0.455, 0.165, 0.138, 4.6175)], false);
  for (const y of [0.39, 0.52]) {
    const rings = [hex(y, 0.092, 0.056, 4.58), hex(y, 0.092, 0.056, 4.655), hex(y, 0.086, 0.051, 4.66), hex(y, 0.08, 0.046, 4.655), hex(y, 0.074, 0.042, 4.58)];
    for (let i = 0; i < 4; i++) for (let k = 0; k < 6; k++) { const n = (k + 1) % 6, g = soup([rings[i][k], rings[i + 1][n], rings[i + 1][k], rings[i][k], rings[i][n], rings[i + 1][n]].map(w)); put('chrome', g, false); }
    const c = hex(y, 0.074, 0.042, 4.619), g = soup([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5].map(i => w(c[i]))); put('cabin', g, false);
  }
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.rotateX(0.35); pl.translate(0, 0.77, at('front', 0, 0.77, tailed)[0] - 0.02 - mid); put('plate', pl, false);

  // A thin light guide across the tail joins the two chevron lamps
  { const L = (z: number): V3 => at('front', z, 0.858, tailed, [0.012, 0, 0]); put('tail', tube([L(0), L(0.3), L(0.6)], 0.007)); }
  // Mirrors: a faceted teardrop housing, body-colour cap over a gloss-black underside, the glass in a dark bezel facing back,
  // held out from the front corner of the door top by a short swept blade so the housing sits low, just below the side glass's top
  {
    const Z0 = 0.84, Y0 = 0.942, W = 0.205, C: P2 = [Z0 + 0.07, Y0 - 0.006];
    const face: P2[] = [[0, -0.032], [0.004, 0.026], [0.038, 0.049], [0.105, 0.056], [0.17, 0.045], [0.2, 0.016], [W, -0.006], [0.198, -0.027], [0.168, -0.047], [0.092, -0.054], [0.026, -0.046]];
    const cap = face.slice(0, 7), under: P2[] = [face[0], ...face.slice(6)].reverse();
    // Each ring is the outline scaled about C; ahead of the full section the outer end trails back, so in plan the nose leans towards the door
    const ring = (o: P2[], s: number, k: number, dy = 0): V3[] => o.map(([z, y]): V3 => [s + 0.032 * (1 - k) * (z / W), C[1] + (Y0 + y - C[1]) * k + dy, C[0] + (Z0 + z - C[0]) * k]);
    const shell = (o: P2[]): V3[][] => [ring(o, 1.655, 0.24, -0.008), ring(o, 1.672, 0.56, -0.004), ring(o, 1.7, 0.8, -0.001), ring(o, 1.735, 0.95), ring(o, 1.768, 1), ring(o, 1.79, 1), ring(o, 1.796, 0.965)];
    add('paint', shell(cap)); add('gloss', shell(under));
    add('gloss', [ring(face, 1.794, 0.945), ring(face, 1.8, 0.945)]); add('chrome', [ring(face, 1.8, 0.86), ring(face, 1.804, 0.86)]);
    // Arm: a thin aerofoil blade from the door top (foot set a few millimetres in) out and up into the housing's underside, sweeping forward as it rises
    const foil = (z: number, sc: number, yc: number, ch: number, t: number): V3[] => ([[-0.5, 0], [-0.3, 0.5], [0.15, 0.4], [0.5, 0.05], [0.5, -0.05], [0.15, -0.35], [-0.3, -0.45]] as P2[]).map(([u, v]): V3 => [sc + u * ch, yc + v * t + u * ch * 0.18, z]);
    add('gloss', [foil(0.768, 1.798, 0.846, 0.078, 0.024), foil(0.79, 1.787, 0.86, 0.068, 0.019), foil(0.83, 1.768, 0.882, 0.056, 0.015), foil(0.876, 1.75, 0.904, 0.048, 0.013)]);
  }

  // Wheel housings: open below, and behind the rear tyre, which stays in view under the tail
  for (const [s, r, a0, a1, zi] of [[DIM.axleF, ARCH_F + 0.004, -0.62, Math.PI + 0.62, 0.685], [DIM.axleR, ARCH_R + 0.012, -0.2, Math.PI + 0.6, 0.6]] as const) {
    const n = hero ? 28 : 12, P = (i: number, z: number): V3 => { const a = a0 + ((a1 - a0) * i) / n; return [s + r * Math.cos(a), AY + r * Math.sin(a), z]; }, pts: V3[] = [];
    for (let i = 0; i < n; i++) pts.push(P(i, zi), P(i + 1, zi), P(i + 1, 0.95), P(i, zi), P(i + 1, 0.95), P(i, 0.95), P(i, zi), P(i + 1, zi), [s, AY, zi]);
    put('cabin', soup(pts.map(w)));
  }
}

function cabin(kit: Kit): void {
  const { put, plate, w, mid, q } = kit;
  driver(kit, 2.1, 0.81, -0.36);
  const add = (m: Mat, r: V3[][], both = false): void => put(m, loft(w, r), both);
  put('cabin', plate([[1.4, 0.5], [1.46, 0.79], [1.8, 0.86], [1.98, 0.84], [2.05, 0.6], [2.1, 0.35], [2.75, 0.32], [2.95, 0.85], [3.0, 0.95], [3.02, 0.3], [1.4, 0.3]], 'side', -0.68, 1.36, 0), false);
  add('hide', [[[2.0, 0.6, 0.1], [2.0, 0.6, -0.1], [2.8, 0.55, -0.1], [2.8, 0.55, 0.1]], [[2.0, 0.4, 0.14], [2.0, 0.4, -0.14], [2.8, 0.35, -0.14], [2.8, 0.35, 0.14]]]);
  for (const c of [0.36, -0.36]) { // seats: angular shells with a lighter insert
    const back = (x: number, k: number, y0: number): V3[] => [[2.58 + x, y0, c - 0.2 * k], [2.66 + x, 0.72, c - 0.25 * k], [2.74 + x, 0.88, c - 0.2 * k], [2.8 + x, 1.03, c - 0.09 * k], [2.8 + x, 1.03, c + 0.09 * k], [2.74 + x, 0.88, c + 0.2 * k], [2.66 + x, 0.72, c + 0.25 * k], [2.58 + x, y0, c + 0.2 * k]];
    add('cabin', [back(-0.03, 0.96, 0.48), back(0.06, 1, 0.45)]); add('hide', [back(-0.045, 0.6, 0.5), back(-0.02, 0.72, 0.49)]);
    add('hide', [[[2.1, 0.55, c - 0.2], [2.1, 0.55, c + 0.2], [2.6, 0.5, c + 0.2], [2.6, 0.5, c - 0.2]], [[2.08, 0.4, c - 0.24], [2.08, 0.4, c + 0.24], [2.62, 0.38, c + 0.24], [2.62, 0.38, c - 0.24]]]);
  }
  const hero = q === 'hero', sw = new THREE.TorusGeometry(0.165, 0.014, hero ? 8 : 5, hero ? 36 : 18); sw.scale(1, 0.86, 1); sw.rotateX(-0.4); sw.translate(-0.36, 0.86, 2.1 - mid); put('cabin', sw, false);
  add('cabin', [[[1.94, 0.86, -0.28], [1.94, 0.93, -0.3], [1.94, 0.93, -0.42], [1.94, 0.86, -0.44]], [[2.0, 0.85, -0.28], [2.0, 0.92, -0.3], [2.0, 0.92, -0.42], [2.0, 0.85, -0.44]]]);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  crease: [[1.55, 0.56], [2.2, 0.58], [2.7, 0.64]], skirt: [1.55, 3.2, 0.25],
  wipers: 1, fuel: [3.82, 0.82, 0.062], repeater: [1.55, 0.66],
};
export const design: CarDesign = { id: 'vantaro', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, wheel: dressed(wheelParts), detail: KIT };

