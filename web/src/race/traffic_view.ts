/** Draws the moving traffic in four draws: all bodies with their lamps as one batch, then all wheels, all halos, all shadows. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { cam } from '../ctx';
import { Glows, box, flatten, tinted } from './fleet_view';
import { shadows } from './world/traffic';
import { LANE } from './traffic';
import type { Race } from './sim';

/** cab, van, panel van */
const KINDS = ['cab', 'van', 'panel_van'], PAINT = [0xd89c10, 0xb9bbbd, 0x1c2f4c], MOST = 7;
/** Farthest a vehicle is drawn, metres. */
const SEEN = 130;
interface Kind { id: number; hubs: THREE.Vector3[]; half: number; wide: number; }

/** A tyre with a pale rim and five spokes, radius 1, axle along x: the spokes show it turning. */
const wheel = (): THREE.BufferGeometry => {
  const tube = (r: number, w: number, c: number): THREE.BufferGeometry => tinted(new THREE.CylinderGeometry(r, r, w, 12).rotateZ(Math.PI / 2), new THREE.Color(c));
  return mergeGeometries([tube(1, 0.7, 0x0b0b0d), tube(0.62, 0.72, 0x23252a), tube(0.16, 0.8, 0x9a9ea6), ...Array.from({ length: 5 }, (_, i) => box(0.76, 0.12, 1.16, 0, 0, 0, 0x8a8e96).scale(1, 1, 0.5).translate(0, 0, 0.3).rotateX((i * Math.PI * 2) / 5))])!;
};

export class TrafficView {
  private readonly kinds: Kind[] = []; private bodies?: THREE.BatchedMesh; private wheels?: THREE.InstancedMesh; private shade?: THREE.InstancedMesh; private readonly glow = new Glows(MOST * 7); private dead = false; private t = 0;
  private readonly m = new THREE.Matrix4(); private readonly w = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly s = new THREE.Vector3(); private readonly up = new THREE.Vector3(0, 1, 0); private readonly axle = new THREE.Vector3(1, 0, 0); private readonly fwd = new THREE.Vector3();
  private readonly turned = new Map<object, number>();
  constructor(private readonly parent: THREE.Object3D) { parent.add(this.glow.mesh); void this.load(); }
  private add(g: THREE.BufferGeometry, mat: THREE.Material, most = MOST): THREE.InstancedMesh { const i = new THREE.InstancedMesh(g, mat, most); i.count = 0; i.frustumCulled = false; this.parent.add(i); return i; }
  private async load(): Promise<void> {
    const loader = new GLTFLoader(), models = await Promise.all(KINDS.map(k => loader.loadAsync(`models/traffic_${k}.glb`))); if (this.dead) return;
    const parts: { whole: THREE.BufferGeometry; hubs: THREE.Vector3[] }[] = [];
    const skin = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.28, metalness: 0.4, side: THREE.DoubleSide, forceSinglePass: true });
    // A colour past 1 is a lit lamp, part of the same draw
    skin.onBeforeCompile = sh => { sh.fragmentShader = sh.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n if (max(vColor.r, vColor.g) > 1.5) { totalEmissiveRadiance = vColor.rgb; diffuseColor.rgb = vec3(0.0); }'); };
    for (const [kind, g] of models.entries()) {
      const hubs: THREE.Vector3[] = []; g.scene.traverse(o => { if (/^wheel_/.test(o.name)) hubs.push(o.position.clone()); });
      const material = (m: THREE.Mesh): string => (m.material as THREE.Material).name, skip = /^(col_|brake_|interior|exhaust|wheel_)/;
      // Modelled triangles as they are: thinning them folded the panels like paper
      const colour = (m: THREE.Mesh): THREE.Color | undefined => { if (skip.test(m.name)) return undefined; const n = material(m); return /Light|Lens/.test(n) ? (/Rear/.test(n) ? new THREE.Color(3.2, 0.07, 0.03) : new THREE.Color(2.6, 2.3, 1.8)) : new THREE.Color(/Paint/.test(n) ? PAINT[kind] : /Glass/.test(n) ? 0x0c1016 : /Chrome/.test(n) ? 0x70747c : 0x1a1b1e); };
      parts.push({ whole: flatten(g.scene, colour), hubs });
    }
    const bodies = new THREE.BatchedMesh(MOST, parts.reduce((n, p) => n + p.whole.getAttribute('position').count, 0), 0, skin);
    for (const [kind, { whole, hubs }] of parts.entries()) { whole.computeBoundingBox(); const b = whole.boundingBox!; this.kinds[kind] = { id: bodies.addGeometry(whole), hubs, half: b.max.z, wide: b.max.x }; whole.dispose(); }
    for (let i = 0; i < MOST; i++) bodies.setVisibleAt(bodies.addInstance(this.kinds[0].id), false);
    bodies.frustumCulled = false; this.parent.add((this.bodies = bodies));
    this.wheels = this.add(wheel(), new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.45, metalness: 0.5 }), MOST * 4);
    this.shade = shadows(() => new THREE.Matrix4(), Array.from({ length: MOST }, () => ({ s: 0, d: 0, rot: 0, seed: 0 }))); this.shade.count = 0; this.parent.add(this.shade);
  }
  update(race: Race, dt: number): void {
    const all = race.traffic?.cars, bodies = this.bodies; if (!all || !bodies || !this.wheels) return;
    cam.getWorldDirection(this.fwd); this.t += dt; const blink = this.t % 0.7 < 0.38; let n = 0, wheels = 0;
    for (const v of all) {
      const roll = (this.turned.get(v) ?? 0) + v.v * dt; this.turned.set(v, roll);
      const dx = v.x - cam.position.x, dz = v.z - cam.position.z; if (n >= MOST || dx * dx + dz * dz > SEEN * SEEN || dx * this.fwd.x + dz * this.fwd.z < -8) continue;
      const k = this.kinds[v.kind], yaw = v.h + Math.PI; // the models face +Z
      this.m.compose(this.p.set(v.x, 0, v.z), this.q.setFromAxisAngle(this.up, yaw), this.one);
      bodies.setGeometryIdAt(n, k.id); bodies.setMatrixAt(n, this.m); bodies.setVisibleAt(n, true);
      if (dx * dx + dz * dz < 60 * 60) for (const h of k.hubs) this.wheels.setMatrixAt(wheels++, this.w.compose(this.p.copy(h), this.q.setFromAxisAngle(this.axle, roll / h.y), this.s.set(0.34, h.y, h.y)).premultiply(this.m));
      this.m.elements[13] = 0.025; this.shade!.setMatrixAt(n++, this.m);
      // Where a point of the vehicle is: x to its left as modelled, z towards its nose
      const c = Math.cos(yaw), s = Math.sin(yaw), X = (x: number, z: number): number => v.x + c * x + s * z, Z = (x: number, z: number): number => v.z - s * x + c * z;
      const front = k.half - 0.05, rear = -k.half + 0.05, side = k.wide - 0.3, near = dx * s + dz * c < 0; // near: its nose is towards the lens
      for (const x of [side, -side]) { if (near) this.glow.put(X(x, front + 0.15), 0.72, Z(x, front + 0.15), 1.1, 0.8, 0.55, 0.48, 0.36, cam.quaternion); else this.glow.put(X(x, rear - 0.15), 0.85, Z(x, rear - 0.15), 1.1, 0.7, 0.8, 0.02, 0.01, cam.quaternion); }
      this.glow.put(X(0, front + 4), 0.05, Z(0, front + 4), 3.6, 9, 0.16, 0.14, 0.1, undefined, yaw); // headlamps on the wet road
      // Indicators: easing back into its lane after a shove, or hazards when it has had to stop
      const off = v.dir * LANE - v.d, stopped = v.v < 2;
      if (blink && (stopped || Math.abs(off) > 0.15)) for (const x of stopped ? [1, -1] : [Math.sign(off * -v.dir) || 1]) for (const z of [front, rear]) this.glow.put(X(x * (side + 0.2), z), 0.8, Z(x * (side + 0.2), z), 0.75, 0.75, 2.4, 0.9, 0.05, cam.quaternion);
    }
    for (let i = n; i < MOST; i++) bodies.setVisibleAt(i, false);
    this.wheels.count = wheels; this.wheels.instanceMatrix.needsUpdate = true; this.shade!.count = n; this.shade!.instanceMatrix.needsUpdate = true; this.glow.done();
  }
  dispose(): void {
    this.dead = true;
    if (this.bodies) { this.parent.remove(this.bodies); (this.bodies.material as THREE.Material).dispose(); this.bodies.dispose(); this.bodies = undefined; }
    for (const i of [this.wheels, this.shade, this.glow.mesh]) if (i) { this.parent.remove(i); i.geometry.dispose(); (i.material as THREE.Material).dispose(); i.dispose(); }
    this.kinds.length = 0; this.wheels = this.shade = undefined;
  }
}
