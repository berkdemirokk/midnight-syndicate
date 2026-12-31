/** What a race looks like: cars, chase camera, lights that follow the player, effects. Reads the simulation, never writes it. */
import { seen } from './world/hills';
import { GhostCar } from './ghost';
import type { Director } from './replay';
import { PoliceView } from './police_view';
import { BANK, RampView } from './ramp_view';
import { ROLLS, launch, type RampKind } from './ramps';
import { between } from './bypass';
import { SmashView } from './smash_view';
import { TrafficView } from './traffic_view';
import type { Look } from '../career';
import * as THREE from 'three';
import { BARS, Car, loadCar } from '../car/car';
import { Damage } from '../car/damage';
import { seeded } from './world/kit';
import { carGlow, type Glow } from '../car/glow';
import { streetLamps, streetRain, streetTime } from '../car/paint';
import { FLEET, type CarId } from '../car/fleet';
import { Q, bloom, cam, fx as post, high, look, q, r, scene, shadow, test, tier, touch } from '../ctx';
import { demo } from './demo';
import { settings } from '../screens/settings';
import { fittings } from './fittings';
import { Fx, fxCar, type FxCar } from './fx';
import { DRAG, ROAD, type CarSim, type Near, type Race } from './sim'; import { PLACES, tunnelAt } from './place';
import type { Time } from './place';
import { Mirror, World } from './world';
import { raceEnv, sunShadow } from '../env';
import { hr, sunAt } from './world/hour';

export interface Entrant { id: CarId; paint: string; look?: Look; } // same order as Race.cars, the player last
/** Colour of the pieces by kind: cone, barrier, crate, board. */
const SMASHED = [0xe8641c, 0xd02010, 0x8a5a24, 0xf0a010];
type Spring = { x: number; v: number };
type View = { sim: CarSim; near: Car; far: Car; root: THREE.Group; wheels: THREE.Object3D[][]; fx: FxCar; roll: Spring; pitch: Spring; bump: Spring; spun: number; close: boolean; cast?: ReturnType<typeof sunShadow>; under: THREE.Mesh; coat: THREE.MeshPhysicalMaterial[]; glow?: Glow; cost: number; reach: number; gap: number; held: number; /** nose up, and the height a frame ago */ nose: number; was: number; landed: number; /** so far off that the mirror's stand-in will do */ tiny: boolean; damage: Damage; /** the frame before, to tell a blow and where it came from */ knock: { hit: number; vx: number; vz: number; spin: number; landed: number; rubbed: number; fume: number }; halfW: number; nz: number; tz: number; /** the ramp it is on or flew off: its kind, which way it rolls and how high it rises; t, hang: seconds into the flight and its length (0: not flying) */ jump: { kind: RampKind; side: number; high: number; t: number; hang: number } };
const spring = (): Spring => ({ x: 0, v: 0 });
/** Damped spring towards a target, stepped finely enough to stay stable on a slow frame. */
const pull = (s: Spring, to: number, k: number, c: number, dt: number): number => { for (let t = dt; t > 0; t -= 1 / 90) { const h = Math.min(t, 1 / 90); s.v += ((to - s.x) * k - s.v * c) * h; s.x += s.v * h; } return s.x; };
const clamp = (v: number, a: number, b: number): number => Math.max(a, Math.min(b, v));
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
const mix_ = (a: number, b: number, t: number): number => a + (b - a) * t;
const smooth = (t: number): number => { const k = clamp(t, 0, 1); return k * k * (3 - 2 * k); };
const ease = (rate: number, dt: number): number => 1 - Math.exp(-rate * dt);
/** Triangles a model draws: what is shown of it, and with a frustum only the meshes the renderer would not cull. The model's own visibility is not asked. */
const drawn = (o: THREE.Object3D, f?: THREE.Frustum): number => { let n = 0; for (const c of o.children) { if (!c.visible) continue; const m = c as THREE.Mesh; if (m.isMesh && (!f || !m.frustumCulled || f.intersectsObject(m))) n += (m.geometry.index?.count ?? m.geometry.getAttribute('position').count) / 3; n += drawn(c, f); } return n; };
/** Triangles a whole frame may hold, mirror and post passes included, and the shares of it under which a rival may take its race model or keep it. */
const BUDGET = tier === 'phone' ? 450e3 : 900e3, TAKE = 0.95, KEEP = 0.975, HOLD = 0.4;
/** Metres beyond which a rival is drawn by its stand-in: there it is under twenty points wide. Four less to come back. */
const TINY = 42;
/** Camera stays this far inside the lamp posts and barriers, metres from the centre line. */
const LIMIT = 7.8;
/** How long the lens stays on a car just taken down, in race seconds; the race runs slowly meanwhile. */
const STRIKE = 0.6;
/** Shares of a wide screen the player's car keeps between, from behind: [least, most]. The far camera is the player's own choice, so it has its own. */
const SHARE = { chase: [0.175, 0.194], far: [0.138, 0.15] } as const;
/** The drag strip's ends: a chequered band across the road and a chequered banner over it on two posts, seen from the line. Four draws, a small canvas. */
const stripLine = (race: Race, s: number): THREE.Group => {
  const c = document.createElement('canvas'); c.width = 64; c.height = 8; const g = c.getContext('2d')!;
  for (let x = 0; x < 16; x++) for (let y = 0; y < 2; y++) { g.fillStyle = (x + y) % 2 ? '#111' : '#eee'; g.fillRect(x * 4, y * 4, 4, 4); }
  const tex = new THREE.CanvasTexture(c); tex.magFilter = THREE.NearestFilter; tex.colorSpace = THREE.SRGBColorSpace;
  const root = new THREE.Group(), p = race.track.at(s, 0), w = ROAD + 1.6;
  const band = new THREE.Mesh(new THREE.PlaneGeometry(ROAD, ROAD / 8), new THREE.MeshBasicMaterial({ map: tex, transparent: true, opacity: 0.85, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }));
  band.rotation.x = -Math.PI / 2; band.position.y = 0.03; band.renderOrder = 1;
  const banner = new THREE.Mesh(new THREE.PlaneGeometry(w, w / 8), new THREE.MeshBasicMaterial({ map: tex, side: THREE.DoubleSide, color: 0xbbbbbb })); banner.position.y = 5.6;
  const post = new THREE.BoxGeometry(0.22, 6.3, 0.22), steel = new THREE.MeshStandardMaterial({ color: 0x2a2c30, roughness: 0.5, metalness: 0.6 });
  for (const x of [-w / 2, w / 2]) { const m = new THREE.Mesh(post, steel); m.position.set(x, 3.15, 0); root.add(m); }
  root.add(band, banner); root.position.set(p.x, 0, p.z); root.rotation.y = p.h; return root;
};
export class RaceView {
  readonly world: World; private readonly mirror = new Mirror(Q.mirror); private readonly env: THREE.WebGLRenderTarget; private views: View[] = []; private extras: { ready?: Promise<void>; update(R: Race, dt: number): void; dispose(): void }[] = []; private list: FxCar[] = [];
  private readonly lampA = new THREE.PointLight(0xffa552, 24, 22, 1.7); private readonly lampB = this.lampA.clone(); private readonly head = new THREE.SpotLight(0xe6eeff, 11, 75, 0.42, 0.7, 0.5);
  private readonly hemi = new THREE.HemisphereLight(0x32406a, 0x2a1a10, 1.1); private readonly moon = new THREE.DirectionalLight(0x7d92cc, 0.35);
  private readonly burner = new THREE.PointLight(0x4d86ff, 0, 11, 1.6); // nitro on the road and the bumper
  private readonly fx: Fx;
  readonly calm = matchMedia('(prefers-reduced-motion: reduce)').matches || q.has('reduced');
  private readonly aim = new THREE.Vector3(); private readonly fwd = new THREE.Vector3(); private readonly near: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 }; private readonly edge: [number, number, number] = [0, 0, 0];
  private camYaw = 0; private fov = 52; private lag = 0; private side = 0; private doneAt = 0; private into = 0; private lift = 0; private t = 0;
  private readonly punch = spring(); private readonly dice = seeded(23); private shake = 0; private boosted = false; private hit = 0; private seenSkill = 0; private seenDrift = 0;
  /** while a replay plays: who picks the shots */
  director?: Director; private directed = false;
  /** how far the camera has followed the car off the road */
  private hop = 0; /** 0 to 1: how far into the lower, wider look of a long jump */
  private flying = 0; private seenBurst = 0;
  /** Seconds into the finish moment, 0 outside it. Driven by the frame loop in real time. */
  moment = 0; private shown = false;
  /** Where the bonnet camera sits, in body space: just above the metal, so nothing of the inside is in view. */
  private readonly hood = new THREE.Vector3(); private readonly box = new THREE.Box3(); private readonly at = new THREE.Vector3();
  private chased = false; private ids: CarId[] = []; private gridAt = 0; private introFor = 0; private skip = 0; private lean = 0; private push = 0;
  /** A tap during the run along the grid cuts to the driver's seat; the countdown is the simulation's and goes on. */
  private readonly tap = (): void => { if (this.introFor) this.skip ||= 1e-3; }; private orbit = 0; private shade = 1;
  /** Triangles of the last frames besides the rivals' race models, the most of the last four as the mirror is drawn only every two or three; what those race models added; frames to wait after a jump before counting. */
  private rest = NaN; private readonly seen: number[] = []; private spent = 0; private blind = 2; private readonly was = new THREE.Vector3(0, -1e6, 0); private readonly frustum = new THREE.Frustum(); private readonly pv = new THREE.Matrix4(); private readonly ball = new THREE.Sphere(); private readonly order: View[] = [];
  constructor(race: Race, readonly time: Time, readonly rain = false, readonly snow = false) {
    addEventListener('pointerdown', this.tap); addEventListener('keydown', this.tap);
    this.world = new World(race.track.base, time, rain, snow, race.track.reverse); /* the town is laid out along the forward road, whichever way the race runs */ this.env = raceEnv(); this.fx = new Fx(tier === 'phone'); this.moon.position.set(-6, 5, -7);
    if (!hr.sun) return;
    // By day the moon is the sun and the lamps are out or only just lit. Intensities are pi times the street shaders' own light
    const top = Math.max(...hr.col); this.moon.position.set(...hr.dir).multiplyScalar(10); this.moon.color.setRGB(...(hr.col.map(v => v / top) as [number, number, number])); this.moon.intensity = top * Math.PI;
    this.hemi.color.setRGB(...hr.sky); this.hemi.groundColor.setRGB(...hr.ground); this.hemi.intensity = 0.9;
    this.lampA.intensity = this.lampB.intensity = 24 * hr.lamp * 0.3;
  }
  /** Frees the city's memory before another place or hour is built. */
  dispose(): void {
    removeEventListener('pointerdown', this.tap); removeEventListener('keydown', this.tap); this.leave(); for (const g of [this.world.group, this.fx.group]) g.traverse(o => { const m = o as THREE.Mesh; if (!m.geometry) return; m.geometry.dispose(); for (const k of [m.material].flat()) { for (const u of [...Object.values(k), ...Object.values((k as THREE.ShaderMaterial).uniforms ?? {}).map(x => x.value)]) if (u instanceof THREE.Texture) u.dispose(); k.dispose(); } if (o instanceof THREE.InstancedMesh) o.dispose(); });
    this.mirror.target.dispose(); this.env.dispose();
  }
  /** Frees what belongs to one race: mirror stand-ins, shadows and the cars' own materials and wheel bones. */
  private leave(): void { this.blind = 2; this.seen.length = 0; this.mirror.clear(); for (const e of this.extras) e.dispose(); this.extras = []; for (const { under, glow, near, far } of this.views) { for (const m of glow ? [under, glow.mesh] : [under]) { m.geometry.dispose(); (m.material as THREE.Material).dispose(); } near.dispose(); far.dispose(); } this.views = []; }
  /** Takes over the shared scene for a new race. */
  async enter(race: Race, who: Entrant[]): Promise<void> {
    await this.world.ready; // the city is whole before the first picture, not a hitch three frames in
    this.ids = who.map(e => e.id); const models = await Promise.all(who.map(async e => [await loadCar(e.id, 'race'), await loadCar(e.id, 'far')] as const));
    for (const [near, far] of models) { const p = near.body.get('plate'); if (p) far.body.set('plate', p); } // the far bodies are baked without a plate: a rival a few lengths ahead showed an empty black recess
    streetRain.value = this.rain ? 1 : this.snow ? 0.4 : 0; scene.clear(); scene.environment = this.env.texture; scene.environmentIntensity = hr.sun ? 0.85 : 1.5; scene.background = null; scene.fog = new THREE.FogExp2(hr.fog, hr.sun ? hr.hz * 1.1 : 0.0021); r.toneMappingExposure = hr.exposure; bloom.strength = hr.bloom;
    scene.add(this.world.group, this.hemi, this.moon, this.lampA, this.lampB, this.head, this.head.target, this.burner, this.fx.group);
    if (race.mode === 'drag') for (const at of [0, DRAG]) scene.add(stripLine(race, at)); // the drag strip's two ends, chequered across the road
    this.leave();
    if (race.ghost) this.extras.push(new GhostCar(scene, who[who.length - 1].id)); if (race.traffic) this.extras.push(new TrafficView(scene, PLACES[race.track.place].country)); if (race.police) this.extras.push(new PoliceView(scene)); if (race.track.ramps.length) this.extras.push(new RampView(scene, race.track, () => this.calm)); if (race.smash) this.extras.push(new SmashView(scene, race.smash));
    this.views = race.cars.map((sim, i) => {
      const { id, paint, look } = who[i], root = new THREE.Group(), damage = new Damage(), near = new Car(models[i][0], { id, paint, look, damage }), far = new Car(models[i][1], { id, paint, look, damage }), cast = hr.sun ? sunShadow() : undefined, under = cast?.mesh ?? shadow(); root.add(near, far, under); scene.add(root);
      const coat = hr.sun ? this.polish([near, far]) : [];
      // Lamps and jets sit where this model's own lamps and exhaust tips are
      const d = FLEET[id].dim, mid = (d.axleF + d.axleR) / 2, at = fittings(models[i][0].body, d), glow = hr.sun ? undefined : carGlow(at.head.z, at.tail.z, at.tail.x, streetTime, this.rain);
      if (glow) root.add(glow.mesh);
      // A short lamp would sit under its own glow sprite as a round blob: hide the sprite inside the body and let the lamp's shape bloom
      if (at.tailR.x < 0.16 || BARS.has(id)) at.tail.z -= 0.35;
      const fx = fxCar(sim, (d.trackF + d.trackR) / 2, d.axleR - mid, at);
      // Rear wheels of both models, so a launch can spin them faster than the road passes
      const wheels = [near, far].map(c => { const o: THREE.Object3D[] = []; c.traverse(n => { if (n.userData.dir !== undefined && n.parent!.parent!.position.z > 0) o.push(n); }); return o; });
      far.setFine(false); if (i < who.length - 1) near.setFine(false); // brake discs and calipers are eight draws a car that hardly show on a rival or in the mirror
      return { sim, near, far, root, wheels, fx, roll: spring(), pitch: spring(), bump: spring(), spun: 0, close: false, cast, under, coat, glow, nose: 0, was: 0, landed: 0, tiny: false, cost: drawn(near) - drawn(far), reach: Math.hypot(d.length, 2.1, 1.4) / 2 + 0.4, gap: 0, held: 1, damage, knock: { hit: 0, vx: 0, vz: 0, spin: 0, landed: 0, rubbed: 0, fume: 0 }, jump: { kind: 'low' as RampKind, side: 1, high: 0, t: 0, hang: 0 }, halfW: Math.max(d.trackF, d.trackR) + 0.1, nz: -mid, tz: d.length - mid };
    });
    this.list = this.views.map(w => w.fx);
    this.mount(this.views[this.views.length - 1], FLEET[who[who.length - 1].id].dim);
    // Build the race's shaders before its first picture, for the post chain's target: a program compiled mid-race is a stutter
    // Ghost, traffic and police load their models first, or they would arrive after the compile. One that fails leaves the race without it
    await Promise.allSettled(this.extras.map(e => e.ready));
    r.setRenderTarget(post.readBuffer); const built =r.compileAsync(scene, cam); r.setRenderTarget(null); await built;
    for (const p of (r.info.programs ?? []) as unknown as { getUniforms(): unknown }[]) p.getUniforms(); // its first use frees the program's two shader objects; one that is never drawn would keep them for good
  }
  /** Smashed things already shown bursting. */
  private broke = new Uint8Array(0);
  /** Seconds left of the look at the car just taken down, and that car. */
  private strike = 0; private struck?: CarSim;
  private mount(w: View, d: { axleF: number; axleR: number }): void {
    // measured with the car unturned at the origin, so the box is in car space
    w.root.position.set(0, 0, 0); w.root.rotation.set(0, 0, 0); w.root.updateMatrixWorld(true); this.box.setFromObject(w.near);
    const ray = new THREE.Raycaster(), down = new THREE.Vector3(0, -1, 0), front = (d.axleF - d.axleR) / 2, z = front + 0.5;
    let top = 0.7; for (let s = front - 0.4; s <= z; s += 0.15) { ray.set(new THREE.Vector3(0, 3, s), down); const hit = ray.intersectObject(w.near.body)[0]; if (hit) top = Math.max(top, hit.point.y); }
    this.hood.set(0, top + 0.36, z);
  }
  /** A step of saving from the heat or the settings: fewer particles, a smaller mirror. */
  lower(rate: number, mirror: number): void {
    this.fx.save(rate); const size = Math.round(Q.mirror * (high() ? 1.3 : 1) * mirror), t = this.mirror.target; if (t.width !== size) t.setSize(size, Math.round(size * 0.56));
  }
  /** The lens drives in for a moment, with the drama's slow motion. */
  kick(down?: CarSim): void { this.punch.v -= 6; if (down) { this.struck = down; this.strike = STRIKE; } }
  /** After a jump in simulation time: no camera swing. */
  settle(race: Race): void {
    const me = race.player; this.camYaw = me.h; this.lag = this.side = this.into = this.lift = this.shake = this.punch.x = this.punch.v = 0; this.boosted = false; this.seenDrift = me.driftBoosts; this.hit = 0; this.hop = 0; this.flying = 0; this.seenBurst = me.bursts; this.fov = 0; this.orbit = 0; this.moment = 0; this.shown = false;
    this.blind = 2; this.seen.length = 0; this.gridAt = race.clock; this.skip = 0; this.chased = !!race.police; this.introFor = race.clock < -2.5 && !this.calm ? Math.min(3.2, -race.clock - 0.4) : 0; // over before the lights go out
    for (const w of this.views) { w.roll.x = w.roll.v = w.pitch.x = w.pitch.v = w.bump.x = w.bump.v = 0; w.nose = w.was = 0; w.jump.kind = 'low'; w.jump.hang = 0; w.landed = w.sim.landings; w.damage.reset(); Object.assign(w.knock, { hit: 0, vx: w.sim.vx, vz: w.sim.vz, spin: 0, landed: w.sim.landings, rubbed: 0, fume: 0 }); Object.assign(w.fx, { em: 0, spray: 0, boost: 0, pop: 0, was: false, gear: w.sim.gear, hit: 0, rub: 0 }); w.fx.wheel.fill(NaN); }
    this.broke.fill(0); this.strike = 0; this.fx.reset(); if (test && q.has('fxdemo')) demo(q.get('fxdemo')!, race, dt => this.frame(race, dt), sim => this.views.find(w => w.sim === sim)!.damage);
  }
  frame(R: Race, dt: number): void {
    for (const e of this.extras) e.update(R, dt);
    const me = R.player, v = me.speed; this.t += dt; const t = this.t, grid = R.phase === 'grid';
    cam.getWorldDirection(this.fwd);
    for (let i = 0; i < this.views.length; i++) this.pose(R, this.views[i], i, dt);
    const S = R.smash; if (S) { if (this.broke.length !== S.n) this.broke = new Uint8Array(S.n); for (let i = 0; i < S.n; i++) if (S.state[i] && !this.broke[i]) { this.broke[i] = 1; this.fx.smashed(S.x[i], S.z[i], SMASHED[S.kind[i]]); } }
    this.drive(R, dt);
    this.fx.update(dt, this.list, cam, this.world.lamps, this.views[this.views.length - 1].fx, this.calm);
    this.finish(me); this.fx.hood = settings.camera === 'bonnet' && R.phase !== 'finish';
    // Cars behind the lens are not drawn; rivals near it use the race model while the frame stays inside its triangles
    cam.getWorldDirection(this.fwd); this.models(me, dt);
    const b = this.views[this.views.length - 1].fx; this.burner.intensity = (b.boost * 2.4 + b.pop * 5) * (0.3 + 0.7 * hr.lamp);
    if (hr.sun) this.sunlight(me, dt); this.burner.position.set(me.x + Math.sin(me.h) * (b.pipes[0].z + 1.1), 0.3 + me.y, me.z + Math.cos(me.h) * (b.pipes[0].z + 1.1));
    // The two nearest lamps light the player's paint as they pass
    if (this.world.lamps.length) { const L = this.world.lamps; let a = 0, c = 0, da = 1e9, db = 1e9; for (let i = 0; i < L.length; i++) { const e = (L[i].x - me.x) ** 2 + (L[i].z - me.z) ** 2; if (e < da) { db = da; c = a; da = e; a = i; } else if (e < db) { db = e; c = i; } } this.lampA.position.copy(L[a]); this.lampB.position.copy(L[c]); streetLamps.value[0].copy(L[a]); streetLamps.value[1].copy(L[c]); }
    streetTime.value += dt;
    // Head-on, a full beam on the wet road whites out the frame: hold it low until the camera is round
    this.head.intensity = (this.introFor && R.clock < this.gridAt + this.introFor * 0.8 ? 1.5 : 11) * (hr.sun ? hr.lamp * 0.4 : 1); this.head.position.set(me.x - Math.sin(me.h) * 2.7, 0.75 + me.y, me.z - Math.cos(me.h) * 2.7); this.head.target.position.set(me.x - Math.sin(me.h) * 26, -0.4, me.z - Math.cos(me.h) * 26); this.world.time.value += dt;
    if (test) Object.assign(window, { __cam: { t: +t.toFixed(3), clock: +R.clock.toFixed(3), kmh: Math.round(v * 3.6), fov: +cam.fov.toFixed(2), back: +Math.hypot(cam.position.x - me.x, cam.position.z - me.z).toFixed(2), high: +cam.position.y.toFixed(3), side: +this.side.toFixed(3), boost: me.boosting, drift: +me.drift.toFixed(2), grid, wide: +this.wide().toFixed(3), moment: +this.moment.toFixed(2) } });
  }
  /** Share of the picture's width the player's car covers, for the camera checks. */
  private wide(): number {
    const root = this.views[this.views.length - 1].root; root.updateWorldMatrix(true, false);
    const b = this.box, m = root.matrixWorld, hx = (b.max.x - b.min.x) / 2, hz = (b.max.z - b.min.z) / 2; let lo = 9, hi = -9;
    for (let i = 0; i < 8; i++) { seen(this.at.set(i & 1 ? hx : -hx, i & 2 ? b.max.y : 0.1, i & 4 ? hz : -hz).applyMatrix4(m), cam).project(cam); lo = Math.min(lo, this.at.x); hi = Math.max(hi, this.at.x); }
    return (hi - lo) / 2;
  }
  /** Speed blur from 120 km/h, more on nitro, never over the player's car; the grade is stronger by sun, which is flat without it. */
  private finish(me: CarSim): void {
    const blur = this.calm || this.moment || me.done ? 0 : smooth((me.speed - 30) / 40) * 0.026 + this.views[this.views.length - 1].fx.boost * 0.02; look.uBlur.value = blur;
    look.uGrade.value = hr.grade; look.uSoft.value = hr.time === 'day' ? 0.14 : 0.26; look.uSharp.value = 0.35; look.uGrain.value = this.calm || settings.battery ? 0 : 0.01 + (this.t * 7.3) % 1;
    look.uLens.value = settings.battery ? 0 : this.moment ? 0.02 : me.done ? 0.014 * smooth((this.t - this.doneAt) / 2.5) : 0; if (!me.done) this.doneAt = this.t;
    if (settings.camera === 'bonnet') { look.uKeep.value.set(0.5, 0, 0.8, 0.3); return; }
    const root = this.views[this.views.length - 1].root; seen(this.at.set(root.position.x, 0.6 + me.y, root.position.z), cam).project(cam);
    const half = this.wide() * 1.05; look.uKeep.value.set(this.at.x / 2 + 0.5, this.at.y / 2 + 0.5, half / 1.6, half * cam.aspect * 0.42);
  }
  /** Each car throws its shadow away from the sun, or none inside a house's; the sun on the paint follows the player's car into the shade. */
  private sunlight(me: CarSim, dt: number): void {
    const [x, y, z] = hr.dir, long = Math.min(4.2, 0.9 / y);
    for (const w of this.views) { const s = w.sim, c = Math.cos(s.h), n = Math.sin(s.h), ox = -x * long, oz = -z * long; w.cast!.off.set(ox * c - oz * n, ox * n + oz * c); w.cast!.lit.value = sunAt(s.x, 0.5, s.z); const shine = 0.65 + 0.35 * sunAt(s.x, 1.1, s.z); for (const m of w.coat) m.envMapIntensity = shine * (m.userData.shine as number); }
    this.shade += (sunAt(me.x, 1.1, me.z) - this.shade) * ease(6, dt); this.moon.intensity = Math.max(...hr.col) * Math.PI * (0.06 + 0.94 * this.shade); scene.environmentIntensity = (0.7 + 0.15 * this.shade) * (hr.sun ? 1 - 0.55 * this.world.inside(me.x, me.z) : 1);
  }
  /** By sun a body mirrors this hour's sky and street more strongly than the shared night setting; glass gets copies, so the garage keeps its own. */
  private polish(cars: Car[]): THREE.MeshPhysicalMaterial[] {
    const coat: THREE.MeshPhysicalMaterial[] = [], own = new Map<THREE.Material, THREE.MeshPhysicalMaterial>();
    for (const car of cars) car.traverse(o => { const mesh = o as THREE.Mesh; if (mesh.name !== 'paint' && mesh.name !== 'glass') return; const was = mesh.material as THREE.MeshPhysicalMaterial; let m = own.get(was);
      if (!m) { m = was; if (mesh.name === 'glass') { m = was.clone(); m.onBeforeCompile = was.onBeforeCompile; m.customProgramCacheKey = was.customProgramCacheKey; m.opacity = 0.8; } else if (!m.userData.matte) { m.roughness = 0.3; }
        m.envMap = this.env.texture; m.userData.shine = mesh.name === 'glass' ? 1.0 : 1.1; own.set(was, m); coat.push(m); }
      mesh.material = m; });
    return coat;
  }
  /** Body on its springs, wheels, brake lamps. */
  private pose(R: Race, w: View, i: number, dt: number): void {
    const s = w.sim, v = s.speed, grid = R.phase === 'grid';
    w.root.position.set(s.x, 0, s.z); w.root.rotation.y = s.h + s.whirl; // a full turn is the body coming round over its own path
    this.ride(R, w, dt); this.wear(w, dt);
    // Waiting on the grid each driver stabs the throttle on his own beat
    const blip = grid && R.clock > -3.3 ? Math.max(0, Math.sin(R.clock * 7.3 + i * 2.4)) ** 6 : 0; w.fx.blip = blip;
    const launch = !grid && R.clock < 0.9 ? 1 - R.clock / 0.9 : 0;
    const roll = pull(w.roll, clamp(s.latG * 0.05, -0.062, 0.062), 70, 8, dt), pitch = pull(w.pitch, clamp(s.longG * 0.038, -0.034, 0.026) + launch * 0.022, 75, 8, dt);
    if (s.hit > w.fx.hit + 0.15) { w.bump.v += s.hit * 0.9; w.roll.v += s.hitSide * s.hit * 0.8; }
    if (s.landings !== w.landed) { // off a long ramp: deeper on the springs and more thrown up
      if (s.landings > w.landed) { const long = s.lastAir > 1.25; this.fx.land(s.x, s.z, long ? 1.7 : Math.min(1, s.lastAir * 1.2)); if (long) { w.bump.v += 2.2; w.pitch.v -= 0.35; if (i === this.views.length - 1 && !this.calm) this.shake = 1; } }
      w.landed = s.landings;
    }
    pull(w.bump, 0, 220, 14, dt);
    // Small suspension movement tied to the road, so it stops when the car stops
    const along = s.progress(R.track), road = Math.min(1, v / 30) * (Math.sin(along * 2.3 + i) * 0.0045 + Math.sin(along * 5.9) * 0.0028) + blip * Math.sin(R.clock * 95) * 0.0055;
    const close = w.near.visible, c = close ? w.near : w.far, rz = roll + blip * Math.sin(R.clock * 71) * 0.006, H = 0.45;
    c.body.rotation.set(pitch, 0, rz); c.body.position.set(Math.sin(rz) * H, road - w.bump.x * 0.05 - Math.max(0, pitch) * 0.55, -Math.sin(pitch) * H);
    // Front wheels follow the wheel, and point down the line of travel once the tail is out
    const travel = v > 6 ? wrap(Math.atan2(-s.vx, -s.vz) - s.h) : 0, lock = -s.steer * (0.42 - Math.min(0.32, v * 0.005)), angle = lock + (clamp(travel, -0.55, 0.55) - lock) * s.drift;
    c.setWheels(s.roll, angle); c.setBrake(s.braking); if (w.glow) w.glow.brake.value += ((s.braking ? 1 : 0) - w.glow.brake.value) * ease(18, dt);
    if (!grid && v < 14 && s.throttle > 0.5) w.spun += (1 - v / 14) * dt * 34; else if (blip > 0.5) w.spun += dt * 3;
    for (const o of w.wheels[close ? 0 : 1]) o.rotation.x -= w.spun * (o.userData.dir as number);
  }
  /** Turns what the simulation says happened to a car into marks on it. Looks only, and each phone works it out by itself. */
  private wear(w: View, dt: number): void {
    const s = w.sim, k = w.knock, d = w.damage, c = Math.cos(s.h), n = Math.sin(s.h);
    const down = s.spin > 0 && k.spin <= 0, landed = s.landings !== k.landed; // a landing raises hit too, and marks nothing
    if (!landed && (down || s.hit > k.hit + 0.1)) {
      // Where: the side the simulation names, and towards the end the speed was taken from (nose if it slowed, tail if it was shoved on)
      const dvx = s.vx - k.vx, dvz = s.vz - k.vz, ahead = -dvx * n - dvz * c, across = dvx * c - dvz * n;
      const end = clamp((-ahead * 1.6) / (Math.abs(ahead) + Math.abs(across) + 0.3), -1, 1), strength = down ? 1 : s.hit;
      const x = s.hitSide * w.halfW * (1 - 0.35 * Math.abs(end)) * (end > 0.6 || end < -0.6 ? 0.85 : 1), jig = (this.dice() - 0.5) * 0.5;
      const z = end < 0 ? mix_(jig, w.nz + 0.15, -end) : mix_(jig, w.tz - 0.15, end);
      d.knock(x, 0.5 + this.dice() * 0.15, z, strength);
      if (strength > 0.75 && w.root.visible) { // a piece of the body comes away, in its own colour
        const colour = w.near.paint.color.getHex(), wx = s.x + c * x + n * z, wz = s.z - n * x + c * z;
        for (let i = 0; i < 3; i++) this.fx['chips'].add(wx, 0.5 + s.y, wz, s.vx * 0.75 + c * s.hitSide * (2 + this.dice() * 3), 2 + this.dice() * 3, s.vz * 0.75 - n * s.hitSide * (2 + this.dice() * 3), i ? 0.09 + this.dice() * 0.07 : 0.26, i === 2 ? 0x141416 : colour, 1.6 + this.dice());
      }
    }
    if (s.scrape > 0.15 && s.speed > 5) { // along the flank, the front quarter and the rear one in turn
      k.rubbed += dt; d.rub(s.hitSide * w.halfW, 0.52, (k.rubbed * 1.7) % 2 < 1 ? -0.9 : 0.7, dt * s.scrape);
    }
    k.hit = s.hit; k.vx = s.vx; k.vz = s.vz; k.spin = s.spin; k.landed = s.landings;
    // Badly hurt: a thin thread of smoke off the bonnet
    if (d.hurt() > 0.09 && w.root.visible && dt > 0) for (k.fume += dt * 9; k.fume >= 1; k.fume--) {
      const z = w.nz + 0.9, x = (this.dice() - 0.5) * 0.5;
      this.fx['puffs'].add(s.x + c * x + n * z, 0.8 + s.y, s.z - n * x + c * z, s.vx * 0.7, 0.7 + this.dice() * 0.5, s.vz * 0.7, 0.9 + this.dice() * 0.5, 0.2, 1.1, 0.24, 0.6, 2);
    }
  }
  /** Only the car leaves the road: its shadow and lamp glow are the root's other children and stay down. On a ramp it rides its two axles up the deck. */
  private ride(R: Race, w: View, dt: number): void {
    const s = w.sim, T = R.track, j = w.jump; let y = s.y, nose = w.nose, on = false, roll = 0;
    for (const r of T.ramps) {
      const u = ((s.s - r.s + T.length * 1.5) % T.length) - T.length / 2; if (u < -1.4 || u > r.len || Math.abs(s.d - r.d) > r.half + 0.3) continue;
      const rise = (at: number): number => (r.high * clamp(at, 0, r.len)) / r.len; if (s.y > rise(u) + 0.1) continue;
      const front = rise(u + 1.35), back = rise(u - 1.35); y = Math.max(y, (front + back) / 2); nose = Math.atan2(front - back, 2.7); on = true;
      j.kind = r.kind; j.side = Math.sign(r.d) || 1; j.high = r.high; j.hang = 0;
      if (r.kind === 'twist') roll = -j.side * BANK * clamp(u / r.len, 0, 1);
    }
    // Off a long ramp the body's attitude runs with the flight: nose up and then gently down, and on a twisted one once right round.
    // A rival over the air (online) sends only its height, so the length of its flight is worked out here the same way.
    if (!on && j.kind !== 'low' && s.y > 0.05) {
      if (!j.hang) { j.t = 0; j.hang = s.hang && s.air ? s.hang : launch(j.kind, j.high, s.speed, s.boosting).hang; }
      j.t = s.air || j.t + dt;
      const p = clamp(j.t / j.hang, 0, 1), turn = smooth(p);
      if (j.kind === 'twist') roll = -j.side * (j.hang > ROLLS ? BANK + (Math.PI * 2 - BANK) * turn : BANK * (1 - turn));
      nose = mix_(0.13, -0.12, turn); on = true;
    } else if (!on) j.kind = 'low';
    if (!on) { const climb = dt > 0 ? (s.y - w.was) / dt : 0, to = s.y > 0.05 ? clamp(Math.atan2(climb, Math.max(12, s.speed)) * 1.2, -0.11, 0.15) : 0; nose += (to - nose) * ease(s.y > 0.05 ? 7 : 16, dt); }
    w.was = s.y; w.nose = nose;
    const H = 0.62; // the roll is about the car's own middle, not the road under it
    for (const c of [w.near, w.far]) { c.position.set(Math.sin(roll) * H, y + (1 - Math.cos(roll)) * H, 0); c.rotation.x = nose; c.rotation.z = roll; }
    w.fx.rolled = Math.abs(Math.sin(roll / 2)) > 0.25;
  }
  /** The chase camera, the run along the grid before the start and the turn around the car after the flag. */
  private drive(R: Race, dt: number): void {
    const me = R.player, v = me.speed, T = R.track, fast = clamp(v / 80, 0, 1), rush = smooth((v - 22) / 48) /* nothing at 80 km/h, all of it at 250 */, calm = this.calm, t = this.t, k = dt > 0 ? 1 : 0;
    // Follow the direction of travel, so a drift shows the car's flank
    const dir = v > 4 ? Math.atan2(-me.vx, -me.vz) : me.h, mix = me.h + wrap(dir - me.h) * 0.68;
    this.camYaw += wrap(mix - this.camYaw) * ease(5.5, dt);
    // Weight: falls behind under power, closes under braking, is thrown to the outside of a bend
    this.lag += (clamp(me.longG, -1.2, 1.2) * (calm ? 0.2 : 0.62) - this.lag) * ease(3.2, dt);
    this.side += (clamp(-me.latG * 0.3, -0.5, 0.5) * (calm ? 0.3 : 1) - this.side) * ease(3.5, dt);
    const bend = T.k[Math.floor((me.s + 8 + v * 0.55) / T.step) % T.n]; this.into += (clamp(bend * (v + 15) * 4.2, -1.8, 1.8) - this.into) * ease(2.6, dt);
    if (me.boosting && !this.boosted && !calm) { this.punch.v += 7; } this.boosted = me.boosting;
    if (R.skills.count !== this.seenSkill) { this.seenSkill = R.skills.count; if (R.skills.last === 'near' && !calm) this.punch.v += 4; }
    if (me.driftBoosts !== this.seenDrift) { this.seenDrift = me.driftBoosts; if (!calm) this.punch.v += 1.5 + 1.5 * me.boostLevel; }
    if (me.bursts !== this.seenBurst) { this.seenBurst = me.bursts; if (!calm) { this.punch.v += 9; this.shake = Math.max(this.shake, 0.5); } }
    this.flying += ((me.air > 0 && me.jumped !== 'low' && me.hang > 1.2 && !calm ? 1 : 0) - this.flying) * ease(4, dt);
    pull(this.punch, 0, 42, 8.5, dt);
    if (me.hit > this.hit + 0.1 && !calm) this.shake = Math.max(this.shake, me.hit); this.hit = me.hit; this.shake *= Math.exp(-dt * 6 * k);
    // A rival between the lens and the car: rise over it
    this.push += ((me.boosting && !calm ? 0.45 : 0) - this.push) * ease(3, dt);
    // The car covers about a fifth of the picture: longer tails stand the camera further back by the same length
    const d = FLEET[this.ids[this.ids.length - 1]].dim, rear = d.length - (d.axleF + d.axleR) / 2 - 2.3 + 0.75;
    const far = settings.camera === 'far', yx = Math.sin(this.camYaw), yz = Math.cos(this.camYaw), base = (touch ? clamp(13.6 / cam.aspect, 5.9, 7.2) : 5.9) * (far ? 1.2 : 1) + rear, tail = d.length - (d.axleF + d.axleR) / 2,
    // as the lens widens with speed the camera closes in, so the car keeps its share of the picture while the street stretches round it
    slow = 51, lens = Math.pow(Math.tan((slow * Math.PI) / 360) / Math.tan((Math.max(slow, this.fov) * Math.PI) / 360), 1),
    wanted = tail + (base - tail) * lens + this.lag * 0.4 + this.punch.x * 0.2 + this.push * 0.3,
    // the owner's rule: however wide the lens gets, the car is drawn a sixth to a fifth of the picture. The plane that sets its drawn width is just inside the tail
    span = 1.9 * Math.max(d.trackF + d.tyreWF / 2, d.trackR + d.tyreWR / 2), plane = tail - 0.2, seen = 2 * Math.tan((Math.max(this.fov, slow) * Math.PI) / 360) * cam.aspect,
    [least, most] = SHARE[far ? 'far' : 'chase'], back = clamp(wanted, plane + span / (most * seen), plane + span / (least * seen));
    let need = 0; for (const list of [R.cars, R.police?.cars]) if (list) for (const c of list) { if (c === me) continue; const dx = c.x - me.x, dz = c.z - me.z, a = dx * yx + dz * yz, s = Math.abs(dx * yz - dz * yx); if (a > 1.5 && a < back + 2.6 && s < 2.5) need = Math.max(need, Math.min(1, (2.5 - s) / 0.9)); }
    this.lift += (need - this.lift) * ease(need > this.lift ? 9 : 2.5, dt);
    const high = 1.96 + (far ? 0.4 : 0) - rush * (calm ? 0.12 : 0.42) + this.lift * 1.15 - this.flying * 0.45;
    // In the air the camera sinks below the car's flight and looks up after it
    this.hop += (me.y - this.hop) * ease(7, dt);
    let px = me.x + yx * back + yz * this.side, py = high + this.hop * (0.4 + this.flying * 0.18) + (calm || settings.battery ? 0 : fast * (Math.sin(this.t * 41) * 0.011 + Math.sin(this.t * 67 + 1.3) * 0.007)), pz = me.z + yz * back - yx * this.side; // at speed the road's own roughness comes up through the camera
    let ax = me.x - yx * 7 + yz * this.into, ay = 0.92 - fast * 0.1 + this.hop * (0.8 + this.flying * 0.2), az = me.z - yz * 7 - yx * this.into;
    let fov = 51 + (calm ? 0 : 5 * tunnelAt(T.place, T.fwd(me.s)) * fast) /* a tunnel stretches past the lens */ + rush * (calm ? 6 : 21) + (me.boosting ? (calm ? 2 : 9) : 0) + (me.burst > 0 && !calm ? 6 : 0) + this.flying * 8 + this.punch.x * 5;

    // Before the start, two shots with a cut, so the lens never passes a body: down the grid from ahead of it into the cars' lamps, then up behind our car into the chase seat
    let u = this.introFor ? (R.clock - this.gridAt) / this.introFor : 1;
    if (this.skip) { this.skip = Math.min(1, this.skip + dt * 4); u += this.skip; }
    if (u < 0.6) {
      const fx = -Math.sin(me.h), fz = -Math.cos(me.h), lead = Math.max(...R.cars.map(c => (c.x - me.x) * fx + (c.z - me.z) * fz));
      const e = smooth(u / 0.6), at = lead + 11.5 - 2.5 * e, out = (1.8 - 1.2 * e) * (me.d > 0 ? 1 : -1); // drifting to the middle of the road
      px = me.x + fx * at + fz * out; pz = me.z + fz * at - fx * out; py = 1.45 - 0.55 * e;
      ax = me.x + fx * (lead - 8); az = me.z + fz * (lead - 8); ay = 0.6; fov = 50;
      // a chase opens looking back over your own car at the lights coming up behind it
      if (this.chased) { const k = 8 - 1.5 * e; px = me.x + fx * k + fz * out * 0.5; pz = me.z + fz * k - fx * out * 0.5; py = 2.1; ax = me.x - fx * 24; az = me.z - fz * 24; ay = 0.5; fov = 36; }
    } else if (u < 1) {
      const w = smooth((u - 0.6) / 0.4), far = 2.6 * (1 - w);
      px += yx * far; pz += yz * far; py = mix_(0.75, py, w); ay = mix_(0.7, ay, w);
    }
    // On the bonnet: bolted to the body, taken over at the end of the start sweep
    const hood = settings.camera === 'bonnet' && R.phase !== 'finish' ? (u < 1 ? smooth((u - 0.7) / 0.3) : 1) : 0;
    if (hood) {
      const body = this.views[this.views.length - 1].near.body, h = this.hood; body.updateWorldMatrix(true, false);
      const p = this.at.copy(h).applyMatrix4(body.matrixWorld); px += (p.x - px) * hood; py += (p.y - py) * hood; pz += (p.z - pz) * hood;
      this.at.set(0, h.y - 1.7, h.z - 14).applyMatrix4(body.matrixWorld); ax += (this.at.x - ax) * hood; ay += (this.at.y - ay) * hood; az += (this.at.z - az) * hood;
      fov += (60 + Math.pow(fast, 1.35) * (calm ? 6 : 12) + (me.boosting ? 3 : 0) - fov) * hood;
    }
    // A car just taken down: the lens leans out to its far side and turns to it, never so far that the road ahead is lost
    if (this.strike > 0 && this.struck && u >= 1 && !hood && !me.done && !calm) {
      this.strike -= dt; const o = this.struck, e = Math.sin(Math.PI * clamp(1 - this.strike / STRIKE, 0, 1)), dx = o.x - me.x, dz = o.z - me.z, side = Math.sign(dx * yz - dz * yx) || 1;
      if (dx * yx + dz * yz < back) { px -= yz * side * 1.5 * e; pz += yx * side * 1.5 * e; py += 0.35 * e; ax += clamp(o.x - ax, -6, 6) * 0.5 * e; az += clamp(o.z - az, -6, 6) * 0.5 * e; fov -= 5 * e; }
    }
    // After the flag: swing round to the nose of the car, keeping it clear of the result
    if (R.phase === 'finish' && me.done && !calm) {
      const since = R.clock - me.done + (this.shown ? 2 : 0); this.orbit ||= me.d > 0 ? -1 : 1; /* after the finish shot, start nearly round */
      const e = smooth(since / 2.8), yaw = this.camYaw + this.orbit * (e * 2.45 + Math.max(0, since - 2.8) * 0.05), far = back + (6.3 - back) * e, w = smooth(since / 1.2);
      px = me.x + Math.sin(yaw) * far; pz = me.z + Math.cos(yaw) * far; py = py + (1.2 + me.y * 0.6 - py) * w;
      const fx = (me.x - px) / far, fz = (me.z - pz) / far, shift = 2.1 * w;
      ax += (me.x - fz * shift - ax) * w; az += (me.z + fx * shift - az) * w; ay += (0.75 + me.y - ay) * w; fov += (46 - fov) * w;
    }
    // The finish shot: low and slow round the car, on the side the road leaves room
    if (this.moment) {
      this.shown = true; this.orbit ||= me.d > 0 ? -1 : 1;
      const k = this.moment / 2.5, yaw = me.h + this.orbit * (0.7 + 1.7 * k), far = 7.2 - 0.9 * k;
      px = me.x + Math.sin(yaw) * far; pz = me.z + Math.cos(yaw) * far; py = 0.5 + 0.35 * k + me.y * 0.6; ax = me.x; az = me.z; ay = 0.6 + me.y; fov = 38; this.fov = 0;
    }
    // The replay: the director's shot in place of the chase seat
    const shot = this.director?.frame(R, dt, LIMIT, s => tunnelAt(T.place, T.fwd(s)));
    if (shot) { px = shot.px; py = shot.py; pz = shot.pz; ax = shot.ax; ay = shot.ay; az = shot.az; fov = shot.fov; } else if (this.directed) this.fov = 0; // back in the chase seat: a cut, not a zoom
    this.directed = !!shot;
    // Never through a wall or a post
    const n = T.near(px, pz, me.idx, this.near), way = T.way(n.s); if (way) { const [lo, hi] = between(way, n.s, me.d * way.side, this.edge), e = n.d * way.side, o = e > hi + 0.3 ? e - hi - 0.3 : e < lo - 0.3 ? e - lo + 0.3 : 0; px += n.tz * o * way.side; pz -= n.tx * o * way.side; } else if (Math.abs(n.d) > LIMIT) { const o = Math.abs(n.d) - LIMIT, g = Math.sign(n.d); px += n.tz * g * o; pz -= n.tx * g * o; }
    // Road buzz above 200 km/h and a jolt away from whatever was struck
    if (!calm && u >= 1 && !this.moment && !shot) {
      const buzz = clamp((v - 36) / 36, 0, 1) * 0.016 + (me.boosting ? 0.007 : 0), jolt = this.shake * 0.11, x = Math.sin(t * 43) * jolt * -me.hitSide;
      px += yz * x; pz -= yx * x; py += buzz * (Math.sin(t * 71) + Math.sin(t * 113) * 0.6) + Math.sin(t * 57) * jolt * 0.5; ax += yz * x * 0.5 + buzz * Math.sin(t * 89); az -= yx * x * 0.5;
    }
    cam.position.set(px, py, pz); this.aim.set(ax, ay, az); cam.lookAt(this.aim);
    // A small lean in bends
    this.lean += ((calm || u < 1 || this.moment || me.done || shot ? 0 : clamp(me.latG * 0.014, -0.024, 0.024)) - this.lean) * ease(3, dt); cam.rotateZ(this.lean);
    this.fov = this.fov && !shot ? this.fov + (fov - this.fov) * ease(u < 1 || this.skip ? 30 : 5, dt) : fov; if (Math.abs(cam.fov - this.fov) > 0.02) { cam.fov = this.fov; cam.updateProjectionMatrix(); }
    cam.updateMatrixWorld();
  }
  /** Which model each car draws. Rivals within 11 m (13 m to keep it) take the race model, the nearest first, while the frame stays under its budget: the one that waits is the farther one. */
  private models(me: CarSim, dt: number): void {
    // A camera cut (the grid fly-by ending, the finish shot) makes last frame's count another picture's: start counting again
    if (!this.blind && this.was.distanceToSquared(cam.position) > 25 * 25) { this.blind = 2; this.seen.length = 0; } this.was.copy(cam.position); // 25 m: more than a fast car's stalled frame
    // Last frame's count, less what the rivals' race models added. The first frames after a jump draw rivals light: before them the count is another picture's, or the loading's
    if (this.blind) this.blind--; else { this.seen.push(r.info.render.triangles - this.spent); if (this.seen.length > 4) this.seen.shift(); }
    let most = NaN; for (const n of this.seen) most = most >= n ? most : n; this.rest = most;
    const f = this.frustum.setFromProjectionMatrix(this.pv.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)), order = this.order; order.length = 0;
    for (const w of this.views) {
      const s = w.sim, dx = s.x - cam.position.x, dz = s.z - cam.position.z; w.gap = dx * dx + dz * dz;
      w.root.visible = s === me || (dx * this.fwd.x + dz * this.fwd.z > -5 && !(this.moment && w.gap < 4 * 4)) /* no rival across the lens in the finish shot */; w.fx.shown = w.root.visible;
      if (s !== me && w.root.visible && w.gap < (w.near.visible ? 13 * 13 : 11 * 11)) order.push(w); else { if (s !== me && w.near.visible) w.held = 0; else w.held += dt; /* time away counts: a rival back after a while takes the race model at once */ w.near.visible = s === me; w.far.visible = s !== me; }
    }
    // Three rivals at most take the far model: from the fourth nearest on, any past 16 m is a stand-in
    for (const w of this.views) { let closer = 0; for (const o of this.views) if (o !== w && o.sim !== me && o.gap < w.gap) closer++; const from = closer > 2 ? 16 : TINY; w.tiny = w.sim !== me && !w.near.visible && w.gap > (w.tiny ? from - 4 : from) ** 2; this.mirror.stand(w.far).visible = w.tiny; if (w.tiny) w.far.visible = false; }
    // A rival only counts once any of it can be on screen, and then whole, so it never changes model in the middle of the picture as it comes into view
    order.sort((a, b) => a.gap - b.gap); let used = this.rest;
    for (const w of order) {
      const cost = f.intersectsSphere(this.ball.set(this.ball.center.set(w.sim.x, 0.6 + w.sim.y, w.sim.z), w.reach)) ? w.cost : 0, near = w.near.visible;
      // A model is kept at least HOLD seconds, so a frame that hovers at the line does not flicker it; the hard budget still wins
      let ok = used + cost <= BUDGET * (near ? KEEP : TAKE); if (ok !== near && w.held < HOLD && (near ? used + cost <= BUDGET : true)) ok = near;
      if (ok) used += cost; if (ok !== near) w.held = 0; w.held += dt; if (Number.isNaN(used)) w.held = HOLD; /* frames drawn blind are no choice: the next one may take the race model at once */ w.near.visible = ok; w.far.visible = !ok;
    }
    // What they add this frame, mesh by mesh as the renderer will cull them, to take off next frame's count
    this.spent = 0; for (const w of order) if (w.near.visible) { w.root.updateMatrixWorld(true); this.spent += drawn(w.near, f) - drawn(w.far, f); }
    if (test) Object.assign(window, { __lod: { rest: Math.round(this.rest), spent: Math.round(this.spent), race: order.filter(w => w.near.visible).length, near: order.length } });
  }
  drawMirror(): void {
    for (const w of this.views) { w.close = w.near.visible; if (w.glow) w.glow.mesh.visible = false; w.far.visible = true; w.near.visible = false; w.far.setWheels(w.sim.roll, 0); w.far.setBrake(w.sim.braking, 0.3); }
    this.mirror.render(r, scene, cam, this.world, this.fx.noMirror);
    for (const w of this.views) { w.near.visible = w.close; w.far.visible = !w.close && !w.tiny; this.mirror.stand(w.far).visible = w.tiny; w.far.setBrake(w.sim.braking); if (w.glow) w.glow.mesh.visible = true; }
  }
}
