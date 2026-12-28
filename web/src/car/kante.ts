/**
 * Vexron Kante GT: all-wheel-drive five-door fastback. Original design, drawn in sheets/kante.svg (400 px per metre).
 *
 * Broad and planted, boxed flares over all four wheels. An eight-sided nose frame full of mesh, lamps made of four
 * segments rising like a staircase, a blade behind the rear door, one light bar across the tail. Sizes in metres.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_kante';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, bumperStep, clearOf, curve, flank, front, grow, guide, housings, loft, oval, rear, seats, smooth, up, type Guides } from './funke';
import { dressed, type Detail } from './detail';

const DIM = FLEET.kante.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.398 }, { s: DIM.axleR, r: 0.4 }];
const END = 4.89;
const noseLine = guide([[0.12, 0.09], [0.24, 0.025], [0.4, 0.0], [0.62, 0.006], [0.74, 0.04], [0.82, 0.11]]);
const tailLine = guide([[0.16, -0.15], [0.3, -0.02], [0.55, 0.03], [0.8, 0.025], [0.95, -0.005], [1.08, -0.06]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.3 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.96), 3.4)), 1 / 2.4)) * (1 - smooth(0.1, 1.1, s));
  const tail = -0.18 * Math.pow(k / 0.97, 3.6) * smooth(4.2, END, s);
  return nose + tail + noseLine(Math.min(y, 0.78)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 1.08)) * smooth(4.4, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.18], [0.55, 0.128], [2.4, 0.125], [4.2, 0.15], [4.89, 0.3]]),
  roof: guide([[0.02, 0.68], [0.2, 0.765], [0.6, 0.852], [1.1, 0.93], [1.55, 0.995], [1.9, 1.182], [2.25, 1.338], [2.7, 1.41], [3.15, 1.402], [3.6, 1.325], [4.0, 1.212], [4.35, 1.115], [4.6, 1.078], [4.89, 1.055]]),
  crestY: guide([[0.05, 0.66], [0.3, 0.79], [0.96, 0.9], [1.7, 0.925], [2.5, 0.94], [3.2, 0.962], [3.89, 1.012], [4.4, 1.0], [4.89, 0.97]]),
  crestZ: guide([[0, 0.75], [0.5, 0.82], [1.0, 0.845], [2.0, 0.835], [3.0, 0.838], [3.89, 0.85], [4.89, 0.77]]),
  wide: guide([[0, 0.885], [0.5, 0.938], [0.96, 0.952], [1.7, 0.912], [2.5, 0.905], [3.2, 0.915], [3.89, 0.962], [4.4, 0.945], [4.89, 0.885]]),
  baseZ: guide([[0, 0.5], [0.6, 0.56], [1.1, 0.68], [1.55, 0.76], [2.4, 0.765], [3.2, 0.74], [4.0, 0.66], [4.89, 0.56]]),
  baseY: guide([[0.02, 0.675], [0.2, 0.758], [0.6, 0.845], [1.1, 0.922], [1.55, 0.985], [2.4, 1.022], [3.2, 1.042], [4.0, 1.07], [4.4, 1.062], [4.89, 1.035]]),
};
/** Boxed flares over all four wheels: flat on top, then a quick step back into the flank. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }) => a + 0.038 * (1 - smooth(0.36, 0.56, Math.abs(s - c))) * (1 - smooth(0.78, 0.9, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, crease: [3, 8], tail: [[0.975, 0.84], [0.87, 0.42], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.2, 0.34, 0.52, 0.72, 0.94, 1.14, 1.34, 1.55, 1.78, 2.02, 2.28, 2.54, 2.8, 3.06, 3.3, 3.54, 3.78, 4.02, 4.26, 4.46, 4.64, 4.78, END],
  cab: s => smooth(1.35, 1.9, s) * (1 - smooth(3.9, 4.55, s)),
  door: s => smooth(1.6, 2.0, s) * (1 - smooth(2.9, 3.4, s)) * 0.6,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamps: a slim wedge housing with four segments that climb towards the corner.
const lampBox = mirrorF(polygon([[0.5, 0.592], [0.66, 0.598], [0.875, 0.635], [0.885, 0.736], [0.7, 0.71], [0.505, 0.652]], 0.005));
const STEPS = [0, 1, 2, 3].map(i => mirrorF(polygon([[0.53 + i * 0.082, 0.617 + i * 0.024], [0.6 + i * 0.082, 0.628 + i * 0.024], [0.622 + i * 0.082, 0.645 + i * 0.024], [0.552 + i * 0.082, 0.634 + i * 0.024]], 0.001)));
// The eight-sided frame
const nose = polygon(across([[0, 0.672], [0.33, 0.672], [0.465, 0.575], [0.465, 0.385], [0.33, 0.262], [0, 0.262]]));
const corner = mirrorF(polygon([[0.585, 0.49], [0.84, 0.535], [0.82, 0.22], [0.64, 0.205]], 0.012));
const dlo: P2[] = [...curve([[1.74, 1.01], [2.0, 1.178], [2.35, 1.278], [2.7, 1.318], [3.1, 1.308], [3.45, 1.25], [3.75, 1.165], [3.96, 1.088]]), ...curve([[3.96, 1.088], [3.3, 1.06], [2.5, 1.04], [1.74, 1.01]]).slice(1, -1)];
const glassField = polygon(dlo, -0.016);
// Pillars lean with the fastback: B at 2.66, C at 3.44
const lean = (a: number, b: number): number => a + (b - 1.05) * 0.16;
const panes: Field[] = [(a, b) => lean(a, b) - 2.635, (a, b) => Math.max(2.685 - lean(a, b), lean(a, b) - 3.415), (a, b) => 3.465 - lean(a, b)];
const windscreen = polygon(smoothLoop(across([[1.6, 0], [1.61, 0.32], [1.66, 0.56], [1.76, 0.665], [1.92, 0.635], [2.12, 0.595], [2.3, 0.56], [2.36, 0.44], [2.39, 0.22], [2.395, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[3.4, 0], [3.41, 0.28], [3.46, 0.43], [3.62, 0.47], [3.95, 0.47], [4.2, 0.43], [4.27, 0.25], [4.28, 0]], 'top'), 4));
const PIPE: P2 = [0.57, 0.362];
const pipeAt = polygon(oval(PIPE, 0.108, 0.056, 2.2));

const cut: Region[] = ([

  ...archRegions(ARCH, AY, [0.19, 0.22]),
  ...STEPS.map((f, i): Region => ({ name: `step ${i}`, view: 'front', field: f, where: front(1), material: 'drl', inset: [0.006, 0, 0], detail: 0.01 })),
  { name: 'projectors', view: 'front', field: mirrorF((a, b) => Math.min(polygon(oval([0.7, 0.632], 0.022, 0.011, 3))(a, b), polygon(oval([0.782, 0.655], 0.022, 0.011, 3))(a, b))), where: front(1), material: 'lens', inset: [0.012, 0, 0], detail: 0.006 },
  { name: 'lamp', view: 'front', field: lampBox, where: front(1), material: 'gloss', inset: [0.026, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'nose mesh', view: 'front', field: nose, where: front(0.6), material: 'mesh', inset: [0.07, 0, 0], wall: 'gloss', detail: 0.02, tile: 1.4 },
  { name: 'nose frame', view: 'front', field: grow(nose, 0.02), where: front(0.6), material: 'chrome', inset: [-0.006, 0, 0], wall: 'chrome', detail: 0.018 },
  { name: 'nose surround', view: 'front', field: grow(nose, 0.042), where: front(0.6), material: 'gloss', detail: 0.022 },
  { name: 'corner intake', view: 'front', field: corner, where: front(0.8), material: 'mesh', inset: [0.08, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.19, where: front(0.7), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.148, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.24 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.9), front(2.7)), material: 'glass', detail: 0.022 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.9), front(2.7)), material: 'gloss', detail: 0.022 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(1.02), rear(3.1)), material: 'glass', detail: 0.022 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.022), where: box(up(1.02), rear(3.1)), material: 'gloss', detail: 0.022 },
  ...panes.map((f, i): Region => ({ name: `pane ${i}`, view: 'side', field: (a, b) => Math.max(glassField(a, b), f(a, b)), where: box(flank(0.4), up(0.95)), material: 'glass', detail: 0.02 })),
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.95)), material: 'gloss', detail: 0.018 },
  { name: 'blade', view: 'side', field: polygon([[3.2, 0.34], [3.39, 0.345], [3.52, 0.8], [3.46, 0.815]], 0.006), where: flank(0.6), material: 'gloss', inset: [0, 0, 0.018], wall: 'gloss', detail: 0.01 },
  { name: 'sill', view: 'side', field: polygon([[1.38, 0.195], [3.44, 0.215], [3.5, 0.05], [1.34, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  // Tail: one bar across, stepped blocks at its ends
  { name: 'tail bar', view: 'front', field: polygon(across([[0, 0.89], [0.855, 0.89], [0.86, 0.912], [0, 0.912]])), where: rear(4.3), material: 'tail', inset: [-0.02, 0, 0], wall: 'gloss', detail: 0.007 },
  ...[0, 1, 2].map((i): Region => ({ name: `tail step ${i}`, view: 'front', field: mirrorF(polygon([[0.6 + i * 0.085, 0.838 + i * 0.016], [0.67 + i * 0.085, 0.85 + i * 0.016], [0.678 + i * 0.085, 0.885], [0.61 + i * 0.085, 0.885]], 0.001)), where: rear(4.3), material: 'tail', inset: [-0.026, 0, 0], wall: 'gloss', detail: 0.01 })),
  { name: 'tail housing', view: 'front', field: polygon(across([[0, 0.874], [0.52, 0.874], [0.6, 0.822], [0.855, 0.846], [0.885, 0.928], [0, 0.928]]), 0.006), where: rear(4.3), material: 'seat', inset: [-0.055, 0, 0], wall: 'gloss', detail: 0.03 },
  { name: 'tail bezel', view: 'front', field: grow(polygon(across([[0, 0.874], [0.52, 0.874], [0.6, 0.822], [0.855, 0.846], [0.885, 0.928], [0, 0.928]]), 0.006), 0.016), where: rear(4.3), material: 'gloss', detail: 0.022 },
  { name: 'reflector', view: 'front', field: mirrorF(stroke([[0.62, 0.515], [0.84, 0.522]], 0.022)), where: rear(4.3), material: 'tail', inset: [-0.004, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.76], [0.3, 0.76], [0.27, 0.6], [0, 0.6]]), 0.008), where: rear(4.3), material: 'trim', inset: [-0.03, 0, 0], wall: 'paint', detail: 0.016 },
  { name: 'pipe bores', view: 'front', field: mirrorF(pipeAt), where: rear(4.3), material: 'cabin', inset: [-0.1, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'pipe lips', view: 'front', field: mirrorF(grow(pipeAt, 0.018)), where: rear(4.3), material: 'chrome', inset: [0.012, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'diffuser mesh', view: 'front', field: polygon(across([[0, 0.425], [0.36, 0.425], [0.39, 0.4], [0.39, 0.2], [0, 0.2]]), 0.01), where: rear(4), material: 'mesh', inset: [-0.07, 0, 0], wall: 'gloss', detail: 0.03, tile: 1.4 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.45], [0.4, 0.455], [0.76, 0.445], [0.84, 0.37], [0.84, 0.05], [0, 0.05]]), 0.004), where: rear(4), material: 'gloss', inset: [-0.04, 0, 0], wall: 'trim', detail: 0.03 },
] as Region[]).map(r => ({ ...r, exact: true }));
export const regions = bumperStep(cut, ['plate recess', 'pipe bores', 'pipe lips', 'diffuser mesh', 'diffuser', 'reflector'], z => 0.79 + 0.02 * smooth(0.6, 0.85, z), 4.3, 0.032, clearOf(4.3, ARCH, AY));

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.69, 1.0], [1.62, 0.86], [1.58, 0.55], [1.6, 0.34], [1.68, 0.25], [1.82, 0.235], [2.5, 0.24], [2.62, 0.28], [2.65, 0.5], [2.66, 0.8], [2.66, 1.035]], where: sideOn },
  { view: 'side', pts: [[2.62, 0.25], [3.1, 0.248], [3.22, 0.29], [3.3, 0.45], [3.42, 0.74], [3.47, 0.92], [3.45, 1.055]], where: sideOn },
  { view: 'top', pts: [[0.24, 0], [0.25, 0.32], [0.32, 0.5], [0.52, 0.61], [0.9, 0.66], [1.3, 0.7], [1.55, 0.735]], where: p => p[1] > 0.6 && p[0] < 2 },
  { view: 'top', pts: [[4.5, 0], [4.5, 0.4], [4.46, 0.52], [4.3, 0.565], [3.9, 0.575], [3.55, 0.565], [3.36, 0.47]], where: p => p[1] > 0.9 && p[0] > 3, race: true },
  { view: 'front', pts: [[0.5, 0.868], [0.495, 0.835], [0.45, 0.805], [0, 0.8]], where: p => p[0] > 4.3, race: true },
];

function extras(k: Kit): void {
  const { put, plate, tube, proj, mid } = k;
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.89; return [proj.find('front', z, 0.195, p => p[0] < 0.7).p[0] - 0.022, z]; });
  put('trim', plate([...lip, [0.48, 0.935], [0.54, 0.93], [0.55, 0.88], [0.55, 0]], 'top', 0.147, 0.026, 0.003));
  put('gloss', plate([[1.44, 0.85], [1.5, 0.895], [2.4, 0.9], [3.36, 0.925], [3.42, 0.85]], 'top', 0.14, 0.014, 0.004)); // sill blade
  put('chrome', tube([0, 0.33, 0.66, 1].map((t): V3 => { const s = 3.345 + 0.14 * t, y = 0.37 + 0.43 * t; return [s, y, proj.find('side', s, y, p => p[2] > 0.6).p[2] + 0.021]; }), 0.005)); // bright edge on the blade
  housings(k, ARCH, AY, [0.128, 0.14]);
  // Two blades across the nose mesh, and fins in the diffuser
  for (const y of [0.385, 0.53]) put('gloss', tube([-0.45, -0.3, -0.15, 0, 0.15, 0.3, 0.45].map((z): V3 => [proj.find('front', Math.abs(z), y, p => p[0] < 0.8).p[0] + 0.035, y, z]), 0.009), false);
  const skin = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 4.3).p[0] + 0.032 * (1 - 0.7 * smooth(0.78, 0.92, z)) - 0.04;
  for (const z of [0.13, 0.26, 0.39, 0.76]) { const e = skin(z, 0.36); put('gloss', plate([[e - 0.12, 0.44], [e + 0.006, 0.44], [e + 0.01, 0.29], [e - 0.12, 0.275]], 'side', z - 0.005, 0.012, 0.0015)); }
  // The reflectors joined by a dark line across the bumper: the light bar above echoed low down
  put('gloss', tube([-0.6, -0.4, -0.2, 0, 0.2, 0.4, 0.6].map((z): V3 => [skin(Math.abs(z), 0.514) + 0.04 + 0.002, 0.514, z]), 0.008), false);
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.682, proj.find('front', 0, 0.682, p => p[0] > 4.3).p[0] + 0.01 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  driver(k, 2.2, 0.98, -0.38);
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.6, 0.62], [1.72, 0.94], [2.06, 0.98], [2.18, 0.76], [2.2, 0.44], [3.6, 0.42], [3.75, 0.98], [4.4, 1.0], [4.4, 0.42], [1.6, 0.42]], 'side', -0.66, 1.32, 0), false);
  put('cabin', plate([[2.4, 1.29], [2.7, 1.34], [3.1, 1.33], [3.34, 1.29], [3.34, 1.26], [3.1, 1.3], [2.7, 1.31], [2.42, 1.262]], 'side', -0.42, 0.84, 0), false); // headliner
  seats(k, 2.78, 0.38, 'hide', 0.06);
  seats(k, 3.55, 0.36, 'hide', 0.07);
  const sw = new THREE.TorusGeometry(0.175, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.38, 0.98, 2.2 - mid); put('trim', sw, false);
  put('cabin', blob([2.17, 0.97, -0.38], [0.03, 0.05, 0.06], 2.4), false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'wedge' }, handles: [[2.5, 0.9], [3.24, 0.9]], wipers: 2, fuel: [3.92, 0.9, 0.066], aerial: 3.5, repeater: [1.4, 0.76],
  towEye: [0.45, 0.54], pods: [[0.7, 0.632, 0.026, 0.015], [0.782, 0.655, 0.026, 0.015]],
};
export const design: CarDesign = { id: 'kante', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: dressed(wheelParts), detail: KIT };
