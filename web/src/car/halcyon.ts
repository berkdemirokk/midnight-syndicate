/**
 * Ravenholt Halcyon: front-mid V8 grand tourer. Original design, drawn in sheets/halcyon.svg (400 px per metre).
 *
 * Very long bonnet with two domes, the cabin over the rear axle, a rounded tail. A wide grille shaped like a shallow
 * smile with fifteen slats, lamps like a folded leaf, two strakes behind each front wheel. No emblem. Sizes in metres.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_halcyon';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, bumperStep, clearOf, curve, flank, front, grow, guide, housings, loft, oval, rear, seats, smooth, up, type Guides } from './funke';
import { dressed, type Detail } from './detail';

const DIM = FLEET.halcyon.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.388 }, { s: DIM.axleR, r: 0.394 }];
const END = 4.67;
const noseLine = guide([[0.1, 0.13], [0.2, 0.06], [0.33, 0.008], [0.46, 0.0], [0.6, 0.04], [0.74, 0.13]]);
const tailLine = guide([[0.14, -0.17], [0.27, -0.045], [0.45, 0.03], [0.62, 0.04], [0.76, 0.0], [0.88, -0.09]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.42 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.96), 2.8)), 1 / 2.2)) * (1 - smooth(0.1, 1.2, s));
  const tail = -0.24 * Math.pow(k / 0.97, 3) * smooth(3.9, END, s);
  return nose + tail + noseLine(Math.min(y, 0.7)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.9)) * smooth(4.15, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.17], [0.55, 0.112], [2.2, 0.11], [3.9, 0.13], [4.67, 0.27]]),
  roof: guide([[0.02, 0.62], [0.2, 0.705], [0.6, 0.78], [1.2, 0.852], [1.8, 0.912], [2.15, 0.95], [2.45, 1.12], [2.75, 1.252], [3.05, 1.29], [3.35, 1.265], [3.65, 1.165], [3.95, 1.03], [4.2, 0.955], [4.45, 0.915], [4.67, 0.83]]),
  crestY: guide([[0.05, 0.6], [0.3, 0.73], [0.93, 0.845], [1.6, 0.855], [2.4, 0.868], [3.0, 0.895], [3.63, 0.955], [4.1, 0.925], [4.67, 0.815]]),
  crestZ: guide([[0, 0.7], [0.5, 0.79], [1.0, 0.825], [2.0, 0.8], [3.0, 0.8], [3.63, 0.835], [4.67, 0.72]]),
  wide: guide([[0, 0.84], [0.5, 0.93], [0.93, 0.945], [1.7, 0.902], [2.4, 0.888], [3.0, 0.918], [3.63, 0.975], [4.2, 0.95], [4.67, 0.86]]),
  baseZ: guide([[0, 0.44], [0.6, 0.5], [1.4, 0.62], [2.15, 0.73], [2.8, 0.715], [3.4, 0.665], [3.9, 0.59], [4.67, 0.5]]),
  baseY: guide([[0.02, 0.615], [0.2, 0.698], [0.6, 0.772], [1.2, 0.842], [1.8, 0.902], [2.15, 0.937], [2.8, 0.958], [3.4, 0.978], [3.9, 0.965], [4.3, 0.915], [4.67, 0.82]]),
};
/** Two power domes along the bonnet. */
const lift = (s: number, z: number): number => 0.024 * smooth(0.25, 1.1, s) * (1 - smooth(1.5, 2.2, s)) * Math.exp(-(((z - 0.27) / 0.12) ** 2));
/** Full hips: a long swell over the rear wheel, a lighter one in front. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.024 : 0.012) * (1 - smooth(0.15, 0.85, Math.abs(s - c))) * (1 - smooth(0.68, 0.96, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, lift, crease: [3], tail: [[0.975, 0.82], [0.87, 0.4], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.2, 0.34, 0.52, 0.72, 0.94, 1.16, 1.38, 1.6, 1.82, 2.04, 2.22, 2.42, 2.62, 2.84, 3.06, 3.26, 3.46, 3.66, 3.86, 4.06, 4.24, 4.42, 4.56, END],
  cab: s => smooth(1.95, 2.45, s) * (1 - smooth(3.6, 4.15, s)),
  door: s => smooth(2.0, 2.45, s) * (1 - smooth(2.95, 3.4, s)) * 0.8,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamps: a leaf, pointed at both ends, with the light running along its fold.
const LEAF: P2[] = [...curve([[0.43, 0.596], [0.54, 0.655], [0.7, 0.702], [0.855, 0.712]]), ...curve([[0.855, 0.712], [0.775, 0.625], [0.62, 0.575], [0.43, 0.596]]).slice(1, -1)];
const leaf = mirrorF(polygon(LEAF, 0.004));
const fold = mirrorF(stroke([[0.455, 0.6], [0.63, 0.648], [0.83, 0.704]], 0.015));
const pods = mirrorF((a, b) => Math.min(polygon(oval([0.625, 0.617], 0.026, 0.015))(a, b), polygon(oval([0.735, 0.643], 0.028, 0.017))(a, b)));
// Grille: a shallow smile. TOP and BOT are its two lips, z against y; the slats use them too.
const TOP: P2[] = [[0, 0.47], [0.2, 0.478], [0.4, 0.503], [0.57, 0.545]], BOT: P2[] = [[0, 0.272], [0.2, 0.28], [0.34, 0.305], [0.5, 0.405], [0.57, 0.545]];
const lipAt = (l: P2[], z: number): number => { let i = 1; while (i < l.length - 1 && z > l[i][0]) i++; const [a, b] = [l[i - 1], l[i]]; return a[1] + ((z - a[0]) / (b[0] - a[0])) * (b[1] - a[1]); };
const grille = polygon(across([...TOP, ...BOT.slice(0, -1).reverse()]), 0.006);
const corner = mirrorF(polygon([[0.64, 0.4], [0.81, 0.45], [0.8, 0.22], [0.62, 0.2]], 0.014));
// Side glass: one long pane under the roof, a small quarter behind the door.
const dlo: P2[] = [...curve([[2.3, 0.962], [2.55, 1.095], [2.82, 1.19], [3.1, 1.225], [3.38, 1.198], [3.6, 1.115], [3.78, 1.025]]), ...curve([[3.78, 1.025], [3.4, 0.99], [2.8, 0.974], [2.3, 0.962]]).slice(1, -1)];
const pillar = (sign: number) => (a: number, b: number): number => sign * (a + (b - 1.0) * 0.3 - 3.36) + 0.022;
const windscreen = polygon(smoothLoop(across([[2.17, 0], [2.18, 0.3], [2.24, 0.53], [2.36, 0.64], [2.5, 0.6], [2.68, 0.555], [2.84, 0.505], [2.89, 0.4], [2.91, 0.2], [2.915, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[3.34, 0], [3.35, 0.26], [3.4, 0.39], [3.54, 0.43], [3.78, 0.42], [3.97, 0.37], [4.01, 0.2], [4.02, 0]], 'top'), 4));
const PIPE: P2 = [0.53, 0.33];
const LAMP: P2[] = [[0.32, 0.73], [0.62, 0.732], [0.875, 0.748], [0.885, 0.822], [0.62, 0.814], [0.32, 0.8]];
const pipeAt = polygon(oval(PIPE, 0.105, 0.044, 3.4));
// Air leaves the rear wheel houses through a slanted outlet at each corner of the bumper, following the round of the haunch
const vent = mirrorF(polygon(smoothLoop([[0.69, 0.585], [0.78, 0.615], [0.845, 0.6], [0.86, 0.5], [0.845, 0.43], [0.78, 0.415], [0.7, 0.43], [0.675, 0.5]], 5)));

const cut: Region[] = ([

  ...archRegions(ARCH, AY, [0.17, 0.2]),
  { name: 'fold', view: 'front', field: fold, where: front(1), material: 'drl', inset: [0.004, 0, 0], detail: 0.006 },
  { name: 'pods', view: 'front', field: pods, where: front(1), material: 'lens', inset: [0.01, 0, 0], wall: 'chrome', detail: 0.006 },
  { name: 'leaf', view: 'front', field: leaf, where: front(1), material: 'gloss', inset: [0.026, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'grille', view: 'front', field: grille, where: front(0.8), material: 'mesh', inset: [0.075, 0, 0], wall: 'trim', detail: 0.012, tile: 1.8 },
  { name: 'grille surround', view: 'front', field: grow(grille, 0.018), where: front(0.8), material: 'chrome', detail: 0.012 },
  { name: 'corner intake', view: 'front', field: corner, where: front(0.85), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.172, where: front(0.7), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.132, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.12 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.85), front(3.1)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.85), front(3.1)), material: 'gloss', detail: 0.016 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.92), rear(3.1)), material: 'glass', detail: 0.016 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.022), where: box(up(0.92), rear(3.1)), material: 'gloss', detail: 0.016 },
  { name: 'door glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(1)(a, b)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'quarter glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(-1)(a, b)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.9)), material: 'gloss', detail: 0.012 },
  { name: 'wing vent', view: 'side', field: polygon([[1.42, 0.45], [1.55, 0.455], [1.68, 0.68], [1.58, 0.69]], 0.014), where: flank(0.7), material: 'mesh', inset: [0, 0, -0.045], wall: 'gloss', detail: 0.01, tile: 2 },
  { name: 'sill', view: 'side', field: polygon([[1.34, 0.152], [3.1, 0.158], [3.3, 0.21], [3.34, 0.05], [1.3, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  // Lamps: a deep bucket with a dark red floor; the light guides stand in it (extras)
  { name: 'tail lamp', view: 'front', field: mirrorF(polygon(LAMP, 0.006)), where: rear(4), material: 'seat', inset: [-0.05, 0, 0], wall: 'gloss', detail: 0.012 },
  { name: 'tail bezel', view: 'front', field: grow(mirrorF(polygon(LAMP, 0.006)), 0.014), where: rear(4), material: 'gloss', detail: 0.012 },
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.65], [0.29, 0.65], [0.262, 0.49], [0, 0.49]]), 0.008), where: rear(4), material: 'trim', inset: [-0.03, 0, 0], wall: 'paint', detail: 0.016 },
  { name: 'pipe bores', view: 'front', field: mirrorF(pipeAt), where: rear(4), material: 'cabin', inset: [-0.1, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'pipe lips', view: 'front', field: mirrorF(grow(pipeAt, 0.017)), where: rear(4), material: 'chrome', inset: [0.012, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.39], [0.36, 0.395], [0.74, 0.385], [0.82, 0.33], [0.82, 0.05], [0, 0.05]]), 0.004), where: rear(3.9), material: 'gloss', inset: [-0.045, 0, 0], wall: 'trim', detail: 0.016 },
  { name: 'rear vent', view: 'front', field: vent, where: rear(4), material: 'mesh', inset: [-0.045, 0, 0], wall: 'gloss', detail: 0.014, tile: 2 },
  { name: 'vent lip', view: 'front', field: grow(vent, 0.01), where: rear(4), material: 'gloss', detail: 0.02 },
] as Region[]).map(r => ({ ...r, exact: true }));
export const regions = bumperStep(cut, ['plate recess', 'pipe bores', 'pipe lips', 'diffuser', 'rear vent', 'vent lip'], z => 0.705 + 0.02 * smooth(0.55, 0.85, z), 4, 0.032, clearOf(4, ARCH, AY));

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[2.26, 0.955], [2.19, 0.82], [2.15, 0.55], [2.17, 0.32], [2.24, 0.235], [2.4, 0.21], [3.05, 0.212], [3.14, 0.28], [3.24, 0.52], [3.31, 0.8], [3.33, 0.98]], where: sideOn },
  { view: 'top', pts: [[0.3, 0], [0.31, 0.28], [0.37, 0.46], [0.55, 0.555], [1.0, 0.615], [1.6, 0.665], [2.1, 0.695]], where: p => p[1] > 0.5 && p[0] < 2.5 },
  { view: 'top', pts: [[4.13, 0], [4.135, 0.36], [4.16, 0.48], [4.28, 0.53], [4.46, 0.53]], where: p => p[1] > 0.8 && p[0] > 3.6, race: true },
  { view: 'front', pts: [[0.31, 0.805], [0.305, 0.76], [0.27, 0.715], [0, 0.712]], where: p => p[0] > 4.1, race: true },
  { view: 'front', pts: [[0, 0.435], [0.5, 0.435], [0.82, 0.45]], where: p => p[0] > 4.1 }, // one half, mirrored
];

function extras(k: Kit): void {
  const { put, plate, tube, proj, mid } = k;
  // Fifteen slats across the grille, set back inside it and bowed a little forward
  for (let i = -7; i <= 7; i++) {
    const z = i * 0.071, a = Math.abs(z), y0 = lipAt(BOT, a) + 0.004, y1 = lipAt(TOP, a) - 0.004;
    put('chrome', tube([0, 0.25, 0.5, 0.75, 1].map((t): V3 => { const y = y0 + (y1 - y0) * t; return [proj.find('front', a, y, p => p[0] < 1).p[0] + 0.056 - 0.016 * Math.sin(Math.PI * t), y, z]; }), 0.004), false);
  }
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.86; return [proj.find('front', z, 0.175, p => p[0] < 0.8).p[0] - 0.022, z]; });
  put('trim', plate([...lip, [0.45, 0.92], [0.52, 0.91], [0.53, 0.86], [0.53, 0]], 'top', 0.13, 0.024, 0.003));
  put('gloss', plate([[1.4, 0.85], [1.45, 0.885], [2.3, 0.89], [3.14, 0.915], [3.2, 0.85]], 'top', 0.108, 0.012, 0.003));
  // Two strakes in each wing vent
  for (const o of [-0.022, 0.028]) put('chrome', tube([0, 0.5, 1].map((t): V3 => { const s = 1.485 + 0.13 * t + o, y = 0.47 + 0.2 * t, h = proj.find('side', s, y, p => p[2] > 0.6); return [s, y, h.p[2] - 0.012]; }), 0.0055));
  housings(k, ARCH, AY, [0.11, 0.115]);
  // A bright strip joins the tail lamps, and fins stand in the diffuser
  const skin = (z: number, y: number): number => proj.find('front', Math.abs(z), y, p => p[0] > 4).p[0];
  put('chrome', tube([-0.3, -0.15, 0, 0.15, 0.3].map((z): V3 => [skin(z, 0.766) + 0.014, 0.766, z]), 0.006), false);
  for (const [y, d, r] of [[0.793, 0.008, 0.01], [0.752, 0.026, 0.0085]]) put('tail', tube([0.35, 0.52, 0.7, 0.845].map((z, i): V3 => { const h = y + i * i * 0.0022; return [skin(z, h) - d, h, z]; }), r));
  put('tail', tube([0.85, 0.862, 0.84].map((z, i): V3 => [skin(z, 0.813 - i * 0.026) - 0.012, 0.813 - i * 0.026, z]), 0.009));
  // Fins standing in the gloss diffuser, and a bright line along its top between the pipes, the lamp strip echoed low down
  // Their feet follow the floor, which climbs towards the corners, so the outer ones do not hang below the bumper
  for (const [z, lo, hi] of [[0.09, 0.222, 0.248], [0.21, 0.222, 0.248], [0.33, 0.228, 0.255], [0.74, 0.242, 0.274]]) { const e = skin(z, 0.3) + 0.032 - 0.045; put('trim', plate([[e - 0.12, 0.37], [e + 0.006, 0.37], [e + 0.012, hi], [e - 0.12, lo]], 'side', z - 0.005, 0.01, 0.0015)); }
  put('chrome', tube([-0.4, -0.2, 0, 0.2, 0.4].map((z): V3 => [skin(z, 0.398) + 0.03, 0.398, z]), 0.0045), false);
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.572, skin(0, 0.572) + 0.012 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  driver(k, 2.76, 0.91, -0.36);
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[2.14, 0.6], [2.28, 0.9], [2.62, 0.93], [2.74, 0.72], [2.76, 0.42], [3.55, 0.4], [3.68, 0.92], [4.06, 0.93], [4.06, 0.4], [2.14, 0.4]], 'side', -0.64, 1.28, 0), false);
  put('cabin', plate([[2.88, 1.175], [3.05, 1.21], [3.22, 1.205], [3.36, 1.17], [3.36, 1.14], [3.22, 1.175], [3.05, 1.18], [2.9, 1.148]], 'side', -0.38, 0.76, 0), false); // headliner
  seats(k, 3.3, 0.36, 'hide', -0.05);
  const sw = new THREE.TorusGeometry(0.17, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.36, 0.91, 2.76 - mid); put('trim', sw, false);
  put('cabin', blob([2.73, 0.9, -0.36], [0.03, 0.05, 0.06], 2.4), false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'wing' }, handles: [[3.12, 0.85]], wipers: 2, fuel: [3.66, 0.87, 0.066], aerial: 3.42, repeater: [1.34, 0.74],
  towEye: [0.34, 0.575], reflector: [0.6, 0.76, 0.64], pods: [[0.625, 0.617, 0.03, 0.019], [0.735, 0.643, 0.032, 0.021]],
};
export const design: CarDesign = { id: 'halcyon', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: dressed(wheelParts), detail: KIT };
