/** Solara wheel: seven spokes that fork halfway out, on a centre lock, thin tyre wall. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';
import { dressed } from './detail';

function forked(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.83, seg = hero ? 64 : 28;
  const lathe = (pts: [r: number, x: number][], n: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), n); g.rotateZ(-Math.PI / 2); return g; };
  const tread: [number, number][] = hero ? [[R, -h * 0.34], [R - 0.007, -h * 0.31], [R - 0.007, -h * 0.25], [R, -h * 0.22], [R, h * 0.22], [R - 0.007, h * 0.25], [R - 0.007, h * 0.31], [R, h * 0.34]] : [];
  const tyre = lathe([[r, -h * 0.84], [r + 0.012, -h], [R - 0.022, -h], [R - 0.006, -h * 0.9], [R, -h * 0.74], ...tread, [R, h * 0.74], [R - 0.006, h * 0.9], [R - 0.022, h], [r + 0.012, h], [r, h * 0.84]], seg);
  const parts = [lathe([[r + 0.004, h * 0.86], [r + 0.007, h * 0.95], [r - 0.006, h * 0.96], [r - 0.014, h * 0.82], [r - 0.028, h * 0.3], [r - 0.03, -h * 0.8], [r, -h * 0.86]], seg)];
  // one bar of a spoke: from (radius, angle) a to b, its face leaning from the hub out to the lip
  const bar = (r0: number, a0: number, r1: number, a1: number, w: number): void => {
    const P = (rad: number, ang: number): THREE.Vector3 => new THREE.Vector3(h * (0.5 + 0.38 * Math.pow(rad / r, 2)) - 0.016, Math.sin(ang) * rad, Math.cos(ang) * rad);
    const A = P(r0, a0), B = P(r1, a1), d = B.clone().sub(A), g = new THREE.BoxGeometry(0.03, w, d.length());
    const z = d.clone().normalize(), x = new THREE.Vector3(1, 0, 0).addScaledVector(z, -z.x).normalize();
    g.applyMatrix4(new THREE.Matrix4().makeBasis(x, z.clone().cross(x), z)); g.translate((A.x + B.x) / 2, (A.y + B.y) / 2, (A.z + B.z) / 2); parts.push(g);
  };
  for (let k = 0; k < 7; k++) {
    const a = (k / 7) * Math.PI * 2;
    bar(0.05, a, r * 0.55, a, 0.034);
    for (const s of [1, -1]) bar(r * 0.52, a, r - 0.016, a + s * 0.19, 0.02);
  }
  parts.push(lathe([[0.08, h * 0.2], [0.076, h * 0.5], [0.05, h * 0.58], [0.036, h * 0.54], [0.034, h * 0.68], [0.018, h * 0.72], [0, h * 0.72]], hero ? 28 : 12));
  const b = base(R, width, hero); b.tyre.dispose(); b.rim.dispose(); // the biggest discs that sit inside the rim
  return { tyre, rim: mergeGeometries(parts)!, disc: b.disc, caliper: b.caliper };
}
export const wheelParts = dressed(forked, true);
