/** Rome: palazzi in ochre, terracotta, rose and travertine over rusticated arches; a ruined oval arena lit from inside, a baroque fountain under a
 *  columned palace front, and ribbed domes and umbrella pines on the skyline. Our own free versions of the types; shop signs are plain trade words. */
import { BARK, BOARD, BRICK, CONCRETE, FIGURE, LEAF, LOUVRE, PANE, PLANT, RAIL, ROOM, SHUTTER, SIGN, STRIPE, TILES } from './atlas';
import type { City } from './cities';
import type { Glow } from './dress';
import type { House } from './houses';
import { hr } from './hour';
import { italianSigns } from './italy';
import { KERB, hex, mul, seeded, type Bag, type Look, type RGB, type Rnd } from './kit';

const SHOPS: [string, string, string][] = [['Trattoria', '#6a1a12', '#ffe4b0'], ['OSTERIA', '#2a1a0c', '#ffcf7a'], ['Gelateria', '#0c4a3c', '#fff0d0'], ['FORNO', '#4a2a10', '#ffe0a0'], ['Enoteca', '#3a0c20', '#ffd8c0'], ['ANTIQUARIO', '#1d2230', '#ffd080'], ['Libreria', '#123326', '#f6e7c0'], ['PELLETTERIA', '#2c160a', '#f4d6a0'],
  ['Caffè', '#7a2a10', '#fff2d8'], ['GIOIELLERIA', '#0c1c18', '#ffe08a'], ['Salumeria', '#5a2008', '#ffe6bc'], ['CARTOLERIA', '#14283c', '#d8ecff'], ['Sartoria', '#32204a', '#f4dcff'], ['FARMACIA', '#f0f2ee', '#0a7a3a'], ['Pizza al taglio', '#8a1c10', '#fff0c8'], ['ALIMENTARI', '#1c3a14', '#ffeab0']];
const signs = (c: CanvasRenderingContext2D): void => {
  italianSigns(c); c.save(); c.textAlign = 'center'; c.textBaseline = 'middle';
  SHOPS.forEach(([n, bg, fg], i) => { const x = (i % 2) * 512, y = (i >> 1) * 64; c.fillStyle = bg; c.fillRect(x, y, 512, 64); c.strokeStyle = fg + '80'; c.lineWidth = 2; c.strokeRect(x + 7, y + 7, 498, 50); c.fillStyle = fg; c.font = n === n.toUpperCase() ? '600 36px "Trajan Pro",Cinzel,Georgia,serif' : 'italic 700 38px Georgia,serif'; c.fillText(n, x + 256, y + 34, 470); });
  c.restore();
};

const PAINT = [0xc8893e, 0xb85a34, 0xc98a74, 0xd8c49a, 0xa8482c, 0xd4a052, 0xbe7458, 0xcdb184].map(hex), SHUT = [0x35503c, 0x2a3f34, 0x5a4a32, 0x6a7a62].map(hex);
const TRAV = hex(0xd9ccb0), IRON = hex(0x1c1e20), WOOD = hex(0x4a2a16), BLACK: Look = { c: hex(0x0c0a08) };
const flat = (b: Bag, x0: number, x1: number, y0: number, y1: number, z: number, k: Look, uv?: readonly [number, number, number, number]): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k, uv);
/** A round-headed opening filled flat: a square part and a fan over it. */
const filled = (b: Bag, x: number, rad: number, y0: number, ys: number, z: number, k: Look, n = 6): void => { flat(b, x - rad, x + rad, y0, ys, z, k); for (let i = 0; i < n; i++) { const a = (i * Math.PI) / n, c = ((i + 1) * Math.PI) / n; b.tri([x, ys, z], [x + Math.cos(a) * rad, ys + Math.sin(a) * rad, z], [x + Math.cos(c) * rad, ys + Math.sin(c) * rad, z], { ...k, cell: undefined }); } };
/** A wall from x0..x1, y0..y1 at zf with an arched hole through it: piers, spandrels, and the reveal back to zb. */
const pierced = (b: Bag, x0: number, x1: number, y0: number, y1: number, cx: number, rad: number, ys: number, zf: number, zb: number, face: Look, deep: Look, n = 6): void => {
  const l = cx - rad, r = cx + rad; flat(b, x0, l, y0, y1, zf, face); flat(b, r, x1, y0, y1, zf, face);
  b.quad([l, y0, zf], [l, y0, zb], [l, ys, zb], [l, ys, zf], deep); b.quad([r, y0, zb], [r, y0, zf], [r, ys, zf], [r, ys, zb], deep);
  for (let i = 0; i < n; i++) { const a = Math.PI * (1 - i / n), c = Math.PI * (1 - (i + 1) / n), x = cx + Math.cos(a) * rad, y = ys + Math.sin(a) * rad, X = cx + Math.cos(c) * rad, Y = ys + Math.sin(c) * rad;
    b.quad([x, y, zf], [X, Y, zf], [X, y1, zf], [x, y1, zf], face); b.quad([x, y, zf], [x, y, zb], [X, Y, zb], [X, Y, zf], deep); }
};
/** A moulding along a profile of points (left to right) and the field under it; no top faces, they are above every eye: triangular and curved pediments. */
const pediment = (b: Bag, x: number, y: number, pts: [number, number][], k: Look, field: Look): void => {
  for (let i = 1; i < pts.length; i++) { const p: RGB = [x + pts[i - 1][0], y + pts[i - 1][1], 0.2], q: RGB = [x + pts[i][0], y + pts[i][1], 0.2], P: RGB = [p[0], p[1] + 0.13, 0.2], Q: RGB = [q[0], q[1] + 0.13, 0.2]; b.quad(p, q, Q, P, k); b.tri([x, y, 0.06], [q[0], q[1], 0.06], [p[0], p[1], 0.06], field); }
};
const lantern = (b: Bag, x: number, y: number, z: number): void => { b.box(0.06, 0.06, z, x, y + 0.56, z / 2, { c: IRON }, 'lrtb'); b.lathe([[0, 0], [0.16, 0.34], [0, 0.56]], 5, { c: [1, 0.74, 0.4], glow: hr.lamp > 0 ? 2.6 : 0.3 }, x, y, z); };

/** What each of SHOPS shows through its arch: t tables, f a bakery counter, e bottles, g gelato; 0 to 2 the shared shop rooms (clothes, shoes and bags, books). */
const INSIDE = 'ttgfe221g1f201ff';
const inside = (b: Bag, x: number, rad: number, ys: number, kind: string, r: Rnd): void => {
  const on = hr.lamp > 0, y = KERB + 0.05, lit = (c: number, k = 1): Look => ({ c: hex(c), glow: (on ? 1 : 0.5) * k }), q = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => flat(b, x + x0, x + x1, y0, y1, z, k);
  if (kind <= '2') { filled(b, x, rad, y, ys, 0.02, { c: [1, 0.84, 0.6], cell: ROOM[+kind], glow: on ? 1.05 : 0.5 }, 4); for (const e of [-0.38, 0.38]) q(rad * e - 0.035, rad * e + 0.035, KERB, ys, 0.05, { c: hex(0x24160c) }); q(-rad, rad, KERB, KERB + 0.45, 0.06, { c: hex(0x24160c) }); return; }
  filled(b, x, rad, y, ys, 0.02, lit(kind === 'g' ? 0x9cc8bc : kind === 't' ? 0xa8542c : kind === 'e' ? 0x6a2a1c : 0xc88a48, 0.55), 4);
  const man = (dx: number, tall: number): void => q(dx - tall * 0.22, dx + tall * 0.22, y, y + tall, 0.06, { c: [1, 1, 1], cell: FIGURE[Math.floor(r() * 4)], soft: true, glow: on ? 0.5 : 0.3 });
  if (kind === 't') { // diners behind two laid tables, pictures and a lamp
    for (const e of [-0.72, 0.28]) q(rad * e, rad * e + rad * 0.44, ys - 0.7, ys - 0.2, 0.04, lit(0xe0c088, 0.45)); q(-0.14, 0.14, ys + 0.1, ys + 0.34, 0.05, lit(0xffe0a0, 1.7));
    man(-rad * 0.62, 1.5); man(rad * 0.58, 1.42);
    for (const e of [-0.45, 0.45]) { const c = rad * e; q(c - 0.38, c + 0.38, y + 0.46, y + 0.8, 0.1, lit(0xf2eadc, 0.7)); q(c - 0.38, c + 0.38, y + 0.38, y + 0.47, 0.11, lit(0xb0281c, 0.6)); q(c - 0.04, c + 0.04, y + 0.8, y + 1.12, 0.12, lit(0x2a6a3a, 0.5)); q(c + 0.12, c + 0.2, y + 0.8, y + 0.94, 0.12, lit(0xffd8a0, 1.2)); q(c - 0.035, c + 0.035, y, y + 0.4, 0.1, BLACK); } return; }
  if (kind === 'g') { // the server, the cold counter and its heaped tubs, a cone on the wall
    man(-rad * 0.35, 1.75); q(rad * 0.35, rad * 0.6, ys - 0.45, ys - 0.2, 0.05, lit(0xf0a0b0, 1.2)); b.tri([x + rad * 0.475, ys - 0.85, 0.05], [x + rad * 0.6, ys - 0.45, 0.05], [x + rad * 0.35, ys - 0.45, 0.05], lit(0xd8a050, 0.8));
    q(-rad, rad, y, y + 0.78, 0.1, lit(0xe8e0d4, 0.5)); q(-rad, rad, y + 0.3, y + 0.46, 0.11, lit(0x2a9a88, 0.7)); q(-rad, rad, y + 0.78, y + 0.86, 0.13, lit(0xd8f0f0, 0.9));
    for (let k = 0, w = (rad * 2 - 0.1) / 6; k < 6; k++) { const a = x - rad + 0.05 + k * w; b.tri([a + 0.02, y + 0.86, 0.12], [a + w - 0.02, y + 0.86, 0.12], [a + w / 2, y + 1.14, 0.12], lit([0xf08aa0, 0x9ac060, 0xf4e4bc, 0x7a4a2c, 0xf0c040, 0xc86a9a][k], 0.85)); } return; }
  man(rad * 0.45, 1.8);
  const wine = kind === 'e';
  for (let k = 0; k < 3; k++) { const sy = y + 1.05 + k * 0.45; q(-rad + 0.05, rad * 0.2, sy - 0.05, sy, 0.07, lit(0x4a2c14, 0.4));
    for (let i = 0, w = (rad * 1.2 - 0.1) / (wine ? 6 : 4); i < (wine ? 6 : 4); i++) { const a = -rad + 0.1 + i * w; q(a, a + w * (wine ? 0.45 : 0.82), sy, sy + (wine ? 0.3 : 0.14 + r() * 0.08), 0.08, lit(wine ? [0x2a6a34, 0x8a1c24, 0xc8a040][(i + k) % 3] : [0xd8943c, 0xc07828, 0xe8b860][(i + k) % 3], 0.75)); } }
  q(-rad, rad, y, y + 0.82, 0.1, lit(0x7a4a24, 0.35)); q(-rad, rad, y + 0.82, y + 0.92, 0.12, lit(0xe8dcc0, 0.65));
  for (let k = 0; k < 3; k++) q(-rad * 0.8 + k * rad * 0.55, -rad * 0.8 + k * rad * 0.55 + rad * 0.34, y + 0.3, y + 0.55, 0.11, lit(wine ? 0x8a5a30 : 0xd89a48, 0.55));
};

const house = (b: Bag, _neon: Bag, h: House): void => {
  const r = seeded(977 + h.i * 131); r(); r(); const on = hr.lamp > 0, w = h.w / 2, D = 10.8, g = 5 * h.tall, fl = (3.45 + r() * 0.3) * h.tall, up = h.floors, yb = KERB + g, top = yb + up * fl;
  const paint = PAINT[(h.i * 3 + Math.floor(r() * 2)) % 8], leaf = SHUT[Math.floor(r() * 4)], stone = mul(TRAV, 0.8 + r() * 0.2);
  h.top = top; h.eave = 0.78; b.stand(h.x, h.z, h.turn, h.s, h.d);
  const trim: Look = { c: TRAV }, rust: Look = { c: stone }, deep: Look = { c: mul(stone, 0.6) }, F = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => flat(b, x0, x1, y0, y1, z, k);
  // Ground floor: a rusticated wall standing proud, pierced by arches; openings first, so their light lies on the stone
  const bays = Math.max(3, Math.round(h.w / 4.1)), U = h.w / bays, gate = Math.floor(r() * bays), Z = 0.3, ys = KERB + 2.7 * h.tall, rad = Math.min(1.35, U / 2 - 0.36), awn = r();
  const open: boolean[] = []; for (let i = 0; i < bays; i++) { open.push(i !== gate && !(on && r() < 0.14)); if (open[i]) b.extra.push({ p: b.point(-w + (i + 0.5) * U, KERB + 1.8, 1.3), i: 4.2, c: [1, 0.68, 0.36] }); }
  for (let i = 0; i < bays; i++) { const x = -w + (i + 0.5) * U;
    pierced(b, x - U / 2, x + U / 2, KERB, yb, x, rad, ys, Z, 0, rust, deep, 4);
    // wedge stones round the arch, a taller one at the crown
    for (let k = 0; k < 5; k++) { const a = (Math.PI * (k + 0.05)) / 5, c = (Math.PI * (k + 0.95)) / 5, key = k === 2 ? 0.55 : 0.34, P = (q: number, R: number): RGB => [x + Math.cos(q) * R, ys + Math.sin(q) * R, Z + (k === 2 ? 0.1 : 0.05)]; b.quad(P(a, rad), P(a, rad + key), P(c, rad + key), P(c, rad), { c: mul(TRAV, k % 2 ? 0.82 : 1) }); }
    b.box(rad * 0.16 + 0.3, 0.18, 0.16, x - rad - 0.12, ys, Z + 0.06, trim, 'tf'); b.box(rad * 0.16 + 0.3, 0.18, 0.16, x + rad + 0.12, ys, Z + 0.06, trim, 'tf');
    if (i === gate) { h.door = h.s - h.side * x; filled(b, x, rad, KERB, ys, 0.05, { c: WOOD, gloss: 0.3 }, 4); F(x - 0.03, x + 0.03, KERB, ys, 0.07, BLACK); F(x - rad, x + rad, ys - 0.06, ys + 0.06, 0.08, { c: mul(WOOD, 1.8) });
      for (const e of [-1, 1]) for (const [a, c] of [[0.25, 1.05], [1.25, 2.4]]) b.box(rad * 0.6, (c - a) * h.tall, 0.05, x + e * rad * 0.5, KERB + ((a + c) / 2) * h.tall, 0.07, { c: mul(WOOD, 1.3) }, 'lrtf');
      for (const e of [-1, 1]) lantern(b, x + e * (rad + 0.3), KERB + 2.15, Z + 0.3); continue; }
    if (!open[i]) { filled(b, x, rad, KERB, ys, 0.04, { c: [0.85, 0.85, 0.85], cell: SHUTTER }, 4); continue; }
    const j = (h.i * 5 + i * 3) % 16, sw = Math.min(U - 0.35, 3.2), sy = ys + rad + 0.6; inside(b, x, rad, ys, INSIDE[j], r);
    // some have their shutter half down
    if (r() < 0.18) { const k: Look = { c: hex(0x8c9094), cell: SHUTTER }; filled(b, x, rad, ys - 0.7, ys, 0.15, k, 4); F(x - rad, x + rad, ys - 0.76, ys - 0.7, 0.16, BLACK); }
    if (sy + sw / 8 < yb - 0.1) { b.box(sw + 0.1, sw / 8 + 0.1, 0.08, x, sy + sw / 16, Z + 0.04, BLACK, 'tb'); F(x - sw / 2, x + sw / 2, sy, sy + sw / 8, Z + 0.09, { c: [1, 0.94, 0.84], cell: SIGN[j], glow: on ? 0.95 : 0.5 }); }
    if ((awn + i * 0.37) % 1 < 0.45) { const ya = ys + 0.45, cloth: Look = { c: [1, 1, 1], cell: STRIPE[(h.i + i) % 2], glow: on ? 0.4 : 0.2 }, a = x - rad - 0.2, c = x + rad + 0.2; b.quad([a, ya - 0.65, 1.55], [c, ya - 0.65, 1.55], [c, ya + 0.1, Z + 0.05], [a, ya + 0.1, Z + 0.05], cloth); b.quad([a, ya - 0.9, 1.55], [c, ya - 0.9, 1.55], [c, ya - 0.65, 1.55], [a, ya - 0.65, 1.55], { ...cloth, sway: 0.05, hang: 'v' });
      b.veil(a, c, ya - 0.4, Z + 0.07, 1.05); b.tri([c, ya - 0.65, 1.55], [c, ya + 0.1, Z], [c, ya - 0.65, Z], cloth); b.tri([a, ya + 0.1, Z], [a, ya - 0.65, 1.55], [a, ya - 0.65, Z], cloth); }
    else if (on && i === (gate + 2) % bays) lantern(b, x + U / 2 - 0.02, KERB + 2.5, Z + 0.3);
    if (i === (gate + 1) % bays) { b.box(0.7, 1, 0.08, x - rad + 0.2, KERB + 0.62, Z + 0.45, BLACK, 'lrtk'); F(x - rad - 0.1, x - rad + 0.5, KERB + 0.18, KERB + 1.06, Z + 0.5, { c: [1, 1, 1], cell: BOARD, glow: on ? 0.55 : 0.3 }); }
  }
  for (let y = KERB + 0.6; y < ys - 0.1; y += 0.9) for (let i = 0; i <= bays; i++) { const x = -w + i * U, e = U / 2 - rad - 0.02; F(Math.max(-w, x - e), Math.min(w, x + e), y, y + 0.05, Z + 0.004, deep); }
  // Upper floors in render that has worn in patches
  for (let f = 0; f < up; f++) F(-w, w, yb + f * fl, yb + (f + 1) * fl, 0, { c: mul(paint, 0.92 + r() * 0.16) });
  for (let q = 0; q < 2; q++) { const x = -w + 0.6 + r() * (h.w - 3), y = yb + r() * fl * (up - 1); F(x, x + 0.7 + r() * 1.4, y, y + 0.5 + r() * 1.5, 0.006, { c: mul(paint, 0.8), cell: CONCRETE }); }
  b.box(h.w, 0.34, Z + 0.2, 0, yb, (Z + 0.2) / 2, trim, 'tfb'); b.veil(-w, w, yb - 0.17, Z + 0.02, 0.5); b.box(h.w, 0.14, 0.2, 0, yb + fl, 0.1, trim, 'fb');
  // Corner stones, long and short in turn
  for (const e of [-1, 1]) for (let y = yb + 0.5, k = 0; y < top - 0.9; y += 0.85, k++) { const q = k % 2 ? 0.4 : 0.68; b.box(q, 0.52, 0.1, e * (w - q / 2), y, 0.05, { c: mul(TRAV, 0.9) }, 'f'); }
  const n = Math.max(3, Math.round(h.w / 3.45)), V = (h.w - 0.9) / n, alt = h.i % 2;
  for (let f = 0; f < up; f++) { const nobile = f === 0, y = yb + f * fl + (nobile ? 0.75 : 0.9), wh = Math.min(fl - 1.45, nobile ? 2.05 : f === up - 1 ? 1.35 : 1.75), hw = nobile ? 0.55 : 0.5;
    for (let k = 0; k < n; k++) { const x = -w + 0.45 + (k + 0.5) * V, lamp = on && r() < 0.42, q = r();
      F(x - hw, x + hw, y, y + wh, 0.02, lamp ? { c: r() < 0.85 ? [1, 0.76, 0.46] : [0.78, 0.86, 1], cell: PANE[0], glow: 0.4 + r() * 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.15, gloss: 0.9 });
      for (const e of [-1, 1]) b.box(0.13, wh, 0.13, x + e * (hw + 0.065), y + wh / 2, 0.065, trim, 'f');
      b.box(hw * 2 + 0.44, 0.13, 0.26, x, y - 0.06, 0.13, trim, 'f'); b.box(hw * 2 + 0.36, 0.17, 0.18, x, y + wh + 0.08, 0.09, trim, 'f');
      if (nobile) { const a = hw + 0.26, py = y + wh + 0.22; b.box(a * 2, 0.09, 0.24, x, py, 0.12, trim, 'fb');
        pediment(b, x, py + 0.03, (k + alt) % 2 ? [[-a, 0], [0, 0.46], [a, 0]] : [0, 1, 2, 3].map(i => [-Math.cos((i * Math.PI) / 3) * a, Math.sin((i * Math.PI) / 3) * 0.48] as [number, number]), trim, { c: mul(paint, 0.8) }); }
      // louvred leaves: shut, or standing half open on their hinges
      const lv: Look = { c: mul(leaf, 1.7), cell: LOUVRE };
      if (q < 0.16 && !lamp) { F(x - hw, x, y, y + wh, 0.07, lv); F(x, x + hw, y, y + wh, 0.07, lv); }
      else for (const e of [-1, 1]) { const x0 = x + e * (hw + 0.14), x1 = x0 + e * hw * (q < 0.55 ? 0.6 : 0.95), z1 = q < 0.55 ? 0.46 : 0.18, a: RGB = e < 0 ? [x1, y, z1] : [x0, y, 0.08], c: RGB = e < 0 ? [x0, y, 0.08] : [x1, y, z1]; b.quad(a, c, [c[0], y + wh, c[2]], [a[0], y + wh, a[2]], lv); }
      if (!nobile && r() < 0.12) { b.box(hw * 2 + 0.1, 0.2, 0.22, x, y + 0.08, 0.2, { c: hex(0x8a4a2a) }, 'lrtf'); F(x - hw - 0.1, x + hw + 0.1, y + 0.14, y + 0.62, 0.32, { c: [1, 1, 1], cell: PLANT, soft: true }); } } }
  // The ends of the terrace: render stained floor by floor over a damp foot, a stair window column, an old advert painted out in part, sometimes ivy; then the great cornice on brackets
  const side: Look = { c: mul(paint, 0.95), cell: CONCRETE }, ad = Math.floor(r() * 16), creeper = r() < 0.5;
  for (const e of [-1, 1]) {
    /** A panel on the end wall e: z0 nearest the street, z1 behind it. */
    const P = (z0: number, z1: number, y0: number, y1: number, k: Look, out = 0): void => { const X = e * (w + out), a = e > 0 ? z0 : z1, c = e > 0 ? z1 : z0; b.quad([X, y0, a], [X, y0, c], [X, y1, c], [X, y1, a], k); };
    for (let f = 0; f <= up; f++) { const y0 = f ? yb + (f - 1) * fl : KERB, y1 = f ? y0 + fl : yb; P(0, -D, y0, y1, f ? { c: mul(paint, 0.82 + ((f * 7 + h.i) % 4) * 0.08), glow: on ? Math.max(0.05, 0.2 - f * 0.03) : undefined } : { ...rust, glow: on ? 0.16 : undefined });
      if (f) { P(-0.1, -D, y0 - 0.05, y0 + 0.06, { c: mul(TRAV, 0.7), glow: on ? 0.1 : undefined }, 0.012); const lamp = on && (f * 3 + h.i) % 5 < 2; P(-1.3, -2.1, y0 + 1.1, y0 + 2.4, lamp ? { c: [1, 0.78, 0.5], cell: PANE[0], glow: 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.15, gloss: 0.8 }, 0.02); P(-1.2, -2.2, y0 + 1, y0 + 1.1, trim, 0.03); } }
    for (let k = 0; k < 3; k++) { const z = -2.4 - ((h.i * 3 + k * 5 + (e > 0 ? 2 : 0)) % 7), y = KERB + 0.4 + ((k * 2.9 + h.i) % (top - 3)); P(z, z - 1.2 - (k % 2), y, y + 1.3 + k * 0.5, { c: mul(paint, 0.72), cell: CONCRETE, glow: on ? 0.08 : undefined }, 0.008); }
    P(0, -D, KERB, KERB + 0.7, { c: mul(paint, 0.55), cell: CONCRETE }, 0.016);
    const ay = yb + fl * (up - 1) + 0.5; // the advert: faded lettering high up, half of it rendered over
    P(-2.9, -D + 0.5, ay - 0.15, ay + 1.35, { c: mul(TRAV, 0.8), glow: on ? 0.22 : undefined }, 0.02); P(-3.1, -D + 0.7, ay, ay + 1.2, { c: [0.82, 0.76, 0.66], cell: SIGN[ad], glow: on ? 0.24 : undefined }, 0.028); P(e > 0 ? -7.6 : -3.1, e > 0 ? -D + 0.6 : -5, ay - 0.3, ay + 0.55, { c: mul(paint, 0.98), cell: CONCRETE, glow: on ? 0.12 : undefined }, 0.036);
    if (creeper === e > 0) for (let k = 0; k < 9; k++) { const t = r(), q = 0.45 + r() * 0.5, z = -0.6 - r() * (1 - t) * 4 - 0.5; P(z + q, z - q, KERB + 0.2 + t * (g + fl), KERB + 0.2 + t * (g + fl) + q * 2, { c: mul(hex(0x3a6a2a), 0.7 + r() * 0.6), cell: LEAF[k % 2], leaf: true }, 0.05 + r() * 0.08); }
  }
  b.veil(-w, w, top - 0.82, 0.055, 0.8); b.box(h.w, 0.55, 0.14, 0, top - 0.55, 0.07, trim, 'fb'); b.box(h.w + 0.04, 0.16, 0.42, 0, top - 0.2, 0.21, trim, 'fb'); b.box(h.w + 0.06, 0.26, 0.78, 0, top + 0.02, 0.39, trim, 'lrfb');
  for (let x = -w + 0.3; x < w; x += 0.95) b.box(0.22, 0.3, 0.44, x, top - 0.26, 0.42, { c: mul(TRAV, 0.85) }, 'fb');
  if (r() < 0.55) { // a low tiled roof behind the eave
    const p = 1.1 + r() * 0.5, zr = -D * 0.48, y = top + 0.15, t: Look = { c: [1, 0.9, 0.82], cell: TILES }; b.quad([-w, y, 0.78], [w, y, 0.78], [w, y + p, zr], [-w, y + p, zr], t); 
    b.tri([w, top, 0], [w, top, -D], [w, y + p - 0.04, zr], side); b.tri([-w, top, -D], [-w, top, 0], [-w, y + p - 0.04, zr], side); b.box(0.6, 1.2, 0.5, (r() - 0.5) * w, y + p * 0.6 + 0.5, zr + 1.6, side, 'lrf'); }
  else { // a roof terrace: balustrade, pots, sometimes a pergola under vines
    for (let x = -w + 0.25; x < w; x += 0.65) b.box(0.2, 0.7, 0.14, x, top + 0.5, 0.05, trim, 'f'); b.box(h.w, 0.14, 0.26, 0, top + 0.92, 0.05, trim, 'fb');
    for (const e of [-1, 1]) b.box(0.2, 0.9, D, e * (w - 0.1), top + 0.55, -D / 2, side, 'lr');
    for (let k = 0; k < 3; k++) { const x = -w + 1 + r() * (h.w - 2); F(x - 0.55, x + 0.55, top + 0.6, top + 1.4 + r() * 0.5, -0.55, { c: [1, 1, 1], cell: PLANT, soft: true }); }
    if (r() < 0.65) { const x = (r() - 0.5) * (h.w - 6), k: Look = { c: WOOD, glow: on ? 0.3 : undefined }; for (const e of [-2.4, 2.4]) b.box(0.14, 2.4, 0.14, x + e, top + 1.3, -1.4, k, 'lrf');
      for (let z = -1.4; z >= -3; z -= 0.8) b.box(5.2, 0.1, 0.12, x, top + 2.55, z, k, 'fb'); F(x - 2.6, x + 2.6, top + 2.35, top + 3, -1.35, { c: [0.9, 1, 0.8], cell: PLANT, soft: true });
      if (on) for (let q = -2; q <= 2; q++) b.box(0.09, 0.12, 0.09, x + q, top + 2.32, -1.3, { c: [1, 0.78, 0.45], glow: 3 }, 'f'); }
    else b.box(3.4, 2.5, 3, (r() - 0.5) * w, top + 1.35, -6, side, 'lrf'); }
  // Ivy climbing one corner; a street shrine; both only now and then
  if (r() < 0.22) { const e = r() < 0.5 ? -1 : 1, H = g + fl * (1 + r() * (up - 1.5)); for (let k = 0; k < 16; k++) { const t = r(), s = 0.8 + r() * 0.8, x = e * (w - 0.3 - r() * (1 - t) * 2.6), y = KERB + 0.4 + t * H, z = (y < yb ? Z : 0) + 0.03 + r() * 0.1; flat(b, x - s / 2, x + s / 2, y - s / 2, y + s / 2, z, { c: mul(hex(0x3a6a2a), 0.7 + r() * 0.6), cell: LEAF[k % 2], leaf: true }); } }
  if (h.i % 5 === 2) { const x = -w + 0.45 + V, y = yb + 0.5; if (up > 1) { b.box(0.9, 1.2, 0.16, x, y + fl - 0.2, 0.1, trim, 'lrtfb'); filled(b, x, 0.3, y + fl - 0.65, y + fl - 0.1, 0.19, { c: [1, 0.72, 0.36], glow: on ? 1.3 : 0.3 }); b.box(0.18, 0.5, 0.06, x, y + fl - 0.4, 0.22, { c: hex(0x2a4a7a), glow: on ? 0.8 : 0.4 }, 'lrtf'); pediment(b, x, y + fl + 0.4, [[-0.55, 0], [0, 0.34], [0.55, 0]], trim, trim); } }
  b.extra.length = 0;
};

/** An umbrella pine: a bare leaning trunk and a flat crown, tufted round its edge. */
const pine = (b: Bag, x: number, z: number, high: number, r: Rnd, glow = 0.07): void => {
  const lean = (r() - 0.5) * high * 0.18, R = high * (0.34 + r() * 0.08), g: Look = { c: hex(0x2c4a26), glow: hr.lamp > 0 ? glow : 0.3 };
  b.tube([[x, KERB, z], [x + lean * 0.3, high * 0.4, z], [x + lean, high * 0.8, z]], [high * 0.028, high * 0.022, high * 0.016], 5, { c: hex(0x6a4a34), glow: hr.lamp > 0 ? glow * 2 : 0.3 });
  b.lathe([[0.2, high * 0.76], [R * 0.82, high * 0.79], [R, high * 0.85], [R * 0.7, high * 0.95], [0, high]], 7, j => (j < 2 ? { ...g, c: mul(g.c, 0.6) } : g), x + lean, 0, z);
  for (let k = 0; k < 5; k++) { const a = -1.3 + k * 0.65 + r() * 0.2, q = R * (0.35 + r() * 0.2); flat(b, x + lean + Math.sin(a) * R * 0.85 - q, x + lean + Math.sin(a) * R * 0.85 + q, high * 0.82 - q * 0.45 + r(), high * 0.82 + q * 0.6 + r(), z + Math.cos(a) * R * 0.9, { ...g, c: mul(g.c, 1.25), cell: LEAF[k % 2] }); }
};
/** The stone pine at the kerb, seen from close under: a tall red-brown trunk forking into limbs and a broad flat crown of leaf sprays, lit from below by the street lamps like the planes elsewhere. */
export const streetPine = (b: Bag, r: Rnd, full: boolean): void => {
  const high = 10.5 + r() * 2.5, R = 3.6 + r() * 1.1, lean = (r() - 0.5) * 1.4, bark: Look = { c: [1.5, 1.05, 0.8], cell: BARK };
  b.tube([[0, KERB, 0], [lean * 0.3, high * 0.42, 0], [lean * 0.8, high * 0.7, 0], [lean, high * 0.86, 0]], [0.3, 0.22, 0.17, 0.1], full ? 7 : 4, bark);
  if (full) for (let i = 0; i < 5; i++) { const a = (i / 5) * 6.283 + r(); b.tube([[lean * 0.8, high * 0.7, 0], [lean + Math.sin(a) * R * 0.65, high * 0.86, Math.cos(a) * R * 0.65]], [0.11, 0.04], 4, bark); }
  const n = full ? 34 : 11, size = full ? 1.25 : 2.2;
  for (let i = 0; i < n; i++) {
    const a = i * 2.4, q = Math.sqrt((i + 0.5) / n) * R * 0.92, x = lean + Math.sin(a) * q, z = Math.cos(a) * q, y = high * 0.9 - (q / R) ** 2 * 0.9 + (r() - 0.5) * 0.5, s = size * (0.8 + r() * 0.45), t = r() * 3.14, c = Math.cos(t) * s, d = Math.sin(t) * s, up = s * 0.34;
    const look: Look = { c: mul([0.7, 0.95, 0.66], 0.75 + r() * 0.6), cell: LEAF[i % 2], leaf: true, sway: full ? 0.04 : 0 }, N: RGB = [(x - lean) / R, 0.8, z / R];
    // one card lies nearly flat (the underside the driver sees), every other one stands too (the edge against the sky)
    b.quad([x - c, y, z - d], [x + d, y, z - c], [x + c, y, z + d], [x - d, y, z + c], look, [0, 0, 1, 1], [N, N, N, N]);
    if (i % 2) b.quad([x - c, y - up, z - d], [x + c, y - up, z + d], [x + c, y + up * 2, z + d], [x - c, y + up * 2, z - d], look, [0, 0, 1, 1], [N, N, N, N]);
  }
};
const paving = (b: Bag, x0: number, x1: number, z0: number, z1: number, c: RGB): void => { const n = Math.ceil((x1 - x0) / 5), m = Math.ceil((z1 - z0) / 4); for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const x = x0 + (i * (x1 - x0)) / n, X = x0 + ((i + 1) * (x1 - x0)) / n, z = z0 + (j * (z1 - z0)) / m, Z = z0 + ((j + 1) * (z1 - z0)) / m; b.quad([x, KERB, Z], [X, KERB, Z], [X, KERB, z], [x, KERB, z], { c: mul(c, (i + j) % 2 ? 1 : 0.82), cell: CONCRETE, soft: true, gloss: 0.35 }); } };
const post = (b: Bag, x: number, z: number, glow: Glow[]): void => { b.lathe([[0.2, 0], [0.08, 0.5], [0.06, 2.8]], 6, { c: IRON, gloss: 0.5 }, x, KERB, z); b.lathe([[0, 0], [0.2, 0.1], [0.25, 0.48], [0, 0.7]], 6, { c: [1, 0.74, 0.4], glow: hr.lamp > 0 ? 3.6 : 0.4 }, x, KERB + 2.8, z); if (hr.lamp > 0) glow.push({ p: b.point(x, KERB + 3.2, z), c: [1.8, 1.1, 0.48], size: 2 }); };

/** The arena: an oval of arcades, three storeys and an attic, lit from inside; along the front one stretch has fallen to the lower ring. */
const arena = (b: Bag, l: { set: number }, glow: Glow[], r: Rnd): void => {
  const on = hr.lamp > 0, A = 34, B = 22, cz = -24, N = 40, H = [7, 6.6, 6.2, 5.4], T = 1.5;
  const stone = (g: number, c = 0xd8bc8c): Look => ({ c: mul(hex(c), 0.9 + r() * 0.2), glow: on ? g : 0.3 }), warm = (g: number): Look => ({ c: [1, 0.48, 0.16], glow: on ? g : 0.06 });
  const at = (t: number, a = A, c = B): [number, number] => [Math.sin(t) * a, cz + Math.cos(t) * c];
  paving(b, -42, 42, -48, l.set, hex(0x948878));
  // levels standing per bay, t = 0 facing the street: whole at the near end, a broken stretch in the middle and far front
  const levels = (i: number): number => { const t = (((i + 0.5) / N) * 6.2832 + 3.1416) % 6.2832 - 3.1416; return t > 0.1 || t < -1.7 ? 4 : t > -0.1 ? 3 : t < -1.5 ? 3 : 2; };
  const rubble = (x: number, y: number, len: number, n: number): void => { for (let k = 0; k < n; k++) { const q = 0.5 + r() * 1.1, u = b.part(x + (r() - 0.5) * len, y + r() * 0.5, -T / 2 + (r() - 0.5), r() * 6, r() - 0.5); b.box(q, q * (0.5 + r()), q * 0.8, 0, 0, 0, { c: hex(0x9a6a48), cell: BRICK, glow: on ? 0.16 + r() * 0.2 : 0.3 }, 'lrtf'); u(); } };
  for (let i = 0; i < N; i++) { const t0 = (i / N) * 6.2832, t1 = ((i + 1) / N) * 6.2832, p = at(t0), q = at(t1), len = Math.hypot(q[0] - p[0], q[1] - p[1]), turn = Math.atan2(-(q[1] - p[1]), q[0] - p[0]), W = len / 2 + 0.03, front = Math.cos((t0 + t1) / 2) > -0.15, n = levels(i);
    const u = b.part((p[0] + q[0]) / 2, 0, (p[1] + q[1]) / 2, turn);
    if (front) { let y = KERB;
      for (let f = 0; f < n; f++) { const hi = H[f], g = [0.46, 0.36, 0.29, 0.25][f];
        if (f < 3) { const rad = W - 0.82, ys = y + hi - rad - 1.45;
          pierced(b, -W, W, y, y + hi - 0.6, 0, rad, ys, 0, -T, stone(g), warm(0.42 - f * 0.07), 5);
          // the vaulted walk behind, glowing from its floor lamps
          filled(b, 0, rad + 0.3, y, ys, -T - 1.3, warm(0.3 - f * 0.05), 3); flat(b, -rad * 0.55, rad * 0.55, y, y + (ys - y) * 0.45, -T - 1.25, warm(0.75 - f * 0.12));
          b.lathe([[0.34, 0], [0.26, 0.3], [0.23, hi - 1.4], [0.36, hi - 1.05], [0.36, hi - 0.9]], 4, stone(g * 1.35), -W + 0.05, y, 0.1);
          b.box(rad * 0.3, 0.16, 0.14, -rad - 0.1, ys, 0.06, stone(g * 1.3), 'lrtfb'); b.box(rad * 0.3, 0.16, 0.14, rad + 0.1, ys, 0.06, stone(g * 1.3), 'lrtfb'); }
        else { flat(b, -W, W, y, y + hi - 0.6, 0, stone(g)); flat(b, -0.6, 0.6, y + 1.6, y + 3, 0.02, i % 2 ? warm(0.8) : BLACK); b.box(0.5, hi - 0.6, 0.18, -W + 0.05, y + (hi - 0.6) / 2, 0.09, stone(g * 1.3), 'lrf'); }
        y += hi; b.box(len + 0.3, 0.6, 0.5, 0, y - 0.3, 0.02, stone(g * 1.25, 0xe4d0a8), 'fb'); }
      // the back of the wall shows where it stands above its neighbour
      if (n > 2) flat(b, W, -W, KERB, y, -T, { c: hex(0x8a5c3c), cell: BRICK, glow: on ? 0.14 : 0.3 }, [0, 0, 1, 1]);
      if (n < 4) rubble(0, y + 0.1, len, 2);
      // the sloped brick spur that holds up each broken end
      for (const [e, j] of [[-1, (i + N - 1) % N], [1, (i + 1) % N]]) { const m = levels(j); if (n === 4 && m < n) { const lo = KERB + H.slice(0, m).reduce((s, v) => s + v, 0), k: Look = { c: hex(0xb07a50), cell: BRICK, glow: on ? 0.34 : 0.3 }, X = e * W, E = e * (W + 4.4);
          if (e > 0) { b.quad([X, lo, 0.05], [E, lo, 0.05], [X, y, 0.05], [X, y, 0.05], k); b.quad([E, lo, 0.05], [E, lo, -T], [X, y, -T], [X, y, 0.05], k); }
          else { b.quad([E, lo, 0.05], [X, lo, 0.05], [X, y, 0.05], [X, y, 0.05], k); b.quad([E, lo, -T], [E, lo, 0.05], [X, y, 0.05], [X, y, -T], k); } } }
    } else { // far side: only its inner face is ever seen, through the broken front
      let y = KERB; for (let f = 0; f < 4; f++) { flat(b, W, -W, y, y + H[f], -T, { c: mul(hex(0x9a7452), 0.85 + r() * 0.3), cell: BRICK, glow: on ? 0.2 - f * 0.02 : 0.3 }); const back = b.part(0, 0, -T - 0.03, Math.PI); if (f < 3) { filled(b, 0, W - 0.9, y + 0.4, y + H[f] - W - 0.2, 0, warm(0.55 - f * 0.12), 3); } back(); y += H[f]; b.box(len + 0.3, 0.45, 0.5, 0, y - 0.22, -T, stone(0.24), 'tkb'); }
    }
    u(); }
  // The inner ring: the brick core of the seating, stepped and ragged
  for (let i = 0; i < 20; i++) { const t0 = (i / 20) * 6.2832, t1 = ((i + 1) / 20) * 6.2832, p = at(t0, A - 8, B - 7), q = at(t1, A - 8, B - 7), len = Math.hypot(q[0] - p[0], q[1] - p[1]), turn = Math.atan2(-(q[1] - p[1]), q[0] - p[0]), front = Math.cos((t0 + t1) / 2) > 0, hi = front ? 5 + r() * 3 : 8 + r() * 5;
    const u = b.part((p[0] + q[0]) / 2, 0, (p[1] + q[1]) / 2, front ? turn : turn + Math.PI), k: Look = { c: mul(hex(0xa87850), 0.8 + r() * 0.3), cell: BRICK, glow: on ? 0.3 : 0.3 };
    flat(b, -len / 2 - 0.1, len / 2 + 0.1, KERB, hi, 0, k); filled(b, 0, len * 0.24, KERB, 2.6, 0.04, warm(0.8), 4); if (hi > 8) filled(b, 0, len * 0.2, 5, 6.8, 0.04, warm(0.35), 4); b.box(len + 0.2, 0.4, 0.9, 0, hi + 0.2, -0.3, stone(0.28), 'fb'); u(); }
  b.quad([-22, KERB + 0.05, cz + 12], [22, KERB + 0.05, cz + 12], [22, KERB + 0.05, cz - 12], [-22, KERB + 0.05, cz - 12], { c: hex(0x9a7a50), cell: CONCRETE, glow: on ? 0.22 : 0.4 });
  // Pines at the ends, a chain between stone posts, low lamps and the floodlight wash
  for (const [x, z, s] of [[-39, -8, 13], [-37, 9, 10], [39.5, -14, 15], [37, 7, 11]]) pine(b, x, z, s, r, 0.14);
  for (let x = -39; x <= 39; x += 6) { b.lathe([[0.2, 0], [0.16, 0.7], [0.22, 0.8], [0, 0.98]], 5, stone(0.24), x, KERB, l.set - 4); if (x < 38) b.tube([[x, KERB + 0.7, l.set - 4], [x + 3, KERB + 0.48, l.set - 4], [x + 6, KERB + 0.7, l.set - 4]], 0.035, 3, { c: IRON }); }
  for (const x of [-34, -20, -7, 7, 20, 34]) post(b, x, 4, glow);
  if (on) for (let i = -3; i <= 3; i++) { const [x, z] = at(i * 0.36, A + 1.2, B + 1.2); glow.push({ p: b.point(x, 0.7, z), c: [2.2, 1.3, 0.55], size: 4.5 }); }
};

/** The fountain: a palace front with giant columns, rocks tumbling from a great niche with its figures, and lit basins behind a railing. */
const fountain = (b: Bag, l: { set: number }, glow: Glow[], r: Rnd): void => {
  const on = hr.lamp > 0, m = (g: number, c = 0xe4d8bc): Look => ({ c: hex(c), glow: on ? g : 0.3 }), F = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => flat(b, x0, x1, y0, y1, z, k), Z = -5;
  paving(b, -25, 25, -10, l.set, hex(0x8c8478));
  // The front: a great arched niche between four columns, windowed wings, an attic with its figures
  pierced(b, -6.5, 6.5, KERB, 14, 0, 4.4, 7.6, Z, Z - 2.4, { ...m(0.36) }, m(0.5, 0xd8c49a), 12);
  filled(b, 0, 4.4, KERB, 7.6, Z - 2.4, m(0.26, 0xb8a078), 12); for (let i = 0; i < 9; i++) { const a = (Math.PI * (i + 0.5)) / 9; b.tube([[0, 7.6, Z - 2.3], [Math.cos(a) * 4.2, 7.6 + Math.sin(a) * 4.2, Z - 2.3]], 0.09, 3, m(0.5)); }
  for (const e of [-1, 1]) { F(e > 0 ? 6.5 : -17, e > 0 ? 17 : -6.5, KERB, 14, Z, { ...m(0.28, 0xd4c098) });
    for (const x of [8.9, 12, 15.1]) for (const [y, hi, ped] of [[5, 3, 1], [9.8, 2.4, 0]] as const) { const X = e * x; F(X - 0.7, X + 0.7, y, y + hi, Z + 0.02, on && r() < 0.45 ? { c: [1, 0.76, 0.46], cell: PANE[0], glow: 0.7 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.15, gloss: 0.8 }); for (const s of [-1, 1]) b.box(0.2, hi, 0.2, X + s * 0.8, y + hi / 2, Z + 0.1, m(0.45), 'lrf'); b.box(2, 0.2, 0.34, X, y - 0.1, Z + 0.17, m(0.5), 'tfb'); b.box(1.9, 0.22, 0.3, X, y + hi + 0.11, Z + 0.15, m(0.5), 'tfb'); if (ped) { const u = b.part(0, 0, Z); pediment(b, X, y + hi + 0.25, [[-0.95, 0], [0, 0.55], [0.95, 0]], m(0.52), m(0.3)); u(); } }
    b.box(1.2, 14, 0.5, e * 16.4, 7, Z + 0.2, m(0.4), 'lrf'); }
  for (const x of [-6.6, -5, 5, 6.6]) { b.box(1.3, 1.6, 1.3, x, KERB + 0.8, Z + 0.8, m(0.34), 'lrtf'); b.lathe([[0.62, 0], [0.5, 0.35], [0.47, 4], [0.4, 10.6], [0.5, 10.8], [0.7, 11.5], [0.7, 11.7]], 10, j => m(0.6 - j * 0.03), x, KERB + 1.6, Z + 0.8); }
  b.box(34.4, 0.5, 1.2, 0, 14, Z + 0.2, m(0.5), 'lrtfb'); b.box(14.6, 1.3, 1.8, 0, 14.7, Z + 0.5, m(0.44), 'lrtfb'); b.box(15, 0.35, 2.2, 0, 15.45, Z + 0.6, m(0.55), 'lrtfb');
  b.box(13, 2.8, 0.8, 0, 17, Z, m(0.36), 'lrtf'); F(-3.4, 3.4, 16.1, 17.9, Z + 0.42, m(0.5, 0xc8b088)); for (let k = 0; k < 3; k++) F(-2.8 + k * 0.3, 2.8 - k * 0.3, 16.5 + k * 0.45, 16.66 + k * 0.45, Z + 0.43, m(0.2, 0x6a5a40));
  for (const e of [-1, 1]) { b.box(10.6, 0.9, 0.3, e * 11.8, 14.7, Z, m(0.34), 'lrtf'); for (let x = 7; x < 17; x += 0.5) b.box(0.2, 0.7, 0.1, e * x, 14.65, Z + 0.2, m(0.48), 'f'); }
  const figure = (x: number, y: number, z: number, s: number, g: number, arm: number): void => { b.lathe([[0.62, 0], [0.5, 0.5], [0.3, 1.5], [0.42, 2.1], [0.5, 2.5], [0.16, 2.8]].map(([q, h]) => [q * s, h * s] as [number, number]), 8, m(g, 0xf0ead8), x, y, z); b.lathe([[0, 0], [0.24, 0.12], [0.24, 0.36], [0, 0.52]].map(([q, h]) => [q * s, h * s] as [number, number]), 7, m(g * 1.1, 0xf0ead8), x, y + 2.78 * s, z); if (arm) b.tube([[x + 0.4 * arm * s, y + 2.45 * s, z], [x + 1.05 * arm * s, y + 2.2 * s, z + 0.3], [x + 1.5 * arm * s, y + 2.75 * s, z + 0.5]], 0.13 * s, 5, m(g, 0xf0ead8)); };
  for (const x of [-9, -3.5, 3.5, 9]) figure(x, 15.6 - (Math.abs(x) > 6.5 ? 0.45 : 0), Z + 1, 0.8, 0.62, x > 0 ? -1 : 1);
  b.box(2.4, 1.4, 2, 0, 4.4, Z - 0.6, m(0.45), 'lrtf'); figure(0, 5.1, Z - 0.6, 1.6, 0.8, 1); for (const e of [-1, 1]) figure(e * 3.2, 3.2, Z + 0.3, 1.05, 0.66, e);
  // Rock work: tumbled travertine spreading from the niche into the pool
  for (let i = 0; i < 90; i++) { const t = r(), x = (r() - 0.5) * 2 * (5 + t * 9), z = Z + 0.4 + t * t * 7, hi = (1 - t) * 3.4 * (1 - Math.abs(x) / 22), q = 0.7 + r() * 1.5, u = b.part(x, KERB + hi * r(), z, r() * 6, (r() - 0.5) * 0.7); b.lathe([[q * 0.8, -0.6], [q * 0.7, q * 0.35], [q * 0.25, q * 0.6], [0, q * 0.62]], 5, { c: mul(hex(0xc8b48c), 0.7 + r() * 0.5), cell: CONCRETE, glow: on ? 0.14 + r() * 0.3 : 0.3 }); u(); }
  // Water: falling sheets, two upper shells, and the great pool with its stone lip
  const water: Look = { c: hex(0x22c8c0), glow: on ? 0.72 : 0.5, gloss: 0.95 }, fall: Look = { c: hex(0xbdf4f0), glow: on ? 0.9 : 0.6, sway: 0.04, hang: 'v', cell: RAIL };
  const basin = (cx: number, cz: number, a: number, c: number, y: number, rim: number, n: number): void => { for (let i = 0; i < n; i++) { const t = (i / n) * 6.2832, v = ((i + 1) / n) * 6.2832, P = (q: number, k: number, h: number): RGB => [cx + Math.sin(q) * a * k, h, cz + Math.cos(q) * c * k];
      b.tri([cx, y + rim * 0.7, cz], P(t, 1, y + rim * 0.7), P(v, 1, y + rim * 0.7), { ...water, c: mul(water.c, 0.8 + ((i * 7) % 5) * 0.09) });
      b.quad(P(t, 1.09, y), P(v, 1.09, y), P(v, 1.09, y + rim), P(t, 1.09, y + rim), m(0.4)); b.quad(P(t, 1.09, y + rim), P(v, 1.09, y + rim), P(v, 0.97, y + rim), P(t, 0.97, y + rim), m(0.58)); b.quad(P(v, 0.97, y), P(t, 0.97, y), P(t, 0.97, y + rim), P(v, 0.97, y + rim), m(0.7, 0x8ad8c8)); } };
  basin(0, 4.5, 14, 7, KERB, 0.9, 28); basin(0, 0.4, 4.4, 2.2, 2.4, 0.4, 16); basin(0, -2.4, 2.6, 1.3, 4.2, 0.3, 12);
  F(-2, 2, 2.6, 4.4, -1.05, fall); F(-3.2, 3.2, KERB + 0.6, 2.5, 2.68, fall); for (const e of [-1, 1]) { F(e * 7 - 1, e * 7 + 1, KERB + 0.6, 2.2, 1.2, fall); b.tube([[e * 11, 0.9, 4], [e * 9, 3.4, 4.6], [e * 6.5, 1, 5.5]], [0.07, 0.11, 0.2], 4, { ...fall, cell: undefined }); }
  // Steps down to the water, the railing with its gap, and lamps
  for (let k = 0; k < 3; k++) b.box(36 - k * 2, 0.16, 1.1, 0, KERB + 0.08 + k * 0.16, 14.4 - k * 1.05, { ...m(0.2, 0xb8ac94), cell: CONCRETE }, 'lrtf');
  for (let x = -22; x < 22; x += 3.66) { if (Math.abs(x + 1.83) > 3) flat(b, x, x + 3.66, KERB, KERB + 1.05, l.set - 1.5, { c: [1, 1, 1], cell: RAIL }); b.box(0.16, 1.15, 0.16, x, KERB + 0.57, l.set - 1.5, { c: IRON }, 'lrtfk'); }
  for (const x of [-19, -12, 12, 19]) post(b, x, 13, glow);
  for (const e of [-1, 1]) pine(b, e * 22, -5, 14, r, 0.14);
  if (on) { for (const x of [-9, -3, 3, 9]) glow.push({ p: b.point(x, 1.2, 6), c: [0.25, 1.3, 1.25], size: 4.5 }); for (const x of [-6, 6]) glow.push({ p: b.point(x, 1.5, -1), c: [2, 1.3, 0.6], size: 4 }); glow.push({ p: b.point(0, 9, -5), c: [1.3, 0.9, 0.45], size: 9 }); }
};

/** A church on the skyline: nave block, drum with lit windows, a ribbed dome and its lantern; R is the drum's radius. */
const dome = (b: Bag, x: number, z: number, R: number, base: number, glow: Glow[]): void => {
  const on = hr.lamp > 0, m = (g: number, c = 0xe0d0ae): Look => ({ c: hex(c), glow: on ? g : 0.35 }), lead: Look = { c: hex(0x8aa0ac), glow: on ? 0.34 : 0.35, gloss: 0.4 };
  b.box(R * 3.4, base, R * 2.6, x, base / 2, z, m(0.14, 0xb89468), 'lrtfk');
  b.lathe([[R * 1.08, 0], [R * 1.08, R * 0.18], [R, R * 0.2], [R, R * 0.95], [R * 1.1, R], [R * 1.08, R * 1.1], [R * 0.94, R * 1.14], [R * 0.94, R * 1.34]], 24, j => m(j < 4 ? 0.34 : 0.52), x, base, z);
  for (let i = 0; i < 16; i++) { const a = (i / 16) * 6.2832, u = b.part(x + Math.sin(a) * R * 1.01, base + R * 0.25, z + Math.cos(a) * R * 1.01, a); flat(b, -R * 0.08, R * 0.08, R * 0.08, R * 0.58, 0.05, { c: [1, 0.68, 0.34], glow: on ? 1.1 : 0.2 }); for (const e of [-1, 1]) b.box(R * 0.06, R * 0.68, R * 0.1, e * R * 0.14, R * 0.34, 0.03, m(0.55), 'lrf'); u(); }
  const prof = [[0.95, 0], [0.92, 0.36], [0.8, 0.72], [0.6, 1.02], [0.36, 1.22], [0.18, 1.3]], y = base + R * 1.34;
  b.lathe(prof.map(([q, h]) => [q * R, h * R] as [number, number]), 24, lead, x, y, z);
  for (let i = 0; i < (R > 20 ? 16 : 8); i++) { const a = ((i + 0.5) / (R > 20 ? 16 : 8)) * 6.2832; b.tube(prof.map(([q, h]) => [x + Math.sin(a) * q * R * 1.015, y + h * R, z + Math.cos(a) * q * R * 1.015] as RGB), R * 0.028, 3, m(0.5)); }
  b.lathe([[0.22, 1.28], [0.22, 1.34], [0.14, 1.36], [0.14, 1.62], [0.19, 1.65], [0.06, 1.85], [0.02, 1.96], [0.07, 2.02], [0, 2.1]].map(([q, h]) => [q * R, h * R] as [number, number]), 8, j => (j === 2 || j === 3 ? { c: [1, 0.76, 0.44], glow: on ? 1.8 : 0.3 } : m(0.6)), x, y, z);
  if (on) glow.push({ p: b.point(x, y + R * 1.5, z + R * 0.2), c: [2, 1.4, 0.7], size: R * 0.3 });
};

export const roma: City = {
  house, signs, slow: 'PIANO',
  lot: (b, l, n, glow, r) => (n === 0 ? arena : fountain)(b, l, glow, r),
  far: (b, glow) => {
    const r = seeded(1931); r(); b.origin(0, -40);
    // the great dome down the first straight, two lesser ones off the other sides of the loop, pines round each
    for (const [x, z, R, base] of [[-55, -640, 30, 34], [560, -330, 13, 26], [-330, 210, 12, 24]] as const) { dome(b, x, z, R, base, glow); for (let i = 0; i < 2; i++) { const e = i % 2 ? 1 : -1; pine(b, x + e * (R * 2 + r() * R * 3), z + (r() - 0.3) * R * 3, base * 0.7 + r() * base * 0.6, r, 0.09); } }
  },
};
