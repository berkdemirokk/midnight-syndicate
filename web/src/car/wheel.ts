import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

export interface WheelParts { tyre: THREE.BufferGeometry; rim: THREE.BufferGeometry; disc: THREE.BufferGeometry; caliper: THREE.BufferGeometry; }

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg);
  g.rotateZ(-Math.PI / 2); return g; // lathe axis Y becomes the axle, +X is the outer face
};

/** Five concave spokes that widen into the rim, as on the design sheet. Axle along X, outer face at +X. */
export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.79, seg = hero ? 72 : 32;
  const tyre = lathe([[r, -h * 0.82], [r + 0.02, -h * 0.98], [R - 0.03, -h], [R - 0.008, -h * 0.9], [R, -h * 0.72], [R, -h * 0.4], [R - 0.007, -h * 0.38], [R - 0.007, -h * 0.32], [R, -h * 0.3], [R, -0.012], [R - 0.007, -0.008], [R - 0.007, 0.008], [R, 0.012],
    [R, h * 0.3], [R - 0.007, h * 0.32], [R - 0.007, h * 0.38], [R, h * 0.4], [R, h * 0.72], [R - 0.008, h * 0.9], [R - 0.03, h], [r + 0.02, h * 0.98], [r, h * 0.82]], seg);
  const barrel = lathe([[r + 0.004, h * 0.84], [r + 0.006, h * 0.93], [r - 0.004, h * 0.96], [r - 0.012, h * 0.9], [r - 0.018, h * 0.74], [r - 0.035, h * 0.3], [r - 0.035, -h * 0.8], [r, -h * 0.84]], seg);
  const spokes: THREE.BufferGeometry[] = [];
  const N = hero ? 14 : 6, X = hero ? 8 : 4;
  for (let k = 0; k < 5; k++) {
    const pos: number[] = [], idx: number[] = [], uv: number[] = [];
    for (let i = 0; i <= N; i++) {
      const t = i / N, rad = 0.035 + (r - 0.047) * t;
      const half = 0.043 - 0.012 * Math.sin(Math.PI * Math.min(1, t * 1.05)) + 0.034 * Math.pow(t, 8);
      const face = h * (0.46 + 0.42 * Math.pow(t, 2.2));
      for (let j = 0; j <= X; j++) {
        const a = (j / X) * 2 - 1, e = Math.pow(Math.abs(a), 6), y = a * half;
        pos.push(face - 0.022 * e - 0.004 * (1 - a * a), y, rad); uv.push(t, j / X);
      }
      for (let j = 0; j <= X; j++) { const a = 1 - (j / X) * 2; pos.push(face - 0.05, a * half * 0.7, rad); uv.push(t, 0); }
    }
    const W = 2 * (X + 1);
    for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
    g.computeVertexNormals(); g.rotateX((k / 5) * Math.PI * 2); spokes.push(g);
  }
  const hub = lathe([[0.066, h * 0.2], [0.066, h * 0.42], [0.058, h * 0.5], [0.034, h * 0.52], [0.032, h * 0.6], [0.026, h * 0.64], [0, h * 0.65]], hero ? 32 : 14);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.0085, 0.0085, 0.02, 6); n.rotateZ(Math.PI / 2); const a = ((k + 0.5) / 5) * Math.PI * 2; n.translate(h * 0.52, Math.sin(a) * 0.047, Math.cos(a) * 0.047); nuts.push(n); }
  const rim = mergeGeometries([barrel, ...spokes, hub, ...nuts])!;
  const dr = r * 0.8;
  const disc = lathe([[0.07, h * 0.12], [dr, h * 0.12], [dr, h * 0.02], [0.07, h * 0.02]], hero ? 48 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.012, -0.42, 0.42, false); sh.absarc(0, 0, dr - 0.075, 0.36, -0.36, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: true, bevelSize: 0.006, bevelThickness: 0.006, bevelSegments: 2, curveSegments: 10 });
  caliper.rotateY(Math.PI / 2); caliper.translate(h * 0.0, 0, 0); // arc now opens around -Z..; oriented per axle by the car
  return { tyre, rim, disc, caliper };
}
