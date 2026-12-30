/** İzmir: the long quay with its palms and grass, white apartment blocks with balconies running the whole front, the bay with the lit hill
 *  across it, ferries and an iron-and-glass pier; then the old bazaar's vaulted shops, and the clock tower on its square. All our own versions. */
import * as THREE from 'three';
import { BLADE, BLADE_GLOW, LOUVRE, PANE, PLANT, RAIL, ROOM, SIGN, STRIPE, TILES } from './atlas';
import type { City, Shore } from './cities';
import type { Glow } from './dress';
import type { House } from './houses';
import { Bag, H, KERB, hex, mul, seeded, type Layout, type Look, type RGB, type Rnd } from './kit';
import { square } from './quay';
import { buoy } from './props';
import { hr } from './hour';

/** Paints Turkish trade words over the shared frames of the dressing atlas: 16 shop boards, 8 hanging signs, 6 stalls and the banner. */
export const words = (c: CanvasRenderingContext2D, shops: string[], blades: string[], stalls: string[], banner: string): void => {
  const INK: [string, string][] = [['#0d2b3e', '#ffe6b8'], ['#7a1418', '#ffe9c8'], ['#123326', '#f6e7c0'], ['#f0ece0', '#8a1a1a'], ['#3a2410', '#ffcf7a'], ['#14161c', '#d8ecff'], ['#0c4a3c', '#fff0d0'], ['#e9dfcc', '#1a3a6a']];
  c.save(); c.textAlign = 'center'; c.textBaseline = 'middle';
  shops.forEach((n, i) => { const x = (i % 2) * 512, y = (i >> 1) * 64, [bg, fg] = INK[(i * 3) % 8]; c.fillStyle = bg; c.fillRect(x, y, 512, 64); c.strokeStyle = fg + '70'; c.lineWidth = 2; c.strokeRect(x + 7, y + 7, 498, 50); c.fillStyle = fg; c.font = i % 2 ? 'italic 700 38px Georgia,serif' : '700 36px "Avenir Next Condensed","Arial Narrow",sans-serif'; c.fillText(n, x + 256, y + 34, 470); });
  blades.forEach((n, i) => { const x = 1024 + i * 64, l = [...n], h = Math.min(40, 168 / l.length), [bg, fg] = INK[(i * 5 + 1) % 8]; c.fillStyle = bg; c.fillRect(x, 0, 64, 192); c.strokeStyle = fg; c.lineWidth = 3; c.strokeRect(x + 5, 5, 54, 182); c.fillStyle = fg; c.font = `800 ${h * 0.92}px "Arial Narrow",Arial,sans-serif`; l.forEach((q, k) => c.fillText(q, x + 32, 97 + (k - (l.length - 1) / 2) * h)); });
  stalls.forEach((n, i) => { const x = 768 + (i % 2) * 128, y = 896 + (i >> 1) * 32; c.fillStyle = INK[(i + 1) % 8][0]; c.fillRect(x, y, 128, 32); c.strokeStyle = '#ffd27a'; c.lineWidth = 1.5; c.strokeRect(x + 2.5, y + 2.5, 123, 27); c.fillStyle = INK[(i + 1) % 8][1]; c.font = '700 20px "Arial Narrow",Arial,sans-serif'; c.fillText(n, x + 64, y + 17, 112); });
  c.fillStyle = '#8a1a20'; c.fillRect(1280, 896, 256, 64); c.strokeStyle = '#f0c860'; c.lineWidth = 3; c.strokeRect(1285, 901, 246, 54); c.fillStyle = '#ffe9b0'; c.font = 'italic 700 34px Georgia,serif'; c.fillText(banner, 1408, 929, 230);
  c.restore();
};

const WHITE = [0xece8de, 0xe6dcc6, 0xf2efe8, 0xdcd8d0, 0xe8d8bc, 0xd8e0e2, 0xf0e4d2, 0xe4e0da].map(hex);
const OLD = [0xeadcb6, 0xd29c4c, 0xa6c0d0, 0xe6d4ac, 0xc8883c, 0x94b0c6, 0xf0e4c6, 0xdcae64].map(hex);
const STONE = hex(0xb8ab94), IRON = hex(0x1d2226), GOLD = hex(0xd8a840), WARM: RGB = [1, 0.74, 0.44];
const D = 10.8;

/** A quad facing the street. */
const face = (b: Bag) => (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k);
/** Both side walls, a strip a floor, with windows so a bend or a gap shows a house and not a slab. */
const sides = (b: Bag, w: number, ys: number[], paint: RGB, r: Rnd, glass: (x: number) => Look): void => {
  for (let f = 1; f < ys.length; f++) { const y0 = ys[f - 1], y1 = ys[f], k: Look = { c: mul(paint, 0.82 + ((f * 5) % 3) * 0.06) }; b.quad([w, y0, 0], [w, y0, -D], [w, y1, -D], [w, y1, 0], k); b.quad([-w, y0, -D], [-w, y0, 0], [-w, y1, 0], [-w, y1, -D], k);
    if (f > 1) for (const z of [-3, -7.6]) { const a = y0 + 0.9, c = Math.min(y1 - 0.4, a + 1.5); b.quad([w + 0.03, a, z + 0.55], [w + 0.03, a, z - 0.55], [w + 0.03, c, z - 0.55], [w + 0.03, c, z + 0.55], glass(r())); b.quad([-w - 0.03, a, z - 0.55], [-w - 0.03, a, z + 0.55], [-w - 0.03, c, z + 0.55], [-w - 0.03, c, z - 0.55], glass(r())); } }
 const top = ys[ys.length - 1]; b.quad([w, ys[0], -D], [-w, ys[0], -D], [-w, top, -D], [w, top, -D], { c: mul(paint, 0.85) }); // the back shows across squares and bends
  for (let f = 2; f < ys.length; f += 2) for (let x = -w + 1.6; x < w - 1; x += 4.2) { const a = ys[f - 1] + 0.9, c = Math.min(ys[f] - 0.4, a + 1.5); b.quad([x + 0.55, a, -D - 0.03], [x - 0.55, a, -D - 0.03], [x - 0.55, c, -D - 0.03], [x + 0.55, c, -D - 0.03], glass(r())); }
};
const pane = (t: number): Look => (hr.lamp > 0 && t < 0.42 ? { c: t < 0.34 ? [1, 0.77, 0.48] : [0.74, 0.84, 1], cell: PANE[0], glow: 0.45 + t } : { c: [1, 1, 1], cell: PANE[1], glow: 0.17, gloss: 0.9 });

/** Quay block: a recessed café or bar below, then floor after floor of long balconies, a set-back top storey and solar boilers on the roof. */
const block = (b: Bag, h: House): void => {
  const r = seeded(61 + h.i * 89); r(); const w = h.w / 2, F = face(b), g = 4.3 * h.tall, fl = 3.02 * h.tall, up = h.floors - 1, yb = KERB + g, top = yb + up * fl, on = hr.lamp > 0, paint = WHITE[(h.i * 3 + Math.floor(r() * 3)) % 8];
  const style = Math.floor(r() * 3), Z = 1.12, trim: Look = { c: mul(paint, 1.06) }, wall: Look = { c: mul(paint, 0.9) }, metal: Look = { c: hex(0x9aa0a4), gloss: 0.7 };
  const accent = [0x2c5a78, 0x8a3a2a, 0x3a6a54, 0xb07830, 0x54565c, 0x7a2a3a].map(hex)[(h.i + Math.floor(r() * 6)) % 6], glassRail: Look = { c: style === 1 ? hex(0x6a8a80) : hex(0x8aa2b0), gloss: 0.95 };
  h.top = top; h.eave = Z; b.stand(h.x, h.z, h.turn, h.s, h.d);
  // Ground floor: stone piers, the shop set back behind them, a door to the flats at one end
  const doorW = 1.7, left = r() < 0.5, dx = (left ? -1 : 1) * (w - doorW / 2 - 0.35), a = left ? -w + doorW + 0.7 : -w + 0.35, c = left ? w - 0.35 : w - doorW - 0.7, rec = -0.55, ys = KERB + 3.15 * h.tall;
  h.door = h.s - h.side * dx;
  if (on) for (const x of [a + 1.5, c - 1.5]) b.extra.push({ p: b.point(x, ys - 0.4, 0.6), i: 4.2, c: [1, 0.68, 0.38] });
  const nb = Math.max(2, Math.round((c - a) / 2.7)), U = (c - a) / nb, stone: Look = { c: mul(STONE, 1.05) };
  for (const [x0, x1] of [[-w, Math.min(a, dx - doorW / 2)], [Math.max(c, dx + doorW / 2), w], left ? [dx + doorW / 2, a] : [c, dx - doorW / 2]]) if (x1 - x0 > 0.01) F(x0, x1, KERB, yb, 0, stone);
  F(a, c, ys, yb, 0, stone); b.quad([a, ys, rec], [c, ys, rec], [c, ys, 0], [a, ys, 0], { c: hex(0x6a5a44), glow: on ? 0.5 : 0.3 });
  for (const [x, e] of [[a, 1], [c, -1]] as const) b.quad([x, KERB, e > 0 ? 0 : rec], [x, KERB, e > 0 ? rec : 0], [x, ys, e > 0 ? rec : 0], [x, ys, e > 0 ? 0 : rec], stone);
  b.quad([a, KERB + 0.02, 0], [c, KERB + 0.02, 0], [c, KERB + 0.02, rec], [a, KERB + 0.02, rec], { c: hex(0x5a4a3a) });
  for (let i = 0; i < nb; i++) { const x0 = a + i * U, x1 = x0 + U; F(x0, x1, KERB + 0.35, ys - 0.02, rec, { c: [1, 0.88, 0.68], cell: ROOM[(h.i + i) % 3], glow: on ? 1.05 : 0.5 }); F(x0, x1, KERB, KERB + 0.35, rec, { c: hex(0x2a2420) }); F(x0 - 0.035, x0 + 0.035, KERB, ys, rec + 0.02, { c: IRON }); F(x0, x1, ys - 0.7, ys - 0.64, rec + 0.02, { c: IRON }); }
  F(c - 0.035, c + 0.035, KERB, ys, rec + 0.02, { c: IRON });
  // the flats' door: a dark frame, lit glass with bars, a lamp above
  F(dx - doorW / 2, dx + doorW / 2, KERB, yb, -0.12, { c: mul(accent, 0.7) }); F(dx - 0.62, dx + 0.62, KERB + 0.06, KERB + 2.5, -0.1, { c: WARM, glow: on ? 0.75 : 0.25 }); for (const x of [-0.62, -0.02, 0.58]) F(dx + x, dx + x + 0.05, KERB, KERB + 2.55, -0.08, { c: IRON }); b.box(doorW + 0.3, 0.12, 0.7, dx, KERB + 2.85, 0.2, trim, 'tfblr'); if (on) b.box(0.5, 0.08, 0.2, dx, KERB + 2.74, 0.3, { c: WARM, glow: 3 }, 'fb');
  // fascia with the board, then an awning or a flat canopy with downlights
  const j = (h.i * 5 + 3) % 16, sw = Math.min(c - a - 0.4, 5.2), mx = (a + c) / 2; b.box(c - a, 0.66, 0.1, mx, ys + 0.44, 0.05, { c: IRON }, 'lrtb'); F(a, c, ys + 0.11, ys + 0.77, 0.1, { c: IRON }); F(mx - sw / 2, mx + sw / 2, ys + 0.12, ys + 0.12 + sw / 8, 0.11, { c: [1, 0.94, 0.84], cell: SIGN[j], glow: on ? 1.1 : 0.5 });
  b.veil(a, c, ys, 0.13, 1.1);
  if (r() < 0.65) { const cloth: Look = r() < 0.5 ? { c: [1, 1, 1], cell: STRIPE[h.i % 2], glow: on ? 0.4 : 0.2 } : { c: accent, glow: on ? 0.5 : 0.25 }, z = 1.35, y = ys + 0.05; b.quad([a, y - 0.62, z], [c, y - 0.62, z], [c, y, 0.05], [a, y, 0.05], cloth); b.quad([a, y - 0.86, z], [c, y - 0.86, z], [c, y - 0.62, z], [a, y - 0.62, z], { ...cloth, sway: 0.05, hang: 'v' }); }
  else { b.box(c - a, 0.14, 1.2, mx, ys + 0.02, 0.6, { c: mul(accent, 0.8) }, 'lrtf'); b.quad([a, ys - 0.05, 0], [c, ys - 0.05, 0], [c, ys - 0.05, 1.2], [a, ys - 0.05, 1.2], { c: hex(0x8a7458), glow: on ? 0.45 : 0.3 }); if (on) for (let x = a + 0.9; x < c - 0.5; x += 1.9) b.box(0.22, 0.05, 0.22, x, ys - 0.08, 0.75, { c: WARM, glow: 3.5 }, 'b'); }
  for (const x of [a + 0.3, c - 0.3]) { b.lathe([[0.2, 0], [0.3, 0.55], [0.24, 0.58]], 5, { c: hex(0xa8603a) }, x, KERB, 0.3); b.quad([x - 0.45, KERB + 0.5, 0.32], [x + 0.45, KERB + 0.5, 0.32], [x + 0.45, KERB + 1.2, 0.32], [x - 0.45, KERB + 1.2, 0.32], { c: [1, 1, 1], cell: PLANT, soft: true }); }
  if (r() < 0.45) { const q = Math.floor(r() * 8), x = (r() < 0.5 ? -1 : 1) * (w - 0.3), y = yb + 0.4, k: Look = { c: [1, 1, 1], cell: BLADE[q], glow: BLADE_GLOW[q] * (on ? 1 : 0.4) }; for (const e of [-0.06, 0.06]) b.quad([x + e, y, e > 0 ? 1.9 : 1.15], [x + e, y, e > 0 ? 1.15 : 1.9], [x + e, y + 2.3, e > 0 ? 1.15 : 1.9], [x + e, y + 2.3, e > 0 ? 1.9 : 1.15], k); }
  // Flats: wall, sliding doors with shutters, a balcony the whole width, partitions between neighbours, awnings, plants
  const n = Math.max(3, Math.round(h.w / 3.1)), V = h.w / n, stair = style === 2 ? 1 + Math.floor(r() * (n - 2)) : -1;
  for (let f = 0; f < up; f++) { const y = yb + f * fl; F(-w, w, y, y + fl, 0, { ...wall, c: mul(wall.c, 0.95 + r() * 0.08) });
    const flatGlow = on && r() < 0.16; // somebody sitting out with the balcony lamp on
    for (let k = 0; k < n; k++) { const x = -w + (k + 0.5) * V, hw = Math.min(1.05, V / 2 - 0.3), y0 = y + 0.1, y1 = y + 2.4, t = r();
      F(x - hw - 0.09, x + hw + 0.09, y0, y1 + 0.09, 0.02, { c: style === 0 ? mul(accent, 0.8) : hex(0x6a645a) }); F(x - hw, x + hw, y0, y1, 0.035, pane(t)); F(x - 0.035, x + 0.035, y0, y1, 0.05, { c: IRON });
      if (r() < 0.18) F(x - hw, x + hw, y1 - 0.4 - r() * 1.1, y1, 0.06, { c: mul(hex(0xe0dccc), 0.8), cell: LOUVRE });
      b.box(hw * 2 + 0.3, 0.16, 0.2, x, y1 + 0.17, 0.1, trim, 'fb'); }
    if (hasStair(stair)) { const x = -w + (stair + 0.5) * V; b.box(V, fl, Z + 0.12, x, y + fl / 2, (Z + 0.12) / 2, { c: mul(accent, 1.1) }, 'lrf'); F(x - 0.3, x + 0.3, y + 0.5, y + 2.5, Z + 0.14, pane(f % 3 ? 0.6 : 0.2)); }
    // the slab, the rail (tinted glass, or iron bars) and its cap
    const seg: [number, number][] = stair < 0 ? [[-w + 0.04, w - 0.04]] : [[-w + 0.04, -w + stair * V], [-w + (stair + 1) * V, w - 0.04]], z = style === 2 && f % 2 ? Z - 0.25 : Z;
    for (const [x0, x1] of seg) { if (x1 - x0 < 0.4) continue; const m = (x0 + x1) / 2, W = x1 - x0; b.box(W, 0.16, z, m, y, z / 2, trim, 'lrfb'); // no top: a balcony floor above head height is never seen
      b.veil(x0, x1, y - 0.08, 0.068, 0.8);
      if (style === 1 && f % 3 === 2) { b.quad([x0, y + 0.08, z], [x1, y + 0.08, z], [x1, y + 1.06, z], [x0, y + 1.06, z], { c: [1, 1, 1], cell: RAIL }, [0, 0, Math.max(0.3, W / 8), 1]); }
      else { F(x0, x1, y + 0.2, y + 0.92, z - 0.03, glassRail); for (let x = x0; x <= x1 + 0.01; x += W / Math.ceil(W / 2.4)) F(x - 0.025, x + 0.025, y + 0.06, y + 1.03, z - 0.01, metal); }
      b.box(W, 0.07, 0.11, m, y + 1.05, z - 0.04, metal, 'fb'); }
    if (flatGlow) { const x = -w + (Math.floor(r() * n) + 0.5) * V; b.box(0.3, 0.14, 0.1, x, y + 2.68, 0.08, { c: WARM, glow: 3 }, 'fb'); }
    for (let k = 1; k < n; k++) if (k % 2 === 0 && k !== stair && k !== stair + 1) b.box(0.1, fl - 0.16, z - 0.1, -w + k * V, y + fl / 2, (z - 0.1) / 2, trim, 'lrf');
    for (let k = 0; k < n; k++) { if (k === stair) continue; const x = -w + (k + 0.5) * V, q = r();
      if (q < 0.17) { const cl: Look = { c: f % 2 ? accent : hex(0xd8c8a0), glow: on ? 0.3 : 0.2 }, hw = V / 2 - 0.2; b.quad([x - hw, y + 2.05, z + 0.15], [x + hw, y + 2.05, z + 0.15], [x + hw, y + 2.75, 0.05], [x - hw, y + 2.75, 0.05], cl); b.quad([x - hw, y + 1.9, z + 0.15], [x + hw, y + 1.9, z + 0.15], [x + hw, y + 2.05, z + 0.15], [x - hw, y + 2.05, z + 0.15], { ...cl, sway: 0.04, hang: 'v' }); }
      else if (q < 0.4) b.quad([x - 0.7, y + 0.85, z + 0.03], [x + 0.7, y + 0.85, z + 0.03], [x + 0.7, y + 1.55, z + 0.03], [x - 0.7, y + 1.55, z + 0.03], { c: [1, 1, 1], cell: PLANT, soft: true }); } }
  F(-w, -w + 0.22, yb, top, 0.03, trim); F(w - 0.22, w, yb, top, 0.03, trim);
  sides(b, w, [KERB, ...Array.from({ length: up + 1 }, (_, f) => yb + f * fl)], paint, r, pane);
  for (let f = 2; f < up; f += 2) b.box(0.3, 0.55, 0.85, w + 0.16, yb + f * fl + 0.6, -5.2, { c: hex(0xd8d8d4) }, 'rtfk');
  // Roof: cornice slab, a set-back top storey on some, solar panels with their tanks
  b.box(h.w, 0.2, Z + 0.1, 0, top, (Z + 0.1) / 2, trim, 'tfb'); b.veil(-w, w, top - 0.1, 0.068, 0.5); b.quad([-w, top + 0.05, 0], [w, top + 0.05, 0], [w, top + 0.05, -D], [-w, top + 0.05, -D], { c: hex(0x585048) }); b.box(h.w, 0.9, 0.16, 0, top + 0.55, -0.1, { ...wall }, 'tf');
  for (const x of [-w + 0.08, w - 0.08]) b.box(0.16, 0.9, D, x, top + 0.55, -D / 2, wall, 'lrt');
  if (r() < 0.5) { const pw = h.w * (0.5 + r() * 0.3), px = (r() - 0.5) * (h.w - pw), y = top + 0.05; b.box(pw, 2.7, 5, px, y + 1.35, -4.6, wall, 'lrf'); b.box(pw + 0.6, 0.14, 5.9, px, y + 2.75, -4.3, trim, 'lrtfb'); for (let x = px - pw / 2 + 1; x < px + pw / 2 - 0.7; x += 1.9) F(x - 0.65, x + 0.65, y + 0.1, y + 2.2, -2.08, pane(r())); }
  for (let i = 0, x = -w + 1.4; h.floors < 7 && i < 3 && x < w - 1; i++, x += 2.6 + r() * 2) { const y = top + 1; b.quad([x - 0.7, y, -7.6], [x + 0.7, y, -7.6], [x + 0.7, y + 0.95, -8.6], [x - 0.7, y + 0.95, -8.6], { c: hex(0x24384e), gloss: 0.9 }); b.box(1.4, 0.45, 0.45, x, y + 1.2, -9, { c: hex(0xe4e4e0) }, 'lrtf'); }
  b.extra.length = 0;
};
/** Is there a stair bay? */
const hasStair = (stair: number): boolean => stair >= 0;

/** Arched opening: the wall left of, right of and above it in one piece, the depth of its reveal, and what is at the back. */
const vault = (b: Bag, x: number, U: number, ow: number, y1: number, yt: number, deep: number, wall: Look, back: Look): void => {
  const F = face(b), s = y1 - ow, N = 5, soffit: Look = { c: mul(STONE, 1.1), glow: hr.lamp > 0 ? 0.32 : undefined };
  F(x - U / 2, x - ow, KERB, yt, 0, wall); F(x + ow, x + U / 2, KERB, yt, 0, wall);
  for (let i = 0; i < N; i++) { const p = Math.PI - (i * Math.PI) / N, q = Math.PI - ((i + 1) * Math.PI) / N, x0 = x + Math.cos(p) * ow, y0 = s + Math.sin(p) * ow, X = x + Math.cos(q) * ow, Y = s + Math.sin(q) * ow;
    b.quad([x0, y0, 0], [X, Y, 0], [X, yt, 0], [x0, yt, 0], wall); b.quad([x0, y0, -deep], [X, Y, -deep], [X, Y, 0], [x0, y0, 0], soffit); b.tri([x, s, -deep], [X, Y, -deep], [x0, y0, -deep], back);
    b.quad([x0, y0, 0.03], [X, Y, 0.03], [x + Math.cos(q) * (ow + 0.16), s + Math.sin(q) * (ow + 0.16), 0.03], [x + Math.cos(p) * (ow + 0.16), s + Math.sin(p) * (ow + 0.16), 0.03], { c: i % 2 ? hex(0xd8ccb0) : hex(0x9a5a40) }); }
  F(x - ow, x + ow, KERB, s, -deep, back);
  b.quad([x - ow, KERB, -deep], [x - ow, KERB, 0], [x - ow, s, 0], [x - ow, s, -deep], soffit); b.quad([x + ow, KERB, 0], [x + ow, KERB, -deep], [x + ow, s, -deep], [x + ow, s, 0], soffit);
};

/** Bazaar house: vaulted shops with brass and spice under cloth, plaster or stone floors with a bay window and iron shutters, tiles or a small dome. */
const bazaar = (b: Bag, h: House): void => {
  const r = seeded(17 + h.i * 97); r(); const w = h.w / 2, F = face(b), g = 3.9 * h.tall, fl = 3.15 * h.tall, up = h.floors - 1, yb = KERB + g, top = yb + up * fl, on = hr.lamp > 0, stoneUp = r() < 0.3, paint = stoneUp ? STONE : OLD[(h.i * 3 + Math.floor(r() * 3)) % 8];
  const iron = [0x2c5a54, 0x35506e, 0x5a6a3c, 0x6a3a30, 0x55585a].map(hex)[Math.floor(r() * 5)], ground: Look = { c: mul(STONE, 0.95) }, wall: Look = { c: paint }, trim: Look = { c: mul(STONE, 1.15) };
  h.top = top; h.eave = 0.65; b.stand(h.x, h.z, h.turn, h.s, h.d);
  const n = Math.max(2, Math.round(h.w / 3.4)), U = h.w / n, door = Math.floor(r() * n);
  for (let i = 0; i < n; i++) { const x = -w + (i + 0.5) * U, ow = Math.min(1.35, U / 2 - 0.3), y1 = yb - 0.55, closed = i === door;
    if (on && !closed) b.extra.push({ p: b.point(x, KERB + 2.2, 0.5), i: 3.6, c: [1, 0.66, 0.34] });
    vault(b, x, U, ow, y1, yb, 0.75, ground, closed ? { c: mul(iron, 0.8) } : { c: hex(0x8a5a2c), glow: on ? 0.75 : 0.35 });
    if (closed) { h.door = h.s - h.side * x; F(x - 0.03, x + 0.03, KERB, y1 - 0.5, -0.72, { c: IRON }); for (let y = 0.8; y < 2.4; y += 1.2) F(x - ow, x + ow, KERB + y, KERB + y + 0.04, -0.72, { c: IRON }); continue; }
    F(x - ow + 0.15, x + ow - 0.15, KERB + 0.9, y1 - ow + 0.1, -0.73, { c: [1, 0.86, 0.62], cell: ROOM[(h.i + i) % 3], glow: on ? 0.95 : 0.4 });
    b.box(ow * 2 - 0.2, 0.75, 0.55, x, KERB + 0.38, -0.3, { c: hex(0x6a4424) }, 'lrtf');
    const trade = (h.i + i) % 3, y = KERB + 0.76;
    if (trade === 0) for (let k = 0; k < 3; k++) { const X = x - ow + 0.45 + (k * (ow * 2 - 0.9)) / 2; b.lathe([[0.19, 0], [0.22, 0.28], [0.18, 0.3]], 4, { c: hex(0xb8a078) }, X, y, -0.2); b.lathe([[0.18, 0.28], [0.1, 0.38], [0, 0.46]], 4, { c: hex([0x9a1a10, 0xb87808, 0x4a5a18, 0x6a2c10][k]), glow: on ? 0.5 : undefined }, X, y, -0.2); } // spices
    else if (trade === 1) { for (let k = 0; k < 3; k++) { const X = x - ow + 0.45 + (k * (ow * 2 - 0.9)) / 2; b.lathe([[0.1, 0], [0.2, 0.18], [0.06, 0.4], [0, 0.58]], 4, { c: GOLD, glow: on ? 0.55 : undefined, gloss: 0.9 }, X, y, -0.2); } // brass and copper
      for (let k = 0; k < 3; k++) { const X = x - ow * 0.5 + k * ow * 0.5, Y = y1 - ow - 0.05; b.box(0.02, 0.35, 0.02, X, Y + 0.2, -0.15, { c: IRON }, 'f'); b.lathe([[0, -0.2], [0.17, -0.08], [0.14, 0.01]], 4, { c: hex(0xc0683a), glow: on ? 0.6 : undefined, gloss: 0.8 }, X, Y, -0.15); } }
    else for (let k = 0; k < 4; k++) b.box(0.4, 0.2 + r() * 0.2, 0.34, x - ow + 0.4 + k * (ow * 2 - 0.8) / 3, y + 0.14, -0.22, { c: hex([0xe0c890, 0xa86a3a, 0xd8d0c0, 0x7a9a50][Math.floor(r() * 4)]), glow: on ? 0.6 : undefined }, 'lrtf');
    if (on) b.box(0.12, 0.18, 0.12, x, y1 - ow - 0.02, -0.4, { c: WARM, glow: 3.4 }, 'lrfb');
    if (r() < 0.75) { const cloth: Look = r() < 0.5 ? { c: [1, 1, 1], cell: STRIPE[(h.i + i) % 2], glow: on ? 0.42 : 0.2 } : { c: hex([0x9a2a22, 0x1f5a6a, 0xc8a460, 0x4a6a34][Math.floor(r() * 4)]), glow: on ? 0.34 : 0.2 }, ya = yb - 0.62, z = 1.25 + r() * 0.35, X = ow + 0.2; b.quad([x - X, ya - 0.55, z], [x + X, ya - 0.55, z], [x + X, ya + 0.05, 0.05], [x - X, ya + 0.05, 0.05], cloth); b.quad([x - X, ya - 0.8, z], [x + X, ya - 0.8, z], [x + X, ya - 0.55, z], [x - X, ya - 0.55, z], { ...cloth, sway: 0.07, hang: 'v' }); } }
  const j = (h.i * 7 + 1) % 16; if (r() < 0.8) { const x = -w + (((door + 1) % n) + 0.5) * U, sw = Math.min(U - 0.2, 3.2); F(x - sw / 2 - 0.05, x + sw / 2 + 0.05, yb - 0.44, yb - 0.44 + sw / 8 + 0.08, 0.05, { c: IRON }); F(x - sw / 2, x + sw / 2, yb - 0.4, yb - 0.4 + sw / 8, 0.07, { c: [1, 0.93, 0.82], cell: SIGN[j], glow: on ? 1 : 0.5 }); }
  // Upper floors: windows with iron shutters and, on most, a bay on brackets
  const bays = Math.max(2, Math.round(h.w / 2.7)), V = h.w / bays, bay = r() < 0.7 ? Math.floor(r() * (bays - 1)) : -1;
  for (let f = 0; f < up; f++) { const y = yb + f * fl; F(-w, w, y, y + fl, 0, { ...wall, c: mul(wall.c, 0.93 + r() * 0.12) }); if (stoneUp) for (let q = y + 0.8; q < y + fl; q += 0.8) F(-w, w, q, q + 0.03, 0.008, { c: mul(STONE, 0.55) });
    for (let k = 0; k < bays; k++) { if (bay >= 0 && (k === bay || k === bay + 1)) continue; const x = -w + (k + 0.5) * V, y0 = y + 0.75, y1 = y + fl - 0.5, t = r(); F(x - 0.62, x + 0.62, y0 - 0.1, y1 + 0.14, 0.02, trim); F(x - 0.48, x + 0.48, y0, y1, 0.035, pane(t)); b.box(1.36, 0.12, 0.22, x, y0 - 0.14, 0.11, trim, 'f'); b.box(1.36, 0.16, 0.16, x, y1 + 0.22, 0.08, trim, 'f');
      const sh: Look = { c: mul(iron, 1.7), cell: LOUVRE }; if (t > 0.86) { F(x - 0.48, x, y0, y1, 0.06, sh); F(x, x + 0.48, y0, y1, 0.06, sh); } else for (const e of [-1, 1]) { const q = x + e * 0.66, z = q + e * 0.46; F(Math.min(q, z), Math.max(q, z), y0, y1, 0.07, sh); } } }
  if (bay >= 0) { const x = -w + (bay + 1) * V, W = V * 1.75, Z = 0.62, y0 = yb + 0.05, y1 = top - 0.12;
    b.box(W, y1 - y0, Z, x, (y0 + y1) / 2, Z / 2, { c: mul(paint, 1.08) }, 'lrf'); b.box(W + 0.16, 0.18, Z + 0.14, x, y0, (Z + 0.14) / 2, trim, 'lrtfb'); b.box(W + 0.16, 0.14, Z + 0.14, x, y1, (Z + 0.14) / 2, trim, 'lrtfb');
    for (const e of [-1, 0, 1]) { const X = x + e * (W / 2 - 0.2); b.quad([X - 0.07, y0 - 0.55, 0.03], [X + 0.07, y0 - 0.55, 0.03], [X + 0.07, y0 - 0.08, Z - 0.1], [X - 0.07, y0 - 0.08, Z - 0.1], trim); b.tri([X + 0.07, y0 - 0.55, 0], [X + 0.07, y0, 0], [X + 0.07, y0 - 0.08, Z - 0.1], trim); b.tri([X - 0.07, y0 - 0.55, 0], [X - 0.07, y0 - 0.08, Z - 0.1], [X - 0.07, y0, 0], trim); }
    for (let f = 0; f < up; f++) { const a = yb + f * fl + 0.7, c = a + fl - 1.2; for (const e of [-1, 0, 1]) { const X = x + e * (W / 3.1); F(X - 0.42, X + 0.42, a - 0.08, c + 0.1, Z + 0.015, trim); F(X - 0.33, X + 0.33, a, c, Z + 0.03, pane(r())); F(X - 0.02, X + 0.02, a, c, Z + 0.045, { c: IRON }); }
      for (const e of [-1, 1]) { const X = x + e * (W / 2 + 0.012); b.quad([X, a, Z / 2 + e * 0.2], [X, a, Z / 2 - e * 0.2], [X, c, Z / 2 - e * 0.2], [X, c, Z / 2 + e * 0.2], pane(r())); } } }
  sides(b, w, [KERB, ...Array.from({ length: up + 1 }, (_, f) => yb + f * fl)], paint, r, pane);
  b.box(h.w, 0.2, 0.26, 0, yb, 0.12, trim, 'tfb'); b.box(h.w, 0.22, 0.3, 0, top - 0.1, 0.14, trim, 'tfb');
  const tiles: Look = { c: [1, 0.92, 0.86], cell: TILES }, E = 0.65;
  if (r() < 0.22) { b.box(h.w, 0.7, 0.24, 0, top + 0.35, 0, wall, 'lrtfk'); b.quad([-w, top + 0.05, 0], [w, top + 0.05, 0], [w, top + 0.05, -D], [-w, top + 0.05, -D], { c: hex(0x605448) });
    const R = Math.min(2.4, w - 0.6), x = (r() - 0.5) * (w - R); b.lathe([[R + 0.2, 0], [R + 0.2, 0.9], [R + 0.32, 1]], 10, trim, x, top, -2.8); b.lathe([[R, 0.9], [R * 0.92, 1.6], [R * 0.66, 2.2], [R * 0.3, 2.55], [0, 2.65]], 10, { c: hex(0x7a8a90), gloss: 0.5, glow: on ? 0.3 : undefined }, x, top, -2.8); b.lathe([[0.06, 2.6], [0.14, 2.8], [0.04, 3], [0, 3.3]], 5, { c: GOLD, gloss: 0.9 }, x, top, -2.8); }
  else { const p = 1.3 + r() * 0.8, zr = -D * 0.45; b.quad([-w, top + 0.04, E], [w, top + 0.04, E], [w, top + p, zr], [-w, top + p, zr], tiles); b.quad([w, top + 0.04, -D], [-w, top + 0.04, -D], [-w, top + p, zr], [w, top + p, zr], tiles); b.tri([w, top, 0], [w, top, -D], [w, top + p, zr], wall); b.tri([-w, top, -D], [-w, top, 0], [-w, top + p, zr], wall); b.box(h.w, 0.1, E, 0, top, E / 2, { c: hex(0x5a4030) }, 'fb'); b.box(0.6, 1.3, 0.55, (r() - 0.5) * w, top + p * 0.7 + 0.3, zr + 1.2, { c: hex(0x9a5a44) }, 'lrtfk'); }
  b.extra.length = 0;
};

/** A date palm: ringed trunk lit from its foot, folded fronds that bend over. */
export const palm = (b: Bag, r: Rnd, x: number, z: number, high: number, glow?: Glow[], lod: 0 | 1 | 2 = 0): void => {
  // lod: 0 the quay's, 1 the lighter street palm, 2 its far and mirror copy
  const on = hr.lamp > 0, joints = [5, 3, 1][lod], fronds = [18, 12, 6][lod], leaves = [6, 4, 2][lod], rings: [number, number][] = [[0.25, 0], [0.16, 0.35]]; for (let i = 1; i <= joints; i++) { const y = 0.35 + ((high - 0.35) * i) / joints; rings.push([0.125, y - 0.07], [0.17, y]); }
  b.lathe(rings, [6, 5, 3][lod], j => ({ c: hex(j % 2 ? 0x6a4e34 : 0x94744e), glow: on ? 0.7 * Math.exp(-j / 3) + 0.12 : undefined }), x, KERB, z);
  const top = KERB + high; b.lathe([[0.16, -0.15], [0.32, 0.2], [0.2, 0.6], [0, 0.75]], [6, 5, 3][lod], { c: hex(0xa86a30), glow: on ? 0.4 : undefined }, x, top, z);
  for (let i = 0; i < fronds; i++) { const a = (i / fronds) * Math.PI * 2 + r() * 0.4, c = Math.cos(a), s = Math.sin(a), up = [1.8, 1, 0.3][i % 3], len = 3 + r() * 0.8, k: Look = { c: hex(i % 3 ? 0x4a7a34 : 0x6a8a3a), leaf: true, sway: 0.05, glow: on ? 0.2 + 0.16 * (i % 2 ? 0 : 1) : undefined };
    const P = (t: number, side: number): RGB => { const d = len * t, y = top + 0.5 + up * Math.sin(t * 2.6) - t * t * 2.1, q = 0.62 * Math.sin(Math.PI * Math.min(0.92, t * 0.85 + 0.12)); return [x + c * d - s * q * side, y - Math.abs(side) * 0.22, z + s * d + c * q * side]; };
    if (lod < 2) b.tube([P(0, 0), P(0.5, 0), P(1, 0)], [0.04, 0.025, 0.008], 3, k); for (let j = 0; j < leaves; j++) for (const e of [-1, 1]) b.tri(P(j / leaves, 0), P((j + 0.55) / leaves, 0), P((j + 1.5) / leaves, e * (lod < 2 ? 1.2 : 1.6)), k); } // leaflets, raked forward
  if (on && glow) glow.push({ p: b.point(x + 0.3, KERB + 0.15, z + 0.3), c: [1.6, 1.05, 0.45], size: 1.3 });
};

/** A round-topped horseshoe arch standing just proud of a wall facing +z, its dark or lit inside behind it. */
const horseshoe = (b: Bag, x: number, y: number, z: number, R: number, leg: number, inside: Look, ring: Look): void => {
  const A = (i: number, q = R): RGB => { const t = -0.55 + ((Math.PI + 1.1) * i) / 8; return [x + Math.cos(t) * q, y + Math.sin(t) * q, z]; }, foot = Math.cos(0.55) * R, low = y - Math.sin(0.55) * R;
  for (let i = 0; i < 8; i++) b.tri([x, y, z], A(i), A(i + 1), inside); b.tri([x, y, z], [x - foot, low, z], [x + foot, low, z], inside); b.quad([x - foot, low - leg, z], [x + foot, low - leg, z], [x + foot, low, z], [x - foot, low, z], inside);
  for (let i = 0; i < 8; i++) { const p = A(i, R * 1.26), q = A(i + 1, R * 1.26), a = A(i), c = A(i + 1); b.quad([a[0], a[1], z + 0.05], [p[0], p[1], z + 0.05], [q[0], q[1], z + 0.05], [c[0], c[1], z + 0.05], { ...ring, c: i % 2 ? ring.c : mul(ring.c, 0.66) }); }
  for (const e of [-1, 1]) b.box(R * 0.22, leg, 0.14, x + e * foot * 1.12, low - leg / 2, z, ring, 'lrf');
};

/** The square's clock tower: a stepped eight-sided plinth, a fountain under a little dome on each face, three carved stages, four clocks. */
const clockSquare = (b: Bag, half: number, set: number, glow: Glow[], r: Rnd): void => {
  const on = hr.lamp > 0, m = (g: number, c = 0xe8dcc0): Look => ({ c: hex(c), glow: on ? g * 0.38 : undefined }), cz = set * 0.5;
  for (let i = 0, nx = Math.round(half), nz = Math.round(set / 2); i < nx; i++) for (let j = 0; j < nz; j++) { const dx = (half * 2) / nx, dz = set / nz, x = -half + i * dx, z = j * dz, ring = Math.hypot(x + dx / 2, z + dz / 2 - cz) < 10; b.quad([x, KERB, z + dz - 0.04], [x + dx - 0.04, KERB, z + dz - 0.04], [x + dx - 0.04, KERB, z], [x, KERB, z], { c: mul(hex(ring ? 0x9a846a : 0x6e6a64), 0.82 + ((i * 7 + j * 13) % 9) * 0.045), soft: true }); }
  for (let i = 0; i < 3; i++) b.lathe([[6.4 - i * 0.6, i * 0.2], [6.4 - i * 0.6, i * 0.2 + 0.2], [5.8 - i * 0.6, i * 0.2 + 0.2]], 8, m(0.4, 0xc8bca0), 0, KERB, cz);
  const y = KERB + 0.6;
  for (let k = 0; k < 4; k++) { const u = b.part(0, y, cz, (k * Math.PI) / 2);
    // a wing on each face: three slim columns, the arch, a dome, the basin with its water
    b.box(2.5, 3.3, 1.2, 0, 1.65, 2.1, m(0.62), 'lrf'); horseshoe(b, 0, 2.15, 2.72, 0.66, 1.3, m(0.35, 0x6a4a30), m(1.05, 0xf0e4c8));
    for (const x of [-1.32, 1.32]) b.lathe([[0.2, 0], [0.12, 0.3], [0.11, 2.6], [0.22, 2.9]], 6, m(0.9, 0xf4ece0), x, 0, 2.75);
    b.box(2.95, 0.34, 1.6, 0, 3.45, 2.15, m(0.85), 'lrtfb'); for (let x = -1.3; x <= 1.31; x += 0.52) b.box(0.22, 0.36, 0.14, x, 3.8, 2.9, m(0.75), 'lrtf');
    b.lathe([[0.85, 0], [0.85, 0.3], [0.78, 0.7], [0.45, 1.1], [0, 1.3]], 8, m(0.55, 0x9aaab0), 0, 3.6, 2.1); b.lathe([[0.05, 1.3], [0.1, 1.5], [0, 1.85]], 5, { c: GOLD, glow: on ? 1.3 : undefined }, 0, 3.6, 2.1);
    b.lathe([[0.45, 0], [1.05, 0.55], [1.15, 0.65], [0.95, 0.66]], 10, m(0.7), 0, -0.55, 3.75); b.lathe([[0.95, 0.58], [0, 0.6]], 10, { c: hex(0x50a8c0), glow: on ? 0.9 : undefined, gloss: 1 }, 0, -0.55, 3.75); b.tube([[0, 1.1, 2.75], [0, 0.75, 3.2], [0, 0.1, 3.6]], 0.035, 3, { c: [0.7, 0.9, 1], glow: on ? 1.6 : 0.7 });
    u(); if (on) glow.push({ p: b.point(Math.sin((k * Math.PI) / 2) * 4.6, y + 0.3, cz + Math.cos((k * Math.PI) / 2) * 4.6), c: [1.8, 1.15, 0.5], size: 2.4 }); }
  // the shaft, stage over stage, each narrower, with a cornice between
  let at = y + 3.4; for (const [R, hh, g] of [[2.3, 5.2, 0.9], [1.85, 4.6, 0.62], [1.55, 3.8, 0.42]]) { b.lathe([[R, 0], [R * 0.97, hh]], 8, m(g * 0.7, 0xc4a880), 0, at, cz); for (let k = 0; k < 4; k++) { const u = b.part(0, at, cz, (k * Math.PI) / 2), z = R * 0.93; horseshoe(b, 0, hh * 0.62, z + 0.03, R * 0.24, hh * 0.32, k % 2 ? m(1.3, 0xffc878) : m(0.25, 0x4a3420), m(g + 0.45, 0xfaf0da)); for (const x of [-R * 0.55, R * 0.55]) b.lathe([[0.13, 0], [0.08, hh * 0.85], [0.17, hh]], 4, m(g + 0.2), x, 0, z); u(); }  at += hh; b.lathe([[R * 0.97, 0], [R + 0.45, 0.25], [R + 0.45, 0.45], [R * 0.85, 0.55]], 8, m(g + 0.25), 0, at, cz); at += 0.55; }
  for (let k = 0; k < 4; k++) { const u = b.part(0, at, cz, (k * Math.PI) / 2); b.box(2.5, 2.5, 0.14, 0, 1.25, 1.25, m(0.45, 0xc4a880), 'lrtf'); const v = b.part(0, 1.25, 1.34, 0, 0, Math.PI / 2); b.lathe([[1.05, -0.02], [1.05, 0.05], [0.92, 0.07]], 14, m(0.9, 0xc89858)); b.lathe([[0.92, 0.05], [0, 0.06]], 14, { c: hex(0xfaf0d8), glow: on ? 0.85 : undefined }); v(); b.box(0.07, 0.66, 0.03, 0.1, 1.5, 1.43, { c: IRON }, 'f'); b.box(0.46, 0.07, 0.03, -0.18, 1.25, 1.44, { c: IRON }, 'f'); u(); }
  b.box(2.45, 2.5, 2.45, 0, at + 1.25, cz, m(0.3, 0xc4a880), 'lrfk'); at += 2.5; b.lathe([[1.6, 0], [1.9, 0.2], [1.9, 0.4], [1.2, 0.6], [1.2, 1.5], [1.45, 1.7]], 8, m(0.85), 0, at, cz);
  b.lathe([[1.3, 1.7], [1.35, 2.3], [1.05, 3], [0.5, 3.5], [0.15, 3.9], [0, 4]], 10, m(0.65, 0x8aa0a8), 0, at, cz); b.lathe([[0.08, 4], [0.22, 4.3], [0.06, 4.6], [0.16, 4.8], [0, 5.6]], 6, { c: GOLD, glow: on ? 2 : undefined, gloss: 0.9 }, 0, at, cz);
  if (on) { glow.push({ p: b.point(0, y + 9, cz + 4), c: [0.6, 0.38, 0.18], size: 4 }, { p: b.point(0, at + 1, cz + 2), c: [0.5, 0.35, 0.2], size: 3 }); }
  // a low row of arched shops closes the back of the square
  b.box(half * 2, 5.4, 0.4, 0, 2.7, -0.2, { c: hex(0xc8b492) }, 'f'); b.box(half * 2, 0.3, 0.9, 0, 5.5, 0.1, { c: hex(0xd8ccb0) }, 'tfb'); b.quad([-half, 5.65, 0.6], [half, 5.65, 0.6], [half, 6.8, -2.2], [-half, 6.8, -2.2], { c: [1, 0.9, 0.82], cell: TILES });
  for (let x = -half + 2.2, i = 0; x < half - 1.5; x += 3.55, i++) horseshoe(b, x, 3, 0.04, 1.1, 2, i % 4 === 2 ? m(0.3, 0x3a5a50) : { c: [1, 0.8, 0.52], cell: ROOM[i % 3], glow: on ? 0.85 : 0.35 }, m(0.5, 0xe0d0b0));
  // palms round the square, lamps along its front, pigeons on the stones
  for (const [x, z] of [[-half + 4, 5], [-half + 12, 20], [half - 4, 6], [half - 12, 21], [-13, 3], [13, 3]]) palm(b, r, x, z, 6 + r() * 2.5, glow);
  for (const x of [-17, -8, 8, 17]) { b.lathe([[0.2, 0], [0.08, 0.5], [0.05, 3.8]], 6, { c: IRON, gloss: 0.5 }, x, KERB, set - 6); b.lathe([[0, 0], [0.22, 0.1], [0.26, 0.5], [0, 0.72]], 6, { c: WARM, glow: on ? 4 : 0.4 }, x, KERB + 3.8, set - 6); if (on) glow.push({ p: b.point(x, KERB + 4.15, set - 6), c: [1.9, 1.15, 0.5], size: 2.6 }); }
  for (let i = 0; i < 12; i++) { const a = r() * 6.3, q = 7 + r() * 6, x = Math.cos(a) * q * 1.4, z = Math.min(set - 1, Math.max(1, cz + Math.sin(a) * q * 0.7)), u = b.part(x, KERB, z, r() * 6.3), k: Look = { c: hex(i % 4 ? 0x8a8e98 : 0xe0e0e4), glow: on ? 0.3 : undefined }; b.lathe([[0, 0.03], [0.09, 0.09], [0.08, 0.16], [0, 0.19]], 5, k); b.lathe([[0.02, 0.15], [0.045, 0.23], [0, 0.27]], 4, k, 0.09, 0, 0); b.tri([-0.06, 0.12, 0.03], [-0.24, 0.16, 0], [-0.06, 0.12, -0.03], k); u(); }
};

/** The ferry house on the water: piles, a deck, a hall of iron and lit glass under a pitched metal roof, a clock in its gable, a gangway to the quay. */
const pier = (M: Bag, gap: number, glow: Glow[], shine: Shore['shine']): void => {
  const on = hr.lamp > 0, F = face(M), iron = (g: number, c = 0x2e5a58): Look => ({ c: hex(c), glow: on ? g : 0.2 }), stone = (g: number): Look => ({ c: hex(0xd8ccb0), glow: on ? g : 0.2 });
  M.box(38, 0.6, 18, 0, -0.1, 0, stone(0.18), 'lrtfkb'); for (let x = -17; x <= 17.1; x += 4.25) for (const z of [-7.5, 7.5]) M.box(0.7, 2.2, 0.7, x, -1.4, z, { c: hex(0x3a3630), glow: 0.12 }, 'lrfk');
  M.box(30, 0.5, 11, 0, 0.45, -1, stone(0.35), 'lrtf');
  for (const [z, q] of [[4.5, 1], [-6.5, -1]] as const) { const u = M.part(0, 0, z, q > 0 ? 0 : Math.PI);
    for (let i = 0; i < 9; i++) { const x = -13.2 + i * 3.3; if (i === 4) continue; horseshoe(M, x, 3.9, 0.02, 1.1, 2.4, { c: [1, 0.76, 0.46], cell: PANE[0], glow: on ? 0.85 + (i % 3) * 0.12 : 0.3 }, iron(0.8, 0xe8dcc0)); for (const o of [-0.45, 0.45]) F(x + o - 0.035, x + o + 0.035, 0.8, 4.6, 0.08, iron(0.25)); F(x - 0.95, x + 0.95, 3.8, 3.9, 0.08, iron(0.25)); }
    for (let i = 0; i < 10; i++) M.box(0.4, 5.2, 0.4, -14.85 + i * 3.3, 3.3, 0.05, iron(0.55), 'lrf'); F(-15, 15, 5.5, 6.3, 0, iron(0.4)); F(-15, 15, 0.7, 1.1, 0, iron(0.3)); F(-15, 15, 1.1, 5.5, -0.05, iron(0.22, 0x1c3a3c));
    M.box(30.6, 0.25, 0.5, 0, 6.4, 0.1, stone(0.6), 'tfb'); u(); }
  M.box(0.4, 5.6, 11, -15, 3.5, -1, iron(0.3), 'lrfk'); M.box(0.4, 5.6, 11, 15, 3.5, -1, iron(0.3), 'lrfk');
  const roof: Look = iron(0.22, 0x5a8a80); M.quad([-15.4, 6.5, 5], [15.4, 6.5, 5], [15.4, 9.2, -1], [-15.4, 9.2, -1], roof); M.quad([15.4, 6.5, -7], [-15.4, 6.5, -7], [-15.4, 9.2, -1], [15.4, 9.2, -1], roof); M.tri([15, 6.4, 4.5], [15, 6.4, -6.5], [15, 9.2, -1], iron(0.3)); M.tri([-15, 6.4, -6.5], [-15, 6.4, 4.5], [-15, 9.2, -1], iron(0.3));
  // the middle bay steps forward with a tall door and a gable carrying the clock
  M.box(5, 7, 1.6, 0, 4.2, 5, stone(0.45), 'lrf'); M.tri([-3, 7.7, 5.82], [3, 7.7, 5.82], [0, 10.4, 5.82], stone(0.55)); M.quad([-3, 7.7, 5.8], [0, 10.4, 5.8], [0, 10.4, 2], [-3, 7.7, 2], roof); M.quad([0, 10.4, 5.8], [3, 7.7, 5.8], [3, 7.7, 2], [0, 10.4, 2], roof);
  horseshoe(M, 0, 4.2, 5.84, 1.5, 2.6, { c: WARM, glow: on ? 1.25 : 0.25 }, iron(0.9, 0xf0e4c8));
  { const v = M.part(0, 8.6, 5.86, 0, 0, Math.PI / 2); M.lathe([[0.75, 0], [0.62, 0.05]], 14, iron(0.8, 0xc89858)); M.lathe([[0.62, 0.03], [0, 0.04]], 14, { c: hex(0xfaf0d8), glow: on ? 1.7 : 0.4 }); v(); M.box(0.05, 0.45, 0.02, 0.06, 8.8, 5.94, { c: IRON }, 'f'); M.box(0.32, 0.05, 0.02, -0.12, 8.6, 5.94, { c: IRON }, 'f'); }
  for (const x of [-18.5, -9, 9, 18.5]) { M.lathe([[0.12, 0], [0.06, 3]], 5, iron(0.2), x, 0.2, 8.4); M.lathe([[0, 0], [0.2, 0.15], [0.16, 0.45], [0, 0.55]], 5, { c: WARM, glow: on ? 3.5 : 0.4 }, x, 3.2, 8.4); if (on) { glow.push({ p: M.point(x, 3.6, 8.4), c: [2, 1.3, 0.6], size: 2.4 }); shine.push({ p: M.point(x, 2.4, 9.4), c: [0.9, 0.6, 0.28], k: 1.8 }); } }
  for (let x = -18.6; x <= 18.61; x += 1.55) if (Math.abs(x) > 2.6) M.box(0.06, 0.9, 0.06, x, 0.65, 8.8, iron(0.3), 'f'); for (const x of [-10.6, 10.6]) M.box(16, 0.07, 0.08, x, 1.12, 8.8, iron(0.5), 'tf');
  for (let z = 9; z < gap - 0.1; z += 4) { const L = Math.min(4, gap - z); M.box(4.4, 0.3, L, 0, -0.02, z + L / 2, stone(0.2), 'lrtb'); for (const e of [-1, 1]) { M.box(0.08, 0.08, L, e * 2.1, 1.05, z + L / 2, iron(0.6), 'lrt'); M.box(0.08, 0.9, 0.08, e * 2.1, 0.6, z + 0.3, iron(0.4), 'lrfk'); } M.box(4, 1.8, 0.5, 0, -1.1, z + L / 2, { c: hex(0x3a3630), glow: 0.12 }, 'lrfk'); }
  if (on) glow.push({ p: M.point(0, 5, 8), c: [1.1, 0.75, 0.4], size: 9 });
};

/** A white bay ferry, double-ended: hull, two lit decks, a wheelhouse at each end and a funnel. In world coordinates at x, z, heading rot. */
const ferry = (b: Bag, x: number, z: number, rot: number): void => {
  const on = hr.lamp > 0, P = (u: number, y: number, v: number): RGB => [x + Math.cos(rot) * u + Math.sin(rot) * v, y, z - Math.sin(rot) * u + Math.cos(rot) * v];
  const deck = (half: number, long: number, y0: number, y1: number, nose: number, k: Look): void => { const q: [number, number][] = [[half, -long], [half, long], [0, long + nose], [-half, long], [-half, -long], [0, -long - nose]]; b.origin(0, -40); for (let i = 0; i < 6; i++) { const [a, c] = q[(i + 1) % 6], [d, e] = q[i]; b.quad(P(a, y0, c), P(d, y0, e), P(d, y1, e), P(a, y1, c), k); } for (let i = 1; i < 5; i++) b.tri(P(q[0][0], y1, q[0][1]), P(q[i + 1][0], y1, q[i + 1][1]), P(q[i][0], y1, q[i][1]), { ...k, c: mul(k.c, 0.7) }); };
  deck(4, 12, -1.8, -0.2, 5, { c: hex(0x182430), glow: 0.3 }); deck(4.15, 12, -0.2, 0.25, 5.2, { c: hex(0xa82c20), glow: 0.35 }); deck(3.9, 11, 0.25, 2.9, 4, { c: hex(0xe8e4da), glow: on ? 0.24 : 0.45 }); deck(3.2, 9, 2.9, 5.2, 2.6, { c: hex(0xf0ece2), glow: on ? 0.3 : 0.5 });
  for (const [half, long, y] of [[3.92, 11, 1.1], [3.22, 9, 3.6]]) for (let v = -long + 0.6; v < long - 1; v += 1.7) for (const e of [-1, 1]) { const u = e * (half + 0.02); b.quad(P(u, y, v + (e > 0 ? 1.2 : 0)), P(u, y, v + (e > 0 ? 0 : 1.2)), P(u, y + 1, v + (e > 0 ? 0 : 1.2)), P(u, y + 1, v + (e > 0 ? 1.2 : 0)), { c: (v * 7) % 5 > -1 ? [1, 0.66, 0.32] : [0.08, 0.1, 0.14], glow: on ? 1.25 : 0.5 }); }
  for (const v of [-7, 7]) deck3(b, P, v, on); for (const [y, c] of [[5.2, hex(0xc03424)], [7.6, hex(0x14161a)]] as const) { const h = y > 6 ? 0.8 : 2.4; for (const [a, c1, d, e] of [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]) b.quad(P(a * 1.1, y, c1 * 1.1), P(d * 1.1, y, e * 1.1), P(d * 0.95, y + h, e * 0.95), P(a * 0.95, y + h, c1 * 0.95), { c, glow: on ? 0.6 : 0.7 }); }
};
const deck3 = (b: Bag, P: (u: number, y: number, v: number) => RGB, v: number, on: boolean): void => { const k: Look = { c: hex(0xf4f0e6), glow: on ? 0.34 : 0.5 }, g: Look = { c: [1, 0.72, 0.4], glow: on ? 0.9 : 0.3 };
  for (const [a, c, d, e] of [[-1.6, 1.4, 1.6, 1.4], [1.6, 1.4, 1.6, -1.4], [1.6, -1.4, -1.6, -1.4], [-1.6, -1.4, -1.6, 1.4]]) { b.quad(P(a, 5.2, v + c), P(d, 5.2, v + e), P(d, 6.9, v + e), P(a, 6.9, v + c), k); b.quad(P(a * 1.01, 5.9, v + c * 1.01), P(d * 1.01, 5.9, v + e * 1.01), P(d * 1.01, 6.55, v + e * 1.01), P(a * 1.01, 6.55, v + c * 1.01), g); }
  b.quad(P(-1.8, 6.95, v + 1.7), P(1.8, 6.95, v + 1.7), P(1.8, 6.95, v - 1.7), P(-1.8, 6.95, v - 1.7), k); };

/** The bay: the far shore climbing its hill with thousands of lit homes, ferries, boats, the pier, and along the quay grass and date palms. */
const bay = (lay: Layout, glow: Glow[]): Shore => {
  const on = hr.lamp > 0, bridge = new Bag(lay), mosque = new Bag(lay), shore = new Bag(lay), shine: Shore['shine'] = [], r = seeded(83);
  // the hill across the water, painted with its air already in it
  const R0 = 960, A0 = 2.85, A1 = 6.25, NA = 90, NV = 8, crest = (a: number): number => { const e = Math.min(1, (a - A0) / 0.4, (A1 - a) / 0.4); return Math.max(0.05, e) * (105 + 45 * Math.sin(a * 3.1 + 0.6) + 18 * Math.sin(a * 9.7) + 8 * Math.sin(a * 23)); }, at = (a: number, d: number, y: number): THREE.Vector3 => new THREE.Vector3(Math.sin(a) * d, y, Math.cos(a) * d);
  const pos: number[] = [], col: number[] = [], idx: number[] = [], tint = new THREE.Color(), [low, high] = hr.time === 'night' ? [[14, 16, 28], [24, 24, 44]] : hr.time === 'sunset' ? [[84, 54, 70], [140, 86, 100]] : [[112, 128, 118], [150, 172, 196]];
  for (let j = 0; j <= NV; j++) for (let i = 0; i <= NA; i++) { const a = A0 + ((A1 - A0) * i) / NA, v = j / NV, p = at(a, R0 + v * 280, crest(a) * v ** 1.15 - 2), k = 0.85 + r() * 0.3; pos.push(p.x, p.y, p.z); tint.setRGB(...([0, 1, 2].map(n => ((low[n] + (high[n] - low[n]) * v) * k) / 255) as [number, number, number]), THREE.SRGBColorSpace); col.push(tint.r, tint.g, tint.b); }
  for (let j = 0; j < NV; j++) for (let i = 0; i < NA; i++) { const a = j * (NA + 1) + i; idx.push(a, a + 1, a + NA + 2, a, a + NA + 2, a + NA + 1); }
  const g = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)).setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setIndex(idx); const far = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, fog: false }));
  if (on) for (let i = 0; i < 2300; i++) { const front = i < 260, a = front ? A0 + 0.2 + ((A1 - A0 - 0.4) * i) / 260 : A0 + 0.15 + r() * (A1 - A0 - 0.3), v = front ? 0 : r() ** 1.7 * 0.93, w = r(); glow.push({ p: at(a, R0 + v * 280 - 7, front ? 3 + r() * 4 : crest(a) * v ** 1.15 + 2), c: w < 0.74 ? [2.2, 1.25, 0.55] : w < 0.92 ? [1.9, 1.75, 1.45] : [0.8, 1.3, 2.2], size: front ? 5 + r() * 4 : (2.1 + r() * 2.2) * (1 - v * 0.4) }); if (front && i % 3 === 0) shine.push({ p: at(a, R0 - 12, 3 + r() * 9), c: w < 0.7 ? [0.75, 0.42, 0.17] : [0.35, 0.5, 0.8], k: 1.5 }); }
  bridge.origin(0, -40);
  for (let i = 0; i < 14; i++) { const x = -70 - ((i * 0.618) % 1) * 380, z = 320 - (i / 14) * 920 + r() * 40, warm: RGB = i % 3 ? [1, 0.62, 0.26] : [0.7, 0.82, 1]; bridge.box(3, 1.1, 9, x, -1.2, z, { c: hex(i % 2 ? 0x2a4a68 : 0xd8d4c8), glow: on ? 0.16 : 0.4 }, 'lrtfk'); bridge.box(2, 1, 3, x, -0.15, z, { c: warm, glow: on ? 1.2 : 0.4 }, 'lrtfk'); if (on) { glow.push({ p: new THREE.Vector3(x, 1.2, z), c: mul(warm, 2.4) as [number, number, number], size: 2.2 }); shine.push({ p: new THREE.Vector3(x, 2.6, z), c: mul(warm, 0.55), k: 1.2 }); } }
  buoy(bridge, -55, 140, false, glow); buoy(bridge, -80, -40, true, glow); buoy(bridge, -135, -260, false, glow);
  const ferries = ([[-125, 150, 0.12, 170], [-210, -180, 0.3, 200], [-330, 60, 2.9, 230]] as const).map(([x, z, rot, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(Math.sin(rot) * reach, 0, Math.cos(rot) * reach); ferry(b, x, z, rot); if (on) for (let k = -10; k <= 10; k += 5) glow.push({ p: new THREE.Vector3(x + Math.sin(rot) * k, 7.3, z + Math.cos(rot) * k), c: [1.4, 1, 0.6], size: 1.5, mv: [way.x, 0, way.z, -0.03] }); return { b, at: new THREE.Vector3(), way }; });
  // Along the quay: grass with a stone edge, palms lit from below
  const edge = -(H + lay.walk), sea = lay.sea, P = (s: number, d: number, y: number): RGB => { const p = lay.t.at(s, d); return [p.x, y, p.z]; };
  const SQ = square(lay); for (let s = 16; s < sea - 20; s += 6) { if (s + 6 > SQ[0] && s < SQ[1]) continue; const e = s + ((s / 6) % 7 < 1 ? 3 : 6); shore.origin(s, edge + 1);
    shore.quad(P(s, edge + 2.1, KERB + 0.035), P(e, edge + 2.1, KERB + 0.035), P(e, edge + 0.5, KERB + 0.035), P(s, edge + 0.5, KERB + 0.035), { c: hex((s / 6) % 2 < 1 ? 0x364a2e : 0x30432a), soft: true }); shore.quad(P(e, edge + 2.1, KERB), P(s, edge + 2.1, KERB), P(s, edge + 2.1, KERB + 0.1), P(e, edge + 2.1, KERB + 0.1), { c: hex(0xc0b498) }); }
  for (let s = 24; s < sea - 30; s += 17 + r() * 4) { shore.at(s, edge + 1.25, 0, r() * 6); palm(shore, r, 0, 0, 5.6 + r() * 2.2, glow); }
  const s = 640; mosque.at(s, edge - 28, 0, Math.PI / 2); pier(mosque, 28, glow, shine);
  return { bridge, mosque, shore, shine, far, ferries };
};

export const izmir: City = {
  house: (b, _neon, h) => (h.s < 850 ? block(b, h) : bazaar(b, h)),
  signs: c => words(c, ['BOYOZ FIRINI', 'KUMRU · TOST', 'GEVREK', 'KAHVE · ÇAY', 'BALIK LOKANTASI', 'SAKIZLI DONDURMA', 'ZEYTİN · ZEYTİNYAĞI', 'LOKUM · ŞEKER', 'BAHARATÇI', 'BAKIRCI', 'MEYHANE', 'KİTAP · SAHAF', 'ECZANE', 'KUNDURACI', 'ÇARŞI', 'TÜRK KAHVESİ'],
    ['BOYOZ', 'KUMRU', 'KAHVE', 'BALIK', 'ÇARŞI', 'GEVREK', 'MEZE', 'OTEL'], ['MİDYE', 'BOYOZ', 'GEVREK', 'DONDURMA', 'KUMRU', 'KAHVE'], 'İzmir Gevreği · Çay'),
  lot: (b, l, _n, glow, r) => clockSquare(b, l.len / 2, l.set, glow, r),
  shore: bay,
};
