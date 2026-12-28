/** The jump ramp as a site low loader: a steel deck on a braced frame, painted chevrons, amber lamps, hazard boards at the foot.
 *  Unlit with its shading painted on, so it reads at night and in rain from far off; all the ramps of a road are one draw. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { RAMP } from './ramps';
import type { Track } from './sim';
import { hr } from './world/hour';

type Rgb = [number, number, number];
const STEEL: Rgb = [0.11, 0.12, 0.135], FRAME: Rgb = [0.75, 0.3, 0.02], TYRE: Rgb = [0.012, 0.012, 0.014], PAINT: Rgb = [0.95, 0.55, 0.03], LAMP: Rgb = [2.4, 1.15, 0.1], BLACK: Rgb = [0.02, 0.02, 0.02];

/** One ramp, foot at the origin, climbing towards -z. */
function model(dim: number): THREE.BufferGeometry {
  const { half: H, len: L, high: Y } = RAMP, tilt = Math.atan2(Y, L), parts: THREE.BufferGeometry[] = [];
  /** Colour with the light painted on: brightest from above and from the approach. Glowing parts keep their own. */
  const add = (g: THREE.BufferGeometry, c: Rgb, glow = false, blink = 0): void => {
    const geo = g.toNonIndexed(), n = geo.getAttribute('normal'), col = new Float32Array(n.count * 3);
    for (let i = 0; i < n.count; i++) { const k = glow ? 1 : dim * Math.max(0.3, 0.55 + 0.55 * n.getY(i) + 0.2 * n.getZ(i)); col.set([c[0] * k, c[1] * k, c[2] * k], i * 3); }
    geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.deleteAttribute('uv'); geo.setAttribute('blink', new THREE.BufferAttribute(new Float32Array(n.count).fill(blink), 1)); parts.push(geo); g.dispose();
  };
  const box = (w: number, h: number, d: number, x: number, y: number, z: number, c: Rgb, glow = false, rx = 0, ry = 0, rz = 0): void => { add(new THREE.BoxGeometry(w, h, d).rotateZ(rz).rotateY(ry).rotateX(rx).translate(x, y, z), c, glow); };
  /** A box lying on the deck: u metres up it, x across, lifted off its face. */
  const deck = (w: number, h: number, d: number, x: number, u: number, off: number, c: Rgb, glow = false, ry = 0): void => { box(w, h, d, x, (Y * u) / L + off, -u, c, glow, tilt, ry); };
  deck(H * 2, 0.12, Math.hypot(L, Y), 0, L / 2, -0.04, STEEL);
  for (let u = 0.5; u < L; u += 0.5) deck(H * 2 - 0.3, 0.025, 0.07, 0, u, 0.025, [0.2, 0.21, 0.23]); // tread bars
  for (const u of [1.6, 3.6, 5.6]) for (const e of [-1, 1]) deck(H * 1.02, 0.02, 0.42, e * H * 0.44, u, 0.045, PAINT, true, e * 0.62); // chevrons pointing up the ramp
  deck(H * 2, 0.02, 0.22, 0, 0.14, 0.04, PAINT, true);
  for (const e of [-1, 1]) {
    deck(0.12, 0.1, Math.hypot(L, Y), e * H, L / 2, 0.05, PAINT, true); // edge rails
    box(0.14, 0.18, L - 0.5, e * (H - 0.1), 0.2, -L / 2 - 0.25, FRAME); // chassis beam
    for (const [u, to] of [[2.2, 3.9], [3.9, 5.5], [5.5, 6.9]]) { const h = (Y * to) / L - 0.3; box(0.1, (Y * u) / L - 0.05, 0.14, e * (H - 0.1), (Y * u) / L / 2, -u, FRAME); box(0.07, Math.hypot(to - u, h), 0.07, e * (H - 0.1), 0.25 + h / 2, -(u + to) / 2, FRAME, false, -Math.atan2(to - u, h)); }
    box(0.1, Y - 0.1, 0.16, e * (H - 0.1), Y / 2, -L + 0.08, FRAME);
    for (const u of [L - 1.45, L - 0.62]) add(new THREE.CylinderGeometry(0.34, 0.34, 0.26, 10).rotateZ(Math.PI / 2).translate(e * (H - 0.34), 0.34, -u), TYRE);
    for (const u of [0.9, 2.9, 4.9, L - 0.1]) deck(0.16, 0.13, 0.16, e * (H + 0.02), u, 0.13, LAMP, true);
    // a striped board on a post each side of the foot, with a lamp on top
    for (let k = 0; k < 9; k++) box(0.34, 0.15, 0.05, e * (H + 0.46), 0.26 + k * 0.15, 0.12, k % 2 ? BLACK : PAINT, k % 2 === 0);
    box(0.08, 0.24, 0.08, e * (H + 0.46), 0.1, 0.12, STEEL);
    // a site arrow board over it: three arrowheads running upwards, the part that is seen from far off
    const x = e * (H + 0.62); box(1.02, 1.42, 0.06, x, 2.35, 0.08, BLACK, true);
    for (let k = 0; k < 3; k++) for (const w of [-1, 1]) add(new THREE.BoxGeometry(0.52, 0.15, 0.05).rotateZ(-w * 0.62).translate(x + w * 0.2, 1.92 + k * 0.42, 0.13), LAMP, true, 1 + k);
  }
  for (let k = 0; k < 10; k++) box((H * 2) / 10, 0.2, 0.06, -H + (H / 5) * (k + 0.5), Y - 0.2, -L, k % 2 ? [0.75, 0.04, 0.02] : [0.8, 0.8, 0.75], true); // the back, seen from behind
  const out = mergeGeometries(parts)!; for (const p of parts) p.dispose(); return out;
}

export class RampView {
  private readonly mesh: THREE.InstancedMesh; private readonly skin: THREE.MeshBasicMaterial; private readonly t = { value: 0 };
  constructor(private readonly parent: THREE.Object3D, track: Track) {
    this.skin = new THREE.MeshBasicMaterial({ vertexColors: true });
    // the arrows light one after the other
    this.skin.onBeforeCompile = s => { s.uniforms.uT = this.t; s.vertexShader = 'attribute float blink;\nuniform float uT;\n' + s.vertexShader.replace('#include <color_vertex>', '#include <color_vertex>\n  if (blink > 0.0) vColor.rgb *= fract(uT * 1.5 - blink * 0.22) < 0.6 ? 1.0 : 0.12;'); };
    this.mesh = new THREE.InstancedMesh(model(hr.sun ? 1.9 : 0.8), this.skin, track.ramps.length);
    const m = new THREE.Matrix4();
    track.ramps.forEach((r, i) => { const p = track.at(r.s, r.d); this.mesh.setMatrixAt(i, m.makeRotationY(p.h).setPosition(p.x, 0.01, p.z)); });
    this.mesh.computeBoundingSphere(); parent.add(this.mesh);
  }
  update(_: unknown, dt: number): void { this.t.value = (this.t.value + dt) % 2; }
  dispose(): void { this.parent.remove(this.mesh); this.mesh.geometry.dispose(); this.skin.dispose(); this.mesh.dispose(); }
}
