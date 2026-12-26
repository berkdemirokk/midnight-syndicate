/**
 * Cuts named regions out of the body surface along exact contours.
 * A region is a flat-view outline plus a depth window; the cut piece gets its own material,
 * can be pushed inwards, and then receives side walls so the opening has real thickness.
 */
import type { BodySurface, V3 } from './surface';
import type { Field } from './field';

export type View = 'side' | 'front' | 'top';
export interface Region {
  name: string; view: View; field: Field;
  /** Negative where the region may exist, e.g. p => p[0] - 0.8 keeps it on the nose. */
  where?: (p: V3) => number;
  material: string | null; // null removes the piece (wheel arches)
  inset?: V3; wall?: string;
  /** Moves each point by a varying amount instead of `inset`: a scoop that starts flush at a crease and deepens. Normals follow. */
  warp?: (p: V3) => V3; wallFrom?: (p: V3) => V3; // wallFrom: where the side wall starts, when the neighbour is itself warped
  detail?: number; // contour edge length, metres
  tile?: number; // repeats the material's texture this many times finer
  exact?: boolean; // solve the contour to a fraction of a millimetre, so walls and edges carry no ripple
}
export interface Piece { material: string; pos: number[]; nrm: number[]; uv: number[]; idx: number[]; }

export const viewCoords = (view: View, p: V3): [number, number] =>
  view === 'side' ? [p[0], p[1]] : view === 'front' ? [p[2], p[1]] : [p[0], p[2]];

interface Vert { u: number; v: number; p: V3; }

export class Cutter {
  private verts: Vert[] = [];
  private tris: number[] = [];
  readonly pieces = new Map<string, Piece>();
  constructor(private readonly surf: BodySurface, du: number, dv: number, private readonly detailScale = 1) {
    const cu = Math.round((surf.nu - 1) * du), cv = Math.round((surf.nv - 1) * dv);
    for (let i = 0; i <= cu; i++) for (let j = 0; j <= cv; j++) this.add((i / cu) * (surf.nu - 1), (j / cv) * (surf.nv - 1));
    for (let i = 0; i < cu; i++) for (let j = 0; j < cv; j++) {
      const a = i * (cv + 1) + j, b = a + 1, c = a + cv + 1, d = c + 1;
      if ((i + j) & 1) this.tris.push(a, c, d, a, d, b); else this.tris.push(a, c, b, b, c, d);
    }
  }
  private add(u: number, v: number): number { this.verts.push({ u, v, p: this.surf.point(u, v) }); return this.verts.length - 1; }

  cut(r: Region): void {
    const f = (p: V3): number => {
      const [a, b] = viewCoords(r.view, p), w = r.where ? r.where(p) : -1;
      return Math.max(r.field(a, b), w);
    };
    const val: number[] = [];
    const F = (i: number): number => (val[i] ??= f(this.verts[i].p));
    const key = (a: number, b: number): number => (a < b ? a * 4194304 + b : b * 4194304 + a);
    const tol = (r.detail ?? 0.02) * this.detailScale;
    // 1. Conforming refinement: long edges near the contour are halved, the decision is per edge so no cracks appear.
    for (let pass = 0; pass < 6; pass++) {
      const mid = new Map<number, number>();
      const split = (a: number, b: number): number => {
        const k = key(a, b), hit = mid.get(k); if (hit !== undefined) return hit;
        const A = this.verts[a], B = this.verts[b], len = Math.hypot(A.p[0] - B.p[0], A.p[1] - B.p[1], A.p[2] - B.p[2]);
        const near = Math.min(Math.abs(F(a)), Math.abs(F(b))) < len * 0.3 || F(a) * F(b) < 0;
        const m = len > tol && near ? this.add((A.u + B.u) / 2, (A.v + B.v) / 2) : -1;
        mid.set(k, m); return m;
      };
      const next: number[] = []; let changed = false;
      for (let t = 0; t < this.tris.length; t += 3) {
        const a = this.tris[t], b = this.tris[t + 1], c = this.tris[t + 2];
        const ab = split(a, b), bc = split(b, c), ca = split(c, a), n = +(ab >= 0) + +(bc >= 0) + +(ca >= 0);
        if (!n) { next.push(a, b, c); continue; }
        changed = true;
        if (n === 3) next.push(a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca);
        else if (n === 1) { if (ab >= 0) next.push(a, ab, c, ab, b, c); else if (bc >= 0) next.push(b, bc, a, bc, c, a); else next.push(c, ca, b, ca, a, b); }
        else if (ab < 0) next.push(c, ca, bc, ca, a, bc, a, b, bc);
        else if (bc < 0) next.push(a, ab, ca, ab, b, ca, b, c, ca);
        else next.push(b, bc, ab, bc, c, ab, c, a, ab);
      }
      this.tris = next; if (!changed) break;
    }
    // 2. Split along f = 0, solving the crossing on the true surface.
    const cross = new Map<number, number>();
    const X = (a: number, b: number): number => {
      const k = key(a, b), hit = cross.get(k); if (hit !== undefined) return hit;
      const A = this.verts[a], B = this.verts[b]; let lo = 0, hi = 1; const fa = F(a);
      let t = fa / (fa - F(b));
      for (let i = 0; i < (r.exact ? 18 : 5); i++) {
        const ft = f(this.surf.point(A.u + (B.u - A.u) * t, A.v + (B.v - A.v) * t));
        if (ft * fa > 0) lo = t; else hi = t; t = (lo + hi) / 2;
      }
      const m = this.add(A.u + (B.u - A.u) * t, A.v + (B.v - A.v) * t); val[m] = 0; cross.set(k, m); return m;
    };
    const inside: number[] = [], outside: number[] = [], rim: [number, number][] = [];
    for (let t = 0; t < this.tris.length; t += 3) {
      const T = [this.tris[t], this.tris[t + 1], this.tris[t + 2]], s = T.map(i => F(i) < 0), n = +s[0] + +s[1] + +s[2];
      if (n === 0) { outside.push(...T); continue; } if (n === 3) { inside.push(...T); continue; }
      const odd = n === 1 ? s.indexOf(true) : s.indexOf(false), a = T[odd], b = T[(odd + 1) % 3], c = T[(odd + 2) % 3];
      const ab = X(a, b), ca = X(c, a), one = n === 1 ? inside : outside, two = n === 1 ? outside : inside;
      one.push(a, ab, ca); two.push(ab, b, c, ab, c, ca); rim.push(n === 1 ? [ab, ca] : [ca, ab]);
    }
    this.tris = outside;
    if (r.material) this.emit(r.material, inside, r.view, r.inset, r.warp, r.tile);
    if (r.warp && r.wall) this.warpWalls(r.wall, rim, r.warp, r.wallFrom);
    else if (r.inset && r.wall) this.walls(r.wall, rim, r.inset);
  }
  finish(material: string): void { this.emit(material, this.tris, 'side'); this.tris = []; }

  piece(material: string): Piece {
    let p = this.pieces.get(material); if (!p) this.pieces.set(material, (p = { material, pos: [], nrm: [], uv: [], idx: [] })); return p;
  }
  private emit(material: string, tris: number[], view: View, inset: V3 = [0, 0, 0], warp?: (p: V3) => V3, tile = 1): void {
    const out = this.piece(material), map = new Map<number, number>();
    for (const i of tris) {
      let k = map.get(i);
      if (k === undefined) {
        const q = this.verts[i], n = warp ? this.surf.normal(q.u, q.v, warp) : this.surf.normal(q.u, q.v), c = viewCoords(view, q.p);
        k = out.pos.length / 3; map.set(i, k);
        if (warp) { out.pos.push(...warp(q.p)); out.nrm.push(...n); out.uv.push(c[0] * tile, c[1] * tile); out.idx.push(k); continue; }
        out.pos.push(q.p[0] + inset[0], q.p[1] + inset[1], q.p[2] + inset[2]); out.nrm.push(...n); out.uv.push(c[0] * tile, c[1] * tile);
      }
      out.idx.push(k);
    }
  }
  private warpWalls(material: string, rim: [number, number][], warp: (p: V3) => V3, from: (p: V3) => V3 = p => p): void {
    const out = this.piece(material), sub = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
    for (const [i, j] of rim) {
      const p = this.verts[i].p, q = this.verts[j].p, a = from(p), b = from(q), c = warp(p), d = warp(q), e = sub(b, a), f = sub(c, a), g = sub(d, b), h: V3 = [f[0] + g[0], f[1] + g[1], f[2] + g[2]];
      const n = [e[1] * h[2] - e[2] * h[1], e[2] * h[0] - e[0] * h[2], e[0] * h[1] - e[1] * h[0]], l = Math.hypot(n[0], n[1], n[2]);
      if (l < 1e-8) continue; // no step here: the region leaves the skin flush
      const k = out.pos.length / 3;
      for (const v of [a, c, b, d]) { out.pos.push(...v); out.nrm.push(n[0] / l, n[1] / l, n[2] / l); out.uv.push(v[0], v[1]); }
      out.idx.push(k, k + 1, k + 2, k + 2, k + 1, k + 3);
    }
  }
  private walls(material: string, rim: [number, number][], d: V3): void {
    const out = this.piece(material);
    for (const [i, j] of rim) {
      const a = this.verts[i].p, b = this.verts[j].p, e = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
      const n = [e[1] * d[2] - e[2] * d[1], e[2] * d[0] - e[0] * d[2], e[0] * d[1] - e[1] * d[0]], l = Math.hypot(n[0], n[1], n[2]);
      if (l < 1e-10) continue;
      const k = out.pos.length / 3;
      for (const q of [a, b]) for (const m of [0, 1]) { out.pos.push(q[0] + d[0] * m, q[1] + d[1] * m, q[2] + d[2] * m); out.nrm.push(n[0] / l, n[1] / l, n[2] / l); out.uv.push(q[0], q[1]); }
      out.idx.push(k, k + 1, k + 2, k + 2, k + 1, k + 3);
    }
  }
}

/** Finds the surface point that projects to (a, b) in a view. Used for shut lines, badges and handles. */
export class Projector {
  private grid: Vert[] = [];
  constructor(private readonly surf: BodySurface) {
    for (let u = 0; u <= surf.nu - 1; u += 0.125) for (let v = 0; v <= surf.nv - 1; v += 0.125) this.grid.push({ u, v, p: surf.point(u, v) });
  }
  find(view: View, a: number, b: number, where: (p: V3) => boolean): { p: V3; n: V3 } {
    let best: Vert | undefined, bd = Infinity;
    for (const g of this.grid) { if (!where(g.p)) continue; const c = viewCoords(view, g.p), d = (c[0] - a) ** 2 + (c[1] - b) ** 2; if (d < bd) { bd = d; best = g; } }
    if (!best) throw new Error('no surface point in window');
    let { u, v } = best; const h = 1e-3, U = this.surf.nu - 1, V = this.surf.nv - 1;
    for (let i = 0; i < 6; i++) {
      const c = viewCoords(view, this.surf.point(u, v)), cu = viewCoords(view, this.surf.point(u + h, v)), cv = viewCoords(view, this.surf.point(u, v + h));
      const m = [(cu[0] - c[0]) / h, (cv[0] - c[0]) / h, (cu[1] - c[1]) / h, (cv[1] - c[1]) / h], det = m[0] * m[3] - m[1] * m[2];
      if (Math.abs(det) < 1e-9) break;
      const ea = a - c[0], eb = b - c[1], du = (ea * m[3] - m[1] * eb) / det, dv = (m[0] * eb - m[2] * ea) / det;
      u = Math.min(U, Math.max(0, u + Math.max(-0.2, Math.min(0.2, du)))); v = Math.min(V, Math.max(0, v + Math.max(-0.2, Math.min(0.2, dv))));
    }
    return { p: this.surf.point(u, v), n: this.surf.normal(u, v) };
  }
}
