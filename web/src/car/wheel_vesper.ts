/** Vesper wheel: a thin pressed steel disc, dished, with a ring of fourteen long vents and a polished hub cap. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';
import { dressed } from './detail';

function steel(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.68, seg = hero ? 56 : 28;
  const lathe = (pts: [r: number, x: number][], n: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), n); g.rotateZ(-Math.PI / 2); return g; };
  const tread: [number, number][] = hero ? [[R, -h * 0.36], [R - 0.006, -h * 0.32], [R - 0.006, -h * 0.24], [R, -h * 0.2], [R, h * 0.2], [R - 0.006, h * 0.24], [R - 0.006, h * 0.32], [R, h * 0.36]] : [];
  const tyre = lathe([[r, -h * 0.8], [r + 0.02, -h * 0.96], [r + 0.048, -h * 1.02], [R - 0.034, -h * 0.98], [R - 0.01, -h * 0.82], [R, -h * 0.64], ...tread, [R, h * 0.64], [R - 0.01, h * 0.82], [R - 0.034, h * 0.98], [r + 0.048, h * 1.02], [r + 0.02, h * 0.96], [r, h * 0.8]], seg);
  // rim well and lip, then the outer band of the disc, the vents, and the dished centre
  const band = r * 0.86, inner = r * 0.62;
  const parts = [
    lathe([[r + 0.003, h * 0.78], [r + 0.009, h * 0.9], [r - 0.002, h * 0.95], [r - 0.012, h * 0.86], [r - 0.016, h * 0.66], [band, h * 0.56], [band - 0.004, h * 0.6]], seg),
    lathe([[r - 0.016, h * 0.66], [r - 0.028, -h * 0.7], [r, -h * 0.8]], seg),
    lathe([[inner + 0.004, h * 0.6], [inner, h * 0.66], [r * 0.45, h * 0.8], [0.062, h * 0.72], [0.056, h * 0.55]], seg),
  ];
  for (let k = 0; k < 14; k++) { // the webs between the vents
    const g = new THREE.BoxGeometry(0.008, 0.019, band - inner + 0.008); g.translate(h * 0.58, 0, (band + inner) / 2); g.rotateX((k / 14) * Math.PI * 2); parts.push(g);
  }
  parts.push(lathe([[0.068, h * 0.72], [0.066, h * 0.86], [0.05, h * 1.0], [0.028, h * 1.08], [0, h * 1.1]], hero ? 32 : 14));
  for (let k = 0; k < (hero ? 5 : 0); k++) { const n = new THREE.CylinderGeometry(0.008, 0.008, 0.014, 6); n.rotateZ(Math.PI / 2); const a = (k / 5) * Math.PI * 2; n.translate(h * 0.77, Math.sin(a) * 0.084, Math.cos(a) * 0.084); parts.push(n); }
  const b = base(R, width, hero); b.tyre.dispose(); b.rim.dispose(); // small drum-sized discs behind the steel
  for (const g of [b.disc, b.caliper]) g.scale(1, 0.74, 0.74);
  b.disc.translate(-h * 0.2, 0, 0); b.caliper.translate(-h * 0.2, 0, 0);
  return { tyre, rim: mergeGeometries(parts)!, disc: b.disc, caliper: b.caliper };
}
export const wheelParts = dressed(steel, true);
