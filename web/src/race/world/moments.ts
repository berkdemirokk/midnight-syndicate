/** Things that happen beside and over the road as the player comes by: a sea over the quay, pigeons going up, petals or leaves on the wind, a
 *  train over a bridge, a boat or a tram going by, a helicopter's searchlight, fireworks on the last lap. A picture only, driven by where the
 *  camera is; nothing here is solid and nothing hangs lower than 6.2 m over the road. Ordinary meshes and basic materials, so whatever bends the
 *  road bends them. Each city's line in PLAN says what it follows; sizes and colour families only, no names, no liveries. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { PlaceId } from '../place';
import type { Near } from '../sim';
import { hr } from './hour';
import { H, seeded, type Layout } from './kit';
import { time } from './shader';

/** Set by the race: the player is on the last lap, so the line has its fireworks (review: ?fireworks). */
/** ?bare also leaves out the breakables' picture (smash_view.ts). */
export const cue = { bare: typeof location !== 'undefined' && location.search.includes('bare'), final: false };
// review only: ?fireworks, and ?moment=seconds holds every moment at that age for a picture
const asked = new URLSearchParams(typeof location === 'undefined' ? '' : location.search), review = asked.has('fireworks'), bare = asked.has('bare'), held = asked.has('moment') ? Number(asked.get('moment')) : undefined;

type What = 'wave' | 'birds' | 'petals' | 'train' | 'heli' | 'boat' | 'tram';
/** [what, metres round the lap] */
const PLAN: Record<PlaceId, [What, number][]> = {
  // Bosphorus shore: the south-wester throws the sea over the quay road; pigeons on the pavements (gulls and ferries are already out there)
  coast: [['wave', 150], ['wave', 330], ['birds', 1000]],
  // Uludag: birds lift out of the forest on the climb
  uludag: [['birds', 700], ['birds', 1700]],
  // Beyoglu: the pigeons of the squares; a police helicopter at night. Its red tram runs on the race road, so none is driven through the cars
  beyoglu: [['birds', 300], ['heli', 900]],
  // Nisantasi: plane leaves off the avenue's trees, pigeons
  nisantasi: [['petals', 420], ['birds', 1200]],
  // Galata: pigeons under the tower, leaves in the steep lanes
  galata: [['birds', 380], ['petals', 1500]],
  // Bagdat Avenue: long rows of plane trees, so leaves
  bagdat: [['petals', 900], ['heli', 1770]],
  // Yildirim quarter: pigeons over the flats
  yildirim: [['birds', 250], ['heli', 1300]],
  // Balat: pigeons of the old lanes (the Golden Horn lies flat: no surf)
  balat: [['birds', 190], ['birds', 370]],
  // Tokyo: an elevated loop-line train, 20 m stainless cars, 2.95 m wide, a yellow-green band
  tokyo: [['train', 250], ['heli', 900]],
  // Naples Lungomare: storm seas break over Via Caracciolo; pigeons
  napoli: [['wave', 260], ['birds', 1500]],
  // Como: a white two-deck passenger boat with a dark hull line on the lake, blossom off the lakeside gardens
  como: [['boat', 340], ['petals', 1550]],
  // Rome: pigeons
  roma: [['birds', 300], ['birds', 1200]],
  // Osaka: pigeons along the canal (a boat on the water sat hidden behind the quay, so none), a helicopter at night
  osaka: [['birds', 420], ['heli', 900]],
  // Kyoto: cherry petals
  kyoto: [['petals', 220], ['petals', 950]],
  // Izmir Kordon: the sea over the quay, pigeons, and a tram on grass track (as the Konak line runs along the shore boulevard, not the Kordon itself)
  izmir: [['wave', 240], ['tram', 560], ['birds', 1400]],
  // Ankara: the pigeons of the old squares, poplar and plane leaves
  ankara: [['birds', 380], ['petals', 900]],
};
const BLOW: Partial<Record<PlaceId, number[]>> = { kyoto: [0xffc4d6, 0xffe0e8, 0xf49ab6], como: [0xf2f0e8, 0xf0b0c8, 0xd86890] };
const LEAVES = [0xd89020, 0xb85818, 0x98a030];

/** A plain colour with light painted on from above. */
const tint = (g: THREE.BufferGeometry, hex: number, glow = 0): THREE.BufferGeometry => {
  const geo = g.index ? g.toNonIndexed() : g, n = geo.getAttribute('normal'), col = new Float32Array(n.count * 3), c = new THREE.Color(hex), night = hr.sun ? 1.4 : 0.55;
  for (let i = 0; i < n.count; i++) { const k = glow || (0.6 + 0.4 * Math.max(0, n.getY(i)) + 0.15 * Math.abs(n.getZ(i))) * night; col.set([c.r * k, c.g * k, c.b * k], i * 3); }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.deleteAttribute('uv'); return geo;
};
const box = (w: number, h: number, d: number, x: number, y: number, z: number, hex: number, glow = 0): THREE.BufferGeometry => tint(new THREE.BoxGeometry(w, h, d).translate(x, y, z), hex, glow);

/** The bridge the train crosses: x across the road, legs on the pavements, underside 6.4 m up. */
const bridge = (half: number): THREE.BufferGeometry => {
  const parts = [box(58, 0.5, 4.4, 0, 6.65, 0, 0x6a6e70)];
  for (const z of [-2.2, 2.2]) { parts.push(box(58, 0.9, 0.25, 0, 7.25, z, 0x8a9092)); for (let x = -27; x <= 27; x += 3) parts.push(box(0.18, 0.9, 0.35, x, 7.25, z, 0x6a7274)); }
  for (const x of [-half, half]) for (const z of [-1.6, 1.6]) parts.push(box(0.6, 6.4, 0.6, x, 3.2, z, 0x8a9092), box(0.8, 1.1, 0.8, x, 0.55, z, 0xd0a020));
  return mergeGeometries(parts)!;
};
/** Two cars at their real size (19.5 m long, 2.95 wide, roof 3.6 m over the rail), running along x with their wheels at y = 0. */
const train = (): THREE.BufferGeometry => {
  const parts: THREE.BufferGeometry[] = [];
  for (const x of [-10, 10]) { parts.push(box(19.5, 2.5, 2.95, x, 2.35, 0, 0xc4c8cc), box(18.5, 0.25, 2.3, x, 3.7, 0, 0x70767a), box(19.52, 0.3, 2.99, x, 1.4, 0, 0x8ccc30), box(14, 0.6, 2, x, 0.55, 0, 0x202224));
    for (let w = -8; w <= 8; w += 2) parts.push(box(1.4, 0.95, 3.01, x + w, 2.55, 0, 0xfff0d0, hr.sun ? 0.25 : 2.2)); }
  return mergeGeometries(parts)!;
};
/** A flat four-cornered face, painted like the rest. */
const face = (a: number[], b: number[], c: number[], d: number[], hex: number, glow = 0): THREE.BufferGeometry => {
  const g = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([...a, ...b, ...c, ...a, ...c, ...d], 3)); g.computeVertexNormals(); return tint(g, hex, glow);
};
/** A rounded body along z: cross-sections [z, half width, bottom, top] joined by a profile of [width, height] shares from keel to roof,
 *  both sides, closed over the top and at the two ends. paint(section, band) colours it. */
const loft = (secs: number[][], prof: number[][], paint: (i: number, j: number) => number): THREE.BufferGeometry[] => {
  const out: THREE.BufferGeometry[] = [], at = (i: number, j: number, e: number): number[] => { const [z, w, lo, hi] = secs[i]; return [e * w * prof[j][0], lo + (hi - lo) * prof[j][1], z]; }, top = prof.length - 1;
  for (let i = 0; i + 1 < secs.length; i++) { for (let j = 0; j < top; j++) { out.push(face(at(i, j, 1), at(i + 1, j, 1), at(i + 1, j + 1, 1), at(i, j + 1, 1), paint(i, j))); out.push(face(at(i + 1, j, -1), at(i, j, -1), at(i, j + 1, -1), at(i + 1, j + 1, -1), paint(i, j))); }
    out.push(face(at(i, top, 1), at(i + 1, top, 1), at(i + 1, top, -1), at(i, top, -1), paint(i, top))); }
  for (const i of [0, secs.length - 1]) for (let j = 0; j < top; j++) out.push(i ? face(at(i, j, -1), at(i, j, 1), at(i, j + 1, 1), at(i, j + 1, -1), paint(i, j)) : face(at(i, j, 1), at(i, j, -1), at(i, j + 1, -1), at(i, j + 1, 1), paint(i, j)));
  return out;
};
/** The lake's passenger boat: a curved hull with its dark waterline, two decks of windows, rails, a wheelhouse and a funnel. Keel at y = 0, bow to -z. */
const boat = (): THREE.BufferGeometry => {
  const white = 0xeceae4, navy = 0x14284a, glass = 0x1c2830, lit = hr.sun ? 0 : 0.6, pane = hr.sun ? glass : 0xffe4b0;
  const parts = loft([[-16, 0.12, 0.9, 2.5], [-14, 1.4, 0.3, 2.25], [-11, 2.5, 0.05, 2.05], [-6, 3.1, 0, 1.9], [5, 3.15, 0, 1.9], [11, 2.95, 0.05, 1.95], [15, 2.4, 0.4, 2.05]],
    [[0.45, 0], [0.82, 0.22], [0.92, 0.42], [0.95, 0.5], [1, 0.86], [1.02, 0.9], [1, 1]], (_i, j) => (j < 2 ? 0x7a1c18 : j === 2 ? 0x101418 : j === 4 ? navy : white));
  const deck = (z0: number, z1: number, w: number, y0: number, y1: number): void => {
    parts.push(...loft([[z0, w * 0.45, y0, y1 - 0.2], [z0 + 1.2, w, y0, y1], [z1 - 0.6, w, y0, y1], [z1, w * 0.85, y0, y1 - 0.1]], [[1, 0], [1, 0.82], [0.94, 0.95], [0.8, 1]], () => white));
    for (const e of [-1, 1]) for (let z = z0 + 1.5; z + 1 < z1 - 0.6; z += 1.35) parts.push(face([e * (w + 0.01), y0 + 0.75, z], [e * (w + 0.01), y0 + 0.75, z + 1.05], [e * (w + 0.01), y1 - 0.55, z + 1.05], [e * (w + 0.01), y1 - 0.55, z], pane, lit));
  };
  deck(-9.5, 11, 2.5, 1.9, 4.1); deck(-6, 6, 1.9, 4.1, 6); parts.push(box(2.6, 1, 2.2, 0, 6.45, -3.6, white), box(2.64, 0.45, 2.24, 0, 6.6, -3.6, glass), box(2.9, 0.12, 2.5, 0, 7.02, -3.6, navy));
  parts.push(tint(new THREE.CylinderGeometry(0.55, 0.65, 1.7, 12).translate(0, 6.8, 2.2), white), tint(new THREE.CylinderGeometry(0.58, 0.6, 0.45, 12).translate(0, 7.35, 2.2), navy), box(0.07, 2.6, 0.07, 0, 8.2, -3.6, 0x30343a));
  // rails round the main deck and the first roof
  for (const [z0, z1, w, y] of [[-11, 14, 2.75, 1.95], [-7.5, 10, 2.35, 4.1]]) for (const e of [-1, 1]) { parts.push(box(0.05, 0.05, z1 - z0, e * w, y + 1, (z0 + z1) / 2, 0x30343a), box(0.03, 0.03, z1 - z0, e * w, y + 0.55, (z0 + z1) / 2, 0x30343a)); for (let z = z0; z <= z1; z += 1.6) parts.push(box(0.05, 1, 0.05, e * w, y + 0.5, z, 0x30343a)); }
  return mergeGeometries(parts)!;
};
/** A low-floor city tram, three sections: sloping rounded noses with windscreens, doors, window posts, bogie skirts and roof units; 2.4 m wide,
 *  along z, its rail heads at y = 0. */
const tram = (): THREE.BufferGeometry => {
  const white = 0xdfe2e0, teal = 0x14808a, glass = hr.sun ? 0x5c7280 : 0x18222c, /* by day a pane shows the sky */ dark = 0x202428, lit = hr.sun ? 0 : 0.5, pane = hr.sun ? glass : 0xffe6b8;
  const nose = [[-15.2, 0.6, 0.6, 1.75], [-14.9, 0.95, 0.4, 2.35], [-14, 1.13, 0.32, 3.05], [-12.6, 1.2, 0.3, 3.35]];
  const parts = loft([...nose, ...nose.map(([z, w, lo, hi]) => [-z, w, lo, hi]).reverse()], [[0.9, 0], [1, 0.08], [1, 0.22], [1, 0.34], [1, 0.76], [0.97, 0.86], [0.86, 0.95], [0.6, 1]],
    (i, j) => { const end = i < 3 || i > 3; return j === 0 ? dark : j === 2 ? teal : end && (j === 4 || (j === 3 && i !== 0 && i !== 6)) ? glass : j >= 6 ? 0x8a9094 : white; });
  for (const e of [-1, 1]) {
    const x = e * 1.215, side = (z0: number, z1: number, y0: number, y1: number, hex: number, glow = 0, out = 0): void => { parts.push(face([x + e * out, y0, z0], [x + e * out, y0, z1], [x + e * out, y1, z1], [x + e * out, y1, z0], hex, glow)); };
    for (const m of [-10, 0, 10]) { for (const d of [m - 2.6, m + 2.6]) { side(d - 0.75, d + 0.75, 0.42, 2.62, dark); for (const z of [d - 0.67, d + 0.05]) side(z, z + 0.62, 0.75, 2.5, pane, lit * 0.8, 0.008); } // doors: two leaves in a dark frame
      for (const [z0, z1] of [[m - 4.4, m - 3.55], [m - 1.65, m - 0.55], [m - 0.45, m + 0.65], [m + 0.75, m + 1.65], [m + 3.55, m + 4.4]]) side(z0, z1, 1.45, 2.55, pane, lit); }
    for (const z of [-11.5, -1.6, 1.6, 11.5]) parts.push(box(0.14, 0.55, 2.6, e * 1.17, 0.5, z, 0x30343a), box(0.12, 0.6, 0.6, e * 1.05, 0.3, z - 0.75, 0x121416), box(0.12, 0.6, 0.6, e * 1.05, 0.3, z + 0.75, 0x121416));
  }
  for (const z of [-5, 5]) parts.push(box(2.46, 2.95, 0.55, 0, 1.85, z, 0x2a2e32));
  for (const z of [-10, -1.5, 8.5]) parts.push(box(1.5, 0.28, 3, 0, 3.52, z, 0x767c80), box(1.1, 0.14, 1.2, 0, 3.72, z + 0.4, 0x50565a));
  parts.push(box(0.06, 0.9, 0.06, 0, 4.1, 1, dark), box(1.6, 0.05, 0.1, 0, 4.55, 1, dark));
  for (const z of [-15.14, 15.14]) for (const x of [-0.38, 0.38]) parts.push(box(0.16, 0.09, 0.08, x, 0.95, z, z < 0 ? 0xfff4d0 : 0xd02018, hr.sun ? 1 : 3));
  return mergeGeometries(parts)!;
};
const heli = (): THREE.BufferGeometry => mergeGeometries([
  tint(new THREE.SphereGeometry(1.5, 8, 6).scale(0.8, 0.8, 1.5), 0x2a3444), box(0.35, 0.35, 4.2, 0, 0.35, 3.6, 0x2a3444), box(0.12, 1.3, 0.6, 0, 0.9, 5.6, 0xc8302c),
  box(9.5, 0.06, 0.28, 0, 1.45, 0, 0x16181c), box(0.28, 0.06, 9.5, 0, 1.45, 0, 0x16181c), box(0.15, 0.6, 0.15, 0, 1.2, 0, 0x16181c),
  ...[-0.9, 0.9].map(x => box(0.14, 0.14, 2.8, x, -1.45, 0, 0x16181c)), box(0.3, 0.3, 0.3, 0, -1.2, -1.2, 0xffffff, 6), box(0.25, 0.25, 0.25, 0, 0.3, 5.9, 0xff2010, 6),
])!;

/** Reduced motion: no flashes and no sweeping beam. */
const calm = asked.has('reduced') || (typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches);
/** A soft round spot, for spray, sparks and (drawn long) the searchlight. */
const spot = (): THREE.Texture => { const n = 32, d = new Uint8Array(n * n * 4); for (let i = 0; i < n * n; i++) { const r = Math.hypot((i % n) / (n - 1) - 0.5, Math.floor(i / n) / (n - 1) - 0.5) * 2, v = Math.round(255 * Math.max(0, 1 - r) ** 1.5); d.set([v, v, v, 255], i * 4); } const t = new THREE.DataTexture(d, n, n); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return t; };

interface Event { what: What; s: number; t0: number; }

export const moments = (lay: Layout): THREE.Group => {
  if (bare) return new THREE.Group(); // ?bare: the city without any of this, to measure what it costs
  const t = lay.t, L = t.length, root = new THREE.Group(), r = seeded(4077), night = !hr.sun;
  const events: Event[] = PLAN[t.place].filter(([w]) => w !== 'heli' || night).map(([what, s]) => ({ what, s, t0: -1 }));
  const many = (geo: THREE.BufferGeometry, mat: THREE.Material, cap: number): THREE.InstancedMesh => { const m = new THREE.InstancedMesh(geo, mat, cap); m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); m.setColorAt(0, new THREE.Color(1, 1, 1)); m.count = 0; m.frustumCulled = false; root.add(m); return m; };
  // two wings meeting in a shallow V over an upright sliver of body: a pigeon when large and grey, a petal or a leaf when small and coloured
  const wing = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([0, 0, -0.18, -0.5, 0.2, 0.08, 0, 0, 0.2, 0, 0, -0.18, 0, 0, 0.2, 0.5, 0.2, 0.08, 0, -0.05, -0.3, 0, 0.3, -0.12, 0, -0.02, 0.36], 3));
  const map = spot(), plane = new THREE.PlaneGeometry(1, 1);
  const flakes = many(wing, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }), 90);
  const puffs = many(plane, new THREE.MeshBasicMaterial({ color: night ? 0x8a96a8 : 0xffffff, alphaMap: map, transparent: true, opacity: 0.75, depthWrite: false }), 110);
  const sparks = many(plane.clone(), new THREE.MeshBasicMaterial({ alphaMap: map, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }), 250);
  const solid = new THREE.MeshBasicMaterial({ vertexColors: true });
  const one = (g: THREE.BufferGeometry): THREE.Mesh => { const m = new THREE.Mesh(g, solid); m.visible = false; m.frustumCulled = false; root.add(m); return m; };
  const has = (w: What): boolean => events.some(e => e.what === w);
  let deck: THREE.Mesh | undefined, cars: THREE.Mesh | undefined; const chopper = has('heli') ? one(heli()) : undefined, ship = has('boat') ? one(boat()) : undefined, car = has('tram') ? one(tram()) : undefined; let rails: THREE.Mesh | undefined;
  const tr = events.find(e => e.what === 'train');
  if (tr) { // on a straight stretch with nothing beside it
    for (let o = 0; o < L; o += 4) { const s = (tr.s + o) % L; if (lay.bend(s, 12) < 0.004 && !t.way(s - 8) && !t.way(s + 8) && !lay.lot(s, 1) && !lay.lot(s, -1)) { tr.s = s; break; } }
    const p = t.at(tr.s, 0); deck = one(bridge(H + lay.walk - 0.8)); cars = one(train()); deck.position.set(p.x, 0, p.z); deck.rotation.y = p.h; cars.rotation.y = p.h;
  }
  const tm = events.find(e => e.what === 'tram');
  if (tm) { // its own strip on the water side of the promenade's railing, so nobody walks on it: grass, rails, and a stone wall down into the bay
    const bed: THREE.BufferGeometry[] = [], mid = -(H + lay.walk + 1.7);
    for (let s = tm.s - 30; s < tm.s + 62; s += 4) { const p = t.at(s + 2, mid); for (const g of [box(2.9, 0.1, 4.05, 0, 0.1, 0, 0x2c4422), box(0.08, 0.07, 4.05, -0.72, 0.18, 0, 0x9aa0a4), box(0.08, 0.07, 4.05, 0.72, 0.18, 0, 0x9aa0a4), box(0.25, 1.9, 4.05, -1.55, -0.75, 0, 0x8a8478)]) bed.push(g.rotateY(p.h).translate(p.x, 0, p.z)); }
    rails = one(mergeGeometries(bed)!);
  }
  /** Something on the water or the rails beside the road, coming to meet the player. */
  const pass = (m: THREE.Mesh, s: number, d: number, y: number): void => { const p = t.at(s, d, at); m.visible = true; m.position.set(p.x, y, p.z); m.rotation.y = p.h + Math.PI; };
  // fixed random numbers, four to a particle, so nothing is drawn or made anew while running
  const R = Float32Array.from({ length: 1024 }, () => r()), rnd = (i: number): number => R[i & 1023];
  const o = new THREE.Object3D(), c = new THREE.Color(), at = { x: 0, z: 0, h: 0 }, near: Near = { i: -1, s: 0, d: 0, tx: 0, tz: 0 }, face = new THREE.Quaternion(), up = new THREE.Vector3(), side = new THREE.Vector3(), toEye = new THREE.Vector3(), basis = new THREE.Matrix4(), eye = new THREE.Vector3();
  const blow = BLOW[t.place] ?? LEAVES, bright = night ? 0.6 : 1.2;
  /** One particle: at s metres round the lap, d right of the centre line, y up. */
  const put = (m: THREE.InstancedMesh, s: number, d: number, y: number, w: number, h: number, hex: number, k: number, shy = false): void => {
    if (m.count >= m.instanceMatrix.count) return; t.at(s, d, at); o.position.set(at.x, y, at.z); o.scale.set(w, h, w);
    if (shy) { const dd = o.position.distanceTo(eye); if (dd < 4.5) o.scale.multiplyScalar(Math.max(0, (dd - 1.5) / 3)); } // a bird past the lens is a grey sheet over the picture: it shrinks away instead
    o.updateMatrix(); m.setMatrixAt(m.count, o.matrix); m.setColorAt(m.count, c.setHex(hex).multiplyScalar(k)); m.count++;
  };
  const flat = (): void => { o.quaternion.copy(face); };
  const sea = (e: Event, age: number): void => { // three seas in a row break on the quay wall and fall across the pavement
    flat(); for (let i = 0; i < 108; i++) { const a = age - (i % 3) * 0.45 - rnd(i * 4) * 0.25; if (a <= 0 || a > 1.7) continue; const vy = 5 + rnd(i * 4 + 1) * 7, y = vy * a - 5.5 * a * a; if (y < -0.2) continue;
      const size = (0.7 + rnd(i * 4 + 2) * 1.4) * (0.6 + a) * Math.min(1, (1.7 - a) * 2.5); put(puffs, e.s + (i % 3) * 7 + rnd(i * 4 + 3) * 6, -(H + lay.walk + 0.3) + a * (1 + rnd(i * 4 + 2) * lay.walk * 0.75), y + 0.3, size * 1.3, size * 1.6, 0xf0f8ff, 1); }
  };
  const birds = (e: Event, age: number): void => { // they peck on the pavement until the car is on them, then go up and away from the road
    const sd = e.s < lay.sea ? -1 : 1;
    for (let i = 0; i < 44; i++) { const a = e.t0 < 0 ? 0 : Math.max(0, age - rnd(i * 4) * 0.7), flap = a ? Math.sin(a * 19 + i) : 0, out = Math.min(lay.walk - 0.6, -1.6 + rnd(i * 4 + 1) * 4 + a * (1.5 + rnd(i * 4 + 2) * 2.5));
      o.rotation.set(a ? -0.35 : 0, (a ? sd * 0.5 : rnd(i * 4 + 3) * 6.28) + t.at(e.s, 0, at).h, 0);
      put(flakes, e.s + rnd(i * 4 + 3) * 9 + a * (rnd(i * 4 + 2) * 8 - 2), sd * (H + out), (out < 0 ? 0.08 : 0.24) + a * (1.6 + rnd(i * 4 + 1) * 2.6), a ? 0.62 : 0.42, a ? 0.62 * (0.4 + flap * 1.4) : 0.6, i % 5 ? 0x4c5260 : 0xf0f0f4, night ? 0.3 : 1, true); } // unlit: at night they would glow against the dark fronts
  };
  const petals = (e: Event, now: number): void => { // down both pavements, and high across the road
    for (let i = 0; i < 90; i++) { const over = i % 3 === 0, f = (now * (0.12 + rnd(i * 4) * 0.1) + rnd(i * 4 + 1)) % 1, sd = i % 2 ? 1 : -1;
      const d = over ? (f * 2 - 1) * (H + 1) : sd * (H + 0.3 + rnd(i * 4 + 2) * (lay.walk - 1) + Math.sin(now * 1.7 + i) * 0.3), y = over ? 6.4 + rnd(i * 4 + 2) * 2.5 + Math.sin(now * 2 + i) * 0.3 : 5.5 * (1 - f) + 0.1;
      o.rotation.set(now * (2 + rnd(i * 4)) + i, i, Math.sin(now * 3 + i)); put(flakes, e.s + rnd(i * 4 + 3) * 50, d, y, 0.3, 0.3, blow[i % 3], bright); }
  };
  const lamp = (age: number, e: Event): void => { // it crosses high over the street, its beam sweeping the road ahead of it
    const x = -38 + (age % 14) * 6.5, s = e.s + 25 + Math.sin(age * 0.7) * 14; t.at(s, x, at); chopper!.visible = true; chopper!.position.set(at.x, 27, at.z); chopper!.rotation.set(0, at.h - Math.PI / 2, -0.08);
    t.at(s - 8 + Math.sin(age * 1.6) * 6, Math.sin(age * 1.1) * 7, at); up.set(chopper!.position.x - at.x, 26, chopper!.position.z - at.z); const len = up.length(); up.divideScalar(len); o.position.set(at.x, 0, at.z).addScaledVector(up, len / 2);
    toEye.copy(eye).sub(o.position); side.crossVectors(up, toEye).normalize(); toEye.crossVectors(side, up); o.quaternion.setFromRotationMatrix(basis.makeBasis(side, up, toEye));
    o.scale.set(6, len * 1.25, 1); o.updateMatrix(); if (sparks.count < 250) { sparks.setMatrixAt(sparks.count, o.matrix); sparks.setColorAt(sparks.count, c.setHex(0xbcd4ff).multiplyScalar(0.3)); sparks.count++; }
    flat(); o.position.set(at.x, 0.4, at.z); o.scale.set(8, 1.6, 1); o.updateMatrix(); if (sparks.count < 250) { sparks.setMatrixAt(sparks.count, o.matrix); sparks.setColorAt(sparks.count, c.setHex(0xbcd4ff).multiplyScalar(0.45)); sparks.count++; }
  };
  const HUES = [0xff5030, 0xffc040, 0x40c0ff, 0x70ff70, 0xff60d0, 0xffffff];
  const fireworks = (now: number): void => { // six shells at a time over the road beyond the line
    flat(); for (let b = 0; b < 6; b++) { const q = now * 0.7 + b * 0.53, n = Math.floor(q), age = q - n, seed = n * 7 + b * 131, cs = 10 + rnd(seed) * 70, cd = (b % 2 ? 1 : -1) * (1 + rnd(seed + 1) * 9), cy = 20 + rnd(seed + 2) * 14, grow = (1 - Math.exp(-age * 4)) * (6 + rnd(seed + 3) * 4), fade = (1 - age) ** 1.5;
      for (let i = 0; i < 40; i++) { const u = 1 - (i + 0.5) / 20, w = Math.sqrt(1 - u * u), a = i * 2.4, size = 0.8 + 1.1 * fade; put(sparks, cs + Math.cos(a) * w * grow, cd + Math.sin(a) * w * grow, cy + u * grow - age * age * 5, size, size, HUES[(seed + (i % 7 ? 0 : 1)) % 6], fade * 5); } }
  };
  let seen = -1;
  const run = (camera: THREE.Camera): void => {
    const now = time.value; if (now === seen) return; seen = now; camera.getWorldPosition(eye); camera.getWorldQuaternion(face);
    t.near(eye.x, eye.z, near.i, near); if (Math.hypot(t.at(near.s, near.d, at).x - eye.x, at.z - eye.z) > 6) t.near(eye.x, eye.z, -1, near); // the camera has jumped
    flakes.count = puffs.count = sparks.count = 0; if (chopper) chopper.visible = false; if (ship) ship.visible = false; if (car) car.visible = false; if (rails) rails.visible = false;
    for (const e of events) {
      const ahead = ((((e.s - near.s) % L) + L * 1.5) % L) - L / 2; // metres to it, negative once passed
      if (ahead > 170 || ahead < -45) { e.t0 = -1; if (e.what === 'train') deck!.visible = cars!.visible = false; continue; }
      const lead = e.what === 'train' ? 110 : e.what === 'heli' || e.what === 'boat' || e.what === 'tram' ? 150 : e.what === 'wave' ? 55 : 45; if (e.t0 < 0 && ahead < lead) e.t0 = now;
      const age = e.t0 < 0 ? 0 : held ?? now - e.t0;
      if (e.what === 'wave') { if (e.t0 >= 0) sea(e, age); } else if (e.what === 'birds') birds(e, age); else if (e.what === 'petals') petals(e, now); else if (e.what === 'heli') { if (e.t0 >= 0 && !calm) lamp(age, e); }
      else if (e.what === 'boat') pass(ship!, e.s + 30 - age * 3.5, -(H + lay.walk + 9), -1.6); else if (e.what === 'tram') { rails!.visible = true; pass(car!, Math.max(e.s - 14, e.s + 46 - age * 8), -(H + lay.walk + 1.7), 0.22); }
      else { deck!.visible = true; cars!.visible = e.t0 >= 0; const x = -50 + age * 21; t.at(e.s, 0, at); cars!.position.set(at.x + Math.cos(at.h) * x, 7.0, at.z - Math.sin(at.h) * x); if (x > 55) cars!.visible = false; }
    }
    const line = ((L - near.s) % L + L * 1.5) % L - L / 2; if ((cue.final || review) && !calm && line < 320 && line > -110) fireworks(now);
    for (const m of [flakes, puffs, sparks]) { m.visible = m.count > 0; if (m.count) { m.instanceMatrix.needsUpdate = true; m.instanceColor!.needsUpdate = true; } }
  };
  // draws nothing: it is here to be told about the camera just before each picture
  const clock = new THREE.InstancedMesh(plane, solid, 1); clock.count = 0; clock.frustumCulled = false; clock.onBeforeRender = (_r, _s, camera) => run(camera); root.add(clock);
  return root;
};
