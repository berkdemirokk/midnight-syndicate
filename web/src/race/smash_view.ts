/** Cones in one instanced draw and the road's boxes in a second; everything on the pavements is one more mesh, built with the city's own builder
 *  and painted cells and drawn with its material, its pieces moved in place when they fly. Only what is within sight of the camera is drawn.
 *  It also tells the moments (world/moments.ts) when the line is in sight on the last lap. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { SERCE_PAINTS, serce } from '../car/serce';
import type { Race } from './sim';
import { BARRIER, BINS, CAFE, CART, CONE, CRATE, BOARD, MARKET, NASONE, NEWS, PARASOL, PIECE, POST, RAIL, SCOOTER, TEA, VENDING, type Smash, type Thing } from './smash';
import { CRATE as SLATS, STRIPE } from './world/atlas';
import { cafe } from './world/dress';
import { hr } from './world/hour';
import { Bag, KERB, Layout, hex, seeded, type Look } from './world/kit';
import { cue } from './world/moments';
import { bins, blob, cart, vending } from './world/props';

/** width, height, length along the road, colours taken in turn: the road's boxes, by kind */
const SIZE: Record<number, [number, number, number, number[]]> = {
  [BARRIER]: [0.45, 0.75, 1.7, [0xeeece4, 0xee3020]], [CRATE]: [0.65, 0.65, 0.65, [0xac8454]], [BOARD]: [1.1, 0.9, 0.12, [0xffe020]], [POST]: [0.09, 0.9, 0.09, [0xc8ccd0]], [RAIL]: [0.07, 0.24, 3.2, [0xf0f0ea, 0xe03424]],
};
/** How far off a thing is still drawn, metres. */
const SEEN = 150;

/** Colour with the light painted on, brightest from above. */
const paint = (g: THREE.BufferGeometry, r: number, gr: number, b: number): THREE.BufferGeometry => {
  const geo = g.toNonIndexed(), n = geo.getAttribute('normal'), col = new Float32Array(n.count * 3);
  for (let i = 0; i < n.count; i++) { const k = 0.6 + 0.4 * Math.max(0, n.getY(i)) + 0.18 * Math.abs(n.getZ(i)); col.set([r * k, gr * k, b * k], i * 3); }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.deleteAttribute('uv'); g.dispose(); return geo;
};
const merge = (parts: THREE.BufferGeometry[]): THREE.BufferGeometry => { const out = mergeGeometries(parts)!; for (const p of parts) p.dispose(); return out; };
/** Stands on its foot: the middle of each is half its height up. */
const cone = (): THREE.BufferGeometry => merge([
  paint(new THREE.BoxGeometry(0.46, 0.06, 0.46).translate(0, -0.33, 0), 0.04, 0.04, 0.045),
  paint(new THREE.CylinderGeometry(0.1, 0.17, 0.3, 8, 1, true).translate(0, -0.15, 0), 1, 0.22, 0.02),
  paint(new THREE.CylinderGeometry(0.07, 0.1, 0.16, 8, 1, true).translate(0, 0.08, 0), 1.5, 1.45, 1.35),
  paint(new THREE.CylinderGeometry(0.025, 0.07, 0.2, 8).translate(0, 0.26, 0), 1, 0.22, 0.02),
]);
/** A unit box banded with darker strips: a crate's frame, a barrier's waist, a board's stripes. */
const slab = (): THREE.BufferGeometry => merge([
  paint(new THREE.BoxGeometry(1, 1, 1), 1, 1, 1),
  ...[-0.36, 0, 0.36].map(y => paint(new THREE.BoxGeometry(1.04, 0.13, 1.04).translate(0, y, 0), 0.2, 0.2, 0.2)),
]);

const WOOD: Look = { c: hex(0x8a5a30), gloss: 0.35 }, IRON: Look = { c: hex(0x1c1e20), gloss: 0.6 };
/** The pavement's things, each about its own foot, front to +z, on the pavement (KERB up). */
const MODEL: Record<number, (b: Bag, k: number) => void> = {
  [CART]: b => void cart(b, true),
  [TEA]: b => {
    const y = KERB, straw = [hex(0xc8a060), hex(0x9a7038)];
    b.lathe([[0.3, 0.44], [0.38, 0.45], [0.39, 0.48], [0.37, 0.5], [0, 0.5]], 14, j => (j < 3 ? WOOD : { c: hex(0xb8864c), gloss: 0.5 }), 0, y); for (let i = 0; i < 3; i++) { const a = (i / 3) * Math.PI * 2; b.tube([[Math.sin(a) * 0.3, y, Math.cos(a) * 0.3], [Math.sin(a) * 0.14, y + 0.45, Math.cos(a) * 0.14]], 0.022, 4, WOOD); }
    for (const [x, z] of [[-0.14, 0.08], [0.16, -0.05]]) { b.lathe([[0.06, 0.5], [0.062, 0.51], [0, 0.51]], 8, { c: hex(0xe8e4da), gloss: 0.6 }, x, y, z); b.lathe([[0.022, 0.51], [0.033, 0.535], [0.021, 0.57], [0.032, 0.61]], 8, { c: hex(0x9a2408), glow: 0.35, gloss: 1 }, x, y, z); b.lathe([[0.033, 0.605], [0.034, 0.615]], 8, { c: hex(0xd8b060), gloss: 1 }, x, y, z); }
    for (const x of [-0.62, 0.62]) { b.lathe([[0.18, 0.27], [0.2, 0.3], [0.19, 0.34], [0.15, 0.34], [0.1, 0.345], [0.05, 0.345], [0, 0.35]], 10, j => ({ c: straw[j % 2] }), x, y); for (const [p, q] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) b.tube([[x + p * 0.16, y, q * 0.16], [x + p * 0.11, y + 0.3, q * 0.11]], 0.018, 4, WOOD); for (const e of [-0.135, 0.135]) { b.tube([[x - 0.135, y + 0.12, e], [x + 0.135, y + 0.12, e]], 0.01, 3, WOOD); b.tube([[x + e, y + 0.12, -0.135], [x + e, y + 0.12, 0.135]], 0.01, 3, WOOD); } }
  },
  [VENDING]: (b, k) => {
    const v0 = b.c.length; vending(b, 0, 0, 1 + (k % 2)); const y = KERB, on = hr.lamp > 0; // the city's own machine, with a third row and the coin panel
    // out on the pavement its window stands in the open: at night dimmed, or the bloom swallows the cans
    // (at night alpha is the brightness, as sqrt(m / 16): Bag.point)
    if (!hr.sun) for (let i = v0 + 3; i < b.c.length; i += 4) if (b.c[i] > 0.19) b.c[i] = Math.max(0.19, b.c[i] * 0.72);
    for (let i = 0; i < 5; i++) { const x = -0.34 + i * 0.152; b.box(0.07, 0.14, 0.012, x + 0.035, y + 0.62, 0.312, { c: hex([0x2a70c0, 0xd8d8d0, 0xc04028, 0x30884a, 0xe0b030][(i + k) % 5]), glow: on ? 0.5 : 0.2 }, 'flr'); b.box(0.05, 0.02, 0.012, x + 0.035, y + 0.52, 0.312, { c: [0.4, 0.8, 1], glow: on ? 1.2 : 0.3 }, 'f'); }
    b.box(0.13, 0.3, 0.02, 0.36, y + 0.38, 0.31, { c: hex(0x9aa0a4), gloss: 0.9 }, 'ftlr'); b.box(0.02, 0.07, 0.012, 0.36, y + 0.46, 0.325, { c: [0, 0, 0] }, 'f'); b.box(0.97, 0.08, 0.62, 0, y + 1.86, 0, { c: hex(0x60666a), gloss: 0.6 }, 'lrtf');
  },
  [SCOOTER]: (b, k) => { const u = b.part(0, KERB, 0); serce(b, SERCE_PAINTS[k % SERCE_PAINTS.length], true); u(); },
  [PARASOL]: b => {
    const y = KERB, red: Look = { c: hex(0xb8100c), gloss: 0.2 }, dark: Look = { c: hex(0x6a0806) };
    b.box(1.8, 0.07, 0.78, 0, y + 0.44, 0, red, 'lrtfk'); for (const s of [-1, 1]) { b.quad([-0.9 * s, y + 0.2, 0.4 * s], [0.9 * s, y + 0.2, 0.4 * s], [0.9 * s, y + 0.44, 0.39 * s], [-0.9 * s, y + 0.44, 0.39 * s], red); for (let i = 0; i < 18; i++) b.box(0.03, 0.07, 0.01, -0.85 * s + s * i * 0.1, y + 0.165, 0.4 * s, dark, 'fk'); }
    for (const x of [-0.75, 0.75]) for (const z of [-0.3, 0.3]) b.box(0.07, 0.42, 0.07, x, y + 0.21, z, WOOD, 'lrfk'); b.lathe([[0.04, 0.48], [0.05, 0.56], [0.045, 0.57]], 8, { c: hex(0x4a6a58), gloss: 0.7 }, -0.4, y);
    b.tube([[1.2, y, 0], [1.2, y + 2.2, 0]], 0.022, 6, { c: hex(0xb89a60), gloss: 0.5 }); b.lathe([[1.0, 1.86], [0.99, 1.9], [0.62, 2.06], [0.25, 2.19], [0.05, 2.24], [0, 2.3]], 16, j => (j === 0 ? dark : red), 1.2, y);
    for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2; b.tube([[1.2, y + 1.8, 0], [1.2 + Math.cos(a) * 0.95, y + 1.875, Math.sin(a) * 0.95]], 0.008, 3, { c: hex(0xc8a868) }); }
  },
  [NASONE]: b => {
    const y = KERB, iron: Look = { c: hex(0x39423e), gloss: 0.7 }, rim: Look = { c: hex(0x5a6660), gloss: 0.9 };
    b.lathe([[0.22, 0], [0.22, 0.05], [0.17, 0.08], [0.14, 0.14], [0.125, 0.8], [0.155, 0.82], [0.155, 0.87], [0.12, 0.89], [0.12, 1.0], [0.16, 1.03], [0.155, 1.09], [0.11, 1.15], [0.05, 1.18], [0.05, 1.2], [0, 1.23]], 14, j => (j === 5 || j === 6 || j === 9 || j === 10 ? rim : iron), 0, y);
    b.tube([[0, y + 0.74, 0.1], [0, y + 0.76, 0.22], [0, y + 0.73, 0.3], [0, y + 0.65, 0.33]], [0.035, 0.032, 0.028, 0.024], 8, rim); b.tube([[0, y + 0.65, 0.335], [0, y + 0.4, 0.37], [0, y + 0.02, 0.39]], [0.007, 0.008, 0.012], 5, { c: [0.25, 0.36, 0.45], glow: hr.sun ? 0 : 0.35, gloss: 1 });
    b.lathe([[0.2, 0.012], [0.18, 0.02], [0, 0.02]], 12, IRON, 0, y, 0.39);
  },
  [CAFE]: (b, k) => cafe(b, seeded(k + 3), true, true),
  [BINS]: b => bins(b),
  [NEWS]: (b, k) => {
    const y = KERB, body: Look = { c: hex([0x1c4a38, 0x24486a, 0x6a2420][k % 3]), gloss: 0.6 }, trim: Look = { c: hex(0xd8d0b8), gloss: 0.4 };
    b.box(1.5, 2.0, 0.8, 0, y + 1.0, -0.1, body, 'lrtk'); b.box(1.5, 0.75, 0.1, 0, y + 0.375, 0.35, body, 'lrtf'); b.box(1.62, 0.05, 0.3, 0, y + 0.79, 0.42, trim, 'lrtfk'); b.quad([-0.74, y + 0.8, 0.02], [0.74, y + 0.8, 0.02], [0.74, y + 1.9, 0.02], [-0.74, y + 1.9, 0.02], { c: hex(0x14120e) });
    for (let j = 0; j < 3; j++) for (let i = 0; i < 6; i++) b.box(0.19, 0.27, 0.02, -0.6 + i * 0.24, y + 1.0 + j * 0.33, 0.05 + (2 - j) * 0.03, { c: hex([0xe8e4da, 0xc83020, 0x2a6ac0, 0xe0b020, 0x3a8a50][(i * 2 + j + k) % 5]) }, 'ft');
    b.lathe([[1.05, 2.0], [1.05, 2.07], [0.8, 2.14], [0.45, 2.3], [0.1, 2.38], [0, 2.46]], 8, j => (j === 0 ? trim : body), 0, y, -0.1); b.quad([-0.85, y + 1.82, 0.75], [0.85, y + 1.82, 0.75], [0.8, y + 2.03, 0.3], [-0.8, y + 2.03, 0.3], { c: [1, 1, 1], cell: STRIPE[k % 2] });
  },
  [MARKET]: (b, k) => {
    const y = KERB, fruit = [0xe87c10, 0xc01c14, 0x7aa020, 0xd8b018];
    for (const [i, x] of [-0.6, 0, 0.6].entries()) { b.box(0.55, 0.3, 0.45, x, y + 0.15, 0, { c: [1, 1, 1], cell: SLATS }, 'lrtfk'); const c: Look = { c: hex(fruit[(i + k) % 4]), gloss: 0.6 }; for (let j = 0; j < 11; j++) blob(b, [0.075, 0.07, 0.075], [x - 0.18 + (j % 4) * 0.12 + (j > 7 ? 0.04 : 0), y + 0.33 + (j > 7 ? 0.07 : 0), j > 7 ? 0.02 : -0.14 + Math.floor(j / 4) * 0.14], c, 6, 4); }
  },
};
/** A soft dark patch under a thing, so it stands on the ground and not above it. */
const FOOT: Record<number, [number, number, number]> = { [CART]: [0.95, 0.5, 0], [TEA]: [0.9, 0.42, 0], [VENDING]: [0.58, 0.42, 0], [SCOOTER]: [0.3, 0.85, 0], [PARASOL]: [1.05, 0.55, 0], [NASONE]: [0.3, 0.34, 0.1], [CAFE]: [1.0, 1.0, 0], [BINS]: [0.55, 0.3, 0], [NEWS]: [0.95, 0.65, 0], [MARKET]: [1.0, 0.36, 0] };

/** The pavement's things as one mesh. Vertices are stored about the mesh's middle; `rest` keeps them as built. */
class Kerb {
  readonly mesh: THREE.Mesh; private readonly rest: Float32Array; private readonly all: Uint16Array | Uint32Array; private readonly piece: Int16Array;
  private readonly span: [number, number][] = []; private readonly foot: [number, number][] = [];
  private readonly M = new THREE.Matrix4(); private readonly R = new THREE.Matrix4(); private readonly T = new THREE.Matrix4(); private readonly from: Float32Array;
  constructor(private readonly smash: Smash, mat: THREE.Material) {
    const t = smash.track, b = new Bag(new Layout(t)), piece: number[] = [], upto: number[] = [];
    this.from = new Float32Array(smash.n * 4); for (let i = 0; i < smash.n; i++) this.from.set([smash.x[i], smash.y[i], smash.z[i], smash.h[i]], i * 4);
    smash.things.forEach((th: Thing, k) => {
      const v0 = b.p.length / 3, [hw, hd, off] = FOOT[th.what]; b.at(th.s, th.d, 0, th.rot);
      for (const [w, a] of [[1.25, 0.28], [0.85, 0.5]]) { b.quad([-hw * w, KERB + 0.006 + a * 0.004, off + hd * w], [hw * w, KERB + 0.006 + a * 0.004, off + hd * w], [hw * w, KERB + 0.006 + a * 0.004, off - hd * w], [-hw * w, KERB + 0.006 + a * 0.004, off - hd * w], { c: [0, 0, 0], glow: 1 }); for (let j = 1; j <= 4; j++) b.a[b.a.length - j] = a; }
      this.foot.push([v0, b.p.length / 3]); for (let v = v0; v < b.p.length / 3; v++) piece.push(-1);
      const v1 = b.p.length / 3; MODEL[th.what](b, k);
      // each vertex goes with the piece it is nearest to; a triangle keeps together because its corners are close
      for (let v = v1; v < b.p.length / 3; v++) { let best = th.first, far = Infinity; for (let j = th.first; j < th.first + th.n; j++) { const d = (b.p[v * 3] - smash.x[j]) ** 2 + (b.p[v * 3 + 1] - smash.y[j]) ** 2 + (b.p[v * 3 + 2] - smash.z[j]) ** 2; if (d < far) { far = d; best = j; } } piece.push(best); }
      upto.push(b.p.length / 3);
    });
    this.mesh = b.mesh(mat); this.mesh.frustumCulled = false; this.piece = Int16Array.from(piece);
    const g = this.mesh.geometry; this.rest = (g.getAttribute('position').array as Float32Array).slice(); this.all = (g.index!.array as Uint16Array).slice();
    for (let k = 0, i = 0; k < upto.length; k++) { const a = i; while (i < this.all.length && this.all[i] < upto[k]) i += 3; this.span.push([a, i]); }
    g.setDrawRange(0, 0);
  }
  /** Draw only the things near (x, z). */
  near(x: number, z: number): void {
    const g = this.mesh.geometry, to = g.index!.array as Uint16Array; let n = 0;
    this.smash.things.forEach((th, k) => { const i = th.first; if (Math.hypot(this.from[i * 4] - x, this.from[i * 4 + 2] - z) < SEEN) for (let j = this.span[k][0]; j < this.span[k][1]; j++) to[n++] = this.all[j]; });
    g.setDrawRange(0, n); g.index!.needsUpdate = true;
  }
  /** Move the pieces that have been hit to where they are now. */
  move(): void {
    const s = this.smash, P = this.mesh.geometry.getAttribute('position') as THREE.BufferAttribute, p = P.array as Float32Array, o = this.mesh.position, r = this.rest; let last = -2, hit = false;
    for (let v = 0; v < this.piece.length; v++) {
      const i = this.piece[v]; if (i < 0 || !s.state[i]) continue;
      if (i !== last) { last = i; const f = i * 4; this.M.makeTranslation(s.x[i] - o.x, s.y[i] - o.y, s.z[i] - o.z).multiply(this.R.makeRotationY(s.h[i])).multiply(this.R.makeRotationX(s.tip[i])).multiply(this.R.makeRotationY(-this.from[f + 3])).multiply(this.T.makeTranslation(o.x - this.from[f], o.y - this.from[f + 1], o.z - this.from[f + 2])); }
      const e = this.M.elements, x = r[v * 3], y = r[v * 3 + 1], z = r[v * 3 + 2]; p[v * 3] = e[0] * x + e[4] * y + e[8] * z + e[12]; p[v * 3 + 1] = Math.max(0.02 - o.y, e[1] * x + e[5] * y + e[9] * z + e[13]); /* a wide piece on its side would sink into the street */ p[v * 3 + 2] = e[2] * x + e[6] * y + e[10] * z + e[14]; hit = true;
    }
    // the shade goes with the thing: folded away once it has been knocked over
    s.things.forEach((th, k) => { if (s.state[th.first]) { const [a, b] = this.foot[k]; for (let v = a; v < b; v++) { p[v * 3] = r[a * 3]; p[v * 3 + 1] = r[a * 3 + 1]; p[v * 3 + 2] = r[a * 3 + 2]; } hit = true; } });
    if (hit) P.needsUpdate = true;
  }
  dispose(): void { this.mesh.geometry.dispose(); }
}

export class SmashView {
  private readonly cones: THREE.InstancedMesh; private readonly boxes: THREE.InstancedMesh; private readonly skin = new THREE.MeshBasicMaterial({ vertexColors: true });
  private readonly road: number[] = []; private readonly o = new THREE.Object3D(); private readonly hue = new THREE.Color();
  private readonly eye = new THREE.Vector3(1e9, 0, 0); private readonly was = new THREE.Vector3(1e9, 0, 0); private kerb?: Kerb; private moving = false;
  constructor(private readonly parent: THREE.Object3D, private readonly smash: Smash) {
    this.skin.color.setScalar(hr.sun ? 1.5 : 0.62); this.o.rotation.order = 'YXZ';
    for (let i = 0; i < smash.n; i++) if (smash.kind[i] !== PIECE) this.road.push(i);
    const cones = this.road.filter(i => smash.kind[i] === CONE).length;
    this.cones = new THREE.InstancedMesh(cone(), this.skin, cones); this.boxes = new THREE.InstancedMesh(slab(), this.skin, this.road.length - cones);
    this.boxes.setColorAt(0, this.hue); this.cones.count = this.boxes.count = 0;
    for (const m of [this.cones, this.boxes]) { m.frustumCulled = false; parent.add(m); } // spread round the whole lap
    // told of the camera just before each picture; what is in sight is worked out again every 8 m
    this.cones.onBeforeRender = (_r, _s, cam) => { cam.getWorldPosition(this.eye); };
    this.boxes.onBeforeRender = this.cones.onBeforeRender;
  }
  /** The road's things within sight, packed to the front of the two instanced meshes. */
  private place(): void {
    const s = this.smash, o = this.o, e = this.eye; let c = 0, b = 0;
    for (const i of this.road) {
      if (Math.hypot(s.x[i] - e.x, s.z[i] - e.z) > SEEN) continue;
      const k = s.kind[i], down = s.state[i] === 2, size = SIZE[k], high = k === CONE ? 0.72 : size[1];
      // tipped over, it rests on its side and not half in the road
      o.position.set(s.x[i], s.y[i] + (down ? (k === CONE ? 0.17 : Math.min(size[0], size[2]) / 2) : high / 2), s.z[i]); o.rotation.set(s.tip[i], s.h[i], 0);
      if (k === CONE) o.scale.setScalar(1); else o.scale.set(size[0], size[1], size[2]);
      o.updateMatrix();
      if (k === CONE) this.cones.setMatrixAt(c++, o.matrix); else { this.boxes.setMatrixAt(b, o.matrix); this.boxes.setColorAt(b++, this.hue.setHex(size[3][i % size[3].length])); }
    }
    this.cones.count = c; this.boxes.count = b; this.cones.instanceMatrix.needsUpdate = this.boxes.instanceMatrix.needsUpdate = true; this.boxes.instanceColor!.needsUpdate = true;
  }
  /** The city's own material is found on its own meshes, once they are in: no second copy of the painted cells, no new shader. */
  private borrow(): void {
    let mat: THREE.Material | undefined; this.parent.traverse(o => { const m = (o as THREE.Mesh).material as THREE.ShaderMaterial | undefined; if (!mat && m?.uniforms?.shMap && m.uniforms.map && m.uniforms.nz) mat = m; });
    if (mat && this.smash.things.length) { this.kerb = new Kerb(this.smash, mat); this.parent.add(this.kerb.mesh); this.was.x = 1e9; }
  }
  update(race: Race): void {
    if (cue.bare) return;
    cue.final = race.player.progress(race.track) > race.laps * race.track.length - 330;
    if (!this.kerb) this.borrow();
    // one pass more after the last has stopped, so it is drawn where it came to rest
    const now = this.smash.flying > 0, moved = now || this.moving, far = Math.hypot(this.eye.x - this.was.x, this.eye.z - this.was.z) > 8;
    if (this.eye.x > 1e8) { const p = race.track.at(race.player.s, race.player.d); this.eye.set(p.x, 0, p.z); }
    this.moving = now; if (moved) this.kerb?.move();
    if (far) { this.was.copy(this.eye); this.kerb?.near(this.eye.x, this.eye.z); }
    if (far || moved) this.place();
  }
  dispose(): void { cue.final = false; for (const m of [this.cones, this.boxes]) { this.parent.remove(m); m.geometry.dispose(); m.dispose(); } if (this.kerb) { this.parent.remove(this.kerb.mesh); this.kerb.dispose(); } this.skin.dispose(); }
}
