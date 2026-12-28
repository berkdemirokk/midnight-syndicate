/** Draws the moving traffic in two draws: bodies with their lamps and the turning wheels as one batch, then all halos and shadows.
 *  Both stay out of the road's mirror: the draws are worth more than a passing van's reflection. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { cam } from '../ctx';
import { Glows, box, tinted } from './fleet_view';
import { LANE } from './traffic';
import { vehicle, type Kind as Vehicle, type Part } from './world/vehicle';
import type { Country } from './place';
import type { Race } from './sim';

/** What each `kind` of traffic.ts looks like in a country. The two bigger ones stay as long as a van: the crash box there is fixed. */
const FLEETS: Record<Country, [Vehicle, number][]> = { tr: [['taxi', 0xd89c10], ['van', 0x6c7076], ['minibus', 0x8f9aa6]], jp: [['taxi', 0x0d3a26], ['van', 0x9aa0a6], ['van', 0x20304a]], it: [['taxi', 0xb8bab6], ['van', 0x6c7076], ['van', 0x5a1f1c]] }, MOST = 7;
/** Farthest a vehicle is drawn, metres. */
const SEEN = 130;
interface Kind { id: number; hubs: THREE.Vector3[]; half: number; wide: number; }

/** A tyre with a pale rim and five spokes, radius 1, axle along x: the spokes show it turning. */
const wheel = (): THREE.BufferGeometry => {
  const tube = (r: number, w: number, c: number): THREE.BufferGeometry => tinted(new THREE.CylinderGeometry(r, r, w, 12).rotateZ(Math.PI / 2), new THREE.Color(c));
  return mergeGeometries([tube(1, 0.7, 0x0b0b0d), tube(0.62, 0.72, 0x23252a), tube(0.16, 0.8, 0x9a9ea6), ...Array.from({ length: 5 }, (_, i) => box(0.76, 0.12, 1.16, 0, 0, 0, 0x8a8e96).scale(1, 1, 0.5).translate(0, 0, 0.3).rotateX((i * Math.PI * 2) / 5))])!;
};

export class TrafficView {
  private readonly kinds: Kind[] = []; private bodies?: THREE.BatchedMesh; private readonly glow = new Glows(MOST * 8); private dead = false; private t = 0;
  private readonly m = new THREE.Matrix4(); private readonly w = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly s = new THREE.Vector3(); private readonly up = new THREE.Vector3(0, 1, 0); private readonly axle = new THREE.Vector3(1, 0, 0); private readonly fwd = new THREE.Vector3();
  private readonly turned = new Map<object, number>();
  readonly ready: Promise<void>;
  constructor(private readonly parent: THREE.Object3D, private readonly land: Country) { cam.layers.enable(1); this.glow.mesh.layers.set(1); parent.add(this.glow.mesh); this.ready = this.load(); } // layer 1: seen by the race camera only
  private async load(): Promise<void> {
    await null; if (this.dead) return; // built in code; one tick later, as a loaded model would arrive
    const skin = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.3, metalness: 0.2 });
    // A colour past 1 is a lit lamp, part of the same draw
    skin.onBeforeCompile = sh => { sh.fragmentShader = sh.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n if (max(vColor.r, vColor.g) > 1.0) { totalEmissiveRadiance = vColor.rgb; diffuseColor.rgb = vec3(0.0); } else totalEmissiveRadiance += vColor.rgb * 0.1 + 0.006; // the street\'s own light: without it dark paint is a black hole'); };
    const lit: Record<string, THREE.Color> = { LightFront: new THREE.Color(1.05, 0.96, 0.8), LightRear: new THREE.Color(1.1, 0.03, 0.02), Sign: new THREE.Color(1.3, 0.85, 0.25) };
    const geometry = (part: Part, paint: THREE.Color): THREE.BufferGeometry => {
      const g = new THREE.BufferGeometry(), col = part.c.flatMap(c => (lit[part.name] ?? (part.name === 'Paint' ? new THREE.Color(c[0] * paint.r, c[1] * paint.g, c[2] * paint.b) : new THREE.Color(c[0], c[1], c[2]))).toArray());
      g.setAttribute('position', new THREE.Float32BufferAttribute(part.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(part.n, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setIndex(part.i); return g.toNonIndexed();
    };
    const parts = FLEETS[this.land].map(([k, colour]) => { const b = vehicle(k, true, this.land), paint = new THREE.Color(colour); return { whole: mergeGeometries(b.parts.map(p => geometry(p, paint)))!, hubs: b.wheels, half: b.half, wide: b.wide }; });
    const tyre = wheel(), bodies = new THREE.BatchedMesh(MOST * 5, parts.reduce((n, p) => n + p.whole.getAttribute('position').count, tyre.getAttribute('position').count), 0, skin);
    for (const [kind, { whole, hubs, half, wide }] of parts.entries()) { this.kinds[kind] = { id: bodies.addGeometry(whole), hubs, half, wide }; whole.dispose(); }
    for (let i = 0; i < MOST; i++) bodies.setVisibleAt(bodies.addInstance(this.kinds[0].id), false);
    const spare = bodies.addGeometry(tyre); tyre.dispose(); for (let i = 0; i < MOST * 4; i++) bodies.setVisibleAt(bodies.addInstance(spare), false); // ids after the bodies
    bodies.frustumCulled = false; bodies.layers.set(1); this.parent.add((this.bodies = bodies));
  }
  update(race: Race, dt: number): void {
    const all = race.traffic?.cars, bodies = this.bodies; if (!all || !bodies) return;
    cam.getWorldDirection(this.fwd); this.t += dt; const blink = this.t % 0.7 < 0.38; let n = 0, wheels = 0;
    for (const v of all) {
      const roll = (this.turned.get(v) ?? 0) + v.v * dt; this.turned.set(v, roll);
      const dx = v.x - cam.position.x, dz = v.z - cam.position.z; if (n >= MOST || dx * dx + dz * dz > SEEN * SEEN || dx * this.fwd.x + dz * this.fwd.z < -8) continue;
      const k = this.kinds[v.kind], yaw = v.h + Math.PI; // the models face +Z
      this.m.compose(this.p.set(v.x, 0, v.z), this.q.setFromAxisAngle(this.up, yaw), this.one);
      bodies.setGeometryIdAt(n, k.id); bodies.setMatrixAt(n, this.m); bodies.setVisibleAt(n, true);
      if (dx * dx + dz * dz < 60 * 60) for (const h of k.hubs) { const id = MOST + wheels++; bodies.setMatrixAt(id, this.w.compose(this.p.copy(h), this.q.setFromAxisAngle(this.axle, roll / h.y), this.s.set(0.34, h.y, h.y)).premultiply(this.m)); bodies.setVisibleAt(id, true); }
      this.glow.shade(v.x, v.z, k.wide * 2.5, k.half * 2.3, yaw); n++;
      // Where a point of the vehicle is: x to its left as modelled, z towards its nose
      const c = Math.cos(yaw), s = Math.sin(yaw), X = (x: number, z: number): number => v.x + c * x + s * z, Z = (x: number, z: number): number => v.z - s * x + c * z;
      const front = k.half - 0.05, rear = -k.half + 0.05, side = k.wide - 0.3, near = dx * s + dz * c < 0; // near: its nose is towards the lens
      for (const x of [side, -side]) { if (near) this.glow.put(X(x, front + 0.15), 0.72, Z(x, front + 0.15), 0.4, 0.3, 0.07, 0.065, 0.05, cam.quaternion); else this.glow.put(X(x, rear - 0.15), 0.85, Z(x, rear - 0.15), 0.7, 0.45, 0.4, 0.01, 0.005, cam.quaternion); }
      this.glow.put(X(0, front + 4), 0.05, Z(0, front + 4), 3.6, 9, 0.16, 0.14, 0.1, undefined, yaw); // headlamps on the wet road
      // Indicators: easing back into its lane after a shove, or hazards when it has had to stop
      const off = v.dir * LANE - v.d, stopped = v.v < 2;
      if (blink && (stopped || Math.abs(off) > 0.15)) for (const x of stopped ? [1, -1] : [Math.sign(off * -v.dir) || 1]) for (const z of [front, rear]) this.glow.put(X(x * (side + 0.2), z), 0.8, Z(x * (side + 0.2), z), 0.75, 0.75, 2.4, 0.9, 0.05, cam.quaternion);
    }
    for (let i = n; i < MOST; i++) bodies.setVisibleAt(i, false);
    for (let i = MOST + wheels; i < MOST * 5; i++) bodies.setVisibleAt(i, false);
    this.glow.done();
  }
  dispose(): void {
    this.dead = true;
    if (this.bodies) { this.parent.remove(this.bodies); (this.bodies.material as THREE.Material).dispose(); this.bodies.dispose(); this.bodies = undefined; }
    const g = this.glow.mesh; this.parent.remove(g); g.geometry.dispose(); (g.material as THREE.Material).dispose(); g.dispose();
    this.kinds.length = 0;
  }
}
