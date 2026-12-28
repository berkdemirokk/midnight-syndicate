/** Cones in one instanced draw; barriers, crates and boards are one box, sized and coloured per thing, in a second. Unlit with painted shading. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { Race } from './sim';
import { BARRIER, BOARD, CONE, CRATE, type Smash } from './smash';
import { hr } from './world/hour';

/** width, height, length along the road */
const SIZE: Record<number, [number, number, number]> = { [BARRIER]: [0.45, 0.75, 1.7], [CRATE]: [0.65, 0.65, 0.65], [BOARD]: [1.1, 0.9, 0.12] };

/** Colour with the light painted on, brightest from above. */
const paint = (g: THREE.BufferGeometry, r: number, gr: number, b: number): THREE.BufferGeometry => {
  const geo = g.toNonIndexed(), n = geo.getAttribute('normal'), col = new Float32Array(n.count * 3);
  for (let i = 0; i < n.count; i++) { const k = 0.6 + 0.4 * Math.max(0, n.getY(i)) + 0.18 * Math.abs(n.getZ(i)); col.set([r * k, gr * k, b * k], i * 3); }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.deleteAttribute('uv'); g.dispose(); return geo;
};
const merge = (parts: THREE.BufferGeometry[]): THREE.BufferGeometry => { const out = mergeGeometries(parts)!; for (const p of parts) p.dispose(); return out; };
/** Stands on its foot: the middle of each is half its height up. */
const cone = (): THREE.BufferGeometry => merge([
  paint(new THREE.BoxGeometry(0.46, 0.06, 0.46).translate(0, -0.33, 0), 0.04, 0.04, 0.045),
  paint(new THREE.CylinderGeometry(0.1, 0.17, 0.3, 8, 1, true).translate(0, -0.15, 0), 1, 0.22, 0.02),
  paint(new THREE.CylinderGeometry(0.07, 0.1, 0.16, 8, 1, true).translate(0, 0.08, 0), 1.5, 1.45, 1.35),
  paint(new THREE.CylinderGeometry(0.025, 0.07, 0.2, 8).translate(0, 0.26, 0), 1, 0.22, 0.02),
]);
/** A unit box banded with darker strips: a crate's frame, a barrier's waist, a board's stripes. */
const slab = (): THREE.BufferGeometry => merge([
  paint(new THREE.BoxGeometry(1, 1, 1), 1, 1, 1),
  ...[-0.36, 0, 0.36].map(y => paint(new THREE.BoxGeometry(1.04, 0.13, 1.04).translate(0, y, 0), 0.2, 0.2, 0.2)),
]);

export class SmashView {
  private readonly cones: THREE.InstancedMesh; private readonly boxes: THREE.InstancedMesh; private readonly skin = new THREE.MeshBasicMaterial({ vertexColors: true });
  private readonly slot: number[] = []; private readonly o = new THREE.Object3D(); private moving = false;
  constructor(private readonly parent: THREE.Object3D, private readonly smash: Smash) {
    const n = smash.n, count = [0, 0], c = new THREE.Color();
    this.skin.color.setScalar(hr.sun ? 1.5 : 0.62); this.o.rotation.order = 'YXZ';
    for (let i = 0; i < n; i++) this.slot[i] = count[smash.kind[i] === CONE ? 0 : 1]++;
    this.cones = new THREE.InstancedMesh(cone(), this.skin, count[0]); this.boxes = new THREE.InstancedMesh(slab(), this.skin, count[1]);
    for (let i = 0; i < n; i++) {
      const k = smash.kind[i]; if (k === CONE) continue;
      this.boxes.setColorAt(this.slot[i], k === CRATE ? c.setRGB(0.42, 0.24, 0.09) : k === BOARD ? c.setRGB(1.3, 0.75, 0.03) : this.slot[i] % 2 ? c.setRGB(0.85, 0.83, 0.78) : c.setRGB(0.85, 0.05, 0.03));
    }
    for (let i = 0; i < n; i++) this.set(i);
    for (const m of [this.cones, this.boxes]) { m.frustumCulled = false; parent.add(m); } // spread round the whole lap
  }
  private set(i: number): void {
    const s = this.smash, k = s.kind[i], o = this.o, high = k === CONE ? 0.72 : SIZE[k][1], down = s.state[i] === 2;
    // tipped over, it rests on its side and not half in the road
    o.position.set(s.x[i], s.y[i] + (down ? (k === CONE ? 0.17 : Math.min(SIZE[k][1], SIZE[k][2]) / 2) : high / 2), s.z[i]); o.rotation.set(s.tip[i], s.h[i], 0);
    if (k === CONE) o.scale.setScalar(1); else o.scale.set(...SIZE[k]);
    o.updateMatrix(); const m = k === CONE ? this.cones : this.boxes; m.setMatrixAt(this.slot[i], o.matrix); m.instanceMatrix.needsUpdate = true;
  }
  update(_: Race): void {
    // one pass more after the last has stopped, so it is drawn where it came to rest
    const now = this.smash.flying > 0; if (!now && !this.moving) return; this.moving = now;
    for (let i = 0; i < this.smash.n; i++) if (this.smash.state[i]) this.set(i);
  }
  dispose(): void { for (const m of [this.cones, this.boxes]) { this.parent.remove(m); m.geometry.dispose(); m.dispose(); } this.skin.dispose(); }
}
