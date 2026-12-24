/** Kante wheel: five Y-shaped spokes, each stem forking halfway out. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const b = base(R, width, hero), h = width / 2, r = R * 0.805, N = hero ? 8 : 4, parts: THREE.BufferGeometry[] = [];
  const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), seg); g.rotateZ(-Math.PI / 2); return g; };
  // One bar from t0 to t1 along the spoke, its centre line `off` metres to the side
  const bar = (t0: number, t1: number, off: (u: number) => number, half: number, turn: number): void => {
    const pos: number[] = [], uv: number[] = [], idx: number[] = [];
    for (let i = 0; i <= N; i++) {
      const u = i / N, t = t0 + (t1 - t0) * u, rad = 0.05 + (r - 0.054) * t, o = off(u), face = h * (0.54 + 0.32 * t * t), deep = 0.046 - 0.014 * t;
      for (const [x, a] of [[face - 0.007, -half], [face, -half * 0.55], [face, half * 0.55], [face - 0.007, half], [face - deep, half * 0.6], [face - deep, -half * 0.6]]) { pos.push(x, o + a, rad); uv.push(t, 0); }
    }
    for (let i = 0; i < N; i++) for (let j = 0; j < 6; j++) { const a = i * 6 + j, c = i * 6 + ((j + 1) % 6); idx.push(a, c, a + 6, c, c + 6, a + 6); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); g.rotateX(turn); parts.push(g);
  };
  for (let k = 0; k < 5; k++) { const turn = (k / 5) * Math.PI * 2 - Math.PI / 2; bar(0, 0.52, () => 0, 0.028, turn); for (const s of [1, -1]) bar(0.47, 1, u => s * (0.012 + 0.062 * u * u * (3 - 2 * u)), 0.015, turn); }
  const seg = hero ? 64 : 28;
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.007, h * 0.95], [r - 0.011, h * 0.88], [r - 0.015, h * 0.74], [r - 0.03, h * 0.3], [r - 0.032, -h * 0.8], [r, -h * 0.84]], seg);
  const hub = lathe([[0.072, h * 0.2], [0.068, h * 0.54], [0.05, h * 0.6], [0.03, h * 0.56], [0, h * 0.56]], hero ? 10 : 10);
  b.rim.dispose(); // only the tyre, disc and caliper are shared
  return { ...b, rim: mergeGeometries([barrel, hub, ...parts])! };
}
