/**
 * Aerovane Lumessa: front-engined V12 grand tourer. Original design.
 * Measured from the project's own five-view design sheet (lumessa.png, 2172x724). The S/F/R helpers convert pixels of
 * 3x enlargements of the side, front and rear views to metres:
 *   side  crop (330, 250)-(910, 470), front crop (15, 250)-(320, 470), rear crop (930, 250)-(1240, 470), each scaled x3.
 * Side length is fitted to the axles (1100 px = 2.83 m); every view is drawn about 18 % too tall, so heights are scaled
 * to the 0.37 m wheel radius, which puts the roof at 1.295 m.
 */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { FLEET } from './fleet';
import { wheelParts, type WheelParts } from './wheel';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, union, type Field, type P2 } from './field';
import type { Region, View } from './cutter';

const SY = 0.002176;
export const S = (x: number, y: number): P2 => [(x - 14.5) * 0.002573, (628 - y) * SY];
export const F = (x: number, y: number): P2 => [(458.5 - x) * 0.00226, (628 - y) * 0.00217];
export const R = (x: number, y: number): P2 => [(464.5 - x) * 0.00222, (628 - y) * 0.00217];

const DIM = FLEET.lumessa.dim;

type Z2 = [number, number];
const st = (s: number, floor: number, side: Z2[], top: Z2[]): Station => ({ s, pts: [[0, floor], [0.5, floor], [0.8, floor + 0.005], ...side, ...top] });
const cap = (from: Station, s: number, k: number, cy: number): Station => ({ s, pts: from.pts.map(([z, y]): Z2 => [z * k, cy + (y - cy) * k]) });
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// Section points: 3-6 run up the flank (5 is the scallop), 7 = shoulder, 8 = fender crest / canopy foot, 9-11 canopy, 12-13 roof.
const nose = st(0.06, 0.17, [[0.8, 0.19], [0.85, 0.3], [0.86, 0.42], [0.84, 0.5]], [[0.78, 0.555], [0.62, 0.56], [0.5, 0.555], [0.38, 0.545], [0.25, 0.535], [0.12, 0.53], [0, 0.53]]);
const tail = st(4.4, 0.15, [[0.88, 0.2], [0.91, 0.4], [0.915, 0.6], [0.9, 0.8]], [[0.85, 0.915], [0.74, 0.955], [0.6, 0.965], [0.46, 0.965], [0.31, 0.965], [0.16, 0.965], [0, 0.965]]);

export const body: BodyDef = {
  sweep: (s, z, y) => {
    const k = Math.abs(z) / 0.98, atNose = 1 - smooth(0.05, 1.1, s), atTail = smooth(3.8, 4.42, s);
    // Nose: blunt and round in plan, the chin tucks under. Tail: ducktail lip stands out, the diffuser sits back.
    const chin = 0.05 * smooth(0.3, 0.12, y) * (1 - smooth(0.05, 0.5, s));
    const back = (0.035 * smooth(0.8, 0.93, y) - 0.05 * smooth(0.6, 0.15, y)) * smooth(4.2, 4.4, s);
    return (0.06 * k * k + 0.28 * Math.pow(k, 8)) * atNose + chin - 0.24 * Math.pow(k, 2.4) * atTail + back;
  },
  stations: [
    cap(nose, 0.04, 0, 0.36), cap(nose, 0.04, 0.35, 0.36), cap(nose, 0.04, 0.7, 0.36), cap(nose, 0.045, 0.94, 0.36), nose,
    st(0.2, 0.15, [[0.86, 0.17], [0.9, 0.3], [0.91, 0.45], [0.89, 0.58]], [[0.84, 0.665], [0.75, 0.7], [0.6, 0.655], [0.44, 0.62], [0.28, 0.605], [0.14, 0.6], [0, 0.598]]),
    st(0.45, 0.13, [[0.92, 0.16], [0.955, 0.3], [0.965, 0.5], [0.95, 0.7]], [[0.88, 0.81], [0.79, 0.885], [0.67, 0.79], [0.5, 0.69], [0.32, 0.66], [0.16, 0.65], [0, 0.648]]),
    st(0.75, 0.12, [[0.94, 0.15], [0.975, 0.3], [0.985, 0.5], [0.972, 0.74]], [[0.9, 0.9], [0.8, 0.975], [0.69, 0.875], [0.53, 0.75], [0.35, 0.71], [0.17, 0.7], [0, 0.698]]),
    st(1.05, 0.12, [[0.94, 0.15], [0.978, 0.3], [0.988, 0.5], [0.975, 0.76]], [[0.9, 0.91], [0.8, 0.975], [0.69, 0.9], [0.53, 0.8], [0.35, 0.77], [0.17, 0.762], [0, 0.76]]),
    st(1.35, 0.12, [[0.93, 0.15], [0.96, 0.3], [0.965, 0.5], [0.952, 0.74]], [[0.885, 0.875], [0.78, 0.925], [0.67, 0.92], [0.52, 0.875], [0.34, 0.86], [0.17, 0.855], [0, 0.853]]),
    st(1.65, 0.115, [[0.91, 0.14], [0.94, 0.3], [0.93, 0.5], [0.918, 0.72]], [[0.865, 0.85], [0.74, 0.885], [0.665, 0.92], [0.61, 0.99], [0.51, 1.045], [0.28, 1.078], [0, 1.085]]),
    st(1.95, 0.115, [[0.9, 0.14], [0.93, 0.3], [0.89, 0.5], [0.905, 0.72]], [[0.86, 0.86], [0.72, 0.89], [0.66, 0.935], [0.61, 1.05], [0.51, 1.155], [0.28, 1.192], [0, 1.2]]),
    st(2.25, 0.115, [[0.895, 0.14], [0.93, 0.3], [0.85, 0.53], [0.905, 0.75]], [[0.86, 0.87], [0.71, 0.9], [0.655, 0.95], [0.61, 1.085], [0.5, 1.235], [0.28, 1.278], [0, 1.287]]),
    st(2.55, 0.115, [[0.9, 0.14], [0.94, 0.32], [0.82, 0.58], [0.91, 0.8]], [[0.865, 0.89], [0.71, 0.925], [0.65, 0.97], [0.605, 1.1], [0.5, 1.248], [0.28, 1.29], [0, 1.296]]),
    st(2.85, 0.115, [[0.91, 0.14], [0.955, 0.36], [0.795, 0.65], [0.92, 0.84]], [[0.875, 0.92], [0.73, 0.96], [0.645, 1.0], [0.595, 1.1], [0.485, 1.222], [0.27, 1.266], [0, 1.273]]),
    st(3.15, 0.12, [[0.945, 0.15], [0.985, 0.4], [0.83, 0.72], [0.95, 0.88]], [[0.89, 0.96], [0.76, 1.0], [0.635, 1.04], [0.565, 1.1], [0.45, 1.18], [0.25, 1.218], [0, 1.225]]),
    st(3.45, 0.125, [[0.955, 0.16], [0.98, 0.4], [0.975, 0.62], [0.96, 0.86]], [[0.9, 0.98], [0.79, 1.01], [0.64, 1.045], [0.52, 1.08], [0.4, 1.12], [0.22, 1.15], [0, 1.155]]),
    st(3.75, 0.13, [[0.96, 0.17], [0.985, 0.4], [0.985, 0.62], [0.965, 0.85]], [[0.9, 0.98], [0.8, 1.005], [0.65, 1.03], [0.5, 1.045], [0.35, 1.06], [0.18, 1.07], [0, 1.075]]),
    st(4.05, 0.14, [[0.955, 0.19], [0.98, 0.4], [0.98, 0.62], [0.955, 0.83]], [[0.89, 0.97], [0.8, 1.01], [0.66, 1.0], [0.5, 0.985], [0.35, 0.98], [0.18, 0.978], [0, 0.978]]),
    st(4.25, 0.145, [[0.935, 0.2], [0.96, 0.4], [0.962, 0.62], [0.94, 0.82]], [[0.88, 0.95], [0.78, 0.985], [0.63, 0.98], [0.48, 0.972], [0.33, 0.97], [0.17, 0.97], [0, 0.97]]),
    tail, cap(tail, 4.415, 0.96, 0.55), cap(tail, 4.415, 0.7, 0.55), cap(tail, 4.415, 0.35, 0.55), cap(tail, 4.415, 0, 0.55),
  ],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const inner = (max: number) => (p: V3): number => p[2] - max;
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const up = (min: number) => (p: V3): number => min - p[1];
const ring = (c: P2, r: number, w: number): Field => (a, b) => Math.abs(Math.hypot(a - c[0], b - c[1]) - r) - w / 2;
const outline = (f: Field, w: number): Field => (a, b) => Math.abs(f(a, b)) - w / 2;

const archF = circle(DIM.axleF, 0.38, 0.42), archR = circle(DIM.axleR, 0.38, 0.42);
// Front lamps: three rounded squares stacked in a dark slot at each outer corner.
const lampAt = [330, 390, 455].map(y => F(114, y));
const lampSq = (c: P2, h: number): Field => polygon([[c[0] - h, c[1] - h], [c[0] + h, c[1] - h], [c[0] + h, c[1] + h], [c[0] - h, c[1] + h]], 0.012);
const slot = polygon([F(100, 302), F(128, 302), F(128, 490), F(100, 490)], 0.036);
const grille = smoothLoop([F(458.5, 404), F(600, 408), F(680, 428), F(714, 470), F(704, 520), F(640, 547), F(458.5, 553), F(277, 547), F(213, 520), F(203, 470), F(237, 428), F(317, 408)]);
// Side window: one daylight opening, split by a slim pillar.
const dlo = smoothLoop([S(775, 212), S(800, 150), S(835, 100), S(900, 84), S(1000, 79), S(1090, 86), S(1165, 106), S(1220, 128), S(1246, 150), S(1225, 163), S(1150, 178), S(1050, 192), S(950, 203), S(860, 210)]);
const pillar = (sign: number) => (a: number): number => sign * (a - S(1090, 0)[0]) + 0.014;
const belt: P2[] = [S(505, 212), S(540, 220), S(620, 229), S(700, 227), S(780, 221), S(860, 213), S(940, 204), S(1020, 195), S(1100, 184), S(1180, 169), S(1260, 153), S(1340, 139), S(1420, 138), S(1470, 141), S(1505, 145)];
const canopy = polygon([...belt, S(1530, 120), S(1505, -100), S(480, -100), S(470, 200)], 0.004);
const intake = smoothLoop([S(1200, 224), S(1281, 226), S(1290, 242), S(1275, 272), S(1246, 306), S(1216, 338), S(1190, 362), S(1172, 374), S(1165, 360), S(1168, 325), S(1176, 285), S(1186, 248)]);
const tails = [140, 211].map(x => R(x, 272));

export const regions: Region[] = [
  { name: 'arch front', view: 'side', field: archF, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  { name: 'arch rear', view: 'side', field: archR, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  // Lamps: a white rounded-square guide around a clear lens, the dark slot takes what is left.
  { name: 'drl', view: 'front', field: union(...lampAt.map(c => outline(lampSq(c, 0.026), 0.012))), where: front(0.36), material: 'drl', inset: [0.004, 0, 0], wall: 'gloss', detail: 0.006 },
  { name: 'lens', view: 'front', field: union(...lampAt.map(c => lampSq(c, 0.02))), where: front(0.36), material: 'lens', inset: [0.012, 0, 0], wall: 'gloss', detail: 0.006 },
  { name: 'slot', view: 'front', field: slot, where: front(0.36), material: 'gloss', inset: [0.018, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'grille', view: 'front', field: polygon(grille, -0.006), where: front(0.45), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.012 },
  { name: 'grille lip', view: 'front', field: polygon(grille, 0.002), where: front(0.45), material: 'chrome', detail: 0.012 },
  // Glass first, the black canopy takes the rest of the greenhouse.
  { name: 'windscreen', view: 'front', field: polygon([F(458.5, 201), F(182, 197), F(205, 150), F(240, 105), F(292, 72), F(370, 64), F(458.5, 62)], 0.01), where: box(rear(1.2), front(2.0), up(0.88)), material: 'glass', detail: 0.016 },
  { name: 'door glass', view: 'side', field: intersect(polygon(dlo, -0.004), pillar(1)), where: box(flank(0.4), up(0.85)), material: 'glass', detail: 0.014 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(dlo, -0.004), pillar(-1)), where: box(flank(0.4), up(0.85)), material: 'glass', detail: 0.014 },
  { name: 'rear glass', view: 'top', field: polygon([[3.3, -0.1], [3.3, 0.3], [3.5, 0.33], [3.7, 0.3], [3.84, 0.18], [3.89, -0.1]], 0.03), where: up(1.0), material: 'glass', detail: 0.016 },
  { name: 'canopy tail', view: 'top', field: polygon(smoothLoop([[3.45, -0.1], [3.45, 0.64], [3.72, 0.62], [3.88, 0.46], [3.98, 0.24], [4.01, 0], [3.98, -0.24], [3.88, -0.46], [3.72, -0.62], [3.45, -0.64]], 4)), where: box(up(0.96), inner(0.7)), material: 'trim', detail: 0.012 },
  { name: 'canopy', view: 'side', field: canopy, where: box(up(0.84), inner(0.74), rear(1.2)), material: 'trim', detail: 0.012 },
  // Side scallop ends in a deep intake ahead of the rear wheel.
  { name: 'intake', view: 'side', field: polygon(intake, 0.002), where: flank(0.7), material: 'trim', inset: [0.03, 0, -0.12], wall: 'trim', detail: 0.01 },
  // Tail: twin ring lamps each side, black diffuser band.
  { name: 'tail rings', view: 'front', field: union(...tails.map(c => ring(c, 0.068, 0.026))), where: rear(4.0), material: 'tail', inset: [-0.004, 0, 0], wall: 'gloss', detail: 0.006 },
  { name: 'tail cores', view: 'front', field: union(...tails.map(c => circle(c[0], c[1], 0.058))), where: rear(4.0), material: 'gloss', inset: [-0.025, 0, 0], wall: 'tail', detail: 0.008 },
  { name: 'diffuser', view: 'front', field: polygon(smoothLoop([R(464.5, 430), R(700, 428), R(800, 432), R(822, 470), R(812, 540), R(790, 585), R(464.5, 600), R(139, 585), R(117, 540), R(107, 470), R(129, 432), R(229, 428)], 4), 0.002), where: rear(4.0), material: 'trim', inset: [-0.03, 0, 0], wall: 'trim', detail: 0.014 },
];

/** Shut lines: thin dark ribbons laid on the surface. */
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean }[] = [
  // Door: front edge behind the front arch, along the sill, rear edge through the scallop.
  { view: 'side', pts: [S(612, 232), S(596, 270), S(586, 330), S(583, 420), S(590, 495), S(612, 528), S(700, 538), S(900, 540), S(1060, 536), S(1095, 470), S(1105, 360), S(1102, 260), S(1094, 190)], where: p => p[2] > 0.72 },
];

function extras({ put, plate, tube, blob, proj }: Kit): void {
  // Thin splitter under the nose, dark sill strip between the arches.
  put('trim', plate([[0.04, 0], [0.05, 0.35], [0.12, 0.62], [0.24, 0.8], [0.38, 0.9], [0.5, 0.92], [0.5, 0]], 'top', 0.125, 0.018));
  put('trim', plate([S(560, 560), S(1290, 560), S(1300, 578), S(560, 580)], 'side', 0.86, 0.06));

  // Quad round exhausts in the diffuser.
  for (const x of [150, 216]) {
    const c = R(x, 492), r = 0.056, hit = proj.find('front', c[0], c[1], p => p[0] > 4), s = hit.p[0] + 0.01;
    const loop: V3[] = []; for (let i = 0; i < 16; i++) { const a = (i / 16) * Math.PI * 2; loop.push([s, c[1] + Math.sin(a) * r, c[0] + Math.cos(a) * r]); }
    put('chrome', tube(loop, 0.009, true));
    const disc: P2[] = []; for (let i = 0; i < 16; i++) { const a = (i / 16) * Math.PI * 2; disc.push([c[0] + Math.cos(a) * r, c[1] + Math.sin(a) * r]); }
    put('gloss', plate(disc, 'front', s - 0.03, 0.03, 0));
  }
  // Diffuser fins
  for (const x of [355, 465]) put('trim', plate([[4.24, R(0, 575)[1]], [4.31, R(0, 575)[1]], [4.31, R(0, 505)[1]], [4.24, R(0, 525)[1]]], 'side', R(x, 0)[0] - 0.005, 0.01, 0.002), x !== 465);

  // Door mirrors on a slim stalk from the door top.
  put('paint', blob([1.84, 0.965, 0.84], [0.11, 0.055, 0.095], 2.6));
  put('gloss', blob([1.905, 0.965, 0.84], [0.05, 0.048, 0.085], 2.6));
  put('paint', tube([[1.9, 0.875, 0.72], [1.89, 0.91, 0.77], [1.875, 0.94, 0.8]], 0.017));
}

// Wheels: five twisted spokes that sweep round as they reach the rim, as on the sheet. Tyre, disc and caliper are shared.
const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg);
  g.rotateZ(-Math.PI / 2); return g;
};
function wheel(Rw: number, width: number, hero: boolean): WheelParts {
  const base = wheelParts(Rw, width, hero), h = width / 2, r = Rw * 0.79, seg = hero ? 72 : 32;
  const barrel = lathe([[r + 0.004, h * 0.84], [r + 0.006, h * 0.93], [r - 0.004, h * 0.96], [r - 0.012, h * 0.9], [r - 0.018, h * 0.74], [r - 0.035, h * 0.3], [r - 0.035, -h * 0.8], [r, -h * 0.84]], seg);
  const spokes: THREE.BufferGeometry[] = [];
  const N = hero ? 16 : 7, X = hero ? 8 : 4;
  for (let k = 0; k < 5; k++) {
    const pos: number[] = [], idx: number[] = [], uv: number[] = [];
    for (let i = 0; i <= N; i++) {
      const t = i / N, rad = 0.04 + (r - 0.052) * t, turn = 0.5 * Math.pow(t, 1.3);
      const half = 0.034 + 0.016 * t + 0.05 * Math.pow(t, 4);
      const face = h * (0.5 + 0.38 * Math.pow(t, 2));
      const ring2: [number, number, number][] = [];
      for (let j = 0; j <= X; j++) { const a = (j / X) * 2 - 1, e = Math.pow(Math.abs(a), 6); ring2.push([face - 0.02 * e - 0.006 * (1 - a * a), a * half, rad]); }
      for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; ring2.push([face - 0.05, a * half * 0.7, rad]); }
      for (const [x, y, z] of ring2) { pos.push(x, y * Math.cos(turn) - z * Math.sin(turn), y * Math.sin(turn) + z * Math.cos(turn)); uv.push(t, 0); }
    }
    const W = 2 * (X + 1);
    for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
    g.computeVertexNormals(); g.rotateX((k / 5) * Math.PI * 2); spokes.push(g);
  }
  const hub = lathe([[0.07, h * 0.24], [0.07, h * 0.46], [0.06, h * 0.54], [0.03, h * 0.57], [0, h * 0.6]], hero ? 32 : 14);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.008, 0.008, 0.02, 6); n.rotateZ(Math.PI / 2); const a = ((k + 0.5) / 5) * Math.PI * 2; n.translate(h * 0.55, Math.sin(a) * 0.05, Math.cos(a) * 0.05); nuts.push(n); }
  return { ...base, rim: mergeGeometries([barrel, ...spokes, hub, ...nuts])! };
}

export const design: CarDesign = { id: 'lumessa', dim: DIM, body, regions, shutLines, extras, wheel };
