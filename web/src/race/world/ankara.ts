/** Ankara: a boulevard of stone offices with colonnades and ribbon windows, then the timber-framed houses below the citadel; the citadel
 *  floodlit on its rock, a park with a sun disc on a ring of deer, and a slim lit tower on the far hill. All our own versions. */
import * as THREE from 'three';
import { BLADE, BLADE_GLOW, FIGURE, FLAG, LEAF, PANE, ROOM, SIGN, STRIPE, TILES } from './atlas';
import type { City } from './cities';
import type { Glow } from './dress';
import type { House } from './houses';
import { words } from './izmir';
import { Bag, KERB, hex, mul, seeded, type Look, type RGB, type Rnd } from './kit';
import { hr } from './hour';

/** Ankara stone, warm grey to pink. */
const ASHLAR = [0xc4aa9a, 0xb8a296, 0xd0b8a4, 0xb0a098, 0xc89c8c, 0xbcb0a0].map(hex);
const MUD = [0xe8dcc4, 0xd8b48a, 0xc89a78, 0xf0e8d8, 0xb8b49c, 0xd4a46c].map(hex);
const TIMBER = hex(0x4a2e1c), IRON = hex(0x202428), WARM: RGB = [1, 0.74, 0.44], GOLD = hex(0xd8a840), BRONZE = hex(0x9a6a3a);
const D = 10.8;

const face = (b: Bag) => (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k);
const pane = (t: number, lit = 0.4): Look => (hr.lamp > 0 && t < lit ? { c: t < lit * 0.6 ? [1, 0.77, 0.48] : [0.8, 0.9, 1], cell: PANE[0], glow: 0.4 + t } : { c: [1, 1, 1], cell: PANE[1], glow: 0.17, gloss: 0.9 });
const sides = (b: Bag, w: number, ys: number[], paint: RGB, r: Rnd): void => {
  for (let f = 1; f < ys.length; f++) { const y0 = ys[f - 1], y1 = ys[f], k: Look = { c: mul(paint, 0.8 + ((f * 5) % 3) * 0.06) }; b.quad([w, y0, 0], [w, y0, -D], [w, y1, -D], [w, y1, 0], k); b.quad([-w, y0, -D], [-w, y0, 0], [-w, y1, 0], [-w, y1, -D], k);
    if (f > 1) for (const z of [-3, -7.6]) { const a = y0 + 0.85, c = Math.min(y1 - 0.45, a + 1.7); b.quad([w + 0.03, a, z + 0.55], [w + 0.03, a, z - 0.55], [w + 0.03, c, z - 0.55], [w + 0.03, c, z + 0.55], pane(r())); b.quad([-w - 0.03, a, z - 0.55], [-w - 0.03, a, z + 0.55], [-w - 0.03, c, z + 0.55], [-w - 0.03, c, z - 0.55], pane(r())); } }
 const top = ys[ys.length - 1]; b.quad([w, ys[0], -D], [-w, ys[0], -D], [-w, top, -D], [w, top, -D], { c: mul(paint, 0.85) }); // the back shows across squares and bends
  for (let f = 2; f < ys.length; f++) for (let x = -w + 1.6; x < w - 1; x += 4.2) { const a = ys[f - 1] + 0.9, c = Math.min(ys[f] - 0.4, a + 1.5); b.quad([x + 0.55, a, -D - 0.03], [x - 0.55, a, -D - 0.03], [x - 0.55, c, -D - 0.03], [x + 0.55, c, -D - 0.03], pane(r())); }
};
/** A blind stone end wall (and back): a tone per storey, thin courses, a single column of stair windows. */
const flank = (b: Bag, w: number, ys: number[], paint: RGB): void => {
  const top = ys[ys.length - 1];
  for (let f = 1; f < ys.length; f++) { const y0 = ys[f - 1], y1 = ys[f], k: Look = { c: mul(paint, 0.86 + ((f * 5) % 3) * 0.03) }; b.quad([w, y0, 0], [w, y0, -D], [w, y1, -D], [w, y1, 0], k); b.quad([-w, y0, -D], [-w, y0, 0], [-w, y1, 0], [-w, y1, -D], k); b.quad([w, y0, -D], [-w, y0, -D], [-w, y1, -D], [w, y1, -D], k);
    if (f > 0) for (const e of [-1, 1]) for (const [z, half] of [[-1.9, 0.6], [-5, 0.45], [-8, 0.6]]) { const x = e * (w + 0.025), a = y0 + 0.4, c = a + 1.4; b.quad([x, a, z + e * half], [x, a, z - e * half], [x, c, z - e * half], [x, c, z + e * half], pane((f * 37 + Math.round(-z) * 13) % 10 / 10, 0.45)); } }
  for (let y = ys[1]; y < top - 0.3; y += 1.6) for (const e of [-1, 1]) { const x = e * (w + 0.015); b.quad([x, y, e > 0 ? 0 : -D], [x, y, e > 0 ? -D : 0], [x, y + 0.05, e > 0 ? -D : 0], [x, y + 0.05, e > 0 ? 0 : -D], { c: mul(paint, 0.55) }); }
};
const board = (b: Bag, x: number, y: number, z: number, wide: number, j: number, glow: number): void => { const F = face(b); F(x - wide / 2 - 0.08, x + wide / 2 + 0.08, y - 0.06, y + wide / 8 + 0.06, z, { c: IRON }); F(x - wide / 2, x + wide / 2, y, y + wide / 8, z + 0.02, { c: [1, 0.94, 0.84], cell: SIGN[j % 16], glow }); };

/** Boulevard block: a colonnade with bright shops set deep behind it, stone floors of ribbon or tall windows (or a 1930s round corner), a set-back storey. */
const office = (b: Bag, h: House): void => {
  const r = seeded(131 + h.i * 73); r(); const w = h.w / 2, F = face(b), g = 4.6 * h.tall, fl = 3.2 * h.tall, up = h.floors - 1, yb = KERB + g, top = yb + up * fl, on = hr.lamp > 0, paint = ASHLAR[(h.i * 5 + Math.floor(r() * 2)) % 6];
  const style = Math.floor(r() * 3), stone: Look = { c: paint }, trim: Look = { c: mul(paint, 1.2) }, frame: Look = { c: style === 1 ? hex(0x3a3228) : hex(0x55585c) };
  h.top = top; h.eave = 0.5; b.stand(h.x, h.z, h.turn, h.s, h.d);
  // the colonnade: shops 1.3 m back, columns on the building line, a lit soffit
  const n = Math.max(3, Math.round(h.w / 2.9)), U = h.w / n, rec = -1.35, ys = yb - 0.85, door = 1 + Math.floor(r() * (n - 2));
  if (on) for (const x of [-w * 0.5, w * 0.5]) b.extra.push({ p: b.point(x, ys - 0.5, -0.3), i: 4.6, c: [1, 0.72, 0.44] });
  F(-w, w, ys, yb, 0, stone); b.quad([-w, ys, rec], [w, ys, rec], [w, ys, 0], [-w, ys, 0], { c: mul(paint, 0.8), glow: on ? 0.55 : 0.3 });
  b.quad([-w, KERB + 0.02, 0], [w, KERB + 0.02, 0], [w, KERB + 0.02, rec], [-w, KERB + 0.02, rec], { c: hex(0x8a8078), gloss: 0.4 });
  for (let i = 0; i < n; i++) { const x0 = -w + i * U, x1 = x0 + U, x = (x0 + x1) / 2;
    if (i === door) { h.door = h.s - h.side * x; F(x0, x1, KERB, ys, rec, { c: mul(paint, 0.7) }); F(x - 0.85, x + 0.85, KERB, KERB + 2.9, rec + 0.02, { c: WARM, glow: on ? 0.8 : 0.25 }); for (const e of [-0.85, -0.02, 0.81]) F(x + e, x + e + 0.05, KERB, KERB + 2.9, rec + 0.04, { c: IRON }); F(x - 0.9, x + 0.9, KERB + 2.35, KERB + 2.45, rec + 0.04, { c: IRON }); }
    else { F(x0, x1, KERB + 0.4, ys - 0.6, rec, { c: [1, 0.9, 0.72], cell: ROOM[(h.i + i) % 3], glow: on ? 1.05 : 0.5 }); F(x0, x1, KERB, KERB + 0.4, rec, { c: IRON }); F(x - 0.03, x + 0.03, KERB, ys - 0.6, rec + 0.02, { c: IRON }); F(x0, x1, ys - 0.6, ys, rec, { c: IRON }); if ((h.i + i) % 3 === 0) F(x - 0.4, x + 0.4, KERB + 0.4, KERB + 2.25, rec + 0.03, { c: [1, 1, 1], cell: FIGURE[(h.i + i) % 4], glow: on ? 0.8 : 0.4 }); board(b, x, ys - 0.5, rec + 0.02, Math.min(U - 0.35, 2.8), h.i * 3 + i, on ? 1 : 0.5); }
    F(x0 - 0.04, x0 + 0.04, KERB, ys, rec + 0.03, { c: IRON }); }
  for (let i = 0; i <= n; i++) { const x = Math.max(-w + 0.3, Math.min(w - 0.3, -w + i * U)); b.lathe([[0.3, 0], [0.22, 0.4], [0.2, ys - KERB - 0.3], [0.3, ys - KERB]], 6, trim, x, KERB, -0.28); }
  for (const x of [-w, w]) b.quad([x, KERB, x < 0 ? rec : 0], [x, KERB, x < 0 ? 0 : rec], [x, ys, x < 0 ? 0 : rec], [x, ys, x < 0 ? rec : 0], stone);
  b.box(h.w, 0.3, 0.42, 0, yb, 0.18, trim, 'tfb');
  // a 1930s corner: one end steps into a round tower of balconies
  const R = Math.min(2.2, w * 0.4), corner = style === 2 ? (r() < 0.5 ? -1 : 1) : 0, x0 = corner < 0 ? -w + 2 * R : -w, x1 = corner > 0 ? w - 2 * R : w;
  if (corner) { const cx = corner * (w - R); F(cx - R, cx + R, yb, top, 0, { ...stone, c: mul(paint, 0.85) });
    for (let f = 0; f < up; f++) { const y = yb + f * fl, A = (i: number, q: number, Y: number): RGB => [cx - Math.cos((i * Math.PI) / 7) * q, Y, Math.sin((i * Math.PI) / 7) * q * 0.62];
      for (let i = 0; i < 7; i++) { const win = i % 2 === 1; b.quad(A(i, R * 0.82, y), A(i + 1, R * 0.82, y), A(i + 1, R * 0.82, y + fl), A(i, R * 0.82, y + fl), win ? pane(r()) : { ...stone }); b.quad(A(i, R, y - 0.12), A(i + 1, R, y - 0.12), A(i + 1, R, y + 0.12), A(i, R, y + 0.12), trim); b.tri([cx, y + 0.12, 0], A(i, R, y + 0.12), A(i + 1, R, y + 0.12), trim); b.tri([cx, y - 0.12, 0], A(i + 1, R, y - 0.12), A(i, R, y - 0.12), { c: mul(paint, 0.7) }); b.quad(A(i, R, y + 0.95), A(i + 1, R, y + 0.95), A(i + 1, R, y + 1.02), A(i, R, y + 1.02), { c: hex(0xb0b4b8), gloss: 0.6 }); }
      for (let i = 0; i <= 7; i++) { const [px, , pz] = A(i, R, 0); F(px - 0.025, px + 0.025, y + 0.1, y + 1, pz, { c: IRON }); } }
    b.lathe([[R, 0], [R, 0.25], [0, 0.4]], 14, trim, cx, top, -0.2); }
  const bays = Math.max(2, Math.round((x1 - x0) / (style === 1 ? 2.2 : 1.7))), V = (x1 - x0) / bays, mid = (x0 + x1) / 2;
  for (let f = 0; f < up; f++) { const y = yb + f * fl, lit = r() < 0.2 ? 0.75 : 0.3, wall: Look = { ...stone, c: mul(paint, 0.94 + r() * 0.1) }, sill = style === 1 ? 0.75 : 1.05, head = style === 1 ? fl - 0.3 : fl - 0.55;
    F(x0, x1, y, y + sill, 0, wall); F(x0, x1, y + head, y + fl, 0, wall); F(x0, x0 + 0.35, y + sill, y + head, 0, wall); F(x1 - 0.35, x1, y + sill, y + head, 0, wall);
    // the reveal: glass 0.22 m back, its sill and soffit showing
    const a = x0 + 0.35, c = x1 - 0.35, z = -0.22; b.quad([a, y + sill, z], [c, y + sill, z], [c, y + sill, 0], [a, y + sill, 0], trim); b.quad([a, y + head, 0], [c, y + head, 0], [c, y + head, z], [a, y + head, z], { c: mul(paint, 0.6) });
    for (let k = 0; k < bays; k++) { const p = Math.max(a, x0 + k * V), q = Math.min(c, x0 + (k + 1) * V), t = r(); F(p, q, y + sill, y + head, z, pane(t, lit)); F(p - 0.035, p + 0.035, y + sill, y + head, z + 0.03, frame); if (t > 0.85) F(p, q, y + head - 0.4 - r() * 0.9, y + head, z + 0.015, { c: mul(hex(0xd8d0bc), 0.7) }); }
    F(a, c, y + head - 0.5, y + head - 0.45, z + 0.04, frame);
    if (style === 1) for (let k = 0; k <= bays; k += 1) b.box(0.3, fl, 0.28, x0 + 0.17 + k * ((x1 - x0 - 0.34) / bays), y + fl / 2, 0.14, trim, 'lrf');
    else b.box(x1 - x0, 0.13, 0.24, mid, y + sill, 0.1, trim, 'tfb'); }
  // stone joints, corner piers
  for (let y = yb + 0.55; y < top - 0.3; y += fl / 3) if (((y - yb) % fl) < 0.9) F(x0, x1, y, y + 0.025, 0.008, { c: mul(paint, 0.55) });
  for (const x of [-w + 0.14, w - 0.14]) if (Math.sign(x) !== corner) b.box(0.28, top - yb, 0.12, x, (yb + top) / 2, 0.06, trim, 'lrf');
  if (!corner && r() < 0.45) { const q = Math.floor(r() * 8), x = (r() < 0.5 ? -1 : 1) * (w - 0.3), y = yb + 0.3, k: Look = { c: [1, 1, 1], cell: BLADE[q], glow: BLADE_GLOW[q] * (on ? 1 : 0.4) }; for (const e of [-0.07, 0.07]) b.quad([x + e, y, e > 0 ? 1.2 : 0.4], [x + e, y, e > 0 ? 0.4 : 1.2], [x + e, y + 2.6, e > 0 ? 0.4 : 1.2], [x + e, y + 2.6, e > 0 ? 1.2 : 0.4], k); }
  flank(b, w, [KERB, ...Array.from({ length: up + 1 }, (_, f) => yb + f * fl)], paint);
  // flat roof: a deep cornice, the set-back storey, plant on top, sometimes a flag
  b.box(h.w, 0.32, 0.55, 0, top + 0.05, 0.22, trim, 'tfb'); b.veil(-w, w, top - 0.11, 0.06, 0.65); b.quad([-w, top + 0.2, 0], [w, top + 0.2, 0], [w, top + 0.2, -D], [-w, top + 0.2, -D], { c: hex(0x4a4642) });
  b.box(h.w, 0.55, 0.2, 0, top + 0.45, -0.05, stone, 'ltfk');
  { const y = top + 0.2, W = h.w - 1.4; b.box(W, 2.8, D - 3, 0, y + 1.4, -(D - 3) / 2 - 1.8, stone, 'lrf'); b.box(W + 0.5, 0.18, D - 2.4, 0, y + 2.9, -(D - 3) / 2 - 1.7, trim, 'lrtfb'); for (let x = -W / 2 + 0.9; x < W / 2 - 0.6; x += 1.7) F(x - 0.55, x + 0.55, y + 0.5, y + 2.4, -1.78, pane(r(), 0.3)); }
  if (r() < 0.3) { const x = (r() - 0.5) * (h.w - 3); b.tube([[x, top, -0.2], [x, top + 4.4, -0.2]], 0.05, 4, { c: hex(0xc0c0c4) }); b.quad([x, top + 3.2, -0.2], [x + 1.7, top + 3.2, -0.2], [x + 1.7, top + 4.35, -0.2], [x, top + 4.35, -0.2], { c: [1, 1, 1], cell: FLAG, glow: on ? 0.8 : undefined, sway: 0.12, hang: 'u' }); }
  b.extra.length = 0;
};

/** An old house under the citadel: a rubble-stone foot with a shop, plastered timber floors jutting out on brackets, small windows, a wide tiled eave. */
const konak = (b: Bag, h: House): void => {
  const r = seeded(29 + h.i * 107); r(); const w = h.w / 2, F = face(b), g = 3.5 * h.tall, fl = 2.95 * h.tall, up = h.floors - 1, yb = KERB + g, top = yb + up * fl, on = hr.lamp > 0, paint = MUD[(h.i * 5 + Math.floor(r() * 3)) % 6], J = 0.72;
  const wood: Look = { c: mul(TIMBER, 0.9 + r() * 0.5) }, plaster: Look = { c: paint }, stone: Look = { c: hex(0x9a8c78) };
  h.top = top; h.eave = J + 0.75; b.stand(h.x, h.z, h.turn, h.s, h.d);
  const n = Math.max(2, Math.round(h.w / 3.6)), U = h.w / n, door = Math.floor(r() * n);
  F(-w, w, KERB + 2.95, yb, 0, stone);
  for (let y = KERB + 0.3; y < KERB + 2.9; y += 0.45) for (let i = 0; i <= n; i++) { const x = -w + i * U, a = Math.max(-w, x - 0.35 - r() * 0.15), c = Math.min(w, x + 0.35 + r() * 0.15); F(a, c, y, y + 0.34, 0.02, { c: mul(hex(0xb4a48c), 0.6 + r() * 0.5) }); }
  for (let i = 0; i < n; i++) { const x0 = -w + i * U, x = x0 + U / 2, ow = U / 2 - 0.25, y1 = KERB + 2.75, trade = (h.i + i) % 3, room = (h.i * 3 + i) % 4 - 2;
    if (on && i !== door) b.extra.push({ p: b.point(x, KERB + 2, 0.5), i: 3.4, c: [1, 0.64, 0.32] });
    F(x0, x - ow, KERB, KERB + 2.95, 0, stone); F(x + ow, x0 + U, KERB, KERB + 2.95, 0, stone); F(x - ow, x + ow, y1, KERB + 2.95, 0.01, wood);
    for (const [X, e] of [[x - ow, 1], [x + ow, -1]] as const) b.quad([X, KERB, e > 0 ? 0 : -0.45], [X, KERB, e > 0 ? -0.45 : 0], [X, y1, e > 0 ? -0.45 : 0], [X, y1, e > 0 ? 0 : -0.45], wood);
    if (i === door) { h.door = h.s - h.side * x; F(x - ow, x + ow, KERB, y1, -0.42, { c: mul(TIMBER, 1.3) }); for (let X = x - ow + 0.25; X < x + ow; X += 0.28) F(X, X + 0.03, KERB, y1, -0.4, { c: mul(TIMBER, 0.5) }); b.box(0.09, 0.09, 0.06, x + 0.18, KERB + 1.25, -0.38, { c: GOLD, gloss: 0.9 }, 'lrtf'); continue; }
    F(x - ow, x + ow, KERB + 0.1, y1, -0.45, { c: [0.62, 0.4, 0.22], glow: on ? 0.42 : 0.28 }); F(x - ow, x + ow, KERB, KERB + 0.1, -0.45, wood);
    if (room >= 0) { F(x - ow, x + ow, KERB + 0.1, y1 - 0.55, -0.44, { c: [1, 0.86, 0.66], cell: ROOM[(h.i + room) % 3], glow: on ? 0.9 : 0.4 }); F(x - ow * 0.2 - 0.43, x - ow * 0.2 + 0.43, KERB + 0.1, KERB + 2.05, -0.3, { c: [1, 1, 1], cell: FIGURE[(h.i + i) % 4], glow: on ? 0.75 : 0.4 }); }
    else for (const y of [1.05, 1.75]) { F(x - ow, x + ow, KERB + y - 0.05, KERB + y, -0.43, wood);
      for (let X = x - ow + 0.22; X < x + ow - 0.15; X += 0.34 + r() * 0.12) { const t = r();
        if (trade === 0) b.lathe([[0.05, 0], [0.13, 0.12], [0.04, 0.28], [0.06, 0.37]], 4, { c: t < 0.6 ? hex(0xc0703c) : GOLD, glow: on ? 0.65 : undefined, gloss: 0.9 }, X, KERB + y, -0.28); // copper and brass
        else if (trade === 1) F(X - 0.12, X + 0.12, KERB + y, KERB + y + 0.2 + t * 0.34, -0.4 + t * 0.05, { c: hex([0x2a4a5a, 0x8a2a20, 0xc8a858, 0x3a5a30, 0x5a3420][Math.floor(t * 5)]), glow: on ? 0.55 : undefined }); // old things
        else F(X - 0.14, X + 0.14, KERB + y, KERB + y + 0.3, -0.4, { c: [1, 0.85, 0.62], cell: ROOM[2], glow: on ? 0.8 : 0.35 }); } }
    F(x - 0.035, x + 0.035, KERB + 0.1, y1, -0.05, wood); F(x - ow, x + ow, y1 - 0.55, y1 - 0.48, -0.05, wood);
    if (r() < 0.4) { const cloth: Look = { c: [1, 1, 1], cell: STRIPE[(h.i + i) % 2], glow: on ? 0.34 : 0.2 }, X = ow + 0.1, y = y1 + 0.1; b.veil(x - X, x + X, y - 0.3, 0.06, 0.8); b.quad([x - X, y - 0.5, 1], [x + X, y - 0.5, 1], [x + X, y, 0.04], [x - X, y, 0.04], cloth); b.quad([x - X, y - 0.68, 1], [x + X, y - 0.68, 1], [x + X, y - 0.5, 1], [x - X, y - 0.5, 1], { ...cloth, sway: 0.05, hang: 'v' }); } }
  board(b, -w + (((door + 1) % n) + 0.5) * U, KERB + 2.92, 0.05, Math.min(U - 0.3, 2.7), h.i * 7 + 2, on ? 0.95 : 0.5);
  // beam ends and curved brackets carry the jutting floors
  for (let x = -w + 0.25; x < w; x += (h.w - 0.5) / Math.max(3, Math.round(h.w / 1.6))) { b.box(0.16, 0.18, J + 0.04, x, yb - 0.09, J / 2, wood, 'lrfb'); b.tube([[x, yb - 0.75, 0.05], [x, yb - 0.5, 0.35], [x, yb - 0.18, J - 0.12]], 0.065, 4, wood); }
  b.veil(-w, w, yb, 0.065, 1.2, 0.7); b.veil(-w, w, top, J + 0.056, 0.65); b.quad([-w, yb, 0], [w, yb, 0], [w, yb, J], [-w, yb, J], { c: mul(TIMBER, 1.2), glow: on ? 0.22 : undefined }); b.box(h.w, 0.2, 0.12, 0, yb + 0.08, J, wood, 'tfb');
  const bays = Math.max(2, Math.round(h.w / 2.3)), V = h.w / bays, oriel = r() < 0.6 ? Math.floor(r() * bays) : -1;
  for (let f = 0; f < up; f++) { const y = yb + f * fl; F(-w, w, y, y + fl, J, { ...plaster, c: mul(paint, 0.93 + r() * 0.12) });
    F(-w, w, y + fl - 0.14, y + fl, J + 0.02, wood); F(-w, w, y + 0.62, y + 0.72, J + 0.02, wood);
    for (let k = 0; k <= bays; k++) { const x = Math.max(-w + 0.08, Math.min(w - 0.08, -w + k * V)); F(x - 0.08, x + 0.08, y, y + fl, J + 0.025, wood); }
    for (let k = 0; k < bays; k++) { const x = -w + (k + 0.5) * V, Z = J + (k === oriel ? 0.34 : 0), t = r(), y0 = y + 0.95, y1 = y + fl - 0.45, hw = Math.min(0.48, V / 2 - 0.35);
      if (k === oriel) { b.box(V - 0.1, fl - 0.1, 0.34, x, y + fl / 2, J + 0.17, plaster, 'lrfb'); b.box(V, 0.12, 0.42, x, y + 0.08, J + 0.21, wood, 'lrtfb'); }
      F(x - hw - 0.1, x + hw + 0.1, y0 - 0.1, y1 + 0.12, Z + 0.035, wood); F(x - hw, x + hw, y0, y1, Z + 0.05, pane(t, 0.45)); F(x - 0.025, x + 0.025, y0, y1, Z + 0.065, wood); for (const q of [0.36, 0.68]) F(x - hw, x + hw, y0 + (y1 - y0) * q, y0 + (y1 - y0) * q + 0.04, Z + 0.065, wood);
      b.box(hw * 2 + 0.36, 0.09, 0.14, x, y0 - 0.13, Z + 0.07, wood, 'tfb');
      // braces in the panels without a window of their own width
      if (f === 0 && V / 2 - hw > 0.55 && k !== oriel) for (const e of [-1, 1]) { const a = x + e * (V / 2 - 0.12), c = x + e * (hw + 0.14); b.tube([[a, y + 0.74, J + 0.03], [c, y + fl - 0.16, J + 0.03]], 0.045, 3, wood); } } }
  // the sides: ground stone, jutting floors with their frame
  sides(b, w, [KERB, ...Array.from({ length: up + 1 }, (_, f) => yb + f * fl)], paint, r);
  for (const [x, e] of [[-w - 0.015, -1], [w + 0.015, 1]] as const) { b.quad([x, yb, e > 0 ? J : 0], [x, yb, e > 0 ? 0 : J], [x, top, e > 0 ? 0 : J], [x, top, e > 0 ? J : 0], plaster); for (let y = yb; y < top + 0.1; y += fl) b.box(0.05, 0.16, D + J, x, y, (J - D) / 2, wood, e > 0 ? 'r' : 'l'); b.box(0.05, top - yb, 0.16, x, (yb + top) / 2, J - 0.06, wood, e > 0 ? 'r' : 'l'); }
  // the eave on its rafters, then the tiles
  const E = J + 0.75, p = 1.25 + r() * 0.6, zr = -D * 0.42, t: Look = { c: [1, 0.9, 0.82], cell: TILES };
  b.quad([-w, top, J], [w, top, J], [w, top + 0.02, E], [-w, top + 0.02, E], { c: mul(TIMBER, 1.5), glow: on ? 0.2 : undefined }); b.box(h.w, 0.14, 0.09, 0, top + 0.08, E, wood, 'tfb'); for (let x = -w + 0.3; x < w; x += 0.62) b.box(0.09, 0.09, 0.72, x, top - 0.05, J + 0.36, wood, 'lrbf');
  b.quad([-w, top + 0.14, E], [w, top + 0.14, E], [w, top + p, zr], [-w, top + p, zr], t); b.quad([w, top + 0.14, -D], [-w, top + 0.14, -D], [-w, top + p, zr], [w, top + p, zr], t); b.tri([w, top, J], [w, top, -D], [w, top + p, zr], plaster); b.tri([-w, top, -D], [-w, top, J], [-w, top + p, zr], plaster);
  for (let k = r() < 0.5 ? 2 : 1, x = -w * 0.5 + r(); k > 0; k--, x += w) { b.box(0.5, 1.3, 0.45, x, top + p * 0.7 + 0.3, zr + 1.1, { c: hex(0xa86a4c) }, 'lrfk'); b.box(0.66, 0.12, 0.6, x, top + p * 0.7 + 1, zr + 1.1, { c: hex(0x7a4a34) }, 'lrtfk'); }
  if (on && r() < 0.45) b.lathe([[0, 0], [0.13, 0.08], [0.15, 0.36], [0, 0.46]], 5, { c: [1, 0.72, 0.4], glow: 3 }, -w + door * U + 0.3, KERB + 2.4, 0.22);
  b.extra.length = 0;
};

/** A prism over a plan of points, anticlockwise seen from above, the wall brighter at its floodlit foot. */
const prism = (b: Bag, q: [number, number][], y0: number, y1: number, k: Look, lit: number): void => {
  const N = 4; for (let j = 0; j < N; j++) { const a = y0 + ((y1 - y0) * j) / N, c = y0 + ((y1 - y0) * (j + 1)) / N, look: Look = { ...k, glow: lit ? lit * [1.15, 0.62, 0.32, 0.16][j] : undefined };
    for (let i = 0; i < q.length; i++) { const [x0, z0] = q[i], [x1, z1] = q[(i + 1) % q.length], v: Look = { ...look, c: mul(look.c, 0.86 + ((i * 7 + j * 3) % 5) * 0.06) }; b.quad([x0, a, z0], [x1, a, z1], [x1, c, z1], [x0, c, z0], v); } }
  for (let i = 0; i < q.length; i++) { const [x0, z0] = q[i], [x1, z1] = q[(i + 1) % q.length], len = Math.hypot(x1 - x0, z1 - z0), nx = (-(z1 - z0) / len) * 0.02, nz = ((x1 - x0) / len) * 0.02; for (let y = y0 + 1.3; y < y1 - 0.4; y += 1.45) b.quad([x0 + nx, y, z0 + nz], [x1 + nx, y, z1 + nz], [x1 + nx, y + 0.09, z1 + nz], [x0 + nx, y + 0.09, z0 + nz], { c: mul(k.c, 0.45), glow: lit ? lit * 0.2 : undefined }); }
  for (let i = 1; i < q.length - 1; i++) b.tri([q[0][0], y1, q[0][1]], [q[i][0], y1, q[i][1]], [q[i + 1][0], y1, q[i + 1][1]], { ...k, glow: lit ? lit * 0.15 : undefined });
  for (let i = 0; i < q.length; i++) { const [x0, z0] = q[i], [x1, z1] = q[(i + 1) % q.length], len = Math.hypot(x1 - x0, z1 - z0), u = b.part((x0 + x1) / 2, y1, (z0 + z1) / 2, Math.atan2(-(z1 - z0), x1 - x0)); for (let x = -len / 2 + 0.5; x < len / 2 - 0.3; x += 1.4) b.box(0.7, 0.75, 0.45, x, 0.38, -0.25, { ...k, glow: lit ? lit * 0.22 : undefined }, 'lrtfk'); u(); }
};

/** The citadel: a rock with small houses climbing its foot, a ring wall of five-cornered bastions close together, a keep, flags. */
const citadel = (b: Bag, half: number, set: number, glow: Glow[], r: Rnd): void => {
  const on = hr.lamp > 0, W = half - 3, stone = (c: number): Look => ({ c: hex(c) });
  b.box(half * 2, 0.06, set, 0, KERB, set / 2, { c: hex(0x6a5e4a) }, 't');
  // the rock: three rings of broken points, lit from below in patches
  const S = 34, rings = [[W + 2.5, 25, 0, -1], [W, 21, 5, -2], [W - 4, 17, 8.4, -3], [W - 8, 13, 10.4, -4]], pt = rings.map(([rx, rz, y, cz], j) => Array.from({ length: S }, (_, i): RGB => { const a = (i / S) * Math.PI * 2, q = 0.9 + r() * 0.2; return [Math.cos(a) * rx * q, Math.max(0, y + (j ? (r() - 0.5) * 1.8 : 0)), cz + Math.sin(a) * rz * q]; }));
  for (let j = 0; j < 3; j++) for (let i = 0; i < S; i++) { const k = (i + 1) % S, look: Look = { c: mul(hex(j % 2 ? 0x8a7458 : 0x7a6a54), 0.6 + r() * 0.7), glow: on ? (0.34 - j * 0.07) * (0.5 + r()) : undefined }; b.quad(pt[j][k], pt[j][i], pt[j + 1][i], pt[j + 1][k], look); }
  for (let i = 0; i < S; i++) b.tri([0, 10.6, -4], pt[3][(i + 1) % S], pt[3][i], { c: hex(0x5a5040) });
  // the outer wall with its pointed bastions along the front
  const lit = on ? 0.5 : 0, A = 0xb89468;
  prism(b, [[-W + 6, 7], [W - 6, 7], [W - 3, -12], [-W + 3, -12]], 6, 15, stone(0x88705a), lit * 0.3);
  for (let i = 0; i < 9; i++) { const x = -W + 7.5 + i * ((2 * W - 15) / 8), z = 8.4 - Math.abs(i - 4) * 0.35, hh = 16 + ((i * 5) % 3) * 0.6; prism(b, [[x - 1.9, z - 2.4], [x - 1.9, z + 0.6], [x, z + 2.8], [x + 1.9, z + 0.6], [x + 1.9, z - 2.4]].reverse() as [number, number][], 5, hh, stone(A), lit); if (on && i % 2 === 0) glow.push({ p: b.point(x, 6.8, z + 3.6), c: [2.4, 1.5, 0.6], size: 4 }); if (i % 3 === 1) F2(b, x, hh - 3, z + 2.86, on); }
  for (const e of [-1, 1]) prism(b, [[e * (W - 7) - 3, -2], [e * (W - 7) - 3, 3], [e * (W - 7), 5.5], [e * (W - 7) + 3, 3], [e * (W - 7) + 3, -2]].reverse() as [number, number][], 5.5, 18.5, stone(0xa88858), lit * 0.85);
  // the keep on top
  prism(b, [[-9, -11], [-9, -3], [-4, 0], [4, 0], [9, -3], [9, -11]].reverse() as [number, number][], 10, 22.5, stone(0xc8a878), lit);
  prism(b, [[-3.6, -10], [-3.6, -4], [0, -1.5], [3.6, -4], [3.6, -10]].reverse() as [number, number][], 22.5, 27, stone(0xc8a878), lit * 0.8);
  const flag = (x: number, y: number, z: number): void => { b.tube([[x, y, z], [x, y + 5.5, z]], 0.09, 4, { c: hex(0xc8c8cc), glow: on ? 0.6 : undefined }); b.quad([x, y + 3.4, z], [x + 3.1, y + 3.4, z], [x + 3.1, y + 5.4, z], [x, y + 5.4, z], { c: [1, 1, 1], cell: FLAG, glow: on ? 1 : undefined, sway: 0.25, hang: 'u' }); };
  flag(0, 27, -5); flag(-W + 7, 18.5, 1); flag(W - 7, 18.5, 1);
  if (on) glow.push({ p: b.point(0, 18, 6), c: [0.6, 0.38, 0.16], size: 10 }, { p: b.point(0, 30, -4), c: [1.4, 0.9, 0.5], size: 5 });
  // houses climbing the foot of the rock
  for (const [y, z, count, shift] of [[0, set - 6, 11, 0], [2.4, set - 11, 9, 1.6]] as const) for (let i = 0; i < count; i++) { const x = -half + 4 + shift + (i * (half * 2 - 8 - shift * 2)) / (count - 1), ww = 3.6 + r() * 1.6, hh = 3 + r() * 1.5, zz = z + r() * 1.6, paint = MUD[Math.floor(r() * 6)], u = b.part(x, y, zz, (r() - 0.5) * 0.3);
    if (y) b.box(ww + 1, y, 4.4, 0, -y / 2, -0.4, { c: hex(0x7a6c58) }, 'lrf');
    b.box(ww, hh, 3.4, 0, hh / 2, -1.7, { c: paint }, 'lrf'); for (let f = 1; f + 1 < hh; f += 1.9) for (const e of [-1, 1]) b.quad([e * ww * 0.25 - 0.36, f, 0.02], [e * ww * 0.25 + 0.36, f, 0.02], [e * ww * 0.25 + 0.36, f + 1, 0.02], [e * ww * 0.25 - 0.36, f + 1, 0.02], pane(r(), 0.5)); for (const [y, t] of [[hh * 0.55, 0.14], [hh - 0.14, 0.14]]) b.box(ww + 0.06, t, 0.1, 0, y, 0.02, { c: TIMBER }, 'f'); for (const x of [-ww / 2 + 0.07, 0, ww / 2 - 0.07]) b.box(0.13, hh, 0.04, x, hh / 2, 0.02, { c: TIMBER }, 'f'); for (const e of [-1, 1]) b.quad([e * ww / 2 - 0.06, hh * 0.56, 0.05], [e * ww / 2 + 0.06, hh * 0.56, 0.05], [e * 0.1 + 0.06, hh - 0.14, 0.05], [e * 0.1 - 0.06, hh - 0.14, 0.05], { c: TIMBER });
    const t: Look = { c: [1, 0.85, 0.76], cell: TILES }, a = ww / 2 + 0.3, top = hh + 1.1; b.quad([-a, hh, 0.4], [a, hh, 0.4], [ww * 0.25, top, -1.7], [-ww * 0.25, top, -1.7], t); b.tri([a, hh, 0.4], [a, hh, -3.8], [ww * 0.25, top, -1.7], t); b.tri([-a, hh, -3.8], [-a, hh, 0.4], [-ww * 0.25, top, -1.7], t); u(); }
  for (let i = 0; i < 12; i++) { const x = -half + 2 + r() * (half * 2 - 4); b.lathe([[0.15, 0], [0.8, 1.2], [0.6, 3], [0, 4.4]], 6, { c: hex(0x243a22) }, x, r() * 1.5, set - 9 - r() * 3); }
};
/** A lit slit window high in a bastion. */
const F2 = (b: Bag, x: number, y: number, z: number, on: boolean): void => b.quad([x - 0.18, y, z], [x + 0.18, y, z], [x + 0.18, y + 1.1, z], [x - 0.18, y + 1.1, z], { c: [1, 0.6, 0.25], glow: on ? 1.6 : 0.1 });

/** A tall narrow poplar. */
const poplar = (b: Bag, r: Rnd, x: number, z: number, high: number): void => {
  const on = hr.lamp > 0; b.lathe([[0.2, 0], [0.13, 2]], 5, { c: hex(0x8a8270) }, x, KERB, z);
  b.lathe([[0.3, 1.4], [0.85, 3], [1, high * 0.45], [0.72, high * 0.72], [0.3, high * 0.92], [0, high]], 7, j => ({ c: hex(j % 2 ? 0x35541f : 0x2c481c), glow: on ? 0.42 - j * 0.06 : undefined }), x, KERB, z);
  for (let i = 0; i < 18; i++) { const y = 2 + r() * (high - 3), a = r() * 6.3, q = 1.05 * (1 - (y / high) ** 2) + 0.15, c = Math.cos(a) * q, s = Math.sin(a) * q; b.quad([x + c - 0.5, KERB + y - 0.7, z + s], [x + c + 0.5, KERB + y - 0.7, z + s], [x + c + 0.5, KERB + y + 0.7, z + s * 0.6], [x + c - 0.5, KERB + y + 0.7, z + s * 0.6], { c: [0.9, 1, 0.75], cell: LEAF[i % 2], leaf: true, sway: 0.06 }); }
};
/** A small standing deer of bronze with its antlers, facing +x. */
const deer = (b: Bag, k: Look): void => {
  for (const [x, z] of [[-0.45, -0.18], [-0.35, 0.18], [0.35, -0.18], [0.45, 0.18]]) b.tube([[x, 0, z], [x * 0.92, 0.75, z * 0.8]], [0.05, 0.08], 4, k);
  b.tube([[-0.55, 0.9, 0], [-0.2, 0.88, 0], [0.4, 0.95, 0]], [0.16, 0.25, 0.22], 6, k); b.tube([[0.35, 0.95, 0], [0.62, 1.5, 0]], [0.16, 0.08], 5, k); b.tube([[0.58, 1.52, 0], [0.92, 1.42, 0]], [0.11, 0.04], 5, k); b.tube([[-0.55, 0.98, 0], [-0.68, 1.12, 0]], 0.04, 3, k);
  for (const e of [-1, 1]) { b.tube([[0.6, 1.58, e * 0.07], [0.45, 1.95, e * 0.28], [0.52, 2.35, e * 0.34]], 0.035, 3, k); b.tube([[0.45, 1.95, e * 0.28], [0.75, 2.15, e * 0.42]], 0.028, 3, k); b.tube([[0.49, 2.15, e * 0.31], [0.25, 2.35, e * 0.45]], 0.025, 3, k); }
};
/** A park corner: lawn and paths, a pool with lit jets, the sun disc above its ring of deer, poplars behind. */
const park = (b: Bag, half: number, set: number, glow: Glow[], r: Rnd): void => {
  const on = hr.lamp > 0, stone = (g: number, c = 0xd0c0a8): Look => ({ c: hex(c), glow: on ? g : undefined }), bronze: Look = { c: BRONZE, glow: on ? 0.95 : undefined, gloss: 0.8 }, gilt: Look = { c: GOLD, glow: on ? 1.15 : undefined, gloss: 0.9 };
  for (let i = 0; i < 10; i++) for (let j = 0; j < 5; j++) { const x = -half + (i * half) / 5, z = (j * set) / 5, path = i === 4 || i === 5 || j === 3; b.quad([x, KERB, z + set / 5], [x + half / 5, KERB, z + set / 5], [x + half / 5, KERB, z], [x, KERB, z], { c: mul(hex(path ? 0x9a9284 : 0x3a5a28), (i + j) % 2 ? 1 : 0.86), soft: true }); }
  // the sculpture: a drum, deer walking round it, the disc standing on top with its lattice and rays
  const cz = 9; b.lathe([[4.2, 0], [4.2, 0.5], [3.9, 0.55], [3.9, 1.1], [3.6, 1.2], [0, 1.2]], 20, stone(0.42), 0, KERB, cz);
  for (let i = 0; i < 9; i++) { const a = (i / 9) * Math.PI * 2, u = b.part(Math.sin(a) * 3, KERB + 1.2, cz + Math.cos(a) * 3, a); deer(b, bronze); u(); }
  b.lathe([[1.3, 0], [0.9, 0.3], [0.55, 3], [0.8, 3.2]], 10, stone(0.62), 0, KERB + 1.2, cz);
  const cy = KERB + 8.2, R = 3.4, A = (i: number, q: number, z = 0): RGB => { const a = (i / 32) * Math.PI * 2; return [Math.cos(a) * q, cy + Math.sin(a) * q, cz + z]; };
  for (const [q, t] of [[R, 0.22], [R * 0.72, 0.1], [R * 0.34, 0.1]]) b.tube(Array.from({ length: 33 }, (_, i) => A(i, q)), t, 5, gilt);
  for (let i = 0; i < 32; i += 2) { b.tube([A(i, R * 0.34), A(i, R)], 0.055, 3, gilt); b.tube([A(i, R * 0.72), A(i + 2, R * 0.34)], 0.04, 3, gilt); b.tube([A(i, R), A(i, R + 0.5)], 0.05, 3, gilt); b.tube(Array.from({ length: 7 }, (_, k) => [A(i, R + 0.68)[0] + Math.cos((k / 6) * 6.283) * 0.17, A(i, R + 0.68)[1] + Math.sin((k / 6) * 6.283) * 0.17, cz] as RGB), 0.05, 3, gilt); }
  for (const e of [-1, 1]) b.tube([[e * 0.5, KERB + 4.3, cz], [e * 1.9, KERB + 4.9, cz], [e * 2.7, cy - 2.4, cz], [e * 3.6, cy - 1, cz]], [0.2, 0.17, 0.12, 0.05], 5, gilt); // the two curving horns that hold it
  if (on) { glow.push({ p: b.point(0, cy, cz + 0.6), c: [1.1, 0.75, 0.32], size: 9 }); for (const e of [-1, 1]) glow.push({ p: b.point(e * 3.4, KERB + 1.6, cz + 3.6), c: [2.2, 1.5, 0.7], size: 2.4 }); }
  // the pool in front, its rim and lit jets
  const pz = set - 5.5; b.box(20, 0.45, 0.4, 0, KERB + 0.22, pz + 2.4, stone(0.35), 'lrtfk'); b.box(20, 0.45, 0.4, 0, KERB + 0.22, pz - 2.4, stone(0.35), 'lrtfk'); for (const x of [-9.8, 9.8]) b.box(0.4, 0.45, 4.4, x, KERB + 0.22, pz, stone(0.35), 'lrtfk');
  b.quad([-9.6, KERB + 0.3, pz + 2.2], [9.6, KERB + 0.3, pz + 2.2], [9.6, KERB + 0.3, pz - 2.2], [-9.6, KERB + 0.3, pz - 2.2], { c: hex(0x2a6a80), glow: on ? 0.55 : undefined, gloss: 1 });
  for (let i = 0; i < 9; i++) { const x = -8 + i * 2, hh = 1.6 + 1.2 * Math.sin((i / 8) * Math.PI); for (const e of [-1, 1]) b.tube([[x, KERB + 0.3, pz], [x + e * 0.18, KERB + hh, pz], [x + e * 0.42, KERB + hh * 0.55, pz]], [0.06, 0.045, 0.015], 3, { c: [0.7, 0.88, 1], glow: on ? 1.35 : 0.8 }); if (on && i % 2 === 0) glow.push({ p: b.point(x, KERB + 0.5, pz), c: [0.6, 1.2, 2], size: 1.8 }); }
  for (let i = 0; i < 9; i++) poplar(b, r, -half + 2.5 + i * ((half * 2 - 5) / 8), 1.5 + (i % 2) * 1.6, 11 + r() * 4);
  for (const x of [-half + 3, half - 3]) poplar(b, r, x, set - 7, 9 + r() * 2);
  for (const x of [-15, -6.5, 6.5, 15]) { b.lathe([[0.18, 0], [0.07, 0.5], [0.05, 3.4]], 6, { c: IRON, gloss: 0.5 }, x, KERB, set - 1.6); b.lathe([[0, 0], [0.22, 0.1], [0.24, 0.46], [0, 0.66]], 6, { c: WARM, glow: on ? 4 : 0.4 }, x, KERB + 3.4, set - 1.6); if (on) glow.push({ p: b.point(x, KERB + 3.75, set - 1.6), c: [1.9, 1.15, 0.5], size: 2.4 }); }
  for (const x of [-12, 12]) { b.box(2.2, 0.08, 0.6, x, KERB + 0.5, set - 2.4, { c: hex(0x8a6038) }, 'lrtfk'); b.box(2.2, 0.5, 0.08, x, KERB + 0.85, set - 2.75, { c: hex(0x8a6038) }, 'lrtfk'); for (const e of [-0.9, 0.9]) b.box(0.08, 0.5, 0.5, x + e, KERB + 0.25, set - 2.4, { c: IRON }, 'lrf'); }
};

/** The far hills with their house lights, and on the nearest a slim observation tower with a lit disc and a mast. */
const skyline = (b: Bag, glow: Glow[]): void => {
  const on = hr.lamp > 0, r = seeded(97), hill = hr.time === 'night' ? [0x14141e, 0x1a1a28] : hr.time === 'sunset' ? [0x5a3c48, 0x6a4a58] : [0x8a8a70, 0x9a9880]; b.origin(0, 0);
  for (const [x, z, R, high, lamps] of [[-40, -820, 260, 55, 420], [-640, -120, 250, 46, 260], [900, 40, 300, 50, 300], [260, 920, 280, 40, 220]] as const) {
    b.lathe([[R, -2], [R * 0.78, high * 0.42], [R * 0.5, high * 0.75], [R * 0.22, high * 0.95], [0, high]], 28, j => ({ c: hex(hill[j % 2]), glow: 1 }), x, 0, z);
    if (on) for (let i = 0; i < lamps; i++) { const a = r() * 6.283, v = r() ** 0.8, q = R * (1 - v * 0.85), y = high * Math.min(1, v * 1.25) + 3, w = r(); glow.push({ p: new THREE.Vector3(x + Math.cos(a) * q, y, z + Math.sin(a) * q), c: w < 0.75 ? [2.1, 1.2, 0.5] : w < 0.92 ? [1.8, 1.65, 1.35] : [0.8, 1.2, 2.1], size: 2 + r() * 2.2 }); } }
  // A slab of offices past the end of the first straight: twelve floors in a tight grid of windows
  { const X = 26, Z = -545, W = 17, T = 48, f = (x0: number, x1: number, y0: number, y1: number, k: Look, o: number): void => b.quad([x0, y0, Z + o], [x1, y0, Z + o], [x1, y1, Z + o], [x0, y1, Z + o], k), k = (c: number, g: number): Look => ({ c: hex(c), glow: on ? g : 0.9 });
    b.box(W * 2, T, 14, X, T / 2, Z - 7, k(hr.time === 'night' ? 0x565660 : 0xc4bcae, 0.5), 'lrtf');
    for (let i = 0; i < 12; i++) { const y = 4 + i * 3.6; f(X - W + 1, X + W - 1, y, y + 2.1, k(0x1c2634, 0.6), 0.05);
      for (let j = 0; j < 4; j++) if (on && r() < 0.45) { const x0 = X - W + 1 + j * 8 + r() * 3; f(x0, x0 + 2 + r() * 4, y + 0.2, y + 1.9, k(0xffd9a0, 1.2), 0.1); } }
    for (let x = X - W + 4; x < X + W - 2; x += 4) f(x, x + 0.5, 4, T - 1, k(hr.time === 'night' ? 0x565660 : 0xc4bcae, 0.5), 0.15); }
  const x = -40, z = -820, y = 52, white: Look = { c: hex(0xe0e4ec), glow: on ? 1.7 : 0.9 };
  b.lathe([[7, 0], [4, 14], [3, 50], [3.4, 68]], 12, white, x, y, z);
  b.lathe([[3.4, 66], [13, 74], [15, 77]], 20, { c: hex(0x9aa8c0), glow: on ? 1.4 : 0.8 }, x, y, z); b.lathe([[15, 77], [14.6, 82]], 20, { c: [1, 0.8, 0.5], glow: on ? 3.4 : 0.6 }, x, y, z); b.lathe([[15.4, 82], [11, 85], [5, 87], [2.2, 92]], 20, { c: hex(0x7a8aa8), glow: on ? 1.2 : 0.8 }, x, y, z);
  b.tube([[x, y + 92, z], [x, y + 124, z]], [1.4, 0.35], 5, { c: hex(0xe05030), glow: on ? 2.6 : 0.8 });
  if (on) { glow.push({ p: new THREE.Vector3(x, y + 125, z), c: [3, 0.25, 0.12], size: 8, fx: [2.2, 0] }, { p: new THREE.Vector3(x, y + 80, z + 16), c: [1.6, 1.1, 0.6], size: 14 }, { p: new THREE.Vector3(x, y + 20, z + 6), c: [0.8, 0.9, 1.2], size: 10 }); }
};

export const ankara: City = {
  house: (b, _neon, h) => (h.s < 1000 ? office(b, h) : konak(b, h)),
  signs: c => words(c, ['SİMİT FIRINI', 'KİTAP · SAHAF', 'ÇAY OCAĞI', 'BAKIRCI', 'DÖNER', 'ANTİKA', 'BANKA', 'TİFTİK · DOKUMA', 'ECZANE', 'SAATÇİ', 'PASTANE', 'LOKANTA', 'KIRTASİYE', 'TERZİ · KUMAŞ', 'KURUYEMİŞ', 'KAHVE'],
    ['SİMİT', 'ÇAY', 'KİTAP', 'DÖNER', 'BANKA', 'BAKIR', 'ANTİKA', 'OTEL'], ['SİMİT', 'KESTANE', 'MISIR', 'AYRAN', 'LEBLEBİ', 'ÇAY'], 'Sıcak Simit · Çay'),
  lot: (b, l, n, glow, r) => (n === 0 ? citadel : park)(b, l.len / 2, l.set, glow, r),
  far: skyline,
};
