/** Shared parts of the city: track layout constants, seeded random, baked lamp light, and the mesh builder every static object goes through. */
import * as THREE from 'three';
import { PLACES, TUNNEL, type Lot, type Place } from '../place';
import { ROAD, type Track } from '../sim';
import { island, outer, wallAt, type Bypass } from '../bypass';
import { hr } from './hour';

export const H = ROAD / 2, KERB = 0.16;
/** A bend sharp enough for painted kerbs and barriers (1/m). */
export const BEND = 0.0062;
export const LAMP_RGB = [1, 0.58, 0.26] as const, LAMP_I = 15, LAMP_D = H + 1.1, LAMP_Y = 5.4;
export type RGB = readonly [number, number, number];
export type Rnd = () => number;
export const seeded = (s: number): Rnd => () => ((s = (s * 16807) % 2147483647) / 2147483647);
/** sRGB hex to linear, the space every baked colour is in. */
export const hex = (c: number): RGB => new THREE.Color(c).toArray() as [number, number, number];
export const mul = (c: RGB, k: number): RGB => [c[0] * k, c[1] * k, c[2] * k];

/** Lamps stand every SP metres, left and right staggered; SP divides the lap so shaders can find them from the track distance alone. */
export class Layout {
  readonly sp: number; readonly count: number; readonly left: THREE.Vector3[] = []; readonly right: THREE.Vector3[] = [];
  /** This place's data; pavement width, and how far the water reaches along the left side (0: inland). */
  readonly place: Place; readonly walk: number; readonly sea: number;
  /** The race runs the other way round: arrows that show the way point back along s. */
  reverse = false;
  /** Rise of the land at a point (world/hills.ts); not set: flat. */
  rise?: (x: number, z: number) => number;
  constructor(readonly t: Track) {
    this.place = PLACES[t.place]; this.walk = this.place.walk; this.sea = this.place.sea;
    this.count = Math.round(t.length / 26); this.sp = t.length / this.count;
    // the street lamps (dress.ts draws them, the light comes from here); a mountain road has none, a bridge carries its own (see below)
    for (let i = 0; i < this.count; i++) for (const [l, d, o] of [[this.left, -LAMP_D, 6], [this.right, LAMP_D, 6 + this.sp / 2]] as const) { const p = t.at(o + i * this.sp, d), none = this.place.street.wild || this.bridge(o + i * this.sp); l.push(new THREE.Vector3(p.x, none ? -1e4 : LAMP_Y, p.z)); } // a lamp that is not there stays in the list, far under the ground, so the lamps keep their places
  }
  /** The side lane at s on this side, if there is one (src/race/bypass.ts). */
  lane(s: number, side: number): Bypass | undefined { const w = this.t.way(((s % this.t.length) + this.t.length) % this.t.length); return w && w.side === side ? w : undefined; }
  /** Metres from the centre line to the foot of the houses. */
  wall(s: number, side: number): number { const w = this.lane(s, side); return w ? wallAt(w, s) : H + this.walk; }
  /** Would something standing here be in the way of a car in the side lane or its mouths? */
  driven(s: number, d: number): boolean { if (Math.abs(d) > H - 0.01 && this.tunnel(s)) return true; /* nothing of the street stands on a tunnel's footway either */ const e = Math.abs(d), w = e > H - 0.01 ? this.lane(s, Math.sign(d)) : undefined; if (!w || e > outer(w, s) + 0.25) return false; return Math.abs(e - (H + w.near) / 2) > island(w, s) - 0.3; }
  curve(s: number): number { const { k, n, step } = this.t; return k[((Math.floor(s / step) % n) + n) % n]; }
  /** Strongest curvature near s, so a straight is really straight for the whole length of an object and the camera behind it. */
  bend(s: number, r = 14): number { let m = 0; for (let o = -r; o <= r; o += 4) m = Math.max(m, Math.abs(this.curve(s + o))); return m; }
  tunnel(s: number): boolean { const [a, b] = TUNNEL[this.t.place]; return s > a && s < b; }
  lot(s: number, side: number): Lot | undefined { const [a, b] = TUNNEL[this.t.place]; return this.tunnel(s) ? { what: 'tunnel', s: a, len: b - a, side: side > 0 ? 1 : -1, set: 0 } : this.place.lots.find(l => l.side === side && s > l.s && s < l.s + l.len); }
  /** Is there a terrace of shops on this side here? */
  houses(s: number, side: number): boolean { return (!this.sea || side > 0 || (s > this.sea + 12 && s < this.t.length - 45) || s < (this.place.quay ?? 0) - 12) && !this.lot(s, side) && !this.open(s, side); }
  /** What lies beyond this side where nothing is built: water, a drop, forest or rock (place.open). */
  /** Over open water on both sides: the road is on a bridge here, with only a ledge beside it and nothing standing on it. */
  bridge(s: number): boolean { const L = this.t.length, q = ((s % L) + L) % L; return this.open(q, 1) === 'water' && this.open(q, -1) === 'water'; }
  /** The pavement's width at s: the place's own, narrowed to a ledge over a bridge (eased in over 24 m either end). */
  ledge(s: number): number { let k = 0; for (let o = -24; o <= 24; o += 6) k = Math.max(k, this.bridge(s + o) ? 1 - Math.abs(o) / 30 : 0); return this.walk + (1.4 - this.walk) * Math.min(1, k * 1.25); }
  open(s: number, side: number): 'water' | 'drop' | 'forest' | 'rock' | 'park' | undefined { for (const [a, b, sd, what] of this.place.open ?? []) if (sd === Math.sign(side) && s > a && s < b) return what; return undefined; }
  /** Light arriving at a point: night sky, the six nearest lamps, shop windows on that side. */
  light(x: number, y: number, z: number, nx: number, ny: number, nz: number, s: number, d: number, out: number[]): void {
    const sky = 0.55 + 0.45 * ny; let r = 0.036 * sky + 0.030, g = 0.043 * sky + 0.022, b = 0.080 * sky + 0.022;
    for (const [l, o] of [[this.left, 6], [this.right, 6 + this.sp / 2]] as const) { const k = Math.round((s - o) / this.sp); for (let i = k - 1; i <= k + 1; i++) {
      const p = l[((i % this.count) + this.count) % this.count], dx = p.x - x, dy = p.y - y, dz = p.z - z, q = dx * dx + dy * dy + dz * dz, c = (dx * nx + dy * ny + dz * nz) / Math.sqrt(q + 0.01), e = (LAMP_I * Math.max(0, c * 0.8 + 0.2)) / (q + 2.5);
      r += e * LAMP_RGB[0]; g += e * LAMP_RGB[1]; b += e * LAMP_RGB[2]; } }
    const side = d < 0 ? -1 : 1;
    // Wet road throws lamp light back at whatever faces it
    if (y < 4) { const o = this.t.at(s, 0), dx = o.x - x, dz = o.z - z, e = (0.13 * Math.max(0, dx * nx + dz * nz) * Math.exp(-y / 2.5)) / (Math.hypot(dx, dz) + 0.1); r += e; g += e * 0.62; b += e * 0.34; }
    if (this.houses(s, side)) { const p = this.t.at(s, side * this.wall(s, side)), dx = p.x - x, dz = p.z - z, l = Math.hypot(dx, dz) + 0.3, e = 0.75 * Math.exp(-l / 3.2) * Math.max(0, Math.min(1, (5.2 - y) / 2)) * Math.max(0, 0.45 + (0.55 * (dx * nx + dz * nz)) / l); r += e; g += e * 0.6; b += e * 0.28; }
    out[0] = r; out[1] = g; out[2] = b;
  }
}

/** Cell of the dressing atlas: u0, v0, u1, v1. */
export type Cell = readonly [number, number, number, number];
export interface Look { c: RGB; cell?: Cell; glow?: number; gloss?: number; soft?: boolean; leaf?: boolean; sway?: number; hang?: 'u' | 'v'; }
// glow > 0: colour times glow, no baked light; soft: light as if facing up; leaf: light also shines through from behind; sway: metres of wind movement, all of the shape or growing along u (flag) or downwards (hanging edge)

/** Indexed triangles with baked light. Colour is stored as RGB scaled to its maximum plus a square-root exponent in A: high range in four bytes. */
export class Bag {
  readonly p: number[] = []; readonly n: number[] = []; readonly c: number[] = []; readonly t: number[] = []; readonly w: number[] = []; readonly i: number[] = []; readonly a: number[] = [];
  /** Metres each vertex is raised or lowered so that a house stands level on a slope; NaN: it follows the ground. */
  readonly o: number[] = [];
  /** Rise of the land under the house being built: all of it but its foot is held at this one height, so a terrace climbs in steps. Not set: follows the ground. */
  home?: number;
  private readonly m = new THREE.Matrix4(); private readonly v = new THREE.Vector3(); private readonly nv = new THREE.Vector3(); private readonly l = [0, 0, 0]; private s = 0; private d = 0;
  /** Small lights of the object being built: world position, strength, colour. */
  extra: { p: THREE.Vector3; i: number; c: RGB }[] = [];
  constructor(readonly lay: Layout) {}
  get tris(): number { return this.i.length / 3; }
  /** Following shapes are in metres around this spot: -Z along the road, +X to the right of it. */
  at(s: number, d: number, y = 0, rot = 0, scale = 1): this {
    this.home = undefined; const p = this.lay.t.at(s, d); this.s = s; this.d = d; if (this.lay.driven(s, d)) { this.m.makeScale(0, 0, 0).setPosition(p.x, y, p.z); return this; } /* shrunk to a point it is dropped when packed */ this.m.makeRotationY(p.h + rot); if (scale !== 1) this.m.scale(this.v.set(scale, scale, scale)); this.m.setPosition(p.x, y, p.z); return this;
  }
  /** Like at(), for something that stands off the track's own direction. */
  stand(x: number, z: number, turn: number, s: number, d: number, level = true): this { this.s = s; this.d = d; this.home = level ? this.lay.rise?.(x, z) : undefined; this.m.makeRotationY(turn).setPosition(x, 0, z); return this; }
  /** Following shapes are in world coordinates; s and d only tell the light where they are. */
  origin(s: number, d: number): this { this.s = s; this.d = d; this.home = undefined; this.m.identity(); return this; }
  /** Same spot, moved and turned: for parts of one object. */
  part(x: number, y: number, z: number, ry = 0, rz = 0, rx = 0): () => void { const o = this.m.clone(); this.m.multiply(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz)).setPosition(x, y, z)); return () => { this.m.copy(o); }; }
  /** World position of a point of the current object. */
  point(x: number, y: number, z: number): THREE.Vector3 { return new THREE.Vector3(x, y, z).applyMatrix4(this.m); }
  vert(x: number, y: number, z: number, nx: number, ny: number, nz: number, u: number, v: number, k: Look): number {
    const P = this.v.set(x, y, z).applyMatrix4(this.m), N = this.nv.set(nx, ny, nz).transformDirection(this.m), e = this.l;
    // By day and at sunset the vertex keeps its plain colour (the shader lights it); what still burns is stored 8 brighter
    const burns = hr.sun && hr.lamp > 0 && (k.glow ?? 0) >= 0.6;
    if (hr.sun) e[0] = e[1] = e[2] = burns ? Math.min(k.glow!, 3) * hr.lamp : 1; else if (k.glow) e[0] = e[1] = e[2] = k.glow; else if (k.leaf) { this.lay.light(P.x, P.y, P.z, -N.x, -N.y, -N.z, this.s, this.d, e); const [a, f, g] = e; this.lay.light(P.x, P.y, P.z, N.x, N.y, N.z, this.s, this.d, e); e[0] = e[0] * 0.9 + a * 0.55; e[1] = e[1] * 0.95 + f * 0.6; e[2] = e[2] * 0.8 + g * 0.3; } else if (k.soft) { this.lay.light(P.x, P.y, P.z, N.x * 0.5, 0.4 + N.y * 0.5, N.z * 0.5, this.s, this.d, e); } else this.lay.light(P.x, P.y, P.z, N.x, N.y, N.z, this.s, this.d, e);
    if (!k.glow && !hr.sun) for (const x of this.extra) { const dx = x.p.x - P.x, dy = x.p.y - P.y, dz = x.p.z - P.z, q = dx * dx + dy * dy + dz * dz, w = (x.i * Math.max(0, ((dx * N.x + dy * N.y + dz * N.z) / Math.sqrt(q + 0.01)) * 0.8 + 0.2)) / (q + 0.7); for (let j = 0; j < 3; j++) e[j] += w * x.c[j]; }
    const c = k.cell ?? WHITE, r = k.c[0] * e[0], g = k.c[1] * e[1], b = k.c[2] * e[2], m = Math.max(r, g, b, 1e-5);
    this.o.push(this.home === undefined || P.y <= KERB + 0.02 ? NaN : this.home - this.lay.rise!(P.x, P.z)); this.a.push(0); this.p.push(P.x, P.y, P.z); this.n.push(N.x, N.y, N.z, k.gloss ?? 0); this.c.push(r / m, g / m, b / m, Math.sqrt(Math.min(1, (burns ? 8 + Math.min(m, 7.9) : hr.sun ? Math.min(m, 7.8) : m) / 16))); this.t.push(c[0] + (c[2] - c[0]) * u, c[1] + (c[3] - c[1]) * v); this.w.push((k.sway ?? 0) * (k.hang === 'u' ? u : k.hang === 'v' ? 1 - v : 1)); return this.p.length / 3 - 1;
  }
  /** Corners anticlockwise from bottom left as seen from outside; normal from the corners unless given. */
  quad(a: RGB, b: RGB, c: RGB, d: RGB, k: Look, uv: readonly [number, number, number, number] = [0, 0, 1, 1], n?: readonly RGB[]): void {
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2], N: RGB = [uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx], q = (i: number): RGB => n?.[i] ?? N;
    const i0 = this.vert(...a, ...q(0), uv[0], uv[1], k); this.vert(...b, ...q(1), uv[2], uv[1], k); this.vert(...c, ...q(2), uv[2], uv[3], k); this.vert(...d, ...q(3), uv[0], uv[3], k); this.i.push(i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3);
  }
  /** The shade under something that juts out: a dark sheet a finger proud of the wall, solid at the top (y) and gone `drop` below. The shader thins it by coverage: no blending, no second pass. */
  veil(x0: number, x1: number, y: number, z: number, drop: number, a = 1, z1 = z): void { this.quad([x0, y - drop, z], [x1, y - drop, z1], [x1, y, z1], [x0, y, z], { c: [0, 0, 0], glow: 1 }); const v = this.a.length; this.a[v - 1] = this.a[v - 2] = a; this.a[v - 3] = this.a[v - 4] = a * 0.75; }
  tri(a: RGB, b: RGB, c: RGB, k: Look): void { this.quad(a, b, c, c, k); this.i.length -= 3; }
  /** faces: any of l r (sides), t b (top, bottom), f (+Z), k (-Z). */
  box(w: number, h: number, d: number, x: number, y: number, z: number, k: Look, faces = 'lrtfk'): void {
    const X = w / 2, Y = h / 2, Z = d / 2, v = (a: number, b: number, c: number): RGB => [x + a * X, y + b * Y, z + c * Z];
    if (faces.includes('f')) this.quad(v(-1, -1, 1), v(1, -1, 1), v(1, 1, 1), v(-1, 1, 1), k); if (faces.includes('k')) this.quad(v(1, -1, -1), v(-1, -1, -1), v(-1, 1, -1), v(1, 1, -1), k);
    if (faces.includes('r')) this.quad(v(1, -1, 1), v(1, -1, -1), v(1, 1, -1), v(1, 1, 1), k); if (faces.includes('l')) this.quad(v(-1, -1, -1), v(-1, -1, 1), v(-1, 1, 1), v(-1, 1, -1), k);
    if (faces.includes('t')) this.quad(v(-1, 1, 1), v(1, 1, 1), v(1, 1, -1), v(-1, 1, -1), k); if (faces.includes('b')) this.quad(v(-1, -1, -1), v(1, -1, -1), v(1, -1, 1), v(-1, -1, 1), k);
  }
  /** Turned shape: rings of [radius, height] from bottom to top around the Y axis. */
  lathe(rings: readonly (readonly [number, number])[], seg: number, k: Look | ((ring: number) => Look), x = 0, y = 0, z = 0): void {
    const N = seg + 1; let first = 0; rings.forEach(([r, h], j) => { const a = rings[Math.max(0, j - 1)], b = rings[Math.min(rings.length - 1, j + 1)], dr = b[0] - a[0], dh = b[1] - a[1], L = Math.hypot(dr, dh) || 1, look = typeof k === 'function' ? k(j) : k;
      for (let i = 0; i <= seg; i++) { const q = (i / seg) * Math.PI * 2, c = Math.cos(q), s = Math.sin(q), id = this.vert(x + c * r, y + h, z + s * r, (c * dh) / L, -dr / L, (s * dh) / L, i / seg, j / (rings.length - 1), look); if (!i && !j) first = id; if (i && j) { const o = first + j * N + i; this.i.push(o - 1, o, o - N, o - 1, o - N, o - N - 1); } } });
    // A closed end needs no triangle where the radius is zero; the degenerate halves are dropped when packed
  }
  /** Round bar through points. */
  tube(pts: readonly RGB[], rad: number | readonly number[], seg: number, k: Look): void {
    const V = pts.map(q => new THREE.Vector3(...q)), up = new THREE.Vector3(); let base = 0;
    V.forEach((q, j) => { const r = typeof rad === 'number' ? rad : rad[j], dir = V[Math.min(j + 1, V.length - 1)].clone().sub(V[Math.max(j - 1, 0)]).normalize(); up.set(0, 1, 0); if (Math.abs(dir.y) > 0.9) up.set(1, 0, 0); const a = dir.clone().cross(up).normalize(), b = a.clone().cross(dir);
      for (let i = 0; i <= seg; i++) { const f = (i / seg) * Math.PI * 2, c = Math.cos(f), s = Math.sin(f), n: RGB = [a.x * c + b.x * s, a.y * c + b.y * s, a.z * c + b.z * s], id = this.vert(q.x + n[0] * r, q.y + n[1] * r, q.z + n[2] * r, ...n, i / seg, j / (V.length - 1), k); if (!i && !j) base = id; if (i && j) { const o = base + j * (seg + 1) + i; this.i.push(o - seg - 2, o - seg - 1, o, o - seg - 2, o, o - 1); } } });
  }
  /** An exact copy, to be added to on its own. */
  clone(): Bag { const o = new Bag(this.lay); for (const k of ['p', 'n', 'c', 't', 'w', 'i', 'a', 'o'] as const) { const a = this[k], b = o[k]; for (let j = 0; j < a.length; j++) b.push(a[j]); } return o; }
  /** Vertices closer than `cell` become one: a cheap distant or mirrored copy. */
  thin(cell: number): Bag {
    const o = new Bag(this.lay), id = new Map<string, number>(), map: number[] = [], sum: number[] = [], level: number[] = [];
    for (let v = 0; v < this.p.length / 3; v++) {
      const [x, y, z] = [this.p[v * 3], this.p[v * 3 + 1], this.p[v * 3 + 2]], key = this.a[v] ? 'veil' : `${Math.round(x / cell)},${Math.round(y / cell)},${Math.round(z / cell)}`; let j = id.get(key);
      if (j === undefined) { id.set(key, (j = o.p.length / 3)); o.p.push(0, 0, 0); o.n.push(0, 0, 0, 0); o.c.push(...this.c.slice(v * 4, v * 4 + 4)); o.t.push(this.t[v * 2], this.t[v * 2 + 1]); o.w.push(0); o.a.push(0); o.o.push(0); sum.push(0); level.push(0); }
      map.push(j); sum[j]++; if (!Number.isNaN(this.o[v])) { o.o[j] += this.o[v]; level[j]++; } [x, y, z].forEach((q, k) => { o.p[j * 3 + k] += q; o.n[j * 4 + k] += this.n[v * 4 + k]; }); if (this.c[v * 4 + 3] > o.c[j * 4 + 3]) for (let k = 0; k < 4; k++) o.c[j * 4 + k] = this.c[v * 4 + k];
    }
    sum.forEach((q, j) => { o.o[j] = level[j] ? o.o[j] / level[j] : NaN; for (let k = 0; k < 3; k++) o.p[j * 3 + k] /= q; }); const seen = new Set<string>();
    for (let k = 0; k < this.i.length; k += 3) { const a = map[this.i[k]], b = map[this.i[k + 1]], c = map[this.i[k + 2]]; if (a === b || b === c || a === c || [a, b, c].includes(id.get('veil')!)) continue; const key = [a, b, c].sort((x, y) => x - y).join(); if (seen.has(key)) continue; seen.add(key); o.i.push(a, b, c); }
    return o;
  }
  mesh(mat: THREE.Material): THREE.Mesh {
    const N = this.p.length / 3, box = new THREE.Box3().setFromArray(this.p), o = box.getCenter(new THREE.Vector3()), g = new THREE.BufferGeometry(), pos = new Float32Array(N * 3), nrm = new Int8Array(N * 4), gls = new Uint8Array(N * 4), col = new Uint8Array(N * 4), uv = new Float32Array(N * 2), idx: number[] = [];
    for (let v = 0; v < N; v++) { pos[v * 3] = this.p[v * 3] - o.x; pos[v * 3 + 1] = this.p[v * 3 + 1] - o.y; pos[v * 3 + 2] = this.p[v * 3 + 2] - o.z; const L = Math.hypot(this.n[v * 4], this.n[v * 4 + 1], this.n[v * 4 + 2]) || 1; for (let k = 0; k < 3; k++) nrm[v * 4 + k] = Math.round((this.n[v * 4 + k] / L) * 127); gls[v * 4] = Math.round(this.n[v * 4 + 3] * 255); gls[v * 4 + 1] = Math.round(Math.min(1, this.w[v] * 2) * 255); gls[v * 4 + 2] = Math.round(this.a[v] * 255); gls[v * 4 + 3] = levelByte(this.o[v]); for (let k = 0; k < 4; k++) col[v * 4 + k] = Math.round(this.c[v * 4 + k] * 255); uv[v * 2] = this.t[v * 2]; uv[v * 2 + 1] = this.t[v * 2 + 1]; }
    const same = (a: number, b: number): boolean => this.p[a * 3] === this.p[b * 3] && this.p[a * 3 + 1] === this.p[b * 3 + 1] && this.p[a * 3 + 2] === this.p[b * 3 + 2];
    for (let k = 0; k < this.i.length; k += 3) { const [a, b, c] = [this.i[k], this.i[k + 1], this.i[k + 2]]; if (!same(a, b) && !same(b, c) && !same(a, c)) idx.push(a, b, c); }
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.InterleavedBufferAttribute(new THREE.InterleavedBuffer(nrm, 4), 3, 0, true)); g.setAttribute('gloss', new THREE.InterleavedBufferAttribute(new THREE.InterleavedBuffer(gls, 4), 4, 0, true)); g.setAttribute('color', new THREE.BufferAttribute(col, 4, true)); g.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); /* floats: the vegetation cards sit past u = 1 (atlas.ts vegAtlas) */ g.setIndex(new THREE.BufferAttribute(N < 65536 ? new Uint16Array(idx) : new Uint32Array(idx), 1)); g.computeBoundingSphere();
    const m = new THREE.Mesh(g, mat); m.position.copy(o); return m;
  }
}
/** A house's own rise or fall against the land under it, 1/64 m a step; 0: not held level. */
const levelByte = (o: number): number => (Number.isNaN(o) ? 0 : Math.max(1, Math.min(255, Math.round(o * 64) + 128)));
/** The atlas keeps a white square here for plain colours. */
export const WHITE: Cell = [2030 / 2048, 1 - 1010 / 1024, 2032 / 2048, 1 - 1008 / 1024];

/** Loads an image; the caller decides how it becomes a texture. */
export const image = async (u: string): Promise<HTMLImageElement> => { const i = new Image(); i.src = u; await i.decode(); return i; };
/**
 * Draws on a layer of its own and lays that down softened, by shrinking and enlarging it. Not ctx.filter: Safari ignores it, and with a filter set
 * the graphics card blurs every single shape on its own, which hung the driver on the far shore's thousands of houses.
 */
export const softly = (to: CanvasRenderingContext2D, shrink: number, draw: (c: CanvasRenderingContext2D) => void): void => { const { width: w, height: h } = to.canvas, a = canvas(w, h, draw), s = canvas(Math.ceil(w / shrink), Math.ceil(h / shrink), c => { c.imageSmoothingQuality = 'high'; c.drawImage(a, 0, 0, c.canvas.width, c.canvas.height); }); to.imageSmoothingQuality = 'high'; to.drawImage(s, 0, 0, w, h); };
export const canvas = (w: number, h: number, draw: (c: CanvasRenderingContext2D) => void): HTMLCanvasElement => { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d')!); return c; };
