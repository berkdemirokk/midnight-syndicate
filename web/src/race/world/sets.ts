/** The few things on each lap a driver remembers: gates and bridges over the road, crowns meeting overhead, canopies of lanterns, umbrellas or flags.
 *  All stand clear of the carriageway and keep at least 6.2 m above it, and never where a side lane runs. Sites are found, not typed in, so new lanes
 *  and new bends move them out of the way. Gates and bridges go into the never-thinned bags, to be read from far down the street. */
import { BARK, BRICK, LEAF, DISTRICT, RAIL } from './atlas';
import type { Glow, Pair } from './dress';
import type { Block } from './hour';
import { BEND, H, KERB, hex, mul, seeded, type Bag, type Layout, type Look, type RGB, type Rnd } from './kit';
import type { PlaceId } from '../place';

const WARM: RGB = [1, 0.66, 0.34];
/** x: half the distance between the two walls; b: where the piece is built, origin on the centre line, +z back down the road. */
interface Site { b: Bag; x: number; s: number; r: Rnd; glow: Glow[]; }

const face = (b: Bag, x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k);
/** A board with the district's name, facing the driver and, behind, the other way. */
const board = (b: Bag, w: number, y: number, z: number): void => { const k: Look = { c: [1, 0.94, 0.86], cell: DISTRICT, glow: 0.8 }, h = w / 8; face(b, -w / 2, w / 2, y, y + h, z, k); b.quad([w / 2, y, -z], [-w / 2, y, -z], [-w / 2, y + h, -z], [w / 2, y + h, -z], k); };
/** Lamps at the foot of the two piers wash the stone at night. */
const floods = ({ b, x }: Site, i: number): void => { for (const e of [-1, 1]) for (const z of [2, -2]) b.extra.push({ p: b.point(e * (x - 1.2), 4.2, z), i, c: WARM }); };

/** A stone gate the road runs through: two piers against the walls, one flat arch, cornices, a tiled or coped crown, a name stone. */
const gate = (o: Site, stone: RGB, trim: RGB, cap: RGB, brick: boolean): void => {
  const { b, x } = o, spring = 5.6, rise = 2.5, top = 10.2, D = 1.15, W = 1.4, a = x - W / 2, N = 14, k: Look = { c: stone, cell: brick ? BRICK : undefined }, t: Look = { c: trim }, t2: Look = { c: mul(trim, 0.72) };
  floods(o, 26);
  for (const e of [-1, 1]) { b.box(W, spring, D * 2, e * x, KERB + spring / 2, 0, k, 'lrfk'); b.box(W + 0.3, 0.7, D * 2 + 0.3, e * x, KERB + 0.35, 0, t, 'lrtfk'); b.box(W + 0.34, 0.3, D * 2 + 0.34, e * x, spring, 0, t, 'lrtbfk'); }
  const Y = (u: number): number => spring + rise * Math.sqrt(Math.max(0, 1 - (u / a) ** 2) * 0.75 + 0.25 * (1 - (u / a) ** 2));
  for (let i = 0; i < N; i++) { const u = -a + (2 * a * i) / N, v = -a + (2 * a * (i + 1)) / N, p = Y(u), q = Y(v);
    b.quad([u, p, D], [v, q, D], [v, top, D], [u, top, D], k); b.quad([v, q, -D], [u, p, -D], [u, top, -D], [v, top, -D], k); // the two faces
    b.quad([u, p, -D], [v, q, -D], [v, q, D], [u, p, D], { c: mul(stone, 0.5), glow: 0.1 }); // the soffit
    const gu = (v - u) * 0.07; // the joint between one wedge stone and the next
    for (const e of [1, -1]) { const [l, h, m, n] = e > 0 ? [u + gu, Y(u + gu), v - gu, Y(v - gu)] : [v - gu, Y(v - gu), u + gu, Y(u + gu)], z = e * (D + 0.2), deep = i % 2 ? 0.75 : 0.55;
      b.quad([l, h, z], [m, n, z], [m, n + deep, z], [l, h + deep, z], i % 2 ? t : t2); b.quad([l, h, e * D], [m, n, e * D], [m, n, z], [l, h, z], { c: mul(trim, 0.45) }); }
    b.quad([u, p - 0.1, -0.3], [v, q - 0.1, -0.3], [v, q - 0.1, 0.3], [u, p - 0.1, 0.3], t2); } // a rib under the vault
  for (const e of [1, -1]) { b.box(0.62, 1.05, 0.34, 0, Y(0) + 0.42, e * (D + 0.17), t, 'lrtbfk'); for (const u of [-a + 1.05, a - 1.05]) { b.box(0.95, 0.95, 0.12, u, 8.05, e * (D + 0.06), t, 'lrtbfk'); b.box(0.55, 0.55, 0.12, u, 8.05, e * (D + 0.14), t2, 'lrtbfk'); } }
  for (const e of [-1, 1]) face(b, e * x - W / 2, e * x + W / 2, spring, top, D, k);
  for (const e of [-1, 1]) b.quad([e * x + W / 2, spring, -D], [e * x - W / 2, spring, -D], [e * x - W / 2, top, -D], [e * x + W / 2, top, -D], k);
  b.box(x * 2 + W + 0.5, 0.34, D * 2 + 0.5, 0, top + 0.17, 0, t, 'lrtbfk'); b.box(x * 2 + W, 0.7, D * 2 - 0.1, 0, top + 0.69, 0, k, 'lrfk'); b.box(x * 2 + W + 0.34, 0.2, D * 2 + 0.3, 0, top + 1.14, 0, { c: cap }, 'lrtbfk');
  for (let u = -x; u <= x + 0.1; u += x / 4) b.box(0.42, 0.7, 0.42, u, top + 1.59, 0, t, 'lrtfk'); // posts along the crown break the straight line against the sky
  face(b, -2.9, 2.9, top - 1.35, top - 0.35, D + 0.06, t); board(b, 5.2, top - 1.17, D + 0.09); b.extra.length = 0;
};

/** A footbridge: slim posts at the walls, a deck with a railing both sides, a long lit board on each face, stair boxes that reach the pavement. */
const footbridge = (o: Site, steel: RGB, edge: RGB): void => {
  const { b, x } = o, y = 7, D = 1.3, k: Look = { c: steel, gloss: 0.3 }, rail: Look = { c: [1, 1, 1], cell: RAIL };
  floods(o, 18);
  for (const e of [-1, 1]) { for (const z of [D - 0.2, -D + 0.2]) b.box(0.3, y, 0.3, e * x, KERB + y / 2, z, k, 'lrfk'); b.box(1, 1.6, D * 2 + 0.2, e * (x + 0.15), y + 0.9, 0, k, 'lrtfk'); b.box(1.3, 0.18, D * 2 + 0.5, e * (x + 0.15), y + 1.8, 0, { c: edge }, 'lrtbfk'); }
  b.box(x * 2, 1.15, D * 2, 0, y - 0.075, 0, k, 'tbfk'); for (let u = 4.1; u < x - 0.3; u += 1.5) for (const e of [-1, 1]) for (const z of [D + 0.05, -D - 0.05]) b.box(0.16, 1.15, 0.1, e * u, y - 0.075, z, { c: mul(steel, 0.65) }, 'lrfk'); /* a deep girder: seen from far down the road it is the bridge */ for (const z of [D + 0.07, -D - 0.07]) for (const h of [y - 0.62, y + 0.47]) b.box(x * 2, 0.13, 0.14, 0, h, z, { c: edge, glow: 0.35 }, 'tbfk');
  for (const z of [D, -D]) { b.quad([-x, y + 0.5, z], [x, y + 0.5, z], [x, y + 1.55, z], [-x, y + 1.55, z], rail, [0, 0, 1, 1]); b.box(x * 2, 0.08, 0.12, 0, y + 1.58, z, { c: edge }, 'tbfk'); }
  for (let u = -x + 2.4; u < x - 1; u += 3.2) b.box(0.16, 0.14, D * 2 - 0.2, u, y - 0.71, 0, { c: mul(steel, 0.6) }, 'bfk');
  board(b, 7.2, y - 0.28, D + 0.08); b.extra.length = 0;
};

/** A red shrine gate: two leaning columns, the curved top beam with its dark roof, the tie beam and a plaque. */
const torii = (o: Site): void => {
  const { b, x } = o, red: Look = { c: hex(0xc2381c), gloss: 0.35 }, dark: Look = { c: hex(0x1c1a1a) }, N = 10, W = x + 1.3; floods(o, 30);
  for (const e of [-1, 1]) { b.tube([[e * x, KERB, 0], [e * (x - 0.3), 8.6, 0]], [0.46, 0.36], 8, red); b.lathe([[0.62, 0], [0.6, 0.55], [0.46, 0.62]], 8, dark, e * x, KERB); }
  b.box(x * 2 + 1.2, 0.5, 0.42, 0, 7.45, 0, red, 'lrtbfk');
  const Y = (u: number): number => 8.75 + 0.75 * (u / W) ** 4;
  for (let i = 0; i < N; i++) { const u = -W + (2 * W * i) / N, v = -W + (2 * W * (i + 1)) / N;
    for (const [y0, y1, z, k] of [[0, 0.55, 0.36, red], [0.55, 0.95, 0.48, dark]] as const) { b.quad([u, Y(u) + y0, z], [v, Y(v) + y0, z], [v, Y(v) + y1, z], [u, Y(u) + y1, z], k); b.quad([v, Y(v) + y0, -z], [u, Y(u) + y0, -z], [u, Y(u) + y1, -z], [v, Y(v) + y1, -z], k); b.quad([u, Y(u) + y0, -z], [v, Y(v) + y0, -z], [v, Y(v) + y0, z], [u, Y(u) + y0, z], k); b.quad([u, Y(u) + y1, z], [v, Y(v) + y1, z], [v, Y(v) + y1, -z], [u, Y(u) + y1, -z], k); } }
  b.box(2.2, 1.15, 0.3, 0, 8.22, 0, dark, 'lrfk'); board(b, 2, 8.1, 0.17); b.extra.length = 0;
};

/** A market street's entrance: two lit posts, a bowed sign band with the name in big boards, paper lanterns in a row under it. */
const entrance = (o: Site, steel: RGB, lit: RGB): void => {
  const { b, x } = o, k: Look = { c: steel, gloss: 0.5 }, N = 12, Y = (u: number): number => 7.6 + 1.9 * (1 - (u / x) ** 2); floods(o, 18);
  for (const e of [-1, 1]) { b.box(0.5, 7.8, 0.5, e * x, KERB + 3.9, 0, k, 'lrfk'); b.box(0.16, 6.6, 0.56, e * (x - 0.32), KERB + 3.6, 0, { c: lit, glow: 1.3 }, 'lrfk'); b.lathe([[0.05, 0], [0.4, 0.4], [0, 0.8]], 6, { c: lit, glow: 2 }, e * x, 8); }
  for (let i = 0; i < N; i++) { const u = -x + (2 * x * i) / N, v = -x + (2 * x * (i + 1)) / N; for (const [y0, y1, z, l] of [[0, 1.3, 0.14, k], [-0.16, 0, 0.18, { c: lit, glow: 1.6 }], [1.3, 1.46, 0.18, { c: lit, glow: 1.6 }]] as const) { b.quad([u, Y(u) + y0 - 1, z], [v, Y(v) + y0 - 1, z], [v, Y(v) + y1 - 1, z], [u, Y(u) + y1 - 1, z], l); b.quad([v, Y(v) + y0 - 1, -z], [u, Y(u) + y0 - 1, -z], [u, Y(u) + y1 - 1, -z], [v, Y(v) + y1 - 1, -z], l); } }
  b.box(6.6, 1.15, 0.5, 0, 9.05, 0, { c: hex(0x14100e) }, 'lrtbfk'); board(b, 6.3, 8.66, 0.28); b.extra.length = 0;
};

/** Lines strung from wall to wall, n of them, `gap` apart, each hung with something. */
type Hung = 'lantern' | 'umbrella' | 'flag' | 'sail' | 'banner';
const BRIGHT = [0xc8262c, 0xe8b020, 0x1f7a8c, 0xf2ece0, 0x2f7d46, 0xd8602a, 0x7a3a8a, 0x2458a8].map(hex);
const lines = (o: Site, what: Hung, n: number, gap: number, full: boolean, cols: readonly RGB[] = BRIGHT): void => {
  const { b, x, r, glow } = o, wire: Look = { c: [0.012, 0.012, 0.012] };
  for (let l = 0; l < n; l++) { const z = -l * gap, high = 8.4 + (what === 'umbrella' ? 0 : (l % 2) * 0.5) + (what === 'banner' ? 0.75 : 0) /* banners hang 2 m: the line goes up so they stay 6.2 m clear */, sag = 0.9, Y = (u: number): number => high - sag * (1 - (u / x) ** 2), S = full ? 10 : 4;
    for (let i = 0; i < S; i++) { const u = -x + (2 * x * i) / S, v = -x + (2 * x * (i + 1)) / S, t = full ? 0.016 : 0.028; b.quad([u, Y(u) - t, z], [v, Y(v) - t, z], [v, Y(v) + t, z], [u, Y(u) + t, z], wire); }
    const c = (i: number): RGB => cols[(i + l * 3) % cols.length];
    if (what === 'sail') { // cloths stretched between this line and the next, every other bay, sagging
      if (l % 2) continue; const k: Look = { c: mul(c(l), 1.1), glow: 0.16 }; for (let i = 0; i < 8; i++) { const u = -x + 1 + ((2 * x - 2) * i) / 8, v = -x + 1 + ((2 * x - 2) * (i + 1)) / 8, f = i % 2 ? k : { c: hex(0xe8e0cc), glow: 0.16 }; b.quad([u, Y(u) - 0.05, z], [v, Y(v) - 0.05, z], [v, Y(v) - 0.5, z - gap * 0.7], [u, Y(u) - 0.5, z - gap * 0.7], f); } continue; }
    const step = what === 'umbrella' ? 1.9 : what === 'banner' ? 2.4 : what === 'lantern' ? 1.35 : 0.62;
    for (let u = -x + 1 + (l % 2) * step * 0.5, i = 0; u < x - 0.8; u += step, i++) { const y = Y(u);
      if (what === 'flag') face3(b, [u, y], [u + 0.44, Y(u + 0.44)], [u + 0.22, y - 0.62], z, { c: mul(c(i), 1.1), glow: 0.2, sway: full ? 0.07 : 0 });
      else if (what === 'banner') { const k: Look = { c: c(i), glow: 0.2, sway: full ? 0.05 : 0, hang: 'v' }; b.quad([u, y - 2, z], [u + 0.8, Y(u + 0.8) - 2, z], [u + 0.8, Y(u + 0.8), z], [u, y, z], k); face(b, u + 0.14, u + 0.66, y - 1.2, y - 0.68, z + 0.02, { c: hex(0xf2ece0), glow: 0.3 }); }
      else if (what === 'umbrella') { const k: Look = { c: c(i + (r() < 0.3 ? 1 : 0)), glow: 0.14 }, Z = z + (r() - 0.5) * 0.5, top = y - 0.05 + (r() - 0.5) * 0.25; b.lathe([[0.95, -0.42], [0.66, -0.14], [0, 0]], full ? 8 : 5, k, u, top, Z); if (full) b.box(0.04, 0.6, 0.04, u, top - 0.3, Z, wire, 'lf'); }
      else { const h = 0.52; b.lathe(full ? [[0.08, 0], [0.24, 0.12], [0.24, h - 0.12], [0.08, h]] : [[0.1, 0], [0.24, h / 2], [0.1, h]], full ? 7 : 4, { c: c(i), glow: 1.15 }, u, y - h - 0.06, z); if (full && i % 2 === 0) glow.push({ p: b.point(u, y - 0.35, z), c: [1.1, 0.55, 0.22], size: 0.8 }); } } }
};
const face3 = (b: Bag, p: [number, number], q: [number, number], t: [number, number], z: number, k: Look): void => b.tri([t[0], t[1], z], [q[0], q[1], z], [p[0], p[1], z], k);

/** Old trees from both pavements whose crowns meet over the road: a leaning trunk and two limbs, a ceiling of leaf sprays. tint colours the leaves. */
const crowns = (o: Site, tint: RGB, full: boolean): void => {
  const { b, x, r } = o, bark: Look = { c: [1, 1, 1], cell: BARK };
  for (const e of [-1, 1]) { const foot = e * (x - 0.75), mid = e * (x - 1.9), lean = r() - 0.5;
    b.tube([[foot, KERB, 0], [foot - e * 0.1, 2.6, 0], [mid, 5.6, lean], [e * 6.4, 8.1, lean * 2]], [0.42, 0.3, 0.2, 0.08], full ? 6 : 3, bark);
    b.tube([[mid, 5.6, lean], [e * 8.2, 8.4, -1.5 - r()], [e * 3.2, 9.4, -2.4]], [0.16, 0.1, 0.04], full ? 4 : 3, bark); }
  const n = full ? 128 : 44, size = full ? 1.05 : 1.75;
  for (let i = 0; i < n; i++) { const u = ((i + r()) / n) * 2 - 1, cx = u * (x - 0.6), arch = 1 - u * u * 0.35, cy = 7.6 + arch * 1.5 + (r() - 0.35) * 1.8, cz = (r() - 0.5) * 6.4, z = (0.62 + r() * 0.5) * size, t = (r() - 0.5) * 2.4, c = Math.cos(t * 0.5) * z, d = Math.sin(t * 0.5) * z, lie = (r() - 0.5) * z;
    const look: Look = { c: mul(tint, 0.62 + r() * 0.55 + Math.max(0, cy - 8.6) * 0.3), cell: LEAF[i % 2], leaf: true, sway: full ? 0.07 : 0 }, N: RGB = [u * 0.4, 0.9, (r() - 0.5) * 0.8];
    // stood well up, or from the road ahead they are seen edge on and the roof reads as scattered leaves
    b.quad([cx - c, cy - d - z * 0.72, cz - lie], [cx + c, cy + d - z * 0.72, cz - lie], [cx + c, cy + d + z * 0.72, cz + lie], [cx - c, cy - d + z * 0.72, cz + lie], look, [0, 0, 1, 1], [N, N, N, N]); }
};

/** One piece: where round the lap (0 to 1) it would like to stand, how long it is, and what builds it. solid: drawn to any distance; shade: the
 *  height under which its mass keeps the sun off (0: none, leaves shade by themselves). */
interface Piece { at: number; len?: number; /** metres between repeats along len */ each?: number; solid?: boolean; shade?: number; make: (o: Site, full: boolean) => void; }
const G = (at: number, stone: number, trim: number, cap: number, brick = false): Piece => ({ at, solid: true, shade: 8, make: o => gate(o, hex(stone), hex(trim), hex(cap), brick) });
const F = (at: number, steel: number, edge: number): Piece => ({ at, solid: true, shade: 7, make: o => footbridge(o, hex(steel), hex(edge)) });
const L = (at: number, what: Hung, n: number, gap: number, cols?: number[]): Piece => ({ at, len: n * gap, make: (o, full) => lines(o, what, full ? n : n, gap, full, cols?.map(hex)) });
const T = (at: number, tint: number, n = 4): Piece => ({ at, len: n * 8, each: 8, make: (o, full) => crowns(o, hex(tint), full) });
const M = (at: number): Piece => ({ at, len: 27, each: 9, solid: true, make: o => torii(o) });
const E = (at: number, steel: number, lit: number): Piece => ({ at, solid: true, make: o => entrance(o, hex(steel), hex(lit)) });
const PIECES: Record<PlaceId, Piece[]> = {
  coast: [T(0.08, 0xffffff, 5), F(0.42, 0x7a5a3a, 0xd8c8a0), T(0.72, 0xf4ffd8)],
  beyoglu: [L(0.14, 'flag', 7, 4), G(0.45, 0xc8bca4, 0xe4dcc8, 0x6a625a), L(0.74, 'lantern', 5, 6, [0xf0c060, 0xe8e0c8])],
  nisantasi: [T(0.1, 0xffffff, 6), L(0.42, 'banner', 3, 14, [0x1c3a5a, 0xe8e0d0]), T(0.7, 0xffe8b0)],
  bagdat: [T(0.12, 0xffffff, 7), F(0.45, 0xe4e0d4, 0x8a2028), T(0.75, 0xffd890, 5)],
  galata: [G(0.16, 0x8a7a68, 0xb4a890, 0x4a423a), L(0.46, 'umbrella', 9, 1.9), G(0.76, 0xb08a70, 0xd8c8b0, 0x6a3a2a, true)],
  yildirim: [F(0.14, 0xd8a020, 0x2a2c30), L(0.4, 'flag', 8, 3.4), F(0.7, 0x3a6a9a, 0xe8e4d8)],
  balat: [L(0.4, 'umbrella', 11, 1.85), G(0.62, 0xc89078, 0xe4d8c4, 0x7a3a2a, true), L(0.82, 'flag', 7, 3.6)],
  tokyo: [F(0.14, 0x2a6a68, 0xe8ecec), E(0.46, 0x22242c, 0xff4a7a), F(0.74, 0x3a3e48, 0x4ac8ff)],
  napoli: [L(0.12, 'flag', 7, 3.4, [0x2458a8, 0xf2ece0, 0x5ab0e0]), G(0.55, 0xd8a85a, 0xe8ddc0, 0x8a4a2a), L(0.82, 'sail', 8, 3, [0xc8262c, 0xe8b020])],
  como: [T(0.1, 0xffffff, 5), G(0.5, 0xb8b0a0, 0xd8d0c0, 0x6a4a3a), L(0.8, 'banner', 3, 12, [0x8a2028, 0x2f5a44])],
  roma: [G(0.1, 0xdcc8a4, 0xf0e4c8, 0xa89474), T(0.38, 0xc8d8b0, 4), G(0.66, 0xc07848, 0xe8d8b8, 0x8a5a3a, true)],
  osaka: [E(0.14, 0x8a1c18, 0xffc040), L(0.44, 'lantern', 8, 3.4, [0xe03018, 0xf0e8d8]), E(0.72, 0x14406a, 0x60e0ff)],
  kyoto: [M(0.16), T(0.45, 0xff9a60, 5), L(0.74, 'lantern', 7, 4.2, [0xf4e4c0])],
  izmir: [L(0.14, 'flag', 5, 5, [0x2c78a8, 0xf2ece0]), L(0.66, 'sail', 8, 3, [0x1f7a8c, 0xd8602a]), G(0.86, 0xe8dfc8, 0x2c6a8a, 0xb0603a)],
  ankara: [F(0.14, 0x9a968c, 0xc8262c), L(0.42, 'banner', 4, 12, [0xc8262c, 0xf2ece0]), T(0.74, 0xf0e890, 5)],
};

/** Builds the lap's set pieces; returns what they shade. lit: the never-thinned bag of the chunk at s. */
export const setPieces = (lay: Layout, pick: (s: number) => Pair, lit: (s: number) => Bag, glow: Glow[]): Block[] => {
  const t = lay.t, len = t.length, x = H + lay.walk - 0.75, shade: Block[] = [], taken: [number, number][] = [];
  /** Straight enough, no lane, no landmark or open square, clear of the other pieces, from a to b. */
  const free = (a: number, b: number): boolean => { if (a < 45 || b > len - 30 || taken.some(([p, q]) => b > p - 40 && a < q + 40)) return false; for (let s = a - 8; s <= b + 8; s += 4) if (t.way(s) || lay.lot(s, 1) || lay.lot(s, -1) || lay.bend(s, 8) > BEND * (b - a > 4 ? 1.4 : 0.7)) return false; return true; };
  PIECES[t.place].forEach((p, i) => {
    let long = p.len ?? 2, from = -1; for (; long >= 2 && from < 0; long = long > 8 ? long * 0.6 : 0) for (let o = 0; o < len && from < 0; o += 3) { const s = (p.at * len + o) % len; if (free(s, s + long)) from = s; }
    if (from < 0) return; long = Math.min(p.len ?? 2, len); while (!free(from, from + long) && long > 2) long -= 4; long = Math.max(2, long); taken.push([from, from + long]);
    const site = (b: Bag, s: number, seed: number): Site => { b.at(s, 0); return { b, x, s: Math.round(s), r: seeded(seed * 97 + i * 13 + 5), glow }; };
    // a canopy of lines is one station, its lines running on down the road; crowns and shrine gates repeat
    const stations = p.each ? Array.from({ length: Math.max(1, Math.round(long / p.each)) }, (_, k) => from + k * p.each!) : [from];
    for (const [k, s] of stations.entries()) {
      if (p.solid) p.make(site(lit(s), s, k + 1), true);
      else for (const [b, full] of [[pick(s).near, true], [pick(s).far, false]] as const) p.make(site(b, s, k + 1), full);
      if (p.shade) { const q = t.at(s, 0); shade.push({ x: q.x + Math.sin(q.h) * 1.2, z: q.z + Math.cos(q.h) * 1.2, turn: q.h, half: x, deep: 2.4, high: p.shade }); }
    }
  });
  return shade;
};
