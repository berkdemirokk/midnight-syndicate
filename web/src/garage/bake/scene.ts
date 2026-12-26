/** Offline: the garage hall as geometry. Writes the raw scene that trace.cpp lights and pack.py ships. Run through bake.sh.
 *  Metres; x right, y up, z towards the camera; the car stands on the turntable at the origin, floor of the turntable at y = 0.
 *  Large surfaces are "charts" (light in a lightmap), everything small is lit per vertex. */
import { mkdirSync, writeFileSync } from 'node:fs';
import * as THREE from 'three';
import { mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

type V = THREE.Vector3; type RGB = [number, number, number];
const v = (x: number, y: number, z: number): V => new THREE.Vector3(x, y, z), PI = Math.PI;
let seed = 11; const rnd = (): number => (seed = (seed * 16807) % 2147483647) / 2147483647, rr = (a: number, b: number): number => a + (b - a) * rnd();
const OUT = process.argv[2] ?? '/tmp/garage_bake'; mkdirSync(OUT, { recursive: true });
/** Hall measures shared by several parts. */
export const HALL = { x: 10.5, front: 14, back: -22, wallZ: -9, floor: -0.07, spring: 3, rise: 5.6 }, TT = 3.05;

// ---------- collected output
interface Chart { p: V[]; n: V[]; uv: [number, number][]; idx: number[]; dens: number; albedo: RGB; floor: boolean; tint: number; }
const charts: Chart[] = [];
interface Bag { p: number[]; n: number[]; c: number[]; mr: number[]; uv: number[]; idx: number[]; }
const bag = (): Bag => ({ p: [], n: [], c: [], mr: [], uv: [], idx: [] }), props = bag(), leaves = bag(), decal = bag();
const emis: { p: number[]; n: number[]; c: number[]; idx: number[]; lamp: number[] } = { p: [], n: [], c: [], idx: [], lamp: [] }; let lamp = 0;
const portals: { p: number[]; c: number[]; lamp: number[] } = { p: [], c: [], lamp: [] };

// ---------- charts
/** Surface between two equally long polylines; normal = along A x (B - A), turned round by flip. */
const band = (A: V[], B: V[], dens: number, o: { flip?: boolean; albedo?: RGB; tint?: number; uv0?: [number, number] } = {}): void => {
  const p: V[] = [], n: V[] = [], uv: [number, number][] = [], idx: number[] = []; let s = o.uv0?.[0] ?? 0; const s0 = o.uv0?.[1] ?? 0;
  A.forEach((a, i) => {
    const b = B[i], t = (A[Math.min(i + 1, A.length - 1)].clone().sub(A[Math.max(i - 1, 0)])), across = b.clone().sub(a), m = t.cross(across).normalize().multiplyScalar(o.flip ? -1 : 1);
    if (i) s += (a.distanceTo(A[i - 1]) + b.distanceTo(B[i - 1])) / 2; p.push(a, b); n.push(m, m); uv.push([s, s0], [s, s0 + across.length()]);
    if (i) { const k = i * 2; idx.push(...(o.flip ? [k - 2, k - 1, k, k - 1, k + 1, k] : [k - 2, k, k - 1, k - 1, k, k + 1])); }
  });
  charts.push({ p, n, uv, idx, dens, albedo: o.albedo ?? [0.3, 0.285, 0.265], floor: false, tint: o.tint ?? 1 });
};
/** Flat wall from a shape drawn in (a, b) metres on the frame origin + a*X + b*Y. */
const wall = (sh: THREE.Shape, o: V, X: V, Y: V, dens: number, albedo?: RGB, floor = false, tint = 1): void => {
  const g = new THREE.ShapeGeometry(sh, 40), q = g.getAttribute('position'), N = X.clone().cross(Y).normalize(), c: Chart = { p: [], n: [], uv: [], idx: [...g.index!.array], dens, albedo: albedo ?? [0.3, 0.285, 0.265], floor, tint };
  for (let i = 0; i < q.count; i++) { const a = q.getX(i), b = q.getY(i); c.p.push(o.clone().addScaledVector(X, a).addScaledVector(Y, b)); c.n.push(N); c.uv.push([a, b]); } charts.push(c);
};
const rect = (w: number, h: number, x = 0, y = 0): THREE.Shape => new THREE.Shape([new THREE.Vector2(x, y), new THREE.Vector2(x + w, y), new THREE.Vector2(x + w, y + h), new THREE.Vector2(x, y + h)]);
const X = v(1, 0, 0), Y = v(0, 1, 0), Z = v(0, 0, 1), shift = (A: V[], d: V): V[] => A.map(a => a.clone().add(d));

// ---------- vertex-lit parts
const put = (b: Bag, g0: THREE.BufferGeometry, col: RGB | ((p: V, n: V) => RGB), rough = 0.7, metal = 0, m?: THREE.Matrix4): void => {
  const g = g0.index ? g0 : mergeVertices(g0); if (m) g.applyMatrix4(m); const p = g.getAttribute('position'), n = g.getAttribute('normal'), base = b.p.length / 3, P = v(0, 0, 0), N = v(0, 0, 0);
  for (let i = 0; i < p.count; i++) { P.fromBufferAttribute(p, i); N.fromBufferAttribute(n, i).normalize(); b.p.push(P.x, P.y, P.z); b.n.push(N.x, N.y, N.z); b.c.push(...(typeof col === 'function' ? col(P, N) : col)); b.mr.push(rough, metal); }
  for (const i of g.index!.array) b.idx.push(base + i);
};
const at = (x: number, y: number, z: number, ry = 0, rx = 0, rz = 0): THREE.Matrix4 => new THREE.Matrix4().compose(v(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), v(1, 1, 1));
/** Box with rounded edges and an optional pillow bulge; the grid is dense at the edges, where light turns. */
const rbox = (w: number, h: number, d: number, r: number, seg: [number, number, number], bulge = 0): THREE.BufferGeometry => {
  const g = new THREE.BoxGeometry(2, 2, 2, seg[0] + 4, seg[1] + 4, seg[2] + 4), p = g.getAttribute('position'), half = [w / 2, h / 2, d / 2];
  const map = (t: number, n: number, H: number): number => { const i = Math.round(((t + 1) / 2) * (n + 4)), e = Math.min(i, n + 4 - i), s = i * 2 < n + 4 ? -1 : 1; return e < 2 ? s * (H - (e * r) / 2) : -(H - r) + ((i - 2) / n) * 2 * (H - r); };
  for (let i = 0; i < p.count; i++) {
    const q = [map(p.getX(i), seg[0], half[0]), map(p.getY(i), seg[1], half[1]), map(p.getZ(i), seg[2], half[2])], c = q.map((a, k) => Math.max(-(half[k] - r), Math.min(half[k] - r, a))), e = v(q[0] - c[0], q[1] - c[1], q[2] - c[2]), l = e.length() || 1; e.multiplyScalar(r / l);
    const f = q.map((a, k) => Math.cos((a / half[k]) * PI * 0.5)); const out = q.map((a, k) => Math.sign(Math.abs(Math.abs(a) - half[k]) < 1e-6 ? a : 0) * bulge * f[(k + 1) % 3] * f[(k + 2) % 3]);
    p.setXYZ(i, c[0] + e.x + out[0], c[1] + e.y + out[1], c[2] + e.z + out[2]);
  }
  g.deleteAttribute('uv'); g.deleteAttribute('normal'); const m = mergeVertices(g, 1e-4); m.computeVertexNormals(); return m;
};
/** Straight bar, cut along its length so vertex light has somewhere to land. */
const beam = (a: V, b: V, w: number, h: number, col: RGB, rough = 0.45, metal = 0.8, step = 0.5): void => {
  const d = b.clone().sub(a), l = d.length(), g = new THREE.BoxGeometry(w, h, l, 1, 1, Math.max(1, Math.round(l / step))); g.lookAt(d); g.translate((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2); put(props, g, col, rough, metal);
};
const lathe = (pts: [number, number][], seg: number): THREE.BufferGeometry => new THREE.LatheGeometry(pts.map(([x, y]) => new THREE.Vector2(x, y)), seg);
/** Emitter: k is linear radiance. Each call is one lamp for the light sampler, unless cut into parts. */
const glow = (g0: THREE.BufferGeometry, c: RGB, k: number, parts = 1): void => {
  const g = g0.toNonIndexed(), p = g.getAttribute('position'), n = g.getAttribute('normal'), t = p.count / 3, base = emis.p.length / 3;
  for (let i = 0; i < p.count; i++) { emis.p.push(p.getX(i), p.getY(i), p.getZ(i)); emis.n.push(n.getX(i), n.getY(i), n.getZ(i)); emis.c.push(c[0] * k, c[1] * k, c[2] * k); emis.idx.push(base + i); }
  for (let i = 0; i < t; i++) emis.lamp.push(lamp + Math.floor((i / t) * parts)); lamp += parts;
};
const portal = (a: V, b: V, c: V, d: V, col: RGB): void => { for (const q of [a, b, c, a, c, d]) portals.p.push(q.x, q.y, q.z); portals.c.push(...col, ...col); portals.lamp.push(lamp, lamp); lamp++; };
const WARM: RGB = [1, 0.56, 0.22], AMBER: RGB = [1, 0.47, 0.15], NEUTRAL: RGB = [1, 0.86, 0.68], STEEL: RGB = [0.045, 0.045, 0.05];

// ---------- shell
const fy = HALL.floor, W = HALL.x, zW = HALL.wallZ, AT = -8.2; // AT: where the nave stops on the right and the atrium begins
{
  // Floor: outer slab with a round hole, and the turntable's own top
  const f = new THREE.Shape([new THREE.Vector2(-W, -HALL.front), new THREE.Vector2(W, -HALL.front), new THREE.Vector2(W, -HALL.back), new THREE.Vector2(-W, -HALL.back)]);
  f.holes.push(new THREE.Path().absarc(0, 0, TT + 0.13, 0, PI * 2, true)); wall(f, v(0, fy, 0), X, v(0, 0, -1), 19, [0.075, 0.07, 0.066], true);
  const d = new THREE.Shape().absarc(0, 0, TT, 0, PI * 2, false) as unknown as THREE.Shape; wall(d, v(0, 0, 0), X, v(0, 0, -1), 19, [0.075, 0.07, 0.066], true);
}
const vaultY = (x: number, k = 0): number => HALL.spring + (HALL.rise - k) * Math.sqrt(Math.max(0, 1 - (x / (W - k)) ** 2));
const vault = (z: number, k = 0, n = 48): V[] => Array.from({ length: n + 1 }, (_, i) => { const a = PI - (i / n) * PI; return v(Math.cos(a) * (W - k), HALL.spring + Math.sin(a) * (HALL.rise - k), z); });
band(vault(HALL.front), vault(AT), 9, { flip: true });
for (const s of [-1, 1]) { // side walls and pilasters below the ribs
  band([v(s * W, fy, HALL.front), v(s * W, fy, s < 0 ? zW : HALL.back)], [v(s * W, HALL.spring, HALL.front), v(s * W, HALL.spring, s < 0 ? zW : HALL.back)], 14, { flip: s > 0 });
}
band([v(W, HALL.spring, AT), v(W, HALL.spring, HALL.back)], [v(W, 10, AT), v(W, 10, HALL.back)], 10, { flip: true });
for (const z of [-7.6, -2.9, 1.8, 6.5, 11.2]) {
  const k = 0.45, w = 0.55, A = [v(-W + k, fy, z), ...vault(z, k), v(W - k, fy, z)], B = [v(-W, fy, z), ...vault(z), v(W, fy, z)], dz = v(0, 0, w), c = 0.05;
  const In = (q: V[]): V[] => q.map((a, i) => a.clone().lerp(B[i], c / k)); // chamfered edges, never razor sharp
  band(shift(A, v(0, 0, c)), shift(A, v(0, 0, w - c)), 14); band(In(A), B, 14, { flip: true }); band(shift(In(A), dz), shift(B, dz), 14);
  band(shift(A, v(0, 0, c)), In(A), 14, { flip: true }); band(shift(A, v(0, 0, w - c)), shift(In(A), dz), 14);
}
wall(rect(2 * W, 9, -W, fy), v(0, 0, HALL.front), v(-1, 0, 0), Y, 7);

// Window wall: arch opening, deep reveal, raised surround
const AX = -4.35, AR = 2.72, AS = 1.95, SILL = 0.32, ARC = 44, cut = 5.15; // cut: the wall's broken top beside the atrium
const arch = (r: number, z: number, low = SILL): V[] => [v(AX - r, low, z), v(AX - r, (low + AS) / 2, z), ...Array.from({ length: ARC + 1 }, (_, i) => { const a = PI - (i / ARC) * PI; return v(AX + Math.cos(a) * r, AS + Math.sin(a) * r, z); }), v(AX + r, (low + AS) / 2, z), v(AX + r, low, z)];
const X1 = -1.45;
{
  const s = new THREE.Shape(); s.moveTo(-W, fy); s.lineTo(X1, fy); s.lineTo(X1, cut); s.lineTo(X1 - 0.5, cut + 0.04); s.lineTo(X1 - 0.62, cut + 0.42); s.lineTo(X1 - 1.3, cut + 0.5); s.lineTo(X1 - 1.42, 9.2); s.lineTo(-W, 9.2);
  const h = new THREE.Path(arch(AR + 0.62, 0).map(p => new THREE.Vector2(p.x, p.y))); s.holes.push(h); wall(s, v(0, 0, zW), X, Y, 30);
  const A = arch(AR, zW + 0.16), O = arch(AR + 0.62, zW + 0.16), ch = 0.06, Ai = arch(AR + ch, zW + 0.16), Oi = arch(AR + 0.62 - ch, zW + 0.16);
  const f = { flip: true }; band(Oi, Ai, 34, f); band(Ai, shift(A, v(0, 0, -ch)), 34, f); band(shift(A, v(0, 0, -ch)), shift(A, v(0, 0, -1.25)), 30, f); band(shift(O, v(0, 0, -ch)), Oi, 34, f); band(shift(O, v(0, 0, -0.16)), shift(O, v(0, 0, -ch)), 34, f);
  band([v(AX - AR - 0.62, SILL, zW + 0.2), v(AX + AR + 0.62, SILL, zW + 0.2)], [v(AX - AR - 0.62, SILL, zW - 1.1), v(AX + AR + 0.62, SILL, zW - 1.1)], 26); // sill
  band([v(AX - AR - 0.62, fy, zW + 0.2), v(AX + AR + 0.62, fy, zW + 0.2)], [v(AX - AR - 0.62, SILL, zW + 0.2), v(AX + AR + 0.62, SILL, zW + 0.2)], 30);
}
// The B2 wall runs back from the window wall towards the lift
const b0 = v(X1, 0, zW), b1 = v(0.42, 0, -14.2), bd = b1.clone().sub(b0), bl = bd.length(), bx = bd.clone().normalize(), bn = v(-bx.z, 0, bx.x);
wall(rect(bl, cut - fy, 0, fy), b0, bx, Y, 38);
band([b0.clone().setY(cut), b1.clone().setY(cut)], [b0.clone().setY(cut).addScaledVector(bn, -0.5), b1.clone().setY(cut).addScaledVector(bn, -0.5)], 16);
band([v(b1.x, fy, b1.z), v(b1.x, fy, HALL.back)], [v(b1.x, 10, b1.z), v(b1.x, 10, HALL.back)], 9);
// Atrium back wall with the arch the stair climbs into, and the passage behind it
{
  const c = 8.3, hw = 1.85, top = 2.5, s = new THREE.Shape(); s.moveTo(0.42, fy); s.lineTo(c - hw, fy); s.lineTo(c - hw, top); s.absarc(c, top, hw, PI, 0, true); s.lineTo(c + hw, fy); s.lineTo(W, fy); s.lineTo(W, 10); s.lineTo(0.42, 10); wall(s, v(0, 0, -17.6), X, Y, 17);
  const q = [v(c - hw, fy, -17.6), ...Array.from({ length: 21 }, (_, i) => { const a = PI - (i / 20) * PI; return v(c + Math.cos(a) * hw, top + Math.sin(a) * hw, -17.6); }), v(c + hw, fy, -17.6)]; band(q, shift(q, v(0, 0, -3)), 14, { flip: true }); wall(rect(4.4, 5, 6.1, fy), v(0, 0, -20.6), X, Y, 10);
}

// ---------- decal: the worn B2
{ const g = new THREE.PlaneGeometry(2.15, 1.5, 14, 10), c = b0.clone().addScaledVector(bx, 2.55).addScaledVector(bn, 0.006).setY(2.78), m = new THREE.Matrix4().makeBasis(bx, Y, bn).setPosition(c); const uv = g.getAttribute('uv'); put(decal, g, [0.7, 0.67, 0.6], 0.8, 0, m); decal.uv.length = 0; for (let i = 0; i < uv.count; i++) decal.uv.push(uv.getX(i), uv.getY(i));
  // Its light: a warm linear fixture above
  const f = new THREE.BoxGeometry(2.5, 0.07, 0.07), fm = new THREE.Matrix4().makeBasis(bx, Y, bn).setPosition(b0.clone().addScaledVector(bx, 2.5).addScaledVector(bn, 0.34).setY(3.92)); glow(f.applyMatrix4(fm), WARM, 30, 1);
  const s = new THREE.BoxGeometry(2.62, 0.05, 0.38, 6, 1, 1), sm = new THREE.Matrix4().makeBasis(bx, Y, bn).setPosition(b0.clone().addScaledVector(bx, 2.5).addScaledVector(bn, 0.2).setY(3.985)); put(props, s, STEEL, 0.4, 0.8, sm); }

// ---------- steel window
{
  const z = zW - 0.62, r = AR - 0.05, P = arch(r, z); for (let i = 1; i < P.length; i++) beam(P[i - 1], P[i], 0.12, 0.11, STEEL, 0.42, 0.75, 1);
  for (const x of [-1.62, 0, 1.62]) { const h = AS + Math.sqrt(r * r - x * x); beam(v(AX + x, SILL, z), v(AX + x, h, z), 0.1, 0.09, STEEL, 0.42, 0.75, 0.35); beam(v(AX + x, SILL, z + 0.05), v(AX + x, h, z + 0.05), 0.035, 0.05, STEEL, 0.42, 0.75, 0.35); }
  beam(v(AX - r, AS + 0.1, z), v(AX + r, AS + 0.1, z), 0.05, 0.045, STEEL, 0.42, 0.75, 0.35); beam(v(AX - r, SILL + 0.05, z), v(AX + r, SILL + 0.05, z), 0.12, 0.1, STEEL, 0.42, 0.75, 0.35);
}
// ---------- atrium roof steel
for (const x of [0.6, 3.1, 5.6, 8.1]) beam(v(x, 9.1, AT - 0.1), v(x, 9.1, -17.6), 0.12, 0.26, STEEL, 0.5, 0.7, 1);
for (const z of [-9.5, -12.2, -14.9]) beam(v(-1.5, 9.0, z), v(W, 9.0, z), 0.1, 0.16, STEEL, 0.5, 0.7, 1);

// ---------- glass lift
export const LIFT = { x: 2.82, z: -14.6, r: 2.46, floors: [1.72, 4.12, 6.52] };
{
  const { x, z, r, floors } = LIFT, on = (a: number, y: number, q = r): V => v(x + Math.cos(a) * q, y, z + Math.sin(a) * q);
  for (let i = 0; i < 12; i++) { const a = (i / 12) * PI * 2 + 0.13; beam(on(a, fy), on(a, 9), 0.07, 0.09, STEEL, 0.32, 0.9, 0.4); }
  for (const y of [0.06, ...floors, 8.9]) {
    put(props, new THREE.CylinderGeometry(r - 0.12, r - 0.12, 0.1, 40, 1).translate(x, y - 0.05, z), [0.05, 0.05, 0.054], 0.38, 0.6);
    put(props, new THREE.TorusGeometry(r, 0.055, 4, 40).rotateX(PI / 2).translate(x, y - 0.04, z), STEEL, 0.3, 0.9);
    put(props, new THREE.TorusGeometry(r, 0.022, 3, 40).rotateX(PI / 2).translate(x, y + 0.95, z), STEEL, 0.3, 0.9);
  }
  // Ring lights hang under each deck; the lit face looks down and inward
  for (const y of [floors[1] - 0.42, floors[2] - 0.42, 8.5]) { glow(new THREE.TorusGeometry(r - 0.42, 0.028, 4, 56).rotateX(PI / 2).translate(x, y, z), [1, 0.62, 0.3], 13, 8); put(props, new THREE.CylinderGeometry(r - 0.36, r - 0.36, 0.075, 48, 1, true).translate(x, y + 0.02, z), STEEL, 0.35, 0.8); }
  glow(new THREE.TorusGeometry(r - 0.2, 0.02, 3, 48).rotateX(PI / 2).translate(x, floors[0] - 0.16, z), WARM, 9, 6);
  for (const s of [-0.5, 0.5]) beam(v(x + s, fy, z - r + 0.25), v(x + s, 9, z - r + 0.25), 0.16, 0.16, STEEL, 0.4, 0.8, 0.5);
}

// ---------- stair, climbing right and away from the camera
{
  const N = 15, run = 0.31, rise = 0.185, wide = 1.7, o = v(5.3, fy, -12.1), ang = 0.98, m = (x: number, y: number, z: number): THREE.Matrix4 => at(0, 0, 0, ang).setPosition(o).multiply(at(x, y, z));
  for (let i = 0; i < N; i++) {
    put(props, new THREE.BoxGeometry(run + 0.03, rise * (i + 1), wide, 1, 1 + (i >> 2), 5), [0.2, 0.185, 0.165], 0.75, 0, m(i * run, (rise * (i + 1)) / 2, 0));
    glow(new THREE.BoxGeometry(0.018, 0.022, wide - 0.2).applyMatrix4(m(i * run - run / 2 - 0.036, rise * (i + 1) - 0.035, 0)), WARM, 11);
  }
  put(props, rbox(3.4, rise * N, wide + 0.6, 0.02, [6, 5, 4]), [0.2, 0.185, 0.165], 0.75, 0, m(N * run + 1.7 - 0.13, (rise * N) / 2, 0));
  const p = (i: number, h: number, z: number): V => v(0, 0, 0).applyMatrix4(m(i * run, rise * (i + 1) + h, z));
  for (let i = 0; i < N; i += 2) beam(p(i, 0, wide / 2 - 0.05), p(i, 0.95, wide / 2 - 0.05), 0.028, 0.028, STEEL, 0.4, 0.9, 0.5);
  for (const h of [0.95, 0.52]) beam(p(0, h, wide / 2 - 0.05), p(N - 1, h, wide / 2 - 0.05), 0.04, 0.04, STEEL, 0.35, 0.9, 0.4);
  glow(new THREE.BoxGeometry(2.2, 0.05, 0.05).translate(8.3, 3.6, -20.2), WARM, 9); // light at the end of the passage
}

// ---------- turntable edge: steel ring, groove and the glowing rim that spills onto the floor
put(props, lathe([[TT + 0.002, -0.02], [TT + 0.004, 0.004], [TT + 0.03, 0.012], [TT + 0.1, 0.012], [TT + 0.125, 0.002], [TT + 0.13, -0.022]], 128), [0.09, 0.088, 0.085], 0.58, 0.9);
glow(new THREE.CylinderGeometry(TT + 0.125, TT + 0.125, 0.034, 128, 1, true).translate(0, -0.042, 0), AMBER, 15, 32);

// ---------- lounge
const COG: RGB = [0.29, 0.1, 0.035], cognac = (p: V): RGB => { const k = 0.82 + 0.3 * (Math.sin(p.x * 9 + p.y * 14) * Math.sin(p.z * 11 + p.x * 5) * 0.5 + 0.5); return [COG[0] * k, COG[1] * k, COG[2] * k]; };
{
  const S = at(-4.95, fy, -7.0, 0.1), sofa = (g: THREE.BufferGeometry, x: number, y: number, z: number, rx = 0, ry = 0, rz = 0): void => put(props, g, cognac, 0.42, 0, S.clone().multiply(at(x, y, z, ry, rx, rz)));
  sofa(rbox(2.5, 0.2, 0.95, 0.045, [10, 1, 2]), 0, 0.26, 0);
  for (const i of [-1, 0, 1]) { sofa(rbox(0.7, 0.19, 0.74, 0.06, [6, 2, 6], 0.03), i * 0.705, 0.44, 0.08, 0, 0, i * 0.012); sofa(rbox(0.7, 0.46, 0.2, 0.075, [5, 4, 1], 0.045), i * 0.705, 0.7, -0.29, -0.2, 0, i * -0.02); }
  sofa(rbox(2.52, 0.62, 0.17, 0.06, [8, 2, 1]), 0, 0.55, -0.43, -0.08); for (const s of [-1, 1]) { sofa(rbox(0.21, 0.4, 0.98, 0.09, [2, 3, 6], 0.02), s * 1.17, 0.48, 0); }
  put(props, rbox(0.46, 0.4, 0.14, 0.06, [4, 4, 1], 0.05), [0.12, 0.105, 0.09], 0.9, 0, S.clone().multiply(at(0.78, 0.7, -0.08, 0.2, -0.35, 0.12))); put(props, rbox(0.42, 0.36, 0.13, 0.06, [4, 4, 1], 0.05), [0.24, 0.12, 0.05], 0.9, 0, S.clone().multiply(at(-0.86, 0.68, -0.1, -0.2, -0.35, -0.1)));
  for (const x of [-1.1, 1.1]) for (const z of [-0.36, 0.36]) put(props, new THREE.CylinderGeometry(0.022, 0.014, 0.17, 8), STEEL, 0.3, 0.9, S.clone().multiply(at(x, 0.085, z)));
  // Rug
  put(props, rbox(3.9, 0.016, 2.5, 0.007, [20, 1, 13]), p => { const e = Math.abs(p.x + 4.3) > 1.75 || Math.abs(p.z + 6.05) > 1.08 ? 0.6 : 1, k = e * (0.75 + 0.4 * rnd()); return [0.11 * k, 0.055 * k, 0.038 * k]; }, 0.98, 0, at(-4.3, fy + 0.01, -6.05, 0.05));
  // Marble drum with veins, books and a tray on it
  const vein = (p: V): RGB => { const t = p.x * 3.1 + p.z * 2.2 + p.y * 2.4 + Math.sin(p.x * 9 + p.y * 7) * 0.35 + Math.sin(p.z * 14 + p.x * 4) * 0.2, k = Math.pow(1 - Math.abs(Math.sin(t * 2.3)), 7); return [0.42 - 0.27 * k, 0.385 - 0.26 * k, 0.345 - 0.25 * k]; };
  const T = [-4.15, -5.45], prof: [number, number][] = [[0, 0.4]]; for (let i = 1; i <= 8; i++) prof.push([(i / 8) * 0.52, 0.4]); prof.push([0.545, 0.394], [0.555, 0.38]); for (let i = 1; i <= 7; i++) prof.push([0.555, 0.38 - i * 0.052]); put(props, lathe(prof.reverse(), 56), vein, 0.16, 0, at(T[0], fy + 0.012, T[1]));
  for (const [i, c, w, a] of [[0, [0.2, 0.18, 0.15], 0.34, 0.3], [1, [0.05, 0.06, 0.08], 0.31, 0.16], [2, [0.28, 0.13, 0.05], 0.27, 0.5]] as [number, RGB, number, number][]) put(props, rbox(w, 0.034, w * 0.74, 0.005, [2, 1, 2]), c, 0.6, 0, at(T[0] - 0.06, fy + 0.43 + i * 0.036, T[1] + 0.05, a));
  put(props, lathe([[0, 0.02], [0.05, 0.02], [0.075, 0.05], [0.085, 0.1], [0.075, 0.105], [0.06, 0.05], [0, 0.035]], 20), [0.5, 0.3, 0.12], 0.25, 0.9, at(T[0] + 0.27, fy + 0.41, T[1] - 0.08));
  // Side table and dome lamp
  const L = [-6.55, -7.05]; put(props, lathe([[0, 0.5], [0.27, 0.5], [0.28, 0.49], [0.28, 0.475], [0.03, 0.47], [0.022, 0.03], [0.17, 0.018], [0.175, 0]].reverse() as [number, number][], 32), STEEL, 0.35, 0.85, at(L[0], fy, L[1]));
  put(props, lathe([[0, 0.96], [0.012, 0.96], [0.012, 0.03], [0.1, 0.02], [0.105, 0]].reverse() as [number, number][], 20), [0.35, 0.22, 0.09], 0.3, 0.9, at(L[0], fy + 0.5, L[1]));
  const dome: [number, number][] = Array.from({ length: 11 }, (_, i) => { const a = (i / 10) * PI * 0.5; return [Math.cos(a) * 0.34, Math.sin(a) * 0.23]; }); put(props, lathe(dome, 40), [0.03, 0.03, 0.033], 0.25, 0.5, at(L[0], fy + 1.27, L[1])); put(props, lathe(dome.map(([a, b]) => [a * 0.97, b * 0.97] as [number, number]).reverse(), 40), [0.62, 0.42, 0.2], 0.5, 0, at(L[0], fy + 1.27, L[1]));
  glow(new THREE.CylinderGeometry(0.2, 0.2, 0.02, 20).translate(L[0], fy + 1.31, L[1]), [1, 0.6, 0.27], 85);
}
// ---------- plants
const leafCol = (k = 1): RGB => { const y = rnd(), d = rr(0.6, 1.25) * k; return [(0.05 + 0.05 * y) * d, (0.105 + 0.03 * y) * d, 0.026 * d]; };
/** Kite-shaped leaf folded along its middle rib. */
const leaf = (o: V, dir: V, side: V, l: number, w: number, c: RGB, sag = 0.12): void => {
  const n = side.clone().cross(dir).normalize(), b = leaves.p.length / 3, P = [o, o.clone().addScaledVector(dir, l * 0.42).addScaledVector(side, w).addScaledVector(n, w * 0.35), o.clone().addScaledVector(dir, l).addScaledVector(n, -l * sag), o.clone().addScaledVector(dir, l * 0.42).addScaledVector(side, -w).addScaledVector(n, w * 0.35)];
  P.forEach((p, i) => { leaves.p.push(p.x, p.y, p.z); const m = n.clone().addScaledVector(side, i === 1 ? -0.4 : i === 3 ? 0.4 : 0).normalize(); leaves.n.push(m.x, m.y, m.z); const k = i === 0 ? 0.7 : 1; leaves.c.push(c[0] * k, c[1] * k, c[2] * k); leaves.mr.push(0.5, 0); }); leaves.idx.push(b, b + 1, b + 2, b, b + 2, b + 3);
};
const strand = (top: V, len: number, out: V, dens = 0.036): void => {
  let p = top.clone(); const sway = rr(0, 6), lat = out.clone().cross(Y); for (let s = 0; s < len; s += dens * rr(0.7, 1.3)) {
    p = top.clone().addScaledVector(Y, -s).addScaledVector(out, 0.05 + 0.16 * Math.sin(Math.min(1, s * 2) * PI * 0.5) + 0.04 * Math.sin(s * 3 + sway)).addScaledVector(lat, 0.07 * Math.sin(s * 2.1 + sway) + 0.03 * Math.sin(s * 7));
    const a = rr(-1.5, 1.5), taper = 1 - 0.45 * (s / len), d = out.clone().multiplyScalar(Math.cos(a) * 0.55).addScaledVector(lat, Math.sin(a)).addScaledVector(Y, rr(-1.1, -0.1)).normalize(), sd = d.clone().cross(out).normalize(); leaf(p, d, sd.lengthSq() > 0.1 ? sd : lat.clone(), rr(0.07, 0.125) * taper, rr(0.026, 0.045) * taper, leafCol());
  }
  for (let s = 0; s < len; s += 0.4) beam(top.clone().addScaledVector(Y, -s).addScaledVector(out, 0.1), top.clone().addScaledVector(Y, -Math.min(len, s + 0.4)).addScaledVector(out, 0.12), 0.007, 0.007, [0.05, 0.035, 0.02], 0.9, 0, 1);
};
for (let i = 0; i < 26; i++) { const t = Math.pow(rnd(), 0.8); strand(v(X1 - 1.45 + t * 1.45, (t < 0.12 ? 5.9 : t < 0.62 ? cut + 0.45 : cut) + 0.03, zW - 0.05), rr(0.5, 1.5) + (i % 4 === 0 ? rr(0.8, 2.1) : 0), Z); } // over the corner of the window wall
for (let i = 0; i < 22; i++) { const t = rnd() ** 1.3 * 0.98; strand(b0.clone().addScaledVector(bx, t * bl).setY(cut + 0.02), t < 0.2 ? rr(0.8, 2.9) : rr(0.12, 0.5), bn); }
for (let i = 0; i < 18; i++) strand(v(-9.8 + rnd() * 3.1, 5.6 + rnd() * 1.1, zW + 0.03), rr(0.5, 1.6), Z);
for (let i = 0; i < 260; i++) { const t = rnd(), p = rnd() < 0.55 ? v(X1 - 1.4 + t * 1.4, cut + (t < 0.6 ? 0.5 : 0.06) + rnd() * 0.16, zW - rnd() * 0.3) : b0.clone().addScaledVector(bx, t * bl).addScaledVector(bn, -rnd() * 0.35).setY(cut + rnd() * 0.18), a = rnd() * 6.3, d = v(Math.cos(a), rr(0, 0.9), Math.sin(a)).normalize(); leaf(p, d, d.clone().cross(Y).normalize(), rr(0.09, 0.17), rr(0.03, 0.055), leafCol()); }
const palm = (x: number, z: number, h: number, pot: number, n: number): void => {
  put(props, lathe([[0, 0.02], [pot * 0.8, 0.02], [pot * 0.86, 0], [pot, pot * 2.3], [pot * 1.03, pot * 2.36], [pot * 0.93, pot * 2.36], [pot * 0.9, pot * 2.15], [0, pot * 2.15]], 28), [0.16, 0.145, 0.125], 0.3, 0.85, at(x, fy, z)); const o = v(x, fy + pot * 2.1, z);
  for (let i = 0; i < n; i++) { const a = i * 2.4 + rnd(), up = rr(0.75, 1.45), L = h * rr(0.6, 1), w = rr(0.03, 0.052), c = leafCol(0.9), dir = v(Math.cos(a) * Math.cos(up), Math.sin(up), Math.sin(a) * Math.cos(up)), side = v(-Math.sin(a), 0, Math.cos(a)), p = o.clone().add(v(rr(-0.05, 0.05), 0, rr(-0.05, 0.05))), S = 7, b = leaves.p.length / 3;
    for (let k = 0; k <= S; k++) { const t = k / S, ww = w * Math.sin(Math.min(1, t * 1.6 + 0.12) * PI * 0.5) * (1 - t ** 3), nn = side.clone().cross(dir).normalize(); for (const s of [-1, 1]) { const q = p.clone().addScaledVector(side, s * ww); leaves.p.push(q.x, q.y, q.z); const m = nn.clone().addScaledVector(side, s * -0.3).normalize(); leaves.n.push(m.x, m.y, m.z); leaves.c.push(...c); leaves.mr.push(0.42, 0); } if (k) { const j = b + k * 2; leaves.idx.push(j - 2, j - 1, j, j - 1, j + 1, j); } p.addScaledVector(dir, L / S); dir.y -= 0.16 + 0.12 * t; dir.normalize(); } }
};
palm(-6.95, -6.1, 1.8, 0.27, 38); palm(-9.3, -6.0, 2.1, 0.33, 30); palm(9.0, -5.4, 2, 0.3, 28);

// ---------- lights of the hall
for (const x of [-2.3, 2.3]) { glow(new THREE.BoxGeometry(0.1, 0.025, 7.6).translate(x, 4.7, -0.4), NEUTRAL, 12, 6); put(props, new THREE.BoxGeometry(0.16, 0.09, 7.7, 1, 1, 8).translate(x, 4.77, -0.4), STEEL, 0.4, 0.7); for (const z of [-3.6, 2.8]) beam(v(x, 4.8, z), v(x, vaultY(x), z), 0.012, 0.012, STEEL, 0.5, 0.7, 2); }
for (const s of [-1, 1]) for (const z of [-5.0, -0.3, 4.4, 9.1]) { // wall washers between the ribs
  if (s > 0 && z < -4) continue; glow(new THREE.BoxGeometry(0.05, 0.03, 1.5).translate(s * (W - 0.34), 0.12, z), WARM, s < 0 && z === -5 ? 9 : 12); put(props, new THREE.BoxGeometry(0.03, 0.14, 1.6, 1, 1, 4).translate(s * (W - 0.44), 0.06, z), STEEL, 0.45, 0.7);
}
glow(new THREE.BoxGeometry(0.9, 0.03, 0.05).translate(-8.6, 3.35, zW + 0.2), WARM, 9);
// Low uplights in the reveal graze the arch, and a hidden cove above the lounge lifts the leather out of the dark
for (const s of [-1, 1]) glow(new THREE.BoxGeometry(0.14, 0.03, 0.5).translate(AX + s * (AR - 0.16), SILL + 0.04, zW - 0.28), AMBER, 10);
const cove = (x: number, y: number, z: number, h: number, k: number): void => portal(v(x - h, y, z + h), v(x - h, y, z - h), v(x + h, y, z - h), v(x + h, y, z + h), [k, k * 0.6, k * 0.3]);
cove(-4.7, 4.7, -5.2, 0.12, 190); cove(-8.6, 4.6, -6.2, 0.12, 110); cove(1.4, 5.0, -9.2, 0.15, 210);
// A steel shelf and crates on the right wall give the turning camera something to rest on
{
  const x = 9.75, z0 = -1.7, z1 = 1.2; for (const z of [z0, (z0 + z1) / 2, z1]) for (const dx of [-0.24, 0.24]) beam(v(x + dx, fy, z), v(x + dx, 2.3, z), 0.045, 0.045, STEEL, 0.45, 0.75, 0.4); for (const y of [0.35, 1, 1.65, 2.28]) put(props, new THREE.BoxGeometry(0.56, 0.035, z1 - z0 + 0.06, 2, 1, 8).translate(x, y, (z0 + z1) / 2), STEEL, 0.5, 0.7);
  for (let i = 0; i < 11; i++) { const y = [0.37, 1.02, 1.67][i % 3], w = rr(0.3, 0.52), h = rr(0.2, 0.46); put(props, rbox(0.42, h, w, 0.02, [1, 2, 2]), [[0.14, 0.03, 0.02], [0.05, 0.055, 0.06], [0.2, 0.13, 0.06]][i % 3] as RGB, 0.55, 0.2, at(x, y + h / 2, z0 + 0.32 + Math.floor(i / 3) * 0.72 + rr(-0.05, 0.05), rr(-0.1, 0.1))); }
  const tyre = new THREE.TorusGeometry(0.27, 0.115, 10, 28).rotateX(PI / 2); for (let i = 0; i < 4; i++) put(props, tyre.clone(), [0.02, 0.02, 0.021], 0.85, 0, at(9.55 + rr(-0.02, 0.02), fy + 0.12 + i * 0.225, 2.6 + rr(-0.02, 0.02)));
}
// ---------- sky and city light through the openings (light only; the picture is a painted panorama)
portal(v(AX - AR, SILL, zW - 0.7), v(AX + AR, SILL, zW - 0.7), v(AX + AR, AS + AR * 0.8, zW - 0.7), v(AX - AR, AS + AR * 0.8, zW - 0.7), [0.34, 0.5, 1.0]);
for (const [x0, x1] of [[-1.5, 4], [4, 10.4]]) portal(v(x0, 9.3, -17.5), v(x0, 9.3, AT - 0.1), v(x1, 9.3, AT - 0.1), v(x1, 9.3, -17.5), [0.1, 0.17, 0.4]);

// ---------- atlas: shelves of chart rectangles
const SIZE = 1024, PAD = 3; let x0 = 0, y0 = 0, rowH = 0;
{
  const own = charts.filter(c => !c.floor), fl = charts.filter(c => c.floor), box = (c: Chart[]): [number, number, number, number] => { const u = c.flatMap(k => k.uv); return [Math.min(...u.map(a => a[0])), Math.min(...u.map(a => a[1])), Math.max(...u.map(a => a[0])), Math.max(...u.map(a => a[1]))]; };
  // The two floor parts share one rectangle, so the shader can look light up by world position while the turntable turns
  const items = [fl, ...own.map(c => [c])].map(cs => { const [a, b, c, d] = box(cs), k = cs[0].dens; return { cs, a, b, k, w: Math.ceil((c - a) * k) + 2, h: Math.ceil((d - b) * k) + 2, turn: false }; });
  for (const i of items) if (i.h > i.w) { i.turn = true; [i.w, i.h] = [i.h, i.w]; } items.sort((p, q) => q.h - p.h);
  for (const i of items) { if (i.w > SIZE) throw new Error(`chart too long: ${i.w}`); if (x0 + i.w + PAD > SIZE) { x0 = 0; y0 += rowH + PAD; rowH = 0; } const f = (u: [number, number]): [number, number] => { let p = (u[0] - i.a) * i.k + 1, q = (u[1] - i.b) * i.k + 1; if (i.turn) [p, q] = [q, p]; return [(x0 + p) / SIZE, (y0 + q) / SIZE]; };
    for (const c of i.cs) (c as Chart & { l: [number, number][] }).l = c.uv.map(f); if (i.cs[0].floor) { const o = f([0, 0]), a = f([1, 0]), b = f([0, 1]); writeFileSync(`${OUT}/floor.json`, JSON.stringify([a[0] - o[0], b[0] - o[0], o[0], a[1] - o[1], b[1] - o[1], o[1]])); } x0 += i.w + PAD; rowH = Math.max(rowH, i.h); }
  if (y0 + rowH > SIZE) throw new Error(`atlas full: ${y0 + rowH}`); console.log('atlas rows used', y0 + rowH);
}

// ---------- write. Tracer input: triangles, materials inline, then lightmap and vertex targets
const f32 = (a: number[]): Buffer => Buffer.from(new Float32Array(a).buffer), u32 = (a: number[]): Buffer => Buffer.from(new Uint32Array(a).buffer);
const tri: number[] = [], alb: number[] = [], lm: number[] = [], lmId: number[] = []; const verts: number[] = [];
charts.forEach((c, id) => { const l = (c as Chart & { l: [number, number][] }).l; for (let i = 0; i < c.idx.length; i += 3) { for (const k of c.idx.slice(i, i + 3)) { tri.push(c.p[k].x, c.p[k].y, c.p[k].z); lm.push(c.p[k].x, c.p[k].y, c.p[k].z, c.n[k].x, c.n[k].y, c.n[k].z, l[k][0], l[k][1]); } alb.push(...c.albedo); lmId.push(c.floor ? 9999 : id); } });
for (const b of [props, leaves, decal]) { if (b !== decal) for (let i = 0; i < b.idx.length; i += 3) { for (const k of b.idx.slice(i, i + 3)) tri.push(b.p[k * 3], b.p[k * 3 + 1], b.p[k * 3 + 2]); const k = b.idx[i]; alb.push(b.c[k * 3], b.c[k * 3 + 1], b.c[k * 3 + 2]); } for (let i = 0; i < b.p.length / 3; i++) verts.push(b.p[i * 3], b.p[i * 3 + 1], b.p[i * 3 + 2], b.n[i * 3], b.n[i * 3 + 1], b.n[i * 3 + 2], b === leaves ? 1 : 0); }
const lt: number[] = [], lc: number[] = [], ll: number[] = []; for (let i = 0; i < emis.idx.length; i += 3) { for (const k of emis.idx.slice(i, i + 3)) lt.push(emis.p[k * 3], emis.p[k * 3 + 1], emis.p[k * 3 + 2]); const k = emis.idx[i]; lc.push(emis.c[k * 3], emis.c[k * 3 + 1], emis.c[k * 3 + 2]); ll.push(emis.lamp[i / 3]); }
lt.push(...portals.p); lc.push(...portals.c); ll.push(...portals.lamp);
writeFileSync(`${OUT}/scene.raw`, Buffer.concat([u32([tri.length / 9, lt.length / 9, lm.length / 24, verts.length / 7, SIZE, lamp]), f32(tri), f32(alb), f32(lt), f32(lc), u32(ll), f32(lm), u32(lmId), f32(verts)]));
// Shipped meshes, light still missing: pack.py adds it
const mesh = (name: string, b: Bag, extra: Record<string, unknown> = {}): Record<string, unknown> => ({ name, p: b.p, n: b.n, c: b.c, mr: b.mr, idx: b.idx, ...extra });
const shell = (floor: boolean): Record<string, unknown> => { const o = { name: floor ? 'floor' : 'shell', p: [] as number[], n: [] as number[], uv: [] as number[], l: [] as number[], idx: [] as number[] }; for (const c of charts) { if (c.floor !== floor) continue; const b = o.p.length / 3, l = (c as Chart & { l: [number, number][] }).l; c.p.forEach((p, i) => { o.p.push(p.x, p.y, p.z); o.n.push(c.n[i].x, c.n[i].y, c.n[i].z); o.uv.push(...c.uv[i]); o.l.push(...l[i]); }); o.idx.push(...c.idx.map(k => k + b)); } return o; };
writeFileSync(`${OUT}/meshes.json`, JSON.stringify([shell(false), shell(true), mesh('props', props), mesh('leaves', leaves), mesh('decal', decal, { uv: decal.uv }), { name: 'glow', p: emis.p, n: emis.n, e: emis.c, idx: emis.idx }]));
console.log('triangles', { shell: charts.reduce((a, c) => a + c.idx.length / 3, 0), props: props.idx.length / 3, leaves: leaves.idx.length / 3, glow: emis.idx.length / 3 }, 'verts', props.p.length / 3 + leaves.p.length / 3, 'lamps', lamp);
