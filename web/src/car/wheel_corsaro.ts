/** Corsaro wheel: crossed wire spokes, a thick-walled narrow tyre and a two-eared spinner. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';
import { dressed } from './detail';

function wires(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.655, seg = hero ? 46 : 28;
  const lathe = (pts: [r: number, x: number][], n: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), n); g.rotateZ(-Math.PI / 2); return g; };
  // A tall round sidewall and a tread with fine ribs
  const tread: [number, number][] = hero ? [[R, -h * 0.45], [R - 0.006, -h * 0.41], [R - 0.006, -h * 0.35], [R, -h * 0.31], [R, -h * 0.05], [R - 0.006, -h * 0.02], [R - 0.006, h * 0.02], [R, h * 0.05], [R, h * 0.31], [R - 0.006, h * 0.35], [R - 0.006, h * 0.41], [R, h * 0.45]] : [];
  const tyre = lathe([[r, -h * 0.78], [r + 0.02, -h * 0.94], [r + 0.052, -h * 1.02], [R - 0.038, -h * 0.98], [R - 0.012, -h * 0.84], [R, -h * 0.66], ...tread, [R, h * 0.66], [R - 0.012, h * 0.84], [R - 0.038, h * 0.98], [r + 0.052, h * 1.02], [r + 0.02, h * 0.94], [r, h * 0.78]], seg);
  const barrel = lathe([[r + 0.003, h * 0.76], [r + 0.008, h * 0.86], [r, h * 0.92], [r - 0.01, h * 0.86], [r - 0.014, h * 0.68], [r - 0.03, h * 0.42], [r - 0.028, -h * 0.7], [r, -h * 0.8]], seg);
  const parts: THREE.BufferGeometry[] = [barrel];
  const up = new THREE.Vector3(0, 1, 0), N = hero ? 36 : 20, t = hero ? 0.0033 : 0.0046;
  for (const [r0, x0, x1, cross] of [[0.055, h * 0.9, h * 0.34, 0.62], [0.066, h * 0.1, h * 0.62, -0.5]] as const) for (let k = 0; k < N; k++) {
    const a = (k / N) * Math.PI * 2, b = a + (k & 1 ? cross : -cross), A = new THREE.Vector3(x0, Math.sin(a) * r0, Math.cos(a) * r0), B = new THREE.Vector3(x1, Math.sin(b) * (r - 0.031), Math.cos(b) * (r - 0.031)), d = B.clone().sub(A);
    const g = new THREE.CylinderGeometry(t, t, d.length(), 3, 1, true); g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(up, d.clone().normalize())); g.translate((A.x + B.x) / 2, (A.y + B.y) / 2, (A.z + B.z) / 2); parts.push(g);
  }
  parts.push(lathe([[0.08, h * 0.0], [0.074, h * 0.16], [0.052, h * 0.6], [0.058, h * 0.9], [0.046, h * 0.98], [0.034, h * 1.0]], hero ? 32 : 14));
  parts.push(lathe([[0.038, h * 0.98], [0.036, h * 1.12], [0.026, h * 1.24], [0.012, h * 1.3], [0, h * 1.31]], hero ? 24 : 10));
  for (const s of [1, -1]) { const ear = new THREE.SphereGeometry(1, hero ? 16 : 8, hero ? 10 : 6); ear.scale(0.011, 0.036, 0.013); ear.rotateX(0.16); ear.translate(h * 1.08, s * 0.055, s * 0.009); parts.push(ear); }
  const b = base(R, width, hero); b.tyre.dispose(); b.rim.dispose(); // the disc and caliper are shared, drawn down to sit inside the smaller rim
  for (const g of [b.disc, b.caliper]) g.scale(1, 0.72, 0.72);
  return { tyre, rim: mergeGeometries(parts)!, disc: b.disc, caliper: b.caliper };
}
/** With the shared kit's sidewall ring and caliper pads; a centre lock, so no wheel nuts. */
export const wheelParts = dressed(wires, true);
