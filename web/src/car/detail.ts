/**
 * The detail kit every car shares: mirrors, door handles, fuel flap, wipers, window trim, small lamps, and the dressing of tyres and calipers.
 * Parts are placed on the car as built: rays against the finished body, so warped bumpers and lamp pockets are followed and nothing floats.
 * Points are design space (s back from the nose, y up, z out to the left side). Offline only: the game loads the baked result.
 */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { Kit, Mat } from './design';
import type { V3 } from './surface';
import type { P2 } from './field';
import type { WheelParts } from './wheel';

export interface Detail {
  /** Door mirrors: shape of the housing; foot: where the arm leaves the body, by default the front corner of the door glass. None: the car keeps its own. */
  mirror?: { shape: 'wing' | 'wedge' | 'cup'; foot?: [s: number, y: number] };
  handles?: [s: number, y: number][];
  wipers?: 1 | 2; // parked along the foot of the screen, which is found on the car; washer nozzles and the cowl come with them
  fuel?: [s: number, y: number, r: number]; // left side only
  aerial?: number; // shark fin on the roof at this s
  repeater?: [s: number, y: number];
  towEye?: [z: number, y: number];
  reflector?: [z0: number, z1: number, y: number]; // on the tail
  /** Projector barrels set into the head lamps: centre and half sizes in the front view. */
  pods?: [z: number, y: number, rz: number, ry: number][];
  crease?: P2[]; // a pressed character line along the flank (s, y): one lip catches the sky, the other falls in shade
  skirt?: [s0: number, s1: number, y: number]; // black blade along the sill between the arches
  number?: [s: number, y: number]; // racing number on the door: an 8, which reads the same on both sides
}

export type View = 'side' | 'front' | 'rear' | 'top';
interface Hit { p: V3; n: V3; m: Mat }

/** Finds the outermost point of the finished car along a view: side (s, y), front and rear (z, y), top (s, z). */
export const sampler = (bag: Map<Mat, THREE.BufferGeometry[]>, mid: number): ((view: View, a: number, b: number) => Hit | undefined) => {
  const tris: { P: number[]; N: number[]; m: Mat }[] = [];
  for (const [m, list] of bag) {
    if (m === 'cabin' || m === 'hide' || m === 'seat' || m === 'line') continue;
    for (const g of list) {
      const P = g.getAttribute('position'), N = g.getAttribute('normal'), I = g.index;
      for (let t = 0, n = I ? I.count : P.count; t < n; t += 3) {
        const i = [0, 1, 2].map(k => (I ? I.getX(t + k) : t + k));
        tris.push({ m, P: i.flatMap(j => [P.getZ(j) + mid, P.getY(j), P.getX(j)]), N: i.flatMap(j => [N.getZ(j), N.getY(j), N.getX(j)]) });
      }
    }
  }
  // per view: which design axes are (a, b), which is depth, and which way is outwards
  const AX: Record<View, [number, number, number, number]> = { side: [0, 1, 2, 1], front: [2, 1, 0, -1], rear: [2, 1, 0, 1], top: [0, 2, 1, 1] };
  const CELL = 0.05, grids = new Map<View, Map<number, number[]>>(), key = (i: number, j: number): number => i * 4096 + j;
  const grid = (view: View): Map<number, number[]> => {
    let g = grids.get(view); if (g) return g; grids.set(view, g = new Map());
    const [ia, ib] = AX[view];
    tris.forEach((t, n) => {
      const a = [t.P[ia], t.P[ia + 3], t.P[ia + 6]], b = [t.P[ib], t.P[ib + 3], t.P[ib + 6]];
      for (let i = Math.floor(Math.min(...a) / CELL); i <= Math.floor(Math.max(...a) / CELL); i++) for (let j = Math.floor(Math.min(...b) / CELL); j <= Math.floor(Math.max(...b) / CELL); j++) {
        const k = key(i, j), l = g!.get(k); if (l) l.push(n); else g!.set(k, [n]);
      }
    });
    return g;
  };
  return (view, a, b) => {
    const [ia, ib, id, out] = AX[view];
    let best = -Infinity, hit: Hit | undefined;
    for (const n of grid(view).get(key(Math.floor(a / CELL), Math.floor(b / CELL))) ?? []) {
      const { P, N, m } = tris[n], ax = P[ia], ay = P[ib], bx = P[ia + 3], by = P[ib + 3], cx = P[ia + 6], cy = P[ib + 6];
      const d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy); if (Math.abs(d) < 1e-10) continue;
      const u = ((by - cy) * (a - cx) + (cx - bx) * (b - cy)) / d, v = ((cy - ay) * (a - cx) + (ax - cx) * (b - cy)) / d, w = 1 - u - v;
      if (u < -1e-4 || v < -1e-4 || w < -1e-4) continue;
      const at = (A: number[], k: number): number => u * A[k] + v * A[k + 3] + w * A[k + 6], depth = out * at(P, id);
      if (depth <= best) continue; best = depth;
      const nn: V3 = [at(N, 0), at(N, 1), at(N, 2)], l = (Math.hypot(...nn) || 1) * (nn[id] * out < 0 ? -1 : 1);
      hit = { p: [at(P, 0), at(P, 1), at(P, 2)], n: [nn[0] / l, nn[1] / l, nn[2] / l], m };
    }
    return hit;
  };
};

const add = (a: V3, b: V3, k = 1): V3 => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k];
const sub = (a: V3, b: V3): V3 => add(a, b, -1);
const cross = (a: V3, b: V3): V3 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = (a: V3): V3 => { const l = Math.hypot(...a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
const dot = (a: V3, b: V3): number => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

const round = (c: P2, a: number, b: number, n: number): P2[] => Array.from({ length: n }, (_, i): P2 => [c[0] + a * Math.cos((i / n) * Math.PI * 2), c[1] + b * Math.sin((i / n) * Math.PI * 2)]);

export function detail(k: Kit, d: Detail, bag: Map<Mat, THREE.BufferGeometry[]>): void {
  const { put, w, q } = k, hero = q === 'hero', far = q === 'far', find = sampler(bag, k.mid);
  const need = (view: View, a: number, b: number): Hit => { const h = find(view, a, b); if (!h) throw new Error(`detail: nothing at ${view} ${a.toFixed(3)}, ${b.toFixed(3)}`); return h; };

  /** Triangles given in design space, each turned to face along the wanted direction. */
  const soup = (m: Mat, tri: [V3, V3, V3, V3][], both: boolean, smooth?: V3[][]): void => {
    const pos: number[] = [], nrm: number[] = [];
    tri.forEach(([a, b, c, out], i) => {
      const flip = dot(cross(sub(b, a), sub(c, a)), out) > 0; // design (s, y, z) to world (z, y, s) mirrors the winding
      const v = flip ? [a, c, b] : [a, b, c], ns = smooth ? (flip ? [smooth[i][0], smooth[i][2], smooth[i][1]] : smooth[i]) : [out, out, out];
      for (let j = 0; j < 3; j++) { pos.push(...w(v[j]).toArray()); nrm.push(ns[j][2], ns[j][1], ns[j][0]); }
    });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nrm, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((pos.length / 3) * 2), 2)); g.setIndex([...Array(pos.length / 3).keys()]); put(m, g, both);
  };
  /** A skin over rings of points; open: the rings are arcs, not loops. Normals are smooth and face away from each ring's middle. */
  const skin = (m: Mat, rings: V3[][], both = true, open = false): void => {
    const R = rings.length, M = rings[0].length, J = open ? M - 1 : M;
    const mid = rings.map(r => r.reduce((a, p) => add(a, p, 1 / M), [0, 0, 0] as V3));
    const nrm = rings.map((r, i) => r.map((p, j): V3 => {
      const along = sub(rings[Math.min(i + 1, R - 1)][j], rings[Math.max(i - 1, 0)][j]), round = sub(r[open ? Math.min(j + 1, M - 1) : (j + 1) % M], r[open ? Math.max(j - 1, 0) : (j + M - 1) % M]);
      const n = unit(cross(along, round)); return dot(n, sub(p, mid[i])) < 0 ? [-n[0], -n[1], -n[2]] : n;
    }));
    const tri: [V3, V3, V3, V3][] = [], ns: V3[][] = [];
    for (let i = 0; i < R - 1; i++) for (let j = 0; j < J; j++) {
      const n = (j + 1) % M;
      for (const t of [[[i, j], [i, n], [i + 1, j]], [[i, n], [i + 1, n], [i + 1, j]]]) {
        const [a, b, c] = t.map(([x, y]) => rings[x][y]), vn = t.map(([x, y]) => nrm[x][y]);
        const f = unit(cross(sub(b, a), sub(c, a))), o = add(add(vn[0], vn[1]), vn[2]);
        tri.push([a, b, c, dot(f, o) < 0 ? [-f[0], -f[1], -f[2]] : f]); ns.push(vn);
      }
    }
    soup(m, tri, both, ns);
  };
  const fan = (m: Mat, loop: V3[], c: V3, out: V3, both = true): void => soup(m, loop.map((p, j) => [c, p, loop[(j + 1) % loop.length], out]), both);
  const rod = (m: Mat, pts: V3[], r: number, both: boolean, closed = false, sides = hero ? 6 : 4): void => {
    const g = new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(w), closed, 'catmullrom', 0.2), Math.max(2, (pts.length - 1) * (hero ? 2 : 1)), r, sides, closed);
    put(m, g, both);
  };
  /** Points every `step` along a view outline, laid on the car. */
  const walk = (view: View, pts: P2[], step: number, closed = false): Hit[] => {
    const list = closed ? [...pts, pts[0]] : pts, out: Hit[] = [];
    list.slice(1).forEach((b, i) => {
      const a = list[i], n = Math.max(1, Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / step));
      for (let j = i ? 1 : 0; j <= n; j++) { const h = find(view, a[0] + ((b[0] - a[0]) * j) / n, a[1] + ((b[1] - a[1]) * j) / n); if (h) out.push(h); }
    });
    return out;
  };
  /** A flat band lying on the car. lean tilts its normal to one side, which makes it read as the lit or shaded lip of a groove. */
  const band = (m: Mat, hits: Hit[], from: number, to: number, lift: number, both: boolean, lean = 0): void => {
    const rows = hits.map((h, i) => { const t = sub(hits[Math.min(i + 1, hits.length - 1)].p, hits[Math.max(i - 1, 0)].p), side = unit(cross(t, h.n)); return { a: add(add(h.p, side, from), h.n, lift), b: add(add(h.p, side, to), h.n, lift), n: unit(add(h.n, side, lean)) }; });
    soup(m, rows.slice(1).flatMap((c, i): [V3, V3, V3, V3][] => { const p = rows[i]; return [[p.a, p.b, c.a, c.n], [p.b, c.b, c.a, c.n]]; }), both);
  };
  /** A rounded slab standing on the car: face at `lift`, its edge walls running back into the skin. */
  const slab = (m: Mat, view: View, c: P2, ra: number, rb: number, lift: number, both: boolean, power = 4, side: Mat = m): void => {
    const N = hero ? 18 : 10, centre = need(view, c[0], c[1]);
    const ring = (s: number): Hit[] => Array.from({ length: N }, (_, i) => {
      const t = (i / N) * Math.PI * 2, x = Math.cos(t), y = Math.sin(t);
      return find(view, c[0] + s * ra * Math.sign(x) * Math.abs(x) ** (2 / power), c[1] + s * rb * Math.sign(y) * Math.abs(y) ** (2 / power)) ?? centre;
    });
    const outer = ring(1), half = ring(0.55), up = (h: Hit, l = lift): V3 => add(h.p, h.n, l), tri: [V3, V3, V3, V3][] = [], walls: [V3, V3, V3, V3][] = [];
    for (let i = 0; i < N; i++) {
      const j = (i + 1) % N;
      tri.push([up(centre), up(half[i]), up(half[j]), centre.n], [up(half[i]), up(outer[i]), up(outer[j]), outer[i].n], [up(half[i]), up(outer[j]), up(half[j]), half[j].n]);
      const out = unit(sub(add(outer[i].p, outer[j].p), add(centre.p, centre.p)));
      walls.push([up(outer[i]), up(outer[i], -0.004), up(outer[j]), out], [up(outer[i], -0.004), up(outer[j], -0.004), up(outer[j]), out]);
    }
    soup(m, tri, both); soup(side, walls, both);
  };
  const dome = (m: Mat, at: V3, r: number, h: number, up: V3, both: boolean): void => {
    const a = unit(cross(up, Math.abs(up[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), b = unit(cross(up, a)), M = hero ? 10 : 6;
    skin(m, [0, 0.6, 0.93].map(t => Array.from({ length: M }, (_, i): V3 => { const q_ = (i / M) * Math.PI * 2, rr = r * Math.sqrt(1 - t * t); return add(add(add(at, a, rr * Math.cos(q_)), b, rr * Math.sin(q_)), up, h * t); })), both);
    fan(m, Array.from({ length: M }, (_, i): V3 => { const q_ = (i / M) * Math.PI * 2, rr = r * 0.37; return add(add(add(at, a, rr * Math.cos(q_)), b, rr * Math.sin(q_)), up, h * 0.93); }), add(at, up, h), up, both);
  };

  // ---------- door mirrors
  const mirror = (cfg: NonNullable<Detail['mirror']>): void => {
    let foot = cfg.foot;
    if (!foot) { // the front lower corner of the door glass: the first side-facing pane met walking back from the screen
      for (let s = 1.2; !foot && s < 3.2; s += 0.02) for (let y = 0.7; y < 1.3; y += 0.01) { const h = find('side', s, y); if (h?.m === 'glass' && h.n[2] > 0.5) { foot = [s + 0.05, y - 0.035]; break; } }
      if (!foot) throw new Error('detail: no door glass for the mirror');
    }
    const root = need('side', foot[0], foot[1]);
    const S = { wing: { W: 0.108, H: 0.062, D: 0.12, p: 2.7, taper: 0.16, sweep: 0.018, rise: 0.006 }, wedge: { W: 0.11, H: 0.052, D: 0.125, p: 3.8, taper: 0.38, sweep: 0.03, rise: 0.012 }, cup: { W: 0.098, H: 0.064, D: 0.135, p: 2.2, taper: 0.08, sweep: 0.01, rise: 0 } }[cfg.shape];
    const c: V3 = [root.p[0] + 0.065, root.p[1] + 0.09, root.p[2] + S.W + 0.018];
    const M = far ? 8 : hero ? 28 : 14, ts = far ? [0.03, 0.35, 1] : hero ? [0, 0.025, 0.09, 0.2, 0.34, 0.5, 0.68, 0.85, 1] : [0.02, 0.18, 0.45, 1];
    const at = (t: number, th: number, scale = 1, back = 0): V3 => {
      const grow = (t < 0.7 ? Math.sqrt(Math.max(0, 1 - (1 - t / 0.7) ** 2)) * 0.96 + 0.04 : 1) * scale, x = Math.cos(th), y = Math.sin(th);
      const z = Math.sign(x) * Math.abs(x) ** (2 / S.p) * S.W * grow, out = z / S.W, tall = S.H * (1 - S.taper * Math.max(0, out));
      return [c[0] + S.D * (t - 0.5) + S.sweep * out + back, c[1] + Math.sign(y) * Math.abs(y) ** (2 / S.p) * tall * grow + S.rise * out, c[2] + z];
    };
    const loop = (t: number, scale = 1, back = 0): V3[] => Array.from({ length: M }, (_, i) => at(t, (i / M) * Math.PI * 2, scale, back));
    // painted upper shell over a dark lower half
    const from = -Math.PI * 0.09, to = Math.PI * 1.09, arc = (a: number, b: number, n: number): V3[][] => ts.map(t => Array.from({ length: n + 1 }, (_, i) => at(t, a + ((b - a) * i) / n)));
    skin('paint', arc(from, to, Math.round(M * 0.6)), true, true); skin('gloss', arc(to, from + Math.PI * 2, Math.round(M * 0.4)), true, true);
    if (!far) fan('gloss', loop(ts[0]), at(ts[0], 0, 0), [-1, 0, 0]);
    if (far) fan('gloss', loop(1), [c[0] + S.D / 2, c[1], c[2]], [1, 0, 0]);
    else { // rim, step in, mirror face
      skin('gloss', [loop(1), loop(1, 0.87), loop(1, 0.85, -0.009)]);
      fan('gloss', loop(1, 0.85, -0.009), [c[0] + S.D / 2 - 0.009, c[1], c[2]], [1, 0, 0]);
    }
    // the arm: an aerofoil blade from a pad on the body up into the inner lower corner of the housing
    const sec = (o: V3, chord: number, thick: number): V3[] => ([[-0.5, 0], [-0.3, 0.5], [0.15, 0.42], [0.5, 0.06], [0.5, -0.06], [0.15, -0.42], [-0.3, -0.5]] as P2[]).map(([u, v]): V3 => [o[0] + u * chord, o[1] + v * thick + u * chord * 0.14, o[2]]);
    const tip: V3 = [c[0] + 0.005, c[1] - S.H * 0.55, c[2] - S.W * 0.62], sunk = add(root.p, root.n, -0.012), pad = add(root.p, root.n, 0.012), mix = (t: number): V3 => add(pad, sub(tip, pad), t);
    skin(far ? 'paint' : 'gloss', far ? [sec(sunk, 0.11, 0.03), sec(tip, 0.06, 0.02)] : [sec(sunk, 0.145, 0.046), sec(pad, 0.12, 0.036), sec(mix(0.45), 0.092, 0.032), sec(tip, 0.08, 0.03)]);
    if (!far) rod('lens', [-0.012, 0.022, 0.056, 0.082, 0.098].map((z): V3 => { // the indicator: a thin strip across the nose of the housing
      const y = 0.004, grow = Math.min(0.995, (Math.abs(z / S.W) ** S.p + Math.abs(y / S.H) ** S.p) ** (1 / S.p)), t = 0.7 * (1 - Math.sqrt(1 - Math.max(0, (grow - 0.04) / 0.96) ** 2));
      return [c[0] + S.D * (t - 0.5) + S.sweep * (z / S.W) - 0.0015, c[1] + y + S.rise * (z / S.W), c[2] + z];
    }), 0.0045, true);
  };
  if (d.mirror) mirror(d.mirror);
  // the painted number: also on the far model, or it would vanish a few lengths ahead
  if (d.number) { const [s, y] = d.number; for (const [dy, r] of [[0.055, 0.045], [-0.05, 0.055]]) band('trim', walk('side', round([s, y + dy], r, r, far ? 9 : 20), far ? 0.09 : 0.03, true), -0.013, 0.013, 0.004, true); }
  if (far) return;

  if (d.crease) { const h = walk('side', d.crease, 0.06); band('paint', h, 0, 0.014, 0.0025, true, 0.9); band('paint', h, -0.014, 0, 0.0025, true, -0.9); }
  if (d.skirt) { const [a, b, y] = d.skirt, h = walk('side', [[a, y], [b, y]], 0.08); band('gloss', h, -0.034, 0.034, 0.006, true); band('chrome', h, 0.034, 0.041, 0.007, true, 0.8); }
  // ---------- flush door handles: a dark pocket with a painted bar in it
  for (const [s, y] of d.handles ?? []) { slab('gloss', 'side', [s, y], 0.098, 0.026, 0.0022, true, 3); slab('paint', 'side', [s - 0.008, y + 0.003], 0.076, 0.0125, 0.008, true, 4); }
  if (d.fuel) { // on the left side only, as a car has it
    const [s, y, r] = d.fuel, hits = walk('side', round([s, y], r, r, hero ? 32 : 16), 0.05, true);
    const half = hero ? 0.0035 : 0.0045;
    band('line', hits, -half, half, 0.0018, false);
    if (hero) { band('paint', hits, half, half + 0.005, 0.0018, false, 0.7); band('paint', hits, -half - 0.005, -half, 0.0018, false, -0.7); }
  }
  for (const [s, y] of [d.repeater].filter(Boolean) as P2[]) { slab('lens', 'side', [s, y], 0.036, 0.009, 0.006, true, 3, 'gloss'); }
  if (d.aerial) { // a shark fin, its foot sunk into the roof
    const S = d.aerial, rings = [[0, 0.002, 0.004], [0.04, 0.016, 0.018], [0.1, 0.022, 0.036], [0.145, 0.019, 0.052], [0.165, 0.011, 0.042], [0.172, 0.003, 0.012]].map(([ds, wd, ht]): V3[] => {
      const y = need('top', S + ds, 0).p[1];
      return [[S + ds, y - 0.008, -wd], [S + ds, y + ht * 0.6, -wd * 0.55], [S + ds, y + ht, 0], [S + ds, y + ht * 0.6, wd * 0.55], [S + ds, y - 0.008, wd]];
    });
    skin('paint', rings, false, true);
  }
  if (d.wipers) {
    const screen = (z: number): number => { for (let t = 0.7; t < 3; t += 0.008) { const h = find('top', t, z); if (h?.m === 'glass' && h.p[1] > 0.7) return t; } throw new Error('detail: no windscreen for the wipers'); };
    const park = (zs: number[]): P2[] => zs.map((z, i): P2 => [screen(z) + (i ? 0.035 : 0.075), z]);
    const lines = d.wipers === 2 ? [park([0.52, 0.3, 0.06]), park([-0.02, -0.24, -0.46])] : [park([0.5, 0.26, 0.02])];
    for (const [i, line] of lines.entries()) {
      const hits = walk('top', line, 0.09), lift = (h: Hit, l: number): V3 => add(h.p, h.n, l);
      rod('trim', hits.map(h => lift(h, 0.009)), 0.0065, false);
      const half = hits.slice(0, Math.ceil(hits.length * 0.62));
      rod('gloss', half.map((h, j) => lift(h, 0.026 - (0.012 * j) / half.length)), 0.0055, false);
      dome('gloss', lift(hits[0], 0), 0.018, 0.028, hits[0].n, false);
      if (i || !hero) continue;
      // the cowl panel the wipers live on, and a washer nozzle either side ahead of it
      const zs = [-0.52, -0.35, -0.18, 0, 0.18, 0.35, 0.52];
      band('trim', walk('top', zs.map((z): P2 => [screen(z) - 0.018, z]), 0.07), -0.022, 0.022, 0.0025, false);
      for (const z of [0.3, -0.3]) { const h = need('top', screen(z) - 0.17, z); dome('trim', h.p, 0.013, 0.012, h.n, false); }
    }
  }
  // lamp depth: a polished barrel around each projector, a glass dome in it
  for (const [z, y, rz, ry] of d.pods ?? []) {
    const ring = round([z, y], rz, ry, hero ? 24 : 12);
    const hits = walk('front', ring, 1, true).slice(0, -1); if (hits.length < 4) continue;
    rod('chrome', hits.map(h => add(h.p, h.n, 0.0045)), 0.0048, true, true);
    { const h = need('front', z, y); dome('lens', add(h.p, h.n, -0.002), Math.min(rz, ry) * 0.62, 0.011, h.n, true); }
  }
  // tail lamp depth: a polished blade running just under whatever is lit, found on the car itself, so each light signature is kept
  const step = hero ? 0.025 : 0.06; let run: V3[] = [];
  const end = (): void => { if (run.length > 2) rod('chrome', run, 0.0032, true); run = []; };
  for (let z = 0.02; z < 1; z += step) {
    let under: Hit | undefined;
    for (let y = 0.55; y < 1.12 && !under; y += 0.006) if (find('rear', z, y)?.m === 'tail') under = find('rear', z, y - 0.011);
    if (!under || under.m === 'tail') { end(); continue; }
    const p = add(under.p, under.n, 0.0024);
    if (run.length && (Math.abs(p[1] - run[run.length - 1][1]) > step * 0.7 || Math.abs(p[0] - run[run.length - 1][0]) > 0.04)) end();
    run.push(p);
  }
  end();
  // ---------- front number plate (both ends carry one here): on the flattest band of the nose, on a black holder
  if (bag.has('plate')) {
    const W = 0.42, H = 0.092; let best: { y: number; s: number; deep: number } | undefined;
    for (let y = 0.23; y <= 0.52; y += 0.01) {
      const hits = Array.from({ length: 15 }, (_, i) => Array.from({ length: 19 }, (_, j) => find('front', (i / 14 - 0.5) * W, y + (j / 18 - 0.5) * H))).flat(), at = hits.map(h => h?.p[0]); // close enough together that no grille bar slips between
      if (hits.some(h => !h || h.m === 'drl' || h.m === 'lens')) continue; // never over a light
      const s = Math.min(...(at as number[])), deep = Math.max(...(at as number[])) - s;
      if (!best || deep < best.deep) best = { y, s, deep };
    }
    if (best) {
      const { y, s } = best, a = W / 2 + 0.006, b = H / 2 + 0.006;
      put('trim', k.plate([[-a, y - b], [a, y - b], [a, y + b], [-a, y + b]], 'front', s - 0.006, Math.min(0.06, best.deep + 0.012), 0), false);
      const g = new THREE.PlaneGeometry(W, H); g.rotateY(Math.PI); g.translate(0, y, s - 0.0085 - k.mid); put('plate', g, false);
    }
  }
  if (!hero) return;

  // ---------- small things, close up only
  if (d.towEye) { // a round cover in the bumper, on one side
    const [z, y] = d.towEye, hits = walk('front', round([z, y], 0.024, 0.024, 20), 1, true);
    band('line', hits, -0.0025, 0.0025, 0.0018, false); band('paint', hits, 0.0025, 0.007, 0.0018, false, 0.7);
  }
  if (d.reflector) { const [a, b, y] = d.reflector; slab('seat', 'rear', [(a + b) / 2, y], (b - a) / 2, 0.011, 0.004, true, 6, 'chrome'); }
  const plate = bag.get('plate')?.[0];
  if (plate) { // two little lamps over the number plate
    plate.computeBoundingBox(); const top = plate.boundingBox!.max.y + 0.02;
    for (const z of [0.13, -0.13]) { const h = find('rear', z, top); if (h) dome('lens', h.p, 0.012, 0.008, h.n, false); }
  }
}

// ---------- wheels
const flat = (g: THREE.BufferGeometry): THREE.BufferGeometry => (g.index ? g.toNonIndexed() : g);
const joinAll = (list: THREE.BufferGeometry[]): THREE.BufferGeometry => mergeGeometries(list.map(flat))!;

/** Dresses a car's own wheel: tread notches and a raised sidewall ring with made-up marks on the tyre, wheel nuts and valve on the rim,
 * piston covers on the caliper. Sizes of wheel and track stay as they are. lock: the rim has a centre lock, so no nuts are added. */
export const dressed = (make: (R: number, width: number, hero: boolean) => WheelParts, lock = false) => (R: number, width: number, hero: boolean): WheelParts => {
  const p = make(R, width, hero), h = width / 2;
  // tread: every fourth slice of the shoulder is pressed in
  const P = p.tyre.getAttribute('position'), seg = hero ? 72 : 32;
  if (hero) for (let i = 0; i < P.count; i++) {
    const x = P.getX(i), y = P.getY(i), z = P.getZ(i), r = Math.hypot(y, z); if (r < R - 0.004 || Math.abs(x) < h * 0.45) continue;
    const slice = Math.round((Math.atan2(y, z) / (Math.PI * 2)) * seg + seg) % 4; if (!slice) P.setXYZ(i, x, (y * (r - 0.007)) / r, (z * (r - 0.007)) / r);
  }
  if (hero) p.tyre.computeVertexNormals();
  // how far out the sidewall stands at a radius, read off the tyre itself
  const prof: [number, number][] = [];
  for (let i = 0; i < P.count; i++) if (P.getX(i) > h * 0.6 && Math.abs(P.getY(i)) < 1e-4 && P.getZ(i) > 0) prof.push([P.getZ(i), P.getX(i)]);
  if (!prof.length) for (let i = 0; i < P.count; i++) if (P.getX(i) > h * 0.6) prof.push([Math.hypot(P.getY(i), P.getZ(i)), P.getX(i)]);
  prof.sort((a, b) => a[0] - b[0]);
  const wall = (r: number): number => { let i = 1; while (i < prof.length - 1 && prof[i][0] < r) i++; const [a, xa] = prof[i - 1], [b, xb] = prof[i]; return b - a < 1e-5 ? Math.max(xa, xb) : xa + ((xb - xa) * Math.min(1, Math.max(0, (r - a) / (b - a)))); };
  const lathe = (pts: [number, number][], n: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), n); g.rotateZ(-Math.PI / 2); return g; };
  const rim = p.rim.clone(); rim.computeBoundingBox(); const edge = rim.boundingBox!.max.y; // the sidewall runs from the rim's lip to the shoulder
  const r0 = edge + 0.008, r1 = R - 0.028, marks: THREE.BufferGeometry[] = [p.tyre];
  for (const r of hero ? [r0, r1] : [(r0 + r1) / 2]) marks.push(lathe([[r - 0.006, wall(r - 0.006) - 0.001], [r, wall(r) + 0.006], [r + 0.006, wall(r + 0.006) - 0.001]], hero ? 56 : 16));
  if (hero) { // two made-up words on opposite arcs: bars of uneven width, some split, never a real letter shape
    const rm = (r0 + r1) / 2, tall = Math.min(0.022, (r1 - r0) - 0.018), W = [13, 8, 16, 9, 6, 14, 11];
    for (const [a0, n] of [[0.25, 7], [0.25 + Math.PI, 5]]) {
      let a = a0;
      for (let i = 0; i < n; i++) {
        const wd = W[(i * 3 + n) % 7] / 1000, split = (i + n) % 3 === 0;
        for (const [dr, ht] of split ? [[tall * 0.3, tall * 0.36], [-tall * 0.3, tall * 0.36]] : [[0, tall]]) {
          const g = new THREE.BoxGeometry(0.006, ht, wd); g.translate(wall(rm) + 0.0015, rm + dr, 0); g.rotateX(a + wd / 2 / rm); marks.push(g);
        }
        a += (wd + 0.007) / rm;
      }
    }
  }
  const tyre = joinAll(marks);
  // hub face: the outermost point near the axle
  const Q = p.rim.getAttribute('position'); let face = 0; for (let i = 0; i < Q.count; i++) if (Math.hypot(Q.getY(i), Q.getZ(i)) < 0.075) face = Math.max(face, Q.getX(i));
  const extra: THREE.BufferGeometry[] = [];
  if (!hero && !lock) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.0105, 0.0105, 0.018, 4); n.rotateZ(Math.PI / 2); const a = (k / 5) * Math.PI * 2; n.translate(face - 0.004, Math.sin(a) * 0.05, Math.cos(a) * 0.05); extra.push(n); }
  if (hero) { const v = new THREE.CylinderGeometry(0.0055, 0.0065, 0.036, 6); v.rotateZ(Math.PI / 2 - 0.5); v.translate(h * 0.86, edge - 0.033, 0); v.rotateX(0.5); extra.push(v); }
  const wheelRim = extra.length ? joinAll([p.rim, ...extra]) : p.rim;
  // piston covers standing on the caliper's outer face
  let caliper = p.caliper;
  if (hero) {
    const C = p.caliper.getAttribute('position'); let x = -Infinity, sy = 0, sz = 0, rr = 0;
    for (let i = 0; i < C.count; i++) { x = Math.max(x, C.getX(i)); sy += C.getY(i); sz += C.getZ(i); rr += Math.hypot(C.getY(i), C.getZ(i)); }
    const mid = Math.atan2(sy, sz), rad = rr / C.count, pads = [-0.24, 0, 0.24].map(da => { const g = new THREE.CylinderGeometry(0.019, 0.022, 0.006, 10); g.rotateZ(-Math.PI / 2); g.translate(x + 0.002, Math.sin(mid + da) * rad, Math.cos(mid + da) * rad); return g; });
    caliper = joinAll([p.caliper, ...pads]);
  }
  return { tyre, rim: wheelRim, disc: p.disc, caliper };
};
