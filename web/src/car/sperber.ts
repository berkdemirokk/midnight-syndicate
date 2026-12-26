/**
 * Vexron Sperber: mid-engined two-seat sports coupe. Original design, written from the fleet brief without a sheet.
 *
 * Low and compact: a short bonnet between raised front wings, the cabin in the middle, the engine behind the seats under a
 * slatted cover, a tall intake ahead of each rear wheel and wide haunches over the rear axle, a spoiler drawn out of the tail.
 * Our own marks, in the family of the Falke: the lamp ring in three segments round two small projectors in a wide oval;
 * slats that fan out lengthwise in two banks either side of a spine; twin stacked tail bars in a dark recess each side whose
 * upper bar runs round the corner; two vanes standing in each side intake. No emblem. Sizes in metres.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_sperber';
import type { CarDesign, Kit } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, stroke, union, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, bumperStep, curve, flank, front, grow, guide, loft, mirrorArm, pipe, rear, seats, smooth, up, wipers, type Guides } from './funke';

const DIM = FLEET.sperber.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.37 }, { s: DIM.axleR, r: 0.374 }];
const END = 4.32;
const noseLine = guide([[0.1, 0.1], [0.2, 0.035], [0.3, 0.0], [0.4, 0.004], [0.5, 0.05], [0.58, 0.11]]);
// The tail in profile: tucked diffuser, the bumper, a slight tuck under the lamps, then the spoiler lip standing out at the top
const tailLine = guide([[0.12, -0.12], [0.22, -0.03], [0.35, 0.02], [0.5, 0.035], [0.62, 0.03], [0.75, 0.012], [0.85, 0.016], [0.93, 0.03], [0.99, 0.034]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.5 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.95), 2.6)), 1 / 2.1)) * (1 - smooth(0.1, 1.25, s));
  const tail = -0.3 * Math.pow(k / 0.96, 2.7) * smooth(3.7, END, s);
  return nose + tail + noseLine(Math.min(y, 0.58)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.99)) * smooth(3.95, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.135], [0.55, 0.108], [2.2, 0.105], [3.55, 0.114], [4.32, 0.225]]),
  roof: guide([[0.02, 0.5], [0.2, 0.575], [0.5, 0.66], [0.9, 0.742], [1.25, 0.79], [1.45, 0.828], [1.7, 0.975], [1.95, 1.128], [2.15, 1.224], [2.35, 1.262], [2.6, 1.25], [2.85, 1.2], [3.1, 1.125], [3.35, 1.05], [3.6, 0.995], [3.9, 0.972], [4.32, 0.975]]),
  crestY: guide([[0.05, 0.6], [0.25, 0.71], [0.6, 0.778], [0.95, 0.8], [1.3, 0.792], [1.8, 0.772], [2.4, 0.79], [2.9, 0.86], [3.4, 0.94], [3.85, 0.945], [4.32, 0.925]]),
  crestZ: guide([[0, 0.68], [0.5, 0.76], [0.95, 0.79], [1.6, 0.76], [2.4, 0.76], [3.0, 0.8], [3.4, 0.845], [3.9, 0.83], [4.32, 0.77]]),
  wide: guide([[0, 0.85], [0.5, 0.9], [0.94, 0.915], [1.5, 0.882], [2.2, 0.866], [2.8, 0.888], [3.415, 0.942], [3.9, 0.93], [4.32, 0.89]]),
  baseZ: guide([[0, 0.42], [0.6, 0.5], [1.2, 0.64], [1.6, 0.71], [2.3, 0.72], [2.9, 0.69], [3.4, 0.66], [3.9, 0.6], [4.32, 0.55]]),
  baseY: guide([[0.02, 0.52], [0.2, 0.6], [0.6, 0.69], [1.0, 0.752], [1.4, 0.806], [1.7, 0.84], [2.3, 0.865], [2.9, 0.9], [3.4, 0.94], [3.9, 0.952], [4.32, 0.955]]),
};
/** Haunches: a full swell over the rear wheel, a lighter one over the front. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.04 : 0.014) * (1 - smooth(i ? 0.12 : 0.12, i ? 0.85 : 0.7, Math.abs(s - c))) * (1 - smooth(0.66, 0.97, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, crease: [3], tail: [[0.975, 0.86], [0.86, 0.45], [0.45, 0], [0, 0]],
  plan: [0.02, 0.1, 0.22, 0.38, 0.56, 0.76, 0.96, 1.16, 1.36, 1.54, 1.72, 1.92, 2.14, 2.36, 2.58, 2.8, 3.0, 3.2, 3.4, 3.6, 3.8, 3.98, 4.14, END],
  cab: s => smooth(1.2, 1.7, s) * (1 - smooth(3.1, 3.65, s)),
  door: s => smooth(1.5, 1.9, s) * (1 - smooth(2.5, 2.85, s)) * 0.7,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamp: a wide oval in the wing, tipped up at its outer end. Its light is one ring in three segments round two small projectors.
const LAMP: P2 = [0.655, 0.598], TILT = 0.13;
const ovalT = (c: P2, a: number, b: number, n: number, turn: number): P2[] => Array.from({ length: 72 }, (_, i) => {
  const t = (i / 72) * Math.PI * 2, x = a * Math.sign(Math.cos(t)) * Math.abs(Math.cos(t)) ** (2 / n), y = b * Math.sign(Math.sin(t)) * Math.abs(Math.sin(t)) ** (2 / n);
  return [c[0] + x * Math.cos(turn) - y * Math.sin(turn), c[1] + x * Math.sin(turn) + y * Math.cos(turn)] as P2;
});
const lampF = polygon(ovalT(LAMP, 0.122, 0.084, 2.5, TILT), 0.002);
const ringF = union(...[0, 1, 2].map(k => stroke(Array.from({ length: 13 }, (_, i): P2 => {
  const t = ((k * 120 + 14 + (i / 12) * 92) * Math.PI) / 180, x = 0.094 * Math.cos(t), y = 0.061 * Math.sin(t);
  return [LAMP[0] + x * Math.cos(TILT) - y * Math.sin(TILT), LAMP[1] + x * Math.sin(TILT) + y * Math.cos(TILT)];
}), 0.013)));
const at = (x: number, y: number): P2 => [LAMP[0] + x * Math.cos(TILT) - y * Math.sin(TILT), LAMP[1] + x * Math.sin(TILT) + y * Math.cos(TILT)];
const barF = stroke([at(-0.07, 0.004), at(0.07, 0.004)], 0.011);
const projF = polygon(ovalT(at(0, -0.026), 0.045, 0.013, 3, TILT));
const lamp = mirrorF(lampF), ring = mirrorF(union(ringF, barF)), proj = mirrorF(projF);
// Nose: two big corner intakes leaning in, a slim slot between them low down
const cornerIn = mirrorF(polygon(smoothLoop([[0.4, 0.34], [0.6, 0.372], [0.77, 0.43], [0.83, 0.405], [0.82, 0.24], [0.7, 0.188], [0.46, 0.182], [0.38, 0.23]], 5)));
const chinIn = polygon(across([[0, 0.262], [0.26, 0.262], [0.29, 0.235], [0.27, 0.19], [0, 0.188]]), 0.006);
const windscreen = polygon(smoothLoop(across([[1.46, 0], [1.47, 0.3], [1.53, 0.5], [1.65, 0.6], [1.76, 0.612], [1.9, 0.58], [2.08, 0.54], [2.18, 0.46], [2.21, 0.25], [2.215, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[2.96, 0], [2.97, 0.3], [3.01, 0.44], [3.1, 0.49], [3.3, 0.47], [3.42, 0.39], [3.45, 0.2], [3.46, 0]], 'top'), 4));
// Side glass: the door pane under the falling roof, a small quarter behind it that ends in a soft round tip
const dlo: P2[] = [...curve([[1.6, 0.86], [1.82, 0.99], [2.06, 1.11], [2.32, 1.172], [2.6, 1.164], [2.86, 1.105], [3.06, 1.03], [3.17, 0.97]]), ...curve([[3.17, 0.97], [3.12, 0.925], [2.8, 0.9], [2.2, 0.876], [1.6, 0.86]]).slice(1, -1)];
const pillar = (sign: number) => (a: number, b: number): number => sign * (a - (b - 0.9) * 0.18 - 2.74) + 0.018; // leans back with height
// Side intake: a tall D that leans forward, ahead of the rear wheel; a shallow lead-in that deepens into it along the lower door
const intake = polygon(smoothLoop([[2.82, 0.79], [2.95, 0.815], [3.02, 0.74], [3.04, 0.58], [3.0, 0.45], [2.9, 0.42], [2.86, 0.5], [2.83, 0.66]], 5));
const scoop = polygon(smoothLoop([[2.25, 0.52], [2.55, 0.64], [2.84, 0.77], [2.97, 0.62], [2.9, 0.43], [2.6, 0.42], [2.36, 0.46]], 5));
const deepen = (p: V3): V3 => [p[0], p[1], p[2] - 0.1 * smooth(2.35, 2.92, p[0])];
// Engine cover: lengthwise slats in two banks either side of a spine, each fanning out a little as it runs back
const SLATS = [0.1, 0.165, 0.23, 0.295, 0.36];
const slat = (z: number): P2[] => across([[3.62, z - 0.018], [3.62, z + 0.018], [4.02, z + 0.068], [4.02, z + 0.032]].map(([s, w]): P2 => [s, w]), 'top');
const slatF = union(...SLATS.map(z => polygon(slat(z).slice(0, 4), 0.004)), ...SLATS.map(z => polygon(slat(z).slice(4), 0.004)));
const coverF = polygon(across([[3.57, 0.06], [3.57, 0.41], [4.07, 0.46], [4.07, 0.06]], 'top'), 0.012);
// Spoiler: the deck's back edge drawn up into a lip
const lipUp = (p: V3): V3 => { const t = smooth(4.1, 4.34, p[0]) * (1 - smooth(0.6, 0.8, Math.abs(p[2]))); return [p[0] + 0.018 * t, p[1] + 0.03 * t * t, p[2]]; };
// Tail: a dark recess each side holding two stacked bars, the upper one longer and running round the corner
const recess = mirrorF(polygon(smoothLoop([[0.4, 0.835], [0.7, 0.842], [0.89, 0.83], [0.9, 0.79], [0.86, 0.745], [0.6, 0.738], [0.42, 0.76]], 5), 0.004));
const barHi = mirrorF(stroke([[0.44, 0.809], [0.66, 0.816], [0.84, 0.813], [0.9, 0.806]], 0.016));
const barLo = mirrorF(stroke([[0.54, 0.771], [0.7, 0.773], [0.84, 0.769]], 0.013));
const bridge = polygon(across([[0, 0.796], [0.44, 0.799], [0.44, 0.785], [0, 0.782]]), 0.002);
const pipeAt = mirrorF(polygon(ovalT([0.13, 0.26], 0.045, 0.045, 2, 0)));
const outlet = mirrorF(polygon(smoothLoop([[0.66, 0.55], [0.78, 0.57], [0.815, 0.52], [0.8, 0.36], [0.75, 0.31], [0.68, 0.34], [0.65, 0.45]], 5)));

const cut: Region[] = ([
  ...archRegions(ARCH, AY, [0.16, 0.2]),
  { name: 'lamp ring', view: 'front', field: ring, where: front(0.32), material: 'drl', inset: [0.006, 0, 0], detail: 0.008 },
  { name: 'projectors', view: 'front', field: proj, where: front(0.32), material: 'lens', inset: [0.01, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'lamp', view: 'front', field: lamp, where: front(0.32), material: 'gloss', inset: [0.008, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'lamp gap', view: 'front', field: grow(lamp, 0.0045), where: front(0.32), material: 'line', detail: 0.012 },
  { name: 'corner intake', view: 'front', field: cornerIn, where: front(0.75), material: 'mesh', inset: [0.075, 0, 0], wall: 'trim', detail: 0.012, tile: 2 },
  { name: 'chin intake', view: 'front', field: chinIn, where: front(0.6), material: 'mesh', inset: [0.06, 0, 0], wall: 'trim', detail: 0.012, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.15, where: front(0.7), material: 'trim', detail: 0.02 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.13, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.12 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.75), front(2.6)), material: 'glass', detail: 0.02 },
  { name: 'screen seal', view: 'top', field: grow(windscreen, 0.02), where: box(up(0.75), front(2.6)), material: 'gloss', detail: 0.02 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.9), rear(2.7)), material: 'glass', detail: 0.02 },
  { name: 'rear seal', view: 'top', field: grow(backlight, 0.02), where: box(up(0.9), rear(2.7)), material: 'gloss', detail: 0.02 },
  { name: 'slats', view: 'top', field: slatF, where: box(up(0.85), rear(3.5)), material: 'trim', inset: [0, -0.028, 0], wall: 'gloss', detail: 0.014 },
  { name: 'cover', view: 'top', field: coverF, where: box(up(0.85), rear(3.5)), material: 'paint', inset: [0, -0.008, 0], wall: 'gloss', detail: 0.016 },
  { name: 'lip spoiler', view: 'top', field: polygon(across([[4.1, 0], [4.1, 0.86], [4.6, 0.86], [4.6, 0]], 'top')), where: box(up(0.85), rear(4.05)), material: 'paint', warp: lipUp, wall: 'paint', detail: 0.02 },
  { name: 'door glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(1)(a, b)), where: box(flank(0.4), up(0.8)), material: 'glass', detail: 0.016 },
  { name: 'quarter glass', view: 'side', field: (a, b) => Math.max(polygon(dlo, -0.014)(a, b), pillar(-1)(a, b)), where: box(flank(0.4), up(0.8)), material: 'glass', detail: 0.016 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.004), where: box(flank(0.4), up(0.8)), material: 'gloss', detail: 0.016 },
  { name: 'intake', view: 'side', field: intake, where: flank(0.6), material: 'mesh', warp: deepen, wall: 'gloss', detail: 0.012, tile: 2 },
  { name: 'door scoop', view: 'side', field: scoop, where: flank(0.6), material: 'paint', warp: deepen, wall: 'paint', detail: 0.02 },
  { name: 'sill', view: 'side', field: polygon([[1.33, 0.18], [2.95, 0.182], [3.06, 0.05], [1.28, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  { name: 'tail bar hi', view: 'front', field: barHi, where: rear(3.9), material: 'tail', inset: [-0.006, 0, 0], wall: 'gloss', detail: 0.009 },
  { name: 'tail bar lo', view: 'front', field: barLo, where: rear(3.9), material: 'tail', inset: [-0.006, 0, 0], wall: 'gloss', detail: 0.009 },
  { name: 'tail bridge', view: 'front', field: bridge, where: rear(4.0), material: 'gloss', inset: [-0.014, 0, 0], wall: 'trim', detail: 0.012 },
  { name: 'tail recess', view: 'front', field: recess, where: rear(3.9), material: 'gloss', inset: [-0.022, 0, 0], wall: 'trim', detail: 0.01 },
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.61], [0.28, 0.61], [0.258, 0.465], [0, 0.465]]), 0.008), where: rear(3.9), material: 'trim', inset: [-0.026, 0, 0], wall: 'paint', detail: 0.016 },
  { name: 'pipe bores', view: 'front', field: pipeAt, where: rear(3.9), material: 'cabin', inset: [-0.1, 0, 0], wall: 'chrome', detail: 0.008 },
  { name: 'outlet', view: 'front', field: outlet, where: rear(3.85), material: 'mesh', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.01, tile: 2 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.31], [0.3, 0.315], [0.5, 0.3], [0.66, 0.255], [0.74, 0.2], [0.8, 0.05], [0, 0.05]]), 0.004), where: rear(3.85), material: 'trim', inset: [-0.045, 0, 0], wall: 'gloss', detail: 0.014 },
] as Region[]).map(r => ({ ...r, exact: true }));
export const regions = bumperStep(cut, ['plate recess', 'pipe bores', 'diffuser', 'outlet'], z => 0.66 + 0.05 * smooth(0.4, 0.8, z), 4.12, 0.03);

const sideOn = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.62, 0.86], [1.57, 0.72], [1.55, 0.5], [1.57, 0.3], [1.63, 0.22], [1.75, 0.2], [2.55, 0.2], [2.64, 0.24], [2.7, 0.36], [2.73, 0.52], [2.74, 0.7], [2.73, 0.86], [2.71, 0.9]], where: sideOn },
  { view: 'top', pts: [[0.24, 0], [0.25, 0.22], [0.3, 0.38], [0.42, 0.47], [0.7, 0.52], [1.05, 0.57], [1.33, 0.62]], where: p => p[1] > 0.45 && p[0] < 1.8 },
  { view: 'top', pts: [[3.52, 0], [3.52, 0.44], [3.56, 0.5], [3.7, 0.53], [4.0, 0.56], [4.18, 0.57]], where: p => p[1] > 0.85 && p[0] > 3.3, race: true },
  { view: 'front', pts: [[-0.86, 0.7], [-0.5, 0.69], [0, 0.69], [0.5, 0.69], [0.86, 0.7]], where: p => p[0] > 3.9 },
];

function extras(k: Kit): void {
  const { put, plate, blob, tube, proj: pj, mid } = k;
  // Splitter following the plan of the nose
  const lip = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.86; return [pj.find('front', z, 0.165, p => p[0] < 0.7).p[0] - 0.024, z]; });
  put('trim', plate([...lip, [0.5, 0.9], [0.56, 0.9], [0.57, 0.86], [0.57, 0]], 'top', 0.118, 0.026, 0.003));
  put('trim', plate([[1.36, 0.85], [1.36, 0.895], [2.3, 0.9], [2.95, 0.925], [3.02, 0.85]], 'top', 0.106, 0.014, 0.003)); // side blade
  // A body-colour fin standing in each corner intake
  put('paint', plate([[0.19, 0.18], [0.15, 0.38], [0.2, 0.39], [0.25, 0.19]], 'side', 0.62, 0.014, 0.004));
  // Two vanes standing in each side intake
  for (const ds of [0.05, 0.11]) put('gloss', tube([0.46, 0.6, 0.74].map((y): V3 => { const s = 2.82 + ds + (0.74 - y) * 0.08, h = pj.find('side', s, y, p => p[2] > 0.5); return [s, y, h.p[2] - 0.004]; }), 0.006));
  // Wheel housings above the floor, narrower than the shared ones so their tops stay under the low bonnet
  ARCH.forEach(({ s, r: ar }, i) => {
    const seg = k.q === 'hero' ? 40 : 20, r = ar + 0.004, a0 = Math.asin((AY - [0.105, 0.115][i]) / r), c = new THREE.CylinderGeometry(r, r, 0.27, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.765, AY, s - mid); put('cabin', c);
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.632, AY, s - mid); put('cabin', d);
    const e = new THREE.CircleGeometry(0.29, seg); e.rotateY(Math.PI / 2); e.translate(0.6, AY, s - mid); put('cabin', e);
  });
  mirrorArm(k, [1.8, 0.985, 0.93], [1.72, 0.89, 0.775]);
  wipers(k, [[[1.64, 0.46], [1.57, 0.28], [1.535, 0.06]], [[1.545, -0.02], [1.565, -0.22], [1.61, -0.42]]]);
  const h = pj.find('side', 2.5, 0.8, p => p[2] > 0.7); put('paint', blob([h.p[0], h.p[1], h.p[2] + 0.001], [0.085, 0.012, 0.01], 3));
  // A spine down the engine cover between the two banks of slats
  put('gloss', plate([[3.6, 0.0], [3.6, 0.03], [4.04, 0.03], [4.04, 0]].map(([s, z]): P2 => [s, z]).concat([[4.04, -0.03], [3.6, -0.03]]), 'top', pj.find('top', 3.8, 0, p => p[1] > 0.85).p[1] - 0.004, 0.012, 0.002), false);
  // Twin round pipes low in the middle, fins in the diffuser
  const end = pj.find('front', 0.13, 0.26, p => p[0] > 3.9).p[0] + 0.012;
  for (const s of [1, -1]) pipe(k, end, 0.26, 0.13 * s, 0.045);
  for (const z of [0.3, 0.46]) put('gloss', plate([[4.04, 0.2], [4.17, 0.2], [4.25, 0.22], [4.29, 0.29], [4.17, 0.29], [4.04, 0.24]], 'side', z - 0.005, 0.01, 0.0015));
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.538, pj.find('front', 0, 0.538, p => p[0] > 3.9).p[0] + 0.014 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.62, 0.56], [1.72, 0.83], [1.96, 0.87], [2.06, 0.66], [2.08, 0.38], [2.92, 0.36], [3.02, 0.96], [3.1, 0.96], [3.1, 0.34], [1.62, 0.34]], 'side', -0.6, 1.2, 0), false);
  put('cabin', plate([[2.2, 1.2], [2.45, 1.235], [2.72, 1.218], [2.95, 1.16], [2.95, 1.13], [2.72, 1.19], [2.45, 1.208], [2.22, 1.172]], 'side', -0.37, 0.74, 0), false); // headliner
  seats(k, 2.78, 0.35, 'seat', -0.09);
  const sw = new THREE.TorusGeometry(0.165, 0.015, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.35, 0.85, 2.12 - mid); put('trim', sw, false);
  put('cabin', blob([2.08, 0.84, -0.35], [0.03, 0.05, 0.06], 2.4), false);
}

export const design: CarDesign = { id: 'sperber', dim: DIM, body, regions, shutLines, extras, cabin, ownHousings: true, fineNormals: true, wheel: wheelParts };
