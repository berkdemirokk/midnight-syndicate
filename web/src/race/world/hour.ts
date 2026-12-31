/** The hour of the race: one table of light that every surface reads, and the baked sun shadow of the street. Night has its own shaders and reads only `sun` = false. */
import * as THREE from 'three';
import type { PlaceId, Time } from '../place';

type V = readonly [number, number, number];
const unit = (x: number, y: number, z: number): V => { const l = Math.hypot(x, y, z); return [x / l, y / l, z / l]; };
/**
 * dir: towards the sun. sun, sky, ground: light on a white surface facing it (linear). lamp: share of the night's lamps and windows that burn.
 * wet: share of the night's water. hz: haze per metre. land: ground behind the houses.
 */
const HOURS = {
  night: { sun: false, dir: unit(-0.565, 0.328, -0.757), col: [0, 0, 0] as V, sky: [0, 0, 0] as V, ground: [0, 0, 0] as V, lamp: 1, wet: 1, hz: 0.00175, land: 0x0a0a0d, exposure: 1.15, bloom: 0.42, fog: 0x0c0b14, grade: 0.19 },
  // Low over the far side of the water, ahead and left on the grid: fronts across the street catch it, the sea carries its path
  sunset: { sun: true, dir: unit(-0.80, 0.20, -0.56), col: [2.9, 1.35, 0.45] as V, sky: [0.30, 0.38, 0.58] as V, ground: [0.36, 0.23, 0.16] as V, lamp: 0.8, wet: 0.45, hz: 0.0009, land: 0x2a1c1c, exposure: 1.1, bloom: 0.28, fog: 0x8a4a3c, grade: 0.3 },
  // Mid-morning, from the water and a little ahead on the grid: long enough shade to model the fronts and seat the cars, less fill from the sky
  day: { sun: true, dir: unit(-0.6, 0.56, -0.3), col: [3.75, 2.85, 1.85] as V, sky: [0.3, 0.42, 0.72] as V, ground: [0.36, 0.3, 0.24] as V, lamp: 0, wet: 0.2, hz: 0.0015, land: 0x6a665c, exposure: 0.95, bloom: 0.06, fog: 0x93acc8, grade: 0.44 },
};
export type Hour = (typeof HOURS)[Time] & { time: Time; rain: boolean; snow: boolean };
export let hr: Hour = { ...HOURS.night, time: 'night', rain: false, snow: false };
/** Snow falls only at night here: a colder, paler haze, slush that shines a little less than rain, and the lamps all lit. */
/** Each place's own light and air over the hour: the Bosphorus clear and blue off the water, Balat's warm dusty light between close fronts,
 *  the mountain's thin cold air that lets the valley show far off. Only the haze, the colours of sun, sky and ground and the exposure move. */
const AIR: Partial<Record<PlaceId, Partial<Record<Time, Partial<Omit<Hour, 'time' | 'rain' | 'snow'>>>>>> = {
  // the Bosphorus by day: a lower morning sun for longer shade and modelled fronts, less fill from the sky, a firmer grade
  coast: { day: { hz: 0.0011, dir: unit(-0.62, 0.5, -0.34), col: [3.9, 3.0, 2.0], sky: [0.27, 0.39, 0.7], ground: [0.33, 0.28, 0.22], grade: 0.48 }, sunset: { hz: 0.0008, col: [3.1, 1.4, 0.5] }, night: { hz: 0.0015, fog: 0x0a0d18 } },
  balat: { day: { hz: 0.0019, col: [3.7, 2.6, 1.5], ground: [0.46, 0.34, 0.24], exposure: 0.97 }, sunset: { col: [3.1, 1.3, 0.38], ground: [0.42, 0.24, 0.14] }, night: { hz: 0.0019, fog: 0x120c10 } },
  uludag: { day: { hz: 0.0007, col: [3.3, 2.95, 2.3], sky: [0.30, 0.45, 0.88], ground: [0.30, 0.34, 0.26], exposure: 0.92 }, sunset: { hz: 0.0006, col: [2.7, 1.45, 0.65], sky: [0.26, 0.36, 0.64] }, night: { hz: 0.0012, fog: 0x070a14 } },
};
export const hourOf = (time: Time, rain = false, snow = false, place?: PlaceId): Hour => air(place, snow ? { ...HOURS.night, wet: 0.6, hz: 0.0026, fog: 0x171a22, time: 'night', rain: false, snow: true } : { ...HOURS[time], time, rain, snow: false });
const air = (place: PlaceId | undefined, h: Hour): Hour => (hr = place && !h.snow && !h.rain ? { ...h, ...(AIR[place]?.[h.time] ?? {}) } : h);
export const vec = (v: V): string => `vec3(${v.map(n => n.toFixed(4)).join()})`;

/**
 * Sun shadow as heights: for each half metre of ground, how high the shade of houses (R) and tree crowns (G) reaches. One fetch in any shader, no shadow pass.
 * shMap and shBox are shared uniforms; box is min x, min z, 1 / width, 1 / depth.
 */
const TOP = 32, CELL = 0.75;
export const shMap = { value: new THREE.DataTexture(new Uint8Array(2), 1, 1, THREE.RGFormat) }, shBox = { value: new THREE.Vector4(0, 0, 1e-9, 1e-9) };
shMap.value.needsUpdate = true;
let grid = { x: 0, z: 0, w: 0, h: 0, d: new Uint8Array(0) };
/** House footprint: front centre, turn, half width, depth behind the front, height. */
export interface Block { x: number; z: number; turn: number; half: number; deep: number; high: number; }
export const bakeShadow = (blocks: Block[], leaves: number[], lamps: readonly THREE.Vector3[] = []): void => { // leaves: x, y, z triples
  if (!hr.sun || !blocks.length) return pools(lamps); // a road with no houses (Uludag) casts no house shade
  let x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9; for (const b of blocks) { x0 = Math.min(x0, b.x - 70); x1 = Math.max(x1, b.x + 70); z0 = Math.min(z0, b.z - 70); z1 = Math.max(z1, b.z + 70); }
  const w = Math.ceil((x1 - x0) / CELL), h = Math.ceil((z1 - z0) / CELL), solid = new Float32Array(w * h), leaf = new Float32Array(w * h);
  for (const b of blocks) { const c = Math.cos(b.turn), s = Math.sin(b.turn), R = Math.hypot(b.half, b.deep) + 1;
    for (let j = Math.max(0, Math.floor((b.z - R - z0) / CELL)); j < Math.min(h, (b.z + R - z0) / CELL); j++) for (let i = Math.max(0, Math.floor((b.x - R - x0) / CELL)); i < Math.min(w, (b.x + R - x0) / CELL); i++) {
      const dx = x0 + (i + 0.5) * CELL - b.x, dz = z0 + (j + 0.5) * CELL - b.z, lx = dx * c - dz * s, lz = dx * s + dz * c; if (Math.abs(lx) <= b.half + 0.15 && lz <= 0.1 && lz >= -b.deep) solid[j * w + i] = Math.max(solid[j * w + i], b.high); } }
  for (let k = 0; k < leaves.length; k += 3) { const i = Math.floor((leaves[k] - x0) / CELL), j = Math.floor((leaves[k + 2] - z0) / CELL); if (i >= 0 && j >= 0 && i < w && j < h) leaf[j * w + i] = Math.max(leaf[j * w + i], leaves[k + 1]); }
  const [sx, sy, sz] = hr.dir, flat = Math.hypot(sx, sz), ux = sx / flat, uz = sz / flat, drop = sy / flat, d = new Uint8Array(w * h * 2);
  for (const [c, src] of [solid, leaf].entries()) for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    let top = 0; for (let t = 1.2; t * drop < TOP - top; t += CELL) { const a = Math.round(i + (ux * t) / CELL), b = Math.round(j + (uz * t) / CELL); if (a < 0 || b < 0 || a >= w || b >= h) break; const e = src[b * w + a] - t * drop; if (e > top) top = e; }
    d[(j * w + i) * 2 + c] = Math.min(255, Math.round((top / TOP) * 255));
  }
  grid = { x: x0, z: z0, w, h, d };
  put(x0, z0, w, h, d, CELL);
};
/** At night the same map holds the pools under the street lamps (R: 0 to 1), so walls can be lit where a lamp stands by them. */
const POOL = 1.5, REACH = 9;
const pools = (all: readonly THREE.Vector3[]): void => {
  const lamps = all.filter(p => p.y > -100); if (!lamps.length) return; // lamps that are not there (kit.ts) lie far under the ground
  let x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9; for (const p of lamps) { x0 = Math.min(x0, p.x - REACH); x1 = Math.max(x1, p.x + REACH); z0 = Math.min(z0, p.z - REACH); z1 = Math.max(z1, p.z + REACH); }
  const w = Math.ceil((x1 - x0) / POOL), h = Math.ceil((z1 - z0) / POOL), d = new Uint8Array(w * h * 2);
  for (const p of lamps) for (let j = Math.floor((p.z - REACH - z0) / POOL); j < (p.z + REACH - z0) / POOL; j++) for (let i = Math.floor((p.x - REACH - x0) / POOL); i < (p.x + REACH - x0) / POOL; i++) {
    if (i < 0 || j < 0 || i >= w || j >= h) continue; const q = (x0 + (i + 0.5) * POOL - p.x) ** 2 + (z0 + (j + 0.5) * POOL - p.z) ** 2, v = Math.round(255 * Math.max(0, 1 - q / (REACH * REACH)) ** 2), o = (j * w + i) * 2; if (v > d[o]) d[o] = v; }
  put(x0, z0, w, h, d, POOL);
};
const put = (x: number, z: number, w: number, h: number, d: Uint8Array, cell: number): void => { shMap.value.dispose(); const t = new THREE.DataTexture(d, w, h, THREE.RGFormat); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; shMap.value = t; shBox.value.set(x, z, 1 / (w * cell), 1 / (h * cell)); };
/** The same lookup for things lit from the CPU (people, cars): 1 in the sun, 0 in the shade of a house, part way under leaves. */
export const sunAt = (x: number, y: number, z: number): number => {
  const i = Math.floor((x - grid.x) / CELL), j = Math.floor((z - grid.z) / CELL); if (i < 0 || j < 0 || i >= grid.w || j >= grid.h) return 1;
  const o = (j * grid.w + i) * 2, lit = (h: number): number => Math.min(1, Math.max(0, (y - (h / 255) * TOP + 0.7) / 0.85)); return lit(grid.d[o]) * (0.5 + 0.5 * lit(grid.d[o + 1]));
};
