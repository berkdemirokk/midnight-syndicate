/** Halcyon wheel: fourteen slim blades swept like a turbine, under a small domed cap. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const b = base(R, width, hero), h = width / 2, r = R * 0.805, N = hero ? 10 : 5, parts: THREE.BufferGeometry[] = [];
  const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), seg); g.rotateZ(-Math.PI / 2); return g; };
  for (let k = 0; k < 14; k++) {
    const pos: number[] = [], uv: number[] = [], idx: number[] = [];
    for (let i = 0; i <= N; i++) {
      const t = i / N, rad = 0.05 + (r - 0.054) * t, sweep = 0.075 * t * t, half = 0.009 + 0.006 * t, face = h * (0.52 + 0.34 * t * t), deep = 0.04 - 0.014 * t;
      for (const [x, a] of [[face - 0.006, -half], [face, 0], [face - 0.006, half], [face - deep, half * 0.6], [face - deep, -half * 0.6]]) { pos.push(x, sweep + a, rad); uv.push(t, 0); }
    }
    for (let i = 0; i < N; i++) for (let j = 0; j < 5; j++) { const a = i * 5 + j, c = i * 5 + ((j + 1) % 5); idx.push(a, c, a + 5, c, c + 5, a + 5); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); g.rotateX((k / 14) * Math.PI * 2); parts.push(g);
  }
  const seg = hero ? 64 : 28;
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.007, h * 0.95], [r - 0.011, h * 0.88], [r - 0.015, h * 0.74], [r - 0.03, h * 0.3], [r - 0.032, -h * 0.8], [r, -h * 0.84]], seg);
  const hub = lathe([[0.068, h * 0.2], [0.064, h * 0.52], [0.045, h * 0.6], [0.02, h * 0.63], [0, h * 0.635]], hero ? 32 : 12);
  b.rim.dispose(); // only the tyre, disc and caliper are shared
  return { ...b, rim: mergeGeometries([barrel, hub, ...parts])! };
}
