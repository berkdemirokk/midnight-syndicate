/** A road with no town (place.street.wild): conifer forest standing up the slopes and down into the valley, a rock face where the road is cut
 *  into the mountain, a galvanised guard rail over every drop. Built along the lap from place.open; the land itself comes from hills.ts. */
import { BEND, H, hex, seeded, type Layout, type Look, type RGB } from './kit';
import type { Pair } from './dress';
import { inside, straitLands } from './hills';

const BARK: Look = { c: hex(0x4a3828) }, RAIL: Look = { c: hex(0xa9aeb1), gloss: 0.35 }, POST: Look = { c: hex(0x7d8286), gloss: 0.2 };
const NEEDLES: RGB[] = [0x1d3622, 0x24402a, 0x2b4a2c, 0x203a2e, 0x31512f].map(hex);
const STONE: RGB[] = [0x7f7b72, 0x6f6b63, 0x8b867b, 0x5f5c56].map(hex);

/** A fir: trunk and three tiers of needles; far off, one cone. */
const fir = (b: Pair['near'], r: () => number, full: boolean, size: number): void => {
  const c = NEEDLES[Math.floor(r() * NEEDLES.length)], k: Look = { c }, dark: Look = { c: [c[0] * 0.8, c[1] * 0.8, c[2] * 0.8] };
  if (!full) { b.lathe([[2.1 * size, 0.6 * size], [0, 9.6 * size]], 5, k); return; }
  b.box(0.36 * size, 1.8 * size, 0.36 * size, 0, 0.9 * size, 0, BARK, 'lrfk');
  b.lathe([[2.3 * size, 1.3 * size], [0, 5.6 * size]], 6, dark); b.lathe([[1.75 * size, 3.7 * size], [0, 7.8 * size]], 6, k); b.lathe([[1.15 * size, 6 * size], [0, 9.8 * size]], 6, k);
};

export const wild = (lay: Layout, pick: (s: number) => Pair): void => {
  if (!lay.place.street.wild) return;
  const t = lay.t, L = t.length, r = seeded(977), edge = H + lay.walk;
  // Trees in bands back from the road: the nearest band in full, the rest as single cones
  for (const sd of [-1, 1]) for (let s0 = 0; s0 < L; s0 += 6) {
    const s = s0 + r() * 4, what = lay.open(s, sd), bands: [number, number][] = what === 'forest' ? [[2.5, 9], [9, 22], [22, 44]] : what === 'drop' ? [[5, 13], [13, 26], [26, 44], [44, 70]] : what === 'rock' ? [[13, 24], [24, 42]] : [[3, 12], [12, 30]];
    bands.forEach(([a, z], k) => { if (r() < (k ? 0.75 : 0.85)) { const d = sd * (edge + a + r() * (z - a)), size = 0.75 + r() * 0.65, seed = Math.floor(r() * 1e6) + 1, p = pick(s);
      for (const [b, full] of [[p.near, k === 0], [p.far, false]] as const) { const q = seeded(seed); b.at(s, d, 0, q() * 6.28); fir(b, q, full, size); } } });
  }
  // Rock face along the cut: blocks of stone leaning back from the verge, taller where the mountain is steep
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 2.8) if (lay.open(s, sd) === 'rock') {
    const h = 3.5 + r() * 6.5, lean = 0.12 + r() * 0.15, c = STONE[Math.floor(r() * STONE.length)], look: Look = { c }, p = pick(s);
    for (const [b, full] of [[p.near, true], [p.far, false]] as const) { b.at(s, sd * (edge + 0.9 + r() * 0.6), 0, (r() - 0.5) * 0.25); const u = b.part(sd * 1.1, 0, 0, 0, -sd * lean); b.box(2.2, h, 3.2, 0, h / 2 - 0.4, 0, look, full ? 'lrtfk' : sd > 0 ? 'lt' : 'rt'); u(); }
  }
  // Guard rail on the drop side: posts every 4 m, one W-beam at bumper height
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 4) if ((lay.open(s, sd) === 'drop' && lay.open(s + 4, sd) === 'drop') || (lay.open(s, sd) !== 'rock' && lay.curve(s + 2) * sd < -BEND)) { // over the drop, and round the outside of every bend
    const p = pick(s), d = sd * (H + 0.75);
    p.near.at(s, d); p.near.box(0.12, 0.8, 0.12, 0, 0.4, 0, POST, 'lrfk'); p.near.at(s + 2, d); p.near.box(0.07, 0.34, 4.04, -sd * 0.08, 0.62, 0, RAIL, 'lrtb');
    p.far.at(s + 2, d); p.far.box(0.07, 0.34, 4.04, -sd * 0.08, 0.62, 0, RAIL, sd > 0 ? 'l' : 'r');
  }
};

const PAINT: RGB[] = [0xb8463a, 0xd09a3c, 0x5f8f5a, 0x4f7aa8, 0x8a5a9a, 0xe0c25a, 0xd88a8a, 0xe8e0d0, 0xc26a3a].map(hex), ROOF: Look = { c: hex(0x7a3a2a) }, GLASS: Look = { c: hex(0x262a31), gloss: 0.4 }, EAVE: Look = { c: hex(0x3a2a22) };

/** The hillside behind the street fronts, filled with plain painted houses on the slope: from the road one sees roofs stepping up the hill. */
export const terraces = (lay: Layout, pick: (s: number) => Pair): void => {
  const reach = lay.place.street.terraces; if (!reach) return;
  const t = lay.t, lands = straitLands(t), r = seeded(1213), near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 }, x0 = Math.min(...t.x) - reach, x1 = Math.max(...t.x) + reach, z0 = Math.min(...t.z) - reach, z1 = Math.max(...t.z) + reach;
  for (let z = z0; z <= z1; z += 10) for (let x = x0; x <= x1; x += 10) {
    const px = x + (r() - 0.5) * 3, pz = z + (r() - 0.5) * 3; t.near(px, pz, -1, near); const back = Math.abs(near.d) - H - lay.walk;
    if (back < (lay.houses(near.s, Math.sign(near.d)) ? 11 : 4) || back > reach || (lands.length && !lands.some(p => inside(p, px, pz))) || r() < 0.12) continue;
    const p = t.at(near.s, 0), w = 6 + r() * 2.5, deep = 7 + r() * 2, high = 3 * (2 + Math.floor(r() * 3)), turn = p.h + (r() - 0.5) * 0.2, wall: Look = { c: PAINT[Math.floor(r() * PAINT.length)] }, b = pick(near.s);
    for (const [bag, full] of [[b.near, true], [b.far, false]] as const) { bag.stand(px, pz, turn, near.s, near.d); bag.box(w, high, deep, 0, high / 2 - 1, 0, wall, full ? 'lrfk' : 'lrfk'); bag.box(w + 0.6, 0.5, deep + 0.6, 0, high - 0.75, 0, EAVE, 'lrfkb'); bag.box(w + 0.2, 1.4, deep * 0.6, 0, high + 0.2, 0, ROOF, full ? 'lrfkt' : 'lrt');
      if (full) for (let y = 1.2; y < high - 1.5; y += 3) bag.box(w + 0.08, 1.2, 1.1, 0, y, (r() - 0.5) * deep * 0.4, GLASS, 'lr'); }
  }
};
