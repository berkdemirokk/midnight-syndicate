/** Sperber wheel: five pairs of slim straight spokes that run parallel from hub to rim, five nuts. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;

/** One spoke of a pair: a crowned bar held `off` to one side of the radius, flaring a little where it meets the rim. */
const spoke = (r: number, h: number, off: number, N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = i / N, rad = mix(0.06, r - 0.004, t), w = mix(0.0125, 0.0095, t) + 0.008 * Math.pow(t, 7), o = off * mix(0.55, 1, Math.min(1, t * 1.4));
    const face = h * mix(0.6, 0.92, Math.pow(t, 1.3)), deep = mix(0.05, 0.03, t);
    for (let j = 0; j <= X; j++) { const a = (j / X) * 2 - 1, e = Math.pow(Math.abs(a), 4); pos.push(face - 0.007 * e, o + a * w, rad); uv.push(t, j / X); }
    for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; pos.push(face - deep, o + a * w * 0.75, rad); uv.push(t, 0); }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const b = base(R, width, hero), h = width / 2, r = R * 0.815, seg = hero ? 72 : 30, N = hero ? 6 : 3, X = hero ? 3 : 2, parts: THREE.BufferGeometry[] = [];
  for (let k = 0; k < 5; k++) for (const s of [-1, 1]) { const g = spoke(r, h, s * 0.024, N, X); g.rotateX((k / 5) * Math.PI * 2); parts.push(g); }
  // Barrel with a thin bright lip
  const barrel = lathe([[r + 0.006, h * 0.86], [r + 0.009, h * 0.95], [r + 0.002, h * 0.985], [r - 0.006, h * 0.97], [r - 0.01, h * 0.9], [r - 0.017, h * 0.84], [r - 0.02, h * 0.7], [r - 0.032, h * 0.3], [r - 0.034, -h * 0.8], [r, -h * 0.84]], seg);
  const hub = lathe([[0.074, h * 0.2], [0.072, h * 0.6], [0.062, h * 0.68], [0.034, h * 0.7], [0.028, h * 0.64], [0, h * 0.645]], hero ? 32 : 12);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.0085, 0.0085, 0.022, 6); n.rotateZ(Math.PI / 2); const a = ((k + 0.5) / 5) * Math.PI * 2; n.translate(h * 0.68, Math.sin(a) * 0.052, Math.cos(a) * 0.052); nuts.push(n); }
  b.rim.dispose(); // the tyre, disc and caliper are shared with the Funke wheel
  return { ...b, rim: mergeGeometries([barrel, hub, ...parts, ...nuts])! };
}
