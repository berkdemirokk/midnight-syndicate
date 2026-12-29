/** What stands along the side lane (src/race/bypass.ts): the arrow gate over its mouth, the parapet on the island, the lights strung over it. */
import * as THREE from 'three';
import { island, outer, type Bypass } from '../bypass';
import type { Glow, Pair } from './dress';
import { Bag, H, KERB, hex, type Layout, type Look } from './kit';
import type { Spot, Wisp } from './life';
import type { Parked } from './traffic';

const STONE: Look = { c: hex(0x8f877a) }, CAP: Look = { c: hex(0xb4ab9b) }, STEEL: Look = { c: hex(0x2c3036), gloss: 0.4 }, BOARD: Look = { c: [0.012, 0.012, 0.014], glow: 1 }, AMBER: Look = { c: [1, 0.36, 0.015], glow: 2 }, WIRE: Look = { c: [0.01, 0.01, 0.01] };

/** Arrowheads pointing up, one over the other, on the face towards the driver. */
const heads = (b: Bag, x: number, y: number, w: number, n: number, z: number): void => {
  for (let i = 0; i < n; i++) for (const e of [-1, 1]) { const o = y + i * w * 0.62, t = w * 0.24, p: [number, number][] = [[0, o + w * 0.42], [e * w * 0.5, o], [e * w * 0.5, o - t], [0, o + w * 0.42 - t]], q = e > 0 ? [p[3], p[2], p[1], p[0]] : [p[2], p[3], p[0], p[1]]; b.quad([x + q[0][0], q[0][1], z], [x + q[1][0], q[1][1], z], [x + q[2][0], q[2][1], z], [x + q[3][0], q[3][1], z], AMBER); }
};

export const sideLane = (lay: Layout, pick: (s: number) => Pair, glow: Glow[], spots: Spot[], wisps: Wisp[], cars: Parked[]): void => {
  const t = lay.t, keep = <T>(list: T[], ok: (o: T) => boolean): void => { const left = list.filter(ok); if (left.length < list.length) { list.length = 0; for (const o of left) list.push(o); } };
  // Nor what the street put on the footway of the tunnel
  const inside = (p: { x: number; z: number }): boolean => { const n = t.near(p.x, p.z, -1); return lay.tunnel(n.s) && Math.abs(n.d) < H + lay.walk + 2; };
  keep(glow, g => !inside(g.p)); keep(wisps, g => !inside(g.p)); keep(spots, p => !lay.tunnel(p.s)); keep(cars, c => !lay.tunnel(c.s) && !lay.tunnel(c.s + 5));
  for (const w of t.bypass) {
    // Whatever the street put here before the lane was cut
    const mid = t.at((w.a + w.b) / 2, 0), reach = (w.b - w.a) / 2 + 30, clear = (p: { x: number; z: number }): boolean => { if (Math.hypot(p.x - mid.x, p.z - mid.z) > reach) return true; const n = t.near(p.x, p.z, -1); return !lay.driven(n.s, n.d); };
    keep(glow, g => clear(g.p)); keep(wisps, g => clear(g.p)); keep(spots, p => p.pose === 'walk' || !(lay.driven(p.s, p.d) || lay.driven(p.s + 0.5, p.d)));
    keep(cars, c => { for (const q of [-0.5, 2.2, 5]) if (lay.lane(c.s + q, Math.sign(c.d)) && (island(w, c.s + q) < (w.near - H) / 2 - 0.4 || lay.driven(c.s + q, c.d))) return false; return true; });
    one(lay, w, pick, glow);
  }
};

const one = (lay: Layout, w: Bypass, pick: (s: number) => Pair, glow: Glow[]): void => {
  const t = lay.t, sd = w.side, c = (H + w.near) / 2, both = (s: number, f: (b: Bag, full: boolean) => void): void => { const p = pick(s); f(p.near, true); f(p.far, false); }, P = (s: number, d: number, y: number): [number, number, number] => { const v = t.at(s, d * sd); return [v.x, y, v.z]; };
  // A low stone wall on the lane's side of the island
  const from = w.a + 74, to = w.b - 74, n = Math.round((to - from) / 3), Y = KERB + 0.72;
  for (let i = 0; i < n; i++) { const a = from + ((to - from) * i) / n, e = from + ((to - from) * (i + 1)) / n, x = (s: number): number => c + island(w, s) - 0.34;
    both(a, (b, full) => { b.origin(a, sd * x(a)); const T = 0.18;
      const wall = (k: number, y0: number, y1: number, look: Look): void => { const [p, q] = k * sd > 0 ? [e, a] : [a, e]; b.quad(P(q, x(q) + k * T, y0), P(p, x(p) + k * T, y0), P(p, x(p) + k * T, y1), P(q, x(q) + k * T, y1), look); };
      wall(1, KERB, Y, STONE); wall(-1, KERB, Y, STONE); const [p, q] = sd > 0 ? [a, e] : [e, a]; b.quad(P(p, x(p) - T, Y), P(p, x(p) + T, Y), P(q, x(q) + T, Y), P(q, x(q) - T, Y), CAP);
      if (i % 4 === 0) { b.at(a, sd * x(a)); b.box(0.5, 1.05, 0.5, 0, KERB + 0.52, 0, STONE, 'lrfk'); b.box(0.6, 0.12, 0.6, 0, KERB + 1.1, 0, CAP, full ? 'lrtfk' : 'tf'); } });
  }
  // The nose of the island: a board with the lane's arrows and one with the road's
  const nose = w.a + 67; both(nose, b => { b.at(nose, sd * c); b.box(0.12, 1.3, 0.12, 0, KERB + 0.65, 0, STEEL, 'lrf'); b.box(1.15, 1.5, 0.08, 0, KERB + 1.7, 0.08, BOARD, 'lrtf'); heads(b, 0, KERB + 1.25, 0.85, 2, 0.14); });
  // The gate: two posts and a beam across the lane, seen from the straight before the bend
  const g = w.a + 80, inn = w.near - 0.35, out = outer(w, g) + 0.5, half = (out - inn) / 2, m = (out + inn) / 2;
  both(g, (b, full) => { b.at(g, sd * out); const back = b.part(-sd * half, 0, 0); /* it stands on the pavement and reaches over the lane */ for (const e of [-1, 1]) b.box(0.26, 5.9, 0.26, e * half, KERB + 2.95, 0, STEEL, 'lrfk'); b.box(half * 2 + 0.3, 1.5, 0.22, 0, 5.35, 0, BOARD, 'lrbtfk'); for (const x of full ? [-2.2, 0, 2.2] : [-2.2, 0, 2.2]) heads(b, x, 4.98, 1.25, 1, 0.125); for (const y of [4.62, 6.08]) b.box(half * 2 + 0.3, 0.05, 0.03, 0, y, 0.13, AMBER, 'f'); back(); });
  { const p = t.at(g, sd * m); glow.push({ p: new THREE.Vector3(p.x, 5.35, p.z), c: [0.45, 0.19, 0.02], size: 3.2 }); }
  if (w.kind === 1) return cover(lay, w, both, P, glow, from, to);
  if (w.kind === 2) sails(w, both, P, from, to);
  // Bulbs from the parapet across to the houses
  for (let s = from + 14; s < to - 8; s += 13) { const x0 = c + island(w, s) - 0.34, x1 = outer(w, s) + 1.7, sag = 0.55, h = (f: number): number => 5 - sag * 4 * f * (1 - f), k = 8;
    both(s, (b, full) => { b.at(s, sd * x0); b.box(0.09, 4.9, 0.09, 0, KERB + 2.45, 0, STEEL, 'lrfk'); b.at(s, 0); const q = full ? k : 3; for (let i = 0; i < q; i++) { const f = i / q, e = (i + 1) / q, [a, z] = sd > 0 ? [f, e] : [e, f], X = (v: number): number => sd * (x0 + (x1 - x0) * v); b.quad([X(a), h(a) - 0.015, 0], [X(z), h(z) - 0.015, 0], [X(z), h(z) + 0.015, 0], [X(a), h(a) + 0.015, 0], WIRE); } });
    for (let i = 1; i < k; i++) { const f = i / k, p = t.at(s, sd * (x0 + (x1 - x0) * f)); glow.push({ p: new THREE.Vector3(p.x, h(f) - 0.12, p.z), c: [2.3, 1.4, 0.65], size: 0.5 }); } }
};

type Both = (s: number, f: (b: Bag, full: boolean) => void) => void; type At = (s: number, d: number, y: number) => [number, number, number];
/** The two feet of anything that spans the lane, metres from the centre line: on the parapet and on the pavement by the houses. */
const feet = (w: Bypass, s: number): [number, number] => [(H + w.near) / 2 + island(w, s) - 0.34, outer(w, s) + 1.45];
/** A quad over the lane between s and e, from x to z of its width, seen from below and from above. */
const roof = (b: Bag, P: At, w: Bypass, s: number, e: number, x: number, z: number, y: (f: number) => number, look: Look): void => {
  const D = (at: number, f: number): number => { const [p, q] = feet(w, at); return p + (q - p) * f; }, [l, r] = w.side > 0 ? [x, z] : [z, x], A = P(e, D(e, l), y(l)), B = P(e, D(e, r), y(r)), C = P(s, D(s, r), y(r)), E = P(s, D(s, l), y(l));
  b.quad(A, B, C, E, look); b.quad(E, C, B, A, look);
};
/** The covered lane, each country in its own way: a bazaar's painted vault, stone arches in Italy, a shopping arcade's lit roof in Japan, red gates in Kyoto. */
const cover = (lay: Layout, w: Bypass, both: Both, P: At, glow: Glow[], from: number, to: number): void => {
  const h = lay.place.houses, kyoto = lay.t.place === 'kyoto', japan = !!h.tokyo || lay.t.place === 'osaka', italy = !!h.italy || lay.t.place === 'roma', gap = kyoto ? 6.5 : italy ? 13 : 9, t = lay.t;
  const rib: Look = { c: hex(kyoto ? 0xc23a1c : japan ? 0x39434c : italy ? 0xb79a74 : 0xa9917a) }, dark: Look = { c: hex(0x1a1614) }, skin: [Look, Look] = japan ? [{ c: [0.62, 0.56, 0.44], glow: 0.42 }, { c: [0.5, 0.52, 0.5], glow: 0.3 }] : [{ c: hex(0xb0543a), glow: 0.16 }, { c: hex(0xd9c7a0), glow: 0.2 }];
  const spring = 4.7, y = (f: number): number => (kyoto ? 5.5 : spring + (italy ? 2.3 : 1.7) * Math.sin(Math.PI * Math.max(0, Math.min(1, f)))), n = Math.floor((to - from - 12) / gap), s0 = from + 6;
  for (let i = 0; i <= n; i++) { const s = s0 + i * gap, [x0, x1] = feet(w, s), k = w.side, X = (f: number): number => k * (x0 + (x1 - x0) * f), T = kyoto ? 0.2 : italy ? 0.45 : 0.16, D = kyoto ? 0.5 : italy ? 0.75 : 0.28;
    both(s, (b, full) => {
      for (const f of [0, 1]) { b.at(s, k * (f ? x1 : x0)); const tall = kyoto ? 6.1 : spring; b.box(T * 2, tall, T * 2, 0, KERB + tall / 2, 0, rib, 'lrfk'); if (kyoto) b.box(T * 2.3, 0.7, T * 2.3, 0, KERB + 0.35, 0, dark, 'lrf'); }
      b.at(s, 0);
      if (kyoto) { const m = X(0.5), l = x1 - x0; b.box(l + 0.6, 0.32, 0.26, m, 5.25, 0, rib, 'lrbtfk'); b.box(l + 1.7, 0.36, 0.46, m, 6.2, 0, rib, 'lrbfk'); b.box(l + 2.1, 0.2, 0.62, m, 6.48, 0, dark, 'lrbtfk'); return; }
      const q = full ? 8 : 4; for (let j = 0; j < q; j++) { let a = j / q, z = (j + 1) / q; if (k < 0) [a, z] = [z, a]; const [xa, xz, ya, yz] = [X(a), X(z), y(a) + KERB, y(z) + KERB];
        b.quad([xa, ya, T], [xz, yz, T], [xz, yz + D, T], [xa, ya + D, T], rib); b.quad([xz, yz, -T], [xa, ya, -T], [xa, ya + D, -T], [xz, yz + D, -T], rib); b.quad([xa, ya, -T], [xz, yz, -T], [xz, yz, T], [xa, ya, T], rib); }
    });
    if (i < n && !italy && !kyoto) both(s, (b, full) => { b.origin(s, k * (x0 + x1) / 2); const q = full ? 6 : 3; for (let j = 0; j < q; j++) roof(b, P, w, s, s + gap, j / q, (j + 1) / q, f => y(f) + KERB + D * 0.6, skin[japan ? +(j === 0 || j === q - 1) : (i + j) % 2]); });
    const lamp = t.at(s + gap / 2, X(0.5)); if (i < n && (!kyoto || i % 2)) glow.push({ p: new THREE.Vector3(lamp.x, kyoto ? 4.9 : 5.3, lamp.z), c: japan && !kyoto ? [2.6, 2.2, 1.5] : [2.6, 1.4, 0.55], size: 1 });
  }
};
/** Strips of cloth from the parapet's poles to the houses, sagging, one colour after another. */
const sails = (w: Bypass, both: Both, P: At, from: number, to: number): void => {
  const dye = [0xc2412d, 0xe8d9b5, 0x1f6f78, 0xe0a030].map(c => ({ c: hex(c), glow: 0.14 }) as Look);
  for (let s = from + 9, i = 0; s < to - 14; s += 13, i++) both(s, (b, full) => { b.origin(s, w.side * feet(w, s)[0]); const q = full ? 5 : 2; for (let j = 0; j < q; j++) roof(b, P, w, s, s + 4.6, j / q, (j + 1) / q, f => 5.9 + 0.5 * f - 2.6 * f * (1 - f) * 0.5, dye[i % 4]); });
};
