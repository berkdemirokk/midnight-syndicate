/** Signed distance fields in a flat view of the car. Negative = inside. Used to cut lamps, glass, grilles and arches. */
export type P2 = [number, number];
export type Field = (a: number, b: number) => number;

const seg = (px: number, py: number, a: P2, b: P2): number => {
  const vx = b[0] - a[0], vy = b[1] - a[1], wx = px - a[0], wy = py - a[1];
  const t = Math.min(1, Math.max(0, (wx * vx + wy * vy) / (vx * vx + vy * vy || 1)));
  return Math.hypot(wx - t * vx, wy - t * vy);
};

/** Closed polygon; `round` softens corners (metres). */
export const polygon = (pts: P2[], round = 0): Field => {
  const x0 = Math.min(...pts.map(p => p[0])), x1 = Math.max(...pts.map(p => p[0])), y0 = Math.min(...pts.map(p => p[1])), y1 = Math.max(...pts.map(p => p[1]));
  return (x, y) => {
  const far = Math.max(x0 - x, x - x1, y0 - y, y - y1); if (far > 0.3) return far; // cheap lower bound far away
  let d = Infinity, inside = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const a = pts[i], b = pts[j];
    d = Math.min(d, seg(x, y, a, b));
    if (a[1] > y !== b[1] > y && x < ((b[0] - a[0]) * (y - a[1])) / (b[1] - a[1]) + a[0]) inside = !inside;
  }
  return (inside ? -d : d) - round;
  };
};
/** Line of constant width. */
export const stroke = (pts: P2[], width: number): Field => (x, y) => {
  let d = Infinity;
  for (let i = 1; i < pts.length; i++) d = Math.min(d, seg(x, y, pts[i - 1], pts[i]));
  return d - width / 2;
};
export const circle = (cx: number, cy: number, r: number): Field => (x, y) => Math.hypot(x - cx, y - cy) - r;
export const union = (...f: Field[]): Field => (x, y) => Math.min(...f.map(g => g(x, y)));
export const intersect = (...f: Field[]): Field => (x, y) => Math.max(...f.map(g => g(x, y)));

/** Closed Catmull-Rom through the points, for outlines that are curved in the reference. */
export const smoothLoop = (pts: P2[], sub = 6): P2[] => {
  const n = pts.length, out: P2[] = [];
  for (let i = 0; i < n; i++) {
    const p0 = pts[(i + n - 1) % n], p1 = pts[i], p2 = pts[(i + 1) % n], p3 = pts[(i + 2) % n];
    for (let k = 0; k < sub; k++) {
      const t = k / sub, t2 = t * t, t3 = t2 * t;
      const f = (a: number, b: number, c: number, d: number) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3);
      out.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])]);
    }
  }
  return out;
};
