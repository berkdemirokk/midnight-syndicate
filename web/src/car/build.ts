import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { BodySurface, type V3 } from './surface';
import { Cutter, Projector } from './cutter';
import { body, regions, shutLines, DIM, S, F, R } from './kagero';
import type { P2 } from './field';
import { wheelParts } from './wheel';

export type Mat = 'paint' | 'gloss' | 'trim' | 'glass' | 'mesh' | 'drl' | 'tail' | 'chrome' | 'line' | 'lens' | 'cabin' | 'plate';
export type Quality = 'hero' | 'race' | 'far';
export type PartMap = Map<Mat, THREE.BufferGeometry>;

export const MID = (DIM.axleF + DIM.axleR) / 2;
/** Design space (s, y, z) to world: forward is -Z, up is +Y. */
const w = (p: V3): THREE.Vector3 => new THREE.Vector3(p[2], p[1], p[0] - MID);

const geom = (pos: number[], nrm: number[], uv: number[], idx: number[]): THREE.BufferGeometry => {
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nrm, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
};
/** Winding follows the stored normals, so front faces are right after mapping and mirroring. */
const orient = (g: THREE.BufferGeometry): THREE.BufferGeometry => {
  const p = g.getAttribute('position'), n = g.getAttribute('normal'), ix = g.getIndex()!;
  const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), m = new THREE.Vector3();
  for (let t = 0; t < ix.count; t += 3) {
    const i = ix.getX(t), j = ix.getX(t + 1), k = ix.getX(t + 2);
    a.fromBufferAttribute(p, i); b.fromBufferAttribute(p, j).sub(a); c.fromBufferAttribute(p, k).sub(a); b.cross(c);
    m.fromBufferAttribute(n, i).add(c.fromBufferAttribute(n, j)).add(c.fromBufferAttribute(n, k));
    if (b.dot(m) < 0) { ix.setX(t + 1, k); ix.setX(t + 2, j); }
  }
  return g;
};
const mirror = (g: THREE.BufferGeometry): THREE.BufferGeometry => {
  const o = g.clone(), p = o.getAttribute('position'), n = o.getAttribute('normal');
  for (let i = 0; i < p.count; i++) { p.setX(i, -p.getX(i)); n.setX(i, -n.getX(i)); }
  return orient(o);
};
const clean = (g: THREE.BufferGeometry): THREE.BufferGeometry => {
  const i = g.index ? g : (() => { const n = g.getAttribute('position').count; g.setIndex([...Array(n).keys()]); return g; })();
  for (const k of Object.keys(i.attributes)) if (!['position', 'normal', 'uv'].includes(k)) i.deleteAttribute(k);
  return i;
};
/** Outline drawn in a view plane, given thickness along the third axis, with a small bevel that catches light. */
const plate = (pts: P2[], view: 'side' | 'front' | 'top', at: number, thick: number, bevel = 0.004): THREE.BufferGeometry => {
  const sh = new THREE.Shape(pts.map(([a, b]) => new THREE.Vector2(a, b)));
  const g = clean(new THREE.ExtrudeGeometry(sh, { depth: thick, bevelEnabled: bevel > 0, bevelSize: bevel, bevelThickness: bevel, bevelSegments: 2, curveSegments: 8 }));
  const p = g.getAttribute('position');
  for (let i = 0; i < p.count; i++) {
    const a = p.getX(i), b = p.getY(i), c = p.getZ(i) + at;
    const q = view === 'side' ? w([a, b, c]) : view === 'front' ? w([c, b, a]) : w([a, c, b]);
    p.setXYZ(i, q.x, q.y, q.z);
  }
  const flat = clean(g.toNonIndexed()); flat.computeVertexNormals();
  // The axis swap mirrors the shape; turn faces outwards by checking against the centroid of each extruded solid.
  flat.computeBoundingBox(); let vol = 0; const P = flat.getAttribute('position'), A = new THREE.Vector3(), B = new THREE.Vector3(), C = new THREE.Vector3();
  for (let i = 0; i < P.count; i += 3) { A.fromBufferAttribute(P, i); B.fromBufferAttribute(P, i + 1); C.fromBufferAttribute(P, i + 2); vol += A.dot(B.cross(C)); }
  if (vol < 0) { const ix = flat.getIndex()!; for (let i = 0; i < ix.count; i += 3) { const j = ix.getX(i + 1); ix.setX(i + 1, ix.getX(i + 2)); ix.setX(i + 2, j); } flat.computeVertexNormals(); }
  return flat;
};
const tube = (pts: V3[], r: number, closed = false): THREE.BufferGeometry =>
  clean(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(w), closed, 'catmullrom', 0.05), pts.length * 6, r, 8, closed));
const blob = (c: V3, r: V3, pow = 2.6): THREE.BufferGeometry => {
  const g = new THREE.SphereGeometry(1, 24, 16), p = g.getAttribute('position');
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), k = Math.pow(Math.abs(x) ** pow + Math.abs(y) ** pow + Math.abs(z) ** pow, -1 / pow);
    p.setXYZ(i, x * k * r[2] + c[2], y * k * r[1] + c[1], z * k * r[0] + c[0] - MID);
  }
  g.computeVertexNormals(); return clean(g);
};

export function buildBody(q: Quality): PartMap {
  const bag = new Map<Mat, THREE.BufferGeometry[]>();
  const put = (m: Mat, g: THREE.BufferGeometry, both = true): void => { const l = bag.get(m) ?? []; l.push(g); if (both) l.push(mirror(g)); bag.set(m, l); };
  const surf = new BodySurface(body);
  const [du, dv, ds] = q === 'hero' ? [5, 4, 1.35] : q === 'race' ? [2.4, 2.2, 3] : [1.2, 1.1, 8];
  const cut = new Cutter(surf, du, dv, ds);
  for (const r of regions) cut.cut(r);
  cut.finish('paint');
  for (const [m, pc] of cut.pieces) {
    const pos: number[] = [], nrm: number[] = [];
    for (let i = 0; i < pc.pos.length; i += 3) { pos.push(pc.pos[i + 2], pc.pos[i + 1], pc.pos[i] - MID); nrm.push(pc.nrm[i + 2], pc.nrm[i + 1], pc.nrm[i]); }
    put(m as Mat, orient(geom(pos, nrm, pc.uv, pc.idx)));
  }
  if (q === 'far') return merge(bag);

  const proj = new Projector(surf);
  if (q === 'hero') for (const l of shutLines) {
    const pos: number[] = [], nrm: number[] = [], uv: number[] = [], idx: number[] = [];
    const pts: P2[] = [];
    const cv = new THREE.CatmullRomCurve3(l.pts.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'catmullrom', 0.3), n = Math.ceil(cv.getLength() / 0.025);
    for (let i = 0; i <= n; i++) { const p = cv.getPoint(i / n); pts.push([p.x, p.y]); }
    const hit = pts.map(([a, b]) => { const h = proj.find(l.view, a, b, l.where); return { p: w(h.p), n: new THREE.Vector3(h.n[2], h.n[1], h.n[0]) }; });
    hit.forEach((h, i) => {
      const t = hit[Math.min(i + 1, n)].p.clone().sub(hit[Math.max(i - 1, 0)].p).normalize(), side = t.cross(h.n).normalize();
      for (const k of [-1, 1]) { const v = h.p.clone().addScaledVector(side, k * 0.0022).addScaledVector(h.n, 0.0012); pos.push(v.x, v.y, v.z); nrm.push(h.n.x, h.n.y, h.n.z); uv.push(0, 0); }
      if (i) { const a = i * 2; idx.push(a - 2, a - 1, a, a, a - 1, a + 1); }
    });
    put('line', orient(geom(pos, nrm, uv, idx)));
  }

  // Splitter: follows the plan shape of the nose
  put('trim', plate([[0.03, 0], [0.045, 0.3], [0.15, 0.5], [0.28, 0.72], [0.42, 0.9], [0.52, 0.965], [0.6, 0.965], [0.6, 0]], 'top', 0.082, 0.02));
  put('trim', plate([S(208, 578), S(222, 548), S(250, 538), S(250, 594), S(208, 594)], 'side', 0.95, 0.012, 0.002));
  // Sill blade with the raised fin in front of the rear wheel
  put('trim', plate([S(575, 576), S(1105, 570), S(1188, 516), S(1337, 514), S(1337, 596), S(575, 596)], 'side', 0.9, 0.07));
  // Rear corner aprons, diffuser fins, exhaust
  for (const x of [322, 452]) put('trim', plate([S(1740, 548), S(1822, 480), S(1828, 480), S(1822, 585), S(1740, 592)], 'side', R(x, 0)[0] - 0.005, 0.01, 0.002));
  const ex = [R(552, 664), R(716, 664), R(692, 728), R(578, 728)];
  const frame: V3[] = []; ex.forEach((p, i) => { const n = ex[(i + 1) % 4]; for (const t of [0.08, 0.5, 0.92]) frame.push([4.475, p[1] + (n[1] - p[1]) * t, p[0] + (n[0] - p[0]) * t]); });
  put('chrome', tube(frame, 0.009, true), false);
  put('gloss', plate(ex, 'front', 4.44, 0.015, 0), false);

  // Rear wing: aerofoil blade, end plates, swan supports
  const foil: P2[] = [[4.02, 1.185], [4.06, 1.215], [4.16, 1.232], [4.28, 1.25], [4.4, 1.283], [4.4, 1.277], [4.28, 1.232], [4.16, 1.205], [4.06, 1.185]];
  put('gloss', plate(foil, 'side', -0.8, 1.6, 0.002), false);
  put('gloss', plate([S(1640, 122), S(1712, 72), S(1846, 46), S(1812, 112), S(1650, 126)], 'side', 0.8, 0.012));
  put('gloss', plate([S(1688, 112), S(1762, 104), S(1744, 208), S(1650, 192)], 'side', 0.38, 0.014));

  // Door mirrors
  put('gloss', blob([2.1, 1.02, 0.905], [0.085, 0.052, 0.105], 2.8)); put('paint', blob([2.09, 1.032, 0.905], [0.082, 0.045, 0.1], 2.8));
  put('gloss', tube([[2.04, 0.94, 0.78], [2.06, 0.965, 0.82], [2.09, 0.99, 0.87]], 0.016));

  // Door handle, bonnet slats, projector lenses
  const h = proj.find('side', S(1182, 258)[0], S(1182, 258)[1], p => p[2] > 0.7);
  put('paint', blob([h.p[0], h.p[1], h.p[2] + 0.004], [0.11, 0.017, 0.012], 2.4));
  for (let i = 0; i < 6; i++) {
    const s = 0.93 + i * 0.075, y = proj.find('top', s, 0.1, p => p[1] > 0.6).p[1];
    put('gloss', plate([[s - 0.03, y - 0.036], [s + 0.03, y - 0.004], [s + 0.034, y - 0.008], [s - 0.026, y - 0.04]], 'side', 0, 0.25 + i * 0.013, 0.001));
  }
  for (const [x, y] of [[168, 438], [262, 462]]) {
    const c = F(x, y), l = proj.find('front', c[0], c[1], p => p[0] < 1);
    put('chrome', blob([l.p[0] + 0.03, c[1], c[0]], [0.03, 0.02, 0.036], 3)); put('lens', blob([l.p[0] + 0.012, c[1], c[0]], [0.022, 0.012, 0.026], 3));
  }
  // Number plate
  const pl = new THREE.PlaneGeometry(0.46, 0.1); pl.translate(0, (R(0, 520)[1]), 4.462 - MID); put('plate', clean(pl), false);

  // Cabin: tub, dash, seats, wheel. Seen only through tinted glass.
  put('cabin', plate([[1.75, 0.6], [1.95, 0.9], [2.15, 0.9], [2.25, 0.6], [3.2, 0.6], [3.35, 0.93], [3.9, 0.93], [3.9, 0.5], [1.75, 0.5]], 'side', -0.66, 1.32, 0), false);
  for (const z of [0.36, -0.36]) { put('cabin', blob([2.92, 0.83, z], [0.075, 0.3, 0.22], 3.2), false); put('cabin', blob([2.98, 1.1, z], [0.05, 0.085, 0.12], 3), false); }
  const sw = new THREE.TorusGeometry(0.17, 0.014, 8, 28); sw.rotateX(-0.35); sw.translate(-0.36, 0.93, 2.32 - MID); put('cabin', clean(sw), false);
  // Wheel housings
  for (const s of [DIM.axleF, DIM.axleR]) {
    const c = new THREE.CylinderGeometry(0.42, 0.42, 0.36, 28, 1, true); c.rotateZ(Math.PI / 2); c.translate(0.76, DIM.wheelR + 0.01, s - MID); put('cabin', clean(c));
    const d = new THREE.CircleGeometry(0.42, 28); d.rotateY(Math.PI / 2); d.translate(0.58, DIM.wheelR + 0.01, s - MID); put('cabin', clean(d));
  }
  return merge(bag);
}
function merge(bag: Map<Mat, THREE.BufferGeometry[]>): PartMap {
  const out: PartMap = new Map();
  for (const [m, l] of bag) out.set(m, mergeGeometries(l.map(g => { const c = clean(g); if (!c.getAttribute('uv')) c.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(c.getAttribute('position').count * 2), 2)); return c; }))!);
  return out;
}

export const WHEELS = [
  { x: DIM.trackF, z: DIM.axleF - MID, front: true }, { x: -DIM.trackF, z: DIM.axleF - MID, front: true },
  { x: DIM.trackR, z: DIM.axleR - MID, front: false }, { x: -DIM.trackR, z: DIM.axleR - MID, front: false },
];
export { DIM, wheelParts };
