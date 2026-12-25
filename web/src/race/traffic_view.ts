/** Draws the moving traffic: one instanced draw per kind of vehicle, one for all their lamps and one for their shadows. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { cam } from '../ctx';
import { box, flatten, thin } from './fleet_view';
import { shadows } from './world/traffic';
import type { Race } from './sim';

/** cab, van, panel van */
const KINDS = ['cab', 'van', 'panel_van'], PAINT = [0xd89c10, 0xb9bbbd, 0x1c2f4c], MOST = 14;
/** Farthest a vehicle is drawn, metres. */
const SEEN = 160;

export class TrafficView {
  private readonly bodies: THREE.InstancedMesh[] = []; private lamps?: THREE.InstancedMesh; private shade?: THREE.InstancedMesh; private dead = false;
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly up = new THREE.Vector3(0, 1, 0); private readonly fwd = new THREE.Vector3();
  constructor(private readonly parent: THREE.Object3D) { void this.load(); }
  private add(g: THREE.BufferGeometry, mat: THREE.Material): THREE.InstancedMesh { const i = new THREE.InstancedMesh(g, mat, MOST); i.count = 0; i.frustumCulled = false; this.parent.add(i); return i; }
  private async load(): Promise<void> {
    const loader = new GLTFLoader(), body = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.34, metalness: 0.35, side: THREE.DoubleSide });
    const models = await Promise.all(KINDS.map(k => loader.loadAsync(`models/traffic_${k}.glb`))); if (this.dead) return;
    for (const [kind, g] of models.entries()) {
      const wheels: THREE.BufferGeometry[] = []; g.scene.traverse(o => { if (/^wheel_/.test(o.name)) wheels.push(flatten(new THREE.Mesh(new THREE.CylinderGeometry(o.position.y, o.position.y, 0.24, 10).rotateZ(Math.PI / 2).translate(o.position.x, o.position.y, o.position.z)), () => new THREE.Color(0x0b0b0d))); });
      const whole = flatten(g.scene, m => {
        const name = (m.material as THREE.Material).name; if (/^(col_|brake_|interior|exhaust|wheel_)/.test(m.name)) return undefined;
        return new THREE.Color(/Paint/.test(name) ? PAINT[kind] : /Glass/.test(name) ? 0x0c1016 : /Chrome/.test(name) ? 0x55585e : 0x1a1b1e);
      }, wheels), lean = await thin(whole, 1800); if (this.dead) return; this.bodies[kind] = this.add(lean, body);
    }
    // Head and tail lamps glow whatever the hour; the models face +Z
    const lamp = flatten(new THREE.Group(), () => undefined, [1, -1].flatMap(x => [box(0.3, 0.12, 0.06, x * 0.62, 0.72, 2.3, 0xfff2d8), box(0.26, 0.14, 0.06, x * 0.66, 0.85, -2.36, 0xff1808)]));
    this.lamps = this.add(lamp, new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }));
    this.shade = shadows(() => new THREE.Matrix4(), Array.from({ length: MOST }, () => ({ s: 0, d: 0, rot: 0, seed: 0 }))); this.shade.count = 0; this.parent.add(this.shade);
  }
  update(race: Race, _dt: number): void {
    const all = race.traffic?.cars; if (!all || !this.lamps) return;
    cam.getWorldDirection(this.fwd); let n = 0; const used = [0, 0, 0];
    for (const v of all) {
      const dx = v.x - cam.position.x, dz = v.z - cam.position.z; if (n >= MOST || dx * dx + dz * dz > SEEN * SEEN || dx * this.fwd.x + dz * this.fwd.z < -6) continue;
      this.m.compose(this.p.set(v.x, 0, v.z), this.q.setFromAxisAngle(this.up, v.h + Math.PI), this.one);
      this.bodies[v.kind].setMatrixAt(used[v.kind]++, this.m); this.lamps.setMatrixAt(n, this.m); this.m.elements[13] = 0.025; this.shade!.setMatrixAt(n, this.m); n++;
    }
    this.bodies.forEach((b, k) => { b.count = used[k]; b.instanceMatrix.needsUpdate = true; });
    for (const i of [this.lamps, this.shade!]) { i.count = n; i.instanceMatrix.needsUpdate = true; }
  }
  dispose(): void {
    this.dead = true;
    for (const i of [...this.bodies, this.lamps, this.shade]) if (i) { this.parent.remove(i); i.geometry.dispose(); (i.material as THREE.Material).dispose(); i.dispose(); }
    this.bodies.length = 0; this.lamps = this.shade = undefined;
  }
}
