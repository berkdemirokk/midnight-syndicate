/**
 * Body surface: a control net of cross-sections, smoothed by a bicubic B-spline.
 * One continuous C2 surface per car, so paint reflections flow without seams.
 *
 * Design space (metres): s = distance from the nose tip backwards, y = up, z = out from the centre line.
 * Only the z >= 0 half is modelled; the mesh builder mirrors it.
 */
export type V3 = [number, number, number]; // s, y, z

export interface Station { s: number; pts: [z: number, y: number][]; }

export interface BodyDef {
  stations: Station[];
  /** How far a point at half-width z moves back at the nose / forward at the tail (plan-view rounding). */
  sweep: (s: number, z: number, y: number) => number;
  /** Indices of section points / stations that are doubled, which tightens the curve into a crease. */
  crease?: number[]; creaseStations?: number[];
  /** Same, but tripled: the surface passes through these lines with a true corner, and is flat between two of them. */
  sharp?: number[]; sharpStations?: number[];
}

const basis = (t: number): [number, number, number, number] => {
  const t2 = t * t, t3 = t2 * t;
  return [(1 - 3 * t + 3 * t2 - t3) / 6, (4 - 6 * t2 + 3 * t3) / 6, (1 + 3 * t + 3 * t2 - 3 * t3) / 6, t3 / 6];
};

export class BodySurface {
  readonly nu: number; readonly nv: number;
  private readonly net: V3[][];
  private readonly corners: boolean;
  constructor(def: BodyDef) {
    const n = def.stations[0].pts.length;
    const twice = <T>(a: T[], at?: number[], three?: number[]): T[] => a.flatMap((x, i) => (three?.includes(i) ? [x, x, x] : at?.includes(i) ? [x, x] : [x]));
    this.corners = !!(def.sharp ?? def.sharpStations);
    this.net = twice(def.stations.map((st, i) => {
      if (st.pts.length !== n) throw new Error(`station ${i} has ${st.pts.length} points, expected ${n}`);
      return twice(st.pts.map(([z, y]): V3 => [st.s + def.sweep(st.s, z, y), y, z]), def.crease, def.sharp);
    }), def.creaseStations, def.sharpStations);
    this.nu = this.net.length; this.nv = this.net[0].length;
  }
  private at(i: number, j: number): V3 {
    if (i < 0) { const a = this.at(0, j), b = this.at(1, j); return [2 * a[0] - b[0], 2 * a[1] - b[1], 2 * a[2] - b[2]]; }
    if (i >= this.nu) { const a = this.at(this.nu - 1, j), b = this.at(this.nu - 2, j); return [2 * a[0] - b[0], 2 * a[1] - b[1], 2 * a[2] - b[2]]; }
    const row = this.net[i];
    // Mirror across the centre line: the surface meets its other half with a horizontal tangent.
    if (j < 0) { const p = row[-j]; return [p[0], p[1], -p[2]]; }
    if (j >= this.nv) { const p = row[2 * (this.nv - 1) - j]; return [p[0], p[1], -p[2]]; }
    return row[j];
  }
  /** u in [0, nu-1] runs nose to tail, v in [0, nv-1] runs floor centre, sill, shoulder, roof centre. */
  point(u: number, v: number): V3 {
    const iu = Math.min(Math.max(Math.floor(u), 0), this.nu - 2), iv = Math.min(Math.max(Math.floor(v), 0), this.nv - 2);
    const bu = basis(u - iu), bv = basis(v - iv);
    const o: V3 = [0, 0, 0];
    for (let a = 0; a < 4; a++) for (let b = 0; b < 4; b++) {
      const p = this.at(iu + a - 1, iv + b - 1), w = bu[a] * bv[b];
      o[0] += p[0] * w; o[1] += p[1] * w; o[2] += p[2] * w;
    }
    return o;
  }
  normal(u: number, v: number, warp?: (p: V3) => V3, again = true): V3 {
    const e = 1e-3, U = this.nu - 1, V = this.nv - 1;
    const a = this.point(Math.max(u - e, 0), v), b = this.point(Math.min(u + e, U), v);
    const c = this.point(u, Math.max(v - e, 0)), d = this.point(u, Math.min(v + e, V));
    if (warp) { const w = [a, b, c, d].map(warp); [a, b, c, d].forEach((t, i) => { t[0] = w[i][0]; t[1] = w[i][1]; t[2] = w[i][2]; }); }
    const p = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], q = [d[0] - c[0], d[1] - c[1], d[2] - c[2]];
    const n: V3 = [p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]];
    const l = Math.hypot(n[0], n[1], n[2]);
    if (this.corners && l > 1e-20) return [n[0] / l, n[1] / l, n[2] / l];
    if (this.corners && again) { // where two sharp lines cross every slope vanishes: take the mean of the four facets that meet there
      const m: V3 = [0, 0, 0], h = 0.12;
      for (const [x, y] of [[-h, -h], [-h, h], [h, -h], [h, h]]) if (u + x >= 0 && u + x <= U && v + y >= 0 && v + y <= V) { const k = this.normal(u + x, v + y, warp, false); m[0] += k[0]; m[1] += k[1]; m[2] += k[2]; }
      const k = Math.hypot(m[0], m[1], m[2]); if (k > 1e-6) return [m[0] / k, m[1] / k, m[2] / k];
    }
    if (l < 1e-12) return u < 1 ? [-1, 0, 0] : [1, 0, 0];
    return [n[0] / l, n[1] / l, n[2] / l];
  }
}
