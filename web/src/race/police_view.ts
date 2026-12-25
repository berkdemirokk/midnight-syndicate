/** Draws the police: our own white saloon with a navy flank and a red and blue bar. No force's badge or lettering. All cars together cost four draws. */
import * as THREE from 'three';
import { loadCar, Car } from '../car/car';
import { box, flatten, thin } from './fleet_view';
import { shadows } from './world/traffic';
import type { Race } from './sim';

const MOST = 3, BASE = 'kante' as const;

export class PoliceView {
  private meshes: THREE.InstancedMesh[] = []; private dead = false; private t = 0;
  private readonly red = new THREE.MeshBasicMaterial({ toneMapped: false }); private readonly blue = new THREE.MeshBasicMaterial({ toneMapped: false });
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly up = new THREE.Vector3(0, 1, 0);
  constructor(private readonly parent: THREE.Object3D) { void this.load(); }
  private async load(): Promise<void> {
    const model = await loadCar(BASE, 'far'); if (this.dead) return;
    const car = new Car(model, { id: BASE, paint: 0xe9edf2 });
    // The flanks and the bar's foot, sized from the model itself
    const size = new THREE.Box3().setFromObject(car.body), w = size.max.x, len = size.max.z - size.min.z, roof = size.max.y;
    const trim = [box(0.04, 0.26, len * 0.6, w - 0.03, 0.55, 0, 0x14307a), box(0.04, 0.26, len * 0.6, 0.03 - w, 0.55, 0, 0x14307a), box(1.1, 0.07, 0.34, 0, roof + 0.03, 0.15, 0x0d0e10)];
    const shell = await thin(flatten(car, mesh => { const mt = mesh.material as THREE.MeshStandardMaterial; return mesh.name === 'paint' ? car.paint.color : mt.map ? new THREE.Color(0x55585e) : mt.color; }, trim), 3500); if (this.dead) return;
    const add = (g: THREE.BufferGeometry, mat: THREE.Material): THREE.InstancedMesh => { const i = new THREE.InstancedMesh(g, mat, MOST); i.count = 0; i.frustumCulled = false; this.parent.add(i); return i; };
    const shade = shadows(() => new THREE.Matrix4(), Array.from({ length: MOST }, () => ({ s: 0, d: 0, rot: 0, seed: 0 }))); shade.count = 0; this.parent.add(shade);
    this.meshes = [add(shell, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.3, metalness: 0.35, side: THREE.DoubleSide })),
      add(new THREE.BoxGeometry(0.46, 0.14, 0.26).translate(0.28, roof + 0.13, 0.15), this.red), add(new THREE.BoxGeometry(0.46, 0.14, 0.26).translate(-0.28, roof + 0.13, 0.15), this.blue), shade];
    car.paint.dispose(); car.rimMat.dispose(); car.tailMat.dispose();
  }
  update(race: Race, dt: number): void {
    const all = race.police?.cars; if (!all || !this.meshes.length) return;
    // Two quick flashes a side
    this.t += dt; const beat = (this.t * 2.2) % 1, flash = (beat % 0.25) < 0.16 ? 5 : 0.4; this.red.color.setRGB(1, 0.03, 0.02).multiplyScalar(beat < 0.5 ? flash : 0.4); this.blue.color.setRGB(0.04, 0.16, 1).multiplyScalar(beat < 0.5 ? 0.4 : flash);
    all.slice(0, MOST).forEach((c, i) => { this.m.compose(this.p.set(c.x, 0, c.z), this.q.setFromAxisAngle(this.up, c.h), this.one); for (const mesh of this.meshes) { mesh.setMatrixAt(i, this.m); mesh.count = i + 1; mesh.instanceMatrix.needsUpdate = true; } });
  }
  dispose(): void {
    this.dead = true; for (const i of this.meshes) { this.parent.remove(i); i.geometry.dispose(); (i.material as THREE.Material).dispose(); i.dispose(); }
    this.meshes = [];
  }
}
