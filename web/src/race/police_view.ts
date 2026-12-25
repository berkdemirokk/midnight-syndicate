/** Draws the police: our own white saloon with a navy flank and a red and blue bar, and the light it throws on the road and the house fronts.
 *  No force's badge or lettering. All cars together cost five draws and one lamp. */
import * as THREE from 'three';
import { loadCar, Car } from '../car/car';
import { cam } from '../ctx';
import { placeAt } from '../audio/city';
import { PLACES } from './place';
import { Glows, box, flatten, thin } from './fleet_view';
import { shadows } from './world/traffic';
import type { Race } from './sim';

/** Three on the hunt and two across the road. */
const MOST = 5, BASE = 'kante' as const;
/** How far the house fronts stand from the middle of the road, metres. */
const WALL = 12.6;

export class PoliceView {
  private meshes: THREE.InstancedMesh[] = []; private dead = false; private t = 0; private roof = 1.3;
  private readonly red = new THREE.MeshBasicMaterial({ toneMapped: false }); private readonly blue = new THREE.MeshBasicMaterial({ toneMapped: false });
  private readonly glow = new Glows(MOST * 6);
  /** made at once, so the race's shaders are built knowing about it */
  private readonly lamp = new THREE.PointLight(0x2050ff, 0, 24, 1.6);
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly up = new THREE.Vector3(0, 1, 0);
  private readonly spot = { x: 0, z: 0, h: 0 };
  constructor(private readonly parent: THREE.Object3D) { parent.add(this.lamp, this.glow.mesh); void this.load(); }
  private async load(): Promise<void> {
    const model = await loadCar(BASE, 'far'); if (this.dead) return;
    const car = new Car(model, { id: BASE, paint: 0xe9edf2 });
    // The flanks and the bar's foot, sized from the model itself
    const size = new THREE.Box3().setFromObject(car.body), w = size.max.x, len = size.max.z - size.min.z, roof = (this.roof = size.max.y);
    const trim = [box(0.04, 0.26, len * 0.6, w - 0.03, 0.55, 0, 0x14307a), box(0.04, 0.26, len * 0.6, 0.03 - w, 0.55, 0, 0x14307a), box(1, 0.06, 0.3, 0, roof + 0.03, 0.15, 0x0d0e10)];
    const shell = await thin(flatten(car, mesh => { const mt = mesh.material as THREE.MeshStandardMaterial; return mesh.name === 'paint' ? car.paint.color : mt.map ? new THREE.Color(0x55585e) : mt.color; }, trim), 6000); if (this.dead) return;
    const add = (g: THREE.BufferGeometry, mat: THREE.Material): THREE.InstancedMesh => { const i = new THREE.InstancedMesh(g, mat, MOST); i.count = 0; i.frustumCulled = false; this.parent.add(i); return i; };
    const shade = shadows(() => new THREE.Matrix4(), Array.from({ length: MOST }, () => ({ s: 0, d: 0, rot: 0, seed: 0 }))); shade.count = 0; this.parent.add(shade);
    this.meshes = [add(shell, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.3, metalness: 0.35, side: THREE.DoubleSide })),
      add(new THREE.BoxGeometry(0.4, 0.11, 0.24).translate(0.26, roof + 0.11, 0.15), this.red), add(new THREE.BoxGeometry(0.4, 0.11, 0.24).translate(-0.26, roof + 0.11, 0.15), this.blue), shade];
    car.paint.dispose(); car.rimMat.dispose(); car.tailMat.dispose();
  }
  update(race: Race, dt: number): void {
    const police = race.police; if (!police || !this.meshes.length) return;
    // Two quick flashes a side
    this.t += dt; const beat = (this.t * 2.2) % 1, on = beat % 0.25 < 0.17 ? 1 : 0.25, r = beat < 0.5 ? on : 0.06, b = beat < 0.5 ? 0.06 : on;
    this.red.color.setRGB(1, 0.03, 0.02).multiplyScalar(0.3 + 3 * r); this.blue.color.setRGB(0.04, 0.16, 1).multiplyScalar(0.3 + 3 * b);
    const all = [...police.cars, ...police.block].slice(0, MOST), t = race.track, sea = PLACES[t.place].sea, me = race.player; let near = 1e9;
    all.forEach((c, i) => {
      // One that would sit on the lens is left out of the picture: its light on the street says where it is
      const lens = Math.hypot(c.x - cam.position.x, c.z - cam.position.z) < 4.8;
      this.m.compose(this.p.set(c.x, lens ? -50 : 0, c.z), this.q.setFromAxisAngle(this.up, c.h), this.one); for (const mesh of this.meshes) mesh.setMatrixAt(i, this.m);
      // the two sides of the bar alternate from car to car
      const R = i % 2 ? b : r, B = i % 2 ? r : b, cr = R * 1.0 + B * 0.02, cg = R * 0.02 + B * 0.1, cb = R * 0.02 + B * 1.0;
      this.glow.put(c.x, 0.06, c.z, 13, 13, cr * 0.26, cg * 0.26, cb * 0.26);
      for (const side of [-1, 1]) {
        if (side < 0 && placeAt(c.s, t.length, sea).left < 0.5) continue; // open water has no wall to catch it
        const w = t.at(c.s, side * WALL, this.spot); this.q.setFromAxisAngle(this.up, w.h + Math.PI / 2); this.glow.put(w.x, 3.2, w.z, 17, 8, cr * 0.28, cg * 0.28, cb * 0.28, this.q);
      }
      if (!lens) this.glow.put(c.x, this.roof + 0.2, c.z, 2.6, 1.3, cr * 0.3, cg * 0.3, cb * 0.3, cam.quaternion);
      const far = Math.hypot(c.x - me.x, c.z - me.z); if (far < near) { near = far; this.lamp.position.set(c.x, 2.2, c.z); }
    });
    for (const mesh of this.meshes) { mesh.count = all.length; mesh.instanceMatrix.needsUpdate = true; }
    this.lamp.color.setRGB(r + 0.02, 0.05, b + 0.02); this.lamp.intensity = near < 60 ? 28 : 0; this.glow.done();
  }
  dispose(): void {
    this.dead = true; this.parent.remove(this.lamp); for (const i of [...this.meshes, this.glow.mesh]) { this.parent.remove(i); i.geometry.dispose(); (i.material as THREE.Material).dispose(); i.dispose(); }
    this.meshes = [];
  }
}
