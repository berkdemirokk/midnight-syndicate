/**
 * Aerovane Furore: mid-engined V8 berlinetta. Original design, drawn in sheets/furore.svg (400 px per metre).
 *
 * Low nose between tall front wings, cabin forward, a scoop in the door feeding an intake, the engine under glass between
 * two buttresses, one hoop lamp each side in a dark recess. The lamps are a slim blade over a vertical slot. Sizes in metres.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_furore';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { circle, polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, curve, flank, front, grow, guide, housings, loft, pipe, rear, seats, smooth, up, type Guides } from './funke';
import { dressed, type Detail } from './detail';

const DIM = FLEET.furore.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.385 }, { s: DIM.axleR, r: 0.392 }];
const END = 4.49;
const noseLine = guide([[0.1, 0.1], [0.18, 0.04], [0.28, 0.002], [0.38, 0.004], [0.46, 0.045], [0.53, 0.1]]);
const tailLine = guide([[0.12, -0.14], [0.22, -0.04], [0.38, 0.06], [0.55, 0.095], [0.72, 0.075], [0.86, 0.04], [0.96, 0.02]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.52 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.97), 2.5)), 1 / 2)) * (1 - smooth(0.1, 1.3, s));
  const tail = -0.16 * Math.pow(k / 0.98, 3.6) * smooth(3.9, END, s);
  return nose + tail + noseLine(Math.min(y, 0.54)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.95)) * smooth(4.05, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.14], [0.6, 0.108], [2.2, 0.106], [3.7, 0.115], [4.49, 0.22]]),
  roof: guide([[0.02, 0.45], [0.2, 0.53], [0.6, 0.615], [1.1, 0.715], [1.5, 0.795], [1.8, 0.945], [2.1, 1.09], [2.4, 1.178], [2.62, 1.198], [2.9, 1.165], [3.12, 1.04], [3.35, 0.955], [3.8, 0.938], [4.2, 0.928], [4.49, 0.915]]),
  crestY: guide([[0.05, 0.47], [0.25, 0.6], [0.6, 0.73], [1.12, 0.846], [1.6, 0.815], [2.2, 0.79], [2.8, 0.845], [3.3, 0.93], [3.77, 0.978], [4.2, 0.95], [4.49, 0.915]]),
  crestZ: guide([[0, 0.7], [0.5, 0.79], [1.12, 0.835], [2.0, 0.8], [2.8, 0.83], [3.77, 0.855], [4.49, 0.8]]),
  wide: guide([[0, 0.86], [0.5, 0.935], [1.12, 0.955], [1.7, 0.918], [2.4, 0.902], [3.0, 0.928], [3.45, 0.968], [3.77, 0.98], [4.2, 0.965], [4.49, 0.925]]),
  baseZ: guide([[0, 0.44], [0.8, 0.52], [1.5, 0.69], [2.2, 0.72], [2.8, 0.69], [3.3, 0.72], [3.8, 0.69], [4.49, 0.6]]),
  baseY: guide([[0.02, 0.455], [0.2, 0.535], [0.6, 0.66], [1.1, 0.775], [1.5, 0.825], [2.0, 0.862], [2.6, 0.885], [3.0, 0.915], [3.5, 0.95], [4.0, 0.945], [4.49, 0.91]]),
};
/** Buttresses: two ridges that run from the roof rails down to the tail, either side of the low engine deck. */
const lift = (s: number, z: number): number => 0.12 * smooth(2.6, 3.2, s) * (1 - smooth(3.2, 4.35, s)) * Math.exp(-(((z - 0.57) / 0.11) ** 2));
/** Sensual arches: a soft swell over each wheel, no hard edge. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.016 : 0.012) * (1 - smooth(0.1, 0.8, Math.abs(s - c))) * (1 - smooth(0.7, 0.98, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, lift, crease: [3],
  plan: [0.02, 0.09, 0.2, 0.34, 0.52, 0.72, 0.94, 1.14, 1.34, 1.52, 1.68, 1.86, 2.06, 2.28, 2.5, 2.72, 2.92, 3.08, 3.24, 3.44, 3.64, 3.86, 4.06, 4.24, 4.38, END],
  cab: s => smooth(1.2, 1.7, s) * (1 - smooth(2.95, 3.4, s)),
  door: s => smooth(1.6, 2.1, s) * (1 - smooth(2.8, 3.2, s)) * 0.6,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Nose: a light blade on each wing, a vertical slot under its outer end, one wide mouth with a keel.
const blade = mirrorF(stroke([[0.535, 0.522], [0.7, 0.55], [0.855, 0.585]], 0.02));
const bladeBox = mirrorF(polygon([[0.5, 0.49], [0.7, 0.51], [0.875, 0.55], [0.89, 0.615], [0.7, 0.59], [0.5, 0.548]], 0.004));
const slot = mirrorF(polygon([[0.71, 0.49], [0.795, 0.51], [0.77, 0.245], [0.71, 0.235]], 0.012));
const mouth = mirrorF(polygon([[0.022, 0.335], [0.56, 0.34], [0.5, 0.175], [0.022, 0.172]], 0.008));
const windscreen = polygon(smoothLoop(across([[1.47, 0], [1.48, 0.3], [1.54, 0.55], [1.66, 0.665], [1.82, 0.62], [2.05, 0.565], [2.28, 0.53], [2.37, 0.4], [2.4, 0.2], [2.405, 0]], 'top'), 4));
const bulkGlass = polygon(across([[2.99, 0], [2.99, 0.37], [3.24, 0.355], [3.24, 0]], 'top'), 0.008);
const engineGlass = polygon(across([[3.33, 0], [3.33, 0.39], [3.6, 0.38], [4.13, 0.32], [4.13, 0]], 'top'), 0.012);
// Side glass: one door pane under a falling roof line.
const dlo: P2[] = [...curve([[1.6, 0.855], [1.85, 0.985], [2.15, 1.095], [2.45, 1.148], [2.75, 1.13], [2.94, 1.065]]), [3.0, 0.975], ...curve([[3.0, 0.975], [2.6, 0.93], [2.0, 0.882], [1.6, 0.855]]).slice(1, -1)];
// Door scoop: starts flush and deepens to the intake ahead of the rear wheel.
const scoop = polygon(smoothLoop([[2.18, 0.57], [2.5, 0.66], [2.85, 0.73], [3.14, 0.77], [3.17, 0.6], [3.15, 0.44], [2.85, 0.41], [2.5, 0.45]], 5));
const deepen = (p: V3): V3 => [p[0], p[1], p[2] - 0.12 * smooth(2.2, 3.12, p[0])];
const lipUp = (p: V3): V3 => { const t = smooth(4.27, 4.49, p[0]) * (1 - smooth(0.6, 0.78, Math.abs(p[2]))); return [p[0] + 0.02 * t, p[1] + 0.034 * t * t, p[2]]; };
const HOOP: P2 = [0.615, 0.765];
const hoop: Field = (a, b) => Math.abs(Math.hypot(a - HOOP[0], b - HOOP[1]) - 0.074) - 0.011;

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.16, 0.2]),
  { name: 'blade', view: 'front', field: blade, where: front(1.1), material: 'drl', inset: [0.006, 0, 0], detail: 0.006 },
  { name: 'projectors', view: 'front', field: mirrorF((a, b) => Math.min(circle(0.66, 0.53, 0.014)(a, b + 0.0), circle(0.75, 0.55, 0.014)(a, b))), where: front(1.1), material: 'lens', inset: [0.012, 0, 0], detail: 0.006 },
  { name: 'lamp', view: 'front', field: bladeBox, where: front(1.1), material: 'gloss', inset: [0.028, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'slot', view: 'front', field: slot, where: front(0.95), material: 'mesh', inset: [0.06, 0, 0], wall: 'trim', detail: 0.012, tile: 2 },
  { name: 'mouth', view: 'front', field: mouth, where: front(0.8), material: 'mesh', inset: [0.085, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.15, where: front(0.75), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.13, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.12 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.7), front(2.7)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.7), front(2.7)), material: 'gloss', detail: 0.016 },
  { name: 'bulkhead glass', view: 'top', field: bulkGlass, where: box(up(0.8), rear(2.6)), material: 'glass', detail: 0.016 },
  { name: 'bulkhead seal', view: 'top', field: grow(bulkGlass, 0.018), where: box(up(0.8), rear(2.6)), material: 'gloss', detail: 0.016 },
  { name: 'engine glass', view: 'top', field: engineGlass, where: box(up(0.8), rear(3.1)), material: 'glass', detail: 0.016 },
  { name: 'engine seal', view: 'top', field: grow(engineGlass, 0.022), where: box(up(0.8), rear(3.1)), material: 'gloss', detail: 0.016 },
  { name: 'roof panel', view: 'top', field: polygon(across([[2.45, 0], [2.45, 0.46], [2.75, 0.45], [2.92, 0.4], [2.92, 0]], 'top'), 0.01), where: up(1.05), material: 'gloss', detail: 0.02 },
  { name: 'door glass', view: 'side', field: polygon(dlo, -0.014), where: box(flank(0.4), up(0.82)), material: 'glass', detail: 0.012 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.82)), material: 'gloss', detail: 0.012 },
  { name: 'intake', view: 'side', field: polygon(smoothLoop([[3.13, 0.765], [3.235, 0.745], [3.255, 0.6], [3.225, 0.455], [3.13, 0.445], [3.17, 0.6]], 5)), where: flank(0.6), material: 'mesh', warp: deepen, wall: 'gloss', detail: 0.012, tile: 2 },
  { name: 'door scoop', view: 'side', field: scoop, where: flank(0.6), material: 'paint', warp: deepen, wall: 'paint', detail: 0.02 },
  { name: 'sill', view: 'side', field: polygon([[1.56, 0.19], [3.3, 0.19], [3.36, 0.05], [1.5, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  { name: 'lip spoiler', view: 'top', field: polygon(across([[4.24, 0], [4.24, 0.82], [4.8, 0.82], [4.8, 0]], 'top')), where: box(up(0.88), rear(4.2)), material: 'paint', warp: lipUp, wall: 'paint', detail: 0.02 },
  // Tail: the hoops, their centres and the full-width recess that holds them
  { name: 'tail hoop', view: 'front', field: mirrorF(hoop), where: rear(4), material: 'tail', inset: [-0.012, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'hoop centre', view: 'front', field: mirrorF(circle(HOOP[0], HOOP[1], 0.03)), where: rear(4), material: 'chrome', inset: [-0.022, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'pipe bores', view: 'front', field: mirrorF(circle(0.21, 0.54, 0.063)), where: rear(4), material: 'cabin', inset: [-0.09, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'tail recess', view: 'front', field: polygon(across([[0, 0.665], [0.84, 0.668], [0.875, 0.7], [0.87, 0.855], [0.84, 0.868], [0, 0.865]]), 0.006), where: rear(4), material: 'gloss', inset: [-0.04, 0, 0], wall: 'trim', detail: 0.014 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.445], [0.46, 0.445], [0.56, 0.4], [0.8, 0.385], [0.86, 0.32], [0.86, 0.05], [0, 0.05]]), 0.004), where: rear(3.9), material: 'trim', inset: [-0.06, 0, 0], wall: 'gloss', detail: 0.016 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.6, 0.845], [1.55, 0.7], [1.53, 0.45], [1.56, 0.27], [1.66, 0.215], [2.7, 0.215], [2.82, 0.26], [2.9, 0.36], [2.95, 0.42]], where: sideOn },
  { view: 'side', pts: [[3.06, 0.75], [3.05, 0.86], [3.0, 0.965]], where: sideOn },
  { view: 'top', pts: [[0.3, 0], [0.31, 0.25], [0.38, 0.42], [0.55, 0.52], [0.9, 0.57], [1.25, 0.63], [1.45, 0.69]], where: p => p[1] > 0.4 && p[0] < 2 },
  { view: 'front', pts: [[0, 0.57], [0.4, 0.57], [0.78, 0.58]], where: p => p[0] > 4, race: true }, // one half, mirrored
];

/** The V8 seen through the glass: two cam covers with ribs, intake runners and a red plenum. */
function engine({ put, plate, blob, tube, mid, q }: Kit): void {
  put('cabin', plate([[3.28, 0.72], [3.28, 0.8], [4.18, 0.8], [4.18, 0.72]], 'side', -0.46, 0.92, 0), false);
  for (const z of [0.2, -0.2]) {
    put('trim', blob([3.72, 0.825, z], [0.09, 0.04, 0.34], 4), false);
    for (let i = 0; i < 4; i++) put('chrome', tube([[3.5 + i * 0.14, 0.845, z * 0.85], [3.5 + i * 0.14, 0.878, z * 0.45], [3.5 + i * 0.14, 0.882, 0]], 0.02), false);
  }
  put('seat', blob([3.71, 0.87, 0], [0.055, 0.028, 0.27], 4), false);
  if (q === 'hero') put('chrome', blob([4.06, 0.83, 0], [0.12, 0.03, 0.06], 3), false);
}

function extras(k: Kit): void {
  const { put, plate, proj, mid } = k;
  engine(k);
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.88; return [proj.find('front', z, 0.165, p => p[0] < 0.8).p[0] - 0.028, z]; });
  put('trim', plate([...lip, [0.66, 0.93], [0.7, 0.9], [0.71, 0.86], [0.71, 0]], 'top', 0.118, 0.028, 0.003));
  put('trim', plate([[1.55, 0.84], [1.55, 0.905], [2.6, 0.915], [3.25, 0.965], [3.32, 0.84]], 'top', 0.106, 0.016, 0.004));
  housings(k, ARCH, AY, [0.108, 0.115]);
  // Keel in the middle of the mouth
  put('gloss', plate([[0.07, 0.175], [0.08, 0.31], [0.17, 0.31], [0.17, 0.175]], 'side', -0.014, 0.028, 0.003), false);
  // Two large pipes high above the diffuser, six fins below
  const end = proj.find('front', 0.21, 0.54, p => p[0] > 4).p[0] + 0.008;
  for (const s of [1, -1]) pipe(k, end, 0.54, 0.21 * s, 0.064);
  for (const z of [0.11, 0.33, 0.55]) put('gloss', plate([[4.05, 0.13], [4.33, 0.14], [4.44, 0.22], [4.49, 0.41], [4.33, 0.41], [4.05, 0.24]], 'side', z - 0.005, 0.01, 0.0015));
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.765, proj.find('front', 0, 0.765, p => p[0] > 4).p[0] - 0.02 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  driver(k, 2.1, 0.82, -0.36);
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.55, 0.55], [1.66, 0.8], [1.98, 0.82], [2.08, 0.62], [2.1, 0.36], [2.98, 0.34], [3.14, 0.9], [3.2, 0.9], [3.2, 0.32], [1.55, 0.32]], 'side', -0.64, 1.28, 0), false);
  put('cabin', plate([[2.42, 1.11], [2.62, 1.135], [2.86, 1.105], [2.86, 1.075], [2.62, 1.105], [2.44, 1.082]], 'side', -0.38, 0.76, 0), false);
  seats(k, 2.76, 0.36, 'hide', -0.11);
  const sw = new THREE.TorusGeometry(0.165, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.36, 0.82, 2.1 - mid); put('trim', sw, false);
  put('cabin', blob([2.07, 0.81, -0.36], [0.03, 0.05, 0.06], 2.4), false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'wedge' }, handles: [[2.86, 0.86]], wipers: 1, fuel: [3.72, 0.87, 0.064], repeater: [1.55, 0.7],
  towEye: [0.42, 0.42], reflector: [0.6, 0.78, 0.43], pods: [[0.66, 0.53, 0.019, 0.017], [0.75, 0.55, 0.019, 0.017]],
};
export const design: CarDesign = { id: 'furore', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: dressed(wheelParts), detail: KIT };
