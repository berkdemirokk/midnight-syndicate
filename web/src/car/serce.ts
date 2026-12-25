/**
 * Bosfor Serçe: pressed-steel step-through scooter. Original design, drawn in sheets/serce.svg. Street life, not a race car.
 *
 * Built into the city's Bag (world/kit.ts), so it takes the baked street light like every other prop. Local frame as
 * Bag.at(): -Z forward, +X right, metres, ground at y = 0. Wheels, handlebar and body are separate calls so it can ride.
 */
import * as THREE from 'three';
import { hex, type Bag, type Look, type RGB } from '../race/world/kit';

export const SERCE_PAINTS = [0x9cc4b4, 0xe4dcc4, 0xa8202a, 0x6f98b4, 0xc89a30, 0x4a5a4a].map(hex);
export const SERCE_WHEEL = { r: 0.2, front: -0.62, rear: 0.56 };
/** Where a seated rider's parts go. The figure itself comes from world/people; nothing is drawn here. */
export const SERCE_RIDER = { hip: [0, 0.8, 0.22], handL: [-0.3, 1.02, -0.4], handR: [0.3, 1.02, -0.4], footL: [-0.12, 0.3, -0.18], footR: [0.12, 0.3, -0.18] } as const;
const CHROME: Look = { c: hex(0xb8bcc2), gloss: 1 }, RUBBER: Look = { c: hex(0x101113) }, SEAT: Look = { c: hex(0x3a281c), gloss: 0.35 };

/** Smooth curve through rows of numbers, evaluated per column: u in [0, 1]. */
const along = (rows: readonly number[][]): ((u: number) => number[]) => {
  const n = rows.length - 1;
  return u => { const x = Math.min(n - 1e-6, Math.max(0, u * n)), i = Math.floor(x), t = x - i; return rows[0].map((_, k) => {
    const a = rows[Math.max(0, i - 1)][k], b = rows[i][k], c = rows[i + 1][k], d = rows[Math.min(n, i + 2)][k];
    return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t); }); };
};
/** A surface from f(u, v). Front faces look along du × dv. */
const grid = (b: Bag, nu: number, nv: number, f: (u: number, v: number) => RGB, k: Look): void => {
  const id: number[] = [], e = 1e-3, a = new THREE.Vector3(), c = new THREE.Vector3(), cl = (x: number): number => Math.min(1 - e, Math.max(e, x));
  for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) {
    const u = i / nu, v = j / nv, U = cl(u), V = cl(v), p = f(u, v), p0 = f(U - e, V), p1 = f(U + e, V), q0 = f(U, V - e), q1 = f(U, V + e);
    a.set(p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]); c.set(q1[0] - q0[0], q1[1] - q0[1], q1[2] - q0[2]); a.cross(c).normalize();
    id.push(b.vert(...p, a.x, a.y, a.z, u, v, k));
  }
  for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const A = id[i * (nv + 1) + j], B = id[(i + 1) * (nv + 1) + j]; b.i.push(A, B, B + 1, A, B + 1, A + 1); }
};
/** Pressed panel: painted outside, the same shape facing back for its inside. */
const panel = (b: Bag, nu: number, nv: number, f: (u: number, v: number) => RGB, out: Look, back: Look, t: number, dir: RGB): void => {
  grid(b, nu, nv, f, out); grid(b, nu, nv, (u, v) => { const p = f(u, 1 - v); return [p[0] - dir[0] * t, p[1] - dir[1] * t, p[2] - dir[2] * t]; }, back);
};
/** Closed body along Z from rows [z, centre height, half width, half height]; pow > 2 squares the section. */
const hull = (b: Bag, rows: number[][], x: number, nu: number, nv: number, pow: number, k: Look): void => {
  const at = along(rows), se = (c: number): number => Math.sign(c) * Math.abs(c) ** (2 / pow);
  grid(b, nu, nv, (u, v) => { const [z, y, w, h] = at(u), a = -v * Math.PI * 2; return [x + Math.max(0, w) * se(Math.cos(a)), y + Math.max(0, h) * se(Math.sin(a)), z]; }, k);
};

/** One wheel, centred on its own axle (spin about X). */
export const serceWheel = (b: Bag, z: number, y: number, full: boolean): void => {
  const u = b.part(0, y, z, 0, Math.PI / 2), n = full ? 20 : 8;
  b.lathe(full ? [[0.118, -0.036], [0.165, -0.052], [0.19, -0.043], [0.2, -0.018], [0.2, 0.018], [0.19, 0.043], [0.165, 0.052], [0.118, 0.036]] : [[0.118, -0.045], [0.2, -0.02], [0.2, 0.02], [0.118, 0.045]], n, RUBBER);
  for (const s of [-1, 1]) { const P: [number, number][] = full ? [[0.122, s * 0.034], [0.11, s * 0.05], [0.096, s * 0.036], [0.05, s * 0.046], [0.028, s * 0.06], [0, s * 0.062]] : [[0.122, s * 0.036], [0, s * 0.05]]; b.lathe(s > 0 ? P : [...P].reverse(), n, CHROME);
    if (full) for (let i = 0; i < 5; i++) { const a = (i / 5) * Math.PI * 2, t = b.part(Math.cos(a) * 0.072, s * 0.043, Math.sin(a) * 0.072); b.lathe(s > 0 ? [[0.016, 0], [0, 0.003]] : [[0, -0.003], [0.016, 0]], 6, RUBBER); t(); } }
  u();
};

/** Handlebar with its round headlamp, grips, levers and mirrors. */
export const serceBars = (b: Bag, paint: RGB, full: boolean): void => {
  const P: Look = { c: paint, gloss: 0.9 }, n = full ? 14 : 6;
  hull(b, [[-0.575, 0.985, 0.068, 0.068], [-0.545, 0.987, 0.092, 0.086], [-0.49, 0.99, 0.1, 0.08], [-0.43, 0.99, 0.085, 0.055], [-0.4, 0.99, 0.02, 0.02]], 0, full ? 7 : 3, n, 2.3, P);
  const u = b.part(0, 0.985, -0.575, 0, 0, -Math.PI / 2);
  b.lathe([[0.072, -0.012], [0.074, 0.006], [0.062, 0.012]], full ? 16 : 6, CHROME); b.lathe([[0.062, 0.01], [0.044, 0.026], [0, 0.034]], full ? 16 : 6, { c: [1, 0.92, 0.75], glow: 1.6, gloss: 1 }); u();
  for (const s of [-1, 1]) {
    b.tube([[s * 0.07, 0.99, -0.47], [s * 0.19, 1.0, -0.455], [s * 0.34, 1.01, -0.39]], 0.017, full ? 8 : 3, CHROME);
    if (!full) { b.tube([[s * 0.2, 1.0, -0.45], [s * 0.3, 1.18, -0.43]], 0.007, 3, CHROME); b.box(0.09, 0.07, 0.02, s * 0.305, 1.195, -0.43, CHROME, 'fk'); continue; }
    b.tube([[s * 0.25, 1.002, -0.43], [s * 0.35, 1.01, -0.385]], 0.023, 8, RUBBER);
    b.tube([[s * 0.2, 1.0, -0.49], [s * 0.27, 0.995, -0.485], [s * 0.34, 1.0, -0.44]], 0.006, 4, CHROME);
    b.tube([[s * 0.19, 1.01, -0.45], [s * 0.25, 1.11, -0.45], [s * 0.3, 1.19, -0.43]], 0.0065, 5, CHROME);
    const m = b.part(s * 0.31, 1.2, -0.43, 0, 0, Math.PI / 2); b.lathe([[0, -0.022], [0.038, -0.016], [0.056, 0], [0.05, 0.006]], 12, CHROME); b.lathe([[0.05, 0.005], [0, 0.008]], 12, { c: hex(0x2a3038), gloss: 1 }); m();
  }
};

/** Everything that does not turn: leg shield, floor, column, fender, tail, seat. */
export const serceBody = (b: Bag, paint: RGB, full: boolean): void => {
  const P: Look = { c: paint, gloss: 0.9 }, IN: Look = { c: [paint[0] * 0.7, paint[1] * 0.7, paint[2] * 0.7], gloss: 0.5 }, N = (a: number, c: number): number => (full ? a : c);
  // Leg shield: wide at the knees, wrapping back towards the rider
  const shield = along([[0.235, 0.15, -0.34], [0.36, 0.205, -0.39], [0.55, 0.232, -0.44], [0.72, 0.215, -0.47], [0.86, 0.155, -0.49], [0.95, 0.07, -0.485]]);
  const face = (y: number, x: number): number => { const [, w, z] = shield((y - 0.235) / 0.715); return z + 0.14 * Math.min(1, (x / w) ** 2); };
  panel(b, N(12, 4), N(12, 4), (u, v) => { const [y, w, z] = shield(u), a = 2 * v - 1; return [a * w, y, z + 0.14 * a * a]; }, P, IN, 0.018, [0, 0, -1]);
  if (full) for (const s of [-1, 1]) b.tube(Array.from({ length: 10 }, (_, i): RGB => { const [y, w, z] = shield(i / 9); return [s * w, y, z + 0.143]; }), 0.008, 4, CHROME);
  // Horn cover: a long narrow shield, wider at the top, with three bright bars
  if (full) { panel(b, 5, 6, (u, v) => { const y = 0.46 + 0.31 * u, a = 2 * v - 1, x = a * (0.028 + 0.05 * u); return [x, y, face(y, x) - 0.008 - 0.022 * (1 - a * a)]; }, P, IN, 0.01, [0, 0, -1]);
    for (const [y, w] of [[0.56, 0.032], [0.62, 0.04], [0.68, 0.048]]) b.tube([-w, 0, w].map((x): RGB => [x, y, face(y, x) - (x ? 0.029 : 0.037)]), 0.009, 5, CHROME); }
  // Column and fork
  b.tube([[0, 0.44, -0.47], [0, 0.72, -0.46], [0, 0.97, -0.475]], 0.032, N(10, 3), P); b.tube([[0.066, 0.2, -0.62], [0.062, 0.34, -0.56], [0, 0.48, -0.49]], 0.022, N(8, 3), CHROME);
  // Front fender over the wheel
  panel(b, N(12, 4), N(8, 3), (u, v) => { const t = 0.12 + 2.5 * u, a = 2 * v - 1, r = 0.248 - 0.045 * a * a; return [a * 0.092 * (0.55 + 0.45 * Math.sin(Math.PI * Math.min(1, u * 1.1))), 0.2 + r * Math.sin(t), -0.62 - r * Math.cos(t)]; }, P, IN, 0.008, [0, 1, 0]);
  // Floor, with rubber runners
  hull(b, [[-0.37, 0.25, 0.14, 0.018], [-0.3, 0.25, 0.17, 0.028], [0.05, 0.25, 0.16, 0.028], [0.2, 0.27, 0.12, 0.02]], 0, N(8, 2), N(14, 6), 5, P);
  if (full) for (const x of [-0.09, 0, 0.09]) b.box(0.028, 0.008, 0.36, x, 0.283, -0.11, RUBBER, 'lrtfk');
  // Tail: a slim spine under the seat and one bulging cowl each side over the rear wheel
  hull(b, [[0.06, 0.38, 0.03, 0.11], [0.13, 0.48, 0.11, 0.2], [0.3, 0.56, 0.12, 0.15], [0.55, 0.57, 0.12, 0.14], [0.76, 0.58, 0.085, 0.11], [0.87, 0.57, 0.012, 0.03]], 0, N(14, 4), N(16, 6), 2.4, P);
  const cowl = [[0.14, 0.4, 0.008, 0.03], [0.24, 0.42, 0.072, 0.14], [0.42, 0.455, 0.108, 0.19], [0.62, 0.49, 0.1, 0.165], [0.78, 0.535, 0.062, 0.1], [0.88, 0.56, 0.006, 0.014]];
  const side = along(cowl);
  for (const s of [-1, 1]) { hull(b, cowl, s * 0.125, N(14, 4), N(18, 6), 2.3, P);
    // The cowl line: a bright stroke that leaves the floor low and climbs to the tail
    if (full) b.tube(Array.from({ length: 9 }, (_, i): RGB => { const u = 0.1 + (i / 8) * 0.82, [z, y, w, h] = side(u), t = -0.62 + 1.05 * (i / 8) ** 1.5, e = 2 / 2.3; return [s * (0.125 + w * Math.cos(t) ** e + 0.002), y + h * Math.sign(t) * Math.abs(Math.sin(t)) ** e, z]; }), 0.0062, 4, CHROME); }
  // Bench seat
  hull(b, [[0.03, 0.755, 0.01, 0.01], [0.08, 0.765, 0.085, 0.042], [0.24, 0.755, 0.11, 0.05], [0.42, 0.745, 0.13, 0.048], [0.62, 0.76, 0.12, 0.048], [0.72, 0.765, 0.015, 0.015]], 0, N(10, 3), N(14, 6), 2.8, SEAT);
  // Engine and exhaust under the tail
  b.box(0.11, 0.13, 0.2, 0, 0.25, 0.34, { c: hex(0x4a4c50), gloss: 0.5 }, 'lrtfkb'); b.tube([[0.1, 0.22, 0.36], [0.19, 0.19, 0.55], [0.2, 0.22, 0.84]], 0.032, N(10, 3), { c: hex(0x3a3c40), gloss: 0.6 });
  b.box(0.09, 0.06, 0.03, 0, 0.6, 0.875, { c: hex(0xb01410), gloss: 1, glow: 0.5 }, 'lrtfb');
  if (!full) return;
  b.tube([[0.2, 0.218, 0.82], [0.2, 0.222, 0.875]], 0.026, 10, CHROME);
  b.tube([[-0.11, 0.73, 0.6], [-0.1, 0.755, 0.8], [0, 0.76, 0.86], [0.1, 0.755, 0.8], [0.11, 0.73, 0.6]], 0.011, 6, CHROME);
  b.box(0.17, 0.11, 0.008, 0, 0.47, 0.89, { c: hex(0xe0e0da) }, 'f'); b.tube([[0, 0.57, 0.86], [0, 0.49, 0.885]], 0.012, 4, RUBBER);
  b.tube([[-0.08, 0.23, 0.1], [-0.19, 0.03, 0.16]], 0.013, 6, RUBBER);
};

/** The whole scooter. Parked it leans on its side stand (lean in radians); riding, pass lean 0 or the bank angle. */
export const serce = (b: Bag, paint: RGB, full: boolean, lean = 0.1): void => {
  const u = b.part(0, 0, 0, 0, lean);
  serceWheel(b, SERCE_WHEEL.front, SERCE_WHEEL.r, full); serceWheel(b, SERCE_WHEEL.rear, SERCE_WHEEL.r, full);
  serceBody(b, paint, full); serceBars(b, paint, full);
  u();
};
