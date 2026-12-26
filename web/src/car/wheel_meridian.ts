/** Meridian wheel: ten spokes, five broad ones that taper to the rim between five slim ones, all bowed outwards. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;

/** One spoke: a crowned bar whose half width follows `half(t)` from hub (t = 0) to rim (t = 1); its face bows out towards the rim. */
const spoke = (r: number, h: number, half: (t: number) => number, N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = i / N, rad = mix(0.052, r - 0.004, t), w = half(t), face = h * mix(0.5, 0.9, Math.pow(t, 1.5)) + 0.01 * Math.sin(Math.PI * t), deep = mix(0.055, 0.032, t);
    for (let j = 0; j <= X; j++) { const a = (j / X) * 2 - 1, e = Math.pow(Math.abs(a), 4); pos.push(face - 0.009 * e, a * w, rad); uv.push(t, j / X); }
    for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; pos.push(face - deep, a * w * 0.72, rad); uv.push(t, 0); }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const b = base(R, width, hero), h = width / 2, r = R * 0.81, seg = hero ? 72 : 30, N = hero ? 7 : 4, X = hero ? 3 : 2, parts: THREE.BufferGeometry[] = [];
  const broad = (t: number): number => mix(0.05, 0.03, Math.min(1, t * 1.2)) + 0.02 * Math.pow(t, 6);
  const slim = (t: number): number => mix(0.021, 0.013, t) + 0.009 * Math.pow(t, 8);
  for (let k = 0; k < 10; k++) { const g = spoke(r, h, k % 2 ? slim : broad, N, X); g.rotateX((k / 10) * Math.PI * 2); parts.push(g); }
  // Barrel with a bright stepped lip
  const barrel = lathe([[r + 0.006, h * 0.86], [r + 0.009, h * 0.95], [r + 0.002, h * 0.985], [r - 0.006, h * 0.97], [r - 0.009, h * 0.9], [r - 0.016, h * 0.86], [r - 0.019, h * 0.72], [r - 0.032, h * 0.3], [r - 0.034, -h * 0.8], [r, -h * 0.84]], seg);
  const hub = lathe([[0.07, h * 0.16], [0.068, h * 0.5], [0.058, h * 0.6], [0.036, h * 0.64], [0.03, h * 0.58], [0, h * 0.585]], hero ? 32 : 12);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.0085, 0.0085, 0.022, 6); n.rotateZ(Math.PI / 2); const a = ((k + 0.5) / 5) * Math.PI * 2; n.translate(h * 0.6, Math.sin(a) * 0.05, Math.cos(a) * 0.05); nuts.push(n); }
  b.rim.dispose(); // the tyre, disc and caliper are shared with the Funke wheel
  return { ...b, rim: mergeGeometries([barrel, hub, ...parts, ...nuts])! };
}
