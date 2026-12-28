/**
 * Valenhall Meridian: front-engined V12 grand tourer. Original design, written from the fleet brief without a sheet.
 *
 * Long low bonnet, the cabin set well back, a fastback roof that sweeps down into a short tail whose lid kicks up into a
 * ducktail. Full haunches over the rear wheels, a gill behind each front wheel. Our own marks: a low mouth wider at its foot
 * than at its top, crossed by five bright blades; a slim swept lamp whose light runs along its top and hooks down at the
 * outer end; one thin tail line under the ducktail that drops into an inward hook at each end. No emblem. Sizes in metres.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_meridian';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, bumperStep, clearOf, curve, flank, front, grow, guide, housings, loft, oval, rear, seats, smooth, up, type Guides } from './funke';
import { dressed, type Detail } from './detail';

const DIM = FLEET.meridian.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.392 }, { s: DIM.axleR, r: 0.4 }];
const END = 4.71;
const noseLine = guide([[0.1, 0.14], [0.2, 0.068], [0.33, 0.012], [0.46, 0.0], [0.6, 0.03], [0.73, 0.115]]);
// The tail face leans in under the lid, so the top edge is the furthest back: the ducktail
const tailLine = guide([[0.14, -0.22], [0.27, -0.1], [0.45, -0.045], [0.62, -0.045], [0.76, -0.03], [0.88, 0.012], [0.98, 0.05]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.4 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.96), 2.8)), 1 / 2.2)) * (1 - smooth(0.1, 1.2, s));
  const tail = -0.3 * Math.pow(k / 0.98, 2.6) * smooth(3.9, END, s);
  return nose + tail + noseLine(Math.min(y, 0.7)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.98)) * smooth(4.2, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.17], [0.55, 0.112], [2.2, 0.11], [3.95, 0.13], [4.71, 0.235]]),
  roof: guide([[0.02, 0.62], [0.2, 0.7], [0.6, 0.768], [1.2, 0.835], [1.7, 0.885], [1.98, 0.918], [2.28, 1.075], [2.55, 1.2], [2.82, 1.262], [3.08, 1.275], [3.35, 1.24], [3.65, 1.155], [3.95, 1.062], [4.2, 0.998], [4.42, 0.958], [4.6, 0.968], [4.71, 0.99]]),
  crestY: guide([[0.05, 0.6], [0.3, 0.722], [0.9, 0.832], [1.6, 0.846], [2.4, 0.856], [3.0, 0.882], [3.72, 0.945], [4.2, 0.942], [4.71, 0.94]]),
  crestZ: guide([[0, 0.7], [0.5, 0.79], [0.9, 0.83], [2.0, 0.8], [3.0, 0.818], [3.72, 0.878], [4.3, 0.835], [4.71, 0.73]]),
  wide: guide([[0, 0.84], [0.5, 0.93], [0.9, 0.95], [1.7, 0.905], [2.4, 0.888], [3.0, 0.922], [3.72, 0.982], [4.25, 0.958], [4.71, 0.875]]),
  baseZ: guide([[0, 0.44], [0.6, 0.5], [1.4, 0.62], [1.98, 0.72], [2.6, 0.72], [3.3, 0.665], [3.9, 0.6], [4.71, 0.52]]),
  baseY: guide([[0.02, 0.615], [0.2, 0.695], [0.6, 0.762], [1.2, 0.828], [1.7, 0.878], [1.98, 0.908], [2.6, 0.938], [3.3, 0.952], [3.9, 0.956], [4.3, 0.955], [4.71, 0.968]]),
};
/** A soft spine down the middle of the bonnet. */
const lift = (s: number, z: number): number => 0.018 * smooth(0.3, 1.0, s) * (1 - smooth(1.5, 2.0, s)) * Math.exp(-((z / 0.26) ** 2));
/** Haunches: a long, full swell over the rear wheel, a lighter one in front. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.04 : 0.013) * (1 - smooth(i ? 0.12 : 0.15, i ? 1.0 : 0.8, Math.abs(s - c))) * (1 - smooth(0.66, 0.98, y)), 0);
// The waist line is a true crease, sharp enough to hold a highlight down the whole flank
export const body: BodyDef = { sharp: [6], ...loft({
  g, END, sweep, flare, lift, crease: [3], tail: [[0.98, 0.86], [0.88, 0.4], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.2, 0.34, 0.52, 0.72, 0.94, 1.16, 1.38, 1.6, 1.82, 2.02, 2.22, 2.42, 2.62, 2.84, 3.06, 3.26, 3.46, 3.66, 3.86, 4.06, 4.24, 4.42, 4.58, END],
  cab: s => smooth(1.85, 2.35, s) * (1 - smooth(3.75, 4.3, s)),
  door: s => smooth(1.95, 2.35, s) * (1 - smooth(2.95, 3.35, s)) * 0.8,
}) };

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamp: a slim blade swept up and back; its light runs along the top and hooks down at the outer end.
const LAMP: P2[] = [...curve([[0.45, 0.6], [0.6, 0.608], [0.75, 0.632], [0.864, 0.668]]), ...curve([[0.874, 0.692], [0.8, 0.712], [0.65, 0.68], [0.5, 0.642], [0.45, 0.624]])];
const lamp = mirrorF(polygon(LAMP, 0.004));
const drl = mirrorF(stroke([[0.47, 0.628], [0.62, 0.656], [0.78, 0.689], [0.845, 0.69], [0.856, 0.664]], 0.0058));
const eyes = mirrorF((a, b) => Math.min(polygon(oval([0.6, 0.628], 0.022, 0.011, 4))(a, b), polygon(oval([0.7, 0.648], 0.024, 0.012, 4))(a, b)));
// Mouth: wider at its foot than at its top, the outer corners swept out and down. MTOP and MBOT are its lips, z against y.
const EDGE: P2[] = [[0.47, 0.462], [0.53, 0.4], [0.585, 0.335], [0.58, 0.29], [0.47, 0.258]];
const MTOP: P2[] = [[0, 0.505], [0.22, 0.505], [0.38, 0.494]], MBOT: P2[] = [[0, 0.24], [0.25, 0.244]];
const mouth = polygon(smoothLoop(across([...MTOP, ...EDGE, ...MBOT.slice().reverse()]), 3), 0.006);
const edgeAt = (y: number): number => { // the mouth's half width at height y, read off its outline
  if (y >= EDGE[0][1]) return EDGE[0][0] - (y - EDGE[0][1]) * 3; if (y <= EDGE[4][1]) return EDGE[4][0];
  for (let i = 1; i < EDGE.length; i++) { const [a, b] = [EDGE[i - 1], EDGE[i]]; if ((y - a[1]) * (y - b[1]) <= 0) return a[0] + ((y - a[1]) / (b[1] - a[1])) * (b[0] - a[0]); }
  return 0.55;
};
const corner = mirrorF(polygon([[0.7, 0.4], [0.79, 0.47], [0.8, 0.25], [0.73, 0.23]], 0.012));
// Side glass: one long pane falling with the roof to a sharp tip, a small quarter behind the door.
const dlo: P2[] = [...curve([[2.12, 0.942], [2.36, 1.078], [2.62, 1.178], [2.9, 1.222], [3.18, 1.21], [3.44, 1.142], [3.7, 1.045], [3.92, 0.972]]), ...curve([[3.92, 0.972], [3.5, 0.958], [2.8, 0.948], [2.12, 0.942]]).slice(1, -1)];
const pillar = (sign: number) => (a: number, b: number): number => sign * (a + (b - 1.0) * 0.35 - 3.32) + 0.022;
const windscreen = polygon(smoothLoop(across([[1.98, 0], [1.99, 0.3], [2.04, 0.52], [2.15, 0.64], [2.3, 0.615], [2.5, 0.572], [2.67, 0.52], [2.72, 0.4], [2.74, 0.2], [2.745, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[3.3, 0], [3.31, 0.28], [3.36, 0.42], [3.5, 0.46], [3.78, 0.45], [4.02, 0.39], [4.1, 0.24], [4.12, 0]], 'top'), 4));
// Bonnet vents: a long louvred slot each side of the spine, widening towards the screen
const VA: P2 = [1.07, 0.395], VB: P2 = [1.53, 0.495], VW = (t: number): number => 0.024 + 0.016 * t;
const vdir: P2 = [(VB[0] - VA[0]) / Math.hypot(VB[0] - VA[0], VB[1] - VA[1]), (VB[1] - VA[1]) / Math.hypot(VB[0] - VA[0], VB[1] - VA[1])], vn: P2 = [-vdir[1], vdir[0]];
const vat = (t: number, k: number): P2 => [VA[0] + (VB[0] - VA[0]) * t + vn[0] * k, VA[1] + (VB[1] - VA[1]) * t + vn[1] * k];
const vent = polygon([...[0, 0.25, 0.5, 0.75, 1].map(t => vat(t, VW(t))), ...[1, 0.75, 0.5, 0.25, 0].map(t => vat(t, -VW(t)))], 0.008);
const gill = polygon([[1.37, 0.434], [1.8, 0.492], [1.83, 0.522], [1.4, 0.486]], 0.012);
// Tail: one thin line under the lid, dropping into an inward hook at each end
const TAIL: P2[] = [[0, 0.892], [0.3, 0.893], [0.6, 0.898], [0.79, 0.9], [0.83, 0.88], [0.828, 0.842], [0.805, 0.826]];
const tailBand = mirrorF(stroke(TAIL, 0.024));
const pipeAt = mirrorF((a, b) => Math.min(polygon(oval([0.475, 0.335], 0.04, 0.04))(a, b), polygon(oval([0.58, 0.335], 0.04, 0.04))(a, b)));
// Plate in the middle of the tail face, between the lid band and the bumper
const PLATE: P2[] = [[0, 0.668], [0.262, 0.668], [0.258, 0.553], [0, 0.553]];
// The band under the lid that carries the lamp line is set back a little, so its foot is a step that catches the sky
const lidLine = (z: number): number => 0.772 + 0.036 * smooth(0.5, 0.86, z);
const LID = -0.012, lid = (p: V3): V3 => [p[0] + LID * (1 - smooth(0.8, 0.9, Math.abs(p[2]))) * (1 - smooth(0.9, 0.934, p[1])), p[1], p[2]];


const cut: Region[] = ([
  ...archRegions(ARCH, AY, [0.17, 0.2]),
  { name: 'drl', view: 'front', field: drl, where: front(1), material: 'drl', inset: [0.004, 0, 0], detail: 0.008 },
  { name: 'eyes', view: 'front', field: eyes, where: front(1), material: 'lens', inset: [0.01, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'lamp', view: 'front', field: lamp, where: front(1), material: 'gloss', inset: [0.024, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'mouth', view: 'front', field: mouth, where: front(0.8), material: 'mesh', inset: [0.08, 0, 0], wall: 'trim', detail: 0.012, tile: 1.6 },
  { name: 'mouth surround', view: 'front', field: grow(mouth, 0.016), where: front(0.8), material: 'chrome', detail: 0.012 },
  { name: 'corner intake', view: 'front', field: corner, where: front(0.85), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'bonnet vent', view: 'top', field: vent, where: box(up(0.7), front(1.8)), material: 'mesh', inset: [0, -0.03, 0], wall: 'gloss', detail: 0.012, tile: 2 },
  { name: 'vent lip', view: 'top', field: grow(vent, 0.007), where: box(up(0.7), front(1.8)), material: 'gloss', detail: 0.012 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.172, where: front(0.7), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.132, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.12 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.85), front(2.9)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.85), front(2.9)), material: 'gloss', detail: 0.016 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.92), rear(3.1)), material: 'glass', detail: 0.016 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.022), where: box(up(0.92), rear(3.1)), material: 'gloss', detail: 0.016 },
  { name: 'door glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(1)(a, b)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'quarter glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(-1)(a, b)), where: box(flank(0.4), up(0.9)), material: 'glass', detail: 0.012 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.9)), material: 'gloss', detail: 0.016 },
  { name: 'gill', view: 'side', field: gill, where: flank(0.7), material: 'mesh', inset: [0, 0, -0.04], wall: 'gloss', detail: 0.011, tile: 2 },
  { name: 'sill', view: 'side', field: polygon([[1.33, 0.152], [3.12, 0.158], [3.3, 0.21], [3.34, 0.05], [1.29, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  { name: 'tail band', view: 'front', field: tailBand, where: rear(4.2), material: 'gloss', inset: [-0.016, 0, 0], wall: 'gloss', detail: 0.016 },
  { name: 'plate recess', view: 'front', field: polygon(across(PLATE), 0.01), where: rear(4.3), material: 'trim', inset: [-0.026, 0, 0], wall: 'paint', detail: 0.024 },
  { name: 'pipe bores', view: 'front', field: pipeAt, where: rear(4), material: 'cabin', inset: [-0.1, 0, 0], wall: 'chrome', detail: 0.01 },
  { name: 'pipe lips', view: 'front', field: grow(pipeAt, 0.012), where: rear(4), material: 'chrome', inset: [0.01, 0, 0], wall: 'chrome', detail: 0.01 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.39], [0.4, 0.392], [0.6, 0.392], [0.66, 0.38], [0.69, 0.32], [0.69, 0.05], [0, 0.05]]), 0.012), where: rear(3.9), material: 'gloss', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.014 },
] as Region[]).map(r => ({ ...r, exact: true }));
const stepped = bumperStep(cut, ['pipe bores', 'pipe lips', 'diffuser'], z => 0.5 + 0.13 * smooth(0.42, 0.86, z), 4, 0.03, clearOf(4, ARCH, AY));
const band = stepped.find(r => r.name === 'tail band')!;
export const regions: Region[] = [...stepped.filter(r => r !== band), { ...band, inset: undefined, warp: p => { const q = lid(p); return [q[0] - 0.016, q[1], q[2]]; }, wallFrom: lid },
  { name: 'tail lid', view: 'front', field: (a, b) => lidLine(Math.abs(a)) - b, where: box(rear(4.3), p => p[1] - 0.94, p => Math.abs(p[2]) - 0.91), material: 'paint', warp: lid, wall: 'paint', detail: 0.026, exact: true }];

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[2.14, 0.945], [2.07, 0.82], [2.03, 0.55], [2.05, 0.32], [2.11, 0.235], [2.26, 0.212], [3.02, 0.214], [3.12, 0.28], [3.22, 0.52], [3.29, 0.8], [3.31, 0.96]], where: sideOn },
  { view: 'top', pts: [[0.33, 0], [0.34, 0.26], [0.4, 0.44], [0.56, 0.55], [1.0, 0.615], [1.5, 0.66], [1.92, 0.69]], where: p => p[1] > 0.5 && p[0] < 2.3 },
  { view: 'top', pts: [[4.2, 0], [4.205, 0.36], [4.23, 0.48], [4.34, 0.54], [4.52, 0.55]], where: p => p[1] > 0.85 && p[0] > 3.6, race: true },
  { view: 'front', pts: [[0, 0.435], [0.5, 0.435], [0.82, 0.45]], where: p => p[0] > 4.1 }, // one half, mirrored
];

function extras(k: Kit): void {
  const { put, plate, tube, proj, mid } = k;
  // Five bright blades across the mouth, set back in it, the middle one heaviest
  const face = (z: number, y: number): number => proj.find('front', Math.abs(z), y, p => p[0] < 1).p[0];
  [0.285, 0.33, 0.375, 0.42, 0.465].forEach((y, i) => {
    const e = edgeAt(y) - 0.012, n = 9, pts = Array.from({ length: n }, (_, j): V3 => { const z = -e + (2 * e * j) / (n - 1); return [face(z, y) + 0.05 + 0.012 * (1 - (z / e) ** 2), y, z]; });
    put('chrome', tube(pts, i === 2 ? 0.0062 : 0.0045), false);
  });
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.86; return [proj.find('front', z, 0.175, p => p[0] < 0.8).p[0] - 0.024, z]; });
  put('trim', plate([...lip, [0.45, 0.92], [0.52, 0.91], [0.53, 0.86], [0.53, 0]], 'top', 0.13, 0.024, 0.003));
  put('gloss', plate([[1.36, 0.85], [1.42, 0.888], [2.3, 0.892], [3.1, 0.918], [3.18, 0.85]], 'top', 0.108, 0.012, 0.003));
  // Louvres across each bonnet vent, in the body colour, standing just under the skin
  for (let i = 0; i < 8; i++) {
    const t = 0.08 + (i / 7) * 0.84, ends = [-1, 1].map(k => vat(t, k * (VW(t) - 0.004)));
    put('paint', tube(ends.map(([a, b]): V3 => [a, proj.find('top', a, b, p => p[1] > 0.7 && p[0] < 1.8).p[1] - 0.009, b]), 0.0055));
  }
  // Two blades along the gill
  for (const o of [0, 1]) put('chrome', tube([0, 0.5, 1].map((t): V3 => { const s = 1.4 + 0.4 * t, y = 0.452 + 0.054 * t + o * 0.022, h = proj.find('side', s, y, p => p[2] > 0.6); return [s, y, h.p[2] - 0.01]; }), 0.004));
  // A bright strip under the side glass
  put('chrome', tube([2.16, 2.5, 2.9, 3.3, 3.62, 3.86].map((s): V3 => { const y = 0.944 + (s - 2.16) * 0.012 - 0.016, h = proj.find('side', s, y, p => p[2] > 0.5 && p[1] > 0.85); return [s, y, h.p[2] + 0.002]; }), 0.0045));
  housings(k, ARCH, AY, [0.11, 0.115]);
  // The tail line: a light guide standing in its dark band, following the band's hook at each end
  const skin = (z: number, y: number): number => proj.find('front', Math.abs(z), y, p => p[0] > 4.2).p[0];
  const along = TAIL, lit = (z: number, y: number): number => lid([skin(z, y), y, z])[0] - 0.009, pts: V3[] = [...along.slice(1).reverse().map(([z, y]): V3 => [lit(z, y), y, -z]), ...along.map(([z, y]): V3 => [lit(z, y), y, z])];
  put('tail', tube(pts, 0.0062), false);
  // Diffuser strakes: thin fins standing in the recess, their trailing edges just inside the bumper face
  const back = (z: number, y: number): number => skin(z, y) + 0.03 - 0.01;
  for (const z of [0, 0.12, 0.24, 0.355]) {
    const fin: P2[] = [[back(z, 0.25) - 0.06, 0.245], [back(z, 0.25), 0.25], [back(z, 0.37), 0.37], [back(z, 0.37) - 0.06, 0.37]];
    put('trim', plate(fin, 'side', z - 0.004, 0.008, 0.0015), z > 0);
  }
  // The plate leans with the tail face, sitting a few millimetres proud of its recess floor
  const py = 0.61, lean = Math.atan2(skin(0, py + 0.04) - skin(0, py - 0.04), 0.08), pl = new THREE.PlaneGeometry(0.46, 0.1);
  pl.rotateX(lean); pl.translate(0, py, skin(0, py) - 0.026 + 0.008 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  driver(k, 2.58, 0.91, -0.36);
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.95, 0.6], [2.08, 0.9], [2.44, 0.93], [2.56, 0.72], [2.58, 0.42], [3.45, 0.4], [3.6, 0.9], [4.1, 0.93], [4.1, 0.4], [1.95, 0.4]], 'side', -0.64, 1.28, 0), false);
  put('cabin', plate([[2.76, 1.17], [2.95, 1.21], [3.15, 1.205], [3.32, 1.17], [3.32, 1.14], [3.15, 1.175], [2.95, 1.18], [2.78, 1.143]], 'side', -0.38, 0.76, 0), false); // headliner
  seats(k, 3.13, 0.36, 'hide', -0.05);
  const sw = new THREE.TorusGeometry(0.17, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.36, 0.91, 2.58 - mid); put('trim', sw, false);
  put('cabin', blob([2.55, 0.9, -0.36], [0.03, 0.05, 0.06], 2.4), false);
}

/** Mirrors, handles, wipers and the other small parts: see detail.ts. */
const KIT: Detail = {
  mirror: { shape: 'cup' }, handles: [[3.0, 0.85]], wipers: 2, fuel: [3.72, 0.86, 0.066], aerial: 3.45, repeater: [1.32, 0.74],
  towEye: [0.45, 0.54], reflector: [0.66, 0.8, 0.5], pods: [[0.6, 0.628, 0.025, 0.014], [0.7, 0.648, 0.027, 0.015]],
};
export const design: CarDesign = { id: 'meridian', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: dressed(wheelParts), detail: KIT };
