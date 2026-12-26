/** Centre-lock forged wheel: five chevron spokes. Each is two flat blades that leave the hub apart, meet in a point at mid-radius and part again towards the rim. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

type Q = [r: number, a: number, x: number]; // radius, angle, height above the axle's middle
const lathe = (pts: [r: number, x: number][], seg: number, flat = false): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2);
  if (!flat) return g;
  const n = g.toNonIndexed(); n.computeVertexNormals(); n.setIndex([...Array(n.getAttribute('position').count).keys()]); return n;
};
const facets = (quads: Q[][]): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], P = ([r, a, x]: Q): number[] => [x, r * Math.sin(a), r * Math.cos(a)];
  for (const q of quads) for (const i of [0, 1, 2, 0, 2, 3]) { pos.push(...P(q[i])); uv.push(q[i][0], q[i][1]); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(pos.slice(0, pos.length / 3).map((_, i) => i)); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.8, seg = hero ? 72 : 24;
  const groove = (x: number): [number, number][] => [[R, x - 0.007], [R - 0.007, x - 0.005], [R - 0.007, x + 0.005], [R, x + 0.007]];
  const tyre = lathe([[r, -h * 0.82], [r + 0.02, -h * 0.98], [R - 0.03, -h], [R - 0.007, -h * 0.92], [R, -h * 0.78], ...[-0.45, -0.15, 0.15, 0.45].flatMap(k => groove(h * k)), [R, h * 0.78], [R - 0.007, h * 0.92], [R - 0.03, h], [R - 0.034, h * 1.003], [r + 0.016, h * 0.985], [r + 0.012, h * 0.95], [r, h * 0.82]], seg);
  const barrel = lathe([[r + 0.003, h * 0.84], [r + 0.007, h * 0.95], [r - 0.002, h * 0.975], [r - 0.014, h * 0.95], [r - 0.016, h * 0.8], [r - 0.034, h * 0.55], [r - 0.034, -h * 0.8], [r, -h * 0.84]], seg);
  const parts: THREE.BufferGeometry[] = [barrel];
  const x0 = h * 0.5, x1 = h * 0.62, x2 = h * 0.93; // concave: the hub sits low, the rim end high
  for (let k = 0; k < 5; k++) for (const m of [1, -1]) {
    const c = (k / 5) * Math.PI * 2, blade = (r0: number, a0: number, h0: number, r1: number, a1: number, h1: number, w0: number, w1: number): void => {
      const p = (rad: number, a: number, x: number, w: number): Q => [rad, c + m * (a + w / rad), x], q: Q[][] = [];
      // Section: raised spine, two sloping flats, two side walls
      const S = (rad: number, a: number, x: number, w: number): Q[] => [p(rad, a, x - 0.055, -w * 0.8), p(rad, a, x - 0.012, -w), p(rad, a, x, 0), p(rad, a, x - 0.012, w), p(rad, a, x - 0.055, w * 0.8)];
      const A = S(r0, a0, h0, w0), B = S(r1, a1, h1, w1); for (let i = 0; i < 4; i++) q.push(m > 0 ? [A[i], A[i + 1], B[i + 1], B[i]] : [A[i], B[i], B[i + 1], A[i + 1]]);
      parts.push(facets(q));
    };
    blade(0.05, 0.4, x0, r * 0.5, 0.1, x1, 0.019, 0.025);
    blade(r * 0.5, 0.1, x1, r - 0.012, 0.235, x2, 0.025, 0.019);
  }
  parts.push(lathe([[0.075, h * 0.1], [0.075, x0 - 0.02], [0.066, x0 + 0.002], [0.04, x0 + 0.004], [0.036, x0 + 0.026], [0.027, x0 + 0.032], [0.022, x0 + 0.02], [0, x0 + 0.02]], 6, true)); // hexagonal hub and centre nut
  parts.push(lathe([[r - 0.03, h * 0.3], [0.07, h * 0.22], [0.07, h * 0.18]].slice(1) as [number, number][], hero ? 24 : 10));
  const dr = r * 0.82, disc = lathe([[0.07, h * 0.02], [0.07, h * 0.12], [dr, h * 0.12], [dr, h * 0.0]], hero ? 48 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.012, -0.46, 0.46, false); sh.absarc(0, 0, dr - 0.08, 0.38, -0.38, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.055, bevelEnabled: true, bevelSize: 0.005, bevelThickness: 0.005, bevelSegments: 1, curveSegments: hero ? 10 : 4 }); caliper.rotateY(Math.PI / 2);
  return { tyre, rim: mergeGeometries(parts.map(g => { for (const k of Object.keys(g.attributes)) if (!['position', 'normal', 'uv'].includes(k)) g.deleteAttribute(k); return g; }))!, disc, caliper };
}
