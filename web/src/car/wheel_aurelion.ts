/** Aurelion wheel: ten thin spokes in five pairs that run from the hub into a stepped rim, centre cap, five bolts. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries, toCreasedNormals } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g; };

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.835, seg = hero ? 72 : 32;
  // The tyre carries a black dish behind the brake, so the road is never seen through the spokes
  const tyre = mergeGeometries([lathe([[r - 0.03, -h * 0.72], [0, -h * 0.72]], seg), lathe([[r, -h * 0.82], [r + 0.015, -h * 0.98], [R - 0.03, -h], [R - 0.008, -h * 0.9], [R, -h * 0.72], [R, -h * 0.4], [R - 0.007, -h * 0.38], [R - 0.007, -h * 0.32], [R, -h * 0.3], [R, -0.012], [R - 0.007, -0.008], [R - 0.007, 0.008], [R, 0.012],
    [R, h * 0.3], [R - 0.007, h * 0.32], [R - 0.007, h * 0.38], [R, h * 0.4], [R, h * 0.72], [R - 0.008, h * 0.9], [R - 0.024, h * 0.985], [R - 0.036, h], [r + 0.012, h * 0.985], [r, h * 0.86]], seg)])!;
  // Bright outer lip, a dark step, then the barrel
  const barrel = lathe([[r + 0.003, h * 0.88], [r + 0.004, h * 0.965], [r - 0.002, h * 0.99], [r - 0.011, h * 0.98], [r - 0.014, h * 0.93], [r - 0.017, h * 0.84], [r - 0.027, h * 0.8], [r - 0.031, h * 0.7], [r - 0.034, h * 0.2], [r - 0.034, -h * 0.8], [r, -h * 0.84]], seg);
  const parts: THREE.BufferGeometry[] = [barrel], N = hero ? 10 : 5;
  for (let k = 0; k < 10; k++) {
    const mid = (Math.floor(k / 2) + 0.5) * (Math.PI * 2 / 5), side = k & 1 ? 1 : -1, pos: number[] = [], idx: number[] = [], uv: number[] = [];
    // Each pair leaves the hub close together and reaches the rim 32 degrees apart
    const a0 = mid + side * 0.2, a1 = mid + side * 0.28, p0 = [Math.cos(a0) * 0.04, Math.sin(a0) * 0.04], p1 = [Math.cos(a1) * (r - 0.012), Math.sin(a1) * (r - 0.012)];
    const dx = p1[0] - p0[0], dy = p1[1] - p0[1], l = Math.hypot(dx, dy), nx = -dy / l, ny = dx / l, C = [-1, -0.62, 0.62, 1, 0.55, -0.55];
    for (let i = 0; i <= N; i++) {
      const t = i / N, half = 0.0145 - 0.004 * Math.sin(Math.PI * Math.min(1, t * 1.1)) + 0.011 * Math.pow(1 - t, 4) + 0.007 * Math.pow(t, 7), face = h * (0.5 + 0.4 * Math.pow(t, 1.7)), deep = 0.034 - 0.012 * t;
      C.forEach((c, j) => { pos.push(j < 4 ? face - (Math.abs(c) === 1 ? 0.006 : 0) : face - deep, p0[0] + dx * t + nx * c * half, p0[1] + dy * t + ny * c * half); uv.push(t, j / 5); });
    }
    for (let i = 0; i < N; i++) for (let j = 0; j < 6; j++) { const a = i * 6 + j, b = i * 6 + ((j + 1) % 6); idx.push(a, a + 6, b, b, a + 6, b + 6); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
    const f = toCreasedNormals(g, 0.6); f.setIndex([...Array(f.getAttribute('position').count).keys()]); parts.push(f);
  }
  parts.push(lathe([[0.07, h * 0.1], [0.07, h * 0.42], [0.064, h * 0.5], [0.045, h * 0.52], [0.034, h * 0.5], [0.032, h * 0.57], [0.027, h * 0.61], [0, h * 0.62]], hero ? 40 : 14));
  if (hero) for (let k = 0; k < 5; k++) { const a = k * (Math.PI * 2 / 5), n = new THREE.CylinderGeometry(0.0085, 0.0085, 0.02, 6); n.rotateZ(Math.PI / 2); n.translate(h * 0.52, Math.cos(a) * 0.052, Math.sin(a) * 0.052); parts.push(n); }
  // Drilled friction ring with its own hat; each face spans the whole disc texture
  const dr = r * 0.7, ds = hero ? 48 : 20;
  parts.push(lathe([[dr * 0.56, h * 0.13], [dr * 0.54, h * 0.24], [0.06, h * 0.26]], ds));
  const disc = mergeGeometries([lathe([[dr * 0.52, h * 0.12], [dr, h * 0.12]], ds), lathe([[dr, h * 0.12], [dr, h * 0.02]], ds), lathe([[dr, h * 0.02], [dr * 0.52, h * 0.02]], ds)])!;
  // Caliper wraps the ring's edge: a long arc body with three piston covers
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.03, -0.5, 0.5, false); sh.absarc(0, 0, dr - 0.052, 0.46, -0.46, true);
  const cal: THREE.BufferGeometry[] = [new THREE.ExtrudeGeometry(sh, { depth: 0.058, bevelEnabled: true, bevelSize: 0.008, bevelThickness: 0.008, bevelSegments: hero ? 3 : 1, curveSegments: hero ? 14 : 5 })];
  if (hero) for (const a of [-0.3, 0, 0.3]) { const c = new THREE.CylinderGeometry(0.0165, 0.0185, 0.008, 20); c.rotateX(Math.PI / 2); c.translate(Math.cos(a) * (dr - 0.012), Math.sin(a) * (dr - 0.012), 0.069); cal.push(c.toNonIndexed()); }
  const caliper = toCreasedNormals(mergeGeometries(cal)!, 0.6); caliper.rotateY(Math.PI / 2); caliper.translate(-h * 0.05, 0, 0); caliper.setIndex([...Array(caliper.getAttribute('position').count).keys()]);
  return { tyre, rim: mergeGeometries(parts)!, disc, caliper };
}
