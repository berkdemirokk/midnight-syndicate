/** The jump ramp as a site low loader: a steel deck on a braced frame, painted chevrons, amber lamps, hazard boards at the foot.
 *  Unlit with its shading painted on, so it reads at night and in rain from far off; all the ramps of a road are one draw. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { Ramp, RampKind } from './ramps';
import type { Track } from './sim';
import { hr } from './world/hour';

type Rgb = [number, number, number];
const STEEL: Rgb = [0.11, 0.12, 0.135], FRAME: Rgb = [0.75, 0.3, 0.02], TYRE: Rgb = [0.012, 0.012, 0.014], PAINT: Rgb = [0.95, 0.55, 0.03], BLACK: Rgb = [0.02, 0.02, 0.02];

/** The deck's paint by kind, so the long ones read from far off: amber hop, red-orange long flight, teal roll. */
const COAT: Record<RampKind, Rgb> = { low: PAINT, big: [0.95, 0.16, 0.02], twist: [0.02, 0.7, 0.75] };
/** Radians the twisted deck has banked by the lip. */
export const BANK = 0.3;
/** One ramp, foot at the origin, climbing towards -z. side: which way a twisted one rolls the car. */
function model(dim: number, { half: H, len: L, high: Y, kind }: Ramp, side: number): THREE.BufferGeometry {
  const PAINT = COAT[kind], LAMP: Rgb = [PAINT[0] * 2.4, PAINT[1] * 2.1, PAINT[2] * 2], tilt = Math.atan2(Y, L), parts: THREE.BufferGeometry[] = [];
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
  for (let u = 1.6; u < L - 0.8; u += 2) for (const e of [-1, 1]) deck(H * 1.02, 0.02, 0.42, e * H * 0.44, u, 0.045, PAINT, true, e * 0.62); // chevrons pointing up the ramp
  deck(H * 2, 0.02, 0.22, 0, 0.14, 0.04, PAINT, true);
  for (const e of [-1, 1]) {
    deck(0.12, 0.1, Math.hypot(L, Y), e * H, L / 2, 0.05, PAINT, true); // edge rails
    box(0.14, 0.18, L - 0.5, e * (H - 0.1), 0.2, -L / 2 - 0.25, FRAME); // chassis beam
    for (const [u, to] of [[0.32, 0.56], [0.56, 0.79], [0.79, 0.99]].map(f => [f[0] * L, f[1] * L])) { const h = (Y * to) / L - 0.3; box(0.1, (Y * u) / L - 0.05, 0.14, e * (H - 0.1), (Y * u) / L / 2, -u, FRAME); box(0.07, Math.hypot(to - u, h), 0.07, e * (H - 0.1), 0.25 + h / 2, -(u + to) / 2, FRAME, false, -Math.atan2(to - u, h)); }
    box(0.1, Y - 0.1, 0.16, e * (H - 0.1), Y / 2, -L + 0.08, FRAME);
    for (const u of [L - 1.45, L - 0.62]) add(new THREE.CylinderGeometry(0.34, 0.34, 0.26, 10).rotateZ(Math.PI / 2).translate(e * (H - 0.34), 0.34, -u), TYRE);
    for (const u of [0.9, 2.9, 4.9, L - 0.1]) deck(0.16, 0.13, 0.16, e * (H + 0.02), u, 0.13, LAMP, true);
    // a striped board on a post each side of the foot, with a lamp on top
    for (let k = 0; k < 9; k++) box(0.34, 0.15, 0.05, e * (H + 0.46), 0.26 + k * 0.15, 0.12, k % 2 ? BLACK : PAINT, k % 2 === 0);
    box(0.08, 0.24, 0.08, e * (H + 0.46), 0.1, 0.12, STEEL);
    // a site arrow board over it: three arrowheads running upwards, the part that is seen from far off
    const x = e * (H + 0.8); box(1.5, 2.1, 0.06, x, 2.75, 0.08, BLACK, true); box(1.44, 2.04, 0.02, x, 2.75, 0.04, [0.34, 0.35, 0.37]); for (const y of [2.1, 3.4]) box(1.44, 0.08, 0.05, x, y, 0.02, STEEL); // its back: bare sheet on two rails
    for (let k = 0; k < 3; k++) for (const w of [-1, 1]) add(new THREE.BoxGeometry(0.76, 0.22, 0.05).rotateZ(-w * 0.62).translate(x + w * 0.29, 2.11 + k * 0.62, 0.13), LAMP, true, 1 + k);
  }
  for (let k = 0; k < 10; k++) box((H * 2) / 10, 0.2, 0.06, -H + (H / 5) * (k + 0.5), Y - 0.2, -L, k % 2 ? [0.75, 0.04, 0.02] : [0.8, 0.8, 0.75], true); // the back, seen from behind
  const out = mergeGeometries(parts)!; for (const p of parts) p.dispose();
  if (kind !== 'twist') return out;
  // bank the whole frame more the higher up the ramp: the ground stays on the ground
  const at = out.getAttribute('position'), lean = Math.tan(BANK) * side;
  for (let i = 0; i < at.count; i++) { const u = Math.min(1, Math.max(0, -at.getZ(i) / L)), x = at.getX(i), y = at.getY(i); if (Math.abs(x) < H + 0.15) at.setY(i, Math.max(0, y - x * lean * u * Math.min(1, y / Math.max(0.1, Y * u)))); }
  return out;
}

export class RampView {
  private readonly mesh: THREE.Mesh; private readonly skin: THREE.MeshBasicMaterial; private readonly t = { value: 0 };
  constructor(private readonly parent: THREE.Object3D, track: Track, private readonly calm: () => boolean) {
    this.skin = new THREE.MeshBasicMaterial({ vertexColors: true });
    // the arrows light one after the other
    this.skin.onBeforeCompile = s => { s.uniforms.uT = this.t; s.vertexShader = 'attribute float blink;\nuniform float uT;\n' + s.vertexShader.replace('#include <color_vertex>', '#include <color_vertex>\n  if (blink > 0.0) vColor.rgb *= fract(uT * 1.5 - blink * 0.22) < 0.6 ? 1.0 : 0.12;'); };
    const m = new THREE.Matrix4(), all = track.ramps.map(r => { const at = track.at(r.s, r.d); return model(hr.sun ? 1.9 : 0.8, r, Math.sign(r.d) || 1).applyMatrix4(m.makeRotationY(at.h).setPosition(at.x, 0.01, at.z)); });
    this.mesh = new THREE.Mesh(mergeGeometries(all)!, this.skin); for (const g of all) g.dispose(); parent.add(this.mesh);
  }
  update(race: { phase: string }, dt: number): void { this.t.value = (this.t.value + dt) % 2; this.mesh.visible = race.phase !== 'finish' || this.calm(); /* after the flag the camera circles the car, which goes round the ramp: nothing stands in the shot */ }
  dispose(): void { this.parent.remove(this.mesh); this.mesh.geometry.dispose(); this.skin.dispose(); }
}
