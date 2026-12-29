/** Yakamoz wheel: a small pressed steel rim on a tall, narrow tyre, behind a plain, shallow-domed hub cap with one pressed step and a
 *  small centre boss, held by four short tabs. No badge on it. Axle along X, outer face at +X. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { wheelParts as base } from './wheel_funke';
import type { WheelParts } from './wheel';
import { dressed } from './detail';

function steel(R: number, width: number, hero: boolean): WheelParts {
  const h = width / 2, r = R * 0.57, seg = hero ? 56 : 24;
  const lathe = (pts: [r: number, x: number][], n: number): THREE.BufferGeometry => { const g = new THREE.LatheGeometry(pts.map(([a, x]) => new THREE.Vector2(a, x)), n); g.rotateZ(-Math.PI / 2); return g; };
  const tread: [number, number][] = hero ? [[R, -h * 0.4], [R - 0.006, -h * 0.36], [R - 0.006, -h * 0.28], [R, -h * 0.24], [R, h * 0.24], [R - 0.006, h * 0.28], [R - 0.006, h * 0.36], [R, h * 0.4]] : [];
  // a tall, rounded sidewall: the tyre bulges past the rim lip before it turns into the shoulder
  const tyre = lathe([[r, -h * 0.82], [r + 0.018, -h * 0.98], [r + 0.05, -h * 1.06], [R - 0.05, -h * 1.06], [R - 0.016, -h * 0.94], [R, -h * 0.72], ...tread,
    [R, h * 0.72], [R - 0.016, h * 0.94], [R - 0.05, h * 1.06], [r + 0.05, h * 1.06], [r + 0.018, h * 0.98], [r, h * 0.82]], seg);
  // rim lip and well, then the hub cap: a flat ring, one pressed step, a shallow dome and a small boss
  const cap = r - 0.006;
  const parts = [
    lathe([[r + 0.004, h * 0.8], [r + 0.009, h * 0.9], [r - 0.002, h * 0.95], [r - 0.01, h * 0.86], [r - 0.014, h * 0.6], [r - 0.024, -h * 0.7], [r, -h * 0.82]], seg),
    lathe([[cap, h * 0.7], [cap - 0.004, h * 0.8], [cap - 0.02, h * 0.86], [cap * 0.72, h * 0.9], [cap * 0.7, h * 0.97], [cap * 0.66, h * 1.0], [cap * 0.4, h * 1.06], [0.032, h * 1.1], [0.03, h * 1.16], [0.012, h * 1.2], [0, h * 1.2]], hero ? 40 : 18),
  ];
  for (let k = 0; k < 4; k++) { // the tabs that clip the cap to the rim
    const g = new THREE.BoxGeometry(0.01, 0.026, 0.012); g.translate(h * 0.8, 0, cap - 0.012); g.rotateX((k / 4) * Math.PI * 2 + Math.PI / 4); parts.push(g);
  }
  const b = base(R, width, hero); b.tyre.dispose(); b.rim.dispose(); // small discs at the front and drums at the back hide behind the cap anyway
  for (const g of [b.disc, b.caliper]) g.scale(1, 0.62, 0.62);
  b.disc.translate(-h * 0.25, 0, 0); b.caliper.translate(-h * 0.25, 0, 0);
  return { tyre, rim: mergeGeometries(parts)!, disc: b.disc, caliper: b.caliper };
}
export const wheelParts = dressed(steel, true);
