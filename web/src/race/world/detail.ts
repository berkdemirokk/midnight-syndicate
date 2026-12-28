/** The small things that say which city this is, at eye height and above: meters and pipes, down pipes, posters and torn bills, junction boxes and
 *  their cables, street name plates (invented streets), satellite dishes, and tanks, chimneys and aerials against the sky. Near version only. */
import { Fronts, type House } from './houses';
import { dish } from './props';
import { KERB, hex, mul, seeded, type Bag, type Cell, type Layout, type Look, type RGB, type Rnd } from './kit';
import type { Pair } from './dress';

/** Four name plates in a free square of the dressing atlas, 128 x 32 each. */
const PLATE: Cell[] = [0, 1, 2, 3].map(i => [1410 / 2048, 1 - (768 + i * 32 + 30) / 1024, 1534 / 2048, 1 - (768 + i * 32 + 2) / 1024]);
const STREETS = { tr: ['İnci Sok.', 'Leylek Sok.', 'Fesleğen Sk.', 'Kandil Cad.'], it: ['Via delle Reti', 'Vico Limone', 'Via del Faro', 'Via dei Remi'], jp: ['柳町二丁目', '月見通り', '椿坂三丁目', '灯町一丁目'] };
export const plates = (c: CanvasRenderingContext2D, land: 'tr' | 'it' | 'jp'): void => { c.save(); c.textAlign = 'center'; c.textBaseline = 'middle';
  const [bg, fg] = land === 'tr' ? ['#16408c', '#ffffff'] : land === 'it' ? ['#e8e2d0', '#2a2620'] : ['#1c6a48', '#ffffff'];
  STREETS[land].forEach((n, i) => { const y = 768 + i * 32; c.fillStyle = bg; c.fillRect(1408, y, 128, 32); c.strokeStyle = fg; c.lineWidth = 2; c.strokeRect(1412, y + 4, 120, 24); c.fillStyle = fg; c.font = `700 19px ${land === 'it' ? 'Georgia,serif' : '"Arial Narrow","Hiragino Sans","Yu Gothic",Arial,sans-serif'}`; c.fillText(n, 1472, y + 17, 112); }); c.restore(); };

const PAPER = [0xd8d0bc, 0xc8a850, 0xa84a3a, 0x46688a, 0xd4d2c8, 0x5a7a62, 0xb08a70].map(hex), GREY: Look = { c: hex(0x9a9e9a), glow: 0.16 }, ZINC: Look = { c: hex(0x6c7276), gloss: 0.5, glow: 0.14 }, BLACK: Look = { c: hex(0x0e0f12) };
const face = (b: Bag, x0: number, x1: number, y0: number, y1: number, z: number, k: Look, uv?: Cell): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k, uv && [0, 0, 1, 1]);
/** A run of cable or thin pipe along the wall, from point to point. */
const run = (b: Bag, pts: [number, number][], t: number, z: number, k: Look): void => { for (let i = 1; i < pts.length; i++) { const [x0, y0] = pts[i - 1], [x1, y1] = pts[i], l = Math.hypot(x1 - x0, y1 - y0) || 1, nx = (-(y1 - y0) / l) * t, ny = ((x1 - x0) / l) * t; b.quad([x0 - nx, y0 - ny, z], [x1 - nx, y1 - ny, z], [x1 + nx, y1 + ny, z], [x0 + nx, y0 + ny, z], k); } };

/** A television aerial: a mast and its bars, thin against the sky. */
export const aerial = (b: Bag, x: number, y: number, z: number, r: Rnd): void => { const k: Look = { c: hex(0x2a2c30) }, h = 1.4 + r() * 1.1; run(b, [[x, y], [x, y + h]], 0.022, z, k); for (let i = 0; i < 3; i++) run(b, [[x - 0.45 + i * 0.07, y + h - i * 0.24], [x + 0.45 - i * 0.07, y + h - i * 0.24]], 0.018, z, k); };
/** A water tank on short legs. */
export const tank = (b: Bag, x: number, y: number, z: number, c: RGB): void => { b.lathe([[0.5, 0.45], [0.52, 1.55], [0, 1.75]], 6, { c, glow: 0.14, gloss: 0.3 }, x, y, z); for (const e of [-0.36, 0.36]) b.box(0.07, 0.5, 0.07, x + e, y + 0.22, z + 0.3, BLACK, 'lrf'); };

/** A paper bill, its picture and two lines of type; now and then torn across. */
const bill = (b: Bag, x: number, y: number, r: Rnd): void => {
  const w = 0.5 + r() * 0.2, h = w * 1.35, c = PAPER[Math.floor(r() * PAPER.length)], torn = r() < 0.35, k: Look = { c: mul(c, 0.85), glow: 0.1 };
  if (torn) { b.quad([x, y + h * (0.2 + r() * 0.35), 0.045], [x + w, y + h * (0.35 + r() * 0.4), 0.045], [x + w, y + h, 0.045], [x, y + h, 0.045], k); face(b, x + w * 0.1, x + w * 0.45, y, y + h * 0.25, 0.04, { c: mul(c, 0.6), glow: 0.08 }); return; }
  face(b, x, x + w, y, y + h, 0.045, k); face(b, x + 0.06, x + w - 0.06, y + h * 0.36, y + h * 0.88, 0.052, { c: mul(PAPER[Math.floor(r() * PAPER.length)], 0.55), glow: 0.09 });
  for (const q of [0.12, 0.23]) face(b, x + 0.08, x + w - 0.08 - r() * 0.15, y + h * q, y + h * q + 0.045, 0.052, { c: mul(c, 0.2) });
};

export const smallThings = (lay: Layout, pick: (s: number) => Pair, houses: House[]): void => {
  const land = lay.place.country, id = lay.t.place, lite = id === 'izmir' || id === 'osaka'; // those two have no triangles to spare
  const open = id === 'tokyo' || id === 'osaka'; // their shop floors are open counters: nothing can hang in front of them
  for (const h of houses) {
    if (h.arcade || h.shato) continue;
    const r = seeded(h.i * 131 + 7); r(); r(); const b = pick(h.s).near; b.stand(h.x, h.z, h.turn, h.s, h.d);
    const w = h.w / 2, flats = h.block && !h.top, edge = flats ? Math.max(0.6, w - 2.8) : w - 0.14 /* a block's corners are rounded */, e = r() < 0.5 ? -1 : 1, top = h.top ?? (h.block ? 0 : Fronts.height(h)), roof = id !== 'kyoto' && id !== 'tokyo' && top > 0;
    // The photographed fronts set their shop floor back; a Balat ground floor is doors and windows nearly edge to edge
    const back = !h.block && h.top === undefined ? -0.35 : 0, cumba = !!lay.place.houses.cumba;
    // Meters by the door and the pipe or conduit that feeds them (not where the shop floor is deeper still: İzmir, Osaka)
    if (r() < 0.75 && !lite) { const undo = b.part(0, 0, back); const x = -e * (edge - 0.42), y = KERB + (open ? 4.1 : 1.15) + r() * 0.3;
      if (land === 'it') { face(b, x - 0.34, x + 0.34, y - 0.06, y + 0.72, 0.035, { c: hex(0x2a2a26) }); b.box(0.56, 0.66, 0.08, x, y + 0.33, 0.05, { c: hex([0x5a6a50, 0x6a5a48, 0x8a8a84][h.i % 3]), glow: 0.16 }, 'lrtf'); run(b, [[x, y + 0.72], [x, y + 2.3]], 0.025, 0.06, ZINC); }
      else { for (let i = 0; i < (cumba ? 1 : 2 + (h.i % 2)); i++) { const m = x + (i - 0.5) * 0.34; b.box(0.28, 0.36, 0.16, m, y + 0.18, 0.09, GREY, 'lrtf'); face(b, m - 0.08, m + 0.08, y + 0.2, y + 0.3, 0.175, { c: hex(0x10141a), gloss: 0.9 }); }
        const pipe: Look = land === 'tr' ? { c: hex(0xc8a018), glow: 0.2, gloss: 0.4 } : ZINC; if (!cumba) run(b, [[x - 0.5, open ? y - 0.6 : KERB], [x - 0.5, y - 0.12], [x + 0.34, y - 0.12], [x + 0.34, y]], 0.028, 0.08, pipe); run(b, [[x - 0.17, y + 0.36], [x - 0.17, y + 1.7], [x + e * 0.5, y + 2.2]], 0.014, 0.05, BLACK); }
      undo(); }
    // Bills pasted on the pier, one over another
    if (r() < 0.45 && !lite && !open && !cumba && id !== 'kyoto') { const undo = b.part(0, 0, back), n = land === 'it' ? 1 : 1 + Math.floor(r() * 3); for (let i = 0; i < n; i++) bill(b, e > 0 ? edge - 0.75 - i * 0.66 : -edge + 0.1 + i * 0.66, KERB + 0.95 + r() * 0.35, r); undo(); }
    // The street's name, high on a corner
    if (h.i % 4 === 1) { const x = e > 0 ? edge - 1.15 : -edge + 0.15, y = KERB + (land === 'jp' ? 2.5 : 3.25); face(b, x, x + 1.04, y, y + 0.28, back + 0.07, { c: [1, 1, 1], cell: PLATE[(h.i >> 2) % 4], glow: 0.45 }, PLATE[0]); }
    if (lite) continue;
    // Down pipe from the gutter to the pavement, on one edge; a junction box with cables running off it
    const high = top || KERB + 9, pipe: Look = land === 'it' ? { c: hex(h.i % 3 ? 0x8a5a40 : 0x5a7a6a), glow: 0.14, gloss: 0.3 } : ZINC;
    if (r() < 0.8) { const x = e * (edge - 0.02); b.tube([[x, KERB, back + 0.08], [x, KERB + 4.5, back + 0.08], [x, KERB + 5, 0.1], [x, high - 0.45, 0.1], [x, high - 0.1, 0.3]], 0.055, 3, pipe); b.box(0.2, 0.22, 0.2, x, high - 0.12, 0.3, pipe, 'lrfb'); if (roof && land !== 'jp') b.box(h.w, 0.1, 0.13, 0, high + 0.02, 0.33, pipe, 'fb'); }
    if (r() < 0.6) { const x = -e * (edge - 0.3), y = KERB + 3.55 + r() * 0.5; b.box(0.34, 0.46, 0.14, x, y, 0.08, GREY, 'lrtfb'); run(b, [[x, y + 0.2], [x, y + 0.75], [x + e * edge * 0.7, y + 0.6 + r() * 0.3], [x + e * edge * 1.6, y + 0.85]], 0.014, 0.06, BLACK); run(b, [[x + 0.08, y + 0.2], [x + 0.08, Math.min(high - 0.3, y + 3 + r() * 3)]], 0.011, 0.055, BLACK); }
    // Vent hoods, a dish
    for (let i = 0; i < 2; i++) if (r() < (land === 'jp' ? 0.6 : 0.25)) { const x = (r() - 0.5) * edge * 1.7, y = KERB + 4.4 + r() * Math.max(1, high - 7); b.box(0.3, 0.26, 0.2, x, y, 0.1, ZINC, 'lrtf'); face(b, x - 0.11, x + 0.11, y - 0.08, y - 0.02, 0.205, BLACK); }
    if (land !== 'jp' && r() < 0.35) dish(b, e * (edge - 0.5), KERB + 5 + r() * Math.max(1, high - 7.5));
    if (!roof) continue;
    // Against the sky: chimneys and their caps, a tank, an aerial or two
    const y = top + 0.1;
    if (r() < 0.6) { const x = (r() - 0.5) * edge * 1.6, c: Look = { c: hex(land === 'it' ? 0xb86a48 : 0x9a8a7c), glow: 0.12 }; b.box(0.36, 1, 0.36, x, y + 0.5, -0.45, c, 'lrf'); b.box(0.5, 0.08, 0.5, x, y + 1.14, -0.45, ZINC, 'lrtfb'); }
    if (r() < (land === 'tr' ? 0.4 : 0.15)) tank(b, (r() - 0.5) * edge, y, -1, hex(land === 'tr' && r() < 0.5 ? 0x3a6a9a : 0xb8bcb8));
    for (let i = 0; i < 2; i++) if (r() < 0.5) aerial(b, (r() - 0.5) * edge * 1.8, y, -0.2 - r() * 0.5, r);
  }
};
