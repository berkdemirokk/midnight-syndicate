/** Broken pieces: splinters of a smashed cone or crate, grit and debris of a hard crash. They tumble, bounce and settle. One draw, none while nothing flies. */
import * as THREE from 'three';
import { seeded } from './world/kit';

export class Chips {
  readonly mesh: THREE.InstancedMesh;
  private readonly p: Float32Array; private next = 0; private live = 0; private readonly r = seeded(11); // x y z vx vy vz age life size spin
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly v = new THREE.Vector3(); private readonly s = new THREE.Vector3(); private readonly axis = new THREE.Vector3(); private readonly c = new THREE.Color();
  constructor(private readonly n: number) {
    this.p = new Float32Array(n * 10);
    // a bent shard, not a ball: long, thin and uneven
    const g = new THREE.TetrahedronGeometry(1, 0).scale(1.5, 0.35, 0.75);
    this.mesh = new THREE.InstancedMesh(g, new THREE.MeshLambertMaterial({ flatShading: true, emissive: 0x17120e }), n);
    for (let i = 0; i < n; i++) this.mesh.setColorAt(i, this.c); this.mesh.frustumCulled = false; this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); this.mesh.count = 0; this.mesh.visible = false;
  }
  clear(): void { this.p.fill(0); this.next = this.live = 0; this.mesh.count = 0; this.mesh.visible = false; }
  add(x: number, y: number, z: number, vx: number, vy: number, vz: number, size: number, colour: number, life: number): void {
    const i = this.next, o = i * 10, p = this.p; this.next = (i + 1) % this.n;
    p[o] = x; p[o + 1] = y; p[o + 2] = z; p[o + 3] = vx; p[o + 4] = vy; p[o + 5] = vz; p[o + 6] = 0; p[o + 7] = life; p[o + 8] = size; p[o + 9] = 6 + this.r() * 16;
    this.mesh.setColorAt(i, this.c.setHex(colour)); this.mesh.instanceColor!.needsUpdate = true; this.live = Math.max(this.live, i + 1);
  }
  update(dt: number): void {
    const p = this.p; let any = false;
    for (let i = 0; i < this.live; i++) {
      const o = i * 10; if (p[o + 7]) p[o + 6] += dt; if (!p[o + 7] || p[o + 6] >= p[o + 7]) { p[o + 7] = 0; this.mesh.setMatrixAt(i, this.m.makeScale(0, 0, 0)); continue; }
      any = true; p[o + 4] -= 12 * dt; p[o] += p[o + 3] * dt; p[o + 1] += p[o + 4] * dt; p[o + 2] += p[o + 5] * dt;
      const floor = p[o + 8] * 0.35;
      if (p[o + 1] < floor) { p[o + 1] = floor; p[o + 4] *= -0.38; p[o + 3] *= 0.6; p[o + 5] *= 0.6; p[o + 9] *= 0.5; if (p[o + 4] < 0.6) p[o + 4] = 0; }
      const size = p[o + 8] * Math.min(1, (p[o + 7] - p[o + 6]) * 4);
      this.q.setFromAxisAngle(this.axis.set(Math.sin(i * 7.1), Math.cos(i * 3.3), Math.sin(i * 1.7)).normalize(), p[o + 9] * p[o + 6] + i);
      this.mesh.setMatrixAt(i, this.m.compose(this.v.set(p[o], p[o + 1], p[o + 2]), this.q, this.s.setScalar(size)));
    }
    if (!any) this.live = this.next = 0;
    this.mesh.count = this.live; this.mesh.visible = any; this.mesh.instanceMatrix.needsUpdate = true;
  }
}
