/**
 * Vexron Falke RS: rear-engined sports coupe. Original design.
 * Built from its own drawing (sheets/falke.svg, 400 px per metre), whose curves are the guides below. All sizes in metres.
 *
 * The body is lofted from lengthwise guide curves: a low bonnet between raised wings, one roofline from the screen to the tail,
 * and hips that stand out wider than the doors and the front wings.
 */
import * as THREE from 'three';
import { FLEET } from './fleet';
import { wheelParts } from './wheel_falke';
import type { CarDesign, Kit } from './design';
import type { BodyDef, Station, V3 } from './surface';
import { circle, intersect, polygon, smoothLoop, stroke, union, type Field, type P2 } from './field';
import type { Region, View } from './cutter';

const DIM = FLEET.falke.dim, AY = DIM.wheelR + 0.008, ARCH = [{ s: DIM.axleF, r: 0.382 }, { s: DIM.axleR, r: 0.384 }];
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
/** Natural cubic spline through the knots: curvature changes evenly between them. */
const guide = (k: P2[]): ((x: number) => number) => {
  const n = k.length, h = k.slice(1).map((p, i) => p[0] - k[i][0]), m = new Array<number>(n).fill(0), c = new Array<number>(n).fill(0), d = new Array<number>(n).fill(0);
  for (let i = 1; i < n - 1; i++) {
    const r = 6 * ((k[i + 1][1] - k[i][1]) / h[i] - (k[i][1] - k[i - 1][1]) / h[i - 1]), q = 2 * (h[i - 1] + h[i]) - h[i - 1] * c[i - 1];
    c[i] = h[i] / q; d[i] = (r - h[i - 1] * d[i - 1]) / q;
  }
  for (let i = n - 2; i > 0; i--) m[i] = d[i] - c[i] * m[i + 1];
  return x => {
    let i = 0; while (i < n - 2 && x > k[i + 1][0]) i++;
    const t = x - k[i][0], s = (k[i + 1][1] - k[i][1]) / h[i] - (h[i] * (2 * m[i] + m[i + 1])) / 6;
    if (t < 0) return k[0][1] + s * t; // straight on beyond the first knot
    return k[i][1] + t * (s + t * (m[i] / 2 + (t * (m[i + 1] - m[i])) / (6 * h[i])));
  };
};

const END = 4.45; // the deck edge; the bumper stands out behind it
/** The tail in profile: deck edge, tuck under the lamp, bumper, roll under. */
const tailLine = guide([[0.1, -0.12], [0.2, -0.02], [0.34, 0.082], [0.45, 0.114], [0.54, 0.11], [0.61, 0.076], [0.69, 0.036], [0.77, 0.018], [0.83, 0]]);
const noseLine = guide([[0.1, 0.085], [0.2, 0.012], [0.33, -0.02], [0.44, -0.014], [0.54, 0.02], [0.62, 0.05]]);
const sweep = (s: number, z: number, y: number): number => {
  const k = Math.abs(z), nose = 0.5 * (1 - Math.pow(Math.max(0, 1 - Math.pow(Math.min(1, k / 0.94), 2.9)), 1 / 2.1)) * (1 - smooth(0.1, 1.2, s));
  const tail = -0.24 * Math.pow(k / 0.93, 3.6) * smooth(3.85, END, s);
  return nose + tail + noseLine(Math.min(y, 0.62)) * (1 - smooth(0.02, 0.45, s)) + tailLine(Math.min(y, 0.83)) * smooth(4.0, END, s);
};

const floor = guide([[0, 0.125], [0.6, 0.116], [2.2, 0.114], [3.6, 0.118], [4.45, 0.165]]);
const roofY = guide([[0.02, 0.555], [0.14, 0.61], [0.4, 0.687], [0.75, 0.763], [1.1, 0.832], [1.4, 0.905], [1.7, 1.085], [2.0, 1.235], [2.25, 1.298], [2.5, 1.31], [2.8, 1.294], [3.15, 1.236], [3.5, 1.142], [3.85, 1.022], [4.15, 0.908], [4.42, 0.82]]);
const crestY = guide([[0.05, 0.53], [0.15, 0.6], [0.28, 0.685], [0.5, 0.782], [0.75, 0.84], [1.0, 0.862], [1.35, 0.862], [1.8, 0.856], [2.4, 0.862], [2.9, 0.89], [3.3, 0.925], [3.6, 0.928], [3.95, 0.895], [4.3, 0.835], [4.45, 0.805]]);
const crestZ = guide([[0, 0.67], [0.5, 0.69], [1.0, 0.705], [1.5, 0.76], [2.1, 0.797], [2.7, 0.8], [3.1, 0.798], [3.5, 0.79], [4.0, 0.76], [4.45, 0.72]]);
const wide = guide([[0, 0.885], [0.5, 0.905], [1.0, 0.915], [1.5, 0.895], [2.1, 0.873], [2.6, 0.885], [3.0, 0.925], [3.457, 0.957], [3.9, 0.955], [4.45, 0.93]]);
const baseZ = guide([[0, 0.43], [0.6, 0.45], [1.1, 0.51], [1.4, 0.615], [1.65, 0.68], [2.0, 0.705], [2.5, 0.703], [3.0, 0.655], [3.4, 0.59], [3.8, 0.53], [4.2, 0.49], [4.45, 0.47]]);
const baseY = guide([[0.02, 0.55], [0.14, 0.606], [0.4, 0.683], [0.75, 0.758], [1.1, 0.824], [1.4, 0.892], [1.65, 0.923], [2.0, 0.934], [2.5, 0.945], [3.0, 0.966], [3.3, 0.982], [3.6, 0.975], [3.9, 0.937], [4.2, 0.872], [4.45, 0.81]]);

/** Section, floor centre round the sill and the flank, over the wing crest, up the glass to the roof centre. */
const section = (s: number): [number, number][] => {
  const at = (z: number, y: number): number => s + sweep(s, z, y), W = wide(at(0.9, 0.5)), fl = floor(s), cz = crestZ(s), cy = crestY(at(cz, 0.7)), bz = baseZ(s), by = baseY(at(bz, 0.75)), H = roofY(at(0, 0.8));
  const up = (f: number): number => fl + (cy - fl) * f, cab = smooth(1.2, 1.75, s) * (1 - smooth(3.4, 4.1, s)), door = smooth(1.35, 1.9, s) * (1 - smooth(2.6, 3.1, s));
  const glass = (z: number, f: number, flat: number): [number, number] => [bz * mix(flat, z, cab), mix(by, H, f)]; // flat: even spacing where the section is bonnet or deck
  const valley: [number, number] = [mix(mix(cz, bz, 0.55), mix(cz, bz, 0.5), cab), mix(by + (cy - by) * 0.34, mix(by, cy, 0.44), cab)];
  return [[0, fl], [0.46, fl], [0.76, fl], [W - 0.075, fl + 0.02], [W - 0.028 + 0.026 * door, up(0.21)], [W - 0.022 * door, up(0.46)], [W - 0.006, up(0.73)], [mix(W, cz, 0.3), up(0.905)], [cz, cy],
    valley, [bz, by], glass(0.95, 0.17, 0.84), glass(0.86, 0.45, 0.68), glass(0.74, 0.75, 0.51), glass(0.56, 0.925, 0.34), glass(0.29, 0.99, 0.17), [0, H]];
};
const plan = [0.02, 0.08, 0.16, 0.27, 0.4, 0.56, 0.74, 0.92, 1.1, 1.26, 1.4, 1.54, 1.7, 1.88, 2.1, 2.35, 2.6, 2.84, 3.06, 3.27, 3.48, 3.7, 3.9, 4.08, 4.24, 4.37, END];
const raw = plan.map(section);
/** A B-spline runs inside its control points; push the net out so the surface passes through the drawn sections. */
const net = raw.map(r => r.map(p => [...p] as [number, number]));
for (let pass = 0; pass < 3; pass++) {
  const row = (i: number, j: number, k: number): number => {
    const A = net[i], n = A.length; if (j < 0) return k ? A[1][1] : -A[1][0]; if (j >= n) return k ? A[n - 2][1] : -A[n - 2][0]; return A[j][k];
  };
  const sec = (i: number, j: number, k: number): number => (row(i, j - 1, k) + 4 * row(i, j, k) + row(i, j + 1, k)) / 6;
  const err = raw.map((r, i) => r.map((p, j) => [0, 1].map(k => {
    if (i === 0 || i === raw.length - 1) return p[k] - sec(i, j, k);
    return p[k] - (sec(i - 1, j, k) + 4 * sec(i, j, k) + sec(i + 1, j, k)) / 6;
  })));
  net.forEach((r, i) => r.forEach((p, j) => { p[0] += err[i][j][0] * 0.9; p[1] += err[i][j][1] * 0.9; }));
  net.forEach(r => { r[0][0] = 0; r[r.length - 1][0] = 0; });
}
/** End caps: rings that turn from the section outline into an oval, so the closed nose and tail have no folds running to their corners. */
const ring = (r: [number, number][], s: number, k: number, a: number, b: number, cy: number, keep = 0): Station => ({ s, pts: r.map(([z, y], i) => {
  const t = i === 0 ? Math.PI : i === r.length - 1 ? 0 : Math.atan2(z / a, (y - cy) / b); return [mix(a * k * Math.sin(t), z, keep), mix(cy + b * k * Math.cos(t), y, keep)];
}) });
const first = net[0], last = net[net.length - 1];
export const body: BodyDef = {
  sweep, crease: [3],
  stations: [...[0, 0.28, 0.56].map(k => ring(first, 0.02, k, 0.78, 0.2, 0.34)), ring(first, 0.02, 0.82, 0.82, 0.2, 0.34, 0.25), ...net.map((pts, i) => ({ s: plan[i], pts })),
    ring(last, END, 0.93, 0.86, 0.3, 0.49, 0.45), ring(last, END, 0.7, 0.84, 0.29, 0.49), ring(last, END, 0.36, 0.84, 0.29, 0.49), ring(last, END, 0, 0.84, 0.29, 0.49)],
};

const front = (max: number) => (p: V3): number => p[0] - max;
const rear = (min: number) => (p: V3): number => min - p[0];
const flank = (min: number) => (p: V3): number => min - p[2];
const up = (min: number) => (p: V3): number => min - p[1];
const box = (...c: ((p: V3) => number)[]) => (p: V3): number => Math.max(...c.map(f => f(p)));
const grow = (f: Field, d: number): Field => (a, b) => f(a, b) - d;
const oval = (c: P2, a: number, b: number, n: number, turn = 0): P2[] => Array.from({ length: 72 }, (_, i) => {
  const t = (i / 72) * Math.PI * 2, x = a * Math.sign(Math.cos(t)) * Math.abs(Math.cos(t)) ** (2 / n), y = b * Math.sign(Math.sin(t)) * Math.abs(Math.sin(t)) ** (2 / n);
  return [c[0] + x * Math.cos(turn) - y * Math.sin(turn), c[1] + x * Math.sin(turn) + y * Math.cos(turn)] as P2;
});
/** Mirrored outline: half given on the z > 0 side, closed across the centre line. */
const across = (half: P2[], view: 'front' | 'top' = 'front'): P2[] => [...half, ...half.map(([a, b]): P2 => (view === 'front' ? [-a, b] : [a, -b])).reverse()];

const arches = ARCH.map(a => circle(a.s, AY, a.r));
/** Rolled arch lip: the last 26 mm of the panel turn in towards the tyre. */
const lip = (f: Field) => (p: V3): V3 => { const t = Math.max(0, 1 - f(p[0], p[1]) / 0.026); return [p[0], p[1], p[2] - 0.013 * t * t]; };

// Lamp: an upright oval in the wing. Its light is one ring in four segments, turned 20 degrees off the upright.
const LAMP: P2 = [0.683, 0.672], TILT = 0.3, lamp = polygon(oval(LAMP, 0.113, 0.128, 2.35, TILT));
const segments = union(...[0, 1, 2, 3].map(k => stroke(Array.from({ length: 13 }, (_, i): P2 => {
  const t = ((k * 90 + 20 + 9 + (i / 12) * 72) * Math.PI) / 180, x = 0.083 * Math.cos(t), y = 0.096 * Math.sin(t); return [LAMP[0] + x * Math.cos(TILT) - y * Math.sin(TILT), LAMP[1] + x * Math.sin(TILT) + y * Math.cos(TILT)];
}), 0.0165)));

const dlo: P2[] = (() => {
  const curve = (pts: P2[]): P2[] => new THREE.CatmullRomCurve3(pts.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'centripetal').getPoints((pts.length - 1) * 5).map((p): P2 => [p.x, p.y]);
  return [...curve([[1.535, 0.955], [1.68, 1.03], [1.88, 1.128], [2.1, 1.202], [2.35, 1.238], [2.6, 1.234], [2.85, 1.193], [3.06, 1.122], [3.2, 1.05], [3.275, 0.998]]), ...curve([[3.275, 0.998], [3.05, 0.988], [2.6, 0.968], [2.1, 0.956], [1.7, 0.95], [1.535, 0.955]]).slice(1, -1)];
})();
const pillar = (sign: number) => (a: number, b: number): number => sign * (a + (b - 0.95) * 0.13 - 2.735) + 0.017; // leans forward with height

const chinIn = polygon(across([[0, 0.368], [0.43, 0.366], [0.472, 0.338], [0.44, 0.195], [0.4, 0.172], [0, 0.17]]), 0.004);
const cornerIn = polygon(smoothLoop([[0.55, 0.335], [0.6, 0.378], [0.71, 0.404], [0.8, 0.414], [0.826, 0.38], [0.812, 0.27], [0.775, 0.205], [0.66, 0.186], [0.548, 0.186], [0.53, 0.24]], 5));
const rearOut = polygon(smoothLoop([[0.785, 0.52], [0.84, 0.535], [0.875, 0.505], [0.868, 0.37], [0.832, 0.305], [0.795, 0.32], [0.768, 0.42]], 5));
const band = polygon(across([[0, 0.794], [0.7, 0.792], [0.852, 0.786], [0.905, 0.772], [0.905, 0.742], [0.85, 0.735], [0.7, 0.74], [0, 0.742]]), 0.002);
const HEX = (a: number, b: number): P2[] => [[-a, 0.275], [-a * 0.62, 0.275 + b], [a * 0.62, 0.275 + b], [a, 0.275], [a * 0.62, 0.275 - b], [-a * 0.62, 0.275 - b]];
const LID: P2[] = [[3.985, 0.385], [4.085, 0.41], [4.185, 0.435]]; // louvres: start, half width
const slot = (s: number, w: number, d: number): P2[] => across([[s, w], [s + d, w + 0.012]], 'top');

export const regions: Region[] = ([
  ...arches.flatMap((f, i): Region[] => [
    { name: `arch ${i}`, view: 'side', field: f, where: flank(0.55), material: null, wall: 'trim', detail: 0.03, warp: p => [p[0], p[1], p[2] - 0.085], wallFrom: p => [p[0], p[1], p[2] - 0.013] },
    { name: `arch lip ${i}`, view: 'side', field: grow(f, 0.026), where: box(flank(0.55), up(i ? 0.24 : 0.16)), material: 'paint', warp: lip(f), detail: 0.03 },
  ]),
  // Lamps: light ring, projector, then the black housing takes the rest. Nearly flush, as under a clear cover.
  { name: 'lamp ring', view: 'front', field: segments, where: front(1), material: 'drl', inset: [0.005, 0, 0], detail: 0.006 },
  { name: 'projector', view: 'front', field: polygon(oval(LAMP, 0.024, 0.027, 2, TILT)), where: front(1), material: 'lens', inset: [0.005, 0, 0], detail: 0.008 },
  { name: 'projector ring', view: 'front', field: polygon(oval(LAMP, 0.033, 0.037, 2, TILT)), where: front(1), material: 'chrome', inset: [0.005, 0, 0], detail: 0.008 },
  { name: 'lamp', view: 'front', field: lamp, where: front(1), material: 'gloss', inset: [0.005, 0, 0], wall: 'gloss', detail: 0.01 },
  { name: 'lamp gap', view: 'front', field: grow(lamp, 0.0045), where: front(1), material: 'line', detail: 0.01 },
  // Low intakes
  { name: 'centre intake', view: 'front', field: chinIn, where: front(0.6), material: 'mesh', inset: [0.075, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'corner intake', view: 'front', field: cornerIn, where: front(0.75), material: 'mesh', inset: [0.075, 0, 0], wall: 'trim', detail: 0.014, tile: 2 },
  { name: 'chin', view: 'front', field: (_, b) => b - 0.15, where: front(0.62), material: 'trim', detail: 0.02 },
  { name: 'bonnet slot 0', view: 'top', field: polygon(slot(0.7, 0.29, 0.032), 0.004), where: box(up(0.6), front(1.3)), material: 'trim', inset: [0, -0.02, 0], wall: 'trim', detail: 0.012 },
  { name: 'bonnet slot 1', view: 'top', field: polygon(slot(0.765, 0.3, 0.032), 0.004), where: box(up(0.6), front(1.3)), material: 'trim', inset: [0, -0.02, 0], wall: 'trim', detail: 0.012 },
  { name: 'bonnet slot 2', view: 'top', field: polygon(slot(0.83, 0.31, 0.032), 0.004), where: box(up(0.6), front(1.3)), material: 'trim', inset: [0, -0.02, 0], wall: 'trim', detail: 0.012 },
  { name: 'underbody', view: 'top', field: () => -1, where: p => p[1] - Math.max(0.13, floor(p[0]) + 0.014), material: 'trim', detail: 0.12 },
  // Glass
  { name: 'windscreen', view: 'top', field: polygon(smoothLoop(across([[1.4, 0], [1.402, 0.2], [1.422, 0.4], [1.475, 0.555], [1.535, 0.622], [1.62, 0.618], [1.75, 0.583], [1.9, 0.54], [2.0, 0.505], [2.045, 0.44], [2.065, 0.3], [2.075, 0.15], [2.077, 0]], 'top'), 4)), where: box(up(0.7), front(2.4)), material: 'glass', detail: 0.016 },
  { name: 'screen seal', view: 'top', field: grow(polygon(smoothLoop(across([[1.4, 0], [1.402, 0.2], [1.422, 0.4], [1.475, 0.555], [1.535, 0.622], [1.62, 0.618], [1.75, 0.583], [1.9, 0.54], [2.0, 0.505], [2.045, 0.44], [2.065, 0.3], [2.075, 0.15], [2.077, 0]], 'top'), 4)), 0.02), where: box(up(0.7), front(2.4)), material: 'gloss', detail: 0.016 },
  ...([['rear glass', 0, 'glass'], ['rear seal', 0.018, 'gloss']] as const).map(([name, d, material]): Region => ({ name, view: 'top', field: grow(polygon(smoothLoop(across([[2.98, 0], [2.985, 0.25], [3.02, 0.4], [3.12, 0.465], [3.3, 0.465], [3.55, 0.43], [3.74, 0.385], [3.815, 0.32], [3.84, 0.18], [3.845, 0]], 'top'), 4)), d), where: box(up(0.9), rear(2.7)), material, detail: 0.016 })),
  { name: 'door glass', view: 'side', field: intersect(polygon(dlo, -0.013), pillar(1)), where: box(flank(0.38), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'quarter glass', view: 'side', field: intersect(polygon(dlo, -0.013), pillar(-1)), where: box(flank(0.38), up(0.88)), material: 'glass', detail: 0.014 },
  { name: 'window frame', view: 'side', field: polygon(dlo, 0.002), where: box(flank(0.38), up(0.88)), material: 'gloss', detail: 0.014 },
  // Flank
  { name: 'hip inlet', view: 'side', field: polygon(smoothLoop([[2.992, 0.715], [3.022, 0.735], [3.046, 0.63], [3.044, 0.49], [3.018, 0.455], [3.004, 0.48], [3.01, 0.6]], 5)), where: flank(0.6), material: 'mesh', inset: [0.02, 0, -0.06], wall: 'trim', detail: 0.012, tile: 2 },
  { name: 'sill', view: 'side', field: polygon([[1.3, 0.2], [1.5, 0.196], [2.2, 0.188], [2.95, 0.186], [3.2, 0.2], [3.2, 0.05], [1.3, 0.05]], 0.002), where: flank(0.6), material: 'trim', detail: 0.02 },
  // Tail
  { name: 'tail light', view: 'front', field: stroke([[-0.9, 0.7625], [-0.72, 0.767], [0.72, 0.767], [0.9, 0.7625]], 0.0155), where: rear(4), material: 'tail', inset: [-0.01, 0, 0], wall: 'gloss', detail: 0.008 },
  { name: 'tail band', view: 'front', field: band, where: rear(4), material: 'gloss', inset: [-0.014, 0, 0], wall: 'gloss', detail: 0.012 },
  ...LID.map(([s, w], i): Region => ({ name: `louvre ${i}`, view: 'top', field: polygon(slot(s, w, 0.058), 0.003), where: box(up(0.7), rear(3.8)), material: 'trim', inset: [-0.01, -0.035, 0], wall: 'gloss', detail: 0.014 })),
  { name: 'plate recess', view: 'front', field: polygon(across([[0, 0.605], [0.285, 0.605], [0.262, 0.455], [0, 0.455]]), 0.004), where: rear(4), material: 'paint', inset: [-0.018, 0, 0], wall: 'paint', detail: 0.016 },
  { name: 'rear outlet', view: 'front', field: rearOut, where: rear(3.95), material: 'mesh', inset: [-0.05, 0, 0], wall: 'trim', detail: 0.012, tile: 2 },
  { name: 'diffuser', view: 'front', field: polygon(across([[0, 0.385], [0.24, 0.385], [0.3, 0.35], [0.62, 0.325], [0.74, 0.29], [0.79, 0.23], [0.81, 0.16], [0.81, 0.05], [0, 0.05]]), 0.004), where: rear(3.95), material: 'trim', inset: [-0.035, 0, 0], wall: 'gloss', detail: 0.018 },
] as Region[]).map(r => ({ ...r, exact: true }));

const side = (p: V3): boolean => p[2] > 0.6;
export const shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; race?: true }[] = [
  { view: 'side', pts: [[1.625, 0.945], [1.592, 0.82], [1.578, 0.6], [1.592, 0.4], [1.615, 0.27], [1.66, 0.218], [1.76, 0.206], [2.55, 0.202], [2.68, 0.215], [2.77, 0.28], [2.83, 0.4], [2.89, 0.56], [2.92, 0.7], [2.905, 0.8], [2.86, 0.9], [2.79, 0.975]], where: side },
  { view: 'top', pts: [[0.215, 0], [0.225, 0.2], [0.26, 0.35], [0.34, 0.43], [0.5, 0.468], [0.85, 0.5], [1.2, 0.545], [1.37, 0.58]], where: p => p[1] > 0.5 && p[0] < 2 },
  { view: 'top', pts: [[3.9, 0], [3.9, 0.36], [3.925, 0.43], [4.02, 0.462], [4.2, 0.488], [4.32, 0.5], [4.385, 0.5]], where: p => p[1] > 0.7 && p[0] > 3, race: true },
  { view: 'front', pts: [[0, 0.66], [0.5, 0.66], [0.75, 0.665], [0.86, 0.674]], where: p => p[0] > 4, race: true },
];

/** The wing: a slim aerofoil on two raked uprights with end plates. */
function wing({ plate, put }: Kit, hero: boolean): void {
  const foil: P2[] = [[4.135, 1.205], [4.15, 1.219], [4.19, 1.231], [4.26, 1.239], [4.35, 1.248], [4.44, 1.263], [4.525, 1.284], [4.526, 1.279], [4.44, 1.249], [4.35, 1.226], [4.26, 1.209], [4.18, 1.198], [4.145, 1.198]];
  put('gloss', plate(foil, 'side', -0.8, 1.6, hero ? 0.0015 : 0), false);
  put('gloss', plate([[4.115, 1.19], [4.125, 1.235], [4.16, 1.252], [4.535, 1.3], [4.543, 1.295], [4.543, 1.222], [4.43, 1.182], [4.14, 1.177]], 'side', 0.8, 0.01, hero ? 0.002 : 0));
  put('gloss', plate([[4.05, 0.93], [4.16, 0.87], [4.2, 0.96], [4.33, 1.2], [4.33, 1.222], [4.24, 1.21], [4.215, 1.15], [4.13, 1.01]], 'side', 0.325, 0.013, hero ? 0.003 : 0));
}

function extras(k: Kit): void {
  const { put, plate, tube, blob, proj, mid, q } = k, hero = q === 'hero';
  wing(k, hero);
  // Splitter follows the plan shape of the nose
  const lipAt = Array.from({ length: 13 }, (_, i): P2 => { const z = (i / 12) * 0.86; return [proj.find('front', z, 0.17, p => p[0] < 0.7).p[0] - 0.022, z]; });
  put('trim', plate([...lipAt, [0.5, 0.905], [0.575, 0.912], [0.585, 0.87], [0.585, 0]], 'top', 0.105, 0.028, 0.003)); // thick enough to meet the nose: a thinner blade reads as a loose wire
  put('trim', plate([[1.42, 0.86], [1.42, 0.9], [2.4, 0.915], [2.9, 0.95], [3.02, 0.955], [3.04, 0.86]], 'top', 0.112, 0.012, 0.003)); // side blade
  // Wheel housings: only the part above the floor
  for (const [i, s] of [DIM.axleF, DIM.axleR].entries()) {
    const r = ARCH[i].r + 0.012, a0 = Math.asin((AY - (i ? 0.15 : 0.115)) / r), seg = hero ? 40 : 20, c = new THREE.CylinderGeometry(r, r, 0.32, seg, 1, true, 0, Math.PI + a0 * 2);
    c.rotateY(-Math.PI / 2 - a0); c.rotateX(-Math.PI / 2); c.rotateY(Math.PI / 2); c.translate(0.73, AY, s - mid); put('cabin', c);
    const d = new THREE.CircleGeometry(r, seg, -a0, Math.PI + a0 * 2); d.rotateY(Math.PI / 2); d.translate(0.57, AY, s - mid); put('cabin', d);
    const e = new THREE.CircleGeometry(0.29, seg); e.rotateY(Math.PI / 2); e.translate(0.6, AY, s - mid); put('cabin', e); // closes the view through the wheel under the floor
  }
  // Vanes across the corner intakes
  put('paint', tube([0.525, 0.6, 0.68, 0.75, 0.82].map((z, i): V3 => { const y = 0.292 + i * 0.006; return [proj.find('front', z, y, p => p[0] < 0.75).p[0] + 0.02, y, z]; }), 0.0085));
  // Door mirrors on a thin arm
  const M: V3 = [1.9, 1.005, 0.925];
  put('paint', blob([M[0], M[1] + 0.004, M[2]], [0.09, 0.046, 0.088], 2.7)); put('gloss', blob([M[0] + 0.012, M[1] - 0.005, M[2]], [0.088, 0.044, 0.083], 2.8));
  put('gloss', tube([[1.8, 0.925, 0.745], [1.83, 0.95, 0.79], [1.87, 0.972, 0.86]], 0.019));
  // Wipers, parked along the foot of the screen
  for (const pts of [[[1.515, 0.5], [1.455, 0.3], [1.435, 0.05]], [[1.445, -0.02], [1.46, -0.22], [1.5, -0.44]]] as P2[][]) put('trim', tube(pts.map(([s, z]): V3 => { const h = proj.find('top', s, Math.abs(z), p => p[1] > 0.8 && p[0] < 2.2); return [h.p[0], h.p[1] + 0.008, z]; }), 0.008), false);
  // Flush door handle
  const h = proj.find('side', 2.69, 0.805, p => p[2] > 0.7); put('paint', blob([h.p[0], h.p[1], h.p[2] + 0.001], [0.095, 0.014, 0.011], 3));
  // One hexagonal exhaust in the middle of the diffuser, fins beside it
  // Its rim leans with the diffuser face, 1 cm proud of it, so its lower edge does not stand out below the tail as a sliver
  const tip = (y: number): number => Math.min(4.492, proj.find('front', 0, y, p => p[0] > 4).p[0] - 0.035 + 0.01);
  const frame: V3[] = [], hx = HEX(0.142, 0.062); hx.forEach((p, i) => { const n = hx[(i + 1) % 6]; for (const t of [0.06, 0.5, 0.94]) { const y = mix(p[1], n[1], t); frame.push([tip(y), y, mix(p[0], n[0], t)]); } });
  put('chrome', tube(frame, 0.0085, true), false);
  const pipe: V3[][] = [0, -0.092].map(d => hx.map(([z, y]): V3 => [tip(y) + d, mix(0.275, y, d < 0 ? 0.9 : 1), z * (d < 0 ? 0.92 : 1)])), g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(hx.flatMap((_, i) => { const j = (i + 1) % 6; return [pipe[0][i], pipe[1][i], pipe[0][j], pipe[0][j], pipe[1][i], pipe[1][j]].flatMap(p => k.w(p).toArray()); }), 3)); g.computeVertexNormals(); put('chrome', g, false);
  put('cabin', plate(HEX(0.135, 0.058), 'front', Math.min(...hx.map(([, y]) => tip(y))) - 0.07, 0.006, 0), false);
  // Fins: each stands 1.5 cm proud of the sloping diffuser face and no lower, so nothing hangs under the tail in profile
  const face = (z: number, y: number): number => proj.find('front', z, y, p => p[0] > 4).p[0] - 0.035;
  for (const z of [0.3, 0.46, 0.62]) {
    const edge = [0.3, 0.27, 0.24, 0.215, 0.195].map((y): P2 => [face(z, y) + 0.015, y]), lo = edge[edge.length - 1];
    put('gloss', plate([[edge[0][0] - 0.14, 0.3], ...edge, [lo[0] - 0.14, lo[1]]], 'side', z - 0.004, 0.008, 0.0015));
  }
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, 0.533, 4.556 - mid); put('plate', pl, false);
}

function cabin({ put, plate, tube, blob, mid, q }: Kit): void {
  put('cabin', plate([[1.5, 0.6], [1.62, 0.88], [1.98, 0.915], [2.1, 0.72], [2.12, 0.5], [3.05, 0.42], [3.2, 0.84], [3.7, 0.94], [3.7, 0.4], [1.5, 0.4]], 'side', -0.62, 1.24, 0), false);
  put('cabin', plate([[2.1, 1.19], [2.4, 1.25], [2.7, 1.248], [2.98, 1.19], [2.98, 1.16], [2.7, 1.222], [2.4, 1.224], [2.12, 1.17]], 'side', -0.37, 0.74, 0), false); // headliner: without it the sky shows straight through the glass
  const hero = q === 'hero', N = hero ? 16 : 10; // 16 keeps the hero car inside its 210k triangles
  for (const z of [0.36, -0.36]) for (const part of ['back', 'base'] as const) {
    const g = new THREE.SphereGeometry(1, N, N), p = g.getAttribute('position');
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), y = p.getY(i), d = p.getZ(i), k = Math.pow(Math.abs(x) ** 3.4 + Math.abs(y) ** 3.4 + Math.abs(d) ** 3.4, -1 / 3.4), a = x * k, b = y * k, c = d * k;
      if (part === 'back') { const w = 0.235 - 0.115 * smooth(0.3, 0.72, b), bol = 0.05 * smooth(0.5, 0.95, Math.abs(a)) * (1 - smooth(0.2, 0.6, b)); p.setXYZ(i, a * w + z, 0.8 + b * 0.35, 2.86 - mid + b * 0.1 + c * 0.07 - bol * (c < 0 ? 1 : 0)); }
      else p.setXYZ(i, a * 0.24 + z, 0.5 + b * 0.09 + 0.045 * smooth(0.55, 0.95, Math.abs(a)) * (b > 0 ? 1 : 0), 2.55 - mid + c * 0.27);
    }
    g.computeVertexNormals(); put('seat', g, false);
  }
  const sw = new THREE.TorusGeometry(0.175, 0.014, hero ? 10 : 6, hero ? 40 : 20); sw.rotateX(-0.35); sw.translate(-0.36, 0.92, 2.18 - mid); put('trim', sw, false);
  put('cabin', blob([2.16, 0.91, -0.36], [0.03, 0.05, 0.06], 2.4), false);
  // Half cage behind the seats
  put('gloss', tube([[3.08, 0.55, 0.56], [3.06, 0.9, 0.555], [3.02, 1.1, 0.49], [3.0, 1.185, 0.36], [3.0, 1.215, 0]], 0.017)); put('gloss', tube([[3.02, 1.12, 0.46], [3.35, 0.98, 0.44], [3.6, 0.85, 0.42]], 0.015));
}

export const design: CarDesign = { id: 'falke', dim: DIM, body, regions, shutLines, extras, cabin, farExtras: k => wing(k, false), ownHousings: true, fineNormals: true, wheel: wheelParts };
