/** The lit bridge (span.ts), floodlit mosque on its pier, ferries; inland the church, consulate and square that break the terraces.
 *  Light is painted into the vertices: one draw each. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { BRICK, PANE, CONCRETE, STAR, TILES } from './atlas';
import { tree, type Glow } from './dress';
import { ROUTE, ring } from './houses';
import type { Spot } from './life';
import { Bag, H, KERB, hex, mul, seeded, type Layout, type Look, type RGB } from './kit';
import { buoy, yali } from './props';
import type { Shine } from './quay';
import { bridge as span, type Span } from './span';
import { railway, screens } from './tokyo';
import { basilica, duomo } from './italy';
import { CITIES } from './cities';

/** Angular speed of the ferries' crossing, radians per second. */
export const FERRY = 0.03;
type Tone = (name: string, y: number, n: THREE.Vector3, p: THREE.Vector3) => { c: RGB; glow: number };
const bake = (b: Bag, root: THREE.Object3D, at: THREE.Matrix4, tone: Tone): void => {
  root.updateMatrixWorld(true); b.origin(0, 0); const p = new THREE.Vector3(), l = new THREE.Vector3(), n = new THREE.Vector3();
  root.traverse(o => { const m = o as THREE.Mesh; if (!m.isMesh || !m.visible) return; const g = m.geometry, P = g.getAttribute('position'), N = g.getAttribute('normal'), M = at.clone().multiply(m.matrixWorld), name = (m.material as THREE.Material).name, base = b.p.length / 3;
    for (let i = 0; i < P.count; i++) { l.fromBufferAttribute(P, i).applyMatrix4(m.matrixWorld); p.fromBufferAttribute(P, i).applyMatrix4(M); n.fromBufferAttribute(N, i).transformDirection(M); const k = tone(name, l.y, n, l); b.vert(p.x, p.y, p.z, n.x, n.y, n.z, 0.5, 0.5, k); }
    const ix = g.index; for (let i = 0; i < (ix ? ix.count : P.count); i++) b.i.push(base + (ix ? ix.getX(i) : i)); });
};
const spin = (x: number, y: number, z: number, r: number): THREE.Matrix4 => new THREE.Matrix4().makeRotationY(r).setPosition(x, y, z);
/** What a plain model lacks close up, cut from its own triangles: dark joints between stone courses, and around every window a deep reveal, a lit frame and glazing bars. */
const masonry = (b: Bag, root: THREE.Object3D, at: THREE.Matrix4): void => {
  b.origin(560, -H - 34); const v = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()], n = new THREE.Vector3(), e = new THREE.Vector3(), o = new THREE.Vector3();
  const strip = (p: THREE.Vector3, q: THREE.Vector3, w: number, shift: number, lift: number, k: Look): void => { e.subVectors(q, p).normalize(); o.crossVectors(n, e); const c = (r: THREE.Vector3, s: number): RGB => [r.x + o.x * (shift + s) + n.x * lift, r.y + o.y * (shift + s) + n.y * lift, r.z + o.z * (shift + s) + n.z * lift]; b.quad(c(p, -w / 2), c(q, -w / 2), c(q, w / 2), c(p, w / 2), k); };
  const cut = (axis: 'x' | 'y', step: number, f: (p: THREE.Vector3, q: THREE.Vector3) => void): void => { const lo = Math.min(v[0][axis], v[1][axis], v[2][axis]), hi = Math.max(v[0][axis], v[1][axis], v[2][axis]);
    for (let l = Math.ceil(lo / step) * step; l < hi; l += step) { const P: THREE.Vector3[] = []; for (let i = 0; i < 3; i++) { const a = v[i], c = v[(i + 1) % 3]; if (a[axis] < l !== c[axis] < l) P.push(a.clone().lerp(c, (l - a[axis]) / (c[axis] - a[axis]))); } if (P.length === 2 && P[0].distanceToSquared(P[1]) > 0.04) f(P[0], P[1]); } };
  root.traverse(m0 => { const m = m0 as THREE.Mesh; if (!m.isMesh) return; const name = (m.material as THREE.Material).name, glass = /Glass/.test(name); if (!glass && !/Stone/.test(name)) return;
    const P = m.geometry.getAttribute('position'), ix = m.geometry.index, M = at.clone().multiply(m.matrixWorld), rim = new Map<string, [THREE.Vector3, THREE.Vector3, THREE.Vector3] | null>();
    for (let i = 0; i < (ix ? ix.count : P.count); i += 3) { for (let j = 0; j < 3; j++) v[j].fromBufferAttribute(P, ix ? ix.getX(i + j) : i + j).applyMatrix4(M); n.subVectors(v[1], v[0]).cross(e.subVectors(v[2], v[0])).normalize(); if (Math.abs(n.y) > 0.2) continue;
      if (!glass) { if (Math.min(v[0].y, v[1].y, v[2].y) < 17) cut('y', 0.8, (p, q) => strip(p, q, 0.05, 0, 0.025, { c: [0.06, 0.042, 0.028], glow: 1 })); continue; }
      for (let j = 0; j < 3; j++) { const p = v[j], q = v[(j + 1) % 3], r = v[(j + 2) % 3], key = [p, q].map(a => a.toArray().map(c => Math.round(c * 20)).join()).sort().join('|'); rim.set(key, rim.has(key) ? null : [p.clone(), q.clone(), r.clone()]); }
      cut('y', 1.1, (p, q) => strip(p, q, 0.07, 0, 0.03, { c: [0.03, 0.02, 0.015], glow: 1 })); }
    for (const s of rim.values()) if (s) { const [p, q, r] = s; n.subVectors(q, p).cross(e.subVectors(r, p)).normalize(); // o points into the pane
      strip(p, q, 0.16, 0.06, 0.04, { c: [0.018, 0.012, 0.01], glow: 1 }); strip(p, q, 0.22, -0.13, 0.09, { c: [0.19, 0.12, 0.065], glow: 1 }); } });
};

export const landmarks = async (lay: Layout, glow: Glow[]): Promise<{ bridge: Bag; mosque: Bag; shore: Bag; shine: Shine[]; spans?: Span; ferries: { b: Bag; at: THREE.Vector3; way: THREE.Vector3 }[] }> => {
  const ld = new GLTFLoader(), [mg, fg] = await Promise.all(['landmark_mosque_v2_lod1', 'ferry_lod0'].map(async f => (await ld.loadAsync(`models/${f}.glb`)).scene)), t = lay.t;
  // boats and buoys out on the strait take less haze than the street, so they stay readable
  const bridge = new Bag(lay), shine: Shine[] = [], spans = span(lay, glow, shine);
  const mp = t.at(370, -H - 34), mosque = new Bag(lay), mm = spin(mp.x, -0.2, mp.z, 0.9), stone = hex(0xcabb9e), dome = hex(0x8a929c);
  // Night exposure: dim stone, warm from its own footlights and from the street lamps in front, so the wall falls off upwards instead of reading as one flat cream
  const wp = new THREE.Vector3(), lamps = lay.left.filter(l => Math.hypot(l.x - mp.x, l.z - mp.z) < 80);
  bake(mosque, mg, mm, (name, y, n, p) => { wp.copy(p).applyMatrix4(mm); let pool = 0; for (const l of lamps) { const d = l.distanceTo(wp), c = ((l.x - wp.x) * n.x + (l.y - wp.y) * n.y + (l.z - wp.z) * n.z) / d; if (c > 0) pool += (c * 45) / (d * d + 30); }
    if (/Glass/.test(name)) { const h = Math.abs(Math.sin(Math.round(p.x / 2.4) * 12.7 + Math.round(p.z / 2.4) * 31.3 + Math.round(y / 4) * 7.1)); return { c: [1, 0.5 + 0.1 * h, 0.2], glow: h < 0.25 ? 0.08 : 0.3 + 0.3 * h }; }
    if (/Lamp/.test(name)) return { c: [1, 0.62, 0.28], glow: 3 };
    const up = Math.exp(-y / 7), under = 0.65 - 0.35 * n.y, k = (0.025 + 0.3 * up + (y > 26 ? 0.14 : 0)) * under, c = /Dome/.test(name) ? dome : /Iron/.test(name) ? hex(0x9a7a3a) : stone;
    return { c: [c[0] * (k + pool + 0.01), c[1] * (k * 0.66 + pool * 0.6 + 0.013), c[2] * (k * 0.36 + pool * 0.28 + 0.03)], glow: 1 }; });
  masonry(mosque, mg, mm);
  mosque.origin(370, -H - 34); const pier = spin(mp.x, 0, mp.z, 0.9), ring: [number, number][] = [[-26, -23], [26, -23], [26, 23], [-26, 23]], c = (q: [number, number], y: number): RGB => { const v = new THREE.Vector3(q[0], y, q[1]).applyMatrix4(pier); return [v.x, v.y, v.z]; }; for (let i = 0; i < 4; i++) { const a = ring[i], b = ring[(i + 1) % 4]; mosque.quad(c(a, -2.6), c(b, -2.6), c(b, 0.1), c(a, 0.1), { c: hex(0x5a544c), glow: 0.12 }); } mosque.quad(c(ring[3], 0.1), c(ring[2], 0.1), c(ring[1], 0.1), c(ring[0], 0.1), { c: hex(0x6a6256), glow: 0.22 });
  for (const a of ring) { const v = c([a[0] * 0.86, a[1] * 0.86], 1.4); glow.push({ p: new THREE.Vector3(...v), c: [1.6, 1, 0.5], size: 2.6 }); }
  // Ferries are double-ended: they go out and come back without turning
  const ferries = [[-120, 40, 0.4, 130], [-105, -120, 0.12, 190], [-260, -240, 2.2, 210]].map(([x, z, r, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(Math.sin(r) * reach, 0, Math.cos(r) * reach); bake(b, fg, spin(x, -1.7, z, r), (name, y, n, p) => { // lit saloon windows, not all alike; hull, rubbing strake, white decks that darken towards their roofs, black-topped funnel
      if (/glass/.test(name)) { const h = Math.abs(Math.sin(Math.floor(p.z / 2.2) * 37.7 + Math.floor(y / 2.6) * 11.3)); return { c: h < 0.22 ? [0.05, 0.07, 0.1] : [1, 0.6, 0.27], glow: h < 0.22 ? 0.3 : 0.75 + h * 0.5 }; }
      const c = y < 0.7 ? hex(0x6a1818) : y < 1.9 ? hex(0x14161a) : y > 8.6 ? hex(0x101114) : y > 7.6 ? hex(0x9a2a1c) : hex(0xd8d4c8), deck = ((y - 1.9) / 2.7) % 1;
      return { c, glow: y < 1.9 ? 0.12 : 0.035 + 0.1 * Math.max(0, deck) * Math.max(0, 1 - Math.abs(n.y)) + 0.12 * Math.max(0, -n.y) + 0.025 * Math.max(0, n.y) }; });
    for (let k = -20; k <= 20; k += 8) glow.push({ p: new THREE.Vector3(0, 9.6, k).applyMatrix4(spin(x, -1.7, z, r)), c: [1.4, 1, 0.6], size: 1.6, mv: [way.x, 0, way.z, -FERRY] }); return { b, at: new THREE.Vector3(), way }; });
  // Opposite bank: a promenade of lamps at the waterline and house lights climbing the hill; their streaks carry the dark water
  const r = seeded(63); for (let i = 0; i < 1600; i++) { const low = i < 170, a = low ? (i / 170) * Math.PI * 1.25 + 2.55 : r() * Math.PI * 1.25 + 2.55, d = 1380, w = r(); glow.push({ p: new THREE.Vector3(Math.sin(a) * d, low ? 3 + r() * 3 : 6 + r() ** 1.6 * 85, Math.cos(a) * d), c: w < 0.75 ? [2.2, 1.25, 0.55] : w < 0.92 ? [1.9, 1.7, 1.4] : [0.8, 1.3, 2.2], size: low ? 6 + r() * 4 : 2 + r() * 2.8 }); }
  const shore = new Bag(lay), WALK = lay.walk; [60, 82, 105, 128, 152, 176].forEach((s, i) => yali(shore, s, -(H + WALK + 8.5 + (i % 3) * 1.1), i, glow)); buoy(bridge, -62, 120, false, glow); buoy(bridge, -115, -60, true, glow); buoy(bridge, -150, -190, false, glow); // far apart: inside shore they would keep the houses in full detail from everywhere
  for (let k = -16; k <= 16; k += 8) shine.push({ p: new THREE.Vector3(k * 0.62, 6, -k * 0.78).applyMatrix4(spin(mp.x, 0, mp.z, 0)), c: [0.55, 0.32, 0.12], k: 2 });
  const far = seeded(64); for (let i = 0; i < 90; i++) { const a = 2.55 + ((i + far()) / 90) * Math.PI * 1.25, w = far(); shine.push({ p: new THREE.Vector3(Math.sin(a) * 1370, 4 + far() * 14, Math.cos(a) * 1370), c: w < 0.7 ? [0.75, 0.42, 0.17] : w < 0.88 ? [0.6, 0.55, 0.45] : [0.25, 0.4, 0.8], k: 1.6 }); }
  for (const [s, d] of [[240, -1], [262, -1], [284, -1], [306, -1]] as const) { const p = t.at(s, d * (H + WALK + 13)); shine.push({ p: new THREE.Vector3(p.x, 3, p.z), c: [0.5, 0.3, 0.12], k: 1.4 }); }
  // Small boats out on the strait, a lit wheelhouse and a red or green lamp each, their light lying on the water
  const sail = seeded(71); for (let i = 0; i < 18; i++) { const x = -130 - ((i * 0.618) % 1) * 400, z = 330 - (i / 18) * 900 + sail() * 40, warm: RGB = i % 3 ? [1, 0.62, 0.26] : [0.7, 0.82, 1];
    bridge.box(3.4, 1.3, 11, x, -1.1, z, { c: [0.03, 0.028, 0.035], glow: 1 }, 'lrtfk'); bridge.box(2.2, 1.1, 3.6, x, 0.1, z, { c: warm, glow: 1.3 }, 'lrfk');
    glow.push({ p: new THREE.Vector3(x, 1.6, z), c: [warm[0] * 2.6, warm[1] * 2.6, warm[2] * 2.6], size: 2.6 }, { p: new THREE.Vector3(x, 0.4, z + 5.4), c: i % 2 ? [3, 0.1, 0.08] : [0.1, 2.4, 0.6], size: 1.2 }); shine.push({ p: new THREE.Vector3(x, 3, z), c: [warm[0] * 0.6, warm[1] * 0.6, warm[2] * 0.6], k: 1.2 }); }
  return { bridge, mosque, shore, ferries, shine, spans };
};

/** The Golden Horn off Balat: a narrow inlet, so the far bank is close. Its waterline promenade and house lights climbing the hill, a small mosque floodlit
 *  over it, a ferry or two working along the inlet, moored boats and buoys; no bridge. Same parts as landmarks(), so the world draws it the same way. */
export const horn = async (lay: Layout, glow: Glow[]): Promise<{ bridge: Bag; mosque: Bag; shore: Bag; shine: Shine[]; spans?: Span; ferries: { b: Bag; at: THREE.Vector3; way: THREE.Vector3 }[] }> => {
  const fg = (await new GLTFLoader().loadAsync('models/ferry_lod0.glb')).scene, D = lay.place.inlet ?? 640, A0 = 3.35, A1 = 6.05, shine: Shine[] = [], r = seeded(65);
  const at = (a: number, d: number, y: number): THREE.Vector3 => new THREE.Vector3(Math.sin(a) * d, y, Math.cos(a) * d);
  // Far bank: a low quay wall at the waterline, then the lights of the houses up the hill behind it
  const shore = new Bag(lay); shore.origin(0, -40); for (let i = 0; i < 48; i++) { const a = A0 + ((A1 - A0) * i) / 48, c = A0 + ((A1 - A0) * (i + 1)) / 48, p = at(a, D, 0), q = at(c, D, 0), k: Look = { c: hex(0x2a2622), glow: 0.5 };
    shore.quad([p.x, -1.8, p.z], [q.x, -1.8, q.z], [q.x, 1.3, q.z], [p.x, 1.3, p.z], k); shore.quad([p.x, 1.3, p.z], [q.x, 1.3, q.z], [q.x * 1.02, 1.4, q.z * 1.02], [p.x * 1.02, 1.4, p.z * 1.02], { c: hex(0x4a4238), glow: 0.6 }); }
  for (let i = 0; i < 900; i++) { const low = i < 140, a = low ? A0 + ((A1 - A0) * i) / 140 : A0 + r() * (A1 - A0), h = r() ** 1.7, d = D + 6 + (low ? 0 : h * 260 + r() * 30), w = r();
    glow.push({ p: at(a, d, low ? 2.6 + r() * 1.6 : 5 + h * 62 + r() * 4), c: low ? [2.3, 1.3, 0.55] : w < 0.72 ? [2.1, 1.2, 0.5] : w < 0.9 ? [1.8, 1.6, 1.3] : [0.8, 1.2, 2.1], size: low ? 3.2 + r() * 1.5 : 1.6 + r() * 1.8 });
    if (low && i % 3 === 0) shine.push({ p: at(a, D - 4, 3), c: [0.7, 0.4, 0.16], k: 1.5 }); }
  // A small mosque on the far hill, floodlit: a dome on its drum and two slender minarets with their balconies lit
  const mosque = new Bag(lay), ma = 4.55, mc = at(ma, D + 95, 24), stone: Look = { c: hex(0xd2c4a6), glow: 0.32 }, lead: Look = { c: hex(0x76808a), glow: 0.26 }; mosque.origin(0, -40);
  mosque.box(26, 12, 22, mc.x, mc.y + 6, mc.z, stone, 'lrfk'); mosque.lathe([[9.5, 0], [9.5, 3], [10, 3.3]], 12, stone, mc.x, mc.y + 12, mc.z); mosque.lathe([[10, 0], [9.2, 3], [6.8, 6.2], [3.6, 8.2], [0, 9]], 12, lead, mc.x, mc.y + 15.3, mc.z); mosque.lathe([[0.3, 0], [0, 3]], 4, { c: hex(0xd8b050), glow: 1 }, mc.x, mc.y + 24.3, mc.z);
  for (const e of [-1, 1]) { const x = mc.x + e * 16 * Math.cos(ma), z = mc.z - e * 16 * Math.sin(ma); mosque.lathe([[1.2, 0], [1, 30], [1.5, 30.5], [1.5, 31.4], [0.9, 31.6], [0.85, 35], [0, 41]], 8, j => (j > 5 ? lead : stone), x, mc.y, z); glow.push({ p: new THREE.Vector3(x, mc.y + 31, z), c: [2.2, 1.8, 1.1], size: 2.4 }); }
  glow.push({ p: new THREE.Vector3(mc.x, mc.y + 2, mc.z), c: [1.8, 1.2, 0.6], size: 9 });
  // Boats moving along the inlet: one ferry each way, and small craft with a lit wheelhouse
  const ferries = [[-150, -60, 0.06, 170], [-330, 120, 3.2, 210]].map(([x, z, rot, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(Math.sin(rot) * reach, 0, Math.cos(rot) * reach);
    bake(b, fg, spin(x, -1.7, z, rot), (name, y, n, p) => { if (/glass/.test(name)) { const h = Math.abs(Math.sin(Math.floor(p.z / 2.2) * 37.7 + Math.floor(y / 2.6) * 11.3)); return { c: h < 0.22 ? [0.05, 0.07, 0.1] : [1, 0.6, 0.27], glow: h < 0.22 ? 0.3 : 0.75 + h * 0.5 }; }
      const c = y < 0.7 ? hex(0x6a1818) : y < 1.9 ? hex(0x14161a) : y > 8.6 ? hex(0x101114) : y > 7.6 ? hex(0x9a2a1c) : hex(0xd8d4c8), deck = ((y - 1.9) / 2.7) % 1; return { c, glow: y < 1.9 ? 0.12 : 0.035 + 0.1 * Math.max(0, deck) * Math.max(0, 1 - Math.abs(n.y)) + 0.12 * Math.max(0, -n.y) + 0.025 * Math.max(0, n.y) }; });
    for (let k = -20; k <= 20; k += 8) glow.push({ p: new THREE.Vector3(0, 9.6, k).applyMatrix4(spin(x, -1.7, z, rot)), c: [1.4, 1, 0.6], size: 1.6, mv: [way.x, 0, way.z, -FERRY] }); return { b, at: new THREE.Vector3(), way }; });
  const bridge = new Bag(lay); buoy(bridge, -70, 90, false, glow); buoy(bridge, -95, -150, true, glow);
  for (let i = 0; i < 10; i++) { const x = -70 - ((i * 0.618) % 1) * (D - 160), z = 320 - (i / 10) * 820 + r() * 40, warm: RGB = i % 3 ? [1, 0.62, 0.26] : [0.7, 0.82, 1];
    bridge.box(3.2, 1.2, 9.5, x, -1.1, z, { c: [0.03, 0.028, 0.035], glow: 1 }, 'lrtfk'); bridge.box(2, 1, 3.2, x, 0.05, z, { c: warm, glow: 1.3 }, 'lrfk');
    glow.push({ p: new THREE.Vector3(x, 1.5, z), c: [warm[0] * 2.4, warm[1] * 2.4, warm[2] * 2.4], size: 2.4 }, { p: new THREE.Vector3(x, 0.4, z + 4.6), c: i % 2 ? [3, 0.1, 0.08] : [0.1, 2.4, 0.6], size: 1.1 }); shine.push({ p: new THREE.Vector3(x, 3, z), c: [warm[0] * 0.6, warm[1] * 0.6, warm[2] * 0.6], k: 1.2 }); }
  return { bridge, mosque, shore, ferries, shine };
};

const IRON = hex(0x17191d), STONE = hex(0xb4a890), RED = hex(0xa3141a), CREAM = hex(0xe6dcc0);
/** A wall facing +z, lit from its foot: brighter below, in three bands. */
// ashlar: coursed blocks with open joints over darker mortar, each block a touch different, warm where the uplights reach
const face = (b: Bag, x0: number, x1: number, y0: number, y1: number, z: number, c: RGB, k = 0.2): void => { b.quad([x0, y0, z - 0.012], [x1, y0, z - 0.012], [x1, y1, z - 0.012], [x0, y1, z - 0.012], { c: mul(c, 0.55), glow: k * 0.6 });
  const n = Math.ceil((y1 - y0) / 0.55), m = Math.max(1, Math.round((x1 - x0) / 1.25)); for (let i = 0; i < n; i++) { const a = y0 + ((y1 - y0) * i) / n, e = y0 + ((y1 - y0) * (i + 1)) / n, o = i % 2 ? 0.5 : 0; for (let j = 0; j <= m; j++) { const u = Math.max(x0, x0 + ((j - o) * (x1 - x0)) / m), v = Math.min(x1, x0 + ((j + 1 - o) * (x1 - x0)) / m); if (v - u < 0.1) continue; const w = 0.8 + 0.36 * ((Math.abs(Math.sin(i * 12.7 + j * 5.3 + z)) * 43) % 1); b.quad([u + 0.022, a + 0.022, z], [v - 0.022, a + 0.022, z], [v - 0.022, e - 0.022, z], [u + 0.022, e - 0.022, z], { c: [c[0] * w * 1.05, c[1] * w, c[2] * w * 0.9], glow: k * (0.3 + 0.9 * Math.exp(-a / 6)) }); } } };
/** A projecting stone: the glow is painted per side (dim flanks, lit underside, dull top), which is what makes relief read at night. */
const stone = (b: Bag, w: number, h: number, d: number, x: number, y: number, z: number, c: RGB, k: number): void => { b.box(w, h, d, x, y, z, { c, glow: k }, 'f'); b.box(w, h, d, x, y, z, { c, glow: k * 0.45 }, 'lr'); b.box(w, h, d, x, y, z, { c, glow: k * 1.5 }, 'b'); b.box(w, h, d, x, y, z, { c, glow: k * 0.75 }, 't'); };
/** Stacked courses of one pier, each a shade apart. */
const pier = (b: Bag, w: number, y0: number, y1: number, d: number, x: number, z: number, c: RGB, k: number): void => { const n = Math.max(1, Math.round((y1 - y0) / 0.6)), h = (y1 - y0) / n; for (let i = 0; i < n; i++) stone(b, w - (i % 2) * 0.1, h - 0.05, d, x, y0 + h * (i + 0.5), z, c, k * (i % 2 ? 0.82 : 1) * (0.7 + 0.6 * Math.exp(-(y0 + h * i) / 6))); };
const arc = (x: number, y: number, z: number, r: number, from = 0, to = Math.PI, n = 8): RGB[] => Array.from({ length: n + 1 }, (_, i): RGB => [x + Math.cos(from + ((to - from) * i) / n) * r, y + Math.sin(from + ((to - from) * i) / n) * r, z]);
const half = (b: Bag, x: number, y: number, z: number, r: number, k: Look): void => { const A = arc(x, y, z, r); for (let i = 0; i < 8; i++) b.tri([x, y, z], A[i], A[i + 1], k); };
/** A lit window with a rounded head, sunk behind a deep shadowed reveal, moulding, keystone and sill. */
const arch = (b: Bag, x: number, y: number, z: number, w: number, h: number, glow: number): void => { const top = y + h - w, dark: Look = { c: hex(0x0c0a08) }, g = w - 0.12, k: Look = { c: hex(0xffc27a), glow };
  b.quad([x - w, y, z], [x + w, y, z], [x + w, top, z], [x - w, top, z], dark); half(b, x, top, z, w, dark);
  b.quad([x - g, y + 0.06, z + 0.01], [x + g, y + 0.06, z + 0.01], [x + g, top, z + 0.01], [x - g, top, z + 0.01], k); half(b, x, top, z + 0.01, g, k);
  b.box(0.07, h - 0.2, 0.06, x, y + (h - 0.2) / 2, z + 0.04, { c: IRON }, 'f'); for (let t = y + 1; t <= top + 0.01; t += 1) b.box(g * 2, 0.055, 0.06, x, t, z + 0.04, { c: IRON }, 'f');
  const m = mul(STONE, 1.2); for (const e of [-1, 1]) { stone(b, 0.2, h - w, 0.36, x + e * (w + 0.1), y + (h - w) / 2, z + 0.18, m, 0.2); stone(b, 0.34, 0.16, 0.44, x + e * (w + 0.1), top, z + 0.22, m, 0.24); }
  b.tube(arc(x, top, z + 0.26, w + 0.1, 0, Math.PI, 6), 0.13, 3, { c: m, glow: 0.2 }); b.tube(arc(x, top, z + 0.07, w, 0, Math.PI, 5), 0.06, 3, { c: m, glow: 0.09 }); stone(b, 0.24, 0.4, 0.42, x, top + w + 0.12, z + 0.22, m, 0.26); stone(b, w * 2 + 0.7, 0.18, 0.5, x, y - 0.09, z + 0.24, m, 0.22); stone(b, w * 2 + 0.4, 0.14, 0.34, x, y - 0.25, z + 0.16, m, 0.14); };
/** Panelled double doors. */
const doors = (b: Bag, x: number, y: number, z: number, w: number, h: number): void => { const wood = hex(0x6a3e1e); b.box(w * 2, h, 0.08, x, y + h / 2, z, { c: wood, glow: 0.16 }, 'f'); for (const e of [-1, 1]) { for (const [a, c] of [[0.1, 0.42], [0.5, 0.92]] as const) stone(b, w * 0.68, h * (c - a), 0.1, x + e * w * 0.5, y + (h * (a + c)) / 2, z + 0.07, wood, 0.22); b.box(0.07, 0.3, 0.1, x + e * 0.14, y + h * 0.47, z + 0.15, { c: hex(0xd8a848), glow: 1 }, 'lrf'); } b.box(0.05, h, 0.04, x, y + h / 2, z + 0.06, { c: IRON }, 'f'); };
const steps = (b: Bag, w: number, z: number, n: number): void => { for (let i = 0; i < n; i++) stone(b, w - i * 0.6, 0.17, (n - i) * 0.36, 0, KERB + 0.085 + i * 0.17, z + ((n - i) * 0.36) / 2, STONE, 0.2 + i * 0.02); };
/** Railings: spear-headed bars on two rails between stone posts, a gate gap with lanterns. */
const fence = (b: Bag, half: number, z: number, gate: number): void => { const k: Look = { c: IRON, gloss: 0.5 }; for (let x = -half; x <= half; x += 0.42) if (Math.abs(x) > gate) { b.box(0.04, 1.85, 0.04, x, KERB + 0.95, z, k, 'fr'); b.tri([x - 0.06, KERB + 1.87, z + 0.02], [x + 0.06, KERB + 1.87, z + 0.02], [x, KERB + 2.08, z + 0.02], { c: hex(0x9a7a3a), gloss: 0.9 }); }
  for (const e of [-1, 1]) { for (const y of [0.3, 1.68]) b.box(half - gate, 0.06, 0.06, (e * (half + gate)) / 2, KERB + y, z, k, 'ft'); b.box(half - gate, 0.3, 0.34, (e * (half + gate)) / 2, KERB + 0.15, z, { c: STONE, cell: CONCRETE }, 'ft');
    pier(b, 0.6, KERB, KERB + 2.25, 0.6, e * gate, z, STONE, 0.16); stone(b, 0.76, 0.14, 0.76, e * gate, KERB + 2.32, z, STONE, 0.24); b.box(0.24, 0.32, 0.24, e * gate, KERB + 2.55, z, { c: hex(0xffd690), glow: 4 }, 'lrfkt'); pyramid(b, e * gate, z, 0.19, KERB + 2.71, 0.22, k); } };
const pyramid = (b: Bag, x: number, z: number, w: number, y: number, h: number, k: Look): void => { const P: RGB = [x, y + h, z], c: RGB[] = [[x - w, y, z + w], [x + w, y, z + w], [x + w, y, z - w], [x - w, y, z - w]]; c.forEach((a, i) => b.tri(a, c[(i + 1) % 4], P, k)); };

/** Stone front with a steep gable, a rose window, stepped buttresses, a porch of receding arches and two turrets, set back behind railings. */
const church = (b: Bag, set: number): void => {
  face(b, -6, 6, 0, 13, 0, STONE, 0.27); const roof: Look = { c: hex(0x6a5248), cell: TILES, glow: 0.12 };
  for (const x of [-5.75, -2.75, 2.75, 5.75]) { pier(b, 0.72, 0, 7.4, 0.9, x, 0.45, STONE, 0.21); pier(b, 0.56, 7.9, 12.6, 0.55, x, 0.27, STONE, 0.19); b.quad([x - 0.4, 7.4, 0.95], [x + 0.4, 7.4, 0.95], [x + 0.3, 8, 0.5], [x - 0.3, 8, 0.5], { c: STONE, glow: 0.12 }); stone(b, 0.66, 0.3, 0.7, x, 12.75, 0.3, STONE, 0.18); pyramid(b, x, 0.35, 0.3, 12.9, 0.8, { c: STONE, glow: 0.16 }); }
  b.tri([-6, 13, 0], [6, 13, 0], [0, 18.5, 0], { c: STONE, glow: 0.08 }); half(b, 0, 14.9, 0.03, 0.8, { c: hex(0x0c0a08) }); b.tube(arc(0, 14.9, 0.14, 0.86, 0, Math.PI * 2, 14), 0.13, 4, { c: STONE, glow: 0.2 });
  for (const e of [-1, 1]) { b.tube([[e * 6.2, 13, 0.2], [0, 18.8, 0.2]], 0.24, 4, { c: STONE, glow: 0.22 }); b.tube([[e * 5.6, 13.15, 0.08], [0, 18.3, 0.08]], 0.1, 3, { c: STONE, glow: 0.12 }); b.quad([e * 6, 13, 0], [e * 6, 13, -12], [0, 18.5, -12], [0, 18.5, 0], roof);
    face(b, e * 7.3 - 1.3, e * 7.3 + 1.3, 0, 17, 0.4, STONE, 0.26); b.box(2.6, 17, 2.4, e * 7.3, 8.5, -0.8, { c: STONE, glow: 0.05 }, e < 0 ? 'l' : 'r'); for (const x of [-1.3, 1.3]) pier(b, 0.4, 0, 17, 0.4, e * 7.3 + x, 0.55, STONE, 0.2); for (const y of [7.6, 13, 17]) { stone(b, 3.2, 0.24, 3, e * 7.3, y, -0.7, STONE, 0.2); stone(b, 3, 0.16, 2.8, e * 7.3, y - 0.2, -0.75, STONE, 0.1); }
    arch(b, e * 7.3, 13.6, 0.43, 0.5, 2.4, 0.5); arch(b, e * 7.3, 9.4, 0.43, 0.36, 2, 0.12); pyramid(b, e * 7.3, -0.8, 1.45, 17.15, 4.2, roof); b.box(0.07, 0.9, 0.07, e * 7.3, 21.7, -0.8, { c: hex(0xc9a256), glow: 0.5 }, 'lf'); b.box(0.45, 0.07, 0.07, e * 7.3, 21.9, -0.8, { c: hex(0xc9a256), glow: 0.5 }, 'f');
    arch(b, e * 4.25, 3.2, 0.03, 0.66, 4, 0.55); }
  b.quad([-1.9, 8.5, 0.04], [1.9, 8.5, 0.04], [1.9, 12.3, 0.04], [-1.9, 12.3, 0.04], { c: [1, 0.72, 0.4], cell: STAR, glow: 1.5 }); b.tube(arc(0, 10.4, 0.2, 2.05, 0, Math.PI * 2, 20), 0.22, 5, { c: mul(STONE, 1.2), glow: 0.2 }); b.tube(arc(0, 10.4, 0.1, 1.78, 0, Math.PI * 2, 20), 0.09, 3, { c: STONE, glow: 0.12 });
  // Porch: four orders of arches stepping back to the doors, under a gable
  const foot = KERB + 0.68, spring = 3.5; for (let i = 0; i < 4; i++) { const r = 1.25 + i * 0.3, z = 0.16 + i * 0.22, c = mul(STONE, i % 2 ? 0.8 : 1.15); b.tube(arc(0, spring, z, r), 0.14, 5, { c, glow: 0.22 }); for (const e of [-1, 1]) { b.lathe([[0.17, 0], [0.11, 0.16], [0.1, spring - foot - 0.24], [0.18, spring - foot]], 6, { c, glow: 0.24 }, e * r, foot, z); } }
  half(b, 0, spring, 0.06, 1.2, { c: hex(0xffc27a), glow: 0.95 }); b.tube(arc(0, spring, 0.1, 0.55), 0.06, 3, { c: IRON }); for (const a of [0.6, 1.57, 2.54]) b.tube([[0, spring, 0.1], [Math.cos(a) * 1.15, spring + Math.sin(a) * 1.15, 0.1]], 0.045, 3, { c: IRON });
  doors(b, 0, foot, 0.06, 1.1, spring - foot); stone(b, 2.5, 0.2, 0.3, 0, spring, 0.2, STONE, 0.24);
  for (const e of [-1, 1]) { b.tube([[e * 2.55, 4.7, 0.8], [0, 7.2, 0.8]], 0.13, 4, { c: mul(STONE, 1.2), glow: 0.24 }); pier(b, 0.34, foot, 4.6, 0.5, e * 2.55, 0.65, STONE, 0.22); pyramid(b, e * 2.55, 0.65, 0.2, 4.65, 0.6, { c: STONE, glow: 0.2 }); } b.tri([-2.4, 4.72, 0.72], [2.4, 4.72, 0.72], [0, 7.05, 0.72], { c: STONE, glow: 0.1 }); b.tube(arc(0, 5.95, 0.76, 0.34, 0, Math.PI * 2, 10), 0.07, 3, { c: mul(STONE, 1.2), glow: 0.24 });
  steps(b, 7.2, 0, 4);
  // Cornices with a row of small brackets under each
  for (const y of [7.6, 12.95]) { stone(b, 12.4, 0.26, 0.5, 0, y, 0.25, STONE, 0.22); for (let x = -5.2; x <= 5.2; x += 0.52) stone(b, 0.2, 0.22, 0.28, x, y - 0.24, 0.14, STONE, 0.16); }
  fence(b, 14.5, set - 0.15, 2.2);
};
/** A wide neoclassical mission house: rusticated piers, six columns under a pediment, two rows of deep windows, balustrade, railings and lamps. */
const consulate = (b: Bag, set: number, r: () => number): void => {
  const c = hex(0xe2d6bc); face(b, -14, 14, 0, 11.6, 0, c, 0.2); b.box(28, 11.6, 9, 0, 5.8, -4.5, { c, glow: 0.04 }, 'lr');
  for (let i = -6; i <= 5; i++) { const x = (i + 0.5) * 2.45; pier(b, 0.84, 0.35, 5.2, 0.3, x, 0.15, c, 0.17); stone(b, 0.34, 4.4, 0.24, x, 8.1, 0.12, c, 0.2); stone(b, 0.58, 0.3, 0.38, x, 10.3, 0.19, c, 0.26); stone(b, 0.5, 0.26, 0.34, x, 5.95, 0.17, c, 0.22); }
  for (const [y, h, d] of [[0.2, 0.4, 0.5], [5.55, 0.34, 0.62], [10.6, 0.28, 0.5], [11.55, 0.34, 1]] as const) stone(b, 28.4 + d, h, d, 0, y, d / 2 - (y > 11 ? 0.2 : 0), c, 0.18);
  for (let x = -13.9; x < 14; x += 0.56) { b.box(0.24, 0.22, 0.34, x, 11.27, 0.17, { c, glow: 0.17 }, 'fb'); b.box(0.2, 0.18, 0.24, x, 5.29, 0.12, { c, glow: 0.13 }, 'fb'); }
  for (let i = -5; i <= 5; i++) if (i) { const x = i * 2.45; arch(b, x, 1.5, 0.03, 0.55, 3, r() < 0.55 ? 0.75 : 0.07); arch(b, x, 6.8, 0.03, 0.55, 3.2, r() < 0.55 ? 0.75 : 0.07);
    if (i % 2) for (const e of [-1, 1]) b.tube([[x + e * 0.9, 10.05, 0.3], [x, 10.42, 0.3]], 0.08, 3, { c, glow: 0.24 }); }
  // Roof balustrade
  for (let x = -14.1; x <= 14.1; x += 0.47) b.box(0.16, 0.62, 0.16, x, 12.03, 0.1, { c, glow: 0.14 }, 'fr'); stone(b, 28.6, 0.16, 0.34, 0, 12.4, 0.1, c, 0.2); for (let x = -14.2; x <= 14.3; x += 4.73) stone(b, 0.46, 0.9, 0.46, x, 12.05, 0.1, c, 0.17);
  // Portico: steps up to panelled doors, six columns on plinths with capitals, entablature and pediment with its mouldings
  steps(b, 14.4, 0.4, 4); const floor = KERB + 0.68;
  for (let i = 0; i < 6; i++) { const x = -5.25 + i * 2.1; stone(b, 0.9, 0.34, 0.9, x, floor + 0.17, 2, c, 0.24); b.lathe([[0.46, 0.34], [0.38, 0.5], [0.39, 2.8], [0.3, 7.1], [0.34, 7.2], [0.46, 7.4]], 9, { c, glow: 0.3 }, x, floor, 2); stone(b, 1, 0.24, 1, x, floor + 7.52, 2, c, 0.3); }
  stone(b, 12.4, 0.5, 2.8, 0, 8.55, 1.1, c, 0.22); stone(b, 12.9, 0.22, 3.1, 0, 8.92, 1.15, c, 0.2); for (let x = -5.9; x <= 6; x += 0.5) stone(b, 0.2, 0.2, 0.2, x, 8.19, 2.5, c, 0.2);
  b.tri([-6.2, 9.03, 2.45], [6.2, 9.03, 2.45], [0, 11.4, 2.45], { c, glow: 0.11 }); for (const e of [-1, 1]) { b.tube([[e * 6.4, 9.06, 2.62], [0, 11.55, 2.62]], 0.17, 4, { c, glow: 0.26 }); b.quad([e * 6.2, 9.1, 2.5], [e * 6.2, 9.1, 0], [0, 11.4, 0], [0, 11.4, 2.5], { c: hex(0x6a5248), cell: TILES, glow: 0.1 }); } b.tube(arc(0, 9.95, 2.52, 0.55, 0, Math.PI * 2, 14), 0.1, 4, { c: hex(0xc9a256), glow: 0.5 });
  half(b, 0, 3.9, 0.05, 1.2, { c: hex(0xffc27a), glow: 0.9 }); b.tube(arc(0, 3.9, 0.2, 1.36), 0.17, 4, { c, glow: 0.24 }); doors(b, 0, floor, 0.08, 1.2, 3.9 - floor); for (const e of [-1, 1]) stone(b, 0.26, 3.9 - floor, 0.34, e * 1.36, (3.9 + floor) / 2, 0.17, c, 0.22);
  for (const x of [-16.5, 16.5]) { const u = b.part(x, 0, set * 0.55); tree(b, r, false, false); u(); } fence(b, 19, set - 0.15, 2.4);
};
/** The nostalgic tram along x: open wooden window frames onto a warm saloon, clerestory, one lamp and a route board at each end. */
const tramcar = (b: Bag, glow: Glow[]): void => {
  const L = 4.7, W = 1.12, R = 0.55, P: [number, number][] = []; for (const [cx, cz, a0] of [[-L + R, W - R, Math.PI], [L - R, W - R, Math.PI / 2], [L - R, -W + R, 0], [-L + R, -W + R, -Math.PI / 2]] as const) for (let i = 0; i <= 3; i++) { const a = a0 - (i / 6) * Math.PI; P.push([cx + Math.cos(a) * R, cz + Math.sin(a) * R]); } P.push(P[0]);
  const red: Look = { c: RED, glow: 0.3, gloss: 0.8 }, cream: Look = { c: CREAM, glow: 0.28, gloss: 0.6 }, wood: Look = { c: hex(0x8a5a30), glow: 0.34, gloss: 0.6 }, gold: Look = { c: hex(0xc9a256), glow: 0.55, gloss: 1 }, iron: Look = { c: IRON, gloss: 0.4 };
  ring(b, P, 0.36, 0.64, iron); ring(b, P, 0.64, 1.4, red); ring(b, P, 1.4, 1.43, gold); ring(b, P, 1.43, 1.54, cream); ring(b, P, 1.54, 1.62, wood); ring(b, P, 2.2, 2.24, wood); ring(b, P, 2.44, 2.54, wood); ring(b, P, 2.54, 2.78, red); ring(b, P, 2.78, 2.86, cream); ring(b, P, 0.72, 0.75, gold);
  // Window posts in pairs of wood round a cream pillar, each opening with a rounded head
  for (let i = 1; i < P.length; i++) { const [a, c] = [P[i - 1], P[i]], l = Math.hypot(c[0] - a[0], c[1] - a[1]), n = Math.max(1, Math.round(l / 0.92)), dx = (c[0] - a[0]) / l, dz = (c[1] - a[1]) / l, at = (u: number, y: number): RGB => [a[0] + dx * u, y, a[1] + dz * u];
    for (let k = 0; k < n; k++) { const u0 = (l * k) / n, u1 = (l * (k + 1)) / n, m = at(u0, 2.08), e = Math.min(0.14, (u1 - u0) * 0.4); b.box(0.1, 0.84, 0.1, m[0], m[1], m[2], wood, 'lrfk'); if (l > 0.5) { b.tri(at(u0, 2.2), at(u0 + e, 2.2), at(u0, 2.2 - e), wood); b.tri(at(u1, 2.2), at(u1, 2.2 - e), at(u1 - e, 2.2), wood); } } }
  // Saloon: the lining faces inward, a lit ceiling, a board floor, slatted seats, brass poles and riders
  const I = P.map(([x, z]): [number, number] => [x * 0.985, z * 0.95]).reverse(); ring(b, I, 0.64, 1.58, { c: hex(0x6a4020), glow: 0.3 }); ring(b, I, 2.24, 2.7, { c: hex(0xc89a60), glow: 0.42 });
  b.box(L * 2 - 0.2, 0.04, W * 2 - 0.2, 0, 0.66, 0, { c: hex(0x3a2818), glow: 0.3 }, 't'); b.box(L * 2 - 0.2, 0.04, W * 2 - 0.2, 0, 2.7, 0, { c: hex(0xffd29a), glow: 0.55 }, 'b');
  for (const x of [-3, -1, 1, 3]) b.box(0.34, 0.07, 0.34, x, 2.64, 0, { c: [1, 0.78, 0.48], glow: 3.2 }, 'blrfk');
  for (const x of [-3.3, -2.2, -1.1, 1.1, 2.2, 3.3]) for (const z of [-0.68, 0.68]) b.box(0.1, 0.9, 0.62, x, 1.3, z, { c: hex(0x54301a), glow: 0.3 }, 'lrfkt');
  const brass: Look = { c: hex(0xd8a848), glow: 0.9, gloss: 1 }; for (const x of [-3.75, -0.55, 0.55, 3.75]) for (const z of [-0.3, 0.3]) b.box(0.04, 2.04, 0.04, x, 1.68, z, brass, 'lrfk'); for (const z of [-0.3, 0.3]) b.box(7.5, 0.035, 0.035, 0, 2.32, z, brass, 'fkb');
  for (const [x, z, y, c] of [[-2.75, 0.4, 0, 0x2a2e38], [0.15, -0.25, 0, 0x4a2228], [2.7, 0.5, 0, 0x33301f], [-1.65, -0.6, -0.4, 0x23344a], [1.65, 0.6, -0.4, 0x5a5048], [-3.9, -0.4, -0.05, 0x1c1c20]] as const) { b.lathe([[0.17, 0.9], [0.2, 1.45], [0.27, 1.95], [0.12, 2.05], [0.05, 2.1]], 6, { c: hex(c), glow: 0.34 }, x, y, z); b.lathe([[0.05, 2.08], [0.12, 2.17], [0.11, 2.28], [0, 2.34]], 6, { c: hex(0x9a7860), glow: 0.34 }, x, y, z); }
  // Roof, then the clerestory with its row of little lit panes under a second roof
  const top = P.map(([x, z]): [number, number] => [x * 0.9, z * 0.72]); for (let i = 1; i < P.length; i++) b.quad([P[i - 1][0] * 1.02, 2.86, P[i - 1][1] * 1.05], [P[i][0] * 1.02, 2.86, P[i][1] * 1.05], [top[i][0], 3.06, top[i][1]], [top[i - 1][0], 3.06, top[i - 1][1]], cream); b.box(8.3, 0.02, 1.6, 0, 3.06, 0, cream, 't');
  b.box(6.4, 0.3, 1.14, 0, 3.2, 0, red, 'lrfk'); for (let x = -2.7; x <= 2.8; x += 0.6) for (const e of [-1, 1]) b.quad([x - 0.22 * e, 3.11, e * 0.575], [x + 0.22 * e, 3.11, e * 0.575], [x + 0.22 * e, 3.3, e * 0.575], [x - 0.22 * e, 3.3, e * 0.575], { c: [1, 0.72, 0.4], glow: 0.55 });
  b.box(6.7, 0.09, 1.34, 0, 3.39, 0, { c: hex(0x6a1a18), glow: 0.22, gloss: 0.7 }, 'lrfktb');
  b.tube([[-1.4, 3.45, 0], [0.5, 4.9, 0], [1.3, 5.72, 0]], 0.035, 4, iron);
  // Ends: route board over the windows, one round lamp on the apron, a bumper bar
  const board: Look = { c: [1, 0.94, 0.82], cell: ROUTE, glow: 1.1 };
  for (const e of [-1, 1]) { const X = e * (L + 0.03); b.quad([X, 2.53, e * 0.56], [X, 2.53, -e * 0.56], [X, 2.79, -e * 0.56], [X, 2.79, e * 0.56], board);
    const u = b.part(e * L, 1.08, 0, 0, (-e * Math.PI) / 2); b.lathe([[0.2, 0], [0.19, 0.09], [0.14, 0.12]], 10, gold); b.lathe([[0.14, 0.11], [0.09, 0.15], [0, 0.17]], 10, { c: [1, 0.9, 0.68], glow: 5 }); u(); glow.push({ p: b.point(e * (L + 0.22), 1.08, 0), c: [1.6, 1.25, 0.75], size: 1.2 });
    b.box(0.14, 0.14, 1.7, e * (L + 0.08), 0.5, 0, iron, 'lrfktb'); b.box(0.04, 0.1, 0.2, e * (L + 0.02), 0.86, e * 0.55, { c: [1, 0.2, 0.1], glow: 1.4 }, 'lr'); }
  b.quad([-1.3, 2.56, W + 0.015], [1.3, 2.56, W + 0.015], [1.3, 2.77, W + 0.015], [-1.3, 2.77, W + 0.015], board);
  // Wheels under the skirt, with hubs, and the frame that carries them
  for (const x of [-2.7, 2.7]) { b.box(1.7, 0.16, 1.5, x, 0.42, 0, iron, 'lrfk'); for (const d of [-0.55, 0.55]) for (const z of [-1, 1]) { const u = b.part(x + d, 0.34, z * 0.72, 0, 0, (z * Math.PI) / 2); b.lathe([[0.34, 0], [0.34, 0.12], [0.26, 0.13], [0.09, 0.14], [0, 0.18]], 10, j => (j < 2 ? iron : { c: hex(0x6a6660), gloss: 0.9 })); u(); } }
};
/** Stone paving and the two house fronts that close its ends. */
const plaza = (b: Bag, half: number, set: number, r: () => number, backs = false): void => {
  for (let i = 0; i < 12; i++) for (let j = 0; j < 5; j++) { const x0 = -half + (half * i) / 6, x1 = x0 + half / 6, z0 = (-set * j) / 5, z1 = z0 - set / 5; b.quad([x0, 0.13, z0], [x1, 0.13, z0], [x1, 0.13, z1], [x0, 0.13, z1], { c: mul(hex(0x8d8478), (i + j) % 2 ? 1 : 0.7), cell: CONCRETE, gloss: 0.04, soft: true }); }
  // A front closes each end of the square: shops below, rows of windows above. It stands just inside the lot, ahead of the neighbour's blank side wall
  // and across the gap behind it that showed the backs of other streets
  for (const e of [-1, 1]) { const x = e * (half - 3.7), in1 = x - e * 0.05, wall = (at: number, z0: number, z1: number, y0: number, y1: number, k: Look, uv?: readonly [number, number, number, number]): void => { b.quad([at, y0, e > 0 ? z1 : z0], [at, y0, e > 0 ? z0 : z1], [at, y1, e > 0 ? z0 : z1], [at, y1, e > 0 ? z1 : z0], k, uv); };
    wall(x, -0.5, -set, 0, 17.6, { c: hex(e > 0 ? 0x8a6a58 : 0x8c826c), cell: CONCRETE, glow: 0.13 });
    if (backs) { wall(x + e * 0.02, -0.5, -set, 0, 17.6, { c: hex(e > 0 ? 0xc8957a : 0xd0c2a4), cell: CONCRETE, glow: 0.24 }); wall(x + e * 0.03, -0.5, -set, 17.2, 17.6, { c: STONE, glow: 0.3 }); } // painted render on the side the street sees
    for (const [y, h] of [[4.3, 0.5], [17.4, 0.45]]) wall(in1, -0.5, -set, y, y + h, { c: STONE, glow: 0.3 });
    for (let z = -1.4; z > -set + 2; z -= 2.7) { wall(in1, z, z - 2, 0.6, 3.5, { c: [1, 0.66, 0.34], cell: PANE[0], glow: 0.55 + r() * 0.5 });
      for (let f = 0; f < 4; f++) { const y = 5.5 + f * 3; wall(in1, z - 0.3, z - 1.7, y - 0.12, y + 2.12, { c: STONE, glow: 0.2 }); wall(x - e * 0.09, z - 0.42, z - 1.58, y, y + 2, r() < 0.4 ? { c: r() < 0.8 ? [1, 0.78, 0.52] : [0.7, 0.8, 1], cell: PANE[0], glow: 0.3 + r() * 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.9 }); }
        // Where the street sees the other face of this front past the neighbour's corner, it is a side of flats with its own windows
        if (backs) for (let f = 0; f < 5; f++) { if (r() < 0.3) continue; const y = 1.3 + f * 3.25; wall(x + e * 0.05, z - 0.55, z - 1.45, y - 0.1, y + 1.9, { c: STONE, glow: 0.2 }); wall(x + e * 0.09, z - 0.65, z - 1.35, y, y + 1.78, r() < 0.45 ? { c: [1, 0.78, 0.52], cell: PANE[0], glow: 0.3 + r() * 0.5 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.9 }); } } }
};
/** Galata's round tower: tapering stone drum with rows of small windows, an arched gallery, the viewing balcony and a tall lead cone. Floodlit from its foot. */
const tower = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  plaza(b, half, set, r); const mz = -15.5, c = hex(0xcbb594), seg = 28, turn = (k: number, f: () => void): void => { const u = b.part(0, 0, mz, (k * Math.PI * 2) / 14); f(); u(); };
  // The light falls off with height, as from lamps in the pavement
  const wall = (h: number): number => 0.4 - 0.2 * Math.min(1, h / 46), drum = (R0: number, y0: number, R1: number, y1: number, n: number): void => { for (let i = 0; i < n; i++) { const f = i / n, g = (i + 1) / n, y = y0 + (y1 - y0) * f; b.lathe([[R0 + (R1 - R0) * f, y], [R0 + (R1 - R0) * g, y0 + (y1 - y0) * g]], seg, { c: mul(c, i % 3 === 1 ? 0.9 : i % 3 ? 1.04 : 0.97), glow: wall(y) }, 0, 0, mz); } };
  b.lathe([[10.4, 0.14], [10.3, 0.5], [9.5, 0.52], [9.4, 0.9], [8.8, 0.92]], seg, { c, glow: 0.3 }, 0, 0, mz); drum(8.7, 0.9, 8.1, 35, 26);
  const band = (R: number, y: number, h: number, out: number): void => b.lathe([[R, y], [R + out, y + h * 0.35], [R + out, y + h * 0.75], [R, y + h]], seg, { c: mul(c, 1.12), glow: wall(y) + 0.06 }, 0, 0, mz);
  for (const [y, out] of [[13.4, 0.22], [24.2, 0.22], [34.6, 0.55]] as const) band(8.7 - (0.6 * y) / 35, y, 0.7, out);
  for (const y of [7.5, 17.5, 28.5]) for (let k = 0; k < 14; k += 2) turn(k + (y > 17 && y < 18 ? 1 : 0), () => arch(b, 0, y, 8.72 - (0.6 * y) / 35, 0.42, 1.7, r() < 0.6 ? 0.8 : 0.08));
  // Gallery of tall arches, then the balcony on its brackets
  drum(7.9, 35.3, 7.8, 43, 6); for (let k = 0; k < 14; k++) turn(k, () => { arch(b, 0, 37, 7.9, 0.98, 3.4, 1.05); stone(b, 0.34, 6.6, 0.4, 1.77, 38.9, 7.7, c, 0.26); });
  band(7.8, 42.6, 0.8, 1.5); b.lathe([[9.3, 43.4], [9.3, 43.5], [6.4, 43.52]], seg, { c: mul(c, 0.8), glow: 0.24 }, 0, 0, mz); b.lathe([[9.25, 44.5], [9.33, 44.56], [9.25, 44.62]], seg, { c: IRON, glow: 0.2 }, 0, 0, mz);
  for (let k = 0; k < 14; k++) for (const o of [-1.4, 0, 1.4]) turn(k, () => b.box(0.06, 1.1, 0.06, o, 44, 9.15, { c: IRON, glow: 0.2 }, 'lrf'));
  drum(6.3, 43.4, 6.2, 49.4, 4); for (let k = 0; k < 14; k++) turn(k, () => arch(b, 0, 45, 6.32, 0.62, 2.2, 1.25)); band(6.2, 49, 0.7, 0.7);
  b.lathe([[7.1, 49.6], [4.9, 54.2], [2.5, 59.6], [0.35, 64.6], [0.2, 65]], seg, { c: hex(0x5c666c), cell: TILES, glow: 0.2 }, 0, 0, mz); b.lathe([[0.16, 65], [0.42, 65.6], [0.12, 66.3], [0, 68.2]], 7, { c: hex(0xc9a256), glow: 0.9 }, 0, 0, mz);
  doors(b, 0, KERB + 0.8, mz + 8.8, 1.1, 2.9); glow.push({ p: b.point(0, 46, mz + 7), c: [1.5, 0.9, 0.45], size: 5 }); for (const x of [-8, 8]) glow.push({ p: b.point(x, 0.7, mz + 7.5), c: [2, 1.3, 0.6], size: 2 });
  for (const x of [-21, 21]) { const u = b.part(x, 0, -12); tree(b, r, true, false); u(); b.box(2.2, 0.1, 0.5, x * 0.72, 0.6, -5, { c: hex(0x7a5232) }, 'lrtfk'); b.box(2.2, 0.45, 0.07, x * 0.72, 0.95, -5.26, { c: hex(0x7a5232) }, 'lrtfk'); for (const d of [-0.9, 0.9]) b.box(0.08, 0.5, 0.45, x * 0.72 + d, 0.36, -5, { c: IRON }, 'lrf'); }
  for (let x = -half + 2; x < half; x += 3) b.lathe([[0.09, 0], [0.055, 0.7], [0.075, 0.82], [0, 0.93]], 5, { c: IRON, gloss: 0.5 }, x, KERB, 0.4);
};
/** The quarter's mosque on its square: a stone prayer hall under one lead dome on an eight-sided drum, a porch of three arches with small domes,
 *  one slender minaret with its balcony ringed in lights, a fountain with a pointed roof, a plane tree, railings along the pavement. Floodlit from below. */
const mosque = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  plaza(b, half, set, r, true); const mz = -17.5, W = 6.6, c = hex(0xd2c4a6), lead: Look = { c: hex(0x76808a), glow: 0.24, gloss: 0.6 }, gold: Look = { c: hex(0xd8b050), glow: 1.1, gloss: 1 }, Hh = 10.4;
  const side = (x: number, z: number, ry: number, f: () => void): void => { const u = b.part(x, 0, z, ry); f(); u(); };
  // Prayer hall: four walls of coursed stone, two rows of round-headed windows on each, a cornice
  side(0, mz + W, 0, () => face(b, -W, W, 0, Hh, 0, c, 0.3)); for (const e of [-1, 1]) side(e * W, mz, (e * Math.PI) / 2, () => { face(b, -W, W, 0, Hh, 0, c, 0.26); for (const x of [-3.6, 0, 3.6]) { arch(b, x, 1.6, 0.02, 0.55, 2.6, r() < 0.7 ? 0.85 : 0.2); arch(b, x, 6.2, 0.02, 0.45, 2.2, 0.75); } });
  b.box(W * 2, Hh, 0.2, 0, Hh / 2, mz - W, { c: mul(c, 0.7), glow: 0.08 }, 'k');
  for (const x of [-3.6, 3.6]) arch(b, x, 6.2, mz + W + 0.02, 0.45, 2.2, 0.8); arch(b, 0, 6.6, mz + W + 0.02, 0.65, 2.8, 0.9);
  b.box(W * 2 + 0.6, 0.4, W * 2 + 0.6, 0, Hh + 0.2, mz, { c: mul(c, 1.1), glow: 0.22 }, 'lrtfkb'); for (const e of [-1, 1]) for (const f of [-1, 1]) b.lathe([[0.7, 0], [0.55, 0.9], [0, 1.9]], 8, lead, e * (W - 0.5), Hh + 0.4, mz + f * (W - 0.5));
  // Drum with its small windows, then the dome and the crescent
  const turn = (k: number, f: () => void): void => { const u = b.part(0, 0, mz, (k * Math.PI * 2) / 8 + Math.PI / 8); f(); u(); };
  b.lathe([[5.7, Hh + 0.4], [5.7, Hh + 2.2], [5.95, Hh + 2.35], [5.95, Hh + 2.6]], 8, { c, glow: 0.24 }, 0, 0, mz); for (let k = 0; k < 8; k++) turn(k, () => arch(b, 0, Hh + 0.75, 5.32, 0.32, 1.25, 0.9));
  b.lathe([[5.85, 0], [5.65, 1.5], [5.05, 2.95], [4.1, 4.15], [2.9, 5.05], [1.5, 5.65], [0.2, 5.84], [0, 5.85]].map(([q, y]) => [q, Hh + 2.6 + y] as [number, number]), 20, lead, 0, 0, mz);
  b.lathe([[0.16, 0], [0.32, 0.25], [0.12, 0.6], [0.28, 0.9], [0.06, 1.4], [0, 1.9]], 8, gold, 0, Hh + 8.4, mz); b.tube(arc(0, Hh + 10.75, mz, 0.42, 0.6, Math.PI * 2 - 0.6, 7).map(([x, y, z]): RGB => [x + 0.1, y, z]), 0.07, 3, gold);
  // Porch: three arches on four columns under a flat roof with three small domes
  const pz = mz + W + 2.2, ph = 5.4; b.box(W * 2 + 0.4, 0.5, 4.6, 0, ph + 0.25, pz, { c: mul(c, 1.05), glow: 0.26 }, 'lrtfb'); b.box(W * 2 + 0.6, 0.3, 4.8, 0, KERB + 0.15, pz, { c: mul(c, 0.8), cell: CONCRETE, glow: 0.2 }, 'lrtf');
  for (const x of [-W, -W / 3, W / 3, W]) { b.lathe([[0.36, 0.3], [0.28, 0.5], [0.25, ph - 1], [0.36, ph - 0.7], [0.36, ph]], 8, { c: mul(c, 1.15), glow: 0.32 }, x, 0, pz + 1.9); }
  for (let i = 0; i < 3; i++) { const x = -W + (W * 2 * (i + 0.5)) / 3, a = (W * 2) / 6 - 0.36; b.tube(arc(x, ph - 1.75, pz + 2.05, a, 0, Math.PI, 8), 0.2, 4, { c: mul(c, 1.1), glow: 0.3 }); b.lathe([[1.5, 0], [1.4, 0.55], [1, 1.1], [0.4, 1.4], [0, 1.45]], 10, lead, x, ph + 0.5, pz); b.lathe([[0.06, 0], [0.04, 0.5], [0, 0.7]], 4, gold, x, ph + 1.95, pz); }
  doors(b, 0, KERB + 0.3, mz + W + 0.05, 1.05, 3.1); b.quad([-W, KERB + 0.3, mz + W + 0.03], [W, KERB + 0.3, mz + W + 0.03], [W, ph, mz + W + 0.03], [-W, ph, mz + W + 0.03], { c: hex(0xffd29a), glow: 0.32 });
  // The minaret: square foot, twelve-sided shaft, the balcony on corbels with a railing and a ring of lights, the lead cone and its finial
  const mx = W + 1.9, mzz = mz + W - 1, sh: Look = { c: mul(c, 1.05), glow: 0.3 }; b.box(2.5, 4.4, 2.5, mx, 2.2, mzz, { c, cell: CONCRETE, glow: 0.3 }, 'lrtfk');
  b.lathe([[1.25, 4.4], [1.05, 5.4], [1.0, 23.5], [1.18, 23.9], [1.6, 24.6], [1.75, 24.75]], 12, j => ({ ...sh, glow: 0.34 - j * 0.03 }), mx, 0, mzz); b.lathe([[1.75, 24.75], [0.8, 24.8]], 12, sh, mx, 0, mzz);
  b.lathe([[1.72, 24.8], [1.72, 25.75], [1.6, 25.8]], 12, { c: mul(c, 1.2), glow: 0.35 }, mx, 0, mzz); b.lathe([[0.85, 24.8], [0.82, 29.2], [1.0, 29.4], [1.05, 29.55]], 12, sh, mx, 0, mzz);
  b.lathe([[1.08, 29.5], [0.6, 32.2], [0.16, 34.8], [0.02, 35.2]], 12, lead, mx, 0, mzz); b.lathe([[0.07, 35.1], [0.14, 35.4], [0.05, 35.8], [0, 36.5]], 6, gold, mx, 0, mzz);
  for (let k = 0; k < 12; k++) { const a = (k / 12) * Math.PI * 2; glow.push({ p: b.point(mx + Math.cos(a) * 1.85, 25.95, mzz + Math.sin(a) * 1.85), c: [2, 1.6, 1.05], size: 0.7 }); }
  glow.push({ p: b.point(mx, 36.2, mzz), c: [2.2, 1.7, 0.8], size: 1.4 }, { p: b.point(0, Hh + 10.4, mz), c: [2.2, 1.7, 0.8], size: 1.6 }); for (const x of [-W - 1, W + 1]) glow.push({ p: b.point(x, 0.6, mz + W + 4.6), c: [2, 1.3, 0.6], size: 2 });
  // Fountain with a pointed roof on eight posts, a plane tree, benches, two lamps, railings along the pavement
  const fx = -W - 9, fz = mz + 7; b.lathe([[1.7, 0.1], [1.7, 0.85], [1.5, 0.9], [1.3, 0.9], [1.3, 0.75]], 8, { c, glow: 0.3 }, fx, 0, fz); b.lathe([[0.5, 0.75], [0.45, 1.6], [0.6, 1.7], [0, 1.9]], 8, { c: mul(c, 1.1), glow: 0.35 }, fx, 0, fz);
  for (let k = 0; k < 8; k++) { const a = (k / 8) * Math.PI * 2 + Math.PI / 8; b.box(0.16, 2.6, 0.16, fx + Math.cos(a) * 2.1, KERB + 1.3, fz + Math.sin(a) * 2.1, { c: hex(0x6a5038), glow: 0.25 }, 'lrfk'); }
  b.lathe([[2.6, 2.75], [2.6, 2.95], [1.6, 3.6], [0.2, 4.6], [0, 4.7]], 8, lead, fx, 0, fz); b.lathe([[0.05, 4.6], [0, 5.1]], 4, gold, fx, 0, fz);
  { const u = b.part(-W - 16, 0, mz - 4); tree(b, r, true, false); u(); } for (const x of [W + 8, W + 12]) { b.box(2.2, 0.1, 0.5, x, 0.6, mz + 9, { c: hex(0x7a5232) }, 'lrtfk'); b.box(2.2, 0.45, 0.07, x, 0.95, mz + 8.74, { c: hex(0x7a5232) }, 'lrtfk'); for (const d of [-0.9, 0.9]) b.box(0.08, 0.5, 0.45, x + d, 0.36, mz + 9, { c: IRON }, 'lrf'); }
  for (const x of [-W - 3, W + 5.5]) { const z = mz + W + 6; b.lathe([[0.18, 0], [0.08, 0.6], [0.06, 3.8]], 6, { c: IRON, gloss: 0.5 }, x, 0.14, z); b.lathe([[0, -0.25], [0.24, 0], [0, 0.26]], 6, { c: [1, 0.74, 0.44], glow: 4 }, x, 4.15, z); glow.push({ p: b.point(x, 4.15, z), c: [1.8, 1.1, 0.5], size: 2.4 }); }
  fence(b, half - 4.5, -0.6, 2.6);
  if (b.lay.t.place === 'yildirim') tomb(b, -W - 17, mz + 10); // by the pavement at the far end: the house before the lot hides the near end from the road
};
/** Yıldırım's neighbour in Bursa is the Green Tomb: eight sides of turquoise tile under a lead dome, an arched window to a side, a door to the street. */
const tomb = (b: Bag, x: number, z: number): void => {
  const R = 4.4, A = R * Math.cos(Math.PI / 8), tile = hex(0x1f8a96), band: Look = { c: hex(0xd8ccb0), glow: 0.3 }, u = b.part(x, 0, z);
  const side = (k: number, f: () => void): void => { const v = b.part(0, 0, 0, (k * Math.PI) / 4); f(); v(); };
  const eight = b.part(0, 0, 0, Math.PI / 8); // a flat face to the street
  b.lathe([[R + 0.5, 0], [R + 0.5, 0.5], [R, 0.5]], 8, band); b.lathe([[R, 0.5], [R, 7.2]], 8, { c: tile, glow: 0.34, gloss: 0.5 });
  b.lathe([[R, 7.2], [R + 0.32, 7.35], [R + 0.32, 7.75], [R - 0.2, 7.8]], 8, band); b.lathe([[R - 0.7, 7.8], [R - 0.7, 9], [R - 0.45, 9.1]], 8, { c: mul(tile, 0.85), glow: 0.3 });
  b.lathe([[3.95, 9.1], [3.8, 10.3], [3.2, 11.4], [2.2, 12.2], [1, 12.65], [0, 12.75]], 16, { c: hex(0x76808a), glow: 0.24, gloss: 0.6 });
  eight();
  b.lathe([[0.12, 12.7], [0.24, 12.9], [0.08, 13.2], [0, 13.9]], 6, { c: hex(0xd8b050), glow: 1.1, gloss: 1 });
  for (let k = 0; k < 8; k++) side(k, () => { face(b, -1.35, 1.35, 0.9, 6.7, A + 0.03, mul(tile, 0.55), 0.3); face(b, -R * 0.37, R * 0.37, 6.85, 7.15, A + 0.04, hex(0x2a4a8a), 0.4);
    if (k) arch(b, 0, 2.4, A + 0.06, 0.6, 2.6, k % 2 ? 0.75 : 0.2); else doors(b, 0, 0.5, A + 0.08, 0.85, 3.2); });
  u();
};
/** The square: a lantern monument of four arches round a flame-topped shaft on the plaza, the tram at its edge, benches and tall lamps. */
const square = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  plaza(b, half, set, r);
  const mz = -13, m: Look = { c: STONE, cell: CONCRETE }, lit: Look = { c: STONE, glow: 0.34 }, bronze: Look = { c: hex(0x9a7236), glow: 0.3, gloss: 1 };
  b.lathe([[7.4, 0.14], [7.4, 0.17], [5.4, 0.18]], 24, { c: hex(0x4a4038), gloss: 0.6, soft: true }, 0, 0, mz); b.lathe([[4.6, 0.14], [4.5, 0.42], [3.8, 0.44], [3.7, 0.72], [3, 0.74], [2.9, 1.02], [0, 1.02]], 8, m, 0, 0, mz);
  for (const e of [-1, 1]) for (const f of [-1, 1]) { b.box(0.85, 5.6, 0.85, e * 1.75, 3.8, mz + f * 1.75, lit, 'lrfk'); b.box(1.1, 0.4, 1.1, e * 1.75, 6.75, mz + f * 1.75, m, 'lrfktb'); }
  for (const [ry, q] of [[0, 1], [0, -1], [Math.PI / 2, 1], [Math.PI / 2, -1]] as const) { const u = b.part(0, 0, mz, ry); b.tube([[-1.6, 6.9, q * 1.75], [-1.1, 7.75, q * 1.75], [0, 8.15, q * 1.75], [1.1, 7.75, q * 1.75], [1.6, 6.9, q * 1.75]], 0.24, 5, lit); u(); }
  b.box(4.5, 0.45, 4.5, 0, 8.35, mz, { c: STONE, glow: 0.2 }, 'lrfktb'); pyramid(b, 0, mz, 2.1, 8.55, 1.7, { c: hex(0x56706a), glow: 0.2 });
  b.lathe([[0.75, 1], [0.55, 1.5], [0.3, 6.4], [0.5, 6.7], [0, 6.9]], 8, bronze, 0, 0, mz); b.lathe([[0.1, 10.2], [0.34, 10.8], [0.12, 11.5], [0, 12]], 7, { c: hex(0xffb050), glow: 2.6 }, 0, 0, mz);
  glow.push({ p: b.point(0, 10.9, mz), c: [2.4, 1.3, 0.5], size: 3.5 }); for (const e of [-1, 1]) for (const f of [-1, 1]) glow.push({ p: b.point(e * 2.9, 1.2, mz + f * 2.9), c: [2, 1.3, 0.6], size: 1.8 });
  // Tram at the edge of the square, on a short length of track with its wire
  { const z = -2.3, x = 27; for (const d of [-0.72, 0.72]) b.box(34, 0.03, 0.1, x - 6, 0.16, z + d, { c: hex(0xa8a49c), gloss: 1 }, 't'); b.box(34, 0.03, 0.03, x - 6, 5.8, z, { c: IRON }, 'bf'); const u = b.part(x, 0.14, z); tramcar(b, glow); u(); }
  // Lamps with three globes, benches, a row of bollards at the kerb
  for (const x of [-34, -12, 12, 34]) { const z = -19.5; b.lathe([[0.22, 0], [0.09, 0.6], [0.06, 4.4]], 6, { c: IRON, gloss: 0.5 }, x, 0.14, z); for (const [dx, y] of [[-0.55, 4.3], [0, 4.9], [0.55, 4.3]] as const) { b.tube([[x, 4, z], [x + dx, y, z]], 0.025, 3, { c: IRON }); b.lathe([[0, -0.2], [0.2, 0], [0, 0.22]], 6, { c: [1, 0.74, 0.44], glow: 4 }, x + dx, y + 0.3, z); } glow.push({ p: b.point(x, 5, z), c: [1.8, 1.1, 0.5], size: 2.8 }); }
  for (const x of [-9, 9]) { b.box(2.2, 0.1, 0.5, x, 0.6, -7, { c: hex(0x7a5232) }, 'lrtfk'); b.box(2.2, 0.45, 0.07, x, 0.95, -7.26, { c: hex(0x7a5232) }, 'lrtfk'); for (const d of [-0.9, 0.9]) b.box(0.08, 0.5, 0.45, x + d, 0.36, -7, { c: IRON }, 'lrf'); }
  for (let x = -half + 2; x < half; x += 3) if (Math.abs(x - 21) > 17) b.lathe([[0.09, 0], [0.055, 0.7], [0.075, 0.82], [0, 0.93]], 5, { c: IRON, gloss: 0.5 }, x, KERB, 0.4);
  for (const x of [-40, -24, 2, 40]) { const u = b.part(x, 0, -set + 4); tree(b, r, true, false); u(); }
};

/** The red-brick school on Balat's hill: it stands on a terrace behind a high wall of coursed stone, a long front of three storeys in brick with
 *  pale stone bands and round-headed windows, end pavilions under pyramid roofs, and a central tower whose eight-sided lantern drum carries a
 *  green copper dome. A stair climbs the wall to the gate. Floodlit from the terrace, so the brick warms below and darkens towards the dome. */
const school = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  const T = 5.2, brick = hex(0xb8584a), pale = hex(0xe2d6bc), copper: Look = { c: hex(0x4f8a78), glow: 0.3, gloss: 0.5 }, gold: Look = { c: hex(0xd8b050), glow: 1, gloss: 1 }, wz = set - 0.45;
  const lit = (y: number): number => 0.5 - 0.3 * Math.min(1, Math.max(0, y - T) / 26);
  /** Brick laid at its own size (a cell is 1.2 by 2.4 m), in bands that darken with height. */
  const bricks = (x0: number, x1: number, y0: number, y1: number, z: number, k = 1): void => { const nx = Math.max(1, Math.round((x1 - x0) / 1.2)), ny = Math.max(1, Math.round((y1 - y0) / 2.4));
    for (let j = 0; j < ny; j++) { const e = y0 + ((y1 - y0) * j) / ny, f = y0 + ((y1 - y0) * (j + 1)) / ny, look: Look = { c: brick, cell: BRICK, glow: lit((e + f) / 2) * k };
      for (let i = 0; i < nx; i++) { const a = x0 + ((x1 - x0) * i) / nx, c = x0 + ((x1 - x0) * (i + 1)) / nx; b.quad([a, e, z], [c, e, z], [c, f, z], [a, f, z], look); } } };
  // The wall: coursed stone either side of the stair, its coping and a railing; lanterns on the piers at the head of the stair
  for (const [a, c] of [[-half, -3.4], [3.4, half]] as const) face(b, a, c, 0, T, wz, hex(0x8e8574), 0.26); stone(b, half * 2, 0.24, 0.62, 0, T + 0.12, wz - 0.1, hex(0xb4a890), 0.3);
  for (let x = -half + 0.3; x < half; x += 0.36) if (Math.abs(x) > 3.3) b.box(0.035, 1.05, 0.035, x, T + 0.76, wz - 0.12, { c: IRON }, 'lrf'); for (const e of [-1, 1]) b.box(half - 3.3, 0.05, 0.05, e * (half + 3.3) / 2, T + 1.25, wz - 0.12, { c: IRON }, 'ft');
  const n = Math.round(T / 0.18), rise = T / n; for (let i = 0; i < n; i++) stone(b, 6.4, rise, 0.32, 0, rise * (i + 0.5), wz - i * 0.32, hex(0xb4a890), 0.24 + (i / n) * 0.12);
  for (const e of [-1, 1]) { pier(b, 0.7, 0, T + 1.6, 0.7, e * 3.5, wz, hex(0x9a907e), 0.28); b.box(0.3, 0.42, 0.3, e * 3.5, T + 1.85, wz, { c: hex(0xffd690), glow: 4 }, 'lrfkt'); glow.push({ p: b.point(e * 3.5, T + 1.85, wz), c: [2, 1.3, 0.6], size: 2 }); b.box(0.4, 0.3, n * 0.32, e * 3.35, T / 2, wz - n * 0.16, { c: hex(0x9a907e), cell: CONCRETE, glow: 0.2 }, e < 0 ? 'lt' : 'rt'); }
  for (let i = 0; i < 8; i++) for (let j = 0; j < 3; j++) { const x0 = -half + (half * i) / 4, z0 = wz - 0.6 - ((wz - 0.6) * j) / 3, z1 = wz - 0.6 - ((wz - 0.6) * (j + 1)) / 3; b.quad([x0, T, z0], [x0 + half / 4, T, z0], [x0 + half / 4, T, z1], [x0, T, z1], { c: mul(hex(0x8d8478), (i + j) % 2 ? 1 : 0.8), cell: CONCRETE, soft: true }); }
  // The long front: brick between stone bands, three rows of round-headed windows, a cornice, and a tiled hipped roof behind
  const W = half - 6, Hh = 13.2, top = T + Hh, rows = [T + 1, T + 5.4, T + 9.6];
  bricks(-W, -6.2, T, top, 0); bricks(6.2, W, T, top, 0); for (const e of [-1, 1]) b.quad(e > 0 ? [W, T, 0] : [-W, T, -14], e > 0 ? [W, T, -14] : [-W, T, 0], e > 0 ? [W, top, -14] : [-W, top, 0], e > 0 ? [W, top, 0] : [-W, top, -14], { c: brick, cell: CONCRETE, glow: 0.18 });
  for (const y of [T + 0.2, T + 4.6, T + 8.85, top - 0.3]) stone(b, W * 2 + 0.2, y > top - 1 ? 0.5 : 0.28, y > top - 1 ? 0.7 : 0.36, 0, y, 0.16, pale, lit(y) * 0.9);
  for (let x = -W + 1.8; x < W - 1; x += 2.6) if (Math.abs(x) > 7.4) for (const [k, y] of rows.entries()) arch(b, x, y, 0.02, 0.5, k === 2 ? 2.4 : 2.9, r() < 0.55 ? 0.85 : 0.1);
  { const roof: Look = { c: hex(0x8a5a48), cell: TILES, glow: 0.12 }; b.quad([-W - 0.3, top + 0.2, 0.6], [W + 0.3, top + 0.2, 0.6], [W - 5, top + 4.5, -7], [-W + 5, top + 4.5, -7], roof); for (const e of [-1, 1]) b.tri(e > 0 ? [W + 0.3, top + 0.2, 0.6] : [-W - 0.3, top + 0.2, -14.6], e > 0 ? [W + 0.3, top + 0.2, -14.6] : [-W - 0.3, top + 0.2, 0.6], [e * (W - 5), top + 4.5, -7], roof); }
  // End pavilions: a storey higher, stone quoins, a pyramid roof with a finial
  for (const e of [-1, 1]) { const x = e * (W + 2.6), ht = top + 3.2; bricks(x - 2.9, x + 2.9, T, ht, 1); for (const s0 of [-1, 1]) b.quad(s0 * e > 0 ? [x + s0 * 2.9, T, 1] : [x + s0 * 2.9, T, -12], s0 * e > 0 ? [x + s0 * 2.9, T, -12] : [x + s0 * 2.9, T, 1], s0 * e > 0 ? [x + s0 * 2.9, ht, -12] : [x + s0 * 2.9, ht, 1], s0 * e > 0 ? [x + s0 * 2.9, ht, 1] : [x + s0 * 2.9, ht, -12], { c: brick, cell: CONCRETE, glow: 0.2 });
    for (let y = T; y < ht - 0.4; y += 0.9) for (const s0 of [-1, 1]) stone(b, (y / 0.9) % 2 < 1 ? 0.8 : 0.55, 0.42, 0.14, x + s0 * 2.6, y + 0.21, 1.07, pale, lit(y));
    for (const [k, y] of [...rows, T + 13.4].entries()) arch(b, x, y, 1.02, k === 3 ? 0.5 : 0.7, k === 3 ? 1.6 : 2.9, r() < 0.6 ? 0.9 : 0.12); stone(b, 6.2, 0.45, 0.6, x, ht, 1.1, pale, 0.3);
    pyramid(b, x, -5.5, 3.6, ht + 0.2, 5, { c: hex(0x8a5a48), cell: TILES, glow: 0.14 }); b.lathe([[0.12, 0], [0.2, 0.3], [0.05, 0.6], [0, 1.4]], 5, gold, x, ht + 5.1, -5.5); }
  // Central tower: a pavilion with the arched gate, rising above the roof; on it the eight-sided lantern drum, the copper dome and its lantern
  const tw = 6, th = T + 20.5; bricks(-tw, tw, T, th, 1.6, 1.1); for (const e of [-1, 1]) b.quad(e > 0 ? [tw, T, 1.6] : [-tw, T, -10], e > 0 ? [tw, T, -10] : [-tw, T, 1.6], e > 0 ? [tw, th, -10] : [-tw, th, 1.6], e > 0 ? [tw, th, 1.6] : [-tw, th, -10], { c: brick, cell: CONCRETE, glow: 0.22 });
  for (let y = T; y < th - 0.4; y += 0.9) for (const e of [-1, 1]) stone(b, (y / 0.9) % 2 < 1 ? 0.9 : 0.6, 0.42, 0.16, e * (tw - 0.35), y + 0.21, 1.68, pale, lit(y));
  half_(b, 0, T + 3.2, 1.63, 1.6, { c: hex(0xffc27a), glow: 0.95 }); b.quad([-1.6, T, 1.63], [1.6, T, 1.63], [1.6, T + 3.2, 1.63], [-1.6, T + 3.2, 1.63], { c: hex(0xffc27a), glow: 0.95 }); doors(b, 0, T, 1.66, 1.3, 3.1); b.tube(arc(0, T + 3.2, 1.75, 1.85, 0, Math.PI, 9), 0.2, 4, { c: pale, glow: 0.4 });
  for (const y of [T + 6, T + 10.4]) { arch(b, -2.6, y, 1.62, 0.55, 3, 0.85); arch(b, 2.6, y, 1.62, 0.55, 3, 0.85); } arch(b, 0, T + 14, 1.62, 1.1, 3.2, 0.95);
  for (const y of [T + 4.8, T + 9.2, T + 13.6, th - 0.2]) stone(b, tw * 2 + 0.5, 0.36, 0.5, 0, y, 1.75, pale, lit(y)); for (let x = -tw; x <= tw + 0.01; x += 0.6) stone(b, 0.24, 0.3, 0.3, x, th - 0.55, 1.7, pale, lit(th) * 0.8);
  // the clock under the drum: a white face with dark hands, lit from inside
  { const u = b.part(0, th - 1.6, 1.68, 0, 0, Math.PI / 2); b.lathe([[1.02, -0.02], [1.02, 0.06], [0.9, 0.08]], 16, { c: pale, glow: 0.45 }); b.lathe([[0.9, 0.06], [0, 0.07]], 16, { c: hex(0xf4ecd8), glow: 1.5 }); u();
    b.box(0.07, 0.62, 0.03, 0.12, th - 1.36, 1.77, { c: hex(0x14110d) }, 'f'); b.box(0.48, 0.07, 0.03, -0.2, th - 1.6, 1.78, { c: hex(0x14110d) }, 'f'); }
  const mz = -4.2, turn = (k: number, f: () => void): void => { const u = b.part(0, 0, mz, (k * Math.PI) / 4 + Math.PI / 8); f(); u(); };
  b.lathe([[5.4, th], [5.4, th + 0.6], [4.6, th + 0.65]], 8, { c: pale, glow: 0.3 }, 0, 0, mz); b.lathe([[4.4, th + 0.6], [4.4, th + 5.2]], 8, { c: brick, glow: 0.22 }, 0, 0, mz);
  for (let k = 0; k < 8; k++) turn(k, () => { arch(b, 0, th + 1.5, 4.08, 0.62, 2.9, 1.1); stone(b, 0.5, 4.6, 0.5, 1.8, th + 2.9, 4.05, pale, 0.3); });
  b.lathe([[4.9, th + 5.2], [4.9, th + 5.7], [4.5, th + 5.8]], 8, { c: pale, glow: 0.28 }, 0, 0, mz);
  b.lathe([[4.5, 0], [4.35, 1.3], [3.8, 2.7], [2.8, 3.9], [1.5, 4.7], [0.7, 4.95]].map(([q, y]) => [q, th + 5.8 + y] as [number, number]), 16, copper, 0, 0, mz);
  b.lathe([[0.75, th + 10.7], [0.75, th + 12.2], [0.95, th + 12.35], [0, th + 13.3]], 8, j => (j < 2 ? { c: [1, 0.78, 0.48], glow: 2.2 } : copper), 0, 0, mz); b.lathe([[0.1, th + 13.2], [0.22, th + 13.6], [0.06, th + 14], [0, th + 15.2]], 6, gold, 0, 0, mz);
  glow.push({ p: b.point(0, th + 11.4, mz), c: [2, 1.4, 0.7], size: 2.6 }, { p: b.point(0, th + 3, mz + 4.6), c: [1.6, 1, 0.5], size: 4 }); for (const x of [-W + 4, -9, 9, W - 4]) glow.push({ p: b.point(x, T + 0.5, 1.4), c: [2, 1.3, 0.6], size: 2.2 });
  // Cypresses on the terrace and a plane tree at the corner
  for (const x of [-W - 7.5, W + 7.5, -8.5, 8.5]) b.lathe([[0.35, 0], [1.05, 1.4], [1.2, 3.5], [0.9, 6.5], [0.45, 8.6], [0, 9.6]], 7, { c: hex(0x1e3a22), glow: 0.1 }, x, T, Math.abs(x) < 9 ? wz - 2.5 : -3);
};
const half_ = half;

export const lots = (lay: Layout, glow: Glow[], spots: Spot[], shade: { x: number; z: number; turn: number; half: number; deep: number; high: number }[]): Bag[] => lay.place.lots.map((l, i) => {
  const b = new Bag(lay), r = seeded(300 + i), s = l.s + l.len / 2, d = l.side * (H + lay.walk), open = l.what === 'square' || l.what === 'tower' || l.what === 'mosque', back = open ? d : d + l.side * l.set;
  // the map's sign, seen from most of the lap over the roofs: Galata's tower, Ankara's citadel on its rock, Izmir's clock tower
  const first = lay.place.lots.findIndex(o => o.what === 'own') === i, big = l.what === 'tower' ? 2.1 : first && lay.t.place === 'ankara' ? 1.7 : first && lay.t.place === 'izmir' ? 1.6 : 1;
  b.at(s, back, 0, (-l.side * Math.PI) / 2, big);
  if (l.what === 'own') CITIES[lay.t.place]!.lot(b, l, lay.place.lots.slice(0, i).filter(o => o.what === 'own').length, glow, r); else if (l.what === 'church') church(b, l.set); else if (l.what === 'screens') screens(b, l.len / 2, l.set, glow, r); else if (l.what === 'basilica') basilica(b, l.len / 2, l.set, glow); else if (l.what === 'duomo') duomo(b, l.len / 2, l.set, glow); else if (l.what === 'rail') railway(b, l.side, lay.walk, glow); else if (l.what === 'school') school(b, l.len / 2, l.set, glow, r); else if (l.what === 'consulate') consulate(b, l.set, r); else if (l.what === 'tower') tower(b, l.len / 2, l.set, glow, r); else if (l.what === 'mosque') { mosque(b, l.len / 2, l.set, glow, r); for (const x of [-2.4, 2.8]) spots.push({ s: s + l.side * -x, d: d + l.side * 6.5, rot: (l.side * Math.PI) / 2 + x * 0.3, pose: 'stand', seed: r(), y: 0.02 }); }
  else { square(b, l.len / 2, l.set, glow, r); for (const x of [-9.4, 9]) spots.push({ s: s + l.side * -x, d: d + l.side * 7, rot: (l.side * Math.PI) / 2, pose: 'sit', seed: r(), y: 0.02 }); }
  // Footprints for the sun: the building, or the monument in the middle of the square
  const [z, half, deep, high] = l.foot ?? (l.what === 'church' ? [0, 6, 12, 16] : l.what === 'screens' ? [0, l.len / 2, 12, 32] : l.what === 'basilica' ? [-2, 10, 16, 20] : l.what === 'duomo' ? [0, 11, 34, 20] : l.what === 'rail' ? [H + lay.walk, 4.3, 70, 9] : l.what === 'school' ? [-6, l.len / 2 - 3, 14, 20] : l.what === 'consulate' ? [0, 14, 10, 12] : l.what === 'tower' ? [-7, 8.5, 17, 50] : l.what === 'mosque' ? [-17.5, 7, 14, 18] : [-10.7, 2.3, 4.6, 9]), o = b.point(0, 0, z), f = b.point(0, 0, z + 1);
  shade.push({ x: o.x, z: o.z, turn: Math.atan2(f.x - o.x, f.z - o.z), half, deep, high });
  return b;
});
