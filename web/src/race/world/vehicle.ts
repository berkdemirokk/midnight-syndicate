/**
 * Our own street vehicles, built in code: a smooth shell lofted along the side profile (wheel arches cut into it), then glass in raised
 * rubber frames, bumpers, mirrors, lamps, plates, door seams and grime. +Z is the nose, metres. Used by the parked and the moving traffic.
 */
import * as THREE from 'three';

export type V = [number, number, number];
/** c: shade of the paint for "Paint", otherwise the part's own colour. */
export interface Part { name: string; p: number[]; n: number[]; c: V[]; i: number[]; }
export interface Body { parts: Part[]; wheels: THREE.Vector3[]; half: number; wide: number; }
/** mini: a small rounded city car; kei: a small box on wheels. */
export type Kind = 'taxi' | 'van' | 'minibus' | 'hatch' | 'mini' | 'kei';

/** top: the silhouette as [z, height], tail to nose. screen: windscreen from cowl to roof. side: windows as [rear, front] along z. */
interface Spec { w: number; r: number; axle: number; sill: number; belt: number; tumble: number; top: [number, number][]; screen: [number, number]; back?: [number, number]; side: [number, number][]; doors: number[]; }
const SPEC: Record<Kind, Spec> = {
  taxi: { w: 0.9, r: 0.33, axle: 1.42, sill: 0.27, belt: 0.93, tumble: 0.33, top: [[-2.25, 0.93], [-2.12, 1.05], [-1.62, 1.09], [-0.92, 1.45], [-0.3, 1.52], [0.3, 1.48], [1.14, 1.02], [1.75, 0.93], [2.1, 0.84], [2.24, 0.7]], screen: [1.1, 0.36], back: [-1.56, -0.98], side: [[-1.34, -0.42], [-0.36, 0.86]], doors: [-1.42, -0.39, 0.93] },
  hatch: { w: 0.86, r: 0.31, axle: 1.24, sill: 0.26, belt: 0.93, tumble: 0.3, top: [[-1.93, 0.96], [-1.72, 1.38], [-1.3, 1.5], [-0.2, 1.54], [0.3, 1.48], [1.06, 1.02], [1.55, 0.92], [1.82, 0.82], [1.94, 0.68]], screen: [1.02, 0.36], back: [-1.9, -1.64], side: [[-1.42, -0.42], [-0.36, 0.8]], doors: [-0.39, 0.86] },
  van: { w: 0.94, r: 0.33, axle: 1.5, sill: 0.3, belt: 1.12, tumble: 0.14, top: [[-2.35, 1.8], [-2.22, 1.93], [-0.5, 1.96], [0.75, 1.93], [1.02, 1.84], [1.68, 1.22], [2.1, 1.05], [2.34, 0.82]], screen: [1.66, 1.04], side: [[0.3, 1.34]], doors: [-1.05, 0.22, 1.42] },
  minibus: { w: 1.02, r: 0.36, axle: 1.72, sill: 0.33, belt: 1.22, tumble: 0.13, top: [[-2.7, 2.14], [-2.52, 2.36], [-0.5, 2.4], [1.5, 2.36], [1.92, 2.2], [2.5, 1.32], [2.72, 1.04]], screen: [2.47, 1.95], back: [-2.7, -2.66], side: [[-2.42, -1.55], [-1.47, -0.6], [-0.52, 0.35], [0.43, 1.3], [1.38, 1.96]], doors: [0.39, 1.34, 2.0] },
  mini: { w: 0.8, r: 0.28, axle: 0.98, sill: 0.25, belt: 0.92, tumble: 0.27, top: [[-1.47, 0.95], [-1.36, 1.3], [-1.0, 1.5], [-0.2, 1.56], [0.35, 1.47], [0.95, 1.02], [1.3, 0.92], [1.48, 0.8], [1.56, 0.66]], screen: [0.9, 0.36], back: [-1.45, -1.12], side: [[-1.08, -0.42], [-0.36, 0.68]], doors: [-0.39, 0.74] },
  kei: { w: 0.76, r: 0.27, axle: 1.1, sill: 0.27, belt: 1.02, tumble: 0.09, top: [[-1.65, 1.68], [-1.55, 1.8], [-0.4, 1.83], [0.55, 1.79], [0.78, 1.69], [1.3, 1.08], [1.55, 0.96], [1.68, 0.74]], screen: [1.27, 0.8], side: [[-1.38, -0.45], [-0.37, 0.5], [0.58, 0.98]], doors: [-0.41, 0.54] },
};

const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;
const smooth = (a: number, b: number, x: number): number => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const hash = (x: number, y: number, z: number): number => { const h = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return h - Math.floor(h); };

/** Vertex normals averaged only over faces that meet at under 40 degrees: curved panels stay smooth, edges stay crisp. */
const finish = (name: string, tris: { q: V[]; c: V }[]): Part => {
  const key = (v: V): string => `${Math.round(v[0] * 500)},${Math.round(v[1] * 500)},${Math.round(v[2] * 500)}`, around = new Map<string, THREE.Vector3[]>(), a = new THREE.Vector3(), b = new THREE.Vector3();
  const faces = tris.map(t => { const [p, q, r] = t.q, n = new THREE.Vector3(q[0] - p[0], q[1] - p[1], q[2] - p[2]).cross(b.set(r[0] - p[0], r[1] - p[1], r[2] - p[2])); for (const v of t.q) { const k = key(v), l = around.get(k); if (l) l.push(n); else around.set(k, [n]); } return n; });
  const out: Part = { name, p: [], n: [], c: [], i: [] }, seen = new Map<string, number>();
  tris.forEach((t, f) => { const own = a.copy(faces[f]).normalize(); for (const v of t.q) {
    const n = new THREE.Vector3(); for (const m of around.get(key(v))!) if (m.dot(own) > 0.766 * m.length()) n.add(m); if (!n.lengthSq()) n.copy(own); n.normalize();
    const k = `${key(v)}|${Math.round(n.x * 20)},${Math.round(n.y * 20)},${Math.round(n.z * 20)}|${Math.round(t.c[0] * 40)}`; let j = seen.get(k);
    if (j === undefined) { seen.set(k, (j = out.c.length)); out.p.push(...v); out.n.push(n.x, n.y, n.z); out.c.push(t.c); } out.i.push(j); } });
  return out;
};

/** fine: the near copy with all its pieces; otherwise the shell, flat windows and lamps only. */
export const vehicle = (kind: Kind, fine: boolean, land: 'tr' | 'jp' | 'it' = 'tr'): Body => {
  const S = SPEC[kind], { w: W, r: R, axle, sill, belt } = S, z0 = S.top[0][0], z1 = S.top[S.top.length - 1][0], arch = R + 0.075;
  const bins = new Map<string, { q: V[]; c: V }[]>();
  /** A triangle that faces `out`, whatever order its corners came in. */
  const tri = (name: string, a: V, b: V, c: V, out: V, col: V): void => {
    const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]];
    if (Math.hypot(n[0], n[1], n[2]) < 1e-6) return; let l = bins.get(name); if (!l) bins.set(name, (l = []));
    l.push({ q: n[0] * out[0] + n[1] * out[1] + n[2] * out[2] < 0 ? [a, c, b] : [a, b, c], c: col });
  };
  const quad = (name: string, a: V, b: V, c: V, d: V, out: V, col: V): void => { tri(name, a, b, c, out, col); tri(name, a, c, d, out, col); };
  const height = (z: number): number => { const t = S.top; if (z <= t[0][0]) return t[0][1]; for (let i = 1; i < t.length; i++) if (z <= t[i][0]) return lerp(t[i - 1][1], t[i][1], (z - t[i - 1][0]) / (t[i][0] - t[i - 1][0])); return t[t.length - 1][1]; };
  const bottom = (z: number): number => { let y = sill; for (const a of [-axle, axle]) { const d = Math.abs(z - a); if (d < arch) y = Math.max(y, R + Math.sqrt(arch * arch - d * d)); } return Math.max(y, sill + 0.09 * smooth(0.3, 0, Math.min(z - z0, z1 - z))); };
  // plan view: corners rounded at both ends
  const width = (z: number): number => { const k = (d: number, r: number): number => (d < r ? r * 0.55 * (1 - Math.sqrt(1 - (1 - Math.max(0, d) / r) ** 2)) : 0); return W - k(z - z0, 0.24) - k(z1 - z, kind === 'taxi' || kind === 'hatch' || kind === 'mini' ? 0.6 : 0.4); };
  /** Right half of the cross section at z, from under the car up to the middle of the roof. */
  const section = (z: number): [number, number][] => {
    const w = width(z), top = height(z), yb = bottom(z), bl = Math.max(yb + 0.06, Math.min(belt, top - 0.11)), rise = Math.max(0, top - bl - 0.11), wr = w - 0.05 - S.tumble * Math.min(1, rise / 0.55), mid = lerp(yb, bl, 0.55);
    return [[0, yb], [w - 0.09, yb], [w - 0.012, yb + 0.06], [w + 0.012, mid], [w - 0.012, bl], [w - 0.045, bl + 0.028], [wr, top - 0.075], [wr - 0.05, top - 0.018], [wr * 0.55, top + 0.012], [0, top + 0.022]];
  };
  /** How far out the side of the body is at height y. */
  const sideX = (z: number, y: number): number => { const s = section(z); for (let k = 3; k < 7; k++) if (y <= s[k + 1][1]) return lerp(s[k][0], s[k + 1][0], Math.max(0, (y - s[k][1]) / Math.max(1e-4, s[k + 1][1] - s[k][1]))); return s[6][0]; };
  /** Grime: darkest along the sills and behind the wheels, broken up. */
  const dirt = (y: number, z: number): number => { const low = smooth(sill + 0.42, sill, y) * 0.55 + (Math.abs(Math.abs(z) - axle) < arch + 0.25 && y < R * 2 + 0.2 ? 0.12 : 0); return 1 - low * (0.6 + 0.7 * hash(Math.round(z * 7), Math.round(y * 9), 1)); };
  const zs = new Set<number>();
  for (const [z] of S.top) zs.add(z);
  for (const d of fine ? [0.02, 0.06, 0.12, 0.22] : [0.08]) { zs.add(z0 + d); zs.add(z1 - d); }
  for (const a of [-axle, axle]) for (let k = 0, n = fine ? 12 : 4; k <= n; k++) zs.add(a - Math.cos((k / n) * Math.PI) * arch * 0.999);
  const stations = [...zs].filter(z => z >= z0 && z <= z1).sort((a, b) => a - b); for (let k = stations.length - 1; k > 0; k--) if (stations[k] - stations[k - 1] < 0.012) stations.splice(k, 1);
  const black: V = [0.006, 0.006, 0.007], trim: V = [0.016, 0.017, 0.019], chrome: V = [0.22, 0.23, 0.25];
  const paint = (name: string, q: V[], out: V): void => { const d = dirt((q[0][1] + q[2][1]) / 2, (q[0][2] + q[2][2]) / 2); quad(name, q[0], q[1], q[2], q[3], out, [d, d, d]); };
  // The shell
  for (let i = 1; i < stations.length; i++) {
    const za = stations[i - 1], zb = stations[i], A = section(za), B = section(zb);
    for (const s of [1, -1]) for (let k = 0; k < A.length - 1; k++) {
      if (!fine && k === 7) continue; const a1 = !fine && k === 6 ? 8 : k + 1, q: V[] = [[s * A[k][0], A[k][1], za], [s * B[k][0], B[k][1], zb], [s * B[a1][0], B[a1][1], zb], [s * A[a1][0], A[a1][1], za]];
      if (k === 0) quad('Trim', q[0], q[1], q[2], q[3], [0, -1, 0], black); else if (kind === 'minibus' && k === 3) quad('Trim', q[0], q[1], q[2], q[3], [s, 0, 0], [0.012, 0.03, 0.09]); else paint('Paint', q, [s * (k < 6 ? 1 : 0.3), k < 6 ? 0.1 : 1, 0]);
    }
  }
  for (const [z, d] of [[z0, -1], [z1, 1]] as const) {
    const s = section(z), ring: V[] = [...s.map(p => [p[0], p[1], z] as V), ...s.slice(1, -1).reverse().map(p => [-p[0], p[1], z] as V)], mid: V = [0, (bottom(z) + height(z)) / 2, z + d * 0.02];
    ring.forEach((a, k) => { const b = ring[(k + 1) % ring.length], g = dirt((a[1] + b[1] + mid[1]) / 3, z); tri('Paint', a, b, mid, [0, 0, d], [g, g, g]); });
  }
  /** A pane: a ring of rubber standing proud of the panel with the glass sunk inside it, lighter towards the top where it takes the sky. */
  const pane = (corners: [number, number][], at: (u: number, v: number, lift: number) => V, out: V): void => {
    const nu = fine ? 4 : 1, shade = (v: number): V => [0.004 + 0.016 * v * v, 0.006 + 0.022 * v * v, 0.011 + 0.038 * v * v];
    const uv = (u: number, v: number): [number, number] => [lerp(lerp(corners[0][0], corners[1][0], u), lerp(corners[3][0], corners[2][0], u), v), lerp(lerp(corners[0][1], corners[1][1], u), lerp(corners[3][1], corners[2][1], u), v)];
    const P = (u: number, v: number, lift: number): V => { const [a, b] = uv(u, v); return at(a, b, lift); };
    for (let i = 0; i < nu; i++) for (let j = 0; j < 2; j++) quad('Glass', P(i / nu, j / 2, 0.008), P((i + 1) / nu, j / 2, 0.008), P((i + 1) / nu, (j + 1) / 2, 0.008), P(i / nu, (j + 1) / 2, 0.008), out, shade((j + 0.5) / 2));
    if (!fine) return;
    const edge = (a: [number, number], b: [number, number], ia: [number, number], ib: [number, number]): void => {
      for (let i = 0; i < nu; i++) {
        const at2 = (p: [number, number], q: [number, number], t: number, lift: number): V => P(lerp(p[0], q[0], t), lerp(p[1], q[1], t), lift), t0 = i / nu, t1 = (i + 1) / nu;
        const mid = (p: [number, number], q: [number, number]): [number, number] => [(p[0] + q[0]) / 2, (p[1] + q[1]) / 2], ma = mid(a, ia), mb = mid(b, ib);
        quad('Trim', at2(a, b, t0, 0.004), at2(a, b, t1, 0.004), at2(ma, mb, t1, 0.026), at2(ma, mb, t0, 0.026), out, trim);
        quad('Trim', at2(ma, mb, t0, 0.026), at2(ma, mb, t1, 0.026), at2(ia, ib, t1, 0.01), at2(ia, ib, t0, 0.01), out, black);
      }
    };
    const o: [number, number][] = [[0, 0], [1, 0], [1, 1], [0, 1]], e = 0.05, f = 0.1, q: [number, number][] = [[e, f], [1 - e, f], [1 - e, 1 - f], [e, 1 - f]];
    for (let k = 0; k < 4; k++) edge(o[k], o[(k + 1) % 4], q[k], q[(k + 1) % 4]);
  };
  const roofY = (z: number): number => height(z) - 0.11, lowY = Math.min(belt, 2) + 0.06;
  for (const [a, b] of S.side) for (const s of [1, -1]) {
    // the top corners come down with the roof where a window meets the windscreen or the tail
    let a1 = a, b1 = b; const want = Math.max(roofY((a + b) / 2), lowY + 0.2); while (b1 > a + 0.2 && roofY(b1) < want - 0.06) b1 -= 0.04; while (a1 < b1 - 0.2 && roofY(a1) < want - 0.06) a1 += 0.04;
    pane([[a, lowY], [b, lowY], [b1, Math.min(want, roofY(b1))], [a1, Math.min(want, roofY(a1))]], (z, y, l) => [s * (sideX(z, y) + l), y, z], [s, 0, 0]);
  }
  /** Windscreen and rear window lie on the sloping top of the shell. */
  const onTop = (from: number, to: number, ahead: number): void => {
    pane([[-1, from], [1, from], [1, to], [-1, to]], (u, z, l) => { const s = section(z), x = u * (s[7][0] - 0.035), t = Math.abs(x); const y = t > s[8][0] ? lerp(s[8][1], s[7][1], (t - s[8][0]) / (s[7][0] - s[8][0])) : lerp(s[9][1], s[8][1], t / s[8][0]); return [x, y + l, z + ahead * l]; }, [0, 1, ahead]);
  };
  onTop(S.screen[0], S.screen[1], 1);
  if (S.back && kind !== 'minibus') onTop(S.back[0], S.back[1], -1);
  /** A flat panel on the nose (d 1) or tail (d -1). */
  const face = (name: string, x: number, y: number, wd: number, ht: number, d: number, lift: number, col: V): void => {
    const z = (d > 0 ? z1 : z0) + d * (0.02 + lift); quad(name, [x - wd / 2, y - ht / 2, z], [x + wd / 2, y - ht / 2, z], [x + wd / 2, y + ht / 2, z], [x - wd / 2, y + ht / 2, z], [0, 0, d], col);
  };
  /** A box with its long edges cut off, so that each one catches a line of light. */
  const block = (name: string, c: V, sx: number, sy: number, sz: number, col: V): void => {
    const k = Math.min(sx, sy, sz) * 0.28, h = [sx / 2, sy / 2, sz / 2], at = (ax: number, s: number[]): V => [0, 1, 2].map(i => c[i] + s[i] * (h[i] - (i === ax ? 0 : k))) as V;
    for (let ax = 0; ax < 3; ax++) for (const s of [1, -1]) { const u = (ax + 1) % 3, v = (ax + 2) % 3, q = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => { const g = [0, 0, 0]; g[ax] = s; g[u] = a; g[v] = b; return at(ax, g); }), out: V = [0, 0, 0]; out[ax] = s; quad(name, q[0], q[1], q[2], q[3], out, col); }
    for (let ax = 0; ax < 3; ax++) for (const a of [1, -1]) for (const b of [1, -1]) { const u = (ax + 1) % 3, v = (ax + 2) % 3, g = (t: number): number[] => { const q = [0, 0, 0]; q[ax] = t; q[u] = a; q[v] = b; return q; }, out: V = [0, 0, 0]; out[u] = a; out[v] = b; quad(name, at(u, g(-1)), at(u, g(1)), at(v, g(1)), at(v, g(-1)), out, col); }
  };
  // Bumpers: one rounded moulding wrapped round each end
  for (const [z, d] of [[z0, -1], [z1, 1]] as const) {
    const y = sill + 0.2, zc = z - d * 0.34, path: [number, number][] = [zc, z - d * 0.16, z - d * 0.05, z + d * 0.035].map(q => [width(q) + 0.012, q]);
    path.push([width(z) - 0.16, z + d * 0.06]); const ring = [...path.map(p => [p[0], p[1]] as const), ...[...path].reverse().map(p => [-p[0], p[1]] as const)];
    const prof: [number, number][] = [[-0.03, -0.15], [0.02, -0.12], [0.035, -0.02], [0.035, 0.07], [0, 0.11], [-0.04, 0.12]];
    for (let i = 1; i < ring.length; i++) for (let k = 1; k < prof.length; k++) {
      const P = ([x, q]: readonly [number, number], [o, h]: [number, number]): V => { const flat = Math.abs(x) < width(z) - 0.1; return [x + (flat ? 0 : Math.sign(x) * o), y + h, q + (flat ? d * o : 0)]; }, m = (ring[i - 1][0] + ring[i][0]) / 2;
      quad('Trim', P(ring[i - 1], prof[k - 1]), P(ring[i], prof[k - 1]), P(ring[i], prof[k]), P(ring[i - 1], prof[k]), [Math.abs(m) > width(z) - 0.1 ? Math.sign(m) : 0, k > 3 ? 1 : k < 2 ? -1 : 0, Math.abs(m) > width(z) - 0.1 ? 0 : d], k < 3 ? black : trim);
      if (!fine) k = prof.length;
    }
  }
  // Lamps with their lenses
  const lampY = Math.min(height(z1) - 0.1, 0.78), side = width(z1) - 0.2, tall = kind === 'van' || kind === 'minibus';
  for (const s of [1, -1]) {
    if (fine) face('Trim', s * side, lampY, 0.33, 0.17, 1, 0.003, black);
    const x = s * side, zf = z1 + 0.03, lens: V[] = [[x - 0.14, lampY - 0.06, zf], [x + 0.14, lampY - 0.06, zf], [x + 0.14, lampY + 0.06, zf], [x - 0.14, lampY + 0.06, zf]], apex: V = [x, lampY, zf + 0.022];
    lens.forEach((a, k) => tri('LightFront', a, lens[(k + 1) % 4], apex, [0, 0, 1], [1, 1, 1]));
    const rx = s * (width(z0) - 0.1), ry = tall ? 1.15 : 0.82;
    if (fine) face('Trim', rx, ry, 0.17, tall ? 0.56 : 0.2, -1, 0.004, black);
    face('LightRear', rx, ry + (tall ? 0.07 : 0), 0.13, tall ? 0.36 : 0.15, -1, 0.012, [1, 1, 1]); if (tall && fine) face('Chrome', rx, ry - 0.18, 0.13, 0.11, -1, 0.012, chrome);
  }
  // Plates, by shape and colour only, their dark marks spelling nothing: Europe's long white one with blue ends; Japan's short deep one, yellow on the small boxes, green on cabs
  const jp = land === 'jp', ground: V = jp && kind === 'kei' ? [0.55, 0.38, 0.02] : jp && kind === 'taxi' ? [0.02, 0.2, 0.08] : [0.5, 0.5, 0.5], mark: V = jp && kind === 'taxi' ? [0.5, 0.5, 0.5] : black, blue: V = [0.01, 0.03, 0.2];
  for (const [d, y] of [[1, sill + 0.2], [-1, kind === 'taxi' || kind === 'hatch' || kind === 'mini' ? 0.76 : sill + 0.42]] as const) {
    const lift = d > 0 || y < 0.6 ? 0.072 : 0.008; face('Plate', 0, y, jp ? 0.33 : 0.5, jp ? 0.165 : 0.115, d, lift, ground); if (!fine) continue;
    if (jp) { for (let k = 0; k < 4; k++) face('Trim', d * (-0.09 + k * 0.06), y - 0.02, 0.035, 0.075, d, lift + 0.003, mark); face('Trim', 0, y + 0.052, 0.14, 0.022, d, lift + 0.003, mark); continue; }
    for (const e of land === 'it' ? [-1, 1] : [-1]) face('Trim', e * 0.23 * d, y, 0.04, 0.115, d, lift + 0.003, blue); for (let k = 0; k < 7; k++) face('Trim', d * (-0.15 + k * (land === 'it' ? 0.047 : 0.055) + (k > 1 ? 0.015 : 0) + (k > 3 ? 0.015 : 0)), y, land === 'it' ? 0.028 : 0.03, 0.07, d, lift + 0.003, black);
  }
  // Grille between the lamps
  face('Trim', 0, lampY - 0.01, side * 2 - 0.4, 0.14, 1, 0.004, black);
  if (fine) for (let k = -1; k <= 1; k++) block('Chrome', [0, lampY - 0.01 + k * 0.042, z1 + 0.026], side * 2 - 0.44, 0.012, 0.012, chrome);
  // Arches: a lip round each wheel, and a dark wall behind the tyre
  for (const a of [-axle, axle]) for (const s of [1, -1]) {
    for (let k = 0, n = fine ? 12 : 4; k < n; k++) {
      const P = (j: number, r: number, out: number): V => { const t = (j / n) * Math.PI, z = a - Math.cos(t) * r; return [s * (width(z) + out), R + Math.sin(t) * r, z]; };
      if (fine) { quad('Trim', P(k, arch - 0.01, 0.022), P(k + 1, arch - 0.01, 0.022), P(k + 1, arch + 0.055, 0.014), P(k, arch + 0.055, 0.014), [s, 0, 0], trim); quad('Trim', P(k, arch - 0.01, -0.09), P(k + 1, arch - 0.01, -0.09), P(k + 1, arch - 0.01, 0.022), P(k, arch - 0.01, 0.022), [0, -1, 0], black); }
      tri('Trim', [s * (W - 0.3), R, a], P(k, arch, -0.3), P(k + 1, arch, -0.3), [s, 0, 0], black);
    }
  }
  // Door seams, handles, the rubbing strip and sill
  for (const s of [1, -1]) {
    const line = (za: number, ya: number, zb: number, yb: number, t: number, col: V, lift = 0.0035): void => {
      const n = Math.max(1, Math.ceil(Math.hypot(zb - za, yb - ya) / 0.3)), flat = Math.abs(yb - ya) < Math.abs(zb - za);
      for (let k = 0; k < n; k++) { const P = (j: number, o: number): V => { const z = lerp(za, zb, j / n) + (flat ? 0 : o), y = lerp(ya, yb, j / n) + (flat ? o : 0); return [s * (sideX(z, y) + lift), y, z]; }; quad('Trim', P(k, -t / 2), P(k + 1, -t / 2), P(k + 1, t / 2), P(k, t / 2), [s, 0, 0], col); }
    };
    if (!fine) continue;
    for (const z of S.doors) if (Math.abs(Math.abs(z) - axle) > arch * 0.7) { const y = Math.max(sill + 0.1, bottom(z) + 0.05); line(z, y, z, lerp(y, belt, 0.5), 0.009, black); line(z, lerp(y, belt, 0.5), z, Math.min(belt, height(z) - 0.12), 0.009, black); }
    for (const z of S.doors.slice(1)) block('Chrome', [s * (sideX(z - 0.17, belt - 0.11) + 0.012), belt - 0.11, z - 0.17], 0.028, 0.035, 0.15, trim);
    line(-axle + arch + 0.07, sill + 0.045, axle - arch - 0.07, sill + 0.045, 0.09, black, 0.012);
    line(-axle + arch + 0.07, lerp(sill, belt, 0.45), axle - arch - 0.07, lerp(sill, belt, 0.45), 0.055, trim, 0.014);
    if (kind === 'van') line(-2.0, 1.45, 0.1, 1.45, 0.012, black);
    // Mirror on its arm
    const mz = S.screen[0] - (tall ? 0.22 : 0.12), my = belt + 0.12, mx = sideX(mz, belt);
    block('Trim', [s * (mx + 0.05), my - 0.05, mz], 0.12, 0.035, 0.05, trim); block(kind === 'taxi' ? 'Paint' : 'Trim', [s * (mx + 0.15), my + (tall ? 0.08 : 0), mz], 0.12, tall ? 0.3 : 0.13, 0.17, kind === 'taxi' ? [1, 1, 1] : trim);
    quad('Glass', [s * (mx + 0.1), my - 0.045, mz - 0.088], [s * (mx + 0.2), my - 0.045, mz - 0.088], [s * (mx + 0.2), my + 0.045, mz - 0.088], [s * (mx + 0.1), my + 0.045, mz - 0.088], [0, 0, -1], [0.03, 0.04, 0.06]);
  }
  if (kind === 'taxi') { block('Trim', [0, height(-0.1) + 0.035, -0.1], 0.34, 0.04, 0.18, trim); block('Sign', [0, height(-0.1) + 0.115, -0.1], 0.46, 0.13, 0.17, [1, 1, 1]); }
  if (fine && tall) { // rear doors: the split between them, their handle, and a step
    face('Trim', 0, (sill + height(z0)) / 2 + 0.12, 0.012, height(z0) - sill - 0.55, -1, 0.004, black); block('Chrome', [0.07, 1.05, z0 - 0.035], 0.09, 0.03, 0.025, trim);
    if (kind === 'van') for (const s of [1, -1]) face('Glass', s * 0.36, 1.55, 0.56, 0.36, -1, 0.005, [0.008, 0.012, 0.022]);
  }
  if (kind === 'kei') face('Glass', 0, 1.36, 1.1, 0.48, -1, 0.006, [0.01, 0.015, 0.028]);
  if (kind === 'minibus') face('Glass', 0, 1.7, 1.5, 0.62, -1, 0.008, [0.01, 0.015, 0.028]);
  const wheels = [-axle, axle].flatMap(z => [1, -1].map(s => new THREE.Vector3(s * (W - 0.12), R, z)));
  return { parts: [...bins].map(([name, t]) => finish(name, t)), wheels, half: z1, wide: W };
};
