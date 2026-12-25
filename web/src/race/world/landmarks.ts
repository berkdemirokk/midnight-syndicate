/** Bridge with its necklace of lights, floodlit mosque on its pier, ferries. Light is painted into the vertices: one draw each. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import type { Glow } from './dress';
import { Bag, H, WALK, hex, seeded, type Layout, type RGB } from './kit';
import { buoy, yali } from './props';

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

export const landmarks = async (lay: Layout, glow: Glow[]): Promise<{ bridge: Bag; mosque: Bag; shore: Bag; ferries: { b: Bag; at: THREE.Vector3; way: THREE.Vector3 }[] }> => {
  const ld = new GLTFLoader(), [bg, mg, fg] = await Promise.all(['landmark_bridge_v2_lod1', 'landmark_mosque_v2_lod1', 'ferry_lod0'].map(async f => (await ld.loadAsync(`models/${f}.glb`)).scene)), t = lay.t;
  // Bridge: grey steel, red floodlights below the towers and at deck level; the light necklace is what one sees first
  const bridge = new Bag(lay), bm = spin(-700, 0, -790, 0.12) /* lands north of the town: nearer, its deck and a tower stood over the streets */, top = new Map<number, number>(); bg.updateMatrixWorld(true);
  bg.traverse(o => { o.visible = !/Lamp/.test(((o as THREE.Mesh).material as THREE.Material | undefined)?.name ?? ''); });
  bake(bridge, bg, bm, (name, y, n) => { const up = (y > 62 ? Math.exp(-(y - 62) / 30) : Math.exp(-y / 26)) * (0.6 + 0.4 * Math.abs(n.z)) + (y > 146 ? 0.22 : 0), k = /Steel/.test(name) ? (n.y < -0.5 || (y > 58 && y < 72) ? 0.10 : 0.95 * up) : /Cable/.test(name) ? 0.12 : 0.04; return { c: [0.030 + 0.44 * k, 0.036 + 0.10 * k, 0.048 + 0.09 * k], glow: 1 }; });
  bg.traverse(o => { const m = o as THREE.Mesh; if (!m.isMesh || !/Cable/.test((m.material as THREE.Material).name)) return; const P = m.geometry.getAttribute('position'), v = new THREE.Vector3(); for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i).applyMatrix4(m.matrixWorld); const k = Math.round(v.x / 10); top.set(k, Math.max(top.get(k) ?? 0, v.y)); } });
  // Lights along both main cables and the deck; heights between cable vertices are interpolated
  const ks = [...top.keys()].sort((a, b) => a - b), hi = (x: number): number => { let a = ks[0]; for (const k of ks) { if (k * 10 >= x) { const f = k === a ? 0 : (x / 10 - a) / (k - a); return top.get(a)! * (1 - f) + top.get(k)! * f; } a = k; } return top.get(a)!; };
  for (let x = -760; x <= 760; x += 9) for (const z of [-19, 19]) { const y = hi(x); if (y > 66) glow.push({ p: new THREE.Vector3(x, y + 0.6, z).applyMatrix4(bm), c: [3.2, 2.0, 1.15], size: 3.4 }); if (Math.round(x / 9) % 3 === 0) glow.push({ p: new THREE.Vector3(x, 69, z * 0.76).applyMatrix4(bm), c: [2.4, 1.5, 0.7], size: 3.2 }); }
  // Traffic: white lamps one way, red the other
  const v = new THREE.Vector3(1530, 0, 0).applyAxisAngle(new THREE.Vector3(0, 1, 0), 0.12), tr = seeded(31); for (let i = 0; i < 90; i++) { const f = i % 2 === 0; glow.push({ p: new THREE.Vector3(f ? -765 : 765, 65.8, f ? -6 : 6).applyMatrix4(bm), c: f ? [2.6, 2.4, 2] : [2.6, 0.22, 0.12], size: 2, mv: [f ? v.x : -v.x, 0, f ? v.z : -v.z, 0.0125 + tr() * 0.004], fx: [0, tr()] }); }
  for (const x of [-540, 540]) glow.push({ p: new THREE.Vector3(x, 168, 0).applyMatrix4(bm), c: [3, 0.15, 0.1], size: 5, fx: [2.6, 0] });
  const mp = t.at(560, -H - 34), mosque = new Bag(lay), mm = spin(mp.x, -0.2, mp.z, 0.9), stone = hex(0xcabb9e), dome = hex(0x8a929c);
  bake(mosque, mg, mm, (name, y, n) => { const up = Math.exp(-y / 15), under = 0.65 - 0.35 * n.y, k = (0.06 + 0.42 * up + (y > 26 ? 0.17 : 0)) * under; if (/Lamp|Glass/.test(name)) return { c: [1, 0.62, 0.28], glow: /Lamp/.test(name) ? 3 : 0.95 }; const c = /Dome/.test(name) ? dome : /Iron/.test(name) ? hex(0x9a7a3a) : stone; return { c: [c[0] * (k + 0.012), c[1] * (k * 0.66 + 0.016), c[2] * (k * 0.34 + 0.034)], glow: 1 }; });
  mosque.origin(560, -H - 34); const pier = spin(mp.x, 0, mp.z, 0.9), ring: [number, number][] = [[-26, -23], [26, -23], [26, 23], [-26, 23]], c = (q: [number, number], y: number): RGB => { const v = new THREE.Vector3(q[0], y, q[1]).applyMatrix4(pier); return [v.x, v.y, v.z]; }; for (let i = 0; i < 4; i++) { const a = ring[i], b = ring[(i + 1) % 4]; mosque.quad(c(a, -2.6), c(b, -2.6), c(b, 0.1), c(a, 0.1), { c: hex(0x5a544c), glow: 0.12 }); } mosque.quad(c(ring[3], 0.1), c(ring[2], 0.1), c(ring[1], 0.1), c(ring[0], 0.1), { c: hex(0x6a6256), glow: 0.22 });
  for (const a of ring) { const v = c([a[0] * 0.86, a[1] * 0.86], 1.4); glow.push({ p: new THREE.Vector3(...v), c: [1.6, 1, 0.5], size: 2.6 }); }
  // Ferries are double-ended: they go out and come back without turning
  const ferries = [[-120, 40, 0.4, 130], [-260, -240, 2.2, 210]].map(([x, z, r, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(Math.sin(r) * reach, 0, Math.cos(r) * reach); bake(b, fg, spin(x, -1.7, z, r), (name, y, n, p) => { // lit saloon windows, not all alike; hull, rubbing strake, white decks that darken towards their roofs, black-topped funnel
      if (/glass/.test(name)) { const h = Math.abs(Math.sin(Math.floor(p.z / 2.2) * 37.7 + Math.floor(y / 2.6) * 11.3)); return { c: h < 0.22 ? [0.05, 0.07, 0.1] : [1, 0.6, 0.27], glow: h < 0.22 ? 0.3 : 0.4 + h * 0.25 }; }
      const c = y < 0.7 ? hex(0x6a1818) : y < 1.9 ? hex(0x14161a) : y > 8.6 ? hex(0x101114) : y > 7.6 ? hex(0x9a2a1c) : hex(0xd8d4c8), deck = ((y - 1.9) / 2.7) % 1;
      return { c, glow: y < 1.9 ? 0.12 : 0.035 + 0.1 * Math.max(0, deck) * Math.max(0, 1 - Math.abs(n.y)) + 0.12 * Math.max(0, -n.y) + 0.025 * Math.max(0, n.y) }; });
    for (let k = -20; k <= 20; k += 8) glow.push({ p: new THREE.Vector3(0, 9.6, k).applyMatrix4(spin(x, -1.7, z, r)), c: [1.4, 1, 0.6], size: 1.6, mv: [way.x, 0, way.z, -FERRY] }); return { b, at: new THREE.Vector3(), way }; });
  // Opposite bank: a promenade of lamps at the waterline and house lights climbing the hill; their streaks carry the dark water
  const r = seeded(63); for (let i = 0; i < 420; i++) { const low = i < 130, a = low ? (i / 130) * Math.PI * 1.25 + 2.55 : r() * Math.PI * 1.25 + 2.55, d = 1380, w = r(); glow.push({ p: new THREE.Vector3(Math.sin(a) * d, low ? 3 + r() * 3 : 6 + r() ** 1.6 * 85, Math.cos(a) * d), c: w < 0.75 ? [2.2, 1.25, 0.55] : w < 0.92 ? [1.9, 1.7, 1.4] : [0.8, 1.3, 2.2], size: low ? 7 + r() * 4 : 2.5 + r() * 3.5 }); }
  const shore = new Bag(lay); [622, 645, 667, 690, 714, 738].forEach((s, i) => yali(shore, s, -(H + WALK + 8.5 + (i % 3) * 1.1), i, glow)); buoy(bridge, -62, 120, false, glow); buoy(bridge, -88, -60, true, glow); buoy(bridge, -150, -190, false, glow); // far apart: inside shore they would keep the houses in full detail from everywhere
  return { bridge, mosque, shore, ferries };
};
