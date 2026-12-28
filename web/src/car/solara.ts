/**
 * Ravenholt Solara: a mid-engined open hybrid hypercar. Original design. Sizes in metres.
 *
 * Very wide and low, two seats well forward, two buttresses behind them with a glazed engine bay between, deep side intakes, high pipes,
 * a raised rear blade. Its own marks: each head lamp a thin stroke with one step in it, three rising steps of light a side at the tail.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_solara';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, stroke, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, flank, front, grow, guide, loft, pipe, rear, smooth, up, type Guides } from './funke';

const DIM = FLEET.solara.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.388 }, { s: DIM.axleR, r: 0.392 }];
const END = 4.7;
const noseLine = guide([[0.1, 0.14], [0.2, 0.04], [0.34, 0.0], [0.46, 0.03], [0.6, 0.16]]);
const tailLine = guide([[0.3, -0.16], [0.45, -0.06], [0.65, 0.0], [0.84, 0.02], [0.95, -0.02]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.42 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.98), 2.4)), 1 / 2)) * (1 - smooth(0.1, 1.2, s));
  const tail = -0.1 * Math.pow(Math.min(1.05, k / 0.9), 4) * smooth(4.1, END, s);
  return nose + tail + noseLine(Math.min(y, 0.6)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.95)) * smooth(4.25, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.15], [0.4, 0.105], [1.0, 0.11], [3.8, 0.115], [4.2, 0.2], [4.7, 0.36]]),
  roof: guide([[0.02, 0.36], [0.3, 0.5], [0.8, 0.64], [1.3, 0.75], [1.75, 0.86], [2.2, 0.875], [2.8, 0.89], [3.4, 0.875], [4.0, 0.85], [4.7, 0.83]]),
  crestY: guide([[0.05, 0.37], [0.45, 0.66], [1.05, 0.815], [1.6, 0.765], [2.2, 0.74], [2.9, 0.8], [3.74, 0.935], [4.3, 0.9], [4.7, 0.855]]),
  crestZ: guide([[0, 0.62], [0.5, 0.78], [1.05, 0.83], [1.8, 0.79], [2.6, 0.79], [3.2, 0.82], [3.74, 0.85], [4.7, 0.74]]),
  wide: guide([[0, 0.8], [0.45, 0.95], [1.05, 0.995], [1.8, 0.945], [2.5, 0.935], [3.2, 0.99], [3.74, 1.015], [4.3, 0.985], [4.7, 0.9]]),
  baseZ: guide([[0, 0.45], [1.0, 0.58], [1.75, 0.73], [2.7, 0.72], [3.4, 0.64], [4.7, 0.55]]),
  baseY: guide([[0.02, 0.358], [0.3, 0.495], [0.8, 0.632], [1.3, 0.742], [1.75, 0.852], [2.2, 0.866], [2.8, 0.88], [3.4, 0.865], [4.0, 0.842], [4.7, 0.822]]),
};
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.025 : 0.018) * (1 - smooth(0.3, 0.7, Math.abs(s - c))) * (1 - smooth(0.76, 0.94, y)), 0);
/** The two buttresses: humps standing out of the deck behind the seats and running down to the tail. */
const lift = (s: number, z: number): number => 0.19 * smooth(2.62, 2.86, s) * (1 - smooth(3.05, 4.4, s)) * Math.exp(-(((Math.abs(z) - 0.37) / 0.15) ** 2));
export const body: BodyDef = loft({
  g, END, sweep, flare, lift, crease: [3, 7], tail: [[0.975, 0.88], [0.88, 0.45], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.2, 0.36, 0.56, 0.78, 1.0, 1.22, 1.46, 1.68, 1.9, 2.14, 2.38, 2.6, 2.74, 2.86, 3.02, 3.22, 3.46, 3.7, 3.94, 4.18, 4.4, 4.56, END],
  cab: () => 0,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamps: one thin stroke with a step in it, in a narrow dark slot
const STEP: P2[] = [[0.44, 0.508], [0.6, 0.528], [0.63, 0.558], [0.8, 0.585], [0.875, 0.66]];
const stepLight = mirrorF(stroke(STEP, 0.017)), slot = mirrorF(stroke(STEP, 0.064));
const nostril = mirrorF(polygon(smoothLoop([[0.33, 0.36], [0.62, 0.4], [0.84, 0.44], [0.86, 0.28], [0.7, 0.19], [0.36, 0.19], [0.28, 0.27]], 4)));
const chin = polygon(across([[0, 0.27], [0.22, 0.27], [0.25, 0.185], [0, 0.18]]), 0.008);
const bonnet = mirrorF(polygon(smoothLoop([[0.8, 0.2], [1.05, 0.21], [1.34, 0.27], [1.38, 0.36], [1.2, 0.36], [0.92, 0.29]], 4))); // top view (s, z): two outlets
const intake = polygon(smoothLoop([[2.62, 0.56], [2.95, 0.68], [3.3, 0.76], [3.37, 0.6], [3.32, 0.36], [3.05, 0.31], [2.74, 0.38]], 5));
const tailBay = polygon(across([[0, 0.8], [0.82, 0.8], [0.87, 0.74], [0.8, 0.56], [0, 0.56]]), 0.01);
const bay = polygon(across([[2.92, 0], [2.92, 0.23], [3.9, 0.17], [3.92, 0]], 'top')); // the engine bay between the buttresses
const sunk = (d: number) => (p: V3): V3 => [p[0] - d, p[1], p[2]];

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.16, 0.18]),
  { name: 'step light', view: 'front', field: stepLight, where: front(0.9), material: 'drl', inset: [0.012, 0, 0], detail: 0.007 },
  { name: 'lamp slot', view: 'front', field: slot, where: front(0.9), material: 'gloss', inset: [0.03, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'nostril', view: 'front', field: nostril, where: front(0.8), material: 'mesh', inset: [0.09, 0, 0], wall: 'gloss', detail: 0.013, tile: 1.6 },
  { name: 'chin intake', view: 'front', field: chin, where: front(0.7), material: 'mesh', inset: [0.07, 0, 0], wall: 'gloss', detail: 0.012, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.165, where: front(0.8), material: 'gloss', detail: 0.02 },
  { name: 'outlet', view: 'top', field: bonnet, where: box(up(0.45), front(1.6)), material: 'mesh', inset: [0, -0.035, 0], wall: 'gloss', detail: 0.01, tile: 2 },
  { name: 'side intake', view: 'side', field: intake, where: flank(0.6), material: 'mesh', inset: [0, 0, -0.16], wall: 'gloss', detail: 0.01, tile: 1.6 },
  { name: 'intake rim', view: 'side', field: grow(intake, 0.022), where: flank(0.6), material: 'gloss', inset: [0, 0, -0.012], wall: 'gloss', detail: 0.01 },
  { name: 'sill', view: 'side', field: polygon([[1.46, 0.245], [3.3, 0.245], [3.4, 0.05], [1.4, 0.05]], 0.004), where: flank(0.6), material: 'gloss', detail: 0.02 },
  { name: 'engine bay', view: 'top', field: bay, where: box(up(0.6), rear(2.85)), material: 'trim', inset: [0, -0.09, 0], wall: 'gloss', detail: 0.014 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.135, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.22 },
  { name: 'tail bay', view: 'front', field: tailBay, where: rear(4.2), material: 'mesh', warp: sunk(0.07), wall: 'gloss', detail: 0.014, tile: 1.6 },
  { name: 'valance', view: 'front', field: polygon(across([[0, 0.5], [0.66, 0.5], [0.8, 0.44], [0.86, 0.05], [0, 0.05]]), 0.008), where: rear(4.1), material: 'gloss', inset: [-0.05, 0, 0], wall: 'gloss', detail: 0.018 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.65;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.76, 0.77], [1.66, 0.6], [1.66, 0.38], [1.76, 0.27], [2.2, 0.27], [2.3, 0.3], [2.88, 0.56], [2.8, 0.74]], where: sideOn },
  { view: 'top', pts: [[0.34, 0], [0.35, 0.3], [0.45, 0.5], [0.75, 0.56], [1.2, 0.6], [1.62, 0.66]], where: p => p[1] > 0.4 && p[0] < 2, race: true },
  { view: 'top', pts: [[4.02, 0], [4.04, 0.4], [4.12, 0.6], [4.5, 0.62]], where: p => p[1] > 0.7 && p[0] > 3.8, race: true },
];

function extras(k: Kit): void {
  const { put, plate, tube, proj, mid, q } = k, hero = q === 'hero', seg = hero ? 40 : 16;
  ARCH.forEach(({ s, r: ar }) => {
    const r = ar + 0.012, a0 = Math.asin((AY - 0.135) / r), c = new THREE.CylinderGeometry(r, r, 0.34, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.76, AY, s - mid); put('cabin', c);
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.59, AY, s - mid); put('cabin', d);
  });
  const top = (s: number, z: number): number => proj.find('top', s, Math.abs(z), p => p[1] > 0.5 && p[0] > 2).p[1];
  // The engine under glass: a plenum, its runners and two red cam covers, a pane flush with the deck over them
  const floor = (s: number): number => top(s, 0) - 0.09 + 0.012;
  put('chrome', tube([3.05, 3.4, 3.75].map((s): V3 => [s, floor(s) + 0.035, 0]), 0.034), false);
  for (const z of [0.115, -0.115]) {
    put('seat', tube([3.04, 3.4, 3.72].map((s): V3 => [s, floor(s) + 0.038, z * 1.25]), 0.036), false);
    for (const s of [3.12, 3.28, 3.44, 3.6]) put('chrome', tube([[s, floor(s) + 0.035, 0], [s, floor(s) + 0.062, z * 0.55], [s, floor(s) + 0.035, z]], 0.012), false);
  }
  const pane: number[] = [], pid: number[] = [], N = 8;
  for (let i = 0; i <= N; i++) { const s = 2.93 + (0.96 * i) / N, wd = 0.228 - 0.06 * (i / N); for (const z of [-wd, -wd / 2, 0, wd / 2, wd]) pane.push(...k.w([s, top(s, z) + 0.002, z]).toArray()); if (i) for (let j = 0; j < 4; j++) { const a = (i - 1) * 5 + j, b = a + 5; pid.push(a, b, a + 1, a + 1, b, b + 1); } }
  const glass = new THREE.BufferGeometry(); glass.setAttribute('position', new THREE.Float32BufferAttribute(pane, 3)); glass.setIndex(pid); glass.computeVertexNormals(); put('glass', glass, false);
  for (const s of [3.2, 3.55]) put('gloss', tube([-0.215, -0.1, 0, 0.1, 0.215].map((z): V3 => [s, top(s, z) + 0.004, z * (1 - (s - 2.93) * 0.2)]), 0.006), false);
  // Roll hoop padding on the face of each buttress, behind each head
  for (const z of [0.34, -0.34]) put('gloss', tube([-0.11, -0.05, 0.05, 0.11].map((d): V3 => [2.84, top(2.84, z + d) + 0.006, z + d]), 0.012), false);
  // Projectors in the lamp slots
  const nose = (z: number, y: number): number => proj.find('front', z, y, p => p[0] < 1).p[0];
  for (const [z, y] of [[0.52, 0.486], [0.71, 0.54]] as P2[]) { const b = new THREE.SphereGeometry(1, hero ? 16 : 8, hero ? 10 : 6); b.scale(0.026, 0.016, 0.014); b.translate(z, y, nose(z, y) + 0.026 - mid); put('lens', b); }
  // Splitter round the nose, sill blades
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.95; return [nose(z, 0.17) - 0.03, z]; });
  put('gloss', plate([...lip, [0.62, 1.0], [0.66, 0.95], [0.6, 0]], 'top', 0.11, 0.024, 0.003));
  put('gloss', plate([[1.46, 0.92], [1.5, 0.975], [2.4, 0.95], [3.3, 0.99], [3.34, 0.92]], 'top', 0.11, 0.016, 0.003));
  // Tail: three rising steps of light a side, a thin line joining nothing, two high pipes, the plate
  const face = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 4).p[0];
  for (const [z0, z1, y] of [[0.4, 0.53, 0.66], [0.55, 0.68, 0.7], [0.7, 0.83, 0.74]]) {
    put('tail', tube([z0, (z0 + z1) / 2, z1].map((z): V3 => [face(z, y) - 0.02, y, z]), 0.014));
    put('gloss', tube([z0, z1].map((z): V3 => [face(z, y) - 0.05, y - 0.012, z]), 0.022));
  }
  for (const z of [0.14, -0.14]) pipe(k, face(0.14, 0.7) - 0.005, 0.7, z, 0.066);
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.46, Math.max(face(0, 0.42), face(0, 0.5)) - 0.036 - mid); put('plate', pl, false);
  // Diffuser fins
  for (const z of [0, 0.18, 0.36, 0.54]) for (const s of z ? [1, -1] : [1]) put('gloss', plate([[4.14, 0.135], [4.5, 0.21], [4.66, 0.3], [4.66, 0.37], [4.4, 0.3]], 'side', z * s - 0.007, 0.014, 0.003), false);
  wing(k);
}
/** The raised blade across the tail on two short struts. */
function wing({ put, plate, proj }: Kit): void {
  const y = proj.find('top', 4.35, 0.45, p => p[1] > 0.6 && p[0] > 4).p[1];
  put('gloss', plate([[4.3, y + 0.135], [4.34, y + 0.158], [4.5, y + 0.165], [4.66, y + 0.185], [4.67, y + 0.17], [4.46, y + 0.138]], 'side', -0.8, 1.6, 0.003), false);
  for (const z of [0.8, -0.822]) put('paint', plate([[4.26, y + 0.1], [4.34, y + 0.175], [4.66, y + 0.2], [4.7, y + 0.13], [4.52, y + 0.11]], 'side', z, 0.022, 0.004));
  put('gloss', plate([[4.28, y - 0.03], [4.4, y - 0.03], [4.47, y + 0.15], [4.39, y + 0.15]], 'side', 0.44, 0.03, 0.004));
}

export const design: CarDesign = {
  id: 'solara', dim: DIM, body, regions, shutLines, extras, ownHousings: true, fineNormals: true, wheel: wheelParts, farExtras: k => wing(k),
  detail: { mirror: { shape: 'wedge', foot: [1.82, 0.77] }, handles: [[2.62, 0.68]], fuel: [3.5, 0.86, 0.06], repeater: [1.62, 0.66] },
  open: { rim: [[1.72, 0], [1.74, 0.34], [1.86, 0.58], [2.14, 0.66], [2.55, 0.64], [2.72, 0.52], [2.77, 0.26], [2.78, 0]], floor: 0.25, seat: 2.6, seatZ: 0.34, lip: 'gloss', leather: 'seat', driver: true,
    screen: { foot: [[1.63, 0], [1.66, 0.34], [1.79, 0.62], [2.0, 0.72], [2.25, 0.74]], height: 0.2, lean: 0.17, frame: 'gloss' } },
};
