/** Falke wheel: seven slim spokes that fork half way out, one centre-lock nut. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
const ease = (t: number): number => t * t * (3 - 2 * t);

/** One arm of the fork: a crowned bar swept outwards. `side` picks the arm; both share the stem near the hub. */
const arm = (r: number, h: number, side: number, N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = i / N, rad = mix(0.045, r - 0.004, t), fork = ease(Math.max(0, (t - 0.12) / 0.88));
    const off = side * mix(0.0075, 0.2 * r, fork), half = mix(0.0135, 0.0085, Math.min(1, t * 1.6)) + 0.009 * Math.pow(t, 9);
    const face = h * mix(0.52, 0.9, Math.pow(t, 1.7)), deep = mix(0.05, 0.034, t); // the face dishes in towards the hub
    for (let j = 0; j <= X; j++) { const a = (j / X) * 2 - 1, e = Math.pow(Math.abs(a), 5); pos.push(face - 0.007 * e, off + a * half, rad); uv.push(t, j / X); }
    for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; pos.push(face - deep, off + a * half * 0.75, rad); uv.push(t, 0); }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.805, seg = hero ? 72 : 32;
  const tyre = lathe([[r, -h * 0.82], [r + 0.012, -h * 0.98], [R - 0.03, -h], [R - 0.01, -h * 0.92], [R, -h * 0.74], ...(hero ? [[R, -h * 0.3], [R - 0.007, -h * 0.27], [R - 0.007, -h * 0.21], [R, -h * 0.18], [R, h * 0.18], [R - 0.007, h * 0.21], [R - 0.007, h * 0.27], [R, h * 0.3]] as [number, number][] : []),
    [R, h * 0.74], [R - 0.003, h * 0.84], [R - 0.01, h * 0.92], [R - 0.03, h], [r + 0.03, h * 1.0], [r + 0.012, h * 0.98], [r + 0.002, h * 0.9]], seg);
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.007, h * 0.95], [r - 0.011, h * 0.88], [r - 0.015, h * 0.74], [r - 0.03, h * 0.3], [r - 0.032, -h * 0.8], [r, -h * 0.84]], seg);
  const N = hero ? 10 : 5, X = hero ? 4 : 2, arms: THREE.BufferGeometry[] = [];
  for (let k = 0; k < 7; k++) for (const s of [-1, 1]) { const g = arm(r, h, s, N, X); g.rotateX((k / 7) * Math.PI * 2 - Math.PI / 2); arms.push(g); }
  const hub = lathe([[0.066, h * 0.1], [0.064, h * 0.44], [0.058, h * 0.53], [0.046, h * 0.55]], hero ? 36 : 14);
  const nut = lathe([[0.045, h * 0.48], [0.045, h * 0.6], [0.041, h * 0.66], [0.034, h * 0.67], [0.031, h * 0.6], [0.0, h * 0.6]], hero ? 24 : 12);
  const lugs: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 6; k++) { const n = new THREE.BoxGeometry(h * 0.16, 0.012, 0.012); const a = (k / 6) * Math.PI * 2; n.rotateX(-a); n.translate(h * 0.58, Math.sin(a) * 0.045, Math.cos(a) * 0.045); lugs.push(n); }
  const rim = mergeGeometries([barrel, ...arms, hub, nut, ...lugs])!;
  const dr = r * 0.8;
  const disc = lathe([[0.09, h * 0.02], [0.09, h * 0.12], [dr, h * 0.12], [dr, h * 0.0]], hero ? 56 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.016, -0.55, 0.55, false); sh.absarc(0, 0, dr - 0.07, 0.49, -0.49, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: true, bevelSize: 0.007, bevelThickness: 0.007, bevelSegments: hero ? 3 : 1, curveSegments: hero ? 12 : 6 });
  caliper.rotateY(Math.PI / 2); caliper.translate(-0.005, 0, 0);
  return { tyre, rim, disc, caliper };
}
