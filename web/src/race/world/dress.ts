/** What stands on the pavement and hangs over the street: lamps, trees, parked cars, cafés, people, barriers, garlands. Two versions: near, and far (also used in the mirror). */
import * as THREE from 'three';
import { BARK, CHEVRON, CONCRETE, CRATE, LEAF, MENU, PLANT, RAIL, STAR } from './atlas';
import { SERCE_PAINTS, serce } from '../../car/serce';
import { BEND, H, KERB, LAMP_D, hex, mul, seeded, type Bag, type Layout, type Look, type RGB } from './kit';
import { Fronts, type House } from './houses';
import type { Spot, Wisp } from './life';
import type { Parked } from './traffic';
import { square } from './quay';
import { hr } from './hour';
import { smallThings } from './detail';
import { streetPine } from './roma';
import { palm } from './izmir';
import { bicycle, bins, cart, cat, dish, flag, litter, pot, postbox, vending } from './props';

const IRON = hex(0x1d2024), BLACK = hex(0x0e0f12), WARM: RGB = [1, 0.66, 0.34], WOOD = hex(0x7a5232), P2 = Math.PI * 2;
/** mv: path in metres and speed in rounds per second; fx: blink. See glowMaterial. */
export interface Glow { p: THREE.Vector3; c: RGB; size: number; mv?: readonly [number, number, number, number]; fx?: readonly [number, number]; }
export interface Pair { near: Bag; far: Bag; }

const lamp = (b: Bag, full: boolean): void => {
  const k: Look = { c: hex(0x2a2e33), gloss: full ? 0.5 : 0 }, y = KERB, g: Look = { c: WARM, glow: 5 };
  if (!full) { b.lathe([[0.2, 0], [0.11, 0.9], [0.055, 4.8]], 4, k, 0, y); b.lathe([[0.1, 4.8], [0.2, 5.3], [0, 5.65]], 4, g, 0, y); for (const s of [-1, 1]) { b.quad([0, y + 3.5, 0], [s * 0.82, y + 3.85, 0], [s * 0.82, y + 3.95, 0], [0, y + 3.65, 0], k); b.lathe([[0, 3.95], [0.17, 4.12], [0, 4.3]], 4, { ...g, glow: 3 }, s * 0.82, y); } return; }
  b.lathe([[0.3, 0], [0.3, 0.12], [0.2, 0.2], [0.17, 0.75], [0.22, 0.82], [0.1, 0.95], [0.075, 1.1], [0.06, 3.2], [0.1, 3.3], [0.06, 3.4], [0.05, 4.7], [0.13, 4.78], [0.05, 4.85]], 8, k, 0, y);
  b.lathe([[0.08, 4.85], [0.15, 4.9], [0.22, 5.35], [0.2, 5.38]], 6, g, 0, y); b.lathe([[0.27, 5.36], [0.2, 5.48], [0.09, 5.58], [0.03, 5.62], [0.03, 5.78], [0, 5.82]], 6, k, 0, y);
  for (let i = 0; i < 6; i++) { const a = (i / 6) * P2, c = Math.cos(a), s = Math.sin(a); b.tube([[c * 0.15, y + 4.9, s * 0.15], [c * 0.225, y + 5.36, s * 0.225]], 0.013, 3, k); }
  for (const s of [-1, 1]) { b.tube([[0, y + 3.35, 0], [s * 0.3, y + 3.28, 0], [s * 0.58, y + 3.42, 0], [s * 0.76, y + 3.7, 0], [s * 0.82, y + 3.95, 0]], 0.028, 5, k); b.tube([[0, y + 3.75, 0], [s * 0.2, y + 3.72, 0], [s * 0.36, y + 3.56, 0], [s * 0.3, y + 3.42, 0]], 0.016, 4, k); b.lathe([[0.05, 3.93], [0.12, 3.97], [0.18, 4.12], [0.16, 4.25], [0.07, 4.34], [0, 4.36]], 8, { ...g, glow: 3.4 }, s * 0.82, y); }
};

/** Italy: a slim post with a crook over one hanging lantern. Kyoto: a paper lantern on a timber post. Both carry their light where Istanbul's does. */
const lantern = (b: Bag, full: boolean, sd: number, jp: boolean): void => {
  const y = KERB, g: Look = { c: jp ? [1, 0.82, 0.56] : WARM, glow: jp ? 2.6 : 4.5 };
  if (jp) { const wood: Look = { c: hex(0x3a281a) }, cap: Look = { c: hex(0x1c1a18) }; b.box(0.13, 4.8, 0.13, 0, y + 2.4, 0, wood, full ? 'lrfk' : 'lf'); b.box(0.42, 0.52, 0.42, 0, y + 5.1, 0, g, 'lrfk'); b.lathe([[0.42, 5.36], [0, 5.66]], 4, cap, 0, y); if (full) { b.box(0.5, 0.07, 0.5, 0, y + 4.82, 0, wood, 'lrfk'); for (const x of [-0.21, 0.21]) for (const z of [-0.21, 0.21]) b.box(0.04, 0.52, 0.04, x, y + 5.1, z, cap, x * sd < 0 ? 'lf' : 'rf'); } return; }
  const k: Look = { c: hex(0x20262a), gloss: full ? 0.5 : 0 }, o = sd * 0.55;
  b.lathe(full ? [[0.2, 0], [0.09, 0.5], [0.055, 5.7]] : [[0.12, 0], [0.05, 5.7]], full ? 6 : 3, k, o, y); b.lathe([[0.1, 4.82], [0.24, 5.36]], full ? 6 : 4, g, 0, y); b.lathe([[0.3, 5.36], [0.08, 5.56], [0, 5.62]], full ? 6 : 4, k, 0, y);
  if (full) b.tube([[o, y + 5.6, 0], [o * 0.8, y + 6.05, 0], [o * 0.25, y + 6.1, 0], [0, y + 5.62, 0]], 0.03, 4, k); else b.quad([o, y + 5.65, 0], [0, y + 5.6, 0], [0, y + 5.72, 0], [o, y + 5.77, 0], k);
};

/** The plain street light of a residential quarter: a grey steel pole, one arm out over the road, a flat sodium head lit from below. sd: the side it stands on. */
const streetLight = (b: Bag, full: boolean, sd: number, jp: boolean): void => {
  const tall = !jp && ['bagdat', 'ankara', 'izmir'].includes(b.lay.t.place), k: Look = { c: hex(jp ? 0x8a9296 : tall ? 0x9a9ea2 : 0x5e6266), gloss: full ? 0.4 : 0, glow: tall && hr.lamp > 0 ? 0.42 : undefined }, y = KERB, o = -sd, thin = jp ? 0.65 : 1; // +x is the right of the road, so the arm reaches to -sd; the tall grey masts stay readable at night
  b.lathe([[0.13 * thin, 0], [0.1 * thin, 0.5], [0.06 * thin, 6.1], [0, 6.15]], full ? 6 : 3, k, 0, y); b.tube([[0, y + 5.85, 0], [o * 0.45, y + 6.22, 0], [o * 1.15, y + 6.3, 0]], 0.045, full ? 4 : 3, k);
  b.box(0.78, 0.15, 0.34, o * 1.42, y + 6.26, 0, k, full ? 'lrtfk' : 'tf'); b.box(0.62, 0.04, 0.26, o * 1.42, y + 6.17, 0, { c: jp ? [1, 0.88, 0.7] : WARM, glow: 5 }, 'b');
};
/** Plane tree: leaning trunk with flaking bark, forked limbs, an uneven crown of leaf sprays that grow from the limbs; lamps shine through the sprays. */
export const tree = (b: Bag, r: () => number, full: boolean, pit: boolean): void => {
  const y = KERB, h = 3 + r() * 0.8, lean = (r() - 0.5) * 0.5, lz = (r() - 0.5) * 0.4, bark: Look = { c: [1, 1, 1], cell: BARK }, tips: { p: RGB; s: number }[] = []; if (pit && full) { b.box(1.3, 0.03, 1.3, 0, y + 0.02, 0, { c: hex(0x4a3f32) }, 't'); litter(b, r, 0.2, y + 0.045, 0.1); }
  b.tube([[0, y - 0.05, 0], [0.02, y + 0.35, 0], [lean * 0.3, y + 1.4, lz * 0.3], [lean * 0.7, y + h * 0.75, lz * 0.8], [lean, y + h, lz]], [0.3, 0.2, 0.17, 0.16, 0.13], full ? 8 : 4, bark);
  const n = 5, turn = r() * 6; for (let i = 0; i < n; i++) { const a = turn + (i / n) * P2 + (r() - 0.5) * 0.7, len = 1.1 + r() * 1.1, up = 1 + r() * 1.5, c = Math.cos(a), d = Math.sin(a), m: RGB = [lean + c * len * 0.45, y + h + up * 0.55, lz + d * len * 0.45], e: RGB = [lean + c * len, y + h + up, lz + d * len];
    if (full) b.tube([[lean * 0.8, y + h - 0.55, lz * 0.8], [lean + c * len * 0.16, y + h + up * 0.16, lz + d * len * 0.16], m, e], [0.13, 0.095, 0.06, 0.022], 6, bark); tips.push({ p: e, s: 1 }, { p: [m[0] + d * 0.4, m[1] + 0.75, m[2] - c * 0.4], s: 0.85 }); }
  tips.push({ p: [lean, y + h + 2.5 + r() * 0.7, lz], s: 0.95 }); const mid: RGB = [lean, y + h + 1.3, lz], k = full ? 5 : 1;
  for (const { p, s } of tips) for (let j = 0; j < k; j++) { const rim = j === 4, z = s * (full ? (rim ? 0.32 + r() * 0.16 : 0.5 + r() * 0.42) : 1.15 + r() * 0.3), o = (): number => (full ? (r() - 0.5) * (rim ? 2.5 : 1.35) : 0), x = p[0] + o(), Y = p[1] + o() * 0.7, q = p[2] + o(), t = (r() - 0.5) * 1.7, c = Math.cos(t) * z, d = Math.sin(t) * z, e = (r() - 0.5) * z * 1.1, w = r() < 0.5 ? -1 : 1, N: RGB = [x - mid[0], (Y - mid[1]) * 0.8 + 0.1, q - mid[2]];
    b.quad([x - c * w, Y - z, q - d * w + e], [x + c * w, Y - z, q + d * w + e], [x + c * w, Y + z, q + d * w - e], [x - c * w, Y + z, q - d * w - e], { c: mul([1, 1, 1], (0.6 + r() * 0.6) * (1 + 0.3 * Math.max(-0.5, Math.min(1, Y - mid[1])))), cell: LEAF[b.lay.t.place === 'kyoto' ? (r(), 1) /* all cherry: the city paints its blossom into that frame */ : Math.floor(r() * 2)], leaf: true, sway: full ? 0.075 : 0 }, [0, 0, 1, 1], [N, N, N, N]); }
};

const chair = (b: Bag, x: number, z: number, a: number): void => { const it = b.lay.place.country === 'it', u = b.part(x, KERB, z, a), k: Look = it ? { c: hex(0x1c3a30), gloss: 0.7 } : { c: WOOD };
  if (it) { b.box(0.4, 0.04, 0.4, 0, 0.46, 0, k, 'lrtf'); for (const p of [-0.18, 0.18]) b.quad([p - 0.015, 0.46, 0.19], [p + 0.015, 0.46, 0.19], [p * 0.8 + 0.015, 0.9, 0.24], [p * 0.8 - 0.015, 0.9, 0.24], k); b.quad([-0.16, 0.84, 0.235], [0.16, 0.84, 0.235], [0.1, 0.93, 0.245], [-0.1, 0.93, 0.245], k); for (const [p, q] of [[-0.19, -0.19], [0.19, -0.19], [-0.19, 0.19], [0.19, 0.19]]) b.quad([p - 0.015, 0, q], [p + 0.015, 0, q], [p * 0.85 + 0.015, 0.46, q * 0.85], [p * 0.85 - 0.015, 0.46, q * 0.85], k); u(); return; } b.box(0.42, 0.05, 0.42, 0, 0.46, 0, k, 'lrtf'); b.quad([-0.2, 0.62, 0.2], [0.2, 0.62, 0.2], [0.2, 0.92, 0.25], [-0.2, 0.92, 0.25], k); for (const [p, q] of [[-0.19, -0.19], [0.19, -0.19], [-0.19, 0.19], [0.19, 0.19]]) b.quad([p - 0.022, 0, q], [p + 0.022, 0, q], [p + 0.022, q > 0 ? 0.92 : 0.46, q], [p - 0.022, q > 0 ? 0.92 : 0.46, q], k); u(); };
export const cafe = (b: Bag, r: () => number, full: boolean, umbrella: boolean): void => {
  const cl = [hex(0xd8ccb4), hex(0x8a2028), hex(0x2a5a48), hex(0xc8b890)][Math.floor(r() * 4)], y = KERB; if (full) { b.lathe([[0.24, 0], [0.03, 0.04], [0.03, 0.72], [0.4, 0.74], [0.4, 0.77], [0, 0.77]], 9, { c: hex(0x9a8468), gloss: 0.3 }, 0, y); for (let i = 0; i < 3; i++) { const a = (i / 3) * P2 + r(); chair(b, Math.sin(a) * 0.78, Math.cos(a) * 0.78, a); } if (r() < 0.65) b.lathe([[0.04, 0.78], [0.05, 0.86], [0, 0.9]], 5, { c: WARM, glow: 5 }, 0, y); }
  if (umbrella) { b.lathe([[0.03, 0.7], [0.025, 2.75]], full ? 5 : 3, { c: IRON }, 0, y); b.lathe([[1.42, 2.12], [1.4, 2.32], [0.7, 2.62], [0, 2.8]], full ? 8 : 6, j => ({ c: mul(cl, j === 0 ? 0.9 : 1) }), 0, y); }
};
/** Open wooden boat on the water, origin at the waterline amidships. */
export const boat = (b: Bag, k: number, full: boolean): void => {
  const hull: Look = { c: hex([0xd8d0bc, 0x2c5a78, 0x8a2a20, 0x2f5a44][k % 4]), gloss: 0.6 }, H: [number, number, number][] = [[-2.3, 0.05, 0.62], [-1.4, 0.68, 0.48], [0, 0.85, 0.42], [1.4, 0.72, 0.45], [2, 0.5, 0.55]];
  for (let i = 1; i < H.length; i++) for (const e of [-1, 1]) { const [a, f] = [H[i - 1], H[i]], q = (p: [number, number, number], w: number, y: number): RGB => [e * p[1] * w, y, p[0]], side = (u: RGB, v: RGB, x: RGB, y: RGB, l: Look): void => (e < 0 ? b.quad(u, v, x, y, l) : b.quad(v, u, y, x, l)); side(q(a, 0.6, -0.2), q(f, 0.6, -0.2), q(f, 1, f[2]), q(a, 1, a[2]), hull); if (full) { side(q(a, 1, a[2]), q(f, 1, f[2]), q(f, 0.86, f[2] + 0.03), q(a, 0.86, a[2] + 0.03), { c: hex(0x7a5a38) }); side(q(a, 0, 0.12), q(f, 0, 0.12), q(f, 0.86, f[2]), q(a, 0.86, a[2]), { c: hex(0x3a2a1c) }); } }
  b.quad([-0.3, -0.2, 2], [0.3, -0.2, 2], [0.5, 0.55, 2], [-0.5, 0.55, 2], hull); if (full) { for (const z of [-0.6, 0.8]) b.box(1.45, 0.07, 0.28, 0, 0.32, z, { c: hex(0x8a6a44) }, 't'); b.tube([[0.8, 0.3, 0], [1.5, 0.75, -0.4]], 0.015, 3, { c: hex(0x8a8272) }); }
};
// Street furniture up close: chamfered edges catch the lamps, and each ring has its own wear (grime at the foot, paint rubbed bright where hands and knees pass)
const bollard = (b: Bag, full: boolean): void => { if (!full) { b.lathe([[0.08, 0], [0.06, 0.9]], 3, { c: IRON, gloss: 0.5 }, 0, KERB); return; }
  const wear = [0x14130f, 0x22262a, 0x1d2024, 0x1d2024, 0x4a4c4e, 0x1d2024, 0x5a5448, 0x8a7a5a].map(hex); b.lathe([[0.11, 0], [0.09, 0.06], [0.06, 0.12], [0.054, 0.68], [0.08, 0.72], [0.05, 0.77], [0.072, 0.86], [0, 0.93]], 7, j => ({ c: wear[j], gloss: j === 4 || j > 5 ? 0.9 : 0.45 }), 0, KERB); };
/** Japan's pavement edge: a low white rail, and now and then two cones with a bar between them; runs 2.4 m up the road. */
const fence = (b: Bag, full: boolean, work: boolean): void => { const y = KERB, white: Look = { c: hex(0xc8ccc8), gloss: 0.5 };
  if (work) { for (const z of [-0.3, -1.9]) b.lathe(full ? [[0.2, 0], [0.135, 0.29], [0.133, 0.3], [0.09, 0.48], [0.088, 0.49], [0.03, 0.72]] : [[0.2, 0], [0.03, 0.72]], full ? 8 : 4, j => ({ c: hex(full && (j === 2 || j === 3) ? 0xc8c8c0 : 0xb83a0c), glow: 0.12 }), 0, y, z); b.box(0.05, 0.07, 1.6, 0, y + 0.66, -1.1, { c: hex(0xe0b020), glow: 0.2 }, 'lrt'); return; }
  b.box(0.05, 0.09, 2.4, 0, y + 0.7, -1.2, white, 'lrt'); if (!full) return; b.box(0.04, 0.05, 2.4, 0, y + 0.4, -1.2, white, 'lrt'); b.box(0.07, 0.74, 0.07, 0, y + 0.37, 0, white, 'lrf'); };
const bin = (b: Bag): void => { const wear = [0x0c100d, 0x1a2a20, 0x24483a, 0x2a5040, 0x1c382c, 0x6a7a68, 0x24483a, 0x2c5242, 0x0e0f12].map(hex); b.lathe([[0.2, 0.02], [0.22, 0.09], [0.245, 0.13], [0.262, 0.82], [0.29, 0.85], [0.285, 0.9], [0.25, 0.92], [0.22, 1.01], [0, 1.04]], 9, j => ({ c: wear[j], gloss: j === 5 ? 0.9 : 0.4 }), 0, KERB);
  for (let i = -2; i <= 2; i++) { const u = b.part(0, KERB, 0, i * 0.36); b.quad([-0.022, 0.2, 0.262], [0.022, 0.2, 0.262], [0.022, 0.74, 0.276], [-0.022, 0.74, 0.276], { c: hex(0x14261e) }); u(); } b.box(0.24, 0.07, 0.04, 0, KERB + 0.96, 0.23, { c: BLACK }, 'ft'); };
/** A planter of boards with a capping rail, dark soil and two crossed cards of leaves. */
const planter = (b: Bag, x: number): void => { const wood = hex(0x6a5038), y = KERB; for (let i = 0; i < 3; i++) b.box(0.8 - i % 2 * 0.02, 0.115, 0.36 - i % 2 * 0.02, x, y + 0.11 + i * 0.12, 0.3, { c: mul(wood, [0.72, 1, 0.88][i]) }, i === 1 ? 'lrf' : 'f'); for (const e of [-0.39, 0.39]) b.box(0.07, 0.44, 0.07, x + e, y + 0.22, 0.47, { c: mul(wood, 0.6) }, 'f');
  b.box(0.88, 0.035, 0.44, x, y + 0.43, 0.3, { c: mul(wood, 1.3) }, 'lrtf'); b.box(0.76, 0.02, 0.32, x, y + 0.455, 0.3, { c: hex(0x1a120c) }, 't'); for (const z of [0.2, 0.38]) b.quad([x - 0.52, y + 0.42, z], [x + 0.52, y + 0.42, z], [x + 0.52, y + 1.25, z], [x - 0.52, y + 1.25, z], { c: [1, 1, 1], cell: PLANT, soft: true }); };
/** An A-frame chalk board: wooden frame round the slate, a second leaf behind. */
const menu = (b: Bag): void => { const wood: Look = { c: hex(0x8a6238) }, dark: Look = { c: hex(0x4a3420) }; b.quad([-0.31, 0.16, 0], [0.31, 0.16, 0], [0.31, 0.98, 0], [-0.31, 0.98, 0], { c: [1.3, 1.3, 1.3], cell: MENU });
  for (const x of [-0.34, 0.34]) b.box(0.065, 1.08, 0.05, x, 0.54, 0.005, wood, 'ft'); for (const [y, h] of [[1.03, 0.11], [0.14, 0.07]]) b.box(0.62, h, 0.045, 0, y, 0.005, wood, 'f'); for (const x of [-0.32, 0.32]) b.quad([x - 0.03, 0.02, -0.46], [x + 0.03, 0.02, -0.46], [x + 0.03, 1.06, -0.03], [x - 0.03, 1.06, -0.03], dark); };

/** Concrete safety barrier, chamfered foot, steel beam and rail on posts; red and white arrows where it stands on the outside of a bend. */
const barrier = (b: Bag, lay: Layout, s: number, len: number, side: number, full: boolean): void => {
  const d = side * (H + 0.62), prof: [number, number][] = [[-0.31, 0], [-0.31, 0.09], [-0.16, 0.34], [-0.1, 0.78], [-0.07, 0.82], [0.07, 0.82], [0.1, 0.78], [0.3, 0.06]], look: Look = { c: mul(hex(0xc4bfb6), 1.25), cell: CONCRETE }, y0 = 0.1; let v = 0;
  const P = (q: number, o: number, y: number): RGB => { const p = lay.t.at(q, d + side * o); return [p.x, y0 + y, p.z]; }; b.origin(s, d);
  const Q = full ? prof : [prof[0], prof[2], prof[4], prof[5], prof[7]]; for (let i = 1; i < Q.length; i++) { const [a, c] = [Q[i - 1], Q[i]], n = Math.hypot(c[0] - a[0], c[1] - a[1]); b.quad(P(s, a[0], a[1]), P(s + len, a[0], a[1]), P(s + len, c[0], c[1]), P(s, c[0], c[1]), look, [0, Math.min(1, v / 1.6), 1, Math.min(1, (v + n) / 1.6)], face(P, s, len, a, c)); v += n; }
  const rail: Look = { c: hex(0x8f959c), gloss: 0.7 }, R: [number, number][] = full ? [[-0.09, 0.98], [-0.14, 1.04], [-0.1, 1.1], [-0.14, 1.16], [-0.09, 1.22]] : [[-0.11, 0.98], [-0.11, 1.22]]; for (let i = 1; i < R.length; i++) b.quad(P(s, ...R[i - 1]), P(s + len, ...R[i - 1]), P(s + len, ...R[i]), P(s, ...R[i]), rail, [0, 0, 1, 1], face(P, s, len, R[i - 1], R[i])); if (full) for (const o of [0.1, len / 2]) { b.quad(P(s + o, -0.06, 0.8), P(s + o + 0.09, -0.06, 0.8), P(s + o + 0.09, -0.06, 1.2), P(s + o, -0.06, 1.2), { c: IRON }); b.quad(P(s + o, -0.06, 0.8), P(s + o, 0.05, 0.8), P(s + o, 0.05, 1.2), P(s + o, -0.06, 1.2), { c: IRON }); }
  if (Math.floor(s / 4) % 2 === 0) { const m = 0.9, z = s + 1.4, f: Look = { c: [1, 1, 1], cell: CHEVRON, glow: 0.24 }; b.quad(P(z, -0.19, 1.0), P(z + m * 2, -0.19, 1.0), P(z + m * 2, -0.19, 1.62), P(z, -0.19, 1.62), f, lay.reverse ? [1, 0, 0, 1] : undefined); }
  else for (const o of [0.8, 2.8]) b.quad(P(s + o, -0.148, 0.5), P(s + o + 0.16, -0.148, 0.5), P(s + o + 0.16, -0.135, 0.6), P(s + o, -0.135, 0.6), { c: [1, 0.12, 0.05], glow: 0.7 });
};
const face = (P: (q: number, o: number, y: number) => RGB, s: number, len: number, a: [number, number], c: [number, number]): RGB[] => { const A = P(s, a[0], a[1]), B = P(s + len, a[0], a[1]), C = P(s, c[0], c[1]), t = [B[0] - A[0], B[1] - A[1], B[2] - A[2]], u = [C[0] - A[0], C[1] - A[1], C[2] - A[2]], road = P(s, a[0] - 1, a[1]); let n: RGB = [t[1] * u[2] - t[2] * u[1], t[2] * u[0] - t[0] * u[2], t[0] * u[1] - t[1] * u[0]]; const to = [road[0] - A[0], 0.6, road[2] - A[2]]; if (n[0] * to[0] + n[1] * to[1] + n[2] * to[2] < 0) n = [-n[0], -n[1], -n[2]]; return [n, n, n, n]; };

/** The edge of a bend in a residential quarter, in place of the circuit's barrier: a raised kerb of stones painted black and yellow, steel bollards
 *  at its back and, on the outside of the bend, a low pedestrian guard rail of two galvanised tubes from bollard to bollard. Seen only: the walls are the simulation's. */
const kerbGuard = (b: Bag, lay: Layout, s: number, len: number, side: number, outer: boolean, full: boolean): void => {
  const jp = lay.place.country === 'jp', P = (q: number, o: number, y: number): RGB => { const p = lay.t.at(q, side * (H + o)); return [p.x, y, p.z]; }, k0 = -0.02, k1 = 0.3, top = 0.29; b.origin(s, side * H);
  // Kerb stones: the face toward the road and the top; up close each metre is its own stone, painted in turn
  const n = full ? 4 : 1, sideQuad = (a: RGB, c: RGB, d: RGB, e: RGB, k: Look): void => (side > 0 ? b.quad(a, c, d, e, k) : b.quad(c, a, e, d, k));
  for (let i = 0; i < n; i++) { const q0 = s + (len * i) / n, q1 = s + (len * (i + 1)) / n - (full ? 0.03 : 0), paint: Look = jp ? { c: hex(full && Math.floor(q0) % 2 ? 0x8c8c86 : 0x7c7c78) } : full ? (Math.floor(q0) % 2 ? { c: hex(0xc89a1c), gloss: 0.3 } : { c: hex(0x1c1c1e), gloss: 0.3 }) : { c: hex(0x6e6448) };
    sideQuad(P(q1, k0, 0), P(q0, k0, 0), P(q0, k0, top), P(q1, k0, top), paint); sideQuad(P(q1, k0, top), P(q0, k0, top), P(q0, k1, top), P(q1, k1, top), { ...paint, c: mul(paint.c, 1.1) }); if (full) sideQuad(P(q1, k1, top), P(q0, k1, top), P(q0, k1, KERB), P(q1, k1, KERB), { c: hex(0x8a877e) }); }
  // Bollards every two metres: dark steel, a band of yellow reflector under the cap
  for (let o = 0.6; o < len; o += 2) { const p = lay.t.at(s + o, side * (H + 0.18)), steel: Look = { c: hex(0x34383c), gloss: full ? 0.6 : 0 };
    if (full) b.lathe([[0.085, 0], [0.08, 0.06], [0.065, 0.12], [0.06, 0.62], [0.062, 0.64], [0.062, 0.74], [0.07, 0.76], [0.05, 0.86], [0, 0.9]], 6, j => (j === 4 || j === 5 ? { c: hex(jp ? 0xe8ece8 : 0xf0b020), glow: 0.55 } : steel), p.x, top, p.z);
    else b.lathe([[0.075, 0], [0.06, 0.86]], 3, steel, p.x, top, p.z); }
  // No guard rail in the cobbled lanes: bollards alone, as the quarter keeps cars off its doorsteps
  const [a, z] = lay.place.setts ?? [0, 0]; if (!outer || (s > a && s < z)) return;
  // The guard rail: two tubes on the pavement side of the bollards, each drawn as a top and a front strip
  const rail: Look = { c: hex(jp ? 0xd0d4d0 : 0x9aa0a4), gloss: 0.65 }, R = full ? [0.82, 0.46] : [0.82];
  for (const y of R) { const t = full ? 0.024 : 0.035, o = 0.26; sideQuad(P(s + len, o - t, top + y - t), P(s, o - t, top + y - t), P(s, o - t, top + y + t), P(s + len, o - t, top + y + t), rail); if (full) sideQuad(P(s + len, o - t, top + y + t), P(s, o - t, top + y + t), P(s, o + t, top + y + t), P(s + len, o + t, top + y + t), { ...rail, c: mul(rail.c, 1.2) }); }
};

/** Garland across the street: two cables, warm bulbs, a star of lights in the middle. */
const garland = (b: Bag, far: Bag, lay: Layout, s: number, glow: Glow[], star: boolean): void => {
  const w = H + lay.walk - 0.1, sag = 1.5, y = 8.3, n = 18, Y = (d: number): number => y - sag * (1 - (d / w) ** 2), pt = (d: number, z = 0): RGB => [d, Y(d), z];
  b.at(s, 0); for (let i = 1; i <= n; i++) { const a = -w + (2 * w * (i - 1)) / n, c = -w + (2 * w * i) / n; b.quad([a, Y(a) - 0.02, 0], [c, Y(c) - 0.02, 0], [c, Y(c) + 0.02, 0], [a, Y(a) + 0.02, 0], { c: BLACK }); }
  for (let i = 1; i < 24; i++) { const d = -w + (2 * w * i) / 24, p = lay.t.at(s, d); if (star && Math.abs(d) < 1.3) continue; glow.push({ p: new THREE.Vector3(p.x, Y(d) - 0.14, p.z), c: [2.2, 1.35, 0.62], size: 0.42 }); }
  if (star) for (const [q, look] of [[b, 3], [far, 3]] as const) { q.at(s, 0); const m = pt(0)[1] - 0.95; q.quad([-1.15, m - 1.15, 0], [1.15, m - 1.15, 0], [1.15, m + 1.15, 0], [-1.15, m + 1.15, 0], { c: [1, 0.86, 0.6], cell: STAR, glow: look * 0.45 }); }
};

/** Overhead wires of a residential quarter: a cable slung across from wall to wall every few houses, two lines along the fronts on each side,
 *  and now and then a concrete pole on the pavement with its cross-arm, from which a drop runs to the nearest wall. */
const wires = (lay: Layout, pick: (s: number) => Pair, every: number): void => {
  const t = lay.t, L = t.length, w = H + lay.walk - 0.12, cable: Look = { c: BLACK }, P = (q: number, d: number, y: number): RGB => { const v = t.at(q, d); return [v.x, y, v.z]; };
  /** A sagging line from a to b, n pieces, as a thin ribbon facing the road; th: thickness. */
  const line = (b: Bag, a: RGB, c: RGB, sag: number, n: number, th: number): void => { for (let i = 0; i < n; i++) { const f = i / n, g = (i + 1) / n, p = (u: number): RGB => [a[0] + (c[0] - a[0]) * u, a[1] + (c[1] - a[1]) * u - sag * 4 * u * (1 - u), a[2] + (c[2] - a[2]) * u], A = p(f), B = p(g); b.quad([A[0], A[1] - th, A[2]], [B[0], B[1] - th, B[2]], [B[0], B[1] + th, B[2]], [A[0], A[1] + th, A[2]], cable); } };
  for (let s = 14, k = 0; s < L - every; s += every, k++) {
    const e = s + every, shut = (sd: number): boolean => !!lay.lot(s, sd) || !!lay.lot(e, sd) || !!lay.lane(s, sd) || !!lay.lane(e, sd), lotL = shut(-1), lotR = shut(1), y = 6.9 + ((k * 0.37) % 1) * 0.8;
    for (const [b, full] of [[pick(s).near, true], [pick(s).far, false]] as const) {
      b.origin(s, 0); if (!lotL && !lotR) line(b, P(s, -w, y), P(s + (k % 3 === 0 ? 6 : 0), w, y + 0.3), 0.8, full ? 10 : 4, full ? 0.024 : 0.04);
      for (const sd of [-1, 1]) { if (sd < 0 ? lotL : lotR) continue; for (const [h, sag] of full ? [[6.3, 0.35], [7.05, 0.5]] : [[6.6, 0.4]]) { const n = full ? 6 : 3; for (let i = 0; i < n; i++) line(b, P(s + (every * i) / n, sd * w, h), P(s + (every * (i + 1)) / n, sd * w, h), sag / n, 1, full ? 0.02 : 0.035); } }
    }
    // A pole every third span, on alternate sides, with a drop to the wall
    if (k % 3 !== 1) continue; const sd = k % 2 ? 1 : -1; if (sd < 0 ? lotL : lotR) continue; const q = s + every / 2;
    for (const [b, full] of [[pick(q).near, true], [pick(q).far, false]] as const) { b.at(q, sd * (H + lay.walk - 0.5)); const con: Look = { c: hex(0x9a9890), gloss: 0.1 };
      b.lathe([[0.16, 0], [0.13, 4], [0.09, 8.6], [0, 8.65]], full ? 6 : 3, con, 0, KERB); b.box(1.6, 0.12, 0.12, 0, KERB + 8, 0, con, full ? 'lrtfkb' : 'f');
      if (full) { for (const x of [-0.65, 0, 0.65]) b.lathe([[0.05, 0], [0.07, 0.12], [0.03, 0.2], [0, 0.22]], 5, { c: hex(0x5a6a5a) }, x, KERB + 8.06, 0); b.box(0.5, 0.7, 0.3, 0, KERB + 6.6, 0.2, { c: hex(0x6a6c66) }, 'lrtf'); line(b, [0, KERB + 7.9, 0], [0, 6.6, -0.42], 0.15, 3, 0.012); b.origin(q, 0); line(b, P(q, sd * (H + lay.walk - 0.5), KERB + 8.05), P(q + every / 2, sd * w, 7.05), 0.4, 5, 0.014); }
    }
  }
};

/** Washing strung across a lane from one house to the one opposite: a sagging line below the lower eaves, shirts, sheets and towels pegged along it,
 *  stirring in the wind. Only near; far off and in the mirror the line alone. */
const laundry = (lay: Layout, pick: (s: number) => Pair, houses: House[], every: number): void => {
  const [a, z] = lay.place.setts ?? [0, lay.t.length], r = seeded(808), w = H + lay.walk - 0.08, cloth = [0xf2efe6, 0x8fb8d8, 0xc0392b, 0xe8c040, 0xe89ab0, 0x23345a, 0x5a9a5a, 0xf4f4f4, 0xd8703a, 0x6a4a8a].map(hex);
  const top = (s: number, side: number): number => houses.find(h => h.side === side && Math.abs(h.s - s) < h.w / 2 - 0.3)?.top ?? 0;
  for (let s = a + 30; s < z - 20; s += every * (0.7 + r() * 0.6)) {
    if (lay.lot(s, 1) || lay.lot(s, -1) || lay.t.way(s) || lay.bend(s, 6) > 0.03) continue; const eaves = Math.min(top(s, -1), top(s, 1)) - 1, y = (lay.place.houses.italy ? Math.min(eaves, 8.6) : eaves) - r() * 0.7; if (y < 5.2) continue;
    const sag = 0.45 + r() * 0.35, Y = (x: number): number => y - sag * (1 - (x / w) ** 2), n = 14, p = pick(s);
    for (const [b, full] of [[p.near, true], [p.far, false]] as const) { b.at(s, 0); const m = full ? n : 5; for (let i = 0; i < m; i++) { const x0 = -w + (2 * w * i) / m, x1 = -w + (2 * w * (i + 1)) / m, t = full ? 0.012 : 0.03; b.quad([x0, Y(x0) - t, 0], [x1, Y(x1) - t, 0], [x1, Y(x1) + t, 0], [x0, Y(x0) + t, 0], { c: hex(0x2a2a2a) }); } }
    const b = p.near; b.at(s, 0);
    for (let x = -w + 0.6; x < w - 0.5; x += 0.45 + r() * 0.5) { if (r() < 0.35) continue; const k = r(), ww = k < 0.2 ? 0.9 + r() * 0.5 : 0.3 + r() * 0.3, hh = k < 0.2 ? 0.8 + r() * 0.4 : 0.35 + r() * 0.35, c = cloth[Math.floor(r() * cloth.length)], y1 = Y(x + ww / 2) - 0.02, look: Look = { c: mul(c, 1.2), glow: 0.12 + 0.08 * r(), sway: 0.08, hang: 'v' };
      b.quad([x, y1 - hh, (r() - 0.5) * 0.06], [x + ww, y1 - hh, (r() - 0.5) * 0.06], [x + ww, y1, 0], [x, y1, 0], look); if (k > 0.2 && k < 0.5) b.quad([x + ww * 0.1, y1 - hh - 0.22, 0.01], [x + ww * 0.4, y1 - hh - 0.22, 0.01], [x + ww * 0.4, y1 - hh, 0.01], [x + ww * 0.1, y1 - hh, 0.01], look); x += ww; }
  }
};

/** A clipped privet hedge. */
const FLAG: [number, number, number] = [0.78, 0.06, 0.08], HEDGE = hex(0x3d5a2c), LAWN = hex(0x4f7334), PATH = hex(0xb8ab92), MARBLE = hex(0xe2dccd);

export const dress = (lay: Layout, pick: (s: number) => Pair, houses: House[], glow: Glow[], spots: Spot[], wisps: Wisp[], cars: Parked[]): void => {
  const t = lay.t, L = t.length, r = seeded(404), st = lay.place.street, land = lay.place.country, jp = land === 'jp', it = land === 'it', SEA_TO = lay.sea, WALK = lay.walk, kerbs = st.edge === 'kerb', both = (s: number, f: (b: Bag, full: boolean) => void): void => { const p = pick(s); f(p.near, true); f(p.far, false); };
  const twin = (s: number, d: number, rot: number, f: (b: Bag, r: () => number, full: boolean) => void, size = 1): void => { const k = Math.floor(r() * 1e6) + 1; both(s, (b, full) => { const q = seeded(k); q(); q(); b.at(s, d, 0, rot, size); f(b, q, full); }); };
  /** On the widest pavements the planes are grown trees: their crowns reach over the parked cars and out above the road. */
  const grown = st.trees >= 1 && WALK >= 8 ? 1.5 : 1, place = lay.t.place, tall = place === 'bagdat' || place === 'ankara' || place === 'izmir' ? 1.3 : 0, doors = houses.flatMap(h => (h.door === undefined ? [] : [h.door]));
  /** The street tree of the place: stone pines in Rome, date palms along the water of İzmir and Naples (pines inland there), the grown plane elsewhere. */
  const plant = (s: number, d: number, size = 1, pit = true): void => twin(s, d, 0, (b, q, f) => { if (place === 'izmir' || (place === 'napoli' && s < SEA_TO)) palm(b, q, 0, 0, 8.4 + q() * 1.4, f ? glow : undefined, f ? 1 : 2); else if (place === 'roma' || place === 'napoli') streetPine(b, q, f); else tree(b, q, f, pit); }, size * (place === 'nisantasi' ? 0.62 : 1)); // Nisantasi's are young trees, kept clipped
  /** A two-wheeler at the kerb: our own scooter, or in Japan mostly a bicycle. Abroad the scooter is the lighter cut: the fine one outweighs a parked car. */
  const wheels = (s: number, d: number, rot: number): void => twin(s, d, rot, (b, q, f) => { const u = b.part(0, KERB, 0), c = Math.floor(q() * SERCE_PAINTS.length); if (jp && c % 3) { u(); bicycle(b, c, f); return; } serce(b, SERCE_PAINTS[c], f && land === 'tr'); u(); });
  /** A car at the kerb; in Italy now and then a scooter has the space instead. */
  const park = (s: number, sd: number): void => { const seed = Math.floor(r() * 1e6) + 1; if (it && seed % 5 === 0) for (const o of [-0.7, 0.7]) wheels(s + o, sd * (H + 1.05), (sd * Math.PI) / 2 + 0.3); else cars.push({ s, d: sd * (H + 1.42), rot: sd > 0 ? 0 : Math.PI, seed, smart: st.smart }); };
  for (let i = 0; i < lay.count; i++) for (const [o, sd] of [[6, -1], [6 + lay.sp / 2, 1]] as const) { const s = o + i * lay.sp; if (lay.bridge(s) || st.wild) continue; if (st.wires || tall) { const k = tall || 1; both(s % L, (b, full) => { b.at(s, sd * LAMP_D, 0, 0, k); streetLight(b, full, sd, jp); if (place === 'ankara' && i % 2 === 0) { b.box(0.05, 1.25, 0.05, 0, 6.6, 0.12, { c: [0.8, 0.8, 0.78] }, 'lrfk'); b.box(0.02, 0.9, 1.3, 0, 6.75, 0.8, { c: FLAG, glow: 0.1 }, 'lr'); } /* the boulevard's flags, every other lamp */ }); const p = t.at(s, sd * (LAMP_D - 1.42 * k)); glow.push({ p: new THREE.Vector3(p.x, (KERB + 6.08) * k, p.z), c: jp ? [1.7, 1.4, 1] : [2, 1.08, 0.42], size: 3.2, fx: (i * 2 + (sd > 0 ? 1 : 0)) % 23 === 9 ? [-1, (i * 0.37) % 1] : undefined }); const f = t.at(s, sd * LAMP_D); wisps.push({ p: new THREE.Vector3(f.x, -0.12, f.z), kind: 'cone' }); continue; }
    both(s % L, (b, full) => { b.at(s, sd * LAMP_D); if (land === 'tr') lamp(b, full); else lantern(b, full, sd, jp); }); const y = KERB, p = t.at(s, sd * LAMP_D); glow.push({ p: new THREE.Vector3(p.x, y + 5.12, p.z), c: [1.9, 1.1, 0.5], size: 3.0, fx: (i * 2 + (sd > 0 ? 1 : 0)) % 19 === 7 ? [-1, (i * 0.37) % 1] : undefined }); wisps.push({ p: new THREE.Vector3(p.x, -0.12, p.z), kind: 'cone' }); /* foot under the ground: its very edge draws black dashes */ for (const e of land === 'tr' ? [-0.82, 0.82] : []) { const g = t.at(s, sd * LAMP_D + e); glow.push({ p: new THREE.Vector3(g.x, y + 4.12, g.z), c: [1.2, 0.72, 0.34], size: 1.1 }); } }
  // Pavement slots between two lamps, chosen by how straight the road is: parked cars never stand where the chase camera swings out
  for (let i = 0; i < lay.count * 2; i++) for (const sd of [1, -1]) {
    const base = 6 + (sd > 0 ? lay.sp / 2 : 0) + i * (lay.sp / 2), first = i % 2 === 0; if (!first) continue; if (st.wild || lay.bridge(base + 13) || lay.bridge(base)) continue; /* nothing stands on a bridge ledge */ const S = (o: number): number => (base + o) % L, straight = lay.bend(base + lay.sp / 2, 24) < 0.0045, house = lay.houses(S(13), sd), out = lay.curve(S(13)) * sd < 0;
    // Rome and Naples keep their avenue trees close; İzmir's palms stand on the city side of the quay road only
    // Bagdat's blocks stand back behind gardens, a big tree in each
    if (place === 'bagdat' && house && !lay.bridge(S(13))) for (const o of [7, 19]) if (r() < 0.75) plant(S(o), sd * (H + WALK + 3.6), 1.25, false);
    // Como's lake front: an avenue of limes along the water, the promenade under them
    if (place === 'como' && sd < 0 && S(13) < SEA_TO && !lay.bridge(S(13))) for (const o of [4, 17]) plant(S(o), sd * (H + 1.6), 1.15);
    const trees = place === 'roma' || (place === 'napoli' && S(13) < SEA_TO) ? Math.max(st.trees, 0.7) /* inland Naples has no room for a tree: washing instead */ : place === 'napoli' ? 0 : place === 'izmir' ? (S(13) < SEA_TO ? (sd > 0 ? 0.45 : 0) : 0.5) : st.trees; // and palms on through the town: the city of palms
    // In a residential quarter the kerbs of the block streets are lined too, behind the bollards; gaps where the bend begins and ends and at the doors
    if (kerbs && !straight && house) { const parked = !!st.parked && r() < Math.min(0.85, st.parked + 0.15); /* a lane too narrow to park in stays clear */ let n = 0;
      if (parked) for (let k = 0; k < 4; k++) { const q = S(4.5 + k * 5.6 + r() * 0.4); /* bumper to bumper, as a quarter parks */ if ((Math.abs(lay.curve(q - 4)) < BEND) !== (Math.abs(lay.curve(q + 4)) < BEND) || doors.some(x => Math.abs(x - q) < 3.2) || r() < 0.1) continue; park(q, sd); n++; }
      if (r() < st.scooter && !doors.some(x => Math.abs(x - S(1.6)) < 1.5)) wheels(S(1.6), sd * (H + 1.05), (sd * Math.PI) / 2 + 0.35);
      if (!n && st.trees && r() < st.trees * 2) plant(S(13), sd * (H + 1.9)); }
    else if (straight && house && r() < st.parked) { const n = r() < 0.35 ? 2 : 3; for (let k = 0; k < n; k++) park(S(5.4 + k * 6.4 + r() * 0.7), sd);
      if (st.trees >= 1 || (trees !== st.trees && r() < trees)) for (const o of grown > 1 ? (n < 3 ? [2.6, 21.5] : [2.6]) : n < 3 ? [21.5] : [2.6]) plant(S(o), sd * (H + 1.3), grown); } // a tree between the parked cars
    else if (straight && trees) { plant(S(9), sd * (H + 1.25), grown); if (r() < trees) plant(S(18), sd * (H + 1.25), grown); }
    else if (!kerbs && (!out || lay.bend(S(13), 10) < BEND)) { for (let o = 2.4; o < lay.sp - 1.5; o += 2.4) if (lay.bend(S(o), 4) < BEND || lay.curve(S(o)) * sd > 0) both(S(o), (b, f) => { b.at(S(o), sd * (H + 0.75)); if (jp) fence(b, f, Math.round(S(o) / 2.4) % 11 < 2); else bollard(b, f); }); }
    if (!straight && !kerbs && r() < (trees < 0.1 ? trees * 2 : 0.6) && trees) plant(S(13), sd * (H + 1.9));
    if (r() < 0.5) { const s = S(2.2); pick(s).near.at(s, sd * (H + 1.05), 0, ((jp ? -sd : sd) * Math.PI) / 2); (jp ? bins : bin)(pick(s).near); }
    // People: more by the shops, a few along the water
    const n = Math.round((house ? 3 + Math.floor(r() * 5) : 1 + Math.floor(r() * 3)) * st.people * (place === 'ankara' ? 0.82 : 1) /* over the triangle budget at the start line otherwise */); for (let k = 0; k < n; k++) { const s = S(1 + r() * 24), d = sd * (H + (house ? 2.9 + r() * 1.4 : 2.4 + r() * 2.4)), pair = r() < 0.4; r(); 
      const walk = r() < 0.62, seed = r(), rot = walk ? 0 : r() * 6.28; spots.push({ s, d, rot, pose: walk ? 'walk' : 'stand', seed }); if (pair) spots.push({ s: walk ? s : s + Math.cos(rot) * 0.1 + 0.55, d: d + (walk ? 0.55 * sd : 0.2), rot: walk ? 0 : rot + 2.6, pose: walk ? 'walk' : 'stand', seed: walk ? seed : r(), look: r() }); }
    if (r() < st.scooter && straight && house) wheels(S(1.6), sd * (H + 0.95), (sd * Math.PI) / 2 + 0.35);
    for (let k = 0; k < 4; k++) { const s = S(r() * 26), b = pick(s).near; b.at(s, 0); litter(b, r, sd * (k % 2 ? H - 0.16 - r() * 0.5 : H + 0.5 + r() * 1.6), k % 2 ? 0.012 : KERB + 0.012, 0); }
    if (!house && SEA_TO && r() < 0.55) { const s = S(12.5), b = pick(s).near; b.at(s, -(H + WALK - 1.2), 0, -Math.PI / 2); for (const y of [0.45, 0.62, 0.8]) b.box(1.8, 0.09, y < 0.5 ? 0.44 : 0.05, 0, KERB + y, y < 0.5 ? 0 : -0.24, { c: WOOD }, 'lrtfk'); for (const x of [-0.75, 0.75]) b.box(0.06, 0.45, 0.42, x, KERB + 0.22, 0, { c: IRON }, 'lrf'); if (r() < 0.7) spots.push({ s: s + 0.4, d: -(H + WALK - 1.12), rot: Math.PI / 2, pose: 'sit', seed: r(), y: 0.02 }); if (r() < 0.6) cat(b, r, 0.55, KERB + 0.5, 0, Math.PI + r()); }
  }
  // Parks: a stretch the place leaves open for one, back from the pavement: a lawn crossed by a gravel path, trees in loose rows, a bench or two.
  // In Rome the park is the old ruins: fallen and standing columns of a temple among the pines.
  for (const [a, b, sd, what] of lay.place.open ?? []) if (what === 'park') for (let s = a + 3; s < b - 3; s += 10.5) {
    if (lay.bridge(s)) continue;
    both(s, (bg, full) => { bg.at(s, sd * (H + WALK + 15)); bg.box(30, 0.1, 10.7, 0, KERB * 0.6, 0, { c: LAWN, glow: 0.04 }, 't'); if (full) bg.box(2.2, 0.12, 10.7, 0, KERB * 0.6 + 0.01, 0, { c: PATH }, 't'); });
    for (const row of [3.2, 9.5, 21, 27.5]) if (r() < (place === 'roma' ? 0.45 : 0.75)) plant(s + (r() - 0.5) * 5, sd * (H + WALK + row + r() * 1.6), 0.95 + r() * 0.45, false);
    if (r() < 0.35) { const q = s + 2, bb = pick(q).near; bb.at(q, sd * (H + WALK + 1.1), 0, (-sd * Math.PI) / 2); for (const y of [0.45, 0.62, 0.8]) bb.box(1.8, 0.09, y < 0.5 ? 0.44 : 0.05, 0, KERB + y, y < 0.5 ? 0 : -0.24, { c: WOOD }, 'lrtfk'); }
    if (place === 'roma') for (let k = 0; k < 3; k++) if (r() < 0.7) { const q = s + k * 3.5, up = r() < 0.6, hgt = up ? 3 + r() * 5.5 : 0.9; both(q, (bg, full) => { bg.at(q, sd * (H + WALK + 12 + (k % 2) * 6), 0, up ? 0 : r() * 3); if (up) { bg.box(0.95, hgt, 0.95, 0, KERB + hgt / 2, 0, { c: MARBLE, glow: 0.05 }, full ? 'lrtfk' : 'lrfk'); if (hgt > 7) bg.box(1.4, 0.5, 1.4, 0, KERB + hgt + 0.25, 0, { c: MARBLE }, 'lrtfk'); } else if (full) bg.box(4.2, 0.9, 0.9, 0, KERB + 0.45, 0, { c: MARBLE }, 'lrtfk'); }); }
  }
  // Front gardens: a clipped hedge along the blocks, broken at the doors and the bends
  if (st.garden) for (const sd of [1, -1] as const) for (let s = 4; s < L - 4; s += 6.4) {
    if (!lay.houses(s, sd) || lay.bend(s, 6) > BEND || doors.some(x => Math.abs(x - s) < 4)) continue;
    const d = sd * (H + WALK - st.garden); both(s, (b, full) => { b.at(s, d); if (full) b.box(5.4, 0.95, 1.2, 0, KERB + 0.47, 0, { c: HEDGE, glow: 0.05 }, 'tfk'); });
  }
  // Shop fronts: tables under umbrellas, planters, crates, balconies with plants, air conditioners
  for (const h of houses) {
    const q = seeded(h.i * 91 + 17), p = pick(h.s), rot = (-h.side * Math.PI) / 2, on = (b: Bag, level = true): Bag => b.stand(h.x, h.z, h.turn, h.s, h.d, level), wall = h.d, narrow = lay.bend(h.s, 10) > 0.01 || !!lay.lane(h.s, h.side); q(); q(); const kind = q();
    if ((kind < st.cafe || h.shato) && !narrow && !h.arcade) for (const x of [-1.9, 1.7]) { const um = q() < 0.6 || hr.rain, k = Math.floor(q() * 1e6) + 1; for (const [b, full] of [[p.near, true], [p.far, false]] as const) { on(b, false); const u = b.part(x, 0, 1.55); cafe(b, seeded(k), full, um); u(); } const g = seeded(k); let e = [g(), g(), 0]; for (let j = 0; j < 3; j++) { e = [0, 0, (j / 3) * P2 + g()]; if (q() < 0.55) spots.push({ s: h.s - h.side * (x + Math.sin(e[2]) * 0.78), d: wall - h.side * (1.55 + Math.cos(e[2]) * 0.78), rot: rot + e[2], pose: 'sit', seed: q() }); } }
    else if (!h.arcade) { on(p.near, false); if (kind < st.cafe + 0.28) { if (it) for (const x of [-2.79, 2.79]) pot(p.near, x, 0.62); else if (jp && h.i % 2) vending(p.near, 2.6, 0.42, h.i >> 1); else for (const x of [-2.79, 2.79]) planter(p.near, x); } else if (!h.block) { for (let i = 0; i < 4; i++) p.near.box(0.55, 0.32, 0.42, -2.3 + (i % 3) * 0.6, KERB + 0.16 + (i > 2 ? 0.32 : 0), 0.25, { c: [1, 1, 1], cell: CRATE }, 'lrtf'); const u = p.near.part(1.7, KERB, 1.5, h.side * 0.9, 0, -0.22); menu(p.near); u(); } }
    if (h.block) continue; // a block carries its own balconies and clean walls
    // Balconies on flat fronts
    on(p.near); const g = KERB + 4.7 * h.tall; if (h.kind !== 0 && h.kind !== 4) for (let f = 0; f < h.floors; f++) { if (q() < 0.45) continue; const y = g + 0.75 + f * 4.2 * h.tall, w = h.kind === 1 ? 1.3 : 1.15, z = 0.72, bal: Look = { c: [1, 1, 1], cell: RAIL }; if (y + 2 > Fronts.height(h)) continue; on(p.near); p.near.veil(-w, w, y - 0.14, 0.056, 0.85); for (const b of [p.near, p.far]) { on(b); b.box(w * 2, 0.14, z, 0, y - 0.07, z / 2, { c: hex(0xa89e8c) }, 'lrtfb'); b.quad([-w, y, z], [w, y, z], [w, y + 0.95, z], [-w, y + 0.95, z], bal); for (const x of [-w, w]) b.quad([x, y, 0], [x, y, z], [x, y + 0.95, z], [x, y + 0.95, 0], bal, [0, 0, 0.3, 1]); } if (q() < 0.6) p.near.quad([-w, y + 0.55, z + 0.08], [w, y + 0.55, z + 0.08], [w, y + 1.35, z + 0.08], [-w, y + 1.35, z + 0.08], { c: [1, 1, 1], cell: PLANT, soft: true }); }
    on(p.near); if (q() < 0.3) dish(p.near, q() < 0.5 ? -2.7 : 2.7, g + 2.4 + q() * 4); if (h.i % 11 === 4 && !lay.place.houses.tokyo) for (const b of [p.near, p.far]) { on(b); flag(b, 0, g + 1.1); } on(p.near);
    if (q() < 0.16) { on(p.near, false); cat(p.near, q, 2.2, KERB, 0.9, q() * 6); on(p.near); }
    if (q() < 0.35) p.near.box(0.8, 0.55, 0.32, 2.75, g + 2 + q() * 3, 0.18, { c: hex(0xb0b0aa) }, 'lrtfb');
    // Service cable sagging along the row to the next house
    if (q() < 0.7) { const y = g + 3.3 + q(), n = 6, a = p.near; for (let i = 1; i <= n; i++) { const x0 = -3.5 + (7 * (i - 1)) / n, x1 = -3.5 + (7 * i) / n, Y = (x: number): number => y - 0.32 * (1 - (x / 3.5) ** 2); a.quad([x0, Y(x0) - 0.018, 0.12], [x1, Y(x1) - 0.018, 0.12], [x1, Y(x1) + 0.018, 0.12], [x0, Y(x0) + 0.018, 0.12], { c: BLACK }); } }
  }
  for (const [s, sd] of [[52, -1], [205, -1], [398, -1], [612, -1], [905, 1], [1305, -1], [1590, 1], [1925, 1]].filter(([s, sd]) => !lay.lot(s, sd) && !st.wild && !lay.bridge(s))) for (const [b, full] of [[pick(s).near, true], [pick(s).far, false]] as const) { b.at(s, sd * (H + 2.9), 0, sd < 0 ? Math.PI / 2 : -Math.PI / 2);
    // Where Istanbul has its simit cart: two drinks machines in Japan, a pillar box between pots in Italy
    if (land !== 'tr') { if (jp) for (const x of [-0.5, 0.5]) vending(b, x, -0.6, Math.round(s) + (x > 0 ? 1 : 0)); else { postbox(b); if (full) for (const x of [-0.9, 0.9]) pot(b, x, 0); } if (full) spots.push({ s: s + 1.4, d: sd * (H + 2.6), rot: (sd * Math.PI) / 2, pose: 'stand', seed: 0.31 + s * 0.0001 }); continue; }
    const st = cart(b, full); if (full) { wisps.push({ p: b.point(...st), kind: 'steam' }); glow.push({ p: b.point(0, KERB + 1.95, 0), c: [1.6, 1, 0.5], size: 1.3 }); spots.push({ s: s + 0.2, d: sd * (H + 3.75), rot: (sd * Math.PI) / 2, pose: 'stand', seed: 0.31 + s * 0.0001 }, { s: s + 0.5, d: sd * (H + 1.95), rot: (-sd * Math.PI) / 2, pose: 'stand', seed: 0.77 - s * 0.0002 }); cat(b, r, 1.1, KERB, 0.5, 2); } }
  for (let s = 0; s < L - 3; s += 4) { const c = lay.curve(s + 2); if (Math.abs(c) < BEND || st.wild) continue; /* a mountain road has its own rail (wild.ts) */ const out = c > 0 ? -1 : 1, len = Math.min(4, L - s);
    if (!kerbs) { if (!lay.lane(s + 2, out)) both(s, (b, f) => barrier(b, lay, s, len, out, f)); } else for (const sd of [out, -out]) if (!lay.lot(s + 2, sd) && !lay.lane(s + 2, sd)) both(s, (b, f) => kerbGuard(b, lay, s, len, sd, sd === out, f)); }
  // The road's ironwork, near only: a cover in the lane here and there, a drain grate against each kerb
  const iron = seeded(5150); for (let s = 17, k = 0; !st.wild && s < L - 8; s += 31, k++) { /* none on a mountain road */ const b = pick(s).near, x = (iron() - 0.5) * (H * 1.4), R = 0.34; b.at(s, 0);
    const P = (i: number, q: number, y: number): RGB => [x + Math.cos((i / 12) * P2) * q, y, Math.sin((i / 12) * P2) * q]; for (const [q, y, c] of [[R, 0.011, k % 3 ? 0x55565a : 0x5a524a], [R * 0.86, 0.013, 0x36373b]] as const) for (let i = 0; i < 12; i += 2) b.quad([x, y, 0], P(i + 2, q, y), P(i + 1, q, y), P(i, q, y), { c: hex(q < R && i % 4 ? 0x2c2d31 : c) }); // no gloss: that is a window pane's mirror, and turned the lids into bright plates
    for (const sd of [-1, 1]) { const d = sd * (H - 0.3); b.at(s + 13 + sd * 4, 0); for (const [w, len, y, c] of [[0.24, 0.42, 0.011, 0x4a4c50], [0.17, 0.34, 0.013, 0x15171a]] as const) b.quad([d - w, y, len], [d + w, y, len], [d + w, y, -len], [d - w, y, -len], { c: hex(c) }); } }
  // Strings of lights with the star belong to Istanbul
  if (st.garland && land === 'tr' && lay.t.place !== 'izmir') for (let s = SEA_TO + 40, k = 0; s < L - 60; s += st.garland, k++) if (!lay.t.way(s) && !lay.tunnel(s)) garland(pick(s).near, pick(s).far, lay, s, glow, k % 2 === 0);
  smallThings(lay, pick, houses);
  if (st.wires) wires(lay, pick, st.wires);
  if (st.laundry) laundry(lay, pick, houses, st.laundry);
  // Tram: grooved rails let into the carriageway and the wire above them, with its span wires from wall to wall
  const tram = lay.place.tram ?? 0; if (tram) for (let s = -60; s < tram; s += 6) { const q = (s + L) % L, P = (m: number, d: number, y: number): RGB => { const v = t.at(q + m, d); return [v.x, y, v.z]; }; for (const b of [pick(q).near, pick(q).far]) { b.origin(q, 0);
    // the track bed: a band of darker stone laid round the rails, so the line reads from far down the street
    b.quad(P(0, -1.35, 0.009), P(0, 1.35, 0.009), P(6.02, 1.35, 0.009), P(6.02, -1.35, 0.009), { c: hex(0x4a4440), glow: 0.08 });
    for (const d of [-0.72, 0.72]) b.quad(P(0, d - 0.09, 0.012), P(0, d + 0.09, 0.012), P(6.02, d + 0.09, 0.012), P(6.02, d - 0.09, 0.012), { c: hex(0xc8c4bc), glow: 0.45, gloss: 1 });
    b.quad(P(0, 0, 5.78), P(6.02, 0, 5.78), P(6.02, 0, 5.83), P(0, 0, 5.83), { c: BLACK }); if ((s + 60) % 24 === 0) b.quad(P(0, -H - WALK, 6.6), P(0, H + WALK, 6.6), P(0, H + WALK, 6.64), P(0, -H - WALK, 6.64), { c: BLACK }); } }
  // Quay: iron posts, two rails
  const SQ = square(lay), Q0 = lay.place.quay ?? 0, quay = -H - WALK + 0.25; for (let s = Q0; s < SEA_TO; s += 5) { if (s + 5 > SQ[0] && s < SQ[1]) continue; const p = pick(s), w = -H - WALK - 0.4, P = (q: number, d: number, y: number): RGB => { const v = t.at(q, d); return [v.x, y, v.z]; }; for (const b of [p.near, p.far]) { b.origin(s, quay);
    for (const [y0, y1, d0, d1, c, gloss] of [[KERB + 0.04, KERB + 0.04, w - 0.16, w, 0x8c867a, 0.5], [-0.35, KERB + 0.04, w, w, 0x6c685e, 0.55], [-1.75, -0.35, w, w, 0x1c2418, 0.8]] as const) b.quad(P(s + 5.02, d0, y0), P(s, d0, y0), P(s, d1, y1), P(s + 5.02, d1, y1), { c: hex(c), cell: CONCRETE, gloss }); } }
  // Small boats moored along it, bow to stern
  for (let s = Q0 + 40, k = 0; s < SEA_TO - 180; s += 58 + (k % 3) * 17, k++) if (s < SQ[0] - 4 || s > SQ[1] + 4) for (const [b, full] of [[pick(s).near, true], [pick(s).far, false]] as const) { b.at(s, -H - WALK - 3.1, -1.45); boat(b, k, full); }
  for (let s = Q0; s < SEA_TO; s += 2.5) { if (s + 2.5 > SQ[0] && s < SQ[1]) continue; const p = pick(s); p.near.at(s, quay); p.near.lathe([[0.06, 0], [0.04, 0.1], [0.035, 0.98], [0.06, 1.03], [0, 1.1]], 5, { c: IRON, gloss: 0.5 }, 0, KERB); if (Math.round(s / 2.5) % 2 === 0) { p.far.at(s, quay); p.far.quad([-0.045, KERB, 0], [0.045, KERB, 0], [0.045, KERB + 1.05, 0], [-0.045, KERB + 1.05, 0], { c: IRON }); }
    for (const [b, ys] of [[p.near, [0.35, 0.66, 0.97]], [p.far, [0.95]]] as const) { b.at(s, quay); const e = t.at(s + 2.5, quay), o = t.at(s, quay); b.origin(s, quay); for (const y of ys) { const q = KERB + y, w = y > 0.9 ? 0.04 : 0.022; b.quad([o.x, q - w, o.z], [e.x, q - w, e.z], [e.x, q + w, e.z], [o.x, q + w, o.z], { c: hex(0x34383e), gloss: 0.4 }); } } }
};
