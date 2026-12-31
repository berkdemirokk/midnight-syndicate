/** Houses of their own for the maps that shared the arched and balconied kits: each street its own height, roof, window rhythm and street floor.
 *  Naples: tall narrow tenements, green shutters, a parapet; Como: villas under hipped tile roofs, wide eaves, behind a stone garden wall,
 *  with gaps of garden between; Rome: flat terracotta fronts in stone frames over a travertine street floor; Nisantasi: glass curtain walls;
 *  Galata: old masonry houses, a stone ground floor, brick or plaster above, and stone stairs climbing between them; Bagdat: blocks of flats set
 *  back behind their gardens, a balcony band on every floor; Yildirim: one- and two-storey houses with tiled roofs behind garden walls.
 *  Origin at the middle of the front, +z towards the street, -z into the block (Bag.stand). All our own, nobody's building. */
import { BRICK, CONCRETE, LOUVRE, TILES } from './atlas';
import type { House } from './houses';
import { KERB, hex, mul, seeded, type Bag, type Look } from './kit';
import { hr } from './hour';

export type Style = 'napoli' | 'como' | 'roma' | 'glass' | 'galata' | 'bagdat' | 'yildirim';

const PAINT: Record<Style, number[]> = {
  napoli: [0xd8b878, 0xc8a464, 0xe0c488, 0xbfa070, 0xd4b47c, 0xcaa86a, 0xb8b0a0, 0xe2cc94], // tufa yellow, one grey in eight; no red: that is Rome's
  como: [0xf0d494, 0xf2e6c8, 0xeeb48a, 0xf0c8b8, 0xe0dcc0, 0xe8a878, 0xf6ecd8, 0xe6cc8e],
  roma: [0xc8704a, 0xd88a5a, 0xb85e3e, 0xe0a070, 0xcc7c50, 0xd49a62, 0xb4643f, 0xe2b07a],
  glass: [0xe8ecee, 0xd8dde2, 0xf2f2ee, 0xc8d0d8],
  galata: [0xe6d8c4, 0xc9bcae, 0xd8a894, 0xb8c0b4, 0xe8c8a0, 0xd0b8b8], // cream, stone grey, old rose, sage: Pera's faded fronts
  bagdat: [0xf0ece2, 0xe6dcc8, 0xd8c8b0, 0xece6dc, 0xc8b8a0],
  yildirim: [0xf0e8d8, 0xe8c8b0, 0xdde6d2, 0xf0e0b0, 0xe2e2e2, 0xe8d0c8],
};
const DARK: Look = { c: hex(0x2a2622) }, GREENS = [0x3d5a3a, 0x2f4a3a, 0x4a5a32].map(hex);

export const townhouse = (b: Bag, h: House, style: Style): void => {
  const r = seeded(7 + h.i * 97); r(); const on = hr.lamp > 0, w = h.w / 2, D = 10;
  const paint = hex(PAINT[style][(h.i * 5 + Math.floor(r() * 3)) % PAINT[style].length]);
  b.stand(h.x, h.z, h.turn, h.s, h.d);
  // where the house stands back from the pavement, everything is drawn that far into the block
  const back = style === 'bagdat' ? -7 : style === 'yildirim' ? -4 : style === 'como' ? -6 : 0;
  const F = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => b.quad([x0, y0, z + back], [x1, y0, z + back], [x1, y1, z + back], [x0, y1, z + back], k);
  const sides = (y0: number, y1: number, k: Look): void => { b.quad([w, y0, back], [w, y0, back - D], [w, y1, back - D], [w, y1, back], k); b.quad([-w, y0, back - D], [-w, y0, back], [-w, y1, back], [-w, y1, back - D], k); };
  const flat = (y: number, k: Look): void => b.quad([-w, y, back], [w, y, back], [w, y, back - D], [-w, y, back - D], k);
  /** A pane: dark glass with the sky a little lighter at its top, or a lit room at night. Plain colours: the atlas panes, stretched to these sizes, broke up into patches. */
  const pane = (x0: number, x1: number, y0: number, y1: number, z: number, lit: boolean): void => { if (lit) { F(x0, x1, y0, y1, z, { c: r() < 0.85 ? [1, 0.78, 0.5] : [0.75, 0.84, 1], glow: 0.55 + r() * 0.4 }); return; } const g = 0.16 + r() * 0.05, m = y0 + (y1 - y0) * 0.62; F(x0, x1, y0, m, z, { c: [g, g + 0.03, g + 0.06], gloss: 0.9 }); F(x0, x1, m, y1, z, { c: [g + 0.1, g + 0.15, g + 0.21], gloss: 0.9 }); };
  /** A hipped roof of tiles over the walls, its eaves reaching e out. */
  const hip = (top: number, rise: number, e: number): void => {
    const t: Look = { c: style === 'yildirim' ? [0.95, 0.72, 0.62] : [1, 1, 1], cell: TILES }, zf = back + e, zb = back - D - e, zm = back - D / 2, x = w + e, inset = Math.min(w * 0.6, D / 2);
    b.quad([-x, top, zf], [x, top, zf], [x - inset, top + rise, zm], [-x + inset, top + rise, zm], t); b.quad([x, top, zb], [-x, top, zb], [-x + inset, top + rise, zm], [x - inset, top + rise, zm], t);
    b.tri([x, top, zf], [x, top, zb], [x - inset, top + rise, zm], t); b.tri([-x, top, zb], [-x, top, zf], [-x + inset, top + rise, zm], t);
    b.quad([-x, top - 0.18, zf], [x, top - 0.18, zf], [x, top, zf], [-x, top, zf], { c: mul(paint, 0.7) });
  };
  /** A garden wall at the pavement with a gate, a few dark shrubs behind it. */
  const garden = (hgt: number, stone: boolean): void => {
    const k: Look = stone ? { c: hex(0xa89c88), cell: CONCRETE } : { c: mul(paint, 0.92) }, gate = (r() - 0.5) * w;
    for (const [x0, x1] of [[-w - 0.4, gate - 0.8], [gate + 0.8, w + 0.4]]) if (x1 > x0) { b.box(x1 - x0, hgt, 0.35, (x0 + x1) / 2, KERB + hgt / 2, -0.3, k, 'lrtf'); b.box(x1 - x0 + 0.1, 0.08, 0.45, (x0 + x1) / 2, KERB + hgt + 0.04, -0.3, { c: mul(k.c, 0.8) }, 'tf'); }
    b.box(1.5, 1.6, 0.06, gate, KERB + 0.8, -0.32, { c: hex(0x2a2a2a) }, 'f');
    for (let x = -w + 1; x < w - 1; x += 2.4 + r() * 2) if (Math.abs(x - gate) > 1.4) { const s = 1.1 + r() * 1.4; b.box(s, s * 1.1, s, x, KERB + hgt + s * 0.3, -1.6 - r() * 1.5, { c: mul(GREENS[Math.floor(r() * 3)], 0.8 + r() * 0.4), leaf: true }, 'lrtf'); }
  };

  if (style === 'como' && r() < 0.32) { garden(1.25, true); h.top = KERB + 1.3; return; } // a garden between the villas: wall, shrubs, sky
  if (style === 'galata' && h.i % 4 === 2) { stairs(b, h, w); return; } // a stair lane climbs the hill between two houses

  const floors = Math.max(1, h.floors), fl = (style === 'glass' ? 3.25 : style === 'bagdat' ? 3 : style === 'yildirim' ? 3 : style === 'roma' ? 3.7 : 3.4) * h.tall;
  const g = style === 'glass' ? 4.6 : style === 'napoli' ? 4.1 : style === 'roma' ? 4.4 : style === 'galata' ? 3.8 : style === 'bagdat' ? 3.2 : 3, yb = KERB + g, top = yb + floors * fl;
  h.top = top; const wall: Look = { c: paint }, side: Look = { c: mul(paint, 0.88) }; // clean plaster or paint, no grime: the old shared walls were one dirty brown

  // ---- the street floor
  if (style === 'glass' || style === 'roma' || style === 'napoli' || style === 'galata') {
    const stone: Look = style === 'roma' ? { c: hex(0xd8ccb0), cell: CONCRETE } : style === 'napoli' ? { c: hex(0x7a7a80) } : style === 'galata' ? { c: hex(0xa8987e) } : { c: hex(0x3a3e44) };
    F(-w, w, KERB, yb, 0, stone); if (style !== 'glass') for (let y = KERB + 0.6; y < yb - 0.2; y += 0.6) F(-w, w, y, y + 0.04, 0.01, { c: mul(stone.c, 0.8) }); // the joints of the stone courses
    const n = Math.max(1, Math.round(h.w / (style === 'glass' ? 5 : 3.4))), U = h.w / n, door = Math.floor(r() * n); h.door = h.s - h.side * (-w + (door + 0.5) * U);
    for (let i = 0; i < n; i++) { const x = -w + (i + 0.5) * U, hw = U / 2 - (style === 'glass' ? 0.15 : 0.45), y1 = KERB + (style === 'glass' ? g - 0.6 : 3.1);
      if (i === door) { F(x - 0.75, x + 0.75, KERB, KERB + 2.6, 0.03, DARK); continue; }
      const y0 = KERB + (style === 'glass' ? 0.1 : 0.5); F(x - hw - 0.12, x + hw + 0.12, y0 - 0.12, y1 + 0.12, 0.02, { c: hex(0x2c2a28) }); // the shop window: a dark frame, the lit shop behind its glass, a lighter band of shelves
      F(x - hw, x + hw, y0, y1, 0.03, { c: [0.92, 0.84, 0.68], glow: on ? 0.95 : 0.42 }); F(x - hw, x + hw, y0 + (y1 - y0) * 0.35, y0 + (y1 - y0) * 0.42, 0.035, { c: [0.6, 0.5, 0.4], glow: on ? 0.5 : 0.2 });
      if (style !== 'glass') b.box(hw * 2 + 0.3, 0.55, 0.12, x, y1 + 0.42, back + 0.08, { c: hex([0x8a2a22, 0x1e4a6a, 0x2a5a32, 0x6a4a1a][(h.i + i) % 4]), glow: on ? 0.4 : 0.12 }, 'lrtf'); // its sign band
      if (on) b.extra.push({ p: b.point(x, KERB + 1.7, back + 1.2), i: 4.5, c: [1, 0.72, 0.4] }); }
    if (style === 'glass') b.box(h.w, 0.3, 1.6, 0, yb - 0.1, back + 0.8, { c: hex(0x24282c) }, 'tfb'); // a slab canopy over the shop glass
  } else {
    F(-w, w, KERB, yb, 0, wall); const x = (r() - 0.5) * (w - 1.2); h.door = h.s - h.side * x; F(x - 0.55, x + 0.55, KERB, KERB + 2.2, 0.03, { c: hex(0x5a3a26) });
  }

  // ---- the floors above
  for (let f = 0; f < floors; f++) {
    const y0 = yb + f * fl, y1 = y0 + fl;
    if (style === 'glass') {
      // a curtain wall: glass in tall panels between thin mullions, a dark band at each floor
      F(-w, w, y0, y0 + 0.55, 0, { c: hex(0x30363c), gloss: 0.4 }); const n = Math.max(2, Math.round(h.w / 1.6)), U = h.w / n;
      for (let i = 0; i < n; i++) { const x = -w + i * U; F(x + 0.05, x + U - 0.05, y0 + 0.55, y1, 0.01, on && r() < 0.4 ? { c: [1, 0.86, 0.64], glow: 0.6 } : { c: [0.36 + 0.05 * r(), 0.48 + 0.05 * r(), 0.58 + 0.04 * r()], gloss: 1 }); }
      continue;
    }
    F(-w, w, y0, y1, 0, { ...wall, c: mul(wall.c, 0.95 + r() * 0.08) });
    const n = style === 'napoli' ? Math.max(1, Math.round(h.w / 2.4)) : style === 'bagdat' ? Math.max(2, Math.round(h.w / 3.2)) : style === 'yildirim' ? Math.max(1, Math.round(h.w / 3)) : Math.max(1, Math.round(h.w / 2.8)), U = h.w / n;
    if (style === 'bagdat') { // the balcony band: a slab out over the gardens, a glass rail, sliding doors behind
      b.box(h.w + 0.2, 0.22, 1.5, 0, y0 + 0.05, back + 0.75, { c: mul(paint, 1.05) }, 'tfb'); F(-w, w, y0 + 0.16, y0 + 1.1, 1.48, { c: [0.7, 0.8, 0.86], glow: 0.12, gloss: 0.8 });
      for (let i = 0; i < n; i++) { const x = -w + (i + 0.5) * U; pane(x - U / 2 + 0.35, x + U / 2 - 0.35, y0 + 0.2, y0 + 2.4, 0.02, on && r() < 0.45); }
      continue;
    }
    for (let i = 0; i < n; i++) {
      const x = -w + (i + 0.5) * U, hw = style === 'napoli' ? 0.45 : style === 'yildirim' ? 0.6 : style === 'galata' ? 0.42 : 0.55, wy = y0 + (style === 'yildirim' ? 0.95 : 0.7), wh = style === 'napoli' ? 2.2 : style === 'yildirim' ? 1.3 : style === 'galata' ? 2.1 : style === 'roma' ? 1.9 : 1.8;
      const pair = style === 'galata';
      for (const o of pair ? [-0.55, 0.55] : [0]) {
        const cx = x + o; F(cx - hw - 0.14, cx + hw + 0.14, wy - 0.12, wy + wh + 0.14, 0.02, style === 'roma' ? { c: hex(0xe8dcc4) } : style === 'galata' ? { c: hex(0xb0a48c) } : { c: mul(paint, 1.12) });
        pane(cx - hw, cx + hw, wy, wy + wh, 0.035, on && r() < 0.42);
        if (style === 'napoli' || style === 'como') { const lv: Look = { c: style === 'napoli' ? [0.6, 0.85, 0.62] : [0.75, 0.62, 0.42], cell: LOUVRE }; if (r() < 0.3) F(cx - hw, cx + hw, wy, wy + wh, 0.05, lv); else for (const e of [-1, 1]) { const a = cx + e * (hw + 0.1), c = a + e * hw * 0.9; F(Math.min(a, c), Math.max(a, c), wy, wy + wh, 0.05, lv); } }
        if (style === 'roma' || style === 'galata') b.box(hw * 2 + 0.5, 0.16, 0.22, cx, wy + wh + 0.22, back + 0.11, style === 'roma' ? { c: hex(0xe8dcc4) } : { c: hex(0x9a8c74) }, 'tfb'); // a stone lintel
        if (style === 'napoli' && r() < 0.35) { b.box(hw * 2 + 0.4, 0.1, 0.6, cx, wy - 0.1, back + 0.3, { c: hex(0x8a8478) }, 'tfb'); F(cx - hw - 0.2, cx + hw + 0.2, wy - 0.1, wy + 0.85, 0.6, { c: [0.2, 0.2, 0.2] }); } // a little iron balcony
      }
    }
    if (style === 'roma' && f === 0) b.box(h.w, 0.2, 0.3, 0, y0, back + 0.15, { c: hex(0xe8dcc4) }, 'tfb');
  }
  if (style === 'galata' && h.i % 3 === 0) { for (let f = 1; f <= floors; f++) F(-w, w, yb + (f - 1) * fl, yb + (f - 1) * fl + 0.3, 0.015, { c: hex(0x8a4a34), cell: BRICK }); } // brick courses

  // ---- sides and roof
  for (let f = 0; f <= floors; f++) { const y0 = f ? yb + (f - 1) * fl : KERB, y1 = f ? y0 + fl : yb; sides(y0, y1, style === 'glass' ? { c: hex(0xc8ccd0), cell: CONCRETE } : side); }
  if (style === 'como' || style === 'yildirim') hip(top, style === 'como' ? 2.4 : 2, style === 'como' ? 1.1 : 0.5);
  else { flat(top, { c: hex(0x4a453f) }); const p = style === 'napoli' ? 1.1 : style === 'glass' ? 0.9 : 0.6; b.box(h.w, p, 0.25, 0, top + p / 2, back - 0.12, style === 'glass' ? { c: hex(0xd0d4d8) } : { ...wall, c: mul(wall.c, 0.85) }, 'lrtfk');
    b.box(h.w + 0.1, 0.22, 0.4, 0, top + 0.05, back + 0.2, style === 'roma' ? { c: hex(0xe8dcc4) } : { c: mul(paint, 0.9) }, 'tfb');
    if (style === 'napoli' && r() < 0.5) b.box(2.4, 2, 2.4, (r() - 0.5) * w, top + 1, back - 5, side, 'lrtf'); }
  if (style === 'yildirim' || style === 'bagdat') garden(style === 'yildirim' ? 1.6 : 0.6, false);
  if (style === 'como') garden(1.25, true);
  b.extra.length = 0;
};

/** A lane of stone steps climbing back from the street between two houses, walled each side, a lamp halfway. */
const stairs = (b: Bag, h: House, w: number): void => {
  const step: Look = { c: hex(0xb8ac94), cell: CONCRETE }, edge: Look = { c: hex(0x8e8270), cell: CONCRETE }, sw = Math.min(3.2, w * 2 - 0.6);
  for (let i = 0; i < 16; i++) { const y = KERB + i * 0.32, z = -i * 0.62; b.box(sw, 0.32, 0.62, 0, y + 0.16, z - 0.31, step, 'tfk'); }
  for (const e of [-1, 1]) b.box(0.5, 6.5, 10.5, e * (sw / 2 + 0.25), KERB + 3.25, -5.2, edge, e < 0 ? 'rtf' : 'ltf');
  h.top = KERB + 6.5;
};
