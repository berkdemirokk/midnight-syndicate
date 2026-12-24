/** What a race looks like: cars, chase camera, lights that follow the player, effects. Reads the simulation, never writes it. */
import * as THREE from 'three';
import { Car, loadCar } from '../car/car';
import { FLEET, type CarId } from '../car/fleet';
import { Q, bloom, cam, r, scene, shadow, tier } from '../ctx';
import { Fx } from './fx';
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
  /** Nitro: a soft glow at the exhaust and two cones of flame, blue outside and white inside, pointing back. */
  private readonly flame = new THREE.Group(); private readonly halo = new THREE.Sprite(new THREE.SpriteMaterial({ color: 0x4a86ff, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0.55 }));
  private readonly jet = [0x3f7dff, 0xd8ecff].map((c, i) => { const m = new THREE.Mesh(new THREE.ConeGeometry(i ? 0.075 : 0.15, 1.25, 10, 1, true).translate(0, 0.5, 0).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: c, blending: THREE.AdditiveBlending, transparent: true, opacity: i ? 0.9 : 0.6, depthWrite: false, side: THREE.DoubleSide })); m.renderOrder = 3; this.flame.add(m); return m; });
  private readonly camPos = new THREE.Vector3(); private readonly look = new THREE.Vector3(); private camYaw = 0; private fov = 52;
  private fx!: Fx; private gLong = 0; private gLat = 0; private jolt = 0; private joltSide = 1; private lastHit = 0; private readonly buf = new THREE.Vector2();
  constructor(race: Race) { this.world = new World(race.track); this.moon.position.set(-6, 5, -7); this.halo.material.map = this.world.glow; this.flame.add(this.halo); this.fx = new Fx(this.world.glow, tier === 'phone'); }
  /** Takes over the shared scene for a new race. */
  async enter(race: Race, who: Entrant[]): Promise<void> {
    const models = await Promise.all(who.map(async e => [await loadCar(e.id, 'race'), await loadCar(e.id, 'far')] as const));
    scene.clear(); scene.environment = this.env; scene.environmentIntensity = 1.5; scene.background = null; scene.fog = new THREE.FogExp2(0x0c0b14, 0.0021); r.toneMappingExposure = 1.15; bloom.strength = 0.42;
    scene.add(this.world.group, this.hemi, this.moon, this.lampA, this.lampB, this.head, this.head.target, this.fx.group); this.fx.reset(race.cars.map((sim, i) => ({ sim, id: who[i].id }))); this.gLong = this.gLat = this.jolt = 0;
    this.views = race.cars.map((sim, i) => { const { id, paint } = who[i], root = new THREE.Group(), n = new Car(models[i][0], { id, paint }), f = new Car(models[i][1], { id, paint }); root.add(n, f, shadow()); scene.add(root); return { sim, near: n, far: f, root, lean: 0, pitch: 0, v: 0 }; });
    const d = FLEET[who[who.length - 1].id].dim; this.flame.position.set(0, 0.34, d.length - (d.axleF + d.axleR) / 2 + 0.2); this.views[this.views.length - 1].root.add(this.flame);
  }
  /** After a jump in simulation time: no camera swing. */
  settle(race: Race): void { this.camYaw = race.player.h; }
  // Rivals switch to the light model at 12 m from the camera: at race speed that is under half a second of screen time.
  frame(R: Race, dt: number): void {
    const me = R.player;
    for (const w of this.views) {
      const s = w.sim, d = Math.hypot(s.x - cam.position.x, s.z - cam.position.z), close = s === me || d < 12; w.near.visible = close; w.far.visible = !close; w.root.position.set(s.x, 0, s.z); w.root.rotation.y = s.h;
      const v = s.speed, ac = dt > 0 ? (v - w.v) / dt : 0; w.v = v; w.lean += (Math.max(-0.05, Math.min(0.05, -s.yaw * v * 0.0024)) - w.lean) * Math.min(1, dt * 7); w.pitch += (Math.max(-0.022, Math.min(0.018, ac * 0.0016)) - w.pitch) * Math.min(1, dt * 6);
      const c = close ? w.near : w.far; c.body.rotation.set(w.pitch, 0, w.lean); c.setWheels(s.roll, -s.steer * (0.42 - Math.min(0.32, v * 0.005)) - s.drift * s.steer * -0.35); c.setBrake(s.braking);
    }
    this.flame.visible = me.boosting; if (me.boosting) { const k = 0.85 + Math.random() * 0.35; this.jet[0].scale.set(1, 1, 0.9 * k); this.jet[1].scale.set(1, 1, 0.55 * k); this.halo.scale.setScalar(0.32 + Math.random() * 0.08); }
    // Camera follows the travel direction, so a drift shows the car's flank. It hangs back under throttle, closes in under
    // braking and leans its aim into the bend; it never shakes at cruise, only for a moment after a real knock.
    const v = me.speed, dir = v > 4 ? Math.atan2(-me.vx, -me.vz) : me.h, mix = me.h + Math.atan2(Math.sin(dir - me.h), Math.cos(dir - me.h)) * 0.65; this.camYaw += Math.atan2(Math.sin(mix - this.camYaw), Math.cos(mix - this.camYaw)) * Math.min(1, dt * 6.5);
    const ease = (from: number, to: number, rate: number): number => from + (to - from) * Math.min(1, dt * rate); this.gLong = ease(this.gLong, Math.max(-1.2, Math.min(1.2, me.longG)), 2.2); this.gLat = ease(this.gLat, Math.max(-1.5, Math.min(1.5, me.latG)), 2.5);
    if (me.hit > this.lastHit + 0.25) { this.jolt = Math.min(1, me.hit); this.joltSide = me.hitSide; } this.lastHit = me.hit; this.jolt = Math.max(0, this.jolt - dt * 3.2);
    const tall = innerHeight > innerWidth, back = (tall ? 7.6 : 5.7) + (me.boosting ? 0.7 : 0) + v * 0.007 + this.gLong * 0.55, high = (tall ? 2.7 : 1.95) - Math.min(0.22, v * 0.0028) + this.gLong * -0.08;
    const sy = Math.sin(this.camYaw), cy = Math.cos(this.camYaw); this.camPos.set(me.x + sy * back, high, me.z + cy * back);
    const n = R.track.near(this.camPos.x, this.camPos.z, me.idx), lim = 11.5; if (Math.abs(n.d) > lim) { const o = Math.abs(n.d) - lim, g = Math.sign(n.d); this.camPos.x += n.tz * g * o; this.camPos.z -= n.tx * g * o; }
    cam.position.copy(this.camPos); if (this.jolt > 0) { const j = this.jolt * this.jolt, w = Math.sin(performance.now() * 0.045) * j; cam.position.x += cy * this.joltSide * j * 0.12 + cy * w * 0.03; cam.position.z -= sy * this.joltSide * j * 0.12 + sy * w * 0.03; cam.position.y += w * 0.04; }
    const aim = this.gLat * 0.55; this.look.set(me.x - sy * 7 + cy * aim, 0.95, me.z - cy * 7 - sy * aim); cam.lookAt(this.look); cam.rotateZ(-this.gLat * 0.012);
    this.fov += ((tall ? 64 : 53) + v * 0.12 + (me.boosting ? 6 : 0) + Math.max(0, this.gLong) * 2 - this.fov) * Math.min(1, dt * 4); if (Math.abs(cam.fov - this.fov) > 0.02) { cam.fov = this.fov; cam.updateProjectionMatrix(); }
    this.world.cull(cam.position); r.getDrawingBufferSize(this.buf); this.fx.frame(dt, this.buf.y / (2 * Math.tan((cam.fov * Math.PI) / 360)), s => s === me || Math.hypot(s.x - me.x, s.z - me.z) < 45, me);
    // The two nearest lamps light the player's paint as they pass
    if (this.world.lamps.length) { let a = 0, b = 0, da = 1e9, db = 1e9; this.world.lamps.forEach((l, i) => { const e = (l.x - me.x) ** 2 + (l.z - me.z) ** 2; if (e < da) { db = da; b = a; da = e; a = i; } else if (e < db) { db = e; b = i; } }); this.lampA.position.copy(this.world.lamps[a]); this.lampB.position.copy(this.world.lamps[b]); }
    this.head.position.set(me.x - Math.sin(me.h) * 2.7, 0.75, me.z - Math.cos(me.h) * 2.7); this.head.target.position.set(me.x - Math.sin(me.h) * 26, -0.4, me.z - Math.cos(me.h) * 26); this.world.time.value += dt;
  }
  drawMirror(): void {
    const lod = this.views.map(w => [w, w.near.visible] as const); for (const [w] of lod) { w.far.visible = true; w.near.visible = false; const s = w.sim; w.far.setWheels(s.roll, 0); w.far.setBrake(s.braking); } this.world.cull(cam.position, 0.4); this.mirror.render(r, scene, cam, this.world, []); this.world.cull(cam.position); for (const [w, c] of lod) { w.near.visible = c; w.far.visible = !c; }
  }
}
