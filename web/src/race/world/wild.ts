/** A road with no town (place.street.wild): conifer forest standing up the slopes and down into the valley, a rock face where the road is cut
 *  into the mountain, a galvanised guard rail over every drop. Built along the lap from place.open; the land itself comes from hills.ts. */
import * as THREE from 'three';
import { BEND, H, hex, seeded, type Layout, type Look, type RGB } from './kit';
import { CYPRESS, FIR, TUFT } from './atlas';
import { hr } from './hour';
import type { Pair } from './dress';
import { inside, straitLands } from './hills';

const BARK: Look = { c: hex(0x4a3828) }, RAIL: Look = { c: hex(0xa9aeb1), gloss: 0.35 }, POST: Look = { c: hex(0x7d8286), gloss: 0.2 };
const NEEDLES: RGB[] = [0x1d3622, 0x24402a, 0x2b4a2c, 0x203a2e, 0x31512f].map(hex);
const STONE: RGB[] = [0x7f7b72, 0x6f6b63, 0x8b867b, 0x5f5c56].map(hex);

/** A fir: a short trunk under two or three crossed cards cut to a fir's ragged silhouette (atlas FIR), each turned its own way so the crown
 *  has depth from every side; a cypress the same with its tight flame (CYPRESS). Far off, two cards. Each tree its own shade; snow (0 to 1)
 *  whitens the boughs high on the mountain; at night the needles catch a little moonlight. Far fewer triangles than modelled tiers. */
const fir = (b: Pair['near'], r: () => number, full: boolean, size: number, snow = 0, town = false): void => {
  const base = NEEDLES[Math.floor(r() * NEEDLES.length)], j = (0.88 + r() * 0.3) * 2.15, g = 0.97 + r() * 0.06;
  const c: RGB = [(base[0] + (0.86 - base[0]) * snow) * j, (base[1] + (0.9 - base[1]) * snow) * j * g, (base[2] + (0.94 - base[2]) * snow) * j];
  const k: Look = { c, cell: town ? CYPRESS : FIR[Math.floor(r() * 2)], glow: hr.sun ? 0 : 0.07 + 0.2 * snow }, W = (town ? 1.55 : 2.9) * size * (0.9 + r() * 0.2), Hh = (town ? 12.5 : 10.6) * size * (0.92 + r() * 0.16);
  if (full) b.box(0.3 * size, 1.2 * size, 0.3 * size, 0, 0.6 * size, 0, BARK, 'lrfk');
  const n = full ? (town ? 2 : 3) : 2, turn = r() * Math.PI;
  for (let i = 0; i < n; i++) { const a = turn + (i / n) * Math.PI, cx = Math.cos(a) * W, sz = Math.sin(a) * W, y0 = full ? 0.15 * size : 0.5 * size;
    b.quad([-cx, y0, sz], [cx, y0, -sz], [cx, y0 + Hh, -sz], [-cx, y0 + Hh, sz], k); }
};

export const wild = (lay: Layout, pick: (s: number) => Pair): void => {
  const t = lay.t, L = t.length, r = seeded(977), edge = H + lay.walk, mountain = !!lay.place.street.wild;
  if (!mountain && !(lay.place.open ?? []).some(o => o[3] === 'forest' || o[3] === 'drop' || o[3] === 'rock')) return;
  const near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 }, snowAt = (x: number, z: number): number => (mountain ? 0.25 * Math.max(0, Math.min(1, ((lay.rise?.(x, z) ?? 0) - 70) / 14)) : 0); // a dusting on the boughs up top
  // Trees in bands back from the road: the nearest band in full, the rest as single cones; in a town only where the place says forest
  for (const sd of [-1, 1]) for (let s0 = 0; s0 < L; s0 += mountain ? 4.5 : 6) {
    const s = s0 + r() * 4, what = lay.open(s, sd); if (!mountain && what !== 'forest' && (what !== 'drop' || lay.t.place === 'galata')) continue; // Galata's terrace keeps its view of the Golden Horn
    const bands: [number, number][] = what === 'forest' ? [[2, 6], [6, 13], [13, 26], [26, 48], [48, 80]] : what === 'drop' ? [[5, 13], [13, 26], [26, 44], [44, 70]] : what === 'rock' ? [[6, 12], [13, 24], [24, 42], [42, 70]] : [[3, 12], [12, 30]];
    bands.forEach(([a, z], k) => { if (r() < (k ? 0.8 : 0.92)) { const d = sd * (edge + a + r() * (z - a)), size = 0.75 + r() * 0.65, seed = Math.floor(r() * 1e6) + 1, p = pick(s), w = t.at(s, d), white = snowAt(w.x, w.z);
      // clear of every leg of the road, and farther still where a hairpin swings the camera out over its inside
      t.near(w.x, w.z, -1, near); const kk = t.k[Math.floor(near.s / t.step) % t.n]; if (Math.abs(near.d) - edge < (Math.abs(kk) > 1 / 45 && kk * near.d > 0 ? 11 : 2.2)) return; // only a hairpin's inside is kept clear
      for (const [b, full] of [[p.near, k === 0 || (mountain && k === 1 && what === 'forest')], [p.far, false]] as const) { const q = seeded(seed); b.at(s, d, 0, q() * 6.28); fir(b, q, full, size, white, !mountain); } } });
  }
  // Grass on the verges: tufts in clumps, a bare earth patch under some, thinning away from the road; near the road only, where the eye is
  const TUFTED: Look = { c: [0.46, 0.62, 0.3], cell: TUFT }, DRY: Look = { c: [0.78, 0.7, 0.42], cell: TUFT }, EARTH: Look = { c: hex(0x4e4232) };
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 1.7) { const what = lay.open(s, sd); if (!mountain && what !== 'forest' && what !== 'drop') continue; if (!mountain && lay.t.place === 'galata') continue;
    const near = r() < 0.5 ? 0.4 + r() * 1.6 : 1.5 + r() * 6, d = sd * (edge + near), p = pick(s), w = 0.4 + r() * 0.5, h = 0.32 + r() * 0.4, look = r() < 0.14 ? DRY : TUFTED, a = r() * Math.PI;
    if (r() < 0.3) { p.near.at(s, d, 0.03, r() * 6.28); p.near.quad([-w * 1.6, 0, -w], [w * 1.6, 0, -w], [w * 1.6, 0, w], [-w * 1.6, 0, w], EARTH); }
    for (let i = 0; i < 2; i++) { const q = a + i * Math.PI / 2, cx = Math.cos(q) * w, sz = Math.sin(q) * w; p.near.at(s, d, 0); p.near.quad([-cx, -0.05, sz], [cx, -0.05, -sz], [cx, h * 2, -sz], [-cx, h * 2, sz], look); } }
  if (!mountain) return;
  // Rock face along the cut: broken slabs of stone leaning back from the verge, each turned its own way, a lower ledge in front now and then
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 2.6 + r() * 1.4) if (lay.open(s, sd) === 'rock') {
    const p = pick(s), pieces = r() < 0.4 ? 2 : 1;
    for (let k = 0; k < pieces; k++) { const h = k ? 1.5 + r() * 3 : 5 + r() * 12, lean = 0.08 + r() * 0.22, c0 = STONE[Math.floor(r() * STONE.length)], tone = 0.8 + r() * 0.4, look: Look = { c: [c0[0] * tone, c0[1] * tone, c0[2] * tone] }, back = k ? 0.6 : 1.2 + r() * 1.6, turn = (r() - 0.5) * 0.7, w = 2 + r() * 2.2, ln = 2.6 + r() * 2.4;
      for (const [b, full] of [[p.near, true], [p.far, false]] as const) { b.at(s, sd * (edge + back), 0, turn); const u = b.part(sd * 1.1, 0, 0, 0, -sd * lean); b.box(w, h, ln, 0, h / 2 - 0.8, 0, look, full ? 'lrtfk' : sd > 0 ? 'lt' : 'rt'); u(); } }
  }
  // Scree at the foot of the cut: broken stones fallen from the face onto the level ground before it, a few pale, most the colour of the rock
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 2.2) if (lay.open(s, sd) === 'rock' && r() < 0.8) { const p = pick(s), z = 0.25 + r() * 0.6, c0 = STONE[Math.floor(r() * STONE.length)], tone = 0.75 + r() * 0.5;
    p.near.at(s + r() * 2, sd * (edge + 0.6 + r() * 4.5), 0, r() * 6.28); p.near.box(z * (1 + r()), z * 0.6, z, 0, z * 0.25, 0, { c: [c0[0] * tone, c0[1] * tone, c0[2] * tone] }, 'lrtfk'); }
  // Guard rail on the drop side: posts every 4 m, one W-beam at bumper height
  for (const sd of [-1, 1]) for (let s = 0; s < L; s += 4) if ((lay.open(s, sd) === 'drop' && lay.open(s + 4, sd) === 'drop') || (lay.open(s, sd) !== 'rock' && lay.curve(s + 2) * sd < -BEND)) { // over the drop, and round the outside of every bend
    const p = pick(s), d = sd * (H + 0.75);
    p.near.at(s, d); p.near.box(0.12, 0.8, 0.12, 0, 0.4, 0, POST, 'lrfk'); p.near.at(s + 2, d); p.near.box(0.07, 0.34, 4.04, -sd * 0.08, 0.62, 0, RAIL, 'lrtb');
    p.far.at(s + 2, d); p.far.box(0.07, 0.34, 4.04, -sd * 0.08, 0.62, 0, RAIL, sd > 0 ? 'l' : 'r');
  }
  const LINE: Look = { c: hex(0xe8e8e2), glow: hr.sun ? 0.15 : 0.5 }, MARK: Look = { c: hex(0xe6e6e0), glow: hr.sun ? 0 : 0.25 }, REFLECT_R: Look = { c: [1, 0.25, 0.12], glow: 1.6 }, REFLECT_W: Look = { c: [1, 0.95, 0.8], glow: 1.6 };
  // So the edge of the road reads at night: a solid white line along each edge, and every 20 m a white marker post with its reflector
  // (red on the right, white on the left, as on mountain roads), which the headlights pick out far ahead
  for (let s = 0; s < L; s += 3) { const q = pick(s + 1.5); for (const sd of [-1, 1]) { const e = sd * (H - 0.5); /* track coordinates: the kerb is at H whatever the road's width */ for (const b of [q.near, q.far]) { b.at(s + 1.5, e); b.box(0.16, 0.02, 3.05, 0, 0.02, 0, LINE, 't'); } } }
  for (const sd of [-1, 1]) for (let s = sd > 0 ? 0 : 10; s < L; s += 20) { const q = pick(s), d = sd * (H + 0.45);
    q.near.at(s, d); q.near.box(0.12, 1.0, 0.12, 0, 0.5, 0, MARK, 'lrfkt'); q.near.box(0.13, 0.16, 0.13, 0, 0.82, 0, sd > 0 ? REFLECT_R : REFLECT_W, 'lrfk');
    q.far.at(s, d); q.far.box(0.12, 1.0, 0.12, 0, 0.5, 0, MARK, 'f'); q.far.box(0.13, 0.16, 0.13, 0, 0.82, 0, sd > 0 ? REFLECT_R : REFLECT_W, 'fk');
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

/** The valley under a mountain road: a town far below, past the hills' grid on the drop side, whitewashed walls and red roofs in the haze by day,
 *  lit windows by night. One draw; it stands on the flat land under the deepest hollow (floor). */
export const valley = (lay: Layout, floor: number): THREE.Mesh => {
  const r = seeded(2207), pos: number[] = [], col: number[] = [], sky = new THREE.Color(0.62, 0.71, 0.84), day = !!hr.sun, c = new THREE.Color();
  const tone = (hexc: number, away: number): number[] => { c.set(hexc); if (day) c.lerp(sky, Math.min(0.55, 0.18 + away / 4000)); else c.multiplyScalar(0.06); return [c.r, c.g, c.b]; };
  const quad = (a: number[], b: number[], d: number[], e: number[], k: number[]): void => { for (const v of [a, b, d, a, d, e]) { pos.push(v[0], v[1], v[2]); col.push(...k); } };
  const house = (x: number, z: number, w: number, dp: number, h: number, turn: number, away: number): void => {
    const cs = Math.cos(turn), sn = Math.sin(turn), P = (u: number, y: number, v: number): number[] => [x + u * cs - v * sn, floor + y, z + u * sn + v * cs], wall = tone([0xe9e1d2, 0xd9c7a8, 0xefe9de, 0xc9b9a0][Math.floor(r() * 4)], away), roof = tone(0x9a4a32, away), lit = [1.0, 0.68, 0.32];
    const X = w / 2, Z = dp / 2;
    for (const [a, b] of [[[-X, -Z], [X, -Z]], [[X, -Z], [X, Z]], [[X, Z], [-X, Z]], [[-X, Z], [-X, -Z]]]) { quad(P(a[0], -2, a[1]), P(b[0], -2, b[1]), P(b[0], h, b[1]), P(a[0], h, a[1]), wall);
      if (!day) for (let y = 2; y < h - 1.5; y += 3) if (r() < 0.7) { const f = 0.25 + r() * 0.5, m = [a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f], o = [(b[0] - a[0]) * 0.05, (b[1] - a[1]) * 0.05], n = [(b[1] - a[1]) * 0.02, -(b[0] - a[0]) * 0.02];
        quad(P(m[0] - o[0] + n[0], y, m[1] - o[1] + n[1]), P(m[0] + o[0] + n[0], y, m[1] + o[1] + n[1]), P(m[0] + o[0] + n[0], y + 1.3, m[1] + o[1] + n[1]), P(m[0] - o[0] + n[0], y + 1.3, m[1] - o[1] + n[1]), lit); } }
    quad(P(-X, h, -Z), P(-X, h, Z), P(0, h + w * 0.35, Z), P(0, h + w * 0.35, -Z), roof); quad(P(X, h, Z), P(X, h, -Z), P(0, h + w * 0.35, -Z), P(0, h + w * 0.35, Z), roof);
  };
  const t = lay.t, cx = (Math.min(...t.x) + Math.max(...t.x)) / 2, cz = (Math.min(...t.z) + Math.max(...t.z)) / 2;
  // Three spreads round the mountain, thinning towards their edges, all well outside the hills' grid
  for (const [ox, oz, rx, rz, n] of [[0, -1250, 900, 380, 220], [-1150, 0, 380, 700, 140], [1250, 100, 380, 650, 120]] as const) for (let i = 0; i < n; i++) {
    const a = r() * Math.PI * 2, q = Math.sqrt(r()), x = cx + ox + Math.cos(a) * rx * q, z = cz + oz + Math.sin(a) * rz * q, away = Math.hypot(x - cx, z - cz);
    house(x, z, 8 + r() * 9, 8 + r() * 7, 5 + r() * (q < 0.4 ? 16 : 8), r() * 0.5 + Math.round(r()) * Math.PI / 2, away);
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeBoundingSphere();
  return new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide }));
};

/** The far shore across the water, seen from a terrace (Galata over the Golden Horn): roofs climbing a low hill and, along its crest, mosques
 *  with their domes and pencil minarets, pale in the haze by day, by night dark with lit windows and the mosques floodlit. One draw.
 *  x: the shoreline (metres, the land lies to the west of it); from z0 to z1 along it. */
export const skyline = (x: number, z0: number, z1: number, haze = 0.62): THREE.Mesh => { // haze: how far the day's air pales it at most (a town across a valley stands clearer than one across the water)
  const r = seeded(1453), pos: number[] = [], col: number[] = [], sky = new THREE.Color(0.66, 0.74, 0.86), day = !!hr.sun, c = new THREE.Color();
  const tone = (hexc: number, away: number, lit = 0): number[] => { c.set(hexc); if (haze < 0.5) c.multiplyScalar(0.62); /* unlit, near-white walls read as a bank of cloud: shade them as a town in the valley's shadow */ if (day) c.lerp(sky, Math.min(haze, 0.3 + away / 5000)); else c.multiplyScalar(0.05 + lit); return [c.r, c.g, c.b]; };
  const tri = (a: number[], b: number[], d: number[], k: number[]): void => { for (const v of [a, b, d]) { pos.push(v[0], v[1], v[2]); col.push(...k); } };
  const quad = (a: number[], b: number[], d: number[], e: number[], k: number[]): void => { tri(a, b, d, k); tri(a, d, e, k); };
  const ground = (px: number): number => Math.max(0, (x - px) * 0.12); // the hill rises back from the water
  const box = (px: number, pz: number, w: number, dp: number, h: number, wall: number[], roof: number[]): void => {
    const y0 = ground(px) - 2, y1 = y0 + 2 + h, X = w / 2, Z = dp / 2, P = (u: number, y: number, v: number): number[] => [px + u, y, pz + v];
    for (const [a, b] of [[[-X, -Z], [X, -Z]], [[X, -Z], [X, Z]], [[X, Z], [-X, Z]], [[-X, Z], [-X, -Z]]]) quad(P(a[0], y0, a[1]), P(b[0], y0, b[1]), P(b[0], y1, b[1]), P(a[0], y1, a[1]), wall);
    quad(P(X, y1, -Z), P(X, y1, Z), P(0, y1 + w * 0.3, Z), P(0, y1 + w * 0.3, -Z), roof); quad(P(-X, y1, Z), P(-X, y1, -Z), P(0, y1 + w * 0.3, -Z), P(0, y1 + w * 0.3, Z), roof);
    if (!day) for (let k = 0; k < 2; k++) if (r() < 0.6) { const v = (r() - 0.5) * dp * 0.7, y = y0 + 3 + r() * Math.max(1, h - 3); quad(P(X + 0.2, y, v - 0.7), P(X + 0.2, y, v + 0.7), P(X + 0.2, y + 1.2, v + 0.7), P(X + 0.2, y + 1.2, v - 0.7), [1, 0.72, 0.38]); }
  };
  /** An n-sided ring of quads from radius ra at height ya to rb at yb round (px, pz). */
  const ring = (px: number, pz: number, ra: number, ya: number, rb: number, yb: number, k: number[], n = 10): void => {
    for (let i = 0; i < n; i++) { const a = (i / n) * Math.PI * 2, b = ((i + 1) / n) * Math.PI * 2; quad([px + Math.cos(a) * ra, ya, pz + Math.sin(a) * ra], [px + Math.cos(b) * ra, ya, pz + Math.sin(b) * ra], [px + Math.cos(b) * rb, yb, pz + Math.sin(b) * rb], [px + Math.cos(a) * rb, yb, pz + Math.sin(a) * rb], k); }
  };
  const mosque = (px: number, pz: number, size: number, away: number): void => {
    const g = ground(px), stone = tone(0xd8d0c0, away, 0.55), lead = tone(0x8a929a, away, 0.3), R = 14 * size, base = g + 16 * size;
    box(px, pz, R * 2.4, R * 2.4, 16 * size, stone, stone);
    for (let k = 0; k < 6; k++) { const f = k / 6, f2 = (k + 1) / 6; ring(px, pz, R * Math.cos(f * Math.PI / 2), base + R * 0.9 * Math.sin(f * Math.PI / 2), R * Math.cos(f2 * Math.PI / 2), base + R * 0.9 * Math.sin(f2 * Math.PI / 2), lead); }
    for (const [ox, oz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]].slice(0, size > 1 ? 4 : 2)) { const mx = px + ox * R * 1.5, mz = pz + oz * R * 1.5, top = g + 52 * size;
      ring(mx, mz, 1.6 * size, g, 1.3 * size, top, stone, 8); ring(mx, mz, 1.3 * size, top, 0, top + 9 * size, lead, 8); }
  };
  for (let z = z0; z < z1; z += 9 + r() * 6) for (let k = 0; k < 7; k++) { const px = x - 25 - k * 38 - r() * 30, away = 600 + k * 40;
    box(px, z + (r() - 0.5) * 6, 8 + r() * 7, 9 + r() * 6, 6 + r() * 9, tone([0xe9e1d2, 0xd9c7a8, 0xefe9de, 0xc9a990, 0xd6b8a0][Math.floor(r() * 5)], away), tone(0x9a4a32, away)); }
  const span = z1 - z0; for (const [f, k, size] of [[0.18, 3.2, 1.25], [0.47, 4.6, 1.5], [0.76, 3.6, 1.1]] as const) mosque(x - 60 - k * 40, z0 + span * f, size, 800);
  const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); geo.computeBoundingSphere();
  return new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, fog: haze >= 0.5 }));
};
