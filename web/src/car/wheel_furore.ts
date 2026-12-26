/** Furore wheel: nine sickle blades that sweep round as they run out, one dished hub. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;

/** A blade in the wheel plane: `bend` is how far round it has swung at the rim, radians. */
const sickle = (r: number, h: number, a0: number, N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = i / N, rad = mix(0.052, r - 0.004, t), ang = a0 + 0.42 * t * t, half = mix(0.016, 0.0125, Math.min(1, t * 2)) + 0.012 * Math.pow(t, 6);
    const face = h * mix(0.48, 0.9, Math.pow(t, 1.5)), deep = mix(0.05, 0.032, t);
    for (let j = 0; j <= X * 2 + 1; j++) {
      const back = j > X, u = back ? 1 - (j - X - 1) / X : j / X, a = (u * 2 - 1) * half * (back ? 0.7 : 1), x = back ? face - deep : face - 0.01 * Math.pow(Math.abs(u * 2 - 1), 5) - 0.006 * (1 - u);
      pos.push(x, rad * Math.sin(ang) + a * Math.cos(ang), rad * Math.cos(ang) - a * Math.sin(ang)); uv.push(t, back ? 0 : u);
    }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, a + W, b, b, a + W, b + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.81, seg = hero ? 72 : 32;
  const tyre = lathe([[r, -h * 0.82], [r + 0.012, -h * 0.98], [R - 0.03, -h], [R - 0.01, -h * 0.92], [R, -h * 0.74], ...(hero ? [[R, -h * 0.4], [R - 0.007, -h * 0.37], [R - 0.007, -h * 0.31], [R, -h * 0.28], [R, -h * 0.04], [R - 0.007, -h * 0.02], [R - 0.007, h * 0.02], [R, h * 0.04], [R, h * 0.28], [R - 0.007, h * 0.31], [R - 0.007, h * 0.37], [R, h * 0.4]] as [number, number][] : []),
    [R, h * 0.74], [R - 0.003, h * 0.84], [R - 0.01, h * 0.92], [R - 0.03, h], [r + 0.028, h * 1.0], [r + 0.012, h * 0.98], [r + 0.002, h * 0.9]], seg);
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.007, h * 0.95], [r - 0.011, h * 0.88], [r - 0.015, h * 0.74], [r - 0.028, h * 0.3], [r - 0.03, -h * 0.8], [r, -h * 0.84]], seg);
  const N = hero ? 12 : 6, X = hero ? 4 : 2, blades = Array.from({ length: 9 }, (_, k) => sickle(r, h, (k / 9) * Math.PI * 2, N, X));
  const hub = lathe([[0.076, h * 0.08], [0.074, h * 0.4], [0.064, h * 0.52], [0.044, h * 0.55], [0.036, h * 0.45], [0.022, h * 0.46], [0.0, h * 0.54]], hero ? 36 : 14);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.0075, 0.0075, 0.02, 8); n.rotateZ(Math.PI / 2); const a = (k / 5) * Math.PI * 2; n.translate(h * 0.52, Math.sin(a) * 0.055, Math.cos(a) * 0.055); nuts.push(n); }
  const rim = mergeGeometries([barrel, ...blades, hub, ...nuts])!;
  const dr = r * 0.82;
  const disc = lathe([[0.09, h * 0.02], [0.09, h * 0.12], [dr, h * 0.12], [dr, h * 0.0]], hero ? 56 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.014, -0.55, 0.55, false); sh.absarc(0, 0, dr - 0.072, 0.49, -0.49, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: true, bevelSize: 0.007, bevelThickness: 0.007, bevelSegments: hero ? 3 : 1, curveSegments: hero ? 12 : 6 });
  caliper.rotateY(Math.PI / 2); caliper.translate(-0.005, 0, 0);
  return { tyre, rim, disc, caliper };
}
