/** Everything a player can dress a car in: four rim designs, three rear wings, stripes in the paint shader, plate and glass. Cosmetic only. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { FLEET, type CarId } from './fleet';
import type { Model } from './model';
import type { WheelParts } from './wheel';

// ---------- rims. Axle along X, outer face at +X, sized from the factory rim and caliper so each fits its own wheel.
type Spoke = (u: number) => { rad: number; ang: number; w: number };
const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
function rimGeo(design: number, p: WheelParts): THREE.BufferGeometry {
  p.rim.computeBoundingBox(); p.caliper.computeBoundingBox();
  const r = p.rim.boundingBox!.max.y - 0.007, h = p.rim.boundingBox!.max.x, back = p.caliper.boundingBox!.max.x + 0.006, lip = h - 0.012, parts: THREE.BufferGeometry[] = [];
  const hubFace = Math.max(back + 0.028, h * 0.6);
  parts.push(lathe([[r + 0.004, h - 0.022], [r + 0.007, h - 0.008], [r + 0.001, h - 0.001], [r - 0.008, h - 0.005], [r - 0.014, h - 0.03], [r - 0.028, h * 0.3], [r - 0.03, -h * 0.8], [r, -h * 0.84]], 40));
  const bar = (f: Spoke): void => {
    const N = 7, pos: number[] = [], uv: number[] = [], idx: number[] = [];
    for (let i = 0; i <= N; i++) {
      const u = i / N, { rad, ang, w } = f(u), s = Math.sin(ang), c = Math.cos(ang), t = (rad - 0.05) / (r - 0.05), face = hubFace + (lip - hubFace) * t * t, deep = Math.max(back, face - 0.036);
      for (const [x, a] of [[face - 0.006, -w], [face, -w * 0.55], [face, w * 0.55], [face - 0.006, w], [deep, w * 0.6], [deep, -w * 0.6]]) { pos.push(x, s * rad + c * a, c * rad - s * a); uv.push(u, 0); }
    }
    for (let i = 0; i < N; i++) for (let j = 0; j < 6; j++) { const a = i * 6 + j, b = i * 6 + ((j + 1) % 6); idx.push(a, b, a + 6, b, b + 6, a + 6); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); parts.push(g);
  };
  const out = (u: number): number => 0.05 + (r - 0.056) * u, turn = (k: number, n: number): number => (k / n) * Math.PI * 2;
  if (design === 1) for (let k = 0; k < 10; k++) for (const s of [1, -1]) bar(u => ({ rad: out(u), ang: turn(k, 10) + s * (0.16 + 0.31 * u), w: 0.0058 })); // lattice
  if (design === 2) for (let k = 0; k < 9; k++) bar(u => ({ rad: out(u), ang: turn(k, 9) + 0.6 * u * u, w: 0.012 + 0.016 * u })); // swept
  if (design === 4) for (let k = 0; k < 5; k++) for (const s of [1, -1]) bar(u => ({ rad: out(u), ang: turn(k, 5) + s * Math.atan((0.022 + 0.012 * u) / out(u)), w: 0.011 })); // twin
  if (design === 3) for (let k = 0; k < 5; k++) bar(u => ({ rad: out(u), ang: turn(k, 5), w: 0.03 - 0.008 * Math.sin(Math.PI * u) + 0.042 * u ** 4 })); // five broad blades
  const top = hubFace;
  parts.push(lathe([[0.072, back - 0.02], [0.07, top + 0.004], [0.052, top + 0.012], [0.034, top + 0.006], [0.03, top + 0.016], [0, top + 0.019]], 24));
  for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.008, 0.008, 0.016, 6); n.rotateZ(Math.PI / 2); const a = turn(k + 0.5, 5); n.translate(top + 0.012, Math.sin(a) * 0.053, Math.cos(a) * 0.053); parts.push(n); }
  const rim = mergeGeometries(parts)!; for (const g of parts) g.dispose(); return rim;
}
const indexed = (g: THREE.BufferGeometry): THREE.BufferGeometry => { g.setIndex([...Array(g.getAttribute('position').count).keys()]); return g; };

// Shared and kept: dressing a car never makes a second copy, so looks cannot pile up on the GPU.
const rims = new Map<string, THREE.BufferGeometry>();
export const rimFor = (id: CarId, design: number, front: boolean, p: WheelParts): THREE.BufferGeometry => {
  if (!design) return p.rim; const key = `${id}:${design}:${front}`; let g = rims.get(key); if (!g) rims.set(key, g = rimGeo(design, p)); return g;
};

// ---------- the tail, measured from the car itself: a height map of its last 1.4 m.
const CELL = 0.025, HX = 1.15, DEEP = 1.4, NX = Math.round((2 * HX) / CELL), NZ = Math.round(DEEP / CELL) + 8;
const OWN_WING = new Set<CarId>(['kagero', 'falke', 'aurelion']); // their factory wing lives in 'gloss' and comes off when another goes on
interface Tail { z0: number; end: number; at(x: number, z: number): number; max(half: number, a: number, b: number): number }
const tails = new Map<CarId, Tail>();
function tail(id: CarId, body: Model['body']): Tail {
  let t = tails.get(id); if (t) return t;
  const paint = body.get('paint')!; paint.computeBoundingBox(); const end = paint.boundingBox!.max.z, z0 = end - DEEP, map = new Float32Array(NX * NZ).fill(-1), a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3();
  for (const [name, g] of body) {
    if (name === 'gloss' && OWN_WING.has(id)) continue; const P = g.getAttribute('position'), I = g.index!.array;
    for (let i = 0; i < I.length; i += 3) {
      a.fromBufferAttribute(P, I[i]); b.fromBufferAttribute(P, I[i + 1]); c.fromBufferAttribute(P, I[i + 2]); if (Math.max(a.z, b.z, c.z) < z0) continue;
      const d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z); if (Math.abs(d) < 1e-9) continue;
      const ix = (v: number): number => Math.floor((v + HX) / CELL), iz = (v: number): number => Math.floor((v - z0) / CELL);
      for (let k = Math.max(0, iz(Math.min(a.z, b.z, c.z))); k <= Math.min(NZ - 1, iz(Math.max(a.z, b.z, c.z))); k++) for (let j = Math.max(0, ix(Math.min(a.x, b.x, c.x))); j <= Math.min(NX - 1, ix(Math.max(a.x, b.x, c.x))); j++) {
        const x = -HX + (j + 0.5) * CELL, z = z0 + (k + 0.5) * CELL, u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d, v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
        if (u >= -0.02 && v >= -0.02 && u + v <= 1.02) map[k * NX + j] = Math.max(map[k * NX + j], u * a.y + v * b.y + (1 - u - v) * c.y);
      }
    }
  }
  const at = (x: number, z: number): number => map[Math.min(NZ - 1, Math.max(0, Math.floor((z - z0) / CELL))) * NX + Math.min(NX - 1, Math.max(0, Math.floor((x + HX) / CELL)))];
  const max = (half: number, from: number, to: number): number => { let m = 0; for (let x = -half; x <= half; x += CELL) for (let z = from; z <= to; z += CELL) m = Math.max(m, at(x, z)); return m; };
  // Where the deck stops and the tail falls away, along the middle
  const deck = max(0.3, end - 0.45, end - 0.3); let lipZ = end - 0.35; for (let z = lipZ; z < end; z += CELL) if (at(0.1, z) > deck - 0.09) lipZ = z;
  tails.set(id, t = { z0, end: Math.min(lipZ, end - 0.04), at, max }); return t;
}
const cuts = new Map<CarId, Map<THREE.BufferGeometry, THREE.BufferGeometry>>();
/** The 'gloss' parts without the factory wing: whole solids standing clear above the body at the tail. Judged whole, so no part is left in shards and no panel gets a hole. */
export const noWing = (id: CarId, body: Model['body'], g: THREE.BufferGeometry): THREE.BufferGeometry => {
  if (!OWN_WING.has(id)) return g; let m = cuts.get(id); if (!m) cuts.set(id, m = new Map()); let out = m.get(g); if (out) return out;
  const t = tail(id, body), P = g.getAttribute('position'), I = g.index!.array, keep: number[] = [];
  // Vertices in one place are one point (flat shading splits them); triangles sharing points are one solid
  const up: number[] = [], at = new Map<string, number>(), point = Array.from({ length: P.count }, (_, i) => { const k = `${Math.round(P.getX(i) * 2000)},${Math.round(P.getY(i) * 2000)},${Math.round(P.getZ(i) * 2000)}`; let n = at.get(k); if (n === undefined) { at.set(k, n = up.length); up.push(n); } return n; });
  const root = (n: number): number => { while (up[n] !== n) n = up[n] = up[up[n]]; return n; };
  for (let i = 0; i < I.length; i += 3) for (const k of [1, 2]) up[root(point[I[i + k]])] = root(point[I[i]]);
  const solids = new Map<number, THREE.Box3>(), v = new THREE.Vector3();
  for (let i = 0; i < P.count; i++) { const n = root(point[i]); let b = solids.get(n); if (!b) solids.set(n, b = new THREE.Box3()); b.expandByPoint(v.fromBufferAttribute(P, i)); }
  for (let i = 0; i < I.length; i += 3) {
    const b = solids.get(root(point[I[i]]))!; b.getCenter(v); const under = t.at(v.x, v.z);
    if (!(b.min.z > t.z0 + 0.35 && b.min.y > 0.8 && v.y > (under < 0 ? 1 : under + 0.07))) keep.push(I[i], I[i + 1], I[i + 2]);
  }
  out = new THREE.BufferGeometry(); for (const [k, a] of Object.entries(g.attributes)) out.setAttribute(k, a); out.setIndex(keep); out.boundingSphere = g.boundingSphere; m.set(g, out); return out;
};

// ---------- wings. 1 lip in body colour, 2 low wing, 3 tall wing with end plates.
export interface Wing { paint?: THREE.BufferGeometry; gloss?: THREE.BufferGeometry }
const wings = new Map<string, Wing>();
/** A side outline (z back, y up) given thickness across the car. */
const slab = (pts: [z: number, y: number][], x: number, thick: number): THREE.BufferGeometry => {
  const s = new THREE.Shape(pts.map(([z, y]) => new THREE.Vector2(z, y))), g = new THREE.ExtrudeGeometry(s, { depth: thick, bevelEnabled: false }); g.rotateY(-Math.PI / 2); g.translate(x + thick / 2, 0, 0); return g;
};
export const wingFor = (id: CarId, design: number, body: Model['body']): Wing => {
  const key = `${id}:${design}`; let w = wings.get(key); if (w) return w; const t = tail(id, body), dim = FLEET[id].dim;
  if (design === 1) {
    const half = dim.trackR * 0.76, N = 36, pos: number[] = [], idx: number[] = [], uv: number[] = [];
    for (let i = 0; i <= N; i++) {
      // Each station finds its own trailing edge, so the lip follows the tail's curve in plan as well as in height
      const x = half * ((i / N) * 2 - 1), k = 1 - Math.abs(x / half) ** 6, ref = t.at(x, t.end - 0.16); let z = t.end - 0.16; while (z < t.end - 0.02 && t.at(x, z + CELL) > ref - 0.06) z += CELL; z -= 0.02;
      const y = t.at(x, z), front = t.at(x, z - 0.11);
      for (const [pz, py] of [[z - 0.11, front - 0.006], [z + 0.035, y + 0.008 + 0.052 * k], [z + 0.045, y + 0.038 * k], [z + 0.01, y - 0.02]]) { pos.push(x, py, pz); uv.push(0, 0); }
    }
    for (let i = 0; i < N; i++) for (let j = 0; j < 4; j++) { const a = i * 4 + j, b = i * 4 + ((j + 1) % 4); idx.push(a, a + 4, b, b, a + 4, b + 4); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
    const flat = g.toNonIndexed(); flat.computeVertexNormals(); g.dispose(); w = { paint: indexed(flat) };
  } else {
    const tall = design === 3, half = dim.trackR * (tall ? 0.95 : 0.82), chord = tall ? 0.27 : 0.2, mid = t.end - chord / 2 + (tall ? 0.04 : 0), y = t.max(half, mid - chord / 2 - 0.02, mid + chord / 2) + (tall ? 0.22 : 0.1), c = chord;
    const foil: [number, number][] = [[-0.5, 0.004], [-0.46, 0.018], [-0.25, 0.026], [0.1, 0.022], [0.5, 0.042], [0.5, 0.032], [0.15, 0.002], [-0.2, -0.006], [-0.44, -0.008]];
    const parts = [slab(foil.map(([u, v]) => [mid + u * c, y + v]), 0, half * 2)], xs = half * (tall ? 0.52 : 0.62);
    for (const x of [-xs, xs]) {
      // The foot follows the deck under it and sinks a little into it
      const a = mid - 0.09, b = mid + 0.015, foot = (z: number): number => { const v = t.at(x, z); return (v < 0 ? t.at(x, t.end - 0.05) : v) - 0.025; };
      parts.push(slab([[a, foot(a)], [b, foot(b)], [b + 0.045, y + 0.004], [b - 0.02, y + 0.004]], x, tall ? 0.022 : 0.03));
    }
    if (tall) for (const x of [-half, half]) parts.push(slab([[mid - c * 0.56, y - 0.035], [mid + c * 0.44, y - 0.06], [mid + c * 0.6, y - 0.045], [mid + c * 0.6, y + 0.07], [mid - c * 0.2, y + 0.06], [mid - c * 0.56, y + 0.02]], x, 0.014));
    else for (const x of [-half, half]) parts.push(slab([[mid - c * 0.5, y - 0.012], [mid + c * 0.53, y - 0.004], [mid + c * 0.53, y + 0.05], [mid - c * 0.45, y + 0.026]], x, 0.012));
    const gloss = mergeGeometries(parts)!; for (const g of parts) g.dispose(); w = { gloss: indexed(gloss) };
  }
  wings.set(key, w); return w;
};

// ---------- body kit: 1 a black front lip, 2 the lip and side skirts in body colour, 3 the full kit in black: a wider splitter, skirts and a rear diffuser.
// Each piece is laid along the car's own lower edge, measured from its body: the nose's foot, the sills between the arches, the tail's underside.
const KC = 0.02;
/** A depth map of the body seen along one axis: for each (u, v) cell the nearest surface w, from triangles whose points pass `use`. */
function depthMap(body: Model['body'], uv: (p: THREE.Vector3) => [number, number, number], u0: number, u1: number, v0: number, v1: number, keep: (a: number, b: number) => boolean): { at(u: number, v: number): number; nu: number; nv: number; u0: number; v0: number } {
  const nu = Math.ceil((u1 - u0) / KC), nv = Math.ceil((v1 - v0) / KC), map = new Float32Array(nu * nv).fill(NaN), a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3();
  for (const [name, g] of body) {
    if (name === 'glass' || name === 'lens' || name === 'drl' || name === 'tail' || name === 'plate') continue; const P = g.getAttribute('position'), I = g.index!.array;
    for (let i = 0; i < I.length; i += 3) {
      a.fromBufferAttribute(P, I[i]); b.fromBufferAttribute(P, I[i + 1]); c.fromBufferAttribute(P, I[i + 2]);
      const [au, av, aw] = uv(a), [bu, bv, bw] = uv(b), [cu, cv, cw] = uv(c), d = (bv - cv) * (au - cu) + (cu - bu) * (av - cv); if (Math.abs(d) < 1e-10) continue;
      for (let k = Math.max(0, Math.floor((Math.min(av, bv, cv) - v0) / KC)); k <= Math.min(nv - 1, Math.floor((Math.max(av, bv, cv) - v0) / KC)); k++) for (let j = Math.max(0, Math.floor((Math.min(au, bu, cu) - u0) / KC)); j <= Math.min(nu - 1, Math.floor((Math.max(au, bu, cu) - u0) / KC)); j++) {
        const x = u0 + (j + 0.5) * KC, y = v0 + (k + 0.5) * KC, l1 = ((bv - cv) * (x - cu) + (cu - bu) * (y - cv)) / d, l2 = ((cv - av) * (x - cu) + (au - cu) * (y - cv)) / d;
        if (l1 < -0.02 || l2 < -0.02 || l1 + l2 > 1.02) continue; const w = l1 * aw + l2 * bw + (1 - l1 - l2) * cw, m = map[k * nu + j]; if (Number.isNaN(m) || keep(w, m)) map[k * nu + j] = w;
      }
    }
  }
  return { at: (u, v) => map[Math.min(nv - 1, Math.max(0, Math.floor((v - v0) / KC))) * nu + Math.min(nu - 1, Math.max(0, Math.floor((u - u0) / KC)))], nu, nv, u0, v0 };
}
/** A closed tube through cross-sections, one ring of the same point count per station. */
const tube = (rings: [number, number, number][][]): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], m = rings[0].length;
  for (const r of rings) for (const [x, y, z] of r) { pos.push(x, y, z); uv.push(0, 0); }
  for (let i = 0; i + 1 < rings.length; i++) for (let j = 0; j < m; j++) { const a = i * m + j, b = i * m + ((j + 1) % m); idx.push(a, a + m, b, b, a + m, b + m); }
  for (const [ring, flip] of [[0, false], [rings.length - 1, true]] as const) for (let j = 1; j + 1 < m; j++) { const o = ring * m; idx.push(...(flip ? [o, o + j, o + j + 1] : [o, o + j + 1, o + j])); } // end caps
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
  const flat = g.toNonIndexed(); flat.computeVertexNormals(); g.dispose(); return indexed(flat);
};
export interface Kit { paint?: THREE.BufferGeometry; gloss?: THREE.BufferGeometry }
const kits = new Map<string, Kit>();
/** Lowest a kit piece may hang: clear of the road even over a kerb. */
const FLOOR = 0.075;
export const kitFor = (id: CarId, design: number, body: Model['body']): Kit => {
  const key = `${id}:${design}`; let k = kits.get(key); if (k) return k;
  const paint = body.get('paint')!; paint.computeBoundingBox(); const bb = paint.boundingBox!, dim = FLEET[id].dim, half = Math.max(-bb.min.x, bb.max.x), mid = (dim.axleF + dim.axleR) / 2;
  const front = -mid + dim.axleF, rear = -mid + dim.axleR; // the axles in the car's own frame (nose towards -z)
  // Seen from ahead: for each x and height, the frontmost surface; from behind, the rearmost; from the side, the outermost
  const nose = depthMap(body, p => [p.x, p.y, p.z], -half, half, 0, 0.8, (w, m) => w < m), back = depthMap(body, p => [p.x, p.y, p.z], -half, half, 0, 0.8, (w, m) => w > m);
  const side = depthMap(body, p => [p.z, p.y, Math.abs(p.x)], front, rear, 0, 0.8, (w, m) => w > m);
  /** The lowest height at u where the surface reaches far enough (ok): the foot of the bumper, not the floor pan behind it. */
  const low = (map: typeof nose, u: number, ok: (w: number) => boolean = () => true): number => { for (let v = 0; v < map.nv; v++) { const w = map.at(u, map.v0 + (v + 0.5) * KC); if (!Number.isNaN(w) && ok(w)) return map.v0 + v * KC; } return NaN; };
  const atNose = (w: number): boolean => w < bb.min.z + 0.3, atTail = (w: number): boolean => w > bb.max.z - 0.3;
  const parts: { paint: THREE.BufferGeometry[]; gloss: THREE.BufferGeometry[] } = { paint: [], gloss: [] };
  // The lip: a black blade under the nose that follows its plan, standing a little proud of it (a body-colour lip under a black chin read as a broken bumper)
  { const w = half * 0.88, N = 28, st: { x: number; y: number; z: number; e: number }[] = [];
    for (let i = 0; i <= N; i++) {
      const x = w * ((i / N) * 2 - 1), y0 = low(nose, x, atNose); if (Number.isNaN(y0)) continue;
      let z = nose.at(x, y0 + 0.03); if (Number.isNaN(z) || !atNose(z)) z = nose.at(x, y0 + 0.01); if (Number.isNaN(z)) continue; st.push({ x, y: Math.max(FLOOR, y0 - 0.004), z, e: 1 - Math.abs(x / w) ** 4 });
    }
    // smoothed across, so one odd cell of the measure does not put a step in the blade
    const sm = st.map((p, i) => { const n = st.slice(Math.max(0, i - 2), i + 3); return { ...p, y: Math.min(...n.map(q => q.y)), z: n.reduce((a, q) => a + q.z, 0) / n.length }; });
    const out = design === 3 ? 0.085 : 0.05, t = design === 3 ? 0.02 : 0.024;
    const rings = sm.map(({ x, y, z, e }): [number, number, number][] => { const o = out * (0.35 + 0.65 * e); return [[x, y + 0.012, z + 0.2], [x, y + 0.012, z + 0.01], [x, y - t * 0.3, z - o], [x, y - t, z - o + 0.012], [x, y - t, z + 0.2]]; });
    if (rings.length > 4) parts.gloss.push(tube(rings)); }
  // The skirts: a wedge along each sill between the arches, flush at the top and a few centimetres proud at the foot
  if (design >= 2) for (const s of [-1, 1]) {
    const a = front + dim.wheelR * 1.12, b = rear - dim.wheelR * 1.12, N = Math.max(6, Math.round((b - a) / 0.08)), rings: [number, number, number][][] = [];
    for (let i = 0; i <= N; i++) {
      const z = a + ((b - a) * i) / N, y0 = low(side, z); if (Number.isNaN(y0)) continue;
      let x = side.at(z, y0 + 0.035); if (Number.isNaN(x)) x = side.at(z, y0 + 0.01); if (Number.isNaN(x)) continue; const y = Math.max(FLOOR, y0 - 0.006), out = 0.04 * Math.min(1, i / 2, (N - i) / 2) + 0.008, h = 0.085;
      rings.push([[s * (x - 0.01), y + h, z], [s * (x + out), y + 0.012, z], [s * (x + out - 0.006), y - 0.012, z], [s * (x - 0.14), y - 0.012, z]].map(([px, py, pz]) => [px, py, pz] as [number, number, number]));
    }
    if (rings.length > 4) (design === 3 ? parts.gloss : parts.paint).push(tube(s < 0 ? rings : rings.reverse()));
  }
  // The diffuser: a ramp under the tail and four strakes across it
  if (design === 3) {
    const w = half * 0.62, ys: number[] = [], zs: number[] = []; for (let x = -w; x <= w; x += KC) { const y = low(back, x, atTail), z = back.at(x, y + 0.01); if (!Number.isNaN(y) && !Number.isNaN(z) && atTail(z)) { ys.push(y); zs.push(z); } }
    if (ys.length) {
      const y = Math.max(FLOOR, Math.min(...ys) - 0.004), z = Math.min(...zs), N = 12, rings: [number, number, number][][] = [];
      for (let i = 0; i <= N; i++) { const x = w * ((i / N) * 2 - 1); rings.push([[x, y + 0.01, z - 0.34], [x, y + 0.075, z + 0.015], [x, y + 0.055, z + 0.015], [x, y - 0.008, z - 0.34]]); }
      parts.gloss.push(tube(rings));
      for (const x of [-w * 0.72, -w * 0.25, w * 0.25, w * 0.72]) parts.gloss.push(slab([[z - 0.3, y], [z + 0.012, y + 0.055], [z + 0.012, y - 0.03], [z - 0.3, y - 0.012]], x, 0.012));
    }
  }
  const join = (g: THREE.BufferGeometry[]): THREE.BufferGeometry | undefined => { if (!g.length) return undefined; const m = mergeGeometries(g.map(x => x.index ? x : indexed(x)))!; for (const x of g) x.dispose(); return m; };
  kits.set(key, k = { paint: join(parts.paint), gloss: join(parts.gloss) }); return k;
};

// ---------- stripes: painted by the paint shader from the point's place on the car, so they follow every curve.
export interface Livery { uStripe: { value: number }; uStripeC: { value: THREE.Color }; uSide: { value: THREE.Vector2 }; uDoor: { value: THREE.Vector2 } }
/** Adds the stripe to a paint material, after whatever it already patches. Returns the values to change. */
export const livery = (m: THREE.Material, id: CarId): Livery => {
  const d = FLEET[id].dim, u: Livery = { uStripe: { value: 0 }, uStripeC: { value: new THREE.Color(0xffffff) }, uSide: { value: new THREE.Vector2(d.wheelR * 1.22, d.trackR * 0.86) }, uDoor: { value: new THREE.Vector2(-0.12, d.wheelR * 1.75) } } /* the car is drawn about the middle of its wheelbase, nose towards -z */, was = m.onBeforeCompile.bind(m);
  m.onBeforeCompile = (s, r) => {
    was(s, r); Object.assign(s.uniforms, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vCar;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvCar=position;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
varying vec3 vCar; uniform float uStripe; uniform vec3 uStripeC; uniform vec2 uSide; uniform vec2 uDoor;
float band(float v,float a,float b){ float w=max(fwidth(v),1e-4); return smoothstep(a-w,a+w,v)-smoothstep(b-w,b+w,v); }`).replace('#include <color_fragment>', `#include <color_fragment>
{ float ax=abs(vCar.x),k=0.;
  // stickers 5 to 7: a race roundel with a one on each door, three arrows along the sill, a chequered band over the car
  if(uStripe>6.5) { vec2 c=floor(vCar.xz/.07); k=band(vCar.x,-.21,.21)*step(.5,mod(c.x+c.y,2.))*smoothstep(uSide.x+.26,uSide.x+.34,vCar.y); }
  else if(uStripe>5.5) { float f=fract((vCar.z+abs(vCar.y-uSide.x-.04)*.9)/.2); k=step(uSide.y,ax)*band(f,.0,.32)*band(vCar.z,uDoor.x-.55,uDoor.x+.35)*band(vCar.y,uSide.x-.08,uSide.x+.16); }
  else if(uStripe>4.5) { vec2 q=vec2(vCar.z-uDoor.x,vCar.y-uDoor.y); float r=length(q); k=step(uSide.y,ax)*(band(r,.15,.2)+band(q.x,-.022,.022)*band(q.y,-.095,.095)+band(sign(vCar.x)*q.x-q.y*.45,.02,.06)*band(q.y,.04,.095)); }
  else if(uStripe>3.5) k=band(vCar.x,-.5,-.3)+band(vCar.x,-.26,-.22);
  else if(uStripe>2.5) k=step(uSide.y,ax)*(band(vCar.y,uSide.x-.05,uSide.x+.025)+band(vCar.y,uSide.x+.045,uSide.x+.062));
  else if(uStripe>1.5) k=band(ax,-1.,.17)+band(ax,.2,.235);
  else if(uStripe>.5) k=band(ax,.055,.215);
  diffuseColor.rgb=mix(diffuseColor.rgb,uStripeC,clamp(k,0.,1.)); }`);
  };
  m.customProgramCacheKey = () => 'livery'; return u;
};
