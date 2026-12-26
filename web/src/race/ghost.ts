/** The ghost as a car: your best time trial run, see-through, on the far-detail model. */
import * as THREE from 'three';
import { Car, loadCar } from '../car/car';
import type { CarId } from '../car/fleet';
import { ghostAt } from './modes';
import type { Race } from './sim';

export class GhostCar {
  private car?: Car; private dead = false; private roll = 0; private readonly a = { x: 0, z: 0, h: 0 }; private readonly b = { x: 0, z: 0, h: 0 };
  private readonly skin = new THREE.MeshBasicMaterial({ color: 0x8fd4ff, transparent: true, opacity: 0.34 });
  readonly ready: Promise<void>;
  constructor(private readonly parent: THREE.Object3D, id: CarId) {
    this.ready = loadCar(id, 'far').then(model => {
      if (this.dead) return; const car = (this.car = new Car(model, { id, join: false }));
      car.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) { m.material = this.skin; m.castShadow = m.receiveShadow = false; } });
      car.visible = false; parent.add(car);
    });
  }
  update(race: Race, dt: number): void {
    const g = race.ghost, car = this.car; if (!car) return;
    car.visible = !!g && race.clock >= 0 && race.clock < g.t && race.phase !== 'finish'; if (!g || !car.visible) return;
    const now = ghostAt(g, race.clock), soon = ghostAt(g, race.clock + 0.25), t = race.track, p = t.at(now.p, now.d, this.a), q = t.at(soon.p, soon.d, this.b), step = Math.hypot(q.x - p.x, q.z - p.z);
    car.position.set(p.x, 0, p.z); car.rotation.y = step > 0.5 ? Math.atan2(p.x - q.x, p.z - q.z) : p.h;
    this.roll += ((soon.p - now.p) * 4 * dt) / 0.372; car.setWheels(this.roll, 0);
    // It fades out where it would cover your own car
    this.skin.opacity = 0.34 * Math.max(0, Math.min(1, (Math.hypot(p.x - race.player.x, p.z - race.player.z) - 2.5) / 5));
  }
  /** Geometry belongs to the model cache and stays. */
  dispose(): void { this.dead = true; if (this.car) { this.parent.remove(this.car); this.car.paint.dispose(); this.car.rimMat.dispose(); this.car.tailMat.dispose(); } this.skin.dispose(); }
}
