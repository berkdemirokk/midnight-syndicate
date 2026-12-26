/** Lumessa wheel: five turbine blades that leave the hub narrow, sweep round and widen into the rim. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { WheelParts } from './wheel';

const lathe = (pts: [r: number, x: number][], seg: number): THREE.BufferGeometry => {
  const g = new THREE.LatheGeometry(pts.map(([r, x]) => new THREE.Vector2(r, x)), seg); g.rotateZ(-Math.PI / 2); return g;
};
const mix = (a: number, b: number, t: number): number => a + (b - a) * t;
const ease = (t: number): number => t * t * (3 - 2 * t);

/** One blade: a closed section (crowned face, rolled edges, flat back) swept from hub to rim along a curved spine. */
const blade = (r: number, h: number, N: number, X: number): THREE.BufferGeometry => {
  const pos: number[] = [], uv: number[] = [], idx: number[] = [], W = 2 * (X + 1);
  for (let i = 0; i <= N; i++) {
    const t = i / N, rad = mix(0.03, r - 0.006, t);
    // Leading edge runs almost straight out, trailing edge flares round into the rim: the blade opens like a scythe.
    const lead = mix(-0.024, -0.03, t) / rad - 0.1 * Math.sin(Math.PI * t) * t, trail = 0.024 / rad + 0.05 * Math.sin(Math.PI * t) * (1 - t) + 0.52 * Math.pow(t, 2.6);
    const L = Math.max(lead, -0.62), T = Math.min(trail, 0.62);
    const face = h * mix(0.5, 0.86, Math.pow(t, 1.8)), twist = 0.034 * ease(Math.min(1, t * 1.6)); // the trailing side lies deeper, so each blade catches light on one flank
    const thick = mix(0.045, 0.03, t);
    for (let j = 0; j <= X; j++) {
      const a = j / X, e = Math.pow(Math.abs(a * 2 - 1), 8), an = mix(L, T, a), x = face - twist * Math.pow(a, 1.35) + 0.005 * Math.sin(Math.PI * a) - 0.007 * e;
      pos.push(x, Math.sin(an) * rad, Math.cos(an) * rad); uv.push(t, a);
    }
    for (let j = 0; j <= X; j++) { const a = 1 - j / X, an = mix(mix(L, T, 0.12), mix(L, T, 0.88), a); pos.push(face - twist * Math.pow(a, 1.35) - thick, Math.sin(an) * rad, Math.cos(an) * rad); uv.push(t, a); }
  }
  for (let i = 0; i < N; i++) for (let j = 0; j < W; j++) { const a = i * W + j, b = i * W + ((j + 1) % W); idx.push(a, b, a + W, b, b + W, a + W); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};

export function wheelParts(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.815, seg = hero ? 72 : 32;
  const tyre = lathe([[r, -h * 0.82], [r + 0.012, -h * 0.98], [R - 0.03, -h], [R - 0.01, -h * 0.92], [R, -h * 0.74], ...(hero ? [[R, -h * 0.26], [R - 0.007, -h * 0.23], [R - 0.007, -h * 0.17], [R, -h * 0.14], [R, h * 0.14], [R - 0.007, h * 0.17], [R - 0.007, h * 0.23], [R, h * 0.26]] as [number, number][] : []),
    [R, h * 0.74], [R - 0.003, h * 0.84], [R - 0.01, h * 0.92], [R - 0.03, h], [r + 0.03, h * 1.0], [r + 0.012, h * 0.98], [r + 0.002, h * 0.9]], seg);
  const barrel = lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.94], [r + 0.001, h * 0.975], [r - 0.008, h * 0.95], [r - 0.013, h * 0.88], [r - 0.017, h * 0.74], [r - 0.032, h * 0.3], [r - 0.034, -h * 0.8], [r, -h * 0.84]], seg);
  const N = hero ? 18 : 8, X = hero ? 10 : 4, blades: THREE.BufferGeometry[] = [];
  for (let k = 0; k < 5; k++) { const g = blade(r, h, N, X); g.rotateX(-(k / 5) * Math.PI * 2 - Math.PI / 2); blades.push(g); }
  const hub = lathe([[0.062, h * 0.15], [0.06, h * 0.42], [0.052, h * 0.52], [0.036, h * 0.555], [0.034, h * 0.64], [0.03, h * 0.67], [0.024, h * 0.66], [0, h * 0.675]], hero ? 36 : 14);
  const nuts: THREE.BufferGeometry[] = [];
  if (hero) for (let k = 0; k < 5; k++) { const n = new THREE.CylinderGeometry(0.008, 0.0095, 0.03, 6); n.rotateZ(Math.PI / 2); const a = ((k + 0.5) / 5) * Math.PI * 2; n.translate(h * 0.4, Math.cos(a) * 0.075, Math.sin(a) * 0.075); nuts.push(n); }
  const bell = lathe([[0.1, h * 0.14], [0.098, h * 0.28], [0.085, h * 0.33], [0, h * 0.33]], hero ? 36 : 14);
  const rim = mergeGeometries([barrel, ...blades, hub, bell, ...nuts])!;
  const dr = r * 0.76;
  const disc = lathe([[0.09, h * 0.02], [0.09, h * 0.12], [dr, h * 0.12], [dr, h * 0.0]], hero ? 56 : 20);
  const sh = new THREE.Shape(); sh.absarc(0, 0, dr + 0.018, -0.56, 0.56, false); sh.absarc(0, 0, dr - 0.07, 0.5, -0.5, true);
  const caliper = new THREE.ExtrudeGeometry(sh, { depth: 0.06, bevelEnabled: true, bevelSize: 0.007, bevelThickness: 0.007, bevelSegments: hero ? 3 : 1, curveSegments: hero ? 12 : 6 });
  caliper.rotateY(Math.PI / 2); caliper.translate(-0.005, 0, 0);
  return { tyre, rim, disc, caliper };
}
