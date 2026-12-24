/** Funke wheel: six broad spokes, each split by a slot that opens towards the rim. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
const ease = (t: number): number => t * t * (3 - 2 * t);

/** One blade: `inner` and `outer` are its two edges across the spoke, so two of them leave a slot between. */
const blade = (r: number, h: number, t0: number, edge: (t: number) => [number, number], N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = mix(t0, 1, i / N), rad = mix(0.05, r - 0.004, t), [a0, a1] = edge(t), face = h * mix(0.5, 0.9, Math.pow(t, 1.6)), deep = mix(0.06, 0.036, t);
    for (let j = 0; j <= X; j++) { const u = j / X, a = u * 2 - 1, e = Math.pow(Math.abs(a), 6); pos.push(face - 0.008 * e, mix(a0, a1, u), rad); uv.push(t, u); }
    for (let j = 0; j <= X; j++) { const u = 1 - j / X; pos.push(face - deep, mix(a0, a1, mix(0.12, 0.88, u)), rad); uv.push(t, 0); }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.805, seg = hero ? 72 : 32;
  const tyre = lathe([[r, -h * 0.82], [r + 0.012, -h * 0.98], [R - 0.03, -h], [R - 0.01, -h * 0.92], [R, -h * 0.74], ...(hero ? [[R, -h * 0.34], [R - 0.007, -h * 0.31], [R - 0.007, -h * 0.25], [R, -h * 0.22], [R, h * 0.22], [R - 0.007, h * 0.25], [R - 0.007, h * 0.31], [R, h * 0.34]] as [number, number][] : []),
    [R, h * 0.74], [R - 0.003, h * 0.84], [R - 0.01, h * 0.92], [R - 0.03, h], [r + 0.03, h * 1.0], [r + 0.012, h * 0.98], [r + 0.002, h * 0.9]], seg);
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.007, h * 0.95], [r - 0.011, h * 0.88], [r - 0.015, h * 0.74], [r - 0.03, h * 0.3], [r - 0.032, -h * 0.8], [r, -h * 0.84]], seg);
  const N = hero ? 8 : 4, X = hero ? 3 : 2, parts: THREE.BufferGeometry[] = [];
  const outer = (t: number): number => mix(0.028, 0.02, Math.min(1, t * 2)) + 0.03 * ease(Math.max(0, (t - 0.35) / 0.65)) + 0.012 * Math.pow(t, 10);
  const slot = (t: number): number => 0.017 * ease(Math.max(0, (t - 0.42) / 0.58));
  for (let k = 0; k < 6; k++) for (const g of [blade(r, h, 0, t => [-outer(t), t > 0.42 ? -slot(t) : 0], N, X), blade(r, h, 0, t => [t > 0.42 ? slot(t) : 0, outer(t)], N, X)]) { g.rotateX((k / 6) * Math.PI * 2 - Math.PI / 2); parts.push(g); }
  const hub = lathe([[0.07, h * 0.1], [0.068, h * 0.46], [0.06, h * 0.55], [0.038, h * 0.58], [0.034, h * 0.5], [0.0, h * 0.5]], hero ? 36 : 14);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.008, 0.008, 0.02, 8); n.rotateZ(Math.PI / 2); const a = (k / 5) * Math.PI * 2; n.translate(h * 0.57, Math.sin(a) * 0.049, Math.cos(a) * 0.049); nuts.push(n); }
  const rim = mergeGeometries([barrel, ...parts, hub, ...nuts])!;
  const dr = r * 0.8;
  const disc = lathe([[0.09, h * 0.02], [0.09, h * 0.12], [dr, h * 0.12], [dr, h * 0.0]], hero ? 56 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.016, -0.55, 0.55, false); sh.absarc(0, 0, dr - 0.07, 0.49, -0.49, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: true, bevelSize: 0.007, bevelThickness: 0.007, bevelSegments: hero ? 3 : 1, curveSegments: hero ? 12 : 6 });
  caliper.rotateY(Math.PI / 2); caliper.translate(-0.005, 0, 0);
  return { tyre, rim, disc, caliper };
}
