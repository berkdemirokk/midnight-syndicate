/**
 * Bosfor Yakamoz: the locally built family saloon of the nineties. Original design. Sizes in metres.
 *
 * Three boxes: a flat bonnet, an upright glasshouse with thin pillars under a flat roof, a distinct boot. Front engine, rear drive,
 * narrow tyres on small steel wheels with plain caps, a little high on its springs. Black plastic bumpers and a rubbing strip run
 * round it at one height. Its own marks: a grille of two slim bright slats either side of a plain blank plate in body colour;
 * tall rectangular tail lamps each crossed by one dark bar; a black ribbed panel between them across the tail.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_yakamoz';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { intersect, polygon, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import type { Detail } from './detail';
import { driver } from './open';
import { across, archRegions, box, flank, front, grow, housings, loft, pipe, rear, seats, smooth, up, type Guides } from './funke';

const DIM = FLEET.yakamoz.dim, AY = DIM.wheelR + 0.022, ARCH = [{ s: DIM.axleF, r: 0.352 }, { s: DIM.axleR, r: 0.352 }];
const END = 4.25;
/** Straight lines between the knots with their corners eased over `r`: a box wants flats and short bends, which a spline overshoots. */
const lines = (k: P2[], r = 0.05) => {
  const at = (x: number): number => { let i = 0; while (i < k.length - 2 && x > k[i + 1][0]) i++; const [a, ya] = k[i], [b, yb] = k[i + 1]; return ya + ((yb - ya) * (x - a)) / (b - a); };
  return (x: number): number => (at(x - r) + 2 * at(x - r / 2) + 2 * at(x) + 2 * at(x + r / 2) + at(x + r)) / 8;
};
const noseLine = lines([[0.12, 0.09], [0.22, 0.02], [0.3, 0.0], [0.48, 0.0], [0.53, 0.02], [0.64, 0.03], [0.7, 0.045], [0.75, 0.1]], 0.03);
const tailLine = lines([[0.12, -0.1], [0.22, -0.02], [0.3, 0], [0.505, 0], [0.53, -0.024], [0.86, -0.032], [0.94, -0.05], [1.0, -0.1]], 0.03);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.15 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.86), 4)), 1 / 2.4)) * (1 - smooth(0.1, 0.9, s));
  const tail = -0.11 * Math.pow(Math.min(1, k / 0.86), 4.2) * smooth(3.8, END, s);
  return nose + tail + noseLine(Math.min(y, 0.75)) * (1 - smooth(0.02, 0.4, s)) + tailLine(Math.min(y, 1.0)) * smooth(3.9, END, s);
};
const g: Guides = {
  floor: lines([[0, 0.3], [0.2, 0.215], [0.55, 0.182], [3.75, 0.182], [4.0, 0.23], [4.25, 0.32]], 0.1),
  roof: lines([[0, 0.62], [0.04, 0.7], [0.12, 0.75], [0.6, 0.778], [1.0, 0.808], [1.42, 0.85], [2.06, 1.36], [2.26, 1.395], [2.7, 1.405], [2.98, 1.398], [3.12, 1.372], [3.6, 1.0], [3.74, 0.99], [4.12, 0.985], [4.25, 0.955]], 0.05),
  crestY: lines([[0, 0.62], [0.06, 0.69], [0.15, 0.73], [0.6, 0.772], [1.0, 0.808], [1.42, 0.856], [1.66, 0.892], [2.0, 0.9], [3.0, 0.905], [3.6, 0.93], [4.1, 0.95], [4.25, 0.93]], 0.06),
  crestZ: lines([[0, 0.74], [0.3, 0.81], [0.8, 0.825], [2.0, 0.83], [3.5, 0.83], [4.0, 0.82], [4.25, 0.78]], 0.1),
  wide: lines([[0, 0.81], [0.3, 0.85], [0.8, 0.86], [2.0, 0.86], [3.4, 0.86], [3.9, 0.855], [4.25, 0.83]], 0.1),
  baseZ: lines([[0, 0.58], [0.6, 0.64], [1.2, 0.69], [1.55, 0.775], [2.2, 0.78], [3.0, 0.775], [3.4, 0.75], [3.7, 0.7], [4.25, 0.66]], 0.08),
  baseY: lines([[0, 0.63], [0.08, 0.722], [0.2, 0.752], [0.6, 0.776], [1.0, 0.806], [1.4, 0.848], [1.62, 0.945], [2.0, 0.955], [3.0, 0.968], [3.45, 0.975], [3.7, 0.98], [4.1, 0.978], [4.25, 0.95]], 0.05),
};
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }) => a + 0.008 * (1 - smooth(0.3, 0.6, Math.abs(s - c))) * (1 - smooth(0.7, 0.85, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, crease: [3, 8, 10], tail: [[0.975, 0.88], [0.86, 0.45], [0.45, 0], [0, 0]],
  house: [[0.975, 0.3, 0.92], [0.945, 0.62, 0.78], [0.89, 0.87, 0.58], [0.76, 0.975, 0.36], [0.4, 1.0, 0.17]],
  plan: [0.02, 0.08, 0.17, 0.3, 0.45, 0.62, 0.8, 0.98, 1.16, 1.32, 1.46, 1.62, 1.8, 1.98, 2.14, 2.34, 2.56, 2.78, 2.98, 3.14, 3.3, 3.46, 3.62, 3.78, 3.94, 4.06, 4.16, END],
  cab: s => smooth(1.36, 1.86, s) * (1 - smooth(3.14, 3.62, s)),
  door: s => smooth(1.4, 1.7, s) * (1 - smooth(3.0, 3.4, s)),
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Nose: lamps and grille in one black band, the bumper under it
const LAMP: P2[] = [[0.43, 0.532], [0.785, 0.532], [0.79, 0.668], [0.43, 0.668]], lamp = mirrorF(polygon(LAMP, 0.006));
const GRILLE = polygon(across([[0, 0.528], [0.385, 0.528], [0.385, 0.672], [0, 0.672]]), 0.006);
const band = (a: number, b: number): number => Math.min(lamp(a, b), GRILLE(a, b));
const intake = polygon(across([[0, 0.36], [0.4, 0.36], [0.37, 0.29], [0, 0.29]]), 0.01);
// Tail: tall lamps, the ribbed panel between them, the plate on the bumper
const TAIL: P2[] = [[0.567, 0.565], [0.8, 0.565], [0.8, 0.9], [0.567, 0.9]], tailLamp = mirrorF(polygon(TAIL, 0.008));
const ribbed = polygon(across([[0, 0.585], [0.55, 0.585], [0.55, 0.89], [0, 0.89]]), 0.006);
const plateHole = polygon(across([[0, 0.425], [0.255, 0.425], [0.255, 0.315], [0, 0.315]]), 0.006);
// Side glass: a straight belt, thin pillars, the B pillar in black
const DLO: P2[] = [[1.53, 0.972], [1.72, 1.12], [1.92, 1.26], [2.06, 1.328], [2.2, 1.348], [2.9, 1.35], [3.03, 1.33], [3.2, 1.2], [3.38, 1.06], [3.47, 0.99], [3.47, 0.978]];
const dlo = polygon(DLO, 0.006);
const doorCut = (sign: number) => (a: number): number => sign * (a - 2.555) + 0.03;
const windscreen = polygon(across([[1.45, 0], [1.45, 0.6], [1.49, 0.69], [1.58, 0.73], [1.86, 0.69], [2.02, 0.63], [2.07, 0.56], [2.08, 0]], 'top'), 0.03);
const backlight = polygon(across([[3.1, 0], [3.1, 0.55], [3.14, 0.63], [3.3, 0.67], [3.5, 0.7], [3.57, 0.66], [3.59, 0]], 'top'), 0.03);

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.2, 0.2]),
  { name: 'lamp', view: 'front', field: lamp, where: front(0.45), material: 'lens', inset: [0.01, 0, 0], wall: 'trim', detail: 0.01 },
  { name: 'grille', view: 'front', field: GRILLE, where: front(0.45), material: 'mesh', inset: [0.04, 0, 0], wall: 'trim', detail: 0.01, tile: 2 },
  { name: 'band', view: 'front', field: grow(band, 0.012), where: front(0.45), material: 'gloss', detail: 0.01 },
  { name: 'intake', view: 'front', field: intake, where: front(0.4), material: 'mesh', inset: [0.035, 0, 0], wall: 'cabin', detail: 0.012, tile: 2 },
  { name: 'bumper', view: 'front', field: (_, b) => b - 0.5, where: front(0.5), material: 'cabin', detail: 0.02 },
  { name: 'tail lamp', view: 'front', field: tailLamp, where: rear(3.9), material: 'tail', inset: [-0.006, 0, 0], wall: 'trim', detail: 0.01 },
  { name: 'ribbed panel', view: 'front', field: ribbed, where: rear(3.9), material: 'cabin', inset: [-0.008, 0, 0], wall: 'cabin', detail: 0.01 },
  { name: 'plate recess', view: 'front', field: plateHole, where: rear(3.9), material: 'cabin', inset: [-0.014, 0, 0], wall: 'cabin', detail: 0.012 },
  { name: 'rear bumper', view: 'front', field: (_, b) => b - 0.512, where: rear(3.76), material: 'cabin', detail: 0.02 },
  { name: 'rubbing strip', view: 'side', field: stroke([[0.3, 0.472], [4.0, 0.472]], 0.056), where: flank(0.74), material: 'cabin', inset: [0, 0, 0.01], wall: 'cabin', detail: 0.012 },
  { name: 'sill', view: 'side', field: polygon([[1.15, 0.245], [2.95, 0.245], [2.95, 0.05], [1.15, 0.05]], 0.004), where: flank(0.6), material: 'cabin', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.19, g.floor(p[0]) + 0.014), material: 'cabin', detail: 0.22 },
  // Glass
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.85), front(2.25)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.018), where: box(up(0.85), front(2.25)), material: 'gloss', detail: 0.016 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.95), rear(3.0)), material: 'glass', detail: 0.016 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.018), where: box(up(0.95), rear(3.0)), material: 'gloss', detail: 0.016 },
  { name: 'front door glass', view: 'side', field: intersect(polygon(DLO, -0.012), doorCut(1)), where: box(flank(0.5), up(0.92)), material: 'glass', detail: 0.012 },
  { name: 'rear door glass', view: 'side', field: intersect(polygon(DLO, -0.012), doorCut(-1)), where: box(flank(0.5), up(0.92)), material: 'glass', detail: 0.012 },
  { name: 'window frame', view: 'side', field: grow(dlo, 0.008), where: box(flank(0.5), up(0.92)), material: 'gloss', detail: 0.012 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.7;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.56, 0.95], [1.545, 0.62], [1.545, 0.26], [2.9, 0.26], [2.92, 0.46], [2.98, 0.6], [3.1, 0.68], [3.3, 0.75], [3.42, 0.86], [3.46, 0.96]], where: sideOn },
  { view: 'side', pts: [[2.565, 0.95], [2.565, 0.26]], where: sideOn },
  { view: 'top', pts: [[0.115, 0], [0.12, 0.45], [0.16, 0.62], [0.3, 0.7], [1.38, 0.71]], where: p => p[1] > 0.66 && p[0] < 1.6, race: true },
  { view: 'top', pts: [[3.66, 0], [3.66, 0.56], [3.7, 0.64], [3.8, 0.66], [4.0, 0.66], [4.12, 0.66]], where: p => p[1] > 0.95 && p[0] > 3.5, race: true },
  { view: 'front', pts: [[0.66, 0.958], [0.655, 0.945], [0.635, 0.935], [0.6, 0.935], [0.562, 0.933], [0.557, 0.9], [0.557, 0.6], [0.552, 0.565], [0.51, 0.562], [0.25, 0.562], [0, 0.562]], where: p => p[0] > 4.0, race: true }, // the boot lid takes the ribbed panel with it: one half, mirrored
];

function extras(k: Kit): void {
  const { put, plate, tube, proj, mid } = k;
  housings(k, ARCH, AY, [0.182, 0.182]);
  const nose = (z: number, y: number): number => proj.find('front', z, y, p => p[0] < 0.5).p[0];
  const tail = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 3.9).p[0];
  // Grille: two slim bright slats a side, either side of the plain blank plate in body colour
  for (const y of [0.574, 0.626]) for (const sgn of [1, -1]) put('chrome', tube([0.1, 0.2, 0.3, 0.37].map((z): V3 => [nose(z, y) + 0.022, y, z * sgn]), 0.0065), false);
  put('paint', plate(across([[0, 0.548], [0.085, 0.548], [0.095, 0.558], [0.095, 0.642], [0.085, 0.652], [0, 0.652]]), 'front', nose(0, 0.6) + 0.03, 0.03, 0.004), false);
  // Head lamps: a slim divider sets the small outer section apart
  put('chrome', tube([[nose(0.7, 0.54) + 0.006, 0.54, 0.7], [nose(0.7, 0.66) + 0.006, 0.66, 0.7]], 0.004));
  // Tail: a dark bar across each tall lamp, ribs across the panel between them
  put('cabin', tube([0.578, 0.65, 0.72, 0.79].map((z): V3 => [tail(z, 0.735) + 0.002, 0.735, z]), 0.013));
  for (const y of [0.63, 0.68, 0.73, 0.78, 0.83]) put('gloss', tube([-0.53, -0.3, 0, 0.3, 0.53].map((z): V3 => [tail(Math.abs(z), y) + 0.004, y, z]), 0.0055), false);
  // Plate, its lamp, and one plain pipe under the bumper
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.37, tail(0, 0.37) - 0.012 - mid); put('plate', pl, false);
  pipe(k, tail(0.42, 0.25) + 0.02, 0.2, 0.42, 0.026);
  // Flat sill under the doors so the body does not read as a hull underneath
  put('cabin', plate([[1.2, 0.19], [2.95, 0.19], [2.95, 0.205], [1.2, 0.205]], 'side', 0.79, 0.04, 0.002));
}

function cabin(k: Kit): void {
  driver(k, 2.12, 0.96, -0.36);
  const { put, plate, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.55, 0.6], [1.62, 0.95], [2.0, 0.98], [2.1, 0.76], [2.12, 0.45], [3.5, 0.42], [3.55, 0.95], [3.9, 0.98], [3.9, 0.4], [1.55, 0.4]], 'side', -0.72, 1.44, 0), false);
  put('cabin', plate([[2.1, 1.35], [2.95, 1.355], [2.95, 1.33], [2.1, 1.325]], 'side', -0.58, 1.16, 0), false); // headliner
  seats(k, 2.75, 0.36, 'seat', 0.04);
  put('seat', plate([[3.0, 0.6], [3.38, 0.62], [3.42, 0.68], [3.46, 0.92], [3.4, 0.935], [3.32, 0.7], [3.0, 0.7]], 'side', -0.54, 1.08, 0.02), false); // rear bench
  const sw = new THREE.TorusGeometry(0.19, 0.016, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.42); sw.translate(-0.36, 0.96, 2.12 - mid); put('trim', sw, false);
  put('cabin', plate([[3.56, 0.98], [3.58, 1.0], [3.72, 1.0], [3.72, 0.97]], 'side', -0.66, 1.32, 0), false); // parcel shelf
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'cup' }, handles: [[2.42, 0.86], [3.28, 0.86]], wipers: 2, fuel: [3.72, 0.84, 0.06], repeater: [1.12, 0.62],
};
export const design: CarDesign = { id: 'yakamoz', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: wheelParts, detail: KIT };
