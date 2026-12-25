/** Bridge with its necklace of lights, floodlit mosque on its pier, ferries; inland the church, consulate and square that break the terraces.
 *  Light is painted into the vertices: one draw each. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { PANE, CONCRETE, STAR, TILES } from './atlas';
import { tree, type Glow } from './dress';
import { ROUTE, ring } from './houses';
import type { Spot } from './life';
import { Bag, H, KERB, hex, mul, seeded, type Layout, type Look, type RGB } from './kit';
import { buoy, yali } from './props';
import type { Shine } from './quay';
import type { Span } from './span';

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

export const landmarks = async (lay: Layout, glow: Glow[]): Promise<{ bridge: Bag; mosque: Bag; shore: Bag; shine: Shine[]; spans: Span[]; ferries: { b: Bag; at: THREE.Vector3; way: THREE.Vector3 }[] }> => {
  const ld = new GLTFLoader(), [bg, mg, fg] = await Promise.all(['landmark_bridge_v2_lod1', 'landmark_mosque_v2_lod1', 'ferry_lod0'].map(async f => (await ld.loadAsync(`models/${f}.glb`)).scene)), t = lay.t;
  // Bridge: it stands right behind the mosque and runs on over the town to the far bank, so it looms over both the water and the road.
  // Local x runs across the strait, +540 the near tower; anything past the deck's town end is cut off where it would stand on a street.
  const bridge = new Bag(lay), bm = spin(-650, 0, -335, 0).multiply(new THREE.Matrix4().makeScale(1, 1.12, 1)), top = new Map<number, number>(); bg.updateMatrixWorld(true);
  bg.traverse(o => { o.visible = !/Lamp/.test(((o as THREE.Mesh).material as THREE.Material | undefined)?.name ?? ''); });
  bake(bridge, bg, bm, (name, y, n) => { // towers floodlit from their feet in warm white, a violet wash higher up, the girder a blue line
    const foot = Math.exp(-y / 45), deck = Math.exp(-Math.abs(y - 66) / 26), crown = y > 140 ? (y - 140) / 40 : 0, face = 0.55 + 0.45 * Math.abs(n.x) + 0.2 * Math.abs(n.z);
    if (/Steel/.test(name)) { const k = (0.05 + 0.6 * foot + 0.2 * deck + 0.36 * crown) * face, v = Math.min(1, Math.max(0, (y - 70) / 60)); return { c: n.y < -0.5 ? [0.07, 0.035, 0.17] : [k * (1 - 0.45 * v) + 0.015, k * (0.78 - 0.52 * v) + 0.02, k * (0.55 + 0.35 * v) + 0.05], glow: 1 }; }
    return { c: /Cable/.test(name) ? [0.05, 0.045, 0.11] : [0.04 + 0.10 * foot, 0.045 + 0.075 * foot, 0.07 + 0.05 * foot], glow: 1 }; });
  // Tower legs: the model's flat faces are clad in courses of plate, each graded from the lamp colour below to the one above, with dark joints and one lit edge
  bridge.origin(560, -H - 34);
  for (const x0 of [-540, 540]) for (const z0 of [-1, 1]) { const corner = (y: number, ex: number, ez: number): THREE.Vector3 => { const f = y / 170, x = x0 + ex * (4.7 - 1.7 * f + 0.12), z = z0 * ((ez > 0 ? 24.4 - 4.2 * f : 18.9 - 2.7 * f) + ez * 0.12); return new THREE.Vector3(x, y, z).applyMatrix4(bm); };
    const tone = (y: number, k: number): RGB => { const v = Math.min(1, Math.max(0, (y - 70) / 60)), e = (0.05 + 0.55 * Math.exp(-y / 45) + 0.2 * Math.exp(-Math.abs(y - 66) / 26)) * k; return [e * (1 - 0.45 * v) + 0.015, e * (0.78 - 0.52 * v) + 0.02, e * (0.55 + 0.35 * v) + 0.05]; };
    const ring = [[1, 1], [1, -1], [-1, -1], [-1, 1]] as const;
    for (let i = 0; i < 4; i++) { const [a, c] = z0 > 0 ? [ring[(i + 1) % 4], ring[i]] : [ring[i], ring[(i + 1) % 4]], side = i % 2 ? 0.7 : 1.05;
      const plate = (y0: number, y1: number, u0: number, u1: number, k0: number, k1: number): void => { const at = (y: number, u: number): RGB => corner(y, a[0], a[1]).lerp(corner(y, c[0], c[1]), u).toArray(); const q = [at(y0, u0), at(y0, u1), at(y1, u1), at(y1, u0)], id = q.map((v, j) => bridge.vert(...v, (v[0] - corner((y0 + y1) / 2, 0, 0).x), 0, (v[2] - corner((y0 + y1) / 2, 0, 0).z), 0.5, 0.5, { c: tone(v[1], j < 2 ? k0 : k1), glow: 1 })); bridge.i.push(id[0], id[1], id[2], id[0], id[2], id[3]); };
      for (let y = 2, n = 0; y < 168; y += 9, n++) { const top = Math.min(168, y + 9), w = side * (0.9 + 0.2 * ((n * 7 + i * 3) % 5) / 4); plate(y, top - 0.45, 0.06, 0.485, w * 1.3, w * 0.85); plate(y, top - 0.45, 0.515, 0.94, w * 1.15, w * 0.75); plate(top - 0.45, top, 0, 1, 0.25, 0.25); plate(y, top, 0, 0.06, 2.4, 2.4); plate(y, top, 0.485, 0.515, 0.3, 0.3); plate(y, top, 0.94, 1, 0.45, 0.45); } } }
  // The town end of the model carries a great anchorage block that would stand in a street: cut there, the deck runs on into the hill on two slim piers
  const cut = -650 + 735, P0 = bridge.p, kept: number[] = []; for (let j = 0; j < bridge.i.length; j += 3) { const t3 = bridge.i.slice(j, j + 3); // and the approach's concrete piers, which would stand in the road
    const x = t3.map(v => P0[v * 3]), pier = Math.min(...x) > -650 + 575 && Math.min(...t3.map(v => P0[v * 3 + 1])) < 55; if (Math.max(...x) < cut && !pier) kept.push(...t3); } bridge.i.length = 0; for (const v of kept) bridge.i.push(v);
  bridge.origin(560, -H - 34); bridge.box(360, 3.2, 30, cut + 180, 73.2, -335, { c: [0.012, 0.022, 0.06], glow: 1 }, 'fkbt');
  bg.traverse(o => { const m = o as THREE.Mesh; if (!m.isMesh || !/Cable/.test((m.material as THREE.Material).name)) return; const P = m.geometry.getAttribute('position'), v = new THREE.Vector3(); for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i).applyMatrix4(m.matrixWorld); const k = Math.round(v.x / 10); top.set(k, Math.max(top.get(k) ?? 0, v.y)); } });
  // The light on the bridge: strings on the cables, a curtain on the hangers, outlines up the portal frames, and two rows along the deck
  const spans: Span[] = [], at = (x: number, y: number, z: number): THREE.Vector3 => new THREE.Vector3(x, y, z).applyMatrix4(bm), line = (a: THREE.Vector3, b: THREE.Vector3, q: Omit<Span, 'a' | 'b'>): void => { spans.push({ a, b, ...q }); };
  const ks = [...top.keys()].sort((a, b) => a - b), hi = (x: number): number => { let a = ks[0]; for (const k of ks) { if (k * 10 >= x) { const f = k === a ? 0 : (x / 10 - a) / (k - a); return top.get(a)! * (1 - f) + top.get(k)! * f; } a = k; } return top.get(a)!; };
  for (const z of [-19, 19]) for (let x = -760; x < 730; x += 15) { const y = hi(x), y1 = hi(x + 15); if (y > 68 && y1 > 68) line(at(x, y + 0.6, z), at(x + 15, y1 + 0.6, z), { show: 0, w: 2.6, k: 2.3, bead: 7 }); }
  // A lamp on every few metres of both main cables, turning colour with the ribbon under it; a soft glow in the damp air round the span
  const phase = (x: number): number => (((x - 650) / 900) % 1 + 1) % 1; // the model sits 650 m out, and the ribbons take their colour from the world's x
  for (const z of [-19, 19]) for (let x = -760; x < 730; x += 11) { const y = hi(x); if (y > 68) glow.push({ p: at(x, y + 1.2, z), c: [1.7, 1.7, 1.7], size: 3, fx: [51, phase(x)] }); }
  for (let x = -720; x <= 60; x += 130) glow.push({ p: at(x, 112 + 40 * Math.abs(x) / 720, 0), c: [0.035, 0.035, 0.035], size: 70, fx: [51, phase(x)] }); // over the water only: never near the lens
  for (let x = -743; x <= 730; x += 37) for (const z of [-15, 15]) glow.push({ p: at(x, 76, z), c: [1.7, 0.9, 0.35], size: 3 });
  for (let x = -743; x <= 730; x += 14) for (const z of [-17, 17]) { const y = hi(x) - 1; if (y > 78) line(at(x, 74, z), at(x, y, z), { show: 0.06, w: 0.8, k: 1.45, fade: 0.15 }); }
  for (const x of [-540, 540]) { for (const z of [-23, 23]) for (const e of [-6, 6]) line(at(x + e, 4, z), at(x + e, 186, z), { c: [1, 0.3, 0.72], w: 0.8, k: 1.2, fade: 0.35 });
    for (const y of [40, 122, 186]) { for (const e of [-6, 6]) line(at(x + e, y, -23), at(x + e, y, 23), { show: 0.3, w: 1, k: 1.7 }); bridge.origin(560, -H - 34); const q = at(x, y - 3, 0); bridge.box(9, 6, 40, q.x, q.y, q.z, { c: [0.05, 0.05, 0.07], glow: 1 }, 'lrtbfk'); } }
  for (const z of [-16.5, 16.5]) { line(at(-760, 63.5, z), at(730, 63.5, z), { show: 0.5, w: 1.2, k: 0.95 }); line(at(-760, 73, z * 0.95), at(730, 73, z * 0.95), { c: [1, 0.55, 0.2], w: 1, k: 1.3, bead: 13 }); }
  for (const z of [-9, 9]) line(at(-760, 61.5, z), at(730, 61.5, z), { show: 0.4, w: 1.4, k: 0.5 }); // washed underside, seen from below
  // Traffic: white lamps one way, red the other
  const v = new THREE.Vector3(1500, 0, 0), tr = seeded(31); for (let i = 0; i < 140; i++) { const f = i % 2 === 0; glow.push({ p: new THREE.Vector3(f ? -765 : 735, 68.5, f ? -15 : 15).applyMatrix4(bm), c: f ? [7, 6.4, 5.5] : [7, 0.4, 0.2], size: 5, mv: [f ? v.x : -v.x, 0, 0, 0.0125 + tr() * 0.004], fx: [0, tr()] }); }
  for (const x of [-540, 540]) { for (const z of [-20, 20]) glow.push({ p: new THREE.Vector3(x, 190, z).applyMatrix4(bm), c: [9, 0.12, 0.06], size: 15 }); /* steady, clear of the top cross beam: seen from the grid */ for (const z of [-30, 30]) glow.push({ p: new THREE.Vector3(x, 6, z).applyMatrix4(bm), c: [1.3, 0.12, 0.8], size: 9 }); }
  const mp = t.at(560, -H - 34), mosque = new Bag(lay), mm = spin(mp.x, -0.2, mp.z, 0.9), stone = hex(0xcabb9e), dome = hex(0x8a929c);
  // Night exposure: dim stone, warm from its own footlights and from the street lamps in front, so the wall falls off upwards instead of reading as one flat cream
  const wp = new THREE.Vector3(), lamps = lay.left.filter(l => Math.hypot(l.x - mp.x, l.z - mp.z) < 80);
  bake(mosque, mg, mm, (name, y, n, p) => { wp.copy(p).applyMatrix4(mm); let pool = 0; for (const l of lamps) { const d = l.distanceTo(wp), c = ((l.x - wp.x) * n.x + (l.y - wp.y) * n.y + (l.z - wp.z) * n.z) / d; if (c > 0) pool += (c * 45) / (d * d + 30); }
    if (/Glass/.test(name)) { const h = Math.abs(Math.sin(Math.round(p.x / 2.4) * 12.7 + Math.round(p.z / 2.4) * 31.3 + Math.round(y / 4) * 7.1)); return { c: [1, 0.5 + 0.1 * h, 0.2], glow: h < 0.25 ? 0.08 : 0.3 + 0.3 * h }; }
    if (/Lamp/.test(name)) return { c: [1, 0.62, 0.28], glow: 3 };
    const up = Math.exp(-y / 7), under = 0.65 - 0.35 * n.y, k = (0.025 + 0.3 * up + (y > 26 ? 0.14 : 0)) * under, c = /Dome/.test(name) ? dome : /Iron/.test(name) ? hex(0x9a7a3a) : stone;
    return { c: [c[0] * (k + pool + 0.01), c[1] * (k * 0.66 + pool * 0.6 + 0.013), c[2] * (k * 0.36 + pool * 0.28 + 0.03)], glow: 1 }; });
  masonry(mosque, mg, mm);
  mosque.origin(560, -H - 34); const pier = spin(mp.x, 0, mp.z, 0.9), ring: [number, number][] = [[-26, -23], [26, -23], [26, 23], [-26, 23]], c = (q: [number, number], y: number): RGB => { const v = new THREE.Vector3(q[0], y, q[1]).applyMatrix4(pier); return [v.x, v.y, v.z]; }; for (let i = 0; i < 4; i++) { const a = ring[i], b = ring[(i + 1) % 4]; mosque.quad(c(a, -2.6), c(b, -2.6), c(b, 0.1), c(a, 0.1), { c: hex(0x5a544c), glow: 0.12 }); } mosque.quad(c(ring[3], 0.1), c(ring[2], 0.1), c(ring[1], 0.1), c(ring[0], 0.1), { c: hex(0x6a6256), glow: 0.22 });
  for (const a of ring) { const v = c([a[0] * 0.86, a[1] * 0.86], 1.4); glow.push({ p: new THREE.Vector3(...v), c: [1.6, 1, 0.5], size: 2.6 }); }
  // Ferries are double-ended: they go out and come back without turning
  const ferries = [[-120, 40, 0.4, 130], [-105, -120, 0.12, 190], [-260, -240, 2.2, 210]].map(([x, z, r, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(Math.sin(r) * reach, 0, Math.cos(r) * reach); bake(b, fg, spin(x, -1.7, z, r), (name, y, n, p) => { // lit saloon windows, not all alike; hull, rubbing strake, white decks that darken towards their roofs, black-topped funnel
      if (/glass/.test(name)) { const h = Math.abs(Math.sin(Math.floor(p.z / 2.2) * 37.7 + Math.floor(y / 2.6) * 11.3)); return { c: h < 0.22 ? [0.05, 0.07, 0.1] : [1, 0.6, 0.27], glow: h < 0.22 ? 0.3 : 0.75 + h * 0.5 }; }
      const c = y < 0.7 ? hex(0x6a1818) : y < 1.9 ? hex(0x14161a) : y > 8.6 ? hex(0x101114) : y > 7.6 ? hex(0x9a2a1c) : hex(0xd8d4c8), deck = ((y - 1.9) / 2.7) % 1;
      return { c, glow: y < 1.9 ? 0.12 : 0.035 + 0.1 * Math.max(0, deck) * Math.max(0, 1 - Math.abs(n.y)) + 0.12 * Math.max(0, -n.y) + 0.025 * Math.max(0, n.y) }; });
    for (let k = -20; k <= 20; k += 8) glow.push({ p: new THREE.Vector3(0, 9.6, k).applyMatrix4(spin(x, -1.7, z, r)), c: [1.4, 1, 0.6], size: 1.6, mv: [way.x, 0, way.z, -FERRY] }); return { b, at: new THREE.Vector3(), way }; });
  // Opposite bank: a promenade of lamps at the waterline and house lights climbing the hill; their streaks carry the dark water
  const r = seeded(63); for (let i = 0; i < 1600; i++) { const low = i < 170, a = low ? (i / 170) * Math.PI * 1.25 + 2.55 : r() * Math.PI * 1.25 + 2.55, d = 1380, w = r(); glow.push({ p: new THREE.Vector3(Math.sin(a) * d, low ? 3 + r() * 3 : 6 + r() ** 1.6 * 85, Math.cos(a) * d), c: w < 0.75 ? [2.2, 1.25, 0.55] : w < 0.92 ? [1.9, 1.7, 1.4] : [0.8, 1.3, 2.2], size: low ? 6 + r() * 4 : 2 + r() * 2.8 }); }
  const shore = new Bag(lay), WALK = lay.walk; [622, 645, 667, 690, 714, 738].forEach((s, i) => yali(shore, s, -(H + WALK + 8.5 + (i % 3) * 1.1), i, glow)); buoy(bridge, -62, 120, false, glow); buoy(bridge, -88, -60, true, glow); buoy(bridge, -150, -190, false, glow); // far apart: inside shore they would keep the houses in full detail from everywhere
  const shine: Shine[] = [], pt = (x: number, y: number, z: number): THREE.Vector3 => new THREE.Vector3(x, y, z).applyMatrix4(bm);
  for (let x = -600, i = 0; x <= 620; x += 22, i++) { shine.push({ p: pt(x, hi(x), -19), c: [0.65, 0.65, 0.65], k: 1.3, show: x / 1900 }); if (i % 2) shine.push({ p: pt(x, 66, 16), c: [0.5, 0.3, 0.14], k: 0.8 }); else shine.push({ p: pt(x, 64, 16), c: [0.8, 0.8, 0.8], show: 0.5 + x / 3800 }); }
  for (const x of [-540, 540]) for (const z of [-20, 20]) { shine.push({ p: pt(x, 14, z), c: [1.2, 0.95, 0.6], k: 2.2 }, { p: pt(x, 80, z), c: [0.65, 0.52, 0.4], k: 1.8 }); }
  for (let k = -16; k <= 16; k += 8) shine.push({ p: new THREE.Vector3(k * 0.62, 6, -k * 0.78).applyMatrix4(spin(mp.x, 0, mp.z, 0)), c: [0.55, 0.32, 0.12], k: 2 });
  const far = seeded(64); for (let i = 0; i < 90; i++) { const a = 2.55 + ((i + far()) / 90) * Math.PI * 1.25, w = far(); shine.push({ p: new THREE.Vector3(Math.sin(a) * 1370, 4 + far() * 14, Math.cos(a) * 1370), c: w < 0.7 ? [0.75, 0.42, 0.17] : w < 0.88 ? [0.6, 0.55, 0.45] : [0.25, 0.4, 0.8], k: 1.6 }); }
  for (const [s, d] of [[440, -1], [462, -1], [484, -1], [506, -1]] as const) { const p = t.at(s, d * (H + WALK + 13)); shine.push({ p: new THREE.Vector3(p.x, 3, p.z), c: [0.5, 0.3, 0.12], k: 1.4 }); }
  // The same colours lie on the wet road: the image of a lamp that high falls a few metres ahead of the car
  for (let x = 60; x <= 720; x += 48) shine.push({ p: pt(x, hi(x), 19), c: [0.5, 0.5, 0.5], show: x / 900, k: 2.6, road: true });
  // Small boats out on the strait, a lit wheelhouse and a red or green lamp each, their light lying on the water
  const sail = seeded(71); for (let i = 0; i < 18; i++) { const x = -110 - ((i * 0.618) % 1) * 620, z = 330 - (i / 18) * 900 + sail() * 40, warm: RGB = i % 3 ? [1, 0.62, 0.26] : [0.7, 0.82, 1];
    bridge.box(3.4, 1.3, 11, x, -1.1, z, { c: [0.03, 0.028, 0.035], glow: 1 }, 'lrtfk'); bridge.box(2.2, 1.1, 3.6, x, 0.1, z, { c: warm, glow: 1.3 }, 'lrfk');
    glow.push({ p: new THREE.Vector3(x, 1.6, z), c: [warm[0] * 2.6, warm[1] * 2.6, warm[2] * 2.6], size: 2.6 }, { p: new THREE.Vector3(x, 0.4, z + 5.4), c: i % 2 ? [3, 0.1, 0.08] : [0.1, 2.4, 0.6], size: 1.2 }); shine.push({ p: new THREE.Vector3(x, 3, z), c: [warm[0] * 0.6, warm[1] * 0.6, warm[2] * 0.6], k: 1.2 }); }
  return { bridge, mosque, shore, ferries, shine, spans };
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
/** The square: stone paving, a lantern monument of four arches round a flame-topped shaft, the tram at its edge, benches and tall lamps. */
const square = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  for (let i = 0; i < 12; i++) for (let j = 0; j < 5; j++) { const x0 = -half + (half * i) / 6, x1 = x0 + half / 6, z0 = (-set * j) / 5, z1 = z0 - set / 5; b.quad([x0, 0.13, z0], [x1, 0.13, z0], [x1, 0.13, z1], [x0, 0.13, z1], { c: mul(hex(0x8d8478), (i + j) % 2 ? 1 : 0.7), cell: CONCRETE, gloss: 0.04, soft: true }); }
  // A front closes each end of the square: shops below, rows of windows above. It stands just inside the lot, ahead of the neighbour's blank side wall
  // and across the gap behind it that showed the backs of other streets
  for (const e of [-1, 1]) { const x = e * (half - 3.7), in1 = x - e * 0.05, wall = (at: number, z0: number, z1: number, y0: number, y1: number, k: Look, uv?: readonly [number, number, number, number]): void => { b.quad([at, y0, e > 0 ? z1 : z0], [at, y0, e > 0 ? z0 : z1], [at, y1, e > 0 ? z0 : z1], [at, y1, e > 0 ? z1 : z0], k, uv); };
    wall(x, -0.5, -set, 0, 17.6, { c: hex(e > 0 ? 0x8a6a58 : 0x8c826c), cell: CONCRETE, glow: 0.13 });
    for (const [y, h] of [[4.3, 0.5], [17.4, 0.45]]) wall(in1, -0.5, -set, y, y + h, { c: STONE, glow: 0.3 });
    for (let z = -1.4; z > -set + 2; z -= 2.7) { wall(in1, z, z - 2, 0.6, 3.5, { c: [1, 0.66, 0.34], cell: PANE[0], glow: 0.55 + r() * 0.5 });
      for (let f = 0; f < 4; f++) { const y = 5.5 + f * 3; wall(in1, z - 0.3, z - 1.7, y - 0.12, y + 2.12, { c: STONE, glow: 0.2 }); wall(x - e * 0.09, z - 0.42, z - 1.58, y, y + 2, r() < 0.4 ? { c: r() < 0.8 ? [1, 0.78, 0.52] : [0.7, 0.8, 1], cell: PANE[0], glow: 0.3 + r() * 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.9 }); } } }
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

export const lots = (lay: Layout, glow: Glow[], spots: Spot[], shade: { x: number; z: number; turn: number; half: number; deep: number; high: number }[]): Bag[] => lay.place.lots.map((l, i) => {
  const b = new Bag(lay), r = seeded(300 + i), s = l.s + l.len / 2, d = l.side * (H + lay.walk), back = l.what === 'square' ? d : d + l.side * l.set;
  b.at(s, back, 0, (-l.side * Math.PI) / 2);
  if (l.what === 'church') church(b, l.set); else if (l.what === 'consulate') consulate(b, l.set, r);
  else { square(b, l.len / 2, l.set, glow, r); for (const x of [-9.4, 9]) spots.push({ s: s + l.side * -x, d: d + l.side * 7, rot: (l.side * Math.PI) / 2, pose: 'sit', seed: r(), y: 0.02 }); }
  // Footprints for the sun: the building, or the monument in the middle of the square
  const [z, half, deep, high] = l.what === 'church' ? [0, 6, 12, 16] : l.what === 'consulate' ? [0, 14, 10, 12] : [-10.7, 2.3, 4.6, 9], o = b.point(0, 0, z), f = b.point(0, 0, z + 1);
  shade.push({ x: o.x, z: o.z, turn: Math.atan2(f.x - o.x, f.z - o.z), half, deep, high });
  return b;
});
