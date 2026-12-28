/**
 * Valenhall Corsaro 62: a closed racing coupe of the early sixties. Original design. Sizes in metres.
 *
 * Long low bonnet, small round cabin set far back, high front wings running into swelling haunches, a cut-off tail with a small lip.
 * Its own marks: a wide shallow rounded-rectangle mouth with one bar, two long teardrop outlets on the bonnet, one upright gill with
 * three blades behind the front wheel, round lamps sunk deep in chrome rings turned outward, one lamp and one amber a side at the tail.
 */
import { driver } from './open';
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_corsaro';
import type { CarDesign, Kit, Mat } from './design';
import type { BodyDef, V3 } from './surface';
import { polygon, smoothLoop, type Field, type P2 } from './field';
import type { Region, View } from './cutter';
import { across, archRegions, box, curve, flank, front, grow, guide, loft, oval, pipe, rear, seats, smooth, up, type Guides } from './funke';

const DIM = FLEET.corsaro.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.368 }, { s: DIM.axleR, r: 0.37 }];
const END = 4.35;
const noseLine = guide([[0.16, 0.09], [0.24, 0.028], [0.33, 0.0], [0.41, 0.006], [0.51, 0.07], [0.62, 0.19]]);
const tailLine = guide([[0.2, -0.16], [0.36, -0.045], [0.55, 0.015], [0.72, 0.025], [0.88, 0.0], [0.98, 0.02]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.34 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.8), 2.6)), 1 / 2.2)) * (1 - smooth(0.1, 1.0, s));
  const tail = -0.12 * Math.pow(Math.min(1.05, k / 0.76), 3) * smooth(3.7, END, s);
  return nose + tail + noseLine(Math.min(y, 0.61)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.96)) * smooth(3.85, END, s);
};
const g: Guides = {
  floor: guide([[0, 0.225], [0.3, 0.175], [0.65, 0.15], [1.6, 0.148], [2.8, 0.148], [3.75, 0.152], [4.05, 0.2], [4.35, 0.285]]),
  roof: guide([[0.02, 0.43], [0.14, 0.494], [0.36, 0.57], [0.7, 0.65], [1.1, 0.723], [1.5, 0.79], [1.9, 0.855], [2.12, 0.985], [2.35, 1.135], [2.55, 1.213], [2.8, 1.242], [3.08, 1.218], [3.38, 1.14], [3.66, 1.035], [3.9, 0.955], [4.1, 0.915], [4.35, 0.918]]),
  crestY: guide([[0.05, 0.43], [0.25, 0.57], [0.55, 0.722], [1.0, 0.822], [1.4, 0.782], [1.9, 0.768], [2.4, 0.772], [2.9, 0.822], [3.42, 0.905], [3.9, 0.885], [4.35, 0.85]]),
  crestZ: guide([[0, 0.55], [0.4, 0.645], [0.92, 0.71], [1.6, 0.69], [2.4, 0.69], [2.9, 0.705], [3.42, 0.73], [4.35, 0.63]]),
  wide: guide([[0, 0.69], [0.4, 0.775], [0.92, 0.828], [1.55, 0.792], [2.3, 0.778], [2.9, 0.8], [3.42, 0.845], [3.9, 0.822], [4.35, 0.735]]),
  baseZ: guide([[0, 0.33], [0.5, 0.42], [1.0, 0.45], [1.5, 0.5], [1.95, 0.62], [2.5, 0.63], [3.0, 0.59], [3.5, 0.52], [4.35, 0.48]]),
  baseY: guide([[0.02, 0.428], [0.14, 0.488], [0.36, 0.56], [0.7, 0.636], [1.1, 0.708], [1.5, 0.788], [1.9, 0.838], [2.4, 0.885], [2.9, 0.908], [3.4, 0.935], [3.8, 0.925], [4.1, 0.898], [4.35, 0.895]]),
};
/** The haunches: a soft swell over each wheel, no edge anywhere. */
const flare = (s: number, y: number): number => ARCH.reduce((a, { s: c }, i) => a + (i ? 0.014 : 0.008) * (1 - smooth(0.15, 0.85, Math.abs(s - c))) * (1 - smooth(0.68, 0.92, y)), 0);
export const body: BodyDef = loft({
  g, END, sweep, flare, crease: [3], tail: [[0.975, 0.88], [0.88, 0.45], [0.45, 0], [0, 0]],
  plan: [0.02, 0.09, 0.2, 0.34, 0.52, 0.72, 0.92, 1.12, 1.34, 1.56, 1.76, 1.94, 2.12, 2.32, 2.54, 2.78, 3.02, 3.22, 3.42, 3.62, 3.82, 4.0, 4.14, 4.26, END],
  cab: s => smooth(1.85, 2.35, s) * (1 - smooth(3.55, 4.05, s)),
  door: s => smooth(1.6, 2.2, s) * (1 - smooth(2.7, 3.1, s)) * 0.4,
});

const mirrorF = (f: Field): Field => (a, b) => f(Math.abs(a), b);
// Lamps: a teardrop cover flush in the wing, round end down, drawn to a point up and back
const LAMP: P2 = [0.606, 0.552];
const COVER: P2[] = smoothLoop([[0.606, 0.485], [0.652, 0.498], [0.678, 0.54], [0.67, 0.592], [0.636, 0.652], [0.6, 0.69], [0.572, 0.652], [0.543, 0.592], [0.534, 0.54], [0.56, 0.498]], 4);
const cover = polygon(COVER), mouth = polygon(oval([0, 0.305], 0.455, 0.062, 3.6));
// Bonnet: a long teardrop each side, round end forward, drawn to a point behind
const drop = polygon(smoothLoop([[1.06, 0.245], [1.1, 0.19], [1.2, 0.178], [1.45, 0.215], [1.7, 0.252], [1.72, 0.262], [1.45, 0.285], [1.2, 0.312], [1.1, 0.302]], 4));
// One upright gill behind the front wheel
const GILL: P2[] = [[1.46, 0.675], [1.5, 0.705], [1.56, 0.69], [1.605, 0.42], [1.58, 0.385], [1.51, 0.395]];
const dlo: P2[] = [...curve([[2.19, 0.932], [2.42, 1.078], [2.62, 1.158], [2.86, 1.18], [3.08, 1.153], [3.26, 1.082], [3.37, 0.99]]), ...curve([[3.37, 0.99], [2.8, 0.946], [2.19, 0.932]]).slice(1, -1)];
const glassField = polygon(dlo, -0.008);
const windscreen = polygon(smoothLoop(across([[1.93, 0], [1.94, 0.25], [1.98, 0.43], [2.07, 0.545], [2.17, 0.565], [2.31, 0.52], [2.45, 0.465], [2.505, 0.34], [2.53, 0.15], [2.535, 0]], 'top'), 4));
const backlight = polygon(smoothLoop(across([[3.22, 0], [3.225, 0.29], [3.28, 0.4], [3.5, 0.425], [3.72, 0.37], [3.8, 0.24], [3.82, 0]], 'top'), 4));
const cove = polygon(oval([0, 0.678], 0.665, 0.118, 5));
const AMBER: P2 = [0.405, 0.71], TAIL: P2 = [0.545, 0.71];
// shortcut: there is no amber material yet; give car.ts one (and design.ts's Mat) and name it here
const INDICATOR: Mat = 'lens';
/** The tail panel: a step at its edge, then dished towards the middle. */
const dish = (p: V3): V3 => { const z = Math.abs(p[2]), y = p[1]; return [p[0] - 0.012 - 0.026 * smooth(0, 0.07, -cove(z, y)), y, p[2]]; };
const sunk = (d: number) => (p: V3): V3 => { const q = dish(p); return [q[0] - d, q[1], q[2]]; };
const lampHole = (c: P2, r: number): Field => mirrorF(polygon(oval(c, r, r)));
const plateHole = polygon(across([[0, 0.69], [0.27, 0.69], [0.255, 0.572], [0, 0.572]]), 0.008);
const pipeHole = mirrorF(polygon(oval([0.408, 0.325], 0.108, 0.052, 3)));
const door = polygon(oval([2.49, 0.555], 0.2, 0.2)), badge = polygon(oval([0.73, 0], 0.185, 0.185));
/** A small lip drawn up out of the tail: flush along its front, so no seam can open. */
const lipUp = (p: V3): V3 => { const t = smooth(4.14, 4.36, p[0]) * (1 - smooth(0.5, 0.68, Math.abs(p[2]))); return [p[0] + 0.012 * t, p[1] + 0.022 * t * t, p[2]]; };

export const regions: Region[] = ([
  ...archRegions(ARCH, AY, [0.2, 0.2]).map((r): Region => ({ ...r, where: box(r.where!, flank(0.7)) })),
  { name: 'cover', view: 'front', field: mirrorF(cover), where: front(0.5), material: 'glass', detail: 0.01 },
  { name: 'cover rim', view: 'front', field: mirrorF(grow(cover, 0.008)), where: front(0.5), material: 'chrome', detail: 0.012 },
  { name: 'mouth', view: 'front', field: mouth, where: front(0.55), material: 'mesh', inset: [0.075, 0, 0], wall: 'trim', detail: 0.012, tile: 1.8 },
  { name: 'mouth lip', view: 'front', field: grow(mouth, 0.007), where: front(0.55), material: 'chrome', inset: [-0.005, 0, 0], wall: 'chrome', detail: 0.012 },
  { name: 'outlet', view: 'top', field: drop, where: box(up(0.6), front(1.9)), material: 'mesh', inset: [0, -0.028, 0], wall: 'trim', detail: 0.009, tile: 2 },
  { name: 'gill', view: 'side', field: polygon(GILL, 0.012), where: flank(0.6), material: 'mesh', inset: [0, 0, -0.035], wall: 'trim', detail: 0.009, tile: 2 },
  // Racing roundels, painted flush and left without a number ('gloss' takes the car's roof colour: off-white)
  { name: 'door roundel', view: 'side', field: door, where: flank(0.55), material: 'gloss', detail: 0.02 },
  { name: 'bonnet roundel', view: 'top', field: badge, where: box(up(0.5), front(1.1)), material: 'gloss', detail: 0.02 },
  { name: 'sill', view: 'side', field: polygon([[1.36, 0.2], [3.0, 0.2], [3.04, 0.05], [1.32, 0.05]], 0.002), where: flank(0.55), material: 'trim', detail: 0.045 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.168, g.floor(p[0]) + 0.014), material: 'trim', detail: 0.22 },
  { name: 'windscreen', view: 'top', field: windscreen, where: box(up(0.8), front(2.8)), material: 'glass', detail: 0.014 },
  { name: 'screen surround', view: 'top', field: grow(windscreen, 0.016), where: box(up(0.8), front(2.8)), material: 'chrome', detail: 0.019 },
  { name: 'rear glass', view: 'top', field: backlight, where: box(up(0.93), rear(3.0)), material: 'glass', detail: 0.014 },
  { name: 'rear surround', view: 'top', field: grow(backlight, 0.015), where: box(up(0.93), rear(3.0)), material: 'chrome', detail: 0.019 },
  { name: 'door glass', view: 'side', field: (a, b) => Math.max(glassField(a, b), a - 2.985), where: box(flank(0.35), up(0.86)), material: 'glass', detail: 0.01 },
  { name: 'quarter glass', view: 'side', field: (a, b) => Math.max(glassField(a, b), 3.002 - a), where: box(flank(0.35), up(0.86)), material: 'glass', detail: 0.01 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.008), where: box(flank(0.35), up(0.86)), material: 'chrome', detail: 0.014 },
  { name: 'lip', view: 'top', field: polygon(across([[4.12, 0], [4.12, 0.7], [4.8, 0.7], [4.8, 0]], 'top')), where: box(up(0.8), rear(4.05)), material: 'paint', warp: lipUp, wall: 'paint', detail: 0.018 },
  // The tail: holes first, so they ride on the dished panel
  { name: 'lamp hole', view: 'front', field: lampHole(TAIL, 0.062), where: rear(3.95), material: 'trim', warp: sunk(0.03), wallFrom: dish, wall: 'chrome', detail: 0.01 },
  { name: 'indicator hole', view: 'front', field: lampHole(AMBER, 0.04), where: rear(3.95), material: 'trim', warp: sunk(0.026), wallFrom: dish, wall: 'chrome', detail: 0.01 },
  { name: 'plate recess', view: 'front', field: plateHole, where: rear(3.95), material: 'trim', warp: sunk(0.022), wallFrom: dish, wall: 'paint', detail: 0.016 },
  { name: 'tail panel', view: 'front', field: cove, where: rear(3.95), material: 'paint', warp: dish, wall: 'paint', detail: 0.016 },
  { name: 'pipe holes', view: 'front', field: pipeHole, where: rear(3.9), material: 'cabin', inset: [-0.11, 0, 0], wall: 'trim', detail: 0.01 },
  { name: 'valance', view: 'front', field: polygon(across([[0, 0.43], [0.56, 0.425], [0.64, 0.36], [0.66, 0.05], [0, 0.05]]), 0.008), where: rear(3.9), material: 'trim', inset: [-0.018, 0, 0], wall: 'trim', detail: 0.02 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.2, where: front(0.6), material: 'trim', detail: 0.02 },
] as Region[]).map(r => ({ ...r, exact: true }));

const sideOn = (p: V3): boolean => p[2] > 0.55;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[2.14, 0.925], [2.02, 0.8], [1.96, 0.56], [1.98, 0.36], [2.05, 0.275], [2.2, 0.262], [2.8, 0.265], [2.92, 0.3], [2.98, 0.42], [3.03, 0.7], [3.02, 0.955]], where: sideOn },
  { view: 'top', pts: [[0.24, 0], [0.245, 0.24], [0.3, 0.33], [0.55, 0.365], [1.0, 0.39], [1.5, 0.43], [1.86, 0.48], [1.89, 0.4]], where: p => p[1] > 0.45 && p[0] < 2.2, race: true },
  { view: 'top', pts: [[3.92, 0], [3.925, 0.3], [3.96, 0.4], [4.08, 0.44]], where: p => p[1] > 0.8 && p[0] > 3.7, race: true },
];

/** Flattens a wheel housing under the low wing, which its full round would break through. */
const low = (g: THREE.BufferGeometry): THREE.BufferGeometry => { const p = g.getAttribute('position'); for (let i = 0; i < p.count; i++) p.setY(i, Math.min(0.702, p.getY(i))); g.computeVertexNormals(); return g; };
function housings({ put, mid, q }: Kit): void {
  const seg = q === 'hero' ? 40 : 20;
  ARCH.forEach(({ s, r: ar }) => {
    const r = ar + 0.012, a0 = Math.asin((AY - 0.15) / r), c = new THREE.CylinderGeometry(r, r, 0.24, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.66, AY, s - mid); put('cabin', low(c));
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.55, AY, s - mid); put('cabin', low(d));
    const e = new THREE.CircleGeometry(0.27, seg); e.rotateY(Math.PI / 2); e.translate(0.57, AY, s - mid); put('cabin', e);
  });
}
/** Loose triangles in design space. */
const soup = ({ w }: Kit, tris: V3[][]): THREE.BufferGeometry => {
  const pos = tris.flatMap(t => t.flatMap(p => w(p).toArray()));
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((pos.length / 3) * 2), 2)); geo.setIndex([...Array(pos.length / 3).keys()]); geo.computeVertexNormals(); return geo;
};
/** A round lamp part: radius r, depth d; few facets away from close-ups. */
const ball = ({ w, q }: Kit, c: V3, d: number, r: number): THREE.BufferGeometry => {
  const g = new THREE.SphereGeometry(1, q === 'hero' ? 24 : 10, q === 'hero' ? 16 : 7), at = w(c); g.scale(r, r, d); g.translate(at.x, at.y, at.z); return g;
};
/** A ribbon lying on the skin along a line in the top view: for the leather straps. */
const strap = ({ put, w, proj }: Kit, z: number, s0: number, s1: number, half: number): void => {
  const pos: number[] = [], idx: number[] = [], n = 16;
  for (let i = 0; i <= n; i++) for (const d of [-half, half]) { const h = proj.find('top', s0 + ((s1 - s0) * i) / n, z + d, p => p[1] > 0.4 && p[0] < 1.6), v = w([h.p[0] - 0.003, h.p[1] + 0.006, z + d]); pos.push(v.x, v.y, v.z); }
  for (let i = 0; i < n; i++) { const a = i * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); }
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((pos.length / 3) * 2), 2)); geo.setIndex(idx); geo.computeVertexNormals();
  if (geo.getAttribute('normal').getY(n) < 0) { for (let i = 0; i < idx.length; i += 3) [idx[i + 1], idx[i + 2]] = [idx[i + 2], idx[i + 1]]; geo.setIndex(idx); geo.computeVertexNormals(); }
  put('hide', geo);
};

function extras(k: Kit): void {
  const { put, plate, blob, tube, proj, mid, q } = k, hero = q === 'hero';
  housings(k);
  const nose = (z: number, y: number): number => proj.find('front', z, y, p => p[0] < 0.5).p[0];
  // Lamps: a dark pocket behind the flush cover, a bright dish, a lens and a running arc
  const deep = nose(LAMP[0], LAMP[1]) + 0.062, lip: V3[] = COVER.map(([z, y]): V3 => [nose(z, y) + 0.004, y, z]);
  const floor: V3[] = lip.map(([at, y, z]): V3 => [Math.max(deep, at + 0.03), LAMP[1] + (y - LAMP[1]) * 0.72, LAMP[0] + (z - LAMP[0]) * 0.72]);
  put('chrome', soup(k, lip.flatMap((a, i): V3[][] => { const j = (i + 1) % lip.length; return [[a, lip[j], floor[i]], [lip[j], floor[j], floor[i]], [floor[i], floor[j], [deep, LAMP[1], LAMP[0]]]]; })));
  put('trim', ball(k, [deep - 0.006, LAMP[1], LAMP[0]], 0.012, 0.054));
  put('lens', ball(k, [deep - 0.03, LAMP[1], LAMP[0]], 0.026, 0.042));
  put('chrome', tube(Array.from({ length: hero ? 20 : 8 }, (_, i): V3 => { const t = (i / (hero ? 20 : 8)) * Math.PI * 2; return [deep - 0.03, LAMP[1] + 0.048 * Math.sin(t), LAMP[0] + 0.048 * Math.cos(t)]; }), 0.006, true));
  put('drl', tube([-0.8, 0, 0.8].map((t): V3 => [deep - 0.038, LAMP[1] - 0.044 * Math.cos(t), LAMP[0] + 0.044 * Math.sin(t)]), 0.0045));
  // The one bar across the mouth, and a small auxiliary lamp each side of it
  put('chrome', tube([-0.44, -0.3, -0.15, 0, 0.15, 0.3, 0.44].map((z): V3 => [nose(Math.abs(z), 0.305) + 0.014, 0.305, z]), 0.007), false);
  const aux = nose(0.31, 0.305) + 0.008;
  put('chrome', tube(Array.from({ length: hero ? 20 : 8 }, (_, i): V3 => { const t = (i / (hero ? 20 : 8)) * Math.PI * 2; return [aux + 0.02, 0.305 + 0.032 * Math.sin(t), 0.31 + 0.032 * Math.cos(t)]; }), 0.005, true));
  put('lens', ball(k, [aux + 0.028, 0.305, 0.31], 0.016, 0.027));
  // A rolled bead round each arch
  for (const a of ARCH) put('paint', tube(Array.from({ length: hero ? 25 : 13 }, (_, i): V3 => { const t = -0.22 + (i / (hero ? 24 : 12)) * (Math.PI + 0.44), x = a.s - (a.r + 0.006) * Math.cos(t), y = AY + (a.r + 0.006) * Math.sin(t); return [x, y, proj.find('side', x, y, p => p[2] > 0.7).p[2] - 0.006]; }), 0.0085));
  // Gill blades
  for (const [i, s] of [1.49, 1.522, 1.554].entries()) put('chrome', tube([0, 0.5, 1].map((t): V3 => { const x = s + 0.045 * t, y = 0.668 - 0.24 * t - 0.004 * i; return [x, y, proj.find('side', 1.42, y, p => p[2] > 0.6).p[2] - 0.014]; }), 0.0042));
  // Leather straps over the nose, each with its buckle
  strap(k, 0.29, 0.1, 0.52, 0.022);
  const bk = proj.find('top', 0.34, 0.29, p => p[1] > 0.4 && p[0] < 1.2); put('chrome', tube([[-0.022, -0.022], [0.022, -0.022], [0.022, 0.022], [-0.022, 0.022]].map(([a, b]): V3 => [bk.p[0] + a, bk.p[1] + 0.011 + a * 0.3, 0.29 + b]), 0.0032, true));
  const side = (s: number, y: number): number => proj.find('side', s, y, p => p[2] > 0.55).p[2];
  // Door handle, a slim chrome lever
  put('chrome', tube([[2.74, 0.838], [2.81, 0.842], [2.9, 0.84]].map(([s, y]): V3 => [s, y, side(s, y) + 0.012]), 0.007));
  if (hero) for (const s of [2.75, 2.89]) put('chrome', blob([s, 0.84, side(s, 0.84) + 0.005], [0.011, 0.011, 0.01], 2));
  // Bullet mirrors on the front wings, each on its own foot
  const f = proj.find('top', 1.58, 0.68, p => p[1] > 0.6 && p[0] < 2.1).p;
  if (hero) put('chrome', blob([f[0], f[1] + 0.006, 0.68], [0.03, 0.007, 0.022], 2.4));
  put('chrome', tube([[f[0], f[1] + 0.006, 0.68], [f[0] + 0.005, f[1] + 0.036, 0.683], [f[0] + 0.01, f[1] + 0.058, 0.688]], 0.0056));
  put('chrome', blob([f[0] + 0.003, f[1] + 0.066, 0.688], [0.05, 0.025, 0.03], 2.1)); put('trim', blob([f[0] + 0.042, f[1] + 0.066, 0.688], [0.013, 0.022, 0.026], 2.6));
  // Wipers parked at the foot of the screen
  for (const [a, b] of [[0.46, 0.08], [-0.04, -0.4]]) put('chrome', tube([0, 0.5, 1].map((t): V3 => { const z = a + (b - a) * t, s = 1.975 + 0.07 * Math.abs(z) ** 2, h = proj.find('top', s, Math.abs(z), p => p[1] > 0.75 && p[0] < 2.8); return [h.p[0], h.p[1] + 0.012, z]; }), 0.0045), false);
  // Quick filler cap, off centre on the rear deck
  const cap = proj.find('top', 3.98, 0.34, p => p[1] > 0.8 && p[0] > 3.6).p;
  put('chrome', blob([cap[0], cap[1] + 0.008, 0.34], [0.062, 0.016, 0.062], 2.6), false); put('chrome', plate([[cap[0] - 0.012, 0.29], [cap[0] + 0.012, 0.29], [cap[0] + 0.012, 0.39], [cap[0] - 0.012, 0.39]], 'top', cap[1] + 0.018, 0.012, 0.004), false);
  // Tail: a lamp and an indicator each side, down in their holes in the dished panel
  const tail = (z: number, y: number): number => dish([proj.find('front', z, y, p => p[0] > 3.95).p[0], y, z])[0];
  for (const [c, r, hole, m] of [[TAIL, 0.052, 0.03, 'tail'], [AMBER, 0.031, 0.026, INDICATOR]] as const) put(m, ball(k, [tail(c[0], c[1]) - hole + 0.004, c[1], c[0]], 0.022, r));
  // Two pipes a side out of their cut-outs, each pair hung on a bracket
  const out = proj.find('front', 0.408, 0.325, p => p[0] > 3.9).p[0] - 0.018;
  for (const z of [0.362, 0.454]) for (const s of [1, -1]) pipe(k, out + 0.035, 0.325, z * s, 0.036);
  put('chrome', plate([[out - 0.07, 0.355], [out - 0.04, 0.355], [out - 0.04, 0.385], [out - 0.07, 0.385]], 'side', 0.335, 0.146, 0.002));
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.631, tail(0, 0.631) - 0.006 - mid); put('plate', pl, false);
}

function cabin(k: Kit): void {
  driver(k, 2.47, 0.83, -0.31);
  const { put, plate, blob, mid, q } = k, hero = q === 'hero';
  put('cabin', plate([[1.98, 0.55], [2.08, 0.82], [2.32, 0.84], [2.42, 0.62], [2.44, 0.4], [3.3, 0.4], [3.45, 0.86], [3.95, 0.86], [3.95, 0.36], [1.98, 0.36]], 'side', -0.56, 1.12, 0), false);
  seats(k, 3.14, 0.3, 'hide', -0.13);
  const sw = new THREE.TorusGeometry(0.17, 0.011, hero ? 8 : 5, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.31, 0.83, 2.47 - mid); put('hide', sw, false);
  put('cabin', blob([2.44, 0.82, -0.31], [0.03, 0.045, 0.05], 2.4), false);
}

export const design: CarDesign = { id: 'corsaro', dim: DIM, body, regions, shutLines, extras, cabin, detail: { number: [2.49, 0.555] }, ownHousings: true, fineNormals: true, wheel: wheelParts };
