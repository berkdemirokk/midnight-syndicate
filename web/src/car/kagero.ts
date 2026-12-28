/**
 * Kairova Kagero: front-engined sport coupe. Original design.
 * Measured from the project's own design sheet (assets_src/ai_generated/chatgpt/car_design/kagero_design_sheet.png);
 * the S/F/R helpers convert pixels of the enlarged side/front/rear crops to metres, so every outline can be traced back.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, stroke, type P2 } from './field';
import type { Region, View } from './cutter';
import { dressed, type Detail } from './detail';

const SY = 0.002177; // the sheet is drawn 12 % taller than a real coupe of this length; height is corrected to 1.32 m
export const S = (x: number, y: number): P2 => [(x - 6) * 0.002474, (639 - y) * SY];
export const F = (x: number, y: number): P2 => [(654 - x) * 0.00157, (850 - y) * 0.00161];
export const R = (x: number, y: number): P2 => [(630 - x) * 0.00162, (850 - y) * 0.00164];

const DIM = FLEET.kagero.dim;

type Z2 = [number, number];
const st = (s: number, floor: number, side: Z2[], top: Z2[]): Station => ({ s, pts: [[0, floor], [0.5, floor], [0.8, floor + 0.005], ...side, ...top] });
const cap = (from: Station, s: number, k: number, cy: number): Station => ({ s, pts: from.pts.map(([z, y]): Z2 => [z * k, cy + (y - cy) * k]) });
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

const nose = st(0.075, 0.115, [[0.9, 0.16], [0.935, 0.31], [0.94, 0.48], [0.925, 0.575]], [[0.84, 0.635], [0.69, 0.632], [0.53, 0.605], [0.38, 0.588], [0.25, 0.58], [0.12, 0.577], [0, 0.577]]);
const tail = st(4.44, 0.135, [[0.89, 0.2], [0.93, 0.4], [0.935, 0.6], [0.905, 0.77]], [[0.82, 0.885], [0.69, 0.935], [0.54, 0.95], [0.41, 0.955], [0.27, 0.96], [0.13, 0.96], [0, 0.96]]);

export const body: BodyDef = {
  // Section points: 4 = sill crease, 6 = upper door crease, 7 = fender crest, 8 = window base, 10/11 = roof rail.
  crease: [4, 6, 7, 11], creaseStations: [4, 18],
  sweep: (s, z, y) => {
    const k = Math.abs(z) / 0.95, atNose = 1 - smooth(0.05, 1.15, s), atTail = smooth(3.7, 4.45, s);
    // Nose: rounded in plan and leaning back below the bumper edge. Tail: lip and lower bumper stand out, lamps sit back.
    const chin = 0.085 * smooth(0.52, 0.12, y) * (1 - smooth(0.05, 0.5, s));
    const back = (0.055 * smooth(0.62, 0.46, y) - 0.05 * smooth(0.36, 0.2, y) - 0.03 * smooth(0.95, 0.84, y)) * smooth(4.3, 4.45, s);
    return 0.42 * Math.pow(k, 1.6) * atNose + chin - 0.2 * Math.pow(k, 2.4) * atTail + back;
  },
  stations: [
    cap(nose, 0.055, 0, 0.4), cap(nose, 0.055, 0.35, 0.4), cap(nose, 0.055, 0.7, 0.4), cap(nose, 0.058, 0.95, 0.4), nose,
    st(0.17, 0.115, [[0.925, 0.16], [0.958, 0.34], [0.962, 0.53], [0.945, 0.66]], [[0.83, 0.765], [0.67, 0.735], [0.52, 0.688], [0.37, 0.668], [0.24, 0.66], [0.12, 0.657], [0, 0.657]]),
    st(0.42, 0.115, [[0.935, 0.16], [0.968, 0.37], [0.974, 0.58], [0.95, 0.76]], [[0.815, 0.895], [0.66, 0.842], [0.52, 0.795], [0.37, 0.785], [0.24, 0.78], [0.12, 0.778], [0, 0.778]]),
    st(0.74, 0.115, [[0.938, 0.16], [0.972, 0.4], [0.98, 0.62], [0.952, 0.81]], [[0.81, 0.957], [0.66, 0.892], [0.52, 0.875], [0.37, 0.872], [0.24, 0.87], [0.12, 0.87], [0, 0.87]]),
    st(1.05, 0.115, [[0.938, 0.16], [0.972, 0.4], [0.98, 0.63], [0.95, 0.82]], [[0.81, 0.978], [0.665, 0.92], [0.53, 0.927], [0.38, 0.93], [0.25, 0.93], [0.12, 0.93], [0, 0.93]]),
    st(1.38, 0.115, [[0.935, 0.155], [0.962, 0.31], [0.94, 0.58], [0.925, 0.77]], [[0.815, 0.96], [0.68, 0.945], [0.55, 0.962], [0.4, 0.968], [0.26, 0.97], [0.12, 0.97], [0, 0.97]]),
    st(1.68, 0.115, [[0.925, 0.15], [0.952, 0.29], [0.888, 0.55], [0.908, 0.755]], [[0.822, 0.932], [0.72, 0.957], [0.615, 0.98], [0.47, 0.99], [0.31, 0.995], [0.15, 0.998], [0, 0.998]]),
    st(1.97, 0.115, [[0.92, 0.15], [0.95, 0.305], [0.872, 0.53], [0.895, 0.765]], [[0.82, 0.918], [0.737, 0.948], [0.695, 1.02], [0.64, 1.1], [0.525, 1.137], [0.27, 1.15], [0, 1.154]]),
    st(2.28, 0.115, [[0.92, 0.15], [0.95, 0.33], [0.868, 0.53], [0.89, 0.78]], [[0.815, 0.917], [0.727, 0.95], [0.672, 1.08], [0.602, 1.208], [0.49, 1.267], [0.25, 1.287], [0, 1.292]]),
    st(2.62, 0.115, [[0.92, 0.15], [0.952, 0.365], [0.872, 0.55], [0.892, 0.795]], [[0.815, 0.922], [0.722, 0.957], [0.655, 1.1], [0.575, 1.245], [0.465, 1.308], [0.25, 1.33], [0, 1.334]]),
    st(2.97, 0.115, [[0.925, 0.155], [0.955, 0.4], [0.9, 0.58], [0.908, 0.81]], [[0.828, 0.934], [0.727, 0.972], [0.655, 1.1], [0.57, 1.23], [0.46, 1.29], [0.25, 1.312], [0, 1.318]]),
    st(3.3, 0.12, [[0.93, 0.16], [0.965, 0.42], [0.95, 0.61], [0.942, 0.82]], [[0.86, 0.952], [0.74, 0.985], [0.65, 1.078], [0.558, 1.185], [0.45, 1.237], [0.24, 1.258], [0, 1.264]]),
    st(3.64, 0.125, [[0.938, 0.17], [0.975, 0.42], [0.982, 0.63], [0.965, 0.83]], [[0.872, 0.972], [0.74, 0.998], [0.63, 1.05], [0.53, 1.112], [0.42, 1.148], [0.22, 1.167], [0, 1.172]]),
    st(3.98, 0.14, [[0.935, 0.2], [0.974, 0.42], [0.98, 0.63], [0.955, 0.82]], [[0.862, 0.962], [0.72, 0.988], [0.59, 1.012], [0.46, 1.035], [0.35, 1.05], [0.18, 1.058], [0, 1.06]]),
    st(4.24, 0.13, [[0.92, 0.23], [0.96, 0.41], [0.963, 0.62], [0.935, 0.8]], [[0.845, 0.928], [0.69, 0.958], [0.55, 0.972], [0.42, 0.98], [0.29, 0.984], [0.14, 0.986], [0, 0.986]]),
    tail, cap(tail, 4.455, 0.96, 0.5), cap(tail, 4.455, 0.7, 0.5), cap(tail, 4.455, 0.35, 0.5), cap(tail, 4.455, 0, 0.5),
  ],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const up = (min: number) => (p: V3): number => min - p[1];

const archF = circle(DIM.axleF, DIM.wheelR + 0.01, 0.412), archR = circle(DIM.axleR, DIM.wheelR + 0.01, 0.418);
const dlo = smoothLoop([S(850, 199), S(905, 142), S(965, 101), S(1030, 80), S(1130, 73), S(1240, 86), S(1335, 109), S(1424, 142), S(1370, 168), S(1235, 188), S(1100, 199), S(970, 206)]);
const quarterCut = (sign: number) => (a: number): number => sign * (a - S(1232, 0)[0]) + 0.016;

export const regions: Region[] = [
  { name: 'arch front', view: 'side', field: archF, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  { name: 'arch rear', view: 'side', field: archR, where: flank(0.55), material: null, inset: [0, 0, -0.05], wall: 'trim', detail: 0.03 },
  // Lamps. The light guides are cut first, the black housing takes what is left.
  { name: 'drl L', view: 'front', field: polygon([F(105, 404), F(121, 404), F(143, 476), F(331, 497), F(328, 516), F(150, 502), F(124, 488)], 0.001), where: front(1), material: 'drl', inset: [0.004, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'drl blade', view: 'front', field: polygon([F(121, 503), F(149, 507), F(133, 645), F(118, 649)], 0.001), where: front(1), material: 'drl', inset: [0.004, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'lamp', view: 'front', field: polygon([F(98, 396), F(200, 414), F(300, 452), F(342, 497), F(334, 522), F(150, 508), F(115, 492)], 0.002), where: front(1), material: 'gloss', inset: [0.03, 0, 0], wall: 'gloss', detail: 0.012 },
  { name: 'corner intake', view: 'front', field: polygon([F(158, 545), F(243, 577), F(184, 714), F(112, 724), F(116, 656), F(138, 650)], 0.004), where: front(1), material: 'mesh', inset: [0.06, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'grille', view: 'front', field: polygon([F(700, 584), F(425, 584), F(388, 612), F(300, 768), F(700, 768)], 0.004), where: front(0.6), material: 'mesh', inset: [0.09, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'grille frame', view: 'front', field: polygon([F(700, 566), F(418, 566), F(372, 598), F(268, 776), F(700, 776)], 0.002), where: front(0.6), material: 'gloss', detail: 0.014 },
  { name: 'lower lip', view: 'front', field: polygon([F(700, 776), F(-40, 776), F(-40, 860), F(700, 860)]), where: front(0.62), material: 'trim', detail: 0.02 },
  // Bonnet vent
  { name: 'bonnet vent', view: 'top', field: polygon([[0.86, -0.1], [0.86, 0.255], [1.36, 0.325], [1.36, -0.1]], 0.006), where: up(0.6), material: 'trim', inset: [0, -0.05, 0], wall: 'gloss', detail: 0.016 },
  // Glass
  { name: 'windscreen', view: 'front', field: polygon([F(700, 246), F(222, 250), F(236, 222), F(272, 152), F(322, 82), F(700, 72)], 0.006), where: box(rear(1.6), front(2.5), up(0.9)), material: 'glass', detail: 0.016 },
  { name: 'windscreen seal', view: 'front', field: polygon([F(700, 252), F(208, 256), F(226, 218), F(264, 146), F(314, 76), F(700, 66)], 0.004), where: box(rear(1.6), front(2.5), up(0.9)), material: 'gloss', detail: 0.016 },
  { name: 'roof panel', view: 'top', field: polygon([[2.2, -0.1], [2.2, 0.47], [2.7, 0.455], [3.16, 0.45], [3.16, -0.1]], 0.004), where: up(1.0), material: 'gloss', detail: 0.02 },
  { name: 'rear glass', view: 'top', field: polygon([[3.2, -0.1], [3.2, 0.425], [3.5, 0.44], [3.86, 0.45], [3.88, -0.1]], 0.012), where: up(1.0), material: 'glass', detail: 0.016 },
  { name: 'rear glass seal', view: 'top', field: polygon([[3.16, -0.1], [3.16, 0.45], [3.5, 0.462], [3.88, 0.472], [3.9, -0.1]], 0.012), where: up(1.0), material: 'gloss', detail: 0.016 },
  { name: 'door glass', view: 'side', field: intersect(polygon(dlo, -0.018), quarterCut(1)), where: box(flank(0.42), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(dlo, -0.03), quarterCut(-1)), where: box(flank(0.42), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.002), where: box(flank(0.42), up(0.88)), material: 'trim', detail: 0.014 },
  { name: 'fender vent', view: 'side', field: polygon([S(620, 314), S(692, 311), S(712, 380), S(738, 465), S(720, 498), S(700, 462), S(650, 368)], 0.003), where: flank(0.7), material: 'trim', inset: [0.02, 0, -0.07], wall: 'trim', detail: 0.012 },
  // Tail
  { name: 'tail light', view: 'front', field: stroke([R(414, 333), R(166, 333), R(151, 406), R(208, 420)], 0.024), where: rear(4), material: 'tail', inset: [-0.004, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'tail bar', view: 'front', field: polygon([R(700, 320), R(162, 316), R(140, 334), R(116, 404), R(124, 428), R(206, 434), R(242, 384), R(700, 382)], 0.003), where: rear(4), material: 'gloss', inset: [-0.022, 0, 0], wall: 'gloss', detail: 0.014 },
  { name: 'plate recess', view: 'front', field: polygon([R(700, 472), R(428, 472), R(398, 566), R(700, 566)], 0.004), where: rear(4), material: 'paint', inset: [-0.014, 0, 0], wall: 'paint', detail: 0.02 },
  // Its outer edge stops 15 cm short of the old one, at the corner's turn, so the dark cut stays on the tail and does not wrap onto the flank
  { name: 'diffuser', view: 'front', field: polygon([R(700, 588), R(236, 588), R(204, 612), R(168, 738), R(150, 758), R(150, 900), R(700, 900)], 0.004), where: rear(4), material: 'trim', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.02 },
];

/** Shut lines: thin dark ribbons laid on the surface. */
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [S(800, 209), S(757, 216), S(733, 250), S(720, 310), S(722, 380), S(738, 465), S(747, 540), S(765, 547), S(950, 540), S(1135, 526), S(1165, 505), S(1200, 440), S(1240, 330), S(1259, 285), S(1256, 245), S(1236, 190)], where: p => p[2] > 0.7 },
  { view: 'top', pts: [[0.33, 0], [0.335, 0.2], [0.36, 0.4], [0.4, 0.5]], where: p => p[1] > 0.55 && p[0] < 2 },
  { view: 'top', pts: [[0.68, 0.875], [0.9, 0.85], [1.2, 0.83], [1.5, 0.8], [1.7, 0.755]], where: p => p[1] > 0.7 && p[0] < 2 },
  { view: 'top', pts: [[3.95, 0], [3.95, 0.52], [4.15, 0.6], [4.36, 0.64]], where: p => p[1] > 0.7 && p[0] > 3, race: true },
  { view: 'side', pts: [S(1620, 316), S(1690, 304), S(1752, 298)], where: p => p[2] > 0.6 },
];


function extras({ put, plate, tube, blob, proj, mid }: Kit): void {
  // Splitter: follows the plan shape of the nose, a thin blade tucked under the bumper 10 cm off the road
  put('trim', plate([[0.035, 0], [0.05, 0.3], [0.155, 0.5], [0.285, 0.72], [0.425, 0.89], [0.52, 0.945], [0.6, 0.945], [0.6, 0]], 'top', 0.1, 0.014, 0.003));
  put('trim', plate([S(212, 580), S(224, 552), S(250, 542), S(250, 585), S(214, 585)], 'side', 0.935, 0.012, 0.002));
  // Side skirt: a slim blade under the sill, level with the floor, rising into the fin in front of the rear wheel
  put('trim', plate([S(580, 574), S(1105, 568), S(1188, 516), S(1330, 514), S(1337, 524), S(1337, 586), S(1300, 588), S(600, 588), S(580, 582)], 'side', 0.905, 0.045, 0.003));
  // Diffuser fins: they stand under the tail, their feet level with the floor
  for (const x of [322, 452]) put('trim', plate([S(1745, 566), S(1812, 498), S(1818, 498), S(1814, 576), S(1745, 578)], 'side', R(x, 0)[0] - 0.005, 0.01, 0.002));
  const ex = [R(552, 664), R(716, 664), R(692, 728), R(578, 728)];
  const frame: V3[] = []; ex.forEach((p, i) => { const n = ex[(i + 1) % 4]; for (const t of [0.08, 0.5, 0.92]) frame.push([4.475, p[1] + (n[1] - p[1]) * t, p[0] + (n[0] - p[0]) * t]); });
  put('chrome', tube(frame, 0.009, true), false);
  // The pipe's hollow: walls running in from the lip to a black end 6 cm down, so it reads as an opening and not a badge
  const mid_ = ex.reduce((a, p) => [a[0] + p[0] / 4, a[1] + p[1] / 4], [0, 0]), deep = ex.map(([z, y]): P2 => [mid_[0] + (z - mid_[0]) * 0.7, mid_[1] + (y - mid_[1]) * 0.6]);
  const wall = new THREE.BufferGeometry(), at = (p: P2, s: number): number[] => [p[0], p[1], s - mid];
  wall.setAttribute('position', new THREE.Float32BufferAttribute(ex.flatMap((p, i) => { const j = (i + 1) % 4; return [at(p, 4.475), at(deep[j], 4.447), at(ex[j], 4.475), at(p, 4.475), at(deep[i], 4.447), at(deep[j], 4.447)].flat(); }), 3)); wall.computeVertexNormals();
  put('cabin', wall, false);
  put('line', plate(deep, 'front', 4.441, 0.006, 0), false);

  // Rear wing: aerofoil blade, rounded end plates round its tips, swan supports that rise from inside the deck to inside the blade
  const foil: P2[] = [[4.04, 1.2], [4.055, 1.222], [4.12, 1.24], [4.22, 1.25], [4.32, 1.263], [4.415, 1.29], [4.412, 1.276], [4.32, 1.235], [4.22, 1.212], [4.12, 1.194], [4.06, 1.19]];
  put('gloss', plate(foil, 'side', -0.8, 1.6, 0.003), false);
  put('gloss', plate([[4.015, 1.2], [4.03, 1.232], [4.14, 1.262], [4.41, 1.312], [4.44, 1.303], [4.438, 1.252], [4.39, 1.222], [4.1, 1.17], [4.035, 1.174]], 'side', 0.79, 0.022));
  put('gloss', plate([[4.09, 0.94], [4.24, 0.93], [4.255, 1.08], [4.31, 1.235], [4.19, 1.225], [4.14, 1.1]], 'side', 0.37, 0.022));

  // Bonnet slats, projector lenses
  for (let i = 0; i < 6; i++) {
    const s = 0.93 + i * 0.075, y = proj.find('top', s, 0.1, p => p[1] > 0.6).p[1];
    put('gloss', plate([[s - 0.03, y - 0.036], [s + 0.03, y - 0.004], [s + 0.034, y - 0.008], [s - 0.026, y - 0.04]], 'side', 0, 0.25 + i * 0.013, 0.001));
  }
  for (const [x, y] of [[168, 438], [262, 462]]) {
    const c = F(x, y), l = proj.find('front', c[0], c[1], p => p[0] < 1);
    put('chrome', blob([l.p[0] + 0.03, c[1], c[0]], [0.03, 0.02, 0.036], 3)); put('lens', blob([l.p[0] + 0.012, c[1], c[0]], [0.022, 0.012, 0.026], 3));
  }
  // Number plate
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, (R(0, 520)[1]), 4.462 - mid); put('plate', pl, false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'wedge' }, handles: [S(1182, 258)], wipers: 2, fuel: [3.75, 0.86, 0.066], repeater: [1.45, 0.72],
  towEye: [0.36, 0.5], reflector: [0.55, 0.74, 0.52],
};
export const design: CarDesign = { id: 'kagero', dim: DIM, body, regions, shutLines, extras, wheel: dressed(wheelParts), detail: KIT };
