/**
 * Valenhall Vesper 55: an open road racer of the fifties. Original design. Sizes in metres.
 *
 * Small, low and round: the wings stand above the deck, the driver sits low behind a wrap-round perspex screen, and one fairing runs
 * from behind the head to the tail. Its own marks: a polished spine on that fairing ending in its own small stop lamp, a wide low
 * six-cornered mouth with two bars, three short slanted vents behind each front wheel.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_vesper';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, flank, front, grow, guide, loft, oval, pipe, rear, smooth, up, type Guides } from './funke';

const DIM = FLEET.vesper.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.355 }, { s: DIM.axleR, r: 0.357 }];
const END = 3.75;
const noseLine = guide([[0.14, 0.1], [0.22, 0.03], [0.32, 0.0], [0.42, 0.01], [0.54, 0.09], [0.66, 0.2]]);
const tailLine = guide([[0.18, -0.14], [0.34, -0.03], [0.5, 0.02], [0.64, 0.0], [0.8, -0.07]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.3 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.76), 2.4)), 1 / 2.2)) * (1 - smooth(0.1, 0.9, s));
  const tail = -0.14 * Math.pow(Math.min(1.05, k / 0.72), 2.6) * smooth(3.1, END, s);
  return nose + tail + noseLine(Math.min(y, 0.66)) * (1 - smooth(0.02, 0.4, s)) + tailLine(Math.min(y, 0.8)) * smooth(3.3, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.22], [0.3, 0.16], [0.7, 0.135], [3.0, 0.135], [3.4, 0.18], [3.75, 0.3]]),
  roof: guide([[0.02, 0.4], [0.2, 0.5], [0.55, 0.64], [1.1, 0.74], [1.8, 0.8], [2.4, 0.79], [2.9, 0.8], [3.35, 0.73], [3.75, 0.58]]),
  crestY: guide([[0.05, 0.42], [0.3, 0.66], [0.7, 0.81], [1.2, 0.75], [1.8, 0.71], [2.4, 0.74], [2.95, 0.84], [3.4, 0.76], [3.75, 0.58]]),
  crestZ: guide([[0, 0.44], [0.3, 0.54], [0.72, 0.6], [1.6, 0.59], [2.3, 0.6], [2.95, 0.62], [3.4, 0.57], [3.75, 0.4]]),
  wide: guide([[0, 0.56], [0.3, 0.69], [0.72, 0.775], [1.55, 0.74], [2.25, 0.735], [2.95, 0.775], [3.4, 0.73], [3.75, 0.56]]),
  baseZ: guide([[0, 0.28], [0.5, 0.38], [1.0, 0.42], [1.8, 0.48], [2.5, 0.47], [3.0, 0.42], [3.75, 0.3]]),
  baseY: guide([[0.02, 0.398], [0.2, 0.495], [0.55, 0.632], [1.1, 0.73], [1.8, 0.792], [2.4, 0.782], [2.9, 0.79], [3.35, 0.722], [3.75, 0.575]]),
};
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.014 : 0.008) * (1 - smooth(0.15, 0.8, Math.abs(s - c))) * (1 - smooth(0.66, 0.9, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, tail: [[0.975, 0.88], [0.86, 0.45], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.19, 0.32, 0.48, 0.66, 0.84, 1.04, 1.26, 1.5, 1.74, 1.96, 2.18, 2.4, 2.62, 2.82, 3.02, 3.22, 3.4, 3.55, 3.66, END],
  cab: () => 0,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
const LAMP: P2 = [0.55, 0.59], R0 = 0.082;
const cover = polygon(oval(LAMP, R0, R0));
const MOUTH: P2[] = across([[0, 0.375], [0.27, 0.368], [0.37, 0.308], [0.27, 0.245], [0, 0.238]]), mouth = polygon(MOUTH, 0.006);
const TAIL: P2 = [0.47, 0.6];
const vents = [0, 1, 2].map(i => stroke([[1.2 + i * 0.085, 0.62], [1.15 + i * 0.085, 0.45]], 0.028));
const deck = mirrorF(polygon([[2.98, 0.09], [3.02, 0.06], [3.38, 0.08], [3.41, 0.11], [3.38, 0.26], [3.02, 0.3], [2.98, 0.27]], 0.012)); // top view (s, z)

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.19, 0.19]).map((r): Region => ({ ...r, where: box(r.where!, flank(0.6)) })),
  { name: 'cover', view: 'front', field: mirrorF(cover), where: front(0.6), material: 'glass', detail: 0.01 },
  { name: 'cover rim', view: 'front', field: mirrorF(grow(cover, 0.011)), where: front(0.6), material: 'chrome', detail: 0.011 },
  { name: 'mouth', view: 'front', field: mouth, where: front(0.55), material: 'mesh', inset: [0.07, 0, 0], wall: 'trim', detail: 0.012, tile: 1.8 },
  { name: 'mouth lip', view: 'front', field: grow(mouth, 0.009), where: front(0.55), material: 'chrome', inset: [-0.006, 0, 0], wall: 'chrome', detail: 0.012 },
  ...vents.map((f, i): Region => ({ name: `vent ${i}`, view: 'side', field: f, where: flank(0.55), material: 'mesh', inset: [0, 0, -0.03], wall: 'trim', detail: 0.009, tile: 2 })),
  { name: 'deck grille', view: 'top', field: deck, where: box(up(0.55), rear(2.9)), material: 'mesh', inset: [0, -0.024, 0], wall: 'chrome', detail: 0.012, tile: 1.5 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.155, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.22 },
  { name: 'lamp hole', view: 'front', field: mirrorF(polygon(oval(TAIL, 0.066, 0.066))), where: rear(3.2), material: 'trim', inset: [-0.028, 0, 0], wall: 'chrome', detail: 0.01 },
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.56], [0.26, 0.56], [0.245, 0.44], [0, 0.44]]), 0.008), where: rear(3.2), material: 'trim', inset: [-0.018, 0, 0], wall: 'paint', detail: 0.016 },
  { name: 'pipe holes', view: 'front', field: mirrorF(polygon(oval([0.31, 0.3], 0.056, 0.05, 2.4))), where: rear(3.1), material: 'cabin', inset: [-0.09, 0, 0], wall: 'trim', detail: 0.01 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.19, where: front(0.6), material: 'trim', detail: 0.02 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.5;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.86, 0.69], [1.8, 0.55], [1.82, 0.34], [1.92, 0.27], [2.45, 0.27], [2.56, 0.34], [2.6, 0.55], [2.58, 0.7]], where: sideOn },
  { view: 'top', pts: [[0.24, 0], [0.245, 0.2], [0.34, 0.32], [0.7, 0.37], [1.2, 0.39], [1.62, 0.42], [1.64, 0]], where: p => p[1] > 0.45 && p[0] < 2, race: true },
  { view: 'top', pts: [[2.9, 0], [2.91, 0.3], [2.96, 0.37], [3.42, 0.34], [3.47, 0.2], [3.48, 0]], where: p => p[1] > 0.55 && p[0] > 2.7, race: true },
];

function extras(k: Kit): void {
  const { put, tube, proj, mid, q } = k, hero = q === 'hero', seg = hero ? 40 : 16;
  ARCH.forEach(({ s, r: ar }) => { // wheel housings, flattened under the wings
    const r = ar + 0.012, a0 = Math.asin((AY - 0.15) / r), low = (g_: THREE.BufferGeometry): THREE.BufferGeometry => { const p = g_.getAttribute('position'); for (let i = 0; i < p.count; i++) p.setY(i, Math.min(0.69, p.getY(i))); g_.computeVertexNormals(); return g_; };
    const c = new THREE.CylinderGeometry(r, r, 0.2, seg, 1, true, 0, Math.PI + a0 * 2); c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.62, AY, s - mid); put('cabin', low(c));
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.53, AY, s - mid); put('cabin', low(d));
  });
  const nose = (z: number, y: number): number => proj.find('front', z, y, p => p[0] < 0.6).p[0];
  const ring = (c: V3, r: number, n = hero ? 24 : 10): V3[] => Array.from({ length: n }, (_, i): V3 => { const t = (i / n) * Math.PI * 2; return [c[0], c[1] + r * Math.sin(t), c[2] + r * Math.cos(t)]; });
  const ball = (c: V3, d: number, r: number): THREE.BufferGeometry => { const s_ = new THREE.SphereGeometry(1, hero ? 24 : 10, hero ? 16 : 7), at = k.w(c); s_.scale(r, r, d); s_.translate(at.x, at.y, at.z); return s_; };
  // Lamps: a bright bowl behind the clear cover, a lens and its chrome ring
  const rim = Array.from({ length: 24 }, (_, i): V3 => { const t = (i / 24) * Math.PI * 2, z = LAMP[0] + R0 * Math.cos(t), y = LAMP[1] + R0 * Math.sin(t); return [nose(z, y) + 0.004, y, z]; });
  const deep = nose(LAMP[0], LAMP[1]) + 0.075;
  const pos: number[] = [];
  rim.forEach((a, i) => { const b = rim[(i + 1) % 24]; for (const p of [a, b, [deep, LAMP[1], LAMP[0]] as V3]) pos.push(...k.w(p).toArray()); });
  const bowl = new THREE.BufferGeometry(); bowl.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); bowl.setIndex([...Array(pos.length / 3).keys()]); bowl.computeVertexNormals(); put('chrome', bowl);
  put('lens', ball([deep - 0.028, LAMP[1], LAMP[0]], 0.022, 0.045));
  put('chrome', tube(ring([deep - 0.03, LAMP[1], LAMP[0]], 0.05), 0.006, true));
  put('drl', tube([-0.9, -0.3, 0.3, 0.9].map((t): V3 => [deep - 0.04, LAMP[1] - 0.047 * Math.cos(t), LAMP[0] + 0.047 * Math.sin(t)]), 0.004));
  // Two bars across the mouth
  for (const y of [0.282, 0.332]) put('chrome', tube([-0.31, -0.2, -0.1, 0, 0.1, 0.2, 0.31].map((z): V3 => [nose(Math.abs(z), y) + 0.02, y, z]), 0.007), false);
  // Slats over the deck grilles
  for (const s of [3.08, 3.16, 3.24, 3.32]) put('chrome', tube([0.08, 0.16, 0.26].map((z): V3 => [s, proj.find('top', s, z, p => p[1] > 0.55 && p[0] > 2.8).p[1] - 0.006, z]), 0.006));
  // The head fairing behind the driver, its polished spine and the small stop lamp at its end
  const Z = -0.27, deckY = (s: number, z: number): number => proj.find('top', s, Math.abs(z), p => p[1] > 0.5 && p[0] > 2).p[1];
  const FAIR: [s: number, wide: number, tall: number][] = [[2.66, 0.14, 0.17], [2.7, 0.165, 0.2], [2.85, 0.155, 0.185], [3.05, 0.125, 0.135], [3.25, 0.09, 0.085], [3.45, 0.05, 0.035], [3.58, 0.015, 0.006]];
  const M = hero ? 18 : 9, rows = FAIR.map(([s, wd, tl]) => Array.from({ length: M + 1 }, (_, i): V3 => { const t = (i / M) * Math.PI, z = Z + wd * Math.cos(t); return [s, deckY(s, z) - 0.012 + (tl + 0.012) * Math.pow(Math.sin(t), 0.8), z]; }));
  const tri: number[] = [], id: number[] = [];
  rows.forEach(r => r.forEach(p => tri.push(...k.w(p).toArray())));
  for (let i = 0; i < rows.length - 1; i++) for (let j = 0; j < M; j++) { const a = i * (M + 1) + j, b = a + M + 1; id.push(a, a + 1, b, a + 1, b + 1, b); }
  const fair = new THREE.BufferGeometry(); fair.setAttribute('position', new THREE.Float32BufferAttribute(tri, 3)); fair.setIndex(id); fair.computeVertexNormals(); put('paint', fair, false);
  const face = [...rows[0], [2.67, deckY(2.67, Z) - 0.012, Z] as V3], fp = face.slice(0, -1).flatMap((p, i) => i ? [face[face.length - 1], face[i - 1], p].flatMap(v => k.w(v).toArray()) : []);
  const cap = new THREE.BufferGeometry(); cap.setAttribute('position', new THREE.Float32BufferAttribute(fp, 3)); cap.setIndex([...Array(fp.length / 3).keys()]); cap.computeVertexNormals(); put('seat', cap, false); // the padded face the head rests against
  const spine = FAIR.slice(1).map(([s, , tl]): V3 => [s, deckY(s, Z) + tl, Z]);
  put('chrome', tube(spine, 0.009), false);
  put('tail', ball([3.6, deckY(3.55, Z) + 0.008, Z], 0.03, 0.022), false);
  // Bullet mirror on the driver's wing, by the screen
  const f = proj.find('top', 1.6, 0.56, p => p[1] > 0.55 && p[0] < 2.1).p;
  put('chrome', tube([[f[0], f[1] - 0.004, -0.56], [f[0] + 0.01, f[1] + 0.07, -0.565]], 0.008), false);
  const m = ball([f[0] + 0.01, f[1] + 0.09, -0.565], 0.055, 0.032); put('chrome', m, false);
  // Quick filler cap on the rear deck
  const c = proj.find('top', 2.84, 0.3, p => p[1] > 0.6 && p[0] > 2.6).p;
  const lid = new THREE.CylinderGeometry(0.055, 0.062, 0.022, seg); lid.translate(0.3, c[1] + 0.008, c[0] - mid); put('chrome', lid, false);
  // Tail: one round lamp a side in its hole, two pipes, the plate
  const tail = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 3.1).p[0];
  put('tail', ball([tail(TAIL[0], TAIL[1]) - 0.022, TAIL[1], TAIL[0]], 0.022, 0.053));
  put('chrome', tube(ring([tail(TAIL[0], TAIL[1]) - 0.006, TAIL[1], TAIL[0]], 0.058), 0.006, true));
  const out = tail(0.31, 0.3);
  for (const z of [0.31, -0.31]) pipe(k, out + 0.03, 0.3, z, 0.036);
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.5, tail(0, 0.5) - 0.01 - mid); put('plate', pl, false);
  // Two leather straps holding the front lid down, each with its buckle
  for (const z of [0.24, -0.24]) {
    const on = (s: number): V3 => [s, proj.find('top', s, Math.abs(z), p => p[1] > 0.4 && p[0] < 1).p[1] + 0.002, z];
    put('seat', tube([0.34, 0.42, 0.5, 0.58].map(on), 0.012), false);
    put('chrome', tube([on(0.45), on(0.48)], 0.018), false);
  }
}

export const design: CarDesign = {
  id: 'vesper', dim: DIM, body, regions, shutLines, extras, ownHousings: true, fineNormals: true, wheel: wheelParts, detail: {},
  open: { rim: [[1.8, 0], [1.82, 0.28], [1.91, 0.46], [2.12, 0.53], [2.42, 0.52], [2.6, 0.45], [2.66, 0.28], [2.67, 0]], floor: 0.27, seat: 2.5, seatZ: 0.27, lip: 'seat', driver: true,
    screen: { foot: [[1.73, 0], [1.75, 0.27], [1.84, 0.46], [2.0, 0.57], [2.2, 0.6]], height: 0.15, lean: 0.07 } },
};
