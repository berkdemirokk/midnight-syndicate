import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { BodySurface, type V3 } from './surface';
import { Cutter, Projector } from './cutter';
import type { CarDesign } from './design';
import type { P2 } from './field';
import { detail } from './detail';
import { cockpit, driver, opening } from './open';

import type { Mat, Quality } from './design';
export type PartMap = Map<Mat, THREE.BufferGeometry>;

let MID = 0; // set per design: the middle of the wheelbase sits at the origin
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

/** Blades across every grille and intake that faces forward, back or sideways: cut from the recessed mesh itself, so they fill exactly
 * its opening. Each has a face and a top that catches the light, standing off the mesh, which is what gives the duct its depth. */
const slats = (pc: { pos: number[]; nrm: number[]; idx: number[] }, STEP: number, put: (m: Mat, g: THREE.BufferGeometry) => void): void => {
  const OUT = 0.024, TALL = 0.009, pos: number[] = [], nrm: number[] = [], idx: number[] = [];
  const quad = (c: V3[], n: V3): void => { const i = pos.length / 3; for (const [s, y, z] of c) { pos.push(z, y, s - MID); nrm.push(n[2], n[1], n[0]); } idx.push(i, i + 1, i + 2, i + 2, i + 1, i + 3); };
  for (let t = 0; t < pc.idx.length; t += 3) {
    const at = (k: number, A: number[]): V3 => { const i = pc.idx[t + k] * 3; return [A[i], A[i + 1], A[i + 2]]; };
    const P = [at(0, pc.pos), at(1, pc.pos), at(2, pc.pos)], n = at(0, pc.nrm);
    if (Math.abs(n[1]) > 0.55) continue; // a vent in the bonnet's top has its own slats
    const lo = Math.min(P[0][1], P[1][1], P[2][1]), hi = Math.max(P[0][1], P[1][1], P[2][1]);
    for (let y = Math.ceil(lo / STEP) * STEP; y <= hi; y += STEP) {
      const cross: V3[] = [];
      for (let k = 0; k < 3; k++) { const a = P[k], b = P[(k + 1) % 3]; if ((a[1] < y) !== (b[1] < y)) { const u = (y - a[1]) / (b[1] - a[1]); cross.push([a[0] + (b[0] - a[0]) * u, y, a[2] + (b[2] - a[2]) * u]); } }
      if (cross.length !== 2) continue;
      const front = cross.map(([s, h, z]): V3 => [s + n[0] * OUT, h, z + n[2] * OUT]);
      quad([[front[0][0], y - TALL, front[0][2]], [front[1][0], y - TALL, front[1][2]], front[0], front[1]], n);
      quad([front[0], front[1], cross[0], cross[1]], [n[0] * 0.3, 0.95, n[2] * 0.3]);
    }
  }
  if (idx.length) put('gloss', orient(geom(pos, nrm, new Array((pos.length / 3) * 2).fill(0), idx)));
};

export function buildBody(design: CarDesign, q: Quality): PartMap {
  const { body, regions, shutLines, dim: DIM } = design; MID = (DIM.axleF + DIM.axleR) / 2;
  const bag = new Map<Mat, THREE.BufferGeometry[]>();
  const put = (m: Mat, g: THREE.BufferGeometry, both = true): void => { const l = bag.get(m) ?? []; l.push(g); if (both) l.push(mirror(g)); bag.set(m, l); };
  const surf = new BodySurface(body);
  const [du, dv, ds] = q === 'hero' ? [5, 4, 1.35] : q === 'race' ? [2.4, 2.2, 3] : [1.2, 1.1, 8];
  const cut = new Cutter(surf, du, dv, ds);
  if (design.open) cut.cut(opening(design.open)); // first, so no region claims what is taken out
  for (const r of regions) cut.cut(r);
  cut.finish('paint');
  for (const [m, pc] of cut.pieces) {
    const pos: number[] = [], nrm: number[] = [];
    for (let i = 0; i < pc.pos.length; i += 3) { pos.push(pc.pos[i + 2], pc.pos[i + 1], pc.pos[i] - MID); nrm.push(pc.nrm[i + 2], pc.nrm[i + 1], pc.nrm[i]); }
    put(m as Mat, orient(geom(pos, nrm, pc.uv, pc.idx)));
    if (m === 'mesh' && q !== 'far') slats(pc, q === 'hero' ? 0.055 : 0.08, put);
  }
  if (design.open) cockpit({ put, plate, tube, blob, proj: undefined as never, w, mid: MID, q }, design.open, surf);
  if (q === 'far' && !design.farExtras) { if (design.detail) detail({ put, plate, tube, blob, proj: undefined as never, w, mid: MID, q }, design.detail, bag); return merge(bag); }

  const proj = new Projector(surf);
  if (q === 'far') { const k = { put, plate, tube, blob, proj, w, mid: MID, q }; design.farExtras!(k); if (design.detail) detail(k, design.detail, bag); return merge(bag); }
  // A panel gap: a dark slot between two lips of paint turned towards and away from the sky, so it reads as a groove from 6 m
  for (const l of shutLines) {
    const half = q === 'race' ? 0.0046 : 0.0036;
    const pts: P2[] = [];
    const cv = new THREE.CatmullRomCurve3(l.pts.map(([a, b]) => new THREE.Vector3(a, b, 0)), false, 'catmullrom', 0.3), n = Math.ceil(cv.getLength() / (q === 'race' ? 0.06 : 0.025));
    for (let i = 0; i <= n; i++) { const p = cv.getPoint(i / n); pts.push([p.x, p.y]); }
    const hit = pts.map(([a, b]) => { const h = proj.find(l.view, a, b, l.where); return { p: w(l.warp ? l.warp(h.p) : h.p), n: new THREE.Vector3(h.n[2], h.n[1], h.n[0]) }; });
    // at race detail only the lines seen from behind and beside keep their lips
    const lip = q === 'race' ? 0.008 : 0.006, strips: [Mat, number, number, number][] = [['line', -half, half, 0], ...(q === 'race' && !l.race ? [] : [['paint', half, half + lip, -0.75], ['paint', -half - lip, -half, 0.75]] as [Mat, number, number, number][])];
    for (const [m, a, b, lean] of strips) {
      const P: number[] = [], N: number[] = [], U: number[] = [], I: number[] = [];
      hit.forEach((h, i) => {
        const t = hit[Math.min(i + 1, n)].p.clone().sub(hit[Math.max(i - 1, 0)].p).normalize();
        // An end on the centre plane is cut square to it, so the mirrored half meets it flush instead of leaving a notch
        const seam = (i === 0 || i === n) && Math.abs(h.p.x) < 1e-4 && Math.abs(t.x) > 0.3, hn = seam ? h.n.clone().setX(0).normalize() : h.n;
        if (seam) t.set(Math.sign(t.x), 0, 0);
        const side = t.cross(hn).normalize(), tilt = hn.clone().addScaledVector(side, lean).normalize();
        for (const k of [a, b]) { const v = h.p.clone().addScaledVector(side, k).addScaledVector(hn, 0.0016); P.push(v.x, v.y, v.z); N.push(tilt.x, tilt.y, tilt.z); U.push(0, 0); }
        if (i) { const j = i * 2; I.push(j - 2, j - 1, j, j, j - 1, j + 1); }
      });
      put(m, orient(geom(P, N, U, I)));
    }
  }

  design.extras({ put, plate, tube, blob, proj, w, mid: MID, q });
  if (design.detail) detail({ put, plate, tube, blob, proj, w, mid: MID, q }, design.detail, bag); // before the cabin: placed on what is seen from outside

  if (design.cabin) design.cabin({ put, plate, tube, blob, proj, w, mid: MID, q }); else if (!design.open) {
  // Cabin: tub, dash, seats, wheel. Seen only through tinted glass.
  put('cabin', plate([[1.75, 0.6], [1.95, 0.9], [2.15, 0.9], [2.25, 0.6], [3.2, 0.6], [3.35, 0.93], [3.9, 0.93], [3.9, 0.5], [1.75, 0.5]], 'side', -0.66, 1.32, 0), false);
  for (const z of [0.36, -0.36]) { put('cabin', blob([2.92, 0.83, z], [0.075, 0.3, 0.22], 3.2), false); put('cabin', blob([2.98, 1.1, z], [0.05, 0.085, 0.12], 3), false); }
  const sw = new THREE.TorusGeometry(0.17, 0.014, 8, 28); sw.rotateX(-0.35); sw.translate(-0.36, 0.93, 2.32 - MID); put('cabin', clean(sw), false);
  driver({ put, plate, tube, blob, proj, w, mid: MID, q }, 2.32, 0.93, -0.36);
  }
  // Wheel housings
  if (!design.ownHousings && design.housing !== false) for (const s of [DIM.axleF, DIM.axleR]) {
    // Housing radius follows the tyre; points that would sink under the road are lifted to a flat floor, so no dark wedge shows below the arch
    const HR = Math.max(0.42, DIM.wheelR + 0.05), floor = (g: THREE.BufferGeometry): THREE.BufferGeometry => { const p = g.getAttribute('position'); for (let i = 0; i < p.count; i++) p.setY(i, Math.max(0.03, p.getY(i))); g.computeVertexNormals(); return g; };
    const c = new THREE.CylinderGeometry(HR, HR, 0.36, 28, 1, true); c.rotateZ(Math.PI / 2); c.translate(0.76, DIM.wheelR + 0.01, s - MID); put('cabin', clean(floor(c)));
    const d = new THREE.CircleGeometry(HR, 28); d.rotateY(Math.PI / 2); d.translate(0.58, DIM.wheelR + 0.01, s - MID); put('cabin', clean(floor(d)));
  }
  return merge(bag);
}
function merge(bag: Map<Mat, THREE.BufferGeometry[]>): PartMap {
  const out: PartMap = new Map();
  for (const [m, l] of bag) out.set(m, mergeGeometries(l.map(g => { const c = clean(g); if (!c.getAttribute('uv')) c.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(c.getAttribute('position').count * 2), 2)); return c; }))!);
  return out;
}

