/** Kyoto: low town houses of dark timber with glowing lattice screens, bamboo skirting, slatted upper windows, grey tiled eaves, split curtains and
 *  paper lanterns, a garden wall now and then; a five-storey pagoda in its gravel court, a stair of red gates between stone foxes, wooded hills all
 *  round. Sign words are ordinary words for trades. */
import { BARK, BOARD, LEAF, MENU, ROOM, TILES } from './atlas';
import type { City } from './cities';
import { plates } from './detail';
import type { House } from './houses';
import { KERB, hex, mul, seeded, type Bag, type Cell, type Look, type RGB, type Rnd } from './kit';
import { hr } from './hour';

const FONT = '"Hiragino Mincho ProN","Yu Mincho","MS Mincho","Noto Serif JP",serif';
const cell = (x: number, y: number, w: number, h: number): Cell => [(x + 2) / 2048, 1 - (y + h - 2) / 1024, (x + w - 2) / 2048, 1 - (y + 2) / 1024];
const BOARDS = Array.from({ length: 16 }, (_, i) => cell((i % 2) * 512, (i >> 1) * 64, 512, 64)), HANG = Array.from({ length: 6 }, (_, i) => cell(1024 + i * 64, 0, 64, 192));
const LANTERN = [cell(1408, 0, 64, 192), cell(1472, 0, 64, 192)];

const SHOPS = ['お茶', '和菓子', '陶器', '抹茶処', '京扇子', '甘味処', '漬物', '湯豆腐', '和紙', '香', '染物', '蕎麦', '茶道具', '履物', '酒蔵', '宿'];
/** Small wooden boards with brushed ink, two lanterns. No neon here. */
const signs = (c: CanvasRenderingContext2D): void => {
  plates(c, 'jp');
  c.save(); c.textAlign = 'center'; c.textBaseline = 'middle'; const r = seeded(78);
  const wood = (x: number, y: number, w: number, h: number, i: number, upright = false): void => { c.fillStyle = ['#c8a26a', '#8a5a30', '#3a2414', '#d8bc88'][i % 4]; c.fillRect(x, y, w, h); for (let k = 0; k < 30; k++) { c.fillStyle = r() < 0.5 ? '#00000022' : '#fff2'; if (upright) c.fillRect(x + r() * w, y, 1 + r() * 2, h); else c.fillRect(x, y + r() * h, w, 1 + r() * 2); } c.strokeStyle = '#1c1008'; c.lineWidth = 6; c.strokeRect(x + 3, y + 3, w - 6, h - 6); c.fillStyle = i % 4 === 2 ? '#f0e0bc' : '#140c06'; };
  SHOPS.forEach((t, i) => { const x = (i % 2) * 512, y = (i >> 1) * 64; wood(x, y, 512, 64, i); c.font = `800 44px ${FONT}`; c.fillText([...t].join(' '), x + 256, y + 34, 420); });
  ['御茶', '京菓子', '清水焼', '団子', '旅籠', '扇'].forEach((t, i) => { const x = 1024 + i * 64, n = [...t], h = Math.min(54, 168 / n.length); wood(x, 0, 64, 192, i + 3, true); c.font = `800 ${h * 0.86}px ${FONT}`; n.forEach((l, k) => c.fillText(l, x + 32, 97 + (k - (n.length - 1) / 2) * h)); });
  for (const [x, a, b, ink, t] of [[1408, '#9a8458', '#fff0c8', '#1a0e08', '茶屋'], [1472, '#5a0a06', '#f04a28', '#14100e', '甘味']] as const) { const g = c.createLinearGradient(x, 0, x + 64, 0); g.addColorStop(0, a); g.addColorStop(0.5, b); g.addColorStop(1, a); c.fillStyle = g; c.fillRect(x, 0, 64, 192); c.fillStyle = '#00000028'; for (let y = 18; y < 176; y += 10) c.fillRect(x, y, 64, 2); c.fillStyle = '#100c0a'; c.fillRect(x, 0, 64, 16); c.fillRect(x, 176, 64, 16); c.fillStyle = ink; c.font = `800 42px ${FONT}`; [...t].forEach((l, k) => c.fillText(l, x + 32, 68 + k * 56)); }
  c.fillStyle = '#e8dcc0'; c.fillRect(1408, 256, 128, 64); c.fillStyle = '#1a0e08'; c.font = `800 15px ${FONT}`; c.fillText('お品書き', 1472, 270); c.font = `600 12px ${FONT}`; c.fillText('抹茶と和菓子', 1472, 291, 112); c.fillText('みたらし団子', 1472, 308, 112);
  blossom(c, 1152, 512, seeded(79));
  c.restore();
};
/** A spray of cherry blossom over the second leaf frame (1152, 512): dark twigs under clusters of pale five-petalled flowers. */
const blossom = (c: CanvasRenderingContext2D, x: number, y: number, r: Rnd): void => {
  c.clearRect(x, y, 256, 256); c.strokeStyle = '#4a3028'; for (let i = 0; i < 7; i++) { const a = (i / 7) * 6.283 + r(); c.lineWidth = 2.5; c.beginPath(); c.moveTo(x + 128, y + 150); c.quadraticCurveTo(x + 128 + Math.cos(a) * 30, y + 128 + Math.sin(a) * 30, x + 128 + Math.cos(a) * 84, y + 128 + Math.sin(a) * 78); c.stroke(); }
  for (let i = 0; i < 300; i++) { const a = r() * 6.283, d = Math.sqrt(r()) * 104, px = x + 128 + Math.cos(a) * d, py = y + 128 + Math.sin(a) * d * 0.92, s = 5 + r() * 4, v = 0.62 + (i / 300) * 0.3 + r() * 0.08;
    c.fillStyle = `rgb(${255 * v},${(178 + r() * 40) * v},${(212 + r() * 30) * v})`; for (let k = 0; k < 5; k++) { const q = (k / 5) * 6.283 + i; c.beginPath(); c.arc(px + Math.cos(q) * s * 0.55, py + Math.sin(q) * s * 0.55, s * 0.5, 0, 6.3); c.fill(); }
    c.fillStyle = `rgb(${190 * v},${90 * v},${110 * v})`; c.beginPath(); c.arc(px, py, s * 0.2, 0, 6.3); c.fill(); }
};

const TIMBER = [0x5a3a26, 0x3e2a1e, 0x6a4430, 0x34261c, 0x503826].map(hex), PLASTER = [0xd8cdb4, 0xc8b48a, 0xb89878, 0xe2dccc, 0x9a8a70].map(hex), INK = hex(0x150f0b), BAMBOO = hex(0xb89a58), WEATHERED = hex(0x7c7058), STONE = hex(0x8a867c);
const NOREN = [0x1c2a50, 0x7a1c18, 0x2a4434, 0xd8ccae, 0x6a4a28].map(hex);
/** The town's tiles are grey: the atlas's red ones with the red taken out. */
const TILE: Look = { c: [0.14, 0.55, 1.1], cell: TILES, gloss: 0.15 }, RIDGE: Look = { c: hex(0x2c3034), gloss: 0.25 };
type UV = readonly [number, number, number, number];
const front = (b: Bag) => (x0: number, x1: number, y0: number, y1: number, z: number, k: Look, uv?: UV): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k, uv);
/** Lit paper behind a lattice. Under a sun the colour is what shows, so it is a deep amber there and only the lit ones burn. */
const pane = (lit: boolean, c: RGB, glow: number): Look => (hr.sun ? { c: mul(c, lit ? 0.3 : 0.07), glow: lit ? 0.6 : undefined } : { c, glow: lit ? glow : 0.07 });
const lantern = (b: Bag, x: number, y: number, z: number, i: number, k = 1): void => b.lathe([[0.09, -0.62 * k], [0.17 * k, -0.52 * k], [0.2 * k, -0.32 * k], [0.17 * k, -0.1 * k], [0.09, 0]], 6, { c: [1, 1, 1], cell: LANTERN[i], glow: hr.lamp > 0 ? 1.4 : 0.45 }, x, y, z);

/** A tiled eave across the front: its slope from (z0, y1) out to (z1, y0), a dark board underneath, the round tile ends along the edge. */
const eave = (b: Bag, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, wood: Look, ends = true): void => {
  if (z1 > z0 && z0 > -0.5) b.veil(x0, x1, y0 - 0.08, z0 + 0.07, 0.6);
  const tiles = Math.max(1, Math.round((x1 - x0) / 2.6)), U = (x1 - x0) / tiles; for (let i = 0; i < tiles; i++) { const a = x0 + i * U, c = a + U; b.quad([a, y0 + 0.1, z1], [c, y0 + 0.1, z1], [c, y1 + 0.1, z0], [a, y1 + 0.1, z0], TILE, [0, 0, 1, 0.6]); }
  b.quad([x0, y1 - 0.03, z0], [x1, y1 - 0.03, z0], [x1, y0 - 0.03, z1], [x0, y0 - 0.03, z1], { ...wood, c: mul(wood.c, 0.7) });
  front(b)(x0, x1, y0 - 0.06, y0 + 0.1, z1, RIDGE);
  if (ends) for (let x = x0 + 0.18; x < x1; x += 0.42) front(b)(x - 0.07, x + 0.07, y0 - 0.02, y0 + 0.13, z1 + 0.015, { c: hex(0x5a6066), gloss: 0.3 });
};

/** A garden wall with a roofed gate, a pine or a maple looking over it, the house standing back. */
const garden = (b: Bag, h: House, r: Rnd, wood: Look): void => {
  const w = h.w / 2, on = hr.lamp > 0, F = front(b), plaster: Look = { c: PLASTER[(h.i + 1) % 5] }, gx = (r() - 0.5) * Math.max(0, h.w - 3.6), top = KERB + 2.15;
  h.top = top + 0.2; h.eave = 0.35;
  for (const [a, c] of [[-w, gx - 0.9], [gx + 0.9, w]]) { if (c - a < 0.05) continue; F(a, c, KERB, KERB + 0.5, 0.04, { c: mul(STONE, 0.8) }); F(a, c, KERB + 0.5, top, 0, { c: mul(plaster.c, 0.96) }); for (const y of [1.05, 1.3, 1.55]) F(a, c, KERB + y, KERB + y + 0.03, 0.012, { c: mul(plaster.c, 0.6) }); eave(b, a, c, top, top + 0.22, -0.1, 0.35, wood); b.box(c - a, 0.14, 0.2, (a + c) / 2, top + 0.4, -0.16, RIDGE, 'tfb'); }
  // The gate: two posts, a little roof, plank doors
  for (const x of [gx - 0.9, gx + 0.9]) b.box(0.18, 2.6, 0.18, x, KERB + 1.3, 0.02, wood, 'lrfk');
  F(gx - 0.82, gx + 0.82, KERB, KERB + 2.1, -0.08, { c: mul(wood.c, 1.5), cell: BOARD }); F(gx - 0.02, gx + 0.02, KERB, KERB + 2.1, -0.07, { c: INK }); b.box(1.8, 0.14, 0.14, gx, KERB + 2.2, 0.02, wood, 'tfb'); eave(b, gx - 1.3, gx + 1.3, KERB + 2.55, KERB + 2.95, -0.1, 0.65, wood); eave(b, gx - 1.3, gx + 1.3, KERB + 2.55, KERB + 2.95, -0.1, -0.75, wood, false);
  lantern(b, gx + 1.15, KERB + 2.1, 0.28, 0); if (on) b.extra.push({ p: b.point(gx, KERB + 2, 0.9), i: 4, c: [1, 0.66, 0.34] });
  // The house behind, a lit paper window, and the roof over it
  for (let i = 0; i < 3; i++) F(-w + (i * h.w) / 3, -w + ((i + 1) * h.w) / 3, KERB, KERB + 4.2, -5.2, { c: mul(wood.c, 1.2), cell: BOARD }, [0, 0, 1, 1]); if (on) F(-w * 0.5, w * 0.2, KERB + 2.5, KERB + 3.6, -5.18, { c: [1, 0.72, 0.4], glow: 0.55 }); eave(b, -w, w, KERB + 4.1, KERB + 5.4, -8, -4.4, wood, false);
  for (const e of [-1, 1]) b.quad([e * w, KERB, e > 0 ? 0 : -5.2], [e * w, KERB, e > 0 ? -5.2 : 0], [e * w, top, e > 0 ? -5.2 : 0], [e * w, top, e > 0 ? 0 : -5.2], plaster);
  // The tree
  const tx = gx > 0 ? -w * 0.5 : w * 0.5, maple = r() < 0.45, bark: Look = { c: [1, 1, 1], cell: BARK }, crown: Look = { c: maple ? [1.9, 0.36, 0.16] : [0.5, 0.85, 0.55], cell: LEAF[0], leaf: true, sway: 0.04, glow: on ? (maple ? 0.34 : 0.2) : undefined };
  b.tube([[tx, KERB, -2], [tx + 0.3, 1.9, -1.8], [tx - 0.2, 3.2, -1.4], [tx + 0.1, 4, -1.3]], [0.2, 0.15, 0.1, 0.05], 5, bark);
  for (const [dx, y, z, s] of maple ? [[0, 3.9, -1.3, 1.7], [-0.8, 3.3, -1.8, 1.3], [0.9, 3.5, -0.9, 1.3]] : [[0.2, 4.2, -1.3, 1.2], [-0.9, 3.2, -1.2, 1.1], [0.9, 2.7, -1.9, 1]]) { b.quad([tx + dx - s, y - s * 0.6, z], [tx + dx + s, y - s * 0.6, z], [tx + dx + s, y + s * 0.6, z], [tx + dx - s, y + s * 0.6, z], crown); b.quad([tx + dx - s, y, z + s * 0.8], [tx + dx + s, y, z + s * 0.8], [tx + dx + s, y + 0.2, z - s * 0.8], [tx + dx - s, y + 0.2, z - s * 0.8], crown); b.quad([tx + dx, y - s * 0.55, z + s], [tx + dx, y - s * 0.55, z - s], [tx + dx, y + s * 0.55, z - s], [tx + dx, y + s * 0.55, z + s], crown); }
};

/** A machiya. b: the house; n: its boards and lanterns, kept whole at every distance. */
const house = (b: Bag, n: Bag, h: House): void => {
  const r = seeded(67 + h.i * 101); r(); r();
  const w = h.w / 2 - 0.01, D = 10.8, on = hr.lamp > 0, F = front(b), tone = TIMBER[(h.i * 2 + Math.floor(r() * 3)) % 5], wood: Look = { c: tone, cell: BOARD }, plank: Look = { c: mul(tone, 1.45), cell: BOARD }, plaster: Look = { c: PLASTER[Math.floor(r() * 5)] };
  /** Timber laid board by board at its true size; one stretched cell reads as streaks. */
  const boards = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look = wood): void => { const m = Math.max(1, Math.round((x1 - x0) / 2.4)), U = (x1 - x0) / m; for (let i = 0; i < m; i++) F(x0 + i * U, x0 + (i + 1) * U, y0, y1, z, k, [0, 0, 1, Math.min(1, (y1 - y0) / 2.6)]); };
  for (const q of [b, n]) q.stand(h.x, h.z, h.turn, h.s, h.d);
  if (h.i % 10 === 7) { garden(b, h, r, wood); b.extra.length = 0; return; }
  const g = KERB + 2.75 + r() * 0.2, storeys = h.floors > 2 ? 2 : 1, fl = 2.15 + r() * 0.45, top = g + 0.45 + storeys * fl - (storeys > 1 ? 0.2 : 0), kind = Math.floor(r() * 3), door = r() < 0.5 ? -1 : 1;
  h.top = top; h.eave = 0.72;
  // Street floor: a sill of stone, posts, a doorway under its curtain, and a lattice or an open shop beside it
  const dw = 1.5, dx = door * (w - 0.3 - dw / 2), a = door > 0 ? -w + 0.18 : dx + dw / 2 + 0.16, c = door > 0 ? dx - dw / 2 - 0.16 : w - 0.18, y1 = g - 0.3, glow = 0.25 + r() * 0.25, lamp = on && r() < 0.85;
  F(-w, w, KERB, KERB + 0.14, 0.03, { c: mul(STONE, 0.9) }); boards(-w, w, y1, g + 0.45, -0.02);
  for (const x of [-w + 0.08, dx - dw / 2 - 0.08, dx + dw / 2 + 0.08, w - 0.08]) b.box(0.16, g - KERB, 0.16, x, (g + KERB) / 2, 0.02, wood, 'lrf');
  b.quad([dx - dw / 2, KERB, -0.35], [dx + dw / 2, KERB, -0.35], [dx + dw / 2, y1, -0.35], [dx - dw / 2, y1, -0.35], pane(lamp, [1, 0.62, 0.32], 0.34)); // the paper door
  for (const q of [-0.5, -0.17, 0.17, 0.5]) F(dx + q * dw * 0.96 - 0.025, dx + q * dw * 0.96 + 0.025, KERB, y1, -0.33, { c: INK }); for (const y of [0.55, 1.35]) F(dx - dw / 2, dx + dw / 2, KERB + y, KERB + y + 0.05, -0.32, { c: INK });
  for (const e of [-1, 1]) { const x = dx + (e * dw) / 2; b.quad([x, KERB, e > 0 ? 0 : -0.35], [x, KERB, e > 0 ? -0.35 : 0], [x, y1, e > 0 ? -0.35 : 0], [x, y1, e > 0 ? 0 : -0.35], wood); }
  if (kind !== 2 || r() < 0.5) { const cloth: Look = { c: NOREN[(h.i + Math.floor(r() * 3)) % 5], glow: on ? 0.38 : 0.3, sway: 0.05, hang: 'v' }, len = 0.55 + r() * 0.35; for (let q = 0; q < 3; q++) { const x = dx - dw / 2 + (q * dw) / 3; F(x + 0.015, x + dw / 3 - 0.015, y1 - len, y1 - 0.02, 0.06, cloth); } F(dx - 0.14, dx + 0.14, y1 - 0.45, y1 - 0.17, 0.068, { c: hex(0xe8e0cc), glow: on ? 0.5 : 0.4, sway: 0.035 }); }
  if (c - a > 0.8) {
    if (kind === 2) { // an open shop: a warm room, shelves with wares, a bench of goods
      const Z = -0.9; F(a, c, KERB, y1, Z, { c: [1, 0.68, 0.4], cell: ROOM[2], glow: lamp ? 0.6 : 0.2 }); b.quad([a, KERB, 0], [a, KERB, Z], [a, y1, Z], [a, y1, 0], plank); b.quad([c, KERB, Z], [c, KERB, 0], [c, y1, 0], [c, y1, Z], plank); b.quad([a, y1, Z], [c, y1, Z], [c, y1, 0], [a, y1, 0], wood);
      for (const y of [1.15, 1.65]) { b.box(c - a, 0.05, 0.3, (a + c) / 2, KERB + y, Z + 0.16, wood, 'tf'); for (let x = a + 0.25; x < c - 0.2; x += 0.42) b.box(0.18, 0.14 + r() * 0.18, 0.18, x, KERB + y + 0.14, Z + 0.16, { c: hex([0x3a5a7a, 0xd8cfb8, 0x7a3a24, 0x4a6a48][Math.floor(r() * 4)]), glow: lamp ? 0.6 : 0.3 }, 'lrtf'); }
      b.box(c - a, 0.45, 0.5, (a + c) / 2, KERB + 0.3, 0.02, plank, 'lrtf'); F(a + 0.1, Math.max(a + 0.5, c - 0.1), KERB + 0.55, KERB + 0.57, 0.2, { c: hex(0x9a2018), glow: on ? 0.4 : 0.3 });
    } else { // koshi: slim dark slats in front of lit paper
      F(a, c, KERB + 0.55, y1, -0.1, pane(lamp, kind ? [1, 0.54, 0.22] : [1, 0.64, 0.33], glow)); boards(a, c, KERB, KERB + 0.55, -0.02);
      const step = kind ? 0.17 : 0.24, sw = kind ? 0.055 : 0.07; for (let x = a + step / 2; x < c; x += step) F(x - sw / 2, x + sw / 2, KERB + 0.55, y1, 0.02, { c: mul(tone, 0.75) });
      for (const y of [KERB + 0.55, KERB + 1.55, y1 - 0.06]) F(a, c, y, y + 0.07, 0.035, { c: mul(tone, 0.85) });
      // inuyarai: split bamboo curving down to the lane
      const P = [[0.05, 0.82], [0.28, 0.62], [0.44, 0.3], [0.5, 0.02]]; for (let i = 0; i < 3; i++) b.quad([a, KERB + P[i + 1][1], P[i + 1][0]], [c, KERB + P[i + 1][1], P[i + 1][0]], [c, KERB + P[i][1], P[i][0]], [a, KERB + P[i][1], P[i][0]], { c: mul(WEATHERED, 0.6 + i * 0.1), cell: BOARD }, [0, 0, 1, 0.2]);
      for (let x = a + 0.1; x < c; x += 0.34) for (let i = 0; i < 3; i++) b.quad([x - 0.035, KERB + P[i + 1][1] + 0.02, P[i + 1][0] + 0.012], [x + 0.035, KERB + P[i + 1][1] + 0.02, P[i + 1][0] + 0.012], [x + 0.035, KERB + P[i][1] + 0.02, P[i][0] + 0.012], [x - 0.035, KERB + P[i][1] + 0.02, P[i][0] + 0.012], { c: mul(WEATHERED, 1.25) }); }
    if (lamp) b.extra.push({ p: b.point((a + c) / 2, KERB + 1.5, 0.8), i: 2.2, c: [1, 0.62, 0.3] });
  }
  // The lower eave, and what sits on it: a small board now and then
  eave(b, -w, w, g + 0.08, g + 0.5, 0, 0.95, wood);
  // Upper floors
  for (let f = 0; f < storeys; f++) { const y = g + 0.45 + f * (fl - 0.2), yt = f === storeys - 1 ? top : y + fl - 0.2, style = (h.i + f + Math.floor(r() * 3)) % 3, m = w - 0.55, wy = y + 0.45, wt = Math.min(yt - 0.35, wy + (style === 0 ? 0.95 : 1.3)), lit = on && r() < 0.45, paper = pane(lit, [1, 0.6, 0.28], 0.3 + r() * 0.25);
    if (style === 0) { // mushiko: a plastered wall with slatted windows of the same plaster
      F(-w, w, y, yt, -0.01, plaster); const k = h.w > 7.5 ? 2 : 1, U = (2 * m) / k; for (let i = 0; i < k; i++) { const p = -m + i * U + 0.2, q = p + U - 0.4; F(p, q, wy, wt, 0.01, lit ? paper : { c: INK }); for (const [x, e] of [[p, 1], [q, -1]]) for (const [yy, d] of [[wy, 1], [wt, -1]]) b.tri([x, yy, 0.02], e * d > 0 ? [x + e * 0.22, yy, 0.02] : [x, yy + d * 0.22, 0.02], e * d > 0 ? [x, yy + d * 0.22, 0.02] : [x + e * 0.22, yy, 0.02], plaster); for (let x = p + 0.22; x < q - 0.1; x += 0.24) F(x - 0.045, x + 0.045, wy, wt, 0.035, plaster); } }
    else { if (style === 1) boards(-w, w, y, yt, -0.01); else F(-w, w, y, yt, -0.01, plaster); F(-m, m, wy, wt, 0.01, paper); const step = style === 1 ? 0.19 : 0.27; for (let x = -m; x <= m + 0.01; x += step) F(x - 0.035, x + 0.035, wy, wt, 0.035, { c: mul(tone, 0.8) }); F(-m, m, wt - 0.02, wt + 0.08, 0.04, wood); F(-m, m, wy - 0.08, wy + 0.02, 0.04, wood);
      if (style === 2) { b.box(2 * m, 0.06, 0.06, 0, wy + 0.42, 0.2, wood, 'tfbk'); for (let x = -m; x <= m + 0.01; x += 0.45) F(x - 0.02, x + 0.02, wy, wy + 0.42, 0.2, wood); }
      else if (r() < 0.55) { const s0 = -m + r() * m * 0.4, s1 = s0 + m * (0.7 + r() * 0.6); for (let yy = wt - 0.08; yy > wt - 0.75; yy -= 0.11) F(s0, Math.min(m, s1), yy, yy + 0.08, 0.09, { c: mul(BAMBOO, 0.9), glow: lit ? 0.3 : undefined }); } }
    if (f < storeys - 1) eave(b, -w, w, yt - 0.02, yt + 0.22, 0, 0.55, wood, false); }
  // Sides, the main roof with its ridge; some houses carry a fire wall with its own tile cap at each end
  const zr = -4.2, rise = 1.25 + r() * 0.5, limed = r() < 0.5, side: Look = limed ? { c: mul(plaster.c, 0.8) } : { ...wood, c: mul(tone, 1.3) };
  for (const e of [-1, 1]) { for (let i = 0; i < 4; i++) { const z0 = -(i * D) / 4, z1 = z0 - D / 4, [p, q] = e > 0 ? [z0, z1] : [z1, z0]; for (const [y0, y1] of [[KERB, g], [g, top]]) b.quad([e * w, y0, p], [e * w, y0, q], [e * w, y1, q], [e * w, y1, p], limed ? { c: mul(side.c, 0.93 + ((i + h.i) % 3) * 0.05) } : side, [0, 0, 1, 1]); } b.tri([e * w, top, e > 0 ? 0 : -D * 0.8], [e * w, top, e > 0 ? -D * 0.8 : 0], [e * w, top + rise, zr], plaster); for (const [y0, y1] of [[KERB + 0.1, KERB + 0.95], [g + 0.3, g + 0.46], [top - 0.2, top - 0.04]]) b.quad([e * (w + 0.02), y0, e > 0 ? 0 : -D], [e * (w + 0.02), y0, e > 0 ? -D : 0], [e * (w + 0.02), y1, e > 0 ? -D : 0], [e * (w + 0.02), y1, e > 0 ? 0 : -D], wood, [0, 0, 1, 0.3]);
    for (const z of [-0.15, -4.3, -8.4]) b.box(0.08, top - KERB, 0.16, e * (w + 0.02), (top + KERB) / 2, z, wood, e > 0 ? 'rfk' : 'lfk');
    for (const z of [-2.6, -6.5]) b.quad([e * (w + 0.03), g + 1, z + e * 0.4], [e * (w + 0.03), g + 1, z - e * 0.4], [e * (w + 0.03), g + 1.7, z - e * 0.4], [e * (w + 0.03), g + 1.7, z + e * 0.4], { c: [1, 0.72, 0.4], glow: on && r() < 0.35 ? 0.5 : 0.07 }); }
  eave(b, -w, w, top - 0.12, top + rise, zr, 0.75, wood); eave(b, -w, w, top - 0.1, top + rise, zr, -D * 0.82, wood, false); b.box(2 * w, 0.22, 0.34, 0, top + rise + 0.16, zr, RIDGE, 'lrtfk');
  if (r() < 0.3) for (const e of [-1, 1]) { const x = e * (w - 0.14); b.box(0.24, 0.8, 1.5, x, g + 0.75, 0.3, plaster, 'lrfb'); b.box(0.44, 0.1, 1.7, x, g + 1.2, 0.3, RIDGE, 'lrtfb'); }
  // A lantern by the door, a standing board or a hanging one
  const which = r() < 0.6 ? 0 : 1; lantern(n, dx - door * (dw / 2 + 0.22), g - 0.05, 0.42, which); if (on) b.extra.push({ p: b.point(dx - door * (dw / 2 + 0.22), g - 0.4, 0.8), i: 2.5, c: which ? [1, 0.36, 0.18] : [1, 0.72, 0.4] });
  if (r() < 0.55) { const bw = Math.min(2.4, h.w - 2.4), x = -door * (w * 0.3), j = (h.i * 7 + Math.floor(r() * 3)) % 16; b.box(bw + 0.12, bw / 6 + 0.1, 0.08, x, g + 0.72, 0.46, wood, 'lrtb'); front(n)(x - bw / 2, x + bw / 2, g + 0.72 - bw / 12, g + 0.72 + bw / 8 - bw / 24, 0.51, { c: [1, 0.94, 0.8], cell: BOARDS[j], glow: on ? 0.62 : 0.4 }); }
  else if (r() < 0.6) { const x = door * (w - 0.1), i = (h.i * 5) % 6, q: Look = { c: [1, 0.94, 0.8], cell: HANG[i], glow: on ? 0.55 : 0.4 }, y = g - 1.45; n.quad([x + 0.04, y, 0.7], [x + 0.04, y, 0.28], [x + 0.04, y + 1.26, 0.28], [x + 0.04, y + 1.26, 0.7], q); n.quad([x - 0.04, y, 0.28], [x - 0.04, y, 0.7], [x - 0.04, y + 1.26, 0.7], [x - 0.04, y + 1.26, 0.28], q); b.box(0.06, 0.06, 0.72, x, y + 1.34, 0.36, wood, 'lrtf'); }
  if (kind === 2 && r() < 0.6) { const x = -door * (w - 0.55); b.box(0.66, 0.4, 0.06, x, KERB + 0.55, 0.62, wood, 'lrtfk'); front(n)(x - 0.3, x + 0.3, KERB + 0.4, KERB + 0.7, 0.655, { c: [1, 0.95, 0.85], cell: MENU, glow: on ? 0.55 : 0.4 }); }
  b.extra.length = 0;
};

/** A stone lantern, its paper window lit. */
const toro = (b: Bag, x: number, y: number, z: number, glow: Parameters<City['lot']>[3], k = 1): void => {
  const s: Look = { c: STONE, glow: hr.lamp > 0 ? 0.2 : undefined }, u = b.part(x, y, z); b.lathe([[0.34 * k, 0], [0.3 * k, 0.16 * k], [0.13 * k, 0.26 * k], [0.11 * k, 0.9 * k], [0.3 * k, 1.02 * k], [0.28 * k, 1.1 * k]], 6, s);
  b.lathe([[0.2 * k, 1.1 * k], [0.2 * k, 1.42 * k]], 6, { c: [1, 0.7, 0.36], glow: hr.lamp > 0 ? 2.2 : 0.3 }); b.lathe([[0.48 * k, 1.42 * k], [0.2 * k, 1.66 * k], [0.07 * k, 1.72 * k], [0.1 * k, 1.84 * k], [0, 1.92 * k]], 6, s); if (hr.lamp > 0) glow.push({ p: b.point(0, 1.28 * k, 0.3), c: [1.3, 0.75, 0.32], size: 1.4 * k }); u();
};
const gravel = (b: Bag, half: number, z0: number, z1: number): void => { const n = 14, m = 16, r = seeded(Math.round(half * 7)); for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const x = -half + (i * 2 * half) / n, X = x + (2 * half) / n, z = z0 - (j * (z0 - z1)) / m, Z = z - (z0 - z1) / m; b.quad([x, KERB, z], [X, KERB, z], [X, KERB, Z], [x, KERB, Z], { c: mul(hex(0xd4cec0), 0.9 + r() * 0.18), soft: true }); } };
/** A dark cedar: a straight trunk, a tall ragged cone. */
const cedar = (b: Bag, x: number, z: number, ht: number, y = KERB, kind = Math.abs(Math.round(x * 3 + z * 7)) % 3): void => {
  // 0: a tall narrow cryptomeria, 1: broad layered boughs to the ground, 2: a bare bole under a high crown
  const [from, tiers, reach, droop] = [[0.2, 12, 0.21, 0.55], [0.12, 9, 0.3, 0.35], [0.38, 8, 0.25, 0.3]][kind], R = ht * reach, q = seeded(Math.abs(Math.round(x * 31 + z * 57)) + 5), u = b.part(x, y, z, q() * 6);
  b.lathe([[ht * 0.028 + 0.1, 0], [ht * 0.02 + 0.04, ht * 0.35], [0.05, ht * 0.95]], 6, { c: [0.45, 0.36, 0.32], cell: BARK });
  const leaf = (k: number): Look => ({ c: mul(kind === 2 ? [0.34, 0.6, 0.5] : [0.24, 0.52, 0.58], k), cell: LEAF[0], soft: true, leaf: true, sway: 0.035 });
  for (let i = 0; i < tiers; i++) { const f = i / tiers, yy = ht * (from + (0.93 - from) * f), len = R * (1 - f * 0.75) * (0.85 + q() * 0.3), n = i > tiers - 3 ? 3 : 5;
    for (let j = 0; j < n; j++) { const a = (j / n) * Math.PI * 2 + i * 1.3 + q() * 0.5, c = Math.cos(a), s = Math.sin(a), W = len * 0.85, Y = yy + q() * ht * 0.025, E = Y - len * droop, M = Y + len * 0.12 - len * droop * 0.45, k = leaf(0.7 + q() * 0.6 + f * 0.3);
      // two halves that fold down at the tip, so a bough hangs instead of sticking out flat
      const P = (t: number, side: number, h: number): RGB => [c * len * t - s * side, h, s * len * t + c * side];
      b.quad(P(-0.1, W * 0.5, Y), P(-0.1, -W * 0.5, Y), P(0.62, -W, M), P(0.62, W, M), k, [0, 0, 1, 0.6]); b.quad(P(0.62, W, M), P(0.62, -W, M), P(1.18, -W * 0.6, E - len * 0.12), P(1.18, W * 0.6, E - len * 0.12), k, [0, 0.6, 1, 1]); } }
  for (const a of [0, Math.PI / 2]) { const c = Math.cos(a) * R * 0.32, s = Math.sin(a) * R * 0.32; b.quad([-c, ht * 0.82, -s], [c, ht * 0.82, s], [c * 0.3, ht * 1.04, s * 0.3], [-c * 0.3, ht * 1.04, -s * 0.3], leaf(1)); }
  u();
};
/** A clump of bamboo: three leaning culms under feathery heads. */
const bamboo = (b: Bag, x: number, z: number, r: Rnd): void => {
  for (let i = 0; i < 3; i++) { const X = x + (r() - 0.5) * 1.1, Z = z + (r() - 0.5) * 0.9, ht = 5.5 + r() * 3, lean = (r() - 0.5) * 1.2; b.tube([[X, KERB, Z], [X + lean, KERB + ht, Z]], [0.075, 0.035], 3, { c: hex(i ? 0x6a8a3a : 0x8a9a48) });
    for (let k = 0; k < 3; k++) { const f = 0.45 + k * 0.25, y = KERB + ht * f, cx = X + lean * f, s = 0.75 + r() * 0.5, t = (r() - 0.5) * 1.4; b.quad([cx - s, y - s * 0.7, Z - t * s * 0.5], [cx + s, y - s * 0.7, Z + t * s * 0.5], [cx + s, y + s * 0.8, Z + t * s * 0.5], [cx - s, y + s * 0.8, Z - t * s * 0.5], { c: mul([0.45, 0.8, 0.42], 0.6 + r() * 0.7), cell: LEAF[0], soft: true, leaf: true, sway: 0.07 }); } }
};
/** A plastered garden wall under its tiled cap, along x. */
const court = (b: Bag, x0: number, x1: number, z: number): void => {
  const m = Math.max(1, Math.round((x1 - x0) / 4)), U = (x1 - x0) / m;
  for (let i = 0; i < m; i++) { const a = x0 + i * U, c = a + U; front(b)(a, c, KERB, KERB + 0.45, z + 0.03, { c: mul(STONE, i % 2 ? 0.7 : 0.82) }); front(b)(a, c, KERB + 0.45, KERB + 2, z, { c: mul(PLASTER[0], i % 2 ? 0.93 : 0.86) }); b.box(0.16, 1.6, 0.14, a, KERB + 1.2, z + 0.03, { c: TIMBER[1] }, 'lrf'); }
  eave(b, x0, x1, KERB + 2, KERB + 2.3, z - 0.15, z + 0.42, { c: TIMBER[1] }); b.box(x1 - x0, 0.16, 0.24, (x0 + x1) / 2, KERB + 2.42, z - 0.2, RIDGE, 'tfb');
};
/** Closes a court: walls round the back and sides, bamboo and cedars thick behind them, the roof of a temple hall beyond. */
const enclose = (b: Bag, half: number, back: number, set: number): void => {
  const r = seeded(Math.round(half * 13)), wide = half + 14;
  court(b, -wide, wide, back);
  for (const e of [-1, 1]) { const u = b.part(e * (half - 0.4), 0, (back + set - 1) / 2, (-e * Math.PI) / 2); court(b, -(set - 1 - back) / 2, (set - 1 - back) / 2, 0); u();
    for (let z = back; z < set - 12; z += 1.5) { bamboo(b, e * (half + 0.9 + r() * 1.4), z, r); if (r() < 0.3) cedar(b, e * (half + 3.5 + r() * 3), z, 8 + r() * 5); } }
  for (let x = -wide; x <= wide; x += 1.35) { bamboo(b, x, back - 1.2 - r() * 2.4, r); if (r() < 0.22) cedar(b, x, back - 5 - r() * 3, 9 + r() * 6); }
  // a dark mass behind the stems, so nothing shows through
  const F = front(b); F(-wide, wide, KERB, KERB + 3.6, back - 4, { c: hex(0x0e1a10) });
  const u = b.part(half * 0.22, 0, back - 15), on = hr.lamp > 0, wood: Look = { c: hex(0x4a2a1a), glow: on && !hr.sun ? 0.28 : undefined }, H = front(b);
  H(-10, 10, KERB, KERB + 6.4, 0, wood); for (let x = -9; x <= 9; x += 3) { if (on && Math.abs(x) < 7) H(x + 0.5, x + 2.5, KERB + 2.6, KERB + 5.6, 0.04, pane(true, [1, 0.6, 0.28], 0.42)); b.box(0.3, 6.4, 0.3, x, KERB + 3.2, 0.1, wood, 'lrf'); }
  eave(b, -12.5, 12.5, 6.4, 8.2, -1, 2.4, wood); H(-9, 9, 6.4, 8.7, -1, wood); eave(b, -10.5, 10.5, 8.6, 13, -5, 0, wood); eave(b, -10.5, 10.5, 8.6, 13, -5, -10, wood, false);
  for (const e of [-1, 1]) { const x = e * 10.5; b.tri([x, 8.6, e > 0 ? 0 : -10], [x, 8.6, e > 0 ? -10 : 0], [x, 13, -5], { c: mul(PLASTER[1], 0.8) }); b.box(0.35, 1.1, 0.5, x, 13.6, -5, RIDGE, 'lrtfk'); }
  b.box(21, 0.5, 0.6, 0, 13.25, -5, RIDGE, 'lrtfk'); u();
};

/** One tiled roof of the pagoda: four concave slopes whose corners lift, rafter ends underneath, a dark ridge down every hip. */
const roof = (b: Bag, y: number, out: number, inner: number, rise: number): void => {
  const N = 6, M = 3, on = hr.lamp > 0, P = (u: number, t: number, dy = 0): RGB => { const q = out + (inner - out) * t; return [u * q, y + rise * t ** 1.6 + 0.75 * Math.abs(u) ** 3 * (1 - t) ** 2 + dy, q]; };
  const tile: Look = { ...TILE, c: [0.18, 0.7, 1.4], glow: on ? 0.3 : undefined }, red: Look = { c: hex(0x8a2c18), glow: on ? 0.5 : undefined };
  for (let k = 0; k < 4; k++) { const undo = b.part(0, 0, 0, (k * Math.PI) / 2);
    for (let i = 0; i < N; i++) { const a = (i / N) * 2 - 1, c = ((i + 1) / N) * 2 - 1; for (let j = 0; j < M; j++) b.quad(P(a, j / M), P(c, j / M), P(c, (j + 1) / M), P(a, (j + 1) / M), tile, [0, j / M, 0.5, (j + 1) / M]);
      b.quad(P(a, 0, -0.26), P(c, 0, -0.26), P(c, 0), P(a, 0), RIDGE); b.quad(P(a, 0.85, -0.45), P(c, 0.85, -0.45), P(c, 0, -0.26), P(a, 0, -0.26), { c: hex(0x6a2a18), glow: on ? 0.55 : undefined }); }
    for (let q = -out + 0.7; q < out - 0.4; q += 0.75) { const u = q / out; b.box(0.16, 0.18, 0.5, q, P(u, 0, -0.36)[1], out - 0.3, red, 'lrfb'); }
    b.tube([P(1, 0, 0.1), P(1, 0.33, 0.12), P(1, 0.66, 0.12), P(1, 1, 0.12)], 0.14, 4, RIDGE); undo(); }
};

/** Five storeys, each a little smaller than the one below, under wide curved roofs, floodlit from the gravel. */
const pagoda = (b: Bag, glow: Parameters<City['lot']>[3]): void => {
  const on = hr.lamp > 0, stone: Look = { c: STONE, glow: on ? 0.3 : undefined };
  b.box(13, 0.5, 13, 0, KERB + 0.25, 0, stone, 'lrtfk'); b.box(11.4, 0.45, 11.4, 0, KERB + 0.72, 0, stone, 'lrtfk'); for (let i = 0; i < 4; i++) b.box(3, 0.24, 0.45, 0, KERB + 0.12 + i * 0.22, 8 - i * 0.45, stone, 'lrtf');
  let y = KERB + 0.94;
  for (let i = 0; i < 5; i++) { const s = 3.9 - i * 0.42, ht = i ? 2.7 : 4, lit = 0.95 - i * 0.08, red: Look = { c: hex(0x9a3018), glow: on ? lit * 0.62 : undefined }, white: Look = { c: hex(0xd8ccb0), glow: on ? lit * 0.5 : undefined };
    for (let k = 0; k < 4; k++) { const undo = b.part(0, y, 0, (k * Math.PI) / 2), F = front(b); F(-s, s, 0, ht, s, white); for (const x of [-s, -s / 3, s / 3]) b.box(0.3, ht, 0.3, x, ht / 2, s, red, 'lrf'); for (const q of [0.15, ht * 0.62, ht - 0.12]) b.box(2 * s, 0.2, 0.16, 0, q, s + 0.1, red, 'tfb');
      F(-s / 3 + 0.2, s / 3 - 0.2, 0.25, ht * 0.62, s + 0.03, { c: [1, 0.66, 0.3], glow: on && !i ? 0.9 : on ? 0.4 : 0.1 }); for (const x of [-0.4, 0, 0.4]) F(x - 0.035, x + 0.035, 0.25, ht * 0.62, s + 0.06, red);
      for (const e of [-1, 1]) for (let x = 0.55; x < s - 0.3; x += 0.28) F(e * x - 0.06, e * x + 0.06, ht * 0.18, ht * 0.56, s + 0.04, { c: hex(0x2a3a2c), glow: on ? 0.3 : undefined });
      // Brackets in two steps carry the deep eave
      for (const x of [-s, -s / 3, s / 3, s]) { b.box(0.55, 0.22, 0.6, x, ht + 0.1, s + 0.25, red, 'lrfb'); b.box(0.9, 0.2, 0.5, x, ht + 0.34, s + 0.62, red, 'lrtfb'); }
      b.box(2 * s + 1.5, 0.22, 0.22, 0, ht + 0.52, s + 0.78, red, 'tfbk');
      if (i) { b.box(2 * s + 1.4, 0.14, 0.8, 0, -0.07, s + 0.35, red, 'tfb'); b.box(2 * s + 1.4, 0.08, 0.08, 0, 0.72, s + 0.7, red, 'tfbk'); for (let x = -s - 0.65; x <= s + 0.66; x += (2 * s + 1.3) / 6) F(x - 0.05, x + 0.05, 0, 0.72, s + 0.7, red); }
      undo(); }
    roof(b, y + ht + 0.75, s + 2.5 - i * 0.05, i === 4 ? 0.35 : s - 0.42, i === 4 ? 2.6 : 1.25);
    y += ht + 1.85; }
  // The finial: a bronze mast ringed nine times, a jewel on top
  const gold: Look = { c: hex(0xc89a48), glow: on ? 1.1 : undefined, gloss: 0.8 }; y += 0.9; b.box(1.1, 0.6, 1.1, 0, y + 0.1, 0, gold, 'lrtfk'); b.lathe([[0.5, 0.4], [0.62, 0.7], [0.14, 0.9], [0.11, 6.6]], 8, gold, 0, y, 0); for (let i = 0; i < 9; i++) b.lathe([[0.12, 0], [0.52 - i * 0.025, 0.09], [0.12, 0.18]], 8, gold, 0, y + 1.3 + i * 0.45, 0); b.lathe([[0, 0], [0.24, 0.25], [0.08, 0.5], [0, 0.9]], 8, gold, 0, y + 6.4, 0);
  if (on) for (const x of [-7.4, 7.4]) for (const z of [-5, 6.4]) { b.box(0.5, 0.3, 0.4, x, KERB + 0.15, z, { c: hex(0x14120f) }, 'lrtfk'); glow.push({ p: b.point(x, KERB + 0.45, z), c: [2, 1.3, 0.6], size: 2.4 }); }
};

/** A vermilion gate: two round leaning posts on black feet, a tie beam and a top beam whose ends turn up. The lanterns below light it: bright at the foot,
 *  deep red above. */
const torii = (b: Bag, y: number, z: number, lit: number): void => {
  const on = hr.lamp > 0 && !hr.sun, red = (k: number): Look => ({ c: hex(0xb4200a), glow: on ? k * lit : undefined, gloss: 0.5 }), black: Look = { c: hex(0x16120f), glow: on ? 0.18 : undefined, gloss: 0.4 };
  for (const e of [-1, 1]) { b.lathe([[0.2, 0.45], [0.19, 1.2], [0.18, 2.3], [0.16, 3.3]], 10, j => red([0.85, 0.55, 0.3, 0.16][j]), e * 1.7, y, z); b.lathe([[0.27, 0], [0.26, 0.4], [0.21, 0.47]], 10, black, e * 1.7, y, z); }
  b.box(4.1, 0.22, 0.18, 0, y + 2.65, z, red(0.26), 'lrtfkb'); b.box(0.22, 0.42, 0.14, 0, y + 2.97, z, red(0.2), 'fk');
  const top = (dy: number): RGB[] => [[-2.45, y + 3.55 + dy, z], [-1.5, y + 3.36 + dy, z], [0, y + 3.32 + dy, z], [1.5, y + 3.36 + dy, z], [2.45, y + 3.55 + dy, z]]; b.tube(top(0), 0.17, 8, red(0.18)); b.tube(top(0.22), 0.14, 6, black);
};
/** A rounded mass, rx wide, ry high, its middle at (x, y, z). */
const ball = (b: Bag, x: number, y: number, z: number, rx: number, ry: number, k: Look): void => b.lathe([[0, -ry], [rx * 0.7, -ry * 0.72], [rx, 0], [rx * 0.7, ry * 0.72], [0, ry]], 10, k, x, y, z);
/** A stone fox sitting upright on its plinth: haunches, chest, slim forelegs on paws, a long muzzle, tall ears, the brush curled up behind, a red bib. */
const fox = (b: Bag, x: number, z: number, e: number): void => {
  const s: Look = { c: hex(0xbcb8ac) }, red: Look = { c: hex(0xc0281a), glow: hr.lamp > 0 && !hr.sun ? 0.4 : undefined }, eye: Look = { c: hex(0x2a140c) }, u = b.part(x, KERB, z, -e * 0.5);
  b.box(1.1, 0.16, 1.1, 0, 0.08, 0, { c: STONE }, 'lrtf'); b.box(0.82, 0.74, 0.82, 0, 0.53, 0, { c: mul(STONE, 0.8) }, 'lrfk'); b.box(1, 0.14, 1, 0, 0.97, 0, { c: STONE }, 'lrtfbk');
  for (const q of [-0.2, 0.2]) { ball(b, q, 1.29, -0.12, 0.19, 0.25, s); ball(b, q * 1.1, 1.08, 0.14, 0.09, 0.055, s); b.tube([[q * 0.6, 1.62, 0.16], [q * 0.62, 1.32, 0.27], [q * 0.62, 1.08, 0.27]], [0.09, 0.062, 0.055], 8, s); ball(b, q * 0.62, 1.07, 0.32, 0.075, 0.048, s); }
  b.tube([[0, 1.2, -0.12], [0, 1.46, -0.05], [0, 1.72, 0.04], [0, 1.95, 0.08]], [0.2, 0.24, 0.19, 0.11], 10, s);
  ball(b, 0, 2.1, 0.12, 0.17, 0.155, s); b.tube([[0, 2.09, 0.2], [0, 2.05, 0.34], [0, 2.02, 0.46]], [0.1, 0.06, 0.028], 8, s); ball(b, 0, 2.025, 0.47, 0.03, 0.028, eye);
  for (const q of [-1, 1]) { b.lathe([[0.075, 0], [0.055, 0.14], [0, 0.34]], 6, s, q * 0.11, 2.2, 0.07); b.tri([q * 0.075, 2.23, 0.145], [q * 0.145, 2.23, 0.145], [q * 0.11, 2.44, 0.1], red); ball(b, q * 0.075, 2.14, 0.265, 0.022, 0.016, eye); }
  b.tri([-0.2, 1.93, 0.2], [0, 1.6, 0.31], [0.2, 1.93, 0.2], red); b.lathe([[0.135, 1.9], [0.125, 1.97]], 10, red, 0, 0, 0.08);
  b.tube([[0, 1.12, -0.28], [e * 0.22, 1.2, -0.46], [e * 0.3, 1.52, -0.52], [e * 0.22, 1.88, -0.46], [e * 0.14, 2.16, -0.34], [e * 0.1, 2.3, -0.24]], [0.06, 0.13, 0.17, 0.16, 0.1, 0.01], 10, s); u();
};

const lot: City['lot'] = (b, l, n, glow) => {
  const half = l.len / 2, on = hr.lamp > 0, warm = (x: number, y: number, z: number, i: number): void => { if (on) b.extra.push({ p: b.point(x, y, z), i, c: [1, 0.6, 0.28] }); };
  if (n === 0) { for (const x of [-9, 9]) for (const z of [-2, 9, 20]) warm(x * 0.92, 2, z, 9);
    gravel(b, half, l.set, -26); enclose(b, half, -26, l.set); const u = b.part(0, 0, -10); pagoda(b, glow); u();
    for (const x of [-9, 9]) for (const z of [-2, 9, 20]) toro(b, x, KERB, z, glow, 1.15);
    for (const [x, z, h] of [[-19, -18, 13], [-24, -6, 10], [-15, -23, 11], [18, -20, 14], [24, -9, 11], [-22, 14, 8], [23, 12, 9]]) cedar(b, x, z, h);
    // Maples turned red either side of the court
    for (const [x, z] of [[-17, 3], [16, 0], [18, 20], [-18, 24]]) { b.tube([[x, KERB, z], [x + 0.4, 1.8, z], [x - 0.2, 3.1, z + 0.2]], [0.3, 0.2, 0.08], 6, { c: [1, 1, 1], cell: BARK }); for (const [dx, y, dz, s] of [[0, 3.8, 0, 2.6], [-1.5, 3, 0.6, 1.9], [1.5, 3.1, -0.5, 2]]) for (let k = 0; k < 3; k++) { const a = (k * Math.PI) / 3, c = Math.cos(a) * s, q = Math.sin(a) * s; b.quad([x + dx - c, y - s * 0.55, z + dz - q], [x + dx + c, y - s * 0.55, z + dz + q], [x + dx + c, y + s * 0.55, z + dz + q], [x + dx - c, y + s * 0.55, z + dz - q], { c: [1.9, 0.34, 0.14], cell: LEAF[0], leaf: true, sway: 0.04, glow: on ? 0.42 : undefined }); } }
    b.extra = [];
    // A low wall with a tiled cap closes the street side, open in the middle
    for (const e of [-1, 1]) { const x = e * (half / 2 + 2.4), w = half - 4.8; b.box(w, 1, 0.3, x, KERB + 0.5, l.set - 0.4, { c: PLASTER[0] }, 'lrfk'); b.box(w + 0.1, 0.16, 0.5, x, KERB + 1.08, l.set - 0.4, RIDGE, 'lrtfk'); for (const q of [e * 4.8, e * (half - 0.3)]) { b.box(0.45, 1.5, 0.45, q, KERB + 0.75, l.set - 0.4, { c: TIMBER[1], cell: BOARD }, 'lrtfk'); } toro(b, e * 4, KERB, l.set - 1.4, glow); } }
  else { for (let i = 0; i < 12; i += 2) for (const e of [-1, 1]) warm(e * 2.6, KERB + i * 0.34 + 1.3, 13.5 - i * 2.2, 3.2);
    for (const e of [-1, 1]) warm(e * 2.4, 1.9, 17, 5);
    gravel(b, half, l.set, -18); enclose(b, half, -18, l.set); for (let z = 14.6; z < l.set; z += 0.9) for (const x of [-1.2, 0, 1.2]) b.box(1.12, 0.05, 0.82, x, KERB + 0.025, z, { c: mul(STONE, 0.85 + ((x * 5 + z * 3) % 1) * 0.2), soft: true }, 't');
    const rise = 0.34; for (let i = 0; i < 12; i++) { const z = 12.6 - i * 2.2, y = KERB + i * rise; b.box(5, rise * (i + 1), 2.2, 0, KERB + (rise * i) / 2 - rise / 2 + rise / 2, z, { c: mul(STONE, i % 2 ? 0.95 : 0.8) }, 'lrtf'); torii(b, y, z, 1 - (i % 3) * 0.1);
      if (i % 3 === 0) for (const e of [-1, 1]) toro(b, e * 3.2, y, z, glow, 0.9); }
    for (const e of [-1, 1]) { fox(b, e * 3.4, 15.4, e); for (const [x, z, h] of [[6, 9, 9], [7.5, 0, 12], [5.6, -7, 11], [10, -13, 14], [12, 4, 10], [15, -5, 12], [17, 10, 8]]) cedar(b, e * x, z, h); }
    cedar(b, -1.5, -15.5, 13); cedar(b, 3, -15, 10); b.extra = []; }
};

/** Wooded hills all round the town, their crests toothed with cedars. */
const far: City['far'] = b => {
  b.origin(0, 0); const r = seeded(93), N = 96, cx = 230, cz = 0, R = [640, 690, 750, 820], up = [-0.02, 0.5, 0.82, 1], crest: number[] = [];
  const green = (hr.time === 'night' ? [0x0a1410, 0x0c1620, 0x0f1a2a] : hr.time === 'sunset' ? [0x2a3424, 0x3a3830, 0x4a3c40] : [0x2c4a2c, 0x3a5a44, 0x54707a]).map(hex);
  for (let i = 0; i < N; i++) { const a = (i / N) * Math.PI * 2; crest.push(72 + 34 * Math.sin(a * 3 + 1) + 22 * Math.sin(a * 7) + r() * 16); }
  const P = (i: number, j: number): RGB => { const a = (i / N) * Math.PI * 2; return [cx + Math.sin(a) * R[j], crest[i % N] * up[j], cz + Math.cos(a) * R[j]]; };
  const look = (j: number, k = 1): Look => ({ c: mul(green[j], k), glow: hr.sun ? undefined : 1 });
  for (let i = 0; i < N; i++) { const k = 0.82 + r() * 0.36, a = ((i + 0.5) / N) * Math.PI * 2, n: RGB = [-Math.sin(a) * 0.6, 0.8, -Math.cos(a) * 0.6];
    for (let j = 0; j < 3; j++) b.quad(P(i + 1, j), P(i, j), P(i, j + 1), P(i + 1, j + 1), look(j, k), [0, 0, 1, 1], [n, n, n, n]);
    const A = P(i, 3), C = P(i + 1, 3); for (let t = 0; t < 5; t++) { const at = (f: number, dy = 0): RGB => [A[0] + (C[0] - A[0]) * f, A[1] + (C[1] - A[1]) * f + dy, A[2] + (C[2] - A[2]) * f], m = (t + 0.2 + r() * 0.6) / 5, half = 0.1 + r() * 0.12, tip = at(m, r() * r() * 9); b.tri(at(m + half, -4), at(m - half, -4), tip, look(2, k)); } }
};

export const kyoto: City = { house, signs, lot, far, slow: '徐行' };
