/** What a race looks like: cars, chase camera, lights that follow the player, effects. Reads the simulation, never writes it. */
import * as THREE from 'three';
import { Car, loadCar } from '../car/car';
import { FLEET, type CarId } from '../car/fleet';
import { Q, bloom, cam, r, scene, shadow } from '../ctx';
import type { CarSim, Race } from './sim';
import { Mirror, World } from './world';

export interface Entrant { id: CarId; paint: string; } // same order as Race.cars, the player last
type View = { sim: CarSim; near: Car; far: Car; root: THREE.Group; lean: number; pitch: number; v: number };
const makeNight = (): THREE.Texture => { const s = new THREE.Scene(); s.background = new THREE.Color(0x070a16); const add = (w: number, h: number, p: [number, number, number], c: number, k: number): void => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(0, 0, 0); s.add(m); };
  for (let i = -4; i <= 4; i++) { add(1.5, 1.8, [10, 1.6, i * 3], 0xff9838, 3.2); add(1, 1.3, [10, 5, i * 3 + 1], 0xffa850, 1.1); add(0.5, 0.5, [-7, 5, i * 5], 0xffb060, 9); add(0.5, 0.5, [7, 7, i * 5 + 2], 0xffb060, 9); } add(30, 3, [-16, 1.2, 0], 0x25407a, 0.9); add(20, 9, [0, 14, 0], 0x1a2550, 0.8);
  const f = new THREE.Mesh(new THREE.CircleGeometry(30, 24), new THREE.MeshBasicMaterial({ color: 0x0b0906 })); f.rotation.x = -Math.PI / 2; f.position.y = -1; s.add(f); const g = new THREE.PMREMGenerator(r), t = g.fromScene(s, 0.02).texture; g.dispose(); return t; };

export class RaceView {
  readonly world: World; private readonly mirror = new Mirror(Q.mirror); private readonly env = makeNight(); private views: View[] = [];
  private readonly lampA = new THREE.PointLight(0xffa552, 24, 22, 1.7); private readonly lampB = this.lampA.clone(); private readonly head = new THREE.SpotLight(0xe6eeff, 11, 75, 0.42, 0.7, 0.5);
  private readonly hemi = new THREE.HemisphereLight(0x32406a, 0x2a1a10, 1.1); private readonly moon = new THREE.DirectionalLight(0x7d92cc, 0.35);
  private readonly flame = new THREE.Sprite(new THREE.SpriteMaterial({ color: 0x6aa8ff, blending: THREE.AdditiveBlending, depthWrite: false }));
  private readonly camPos = new THREE.Vector3(); private readonly look = new THREE.Vector3(); private camYaw = 0; private fov = 52;
  constructor(race: Race) { this.world = new World(race.track); this.moon.position.set(-6, 5, -7); this.flame.material.map = this.world.glow; }
  /** Takes over the shared scene for a new race. */
  async enter(race: Race, who: Entrant[]): Promise<void> {
    const models = await Promise.all(who.map(async e => [await loadCar(e.id, 'race'), await loadCar(e.id, 'far')] as const));
    scene.clear(); scene.environment = this.env; scene.environmentIntensity = 1.5; scene.background = null; scene.fog = new THREE.FogExp2(0x0c0b14, 0.0021); r.toneMappingExposure = 1.15; bloom.strength = 0.42;
    scene.add(this.world.group, this.hemi, this.moon, this.lampA, this.lampB, this.head, this.head.target);
    this.views = race.cars.map((sim, i) => { const { id, paint } = who[i], root = new THREE.Group(), n = new Car(models[i][0], { id, paint }), f = new Car(models[i][1], { id, paint }); root.add(n, f, shadow()); scene.add(root); return { sim, near: n, far: f, root, lean: 0, pitch: 0, v: 0 }; });
    const d = FLEET[who[who.length - 1].id].dim; this.flame.position.set(0, 0.34, d.length - (d.axleF + d.axleR) / 2 + 0.2); this.views[this.views.length - 1].root.add(this.flame);
  }
  /** After a jump in simulation time: no camera swing. */
  settle(race: Race): void { this.camYaw = race.player.h; }
  frame(R: Race, dt: number): void {
    const me = R.player;
    for (const w of this.views) {
      const s = w.sim, d = Math.hypot(s.x - cam.position.x, s.z - cam.position.z), close = s === me || d < 20; w.near.visible = close; w.far.visible = !close; w.root.position.set(s.x, 0, s.z); w.root.rotation.y = s.h;
      const v = s.speed, ac = dt > 0 ? (v - w.v) / dt : 0; w.v = v; w.lean += (Math.max(-0.05, Math.min(0.05, -s.yaw * v * 0.0024)) - w.lean) * Math.min(1, dt * 7); w.pitch += (Math.max(-0.022, Math.min(0.018, ac * 0.0016)) - w.pitch) * Math.min(1, dt * 6);
      const c = close ? w.near : w.far; c.body.rotation.set(w.pitch, 0, w.lean); c.setWheels(s.roll, -s.steer * (0.42 - Math.min(0.32, v * 0.005)) - s.drift * s.steer * -0.35); c.setBrake(s.braking);
    }
    this.flame.visible = me.boosting; if (me.boosting) { const k = 0.55 + Math.random() * 0.3; this.flame.scale.set(k, k * 0.75, 1); }
    // Camera follows the travel direction, so a drift shows the car's flank
    const v = me.speed, dir = v > 4 ? Math.atan2(-me.vx, -me.vz) : me.h, mix = me.h + Math.atan2(Math.sin(dir - me.h), Math.cos(dir - me.h)) * 0.65; this.camYaw += Math.atan2(Math.sin(mix - this.camYaw), Math.cos(mix - this.camYaw)) * Math.min(1, dt * 6.5);
    const tall = innerHeight > innerWidth, back = (tall ? 7.6 : 5.7) + (me.boosting ? 0.7 : 0) + v * 0.007, high = tall ? 2.7 : 1.95; this.camPos.set(me.x + Math.sin(this.camYaw) * back, high, me.z + Math.cos(this.camYaw) * back); const n = R.track.near(this.camPos.x, this.camPos.z, me.idx), lim = 11.5; if (Math.abs(n.d) > lim) { const o = Math.abs(n.d) - lim, g = Math.sign(n.d); this.camPos.x += n.tz * g * o; this.camPos.z -= n.tx * g * o; }
    cam.position.copy(this.camPos); if (me.hit > 0.2) cam.position.y += Math.sin(performance.now() * 0.06) * me.hit * 0.035; this.look.set(me.x - Math.sin(this.camYaw) * 7, 0.95, me.z - Math.cos(this.camYaw) * 7); cam.lookAt(this.look);
    this.fov += ((tall ? 64 : 53) + v * 0.12 + (me.boosting ? 6 : 0) - this.fov) * Math.min(1, dt * 4); if (Math.abs(cam.fov - this.fov) > 0.02) { cam.fov = this.fov; cam.updateProjectionMatrix(); }
    // The two nearest lamps light the player's paint as they pass
    if (this.world.lamps.length) { let a = 0, b = 0, da = 1e9, db = 1e9; this.world.lamps.forEach((l, i) => { const e = (l.x - me.x) ** 2 + (l.z - me.z) ** 2; if (e < da) { db = da; b = a; da = e; a = i; } else if (e < db) { db = e; b = i; } }); this.lampA.position.copy(this.world.lamps[a]); this.lampB.position.copy(this.world.lamps[b]); }
    this.head.position.set(me.x - Math.sin(me.h) * 2.7, 0.75, me.z - Math.cos(me.h) * 2.7); this.head.target.position.set(me.x - Math.sin(me.h) * 26, -0.4, me.z - Math.cos(me.h) * 26); this.world.time.value += dt;
  }
  drawMirror(): void {
    const lod = this.views.map(w => [w, w.near.visible] as const); for (const [w] of lod) { w.far.visible = true; w.near.visible = false; const s = w.sim; w.far.setWheels(s.roll, 0); w.far.setBrake(s.braking); } this.mirror.render(r, scene, cam, this.world, []); for (const [w, c] of lod) { w.near.visible = c; w.far.visible = !c; }
  }
}
