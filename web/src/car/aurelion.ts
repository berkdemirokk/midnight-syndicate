/**
 * Aerovane Aurelion: mid-engined hypercar. Original design.
 * Measured from the project's own five-view design sheet (aurelion design sheet, 2172x724). Each view was cropped and
 * enlarged 3x: side = sheet (325,270)-(930,470), front = (15,265)-(330,470), rear = (935,265)-(1248,470).
 * S/F/R convert pixels of those enlarged crops to metres. The side scale is set by the wheelbase (2.7 m = 1050 px) and the
 * tyre's drawn height (the sheet is drawn about 11 % taller than wide); the front and rear scales by the tyre track.
 */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { FLEET } from './fleet';
import { wheelParts, type WheelParts } from './wheel';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, polygon, smoothLoop, stroke, union, type P2 } from './field';
import type { Region, View } from './cutter';

export const S = (x: number, y: number): P2 => [(x - 8) * 0.002571, (566 - y) * 0.00232];
export const F = (x: number, y: number): P2 => [(468.5 - x) * 0.00224, (582 - y) * 0.00218];
export const R = (x: number, y: number): P2 => [(467.5 - x) * 0.00224, (584 - y) * 0.00218];

const DIM = FLEET.aurelion.dim;

type Z2 = [number, number];
const st = (s: number, floor: number, side: Z2[], top: Z2[]): Station => ({ s, pts: [[0, floor], [0.5, floor], [0.78, floor + 0.004], ...side, ...top] });
const cap = (from: Station, s: number, k: number, cy: number): Station => ({ s, pts: from.pts.map(([z, y]): Z2 => [z * k, cy + (y - cy) * k]) });
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// Section points: 4 = sill crease, 6 = upper door crease, 7 = fender / haunch crest, 8 = window base, 10 = roof rail.
const nose = st(0.09, 0.1, [[0.84, 0.12], [0.88, 0.2], [0.9, 0.36], [0.88, 0.46]], [[0.82, 0.5], [0.7, 0.505], [0.56, 0.49], [0.42, 0.475], [0.28, 0.465], [0.14, 0.46], [0, 0.46]]);
const tail = st(4.45, 0.13, [[0.93, 0.16], [0.96, 0.34], [0.97, 0.56], [0.95, 0.77]], [[0.885, 0.86], [0.78, 0.875], [0.64, 0.86], [0.48, 0.845], [0.32, 0.838], [0.16, 0.836], [0, 0.836]]);

export const body: BodyDef = {
  crease: [4, 7], creaseStations: [],
  sweep: (s, z, y) => {
    const k = Math.min(1, Math.abs(z) / 0.96), atNose = 1 - smooth(0.05, 0.95, s), atTail = smooth(3.9, 4.46, s);
    // Broad, nearly flat nose in plan; the face under the light bar steps back into the intakes.
    const plan = (0.13 * Math.pow(k, 2.4) + 0.06 * Math.pow(k, 9)) * atNose;
    const recess = 0.11 * Math.exp(-(((y - 0.3) / 0.1) ** 2)) * (1 - smooth(0.08, 0.4, s));
    const back = -0.13 * Math.pow(k, 4) * atTail - 0.03 * smooth(0.8, 0.86, y) * smooth(4.3, 4.45, s);
    return plan + recess + back;
  },
  stations: [
    cap(nose, 0.06, 0, 0.3), cap(nose, 0.06, 0.4, 0.3), cap(nose, 0.065, 0.8, 0.3), nose,
    st(0.22, 0.095, [[0.91, 0.11], [0.94, 0.2], [0.955, 0.4], [0.935, 0.53]], [[0.84, 0.575], [0.72, 0.575], [0.58, 0.555], [0.44, 0.54], [0.3, 0.53], [0.15, 0.525], [0, 0.525]]),
    st(0.45, 0.09, [[0.94, 0.1], [0.968, 0.22], [0.982, 0.46], [0.96, 0.62]], [[0.86, 0.68], [0.75, 0.69], [0.63, 0.645], [0.49, 0.585], [0.31, 0.57], [0.16, 0.565], [0, 0.565]]),
    st(0.75, 0.09, [[0.95, 0.1], [0.975, 0.24], [0.985, 0.5], [0.96, 0.69]], [[0.86, 0.765], [0.75, 0.78], [0.64, 0.745], [0.51, 0.68], [0.33, 0.65], [0.17, 0.643], [0, 0.64]]),
    st(1.05, 0.09, [[0.95, 0.1], [0.976, 0.26], [0.985, 0.53], [0.96, 0.73]], [[0.87, 0.845], [0.77, 0.86], [0.66, 0.84], [0.54, 0.8], [0.36, 0.775], [0.18, 0.77], [0, 0.77]]),
    st(1.3, 0.09, [[0.93, 0.1], [0.965, 0.27], [0.972, 0.54], [0.95, 0.73]], [[0.86, 0.87], [0.75, 0.885], [0.64, 0.89], [0.56, 0.925], [0.38, 0.955], [0.19, 0.965], [0, 0.968]]),
    st(1.6, 0.09, [[0.89, 0.1], [0.915, 0.26], [0.905, 0.52], [0.88, 0.72]], [[0.8, 0.8], [0.663, 0.825], [0.546, 0.9], [0.497, 0.992], [0.36, 1.033], [0.2, 1.044], [0.0, 1.048]]),
    st(1.95, 0.09, [[0.88, 0.1], [0.9, 0.26], [0.89, 0.52], [0.865, 0.73]], [[0.79, 0.81], [0.648, 0.84], [0.555, 0.95], [0.497, 1.068], [0.378, 1.135], [0.21, 1.154], [0.0, 1.158]]),
    st(2.3, 0.09, [[0.88, 0.1], [0.9, 0.26], [0.89, 0.52], [0.865, 0.74]], [[0.79, 0.82], [0.648, 0.855], [0.546, 0.975], [0.488, 1.108], [0.369, 1.18], [0.2, 1.2], [0.0, 1.204]]),
    st(2.65, 0.09, [[0.89, 0.1], [0.915, 0.27], [0.91, 0.53], [0.88, 0.76]], [[0.8, 0.835], [0.653, 0.87], [0.546, 0.98], [0.488, 1.102], [0.369, 1.168], [0.2, 1.185], [0.0, 1.188]]),
    st(3.0, 0.09, [[0.93, 0.1], [0.96, 0.28], [0.965, 0.55], [0.935, 0.77]], [[0.85, 0.845], [0.702, 0.87], [0.546, 0.96], [0.478, 1.063], [0.36, 1.122], [0.2, 1.134], [0.0, 1.137]]),
    st(3.35, 0.09, [[0.96, 0.1], [0.985, 0.3], [0.995, 0.56], [0.97, 0.8]], [[0.9, 0.88], [0.76, 0.9], [0.564, 0.93], [0.469, 1.003], [0.333, 1.052], [0.18, 1.067], [0.0, 1.07]]),
    st(3.7, 0.1, [[0.97, 0.11], [0.995, 0.31], [1.005, 0.57], [0.98, 0.81]], [[0.92, 0.9], [0.8, 0.915], [0.6, 0.94], [0.48, 0.98], [0.35, 1.005], [0.18, 1.015], [0, 1.018]]),
    st(4.05, 0.11, [[0.965, 0.12], [0.99, 0.32], [1.0, 0.58], [0.975, 0.81]], [[0.92, 0.9], [0.81, 0.92], [0.66, 0.915], [0.52, 0.915], [0.35, 0.905], [0.18, 0.905], [0, 0.905]]),
    st(4.3, 0.12, [[0.95, 0.14], [0.98, 0.34], [0.99, 0.58], [0.965, 0.8]], [[0.91, 0.9], [0.8, 0.92], [0.66, 0.9], [0.5, 0.88], [0.34, 0.87], [0.17, 0.866], [0, 0.866]]),
    tail, cap(tail, 4.462, 0.95, 0.5), cap(tail, 4.465, 0.6, 0.5), cap(tail, 4.465, 0, 0.5),
  ],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const up = (min: number) => (p: V3): number => min - p[1];
const below = (max: number) => (p: V3): number => p[1] - max;

const archF = circle(DIM.axleF, DIM.wheelR + 0.01, 0.415), archR = circle(DIM.axleR, DIM.wheelR + 0.01, 0.418);
const dlo = smoothLoop([S(702, 206), S(722, 160), S(790, 103), S(880, 87), S(1000, 80), S(1045, 82), S(1043, 186), S(900, 199), S(760, 211)]);
const quarter = [S(1058, 102), S(1150, 112), S(1240, 138), S(1150, 165), S(1060, 183)];
const intake = smoothLoop([S(1096, 226), S(1180, 221), S(1250, 219), S(1244, 238), S(1200, 300), S(1150, 365), S(1036, 386), S(1063, 300)], 4);
const tailHouse = [R(108, 258), R(135, 236), R(280, 196), R(480, 192), R(480, 264), R(290, 266), R(112, 270)];

export const regions: Region[] = [
  { name: 'arch front', view: 'side', field: archF, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  { name: 'arch rear', view: 'side', field: archR, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  // Nose: one thin light bar across the full width, a vertical blade at each corner, the black housing behind them.
  { name: 'light bar', view: 'front', field: stroke([F(98, 358), F(150, 371), F(240, 384), F(350, 390), F(480, 391)], 0.02), where: front(0.45), material: 'drl', inset: [0.004, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'lamp blade', view: 'front', field: stroke([F(95, 309), F(93, 400), F(92, 492)], 0.013), where: front(0.45), material: 'drl', inset: [0.004, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'lamp', view: 'front', field: polygon([F(86, 304), F(142, 312), F(146, 440), F(130, 452), F(94, 498), F(86, 400)], 0.004), where: front(0.45), material: 'gloss', inset: [0.02, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'lamp slit', view: 'side', field: stroke([S(176, 346), S(236, 306)], 0.012), where: flank(0.6), material: 'drl', detail: 0.01 },
  { name: 'side intake', view: 'front', field: polygon([F(150, 412), F(250, 426), F(330, 438), F(302, 518), F(140, 522), F(114, 485)], 0.006), where: front(0.5), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.012 },
  { name: 'centre intake', view: 'front', field: polygon([F(362, 456), F(480, 456), F(480, 526), F(338, 526)], 0.006), where: front(0.5), material: 'mesh', inset: [0.09, 0, 0], wall: 'trim', detail: 0.012 },
  // Bonnet scoops: slanted slots that run from the inner front back to the fender.
  { name: 'bonnet scoop', view: 'top', field: polygon([[0.72, 0.23], [0.8, 0.22], [1.02, 0.4], [1.05, 0.48], [0.96, 0.49], [0.74, 0.33]], 0.015), where: up(0.55), material: 'gloss', inset: [0, -0.035, 0], wall: 'trim', detail: 0.012 },
  // Glass
  { name: 'windscreen', view: 'front', field: polygon([F(480, 57), F(300, 60), F(262, 78), F(226, 150), F(204, 214), F(480, 214)], 0.008), where: box(rear(0.9), front(2.5), up(0.76)), material: 'glass', detail: 0.016 },
  { name: 'windscreen seal', view: 'front', field: polygon([F(480, 50), F(296, 53), F(254, 72), F(218, 148), F(196, 219), F(480, 219)], 0.006), where: box(rear(0.9), front(2.5), up(0.76)), material: 'gloss', detail: 0.016 },
  { name: 'door glass', view: 'side', field: polygon(dlo, -0.014), where: box(flank(0.42), up(0.78)), material: 'glass', detail: 0.014 },
  { name: 'quarter glass', view: 'side', field: polygon(quarter, -0.012), where: box(flank(0.42), up(0.78), front(3.4)), material: 'trim', detail: 0.016 },
  { name: 'window frame', view: 'side', field: union(polygon(dlo, 0.003), polygon(quarter, 0.004), polygon([S(1040, 84), S(1062, 98), S(1062, 186), S(1040, 186)])), where: box(flank(0.42), up(0.78), front(3.4)), material: 'gloss', detail: 0.014 },
  { name: 'rear glass', view: 'top', field: polygon([[3.3, -0.1], [3.3, 0.3], [3.6, 0.3], [3.95, 0.26], [4.1, 0.21], [4.1, -0.1]], 0.02), where: up(0.88), material: 'glass', detail: 0.016 },
  { name: 'rear glass seal', view: 'top', field: polygon([[3.26, -0.1], [3.26, 0.33], [3.6, 0.33], [3.97, 0.285], [4.14, 0.23], [4.14, -0.1]], 0.02), where: up(0.88), material: 'gloss', detail: 0.016 },
  // The big side intake behind the door.
  { name: 'side scoop', view: 'side', field: polygon(intake), where: flank(0.7), material: 'trim', inset: [0, 0, -0.18], wall: 'trim', detail: 0.014 },
  // Tail: full-width light bar on a dark band, black mesh panel, finned diffuser.
  { name: 'tail bar', view: 'front', field: stroke([R(112, 251), R(200, 249), R(480, 248)], 0.017), where: rear(4.15), material: 'tail', inset: [-0.004, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'tail band', view: 'front', field: polygon(tailHouse, 0.003), where: rear(4.15), material: 'trim', inset: [-0.012, 0, 0], wall: 'trim', detail: 0.012 },
  { name: 'side marker', view: 'front', field: stroke([R(106, 284), R(104, 440)], 0.009), where: rear(4.3), material: 'tail', detail: 0.01 },
  { name: 'rear mesh', view: 'front', field: polygon([R(114, 272), R(480, 272), R(480, 392), R(300, 395), R(180, 402), R(120, 440)], 0.004), where: rear(4.36), material: 'mesh', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'diffuser', view: 'front', field: polygon([R(480, 402), R(300, 404), R(205, 410), R(162, 426), R(122, 470), R(100, 548), R(100, 620), R(480, 620)], 0.004), where: box(rear(4.36), below(0.5)), material: 'trim', inset: [-0.07, 0, 0], wall: 'trim', detail: 0.02 },
];

/** Shut lines: thin dark ribbons laid on the surface. */
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean }[] = [
  { view: 'side', pts: [S(612, 232), S(607, 300), S(614, 400), S(632, 470), S(652, 506), S(800, 501), S(958, 483), S(1000, 432), S(1030, 386), S(1060, 300), S(1092, 228), S(1080, 196)], where: p => p[2] > 0.72 },
  { view: 'top', pts: [[0.33, 0], [0.33, 0.25], [0.36, 0.5], [0.42, 0.72]], where: p => p[1] > 0.5 && p[0] < 1 },
  { view: 'top', pts: [[3.25, 0.34], [3.6, 0.36], [3.98, 0.32], [4.2, 0.28], [4.36, 0.2], [4.38, 0]], where: p => p[1] > 0.8 && p[0] > 3 },
];

const ring = (s: number, y: number, z: number, r: number, n = 20): V3[] => Array.from({ length: n }, (_, i): V3 => [s, y + r * Math.sin((i / n) * Math.PI * 2), z + r * Math.cos((i / n) * Math.PI * 2)]);
const disc = (y: number, z: number, r: number, n = 24): P2[] => Array.from({ length: n }, (_, i): P2 => [z + r * Math.cos((i / n) * Math.PI * 2), y + r * Math.sin((i / n) * Math.PI * 2)]);

function extras({ put, plate, tube, blob, proj }: Kit): void {
  // Splitter, following the plan shape of the nose; sill blades; front corner flicks.
  put('trim', plate([[0.025, 0], [0.03, 0.45], [0.07, 0.72], [0.16, 0.9], [0.3, 0.955], [0.62, 0.955], [0.62, 0]], 'top', 0.065, 0.028));
  put('trim', plate([S(560, 524), S(1365, 524), S(1365, 548), S(560, 548)], 'side', 0.85, 0.075, 0.003));
  put('paint', plate([S(62, 500), S(262, 484), S(276, 497), S(70, 514)], 'side', 0.84, 0.05, 0.003));
  // Diffuser: lip along its arch, floor and vertical fins standing out behind the body.
  const lip = [R(480, 392), R(300, 394), R(200, 400), R(150, 420), R(108, 470), R(98, 520), R(116, 520), R(128, 476), R(168, 430), R(212, 412), R(300, 406), R(480, 405)];
  put('trim', plate(lip, 'front', 4.42, 0.075, 0.003));
  put('trim', plate([[0, 0.06], [0.76, 0.06], [0.8, 0.22], [0, 0.22]], 'front', 4.36, 0.06, 0));
  for (const z of [0, 0.23, 0.47, 0.69]) {
    const fin = plate([[4.12, 0.06], [4.5, 0.06], [4.505, 0.4], [4.46, 0.41], [4.3, 0.18], [4.12, 0.08]], 'side', z - 0.012, 0.024, 0.004);
    put('trim', fin, z > 0);
  }
  // Twin round exhausts in the middle of the mesh panel.
  for (const z of [0.084]) {
    put('chrome', tube(ring(4.47, 0.558, z, 0.062), 0.008, true));
    put('trim', tube([[4.33, 0.558, z], [4.465, 0.558, z]], 0.058));
    put('gloss', plate(disc(0.558, z, 0.055), 'front', 4.42, 0.01, 0));
  }

  // Rear wing: main plane and flap, end plates, swan-neck stays from the deck.
  put('trim', plate([[3.83, 1.085], [3.9, 1.112], [4.05, 1.127], [4.21, 1.132], [4.21, 1.12], [4.05, 1.098], [3.9, 1.084]], 'side', -0.8, 1.6, 0.002), false);
  put('trim', plate([[4.18, 1.142], [4.3, 1.172], [4.45, 1.202], [4.58, 1.226], [4.58, 1.212], [4.45, 1.182], [4.3, 1.152], [4.2, 1.132]], 'side', -0.8, 1.6, 0.002), false);
  put('trim', plate([S(1490, 92), S(1545, 66), S(1640, 58), S(1788, 38), S(1786, 60), S(1750, 100), S(1640, 112), S(1500, 110)], 'side', 0.8, 0.012));
  put('trim', plate([[4.22, 0.86], [4.34, 0.86], [4.25, 1.08], [4.2, 1.16], [4.13, 1.178], [4.04, 1.17], [4.0, 1.14], [4.07, 1.135], [4.13, 1.145], [4.16, 1.1]], 'side', 0.375, 0.026, 0.003));

  // Door mirrors on stalks
  put('gloss', blob([1.72, 0.89, 0.9], [0.1, 0.045, 0.095], 2.8)); put('paint', blob([1.735, 0.9, 0.9], [0.095, 0.04, 0.09], 2.8));
  put('gloss', tube([[1.8, 0.82, 0.72], [1.79, 0.85, 0.79], [1.76, 0.87, 0.85]], 0.012));

  // Four LED pods in each corner lamp
  for (const [x, y] of [[112, 318], [118, 341], [118, 389], [117, 416]]) {
    const c = F(x, y), l = proj.find('front', c[0], c[1], p => p[0] < 0.45);
    put('drl', blob([l.p[0] + 0.012, c[1], c[0]], [0.012, 0.012, 0.016], 3));
  }
}

function cabin({ put, plate, blob }: Kit): void {
  // Tub, dash and seats, seen only through tinted glass. The cabin sits forward, just behind the front axle.
  put('cabin', plate([[1.15, 0.5], [1.3, 0.8], [1.6, 0.86], [1.8, 0.62], [2.75, 0.6], [2.85, 0.98], [3.2, 0.98], [3.32, 0.84], [4.15, 0.8], [4.15, 0.45], [1.15, 0.45]], 'side', -0.5, 1.0, 0), false);
  // Engine bay under the rear glass reads as smoked black.
  put('line', plate([[3.3, -0.32], [3.3, 0.32], [4.12, 0.24], [4.12, -0.24]], 'top', 0.86, 0.01, 0), false);
  for (const z of [0.32, -0.32]) { put('cabin', blob([2.55, 0.78, z], [0.08, 0.3, 0.21], 3.2), false); put('cabin', blob([2.6, 1.04, z], [0.05, 0.08, 0.11], 3), false); }
}

// Ten thin spokes in five pairs, as on the design sheet. Tyre, disc and caliper are the shared ones.
const lathe = (pts: [number, number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
function wheel(R0: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R0 * 0.79, seg = hero ? 72 : 36;
  const shared = hero ? wheelParts(R0, width, true) : undefined;
  const tyre = shared?.tyre ?? lathe([[r, -h * 0.82], [R0 - 0.03, -h], [R0, -h * 0.7], [R0, h * 0.7], [R0 - 0.03, h], [r, h * 0.82]], seg);
  const barrel = lathe(hero ? [[r + 0.004, h * 0.84], [r + 0.006, h * 0.93], [r - 0.004, h * 0.96], [r - 0.012, h * 0.9], [r - 0.018, h * 0.74], [r - 0.035, h * 0.3], [r - 0.035, -h * 0.8], [r, -h * 0.84]]
    : [[r + 0.004, h * 0.9], [r - 0.012, h * 0.9], [r - 0.035, h * 0.3], [r - 0.035, -h * 0.8]], seg);
  const spokes: THREE.BufferGeometry[] = [], N = hero ? 10 : 3, X = hero ? 4 : 1;
  for (let k = 0; k < 10; k++) {
    const pair = Math.floor(k / 2), sgn = k % 2 ? 1 : -1, pos: number[] = [], idx: number[] = [];
    for (let i = 0; i <= N; i++) {
      const t = i / N, rad = 0.05 + (r - 0.058) * t, ang = (pair / 5) * Math.PI * 2 + sgn * (0.03 + 0.13 * t);
      const half = 0.011 - 0.003 * t + 0.006 * Math.pow(t, 6), face = h * (0.5 + 0.38 * Math.pow(t, 1.8));
      const cy = Math.sin(ang) * rad, cz = Math.cos(ang) * rad, ty = Math.cos(ang), tz = -Math.sin(ang);
      for (let j = 0; j <= X; j++) { const a = (j / X) * 2 - 1; pos.push(face - 0.006 * a * a, cy + ty * a * half, cz + tz * a * half); }
      for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; pos.push(face - 0.03, cy + ty * a * half * 0.8, cz + tz * a * half * 0.8); }
    }
    const W = 2 * (X + 1);
    for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((pos.length / 3) * 2), 2)); g.setIndex(idx);
    g.computeVertexNormals(); spokes.push(g);
  }
  const hub = lathe(hero ? [[0.07, h * 0.3], [0.07, h * 0.48], [0.06, h * 0.55], [0.036, h * 0.57], [0.034, h * 0.64], [0.026, h * 0.67], [0, h * 0.68]] : [[0.07, h * 0.3], [0.07, h * 0.5], [0.034, h * 0.6], [0, h * 0.66]], hero ? 32 : 10);
  const rim = mergeGeometries([barrel, ...spokes, hub])!;
  if (shared) return { ...shared, rim };
  // Lighter disc and caliper for race and far; same shapes as the shared wheel.
  const dr = r * 0.8, disc = lathe([[0.07, h * 0.12], [dr, h * 0.12], [dr, h * 0.02], [0.07, h * 0.02]], 16);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.012, -0.42, 0.42, false); sh.absarc(0, 0, dr - 0.075, 0.36, -0.36, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: false, curveSegments: 3 }); caliper.rotateY(Math.PI / 2);
  return { tyre, rim, disc, caliper };
}

export const design: CarDesign = { id: 'aurelion', dim: DIM, body, regions, shutLines, extras, cabin, wheel };
