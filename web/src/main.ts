import '@fontsource/saira-condensed/500.css';
import '@fontsource/saira-condensed/700.css';
import '@fontsource/saira-condensed/800.css';
import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { Car, loadCar } from './car/car';
import { studioEnv } from './studio';
import { Mirror, World } from './race/world';
import { LAPS, Race, Rival, type CarSim, type Input } from './race/sim';
import { Sound } from './audio';

const q = new URLSearchParams(location.search), test = q.has('auto');
const $ = <T extends Element = HTMLElement>(s: string): T => document.querySelector<T>(s)!;
const TR = navigator.language.startsWith('tr') || !navigator.language.startsWith('en');
const T = TR ? { race: 'Yarışa başla', again: 'Tekrar yarış', garage: 'Garaj', lap: 'Tur', win: 'Kazandın', place: (n: number) => `${n}. bitirdin`, credits: 'Yapımcılar', load: 'Yükleniyor', go: 'BAS!', hint: 'Yön: ← →   Gaz: ↑   Fren ve drift: ↓   Nitro: boşluk', touch: 'Gaz otomatik. Virajda fren + yön ile drift yap, nitro dolsun.' }
  : { race: 'Start race', again: 'Race again', garage: 'Garage', lap: 'Lap', win: 'You won', place: (n: number) => `You finished ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, credits: 'Credits', load: 'Loading', go: 'GO!', hint: 'Steer: ← →   Throttle: ↑   Brake and drift: ↓   Nitro: space', touch: 'Throttle is automatic. Brake and steer into a bend to drift and fill the nitro.' };
const touch = matchMedia('(pointer: coarse)').matches || q.has('touch'); document.body.classList.toggle('touch', touch);
$('#start').textContent = T.race; $('#again').textContent = T.again; $('#back').textContent = T.garage; $('#credits summary').textContent = T.credits; $('#hint').textContent = touch ? T.touch : T.hint;

const r = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance' }); r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.05; r.info.autoReset = false; $('#view').append(r.domElement);
const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(50, 1, 0.3, 2600);
const target = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: 4 }), fx = new EffectComposer(r, target), pass = new RenderPass(scene, cam), bloom = new UnrealBloomPass(new THREE.Vector2(4, 4), 0.42, 0.55, 0.9);
fx.addPass(pass); fx.addPass(bloom); fx.addPass(new OutputPass());
let scale = Math.min(devicePixelRatio, touch ? 1.6 : 1.5); if (q.has('scale')) scale = Number(q.get('scale'));
const fit = (): void => { const w = innerWidth, h = innerHeight; r.setPixelRatio(scale); r.setSize(w, h); fx.setPixelRatio(scale); fx.setSize(w, h); cam.aspect = w / h; cam.updateProjectionMatrix(); }; addEventListener('resize', fit); fit();

// ---- input ----
const keys = new Set<string>(), pad = { left: false, right: false, brake: false, nitro: false };
addEventListener('keydown', e => { if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); keys.add(e.code); }); addEventListener('keyup', e => keys.delete(e.code)); addEventListener('blur', () => { keys.clear(); release(); });
const release = (): void => { for (const k of Object.keys(pad) as (keyof typeof pad)[]) pad[k] = false; };
for (const k of Object.keys(pad) as (keyof typeof pad)[]) { const b = $(`#${k}`), set = (v: boolean) => (e: Event): void => { e.preventDefault(); pad[k] = v; b.classList.toggle('on', v); }; b.addEventListener('pointerdown', set(true)); for (const n of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(n, set(false)); b.addEventListener('contextmenu', e => e.preventDefault()); }
const has = (...c: string[]): boolean => c.some(k => keys.has(k));
const read = (): Input => { const l = pad.left || has('ArrowLeft', 'KeyA'), g = pad.right || has('ArrowRight', 'KeyD'), brake = pad.brake || has('ArrowDown', 'KeyS'); return { steer: +g - +l, throttle: touch ? (brake ? 0 : 1) : +has('ArrowUp', 'KeyW'), brake: +brake, nitro: pad.nitro || has('Space', 'ShiftLeft') }; };

// ---- garage ----
const PAINTS: [string, string][] = [['#8e0f1e', 'Kırmızı'], ['#1f3560', 'Lacivert'], ['#c4c6c8', 'Gümüş'], ['#0c0d0f', 'Siyah'], ['#0f4a45', 'Petrol'], ['#c8780c', 'Amber']];
let paint = PAINTS[0][0]; try { paint = localStorage.getItem('se.paint') ?? paint; } catch { /* storage blocked */ }
const sound = new Sound(), studio = studioEnv(r), garage = new THREE.Group(); let show: Car | undefined;
{
  const floor = new THREE.Mesh(new THREE.CircleGeometry(16, 64), new THREE.MeshStandardMaterial({ color: 0x17181b, roughness: 0.34, metalness: 0.3 })); floor.rotation.x = -Math.PI / 2; garage.add(floor);
  const wall = new THREE.Mesh(new THREE.CylinderGeometry(15, 15, 9, 48, 1, true), new THREE.MeshStandardMaterial({ color: 0x23252a, roughness: 0.8, side: THREE.BackSide })); wall.position.y = 4.4; garage.add(wall);
  const strip = new THREE.MeshBasicMaterial({ color: new THREE.Color(0xfff1dd).multiplyScalar(2.2) }); for (let i = 0; i < 9; i++) { const a = (i / 9) * Math.PI * 2, m = new THREE.Mesh(new THREE.BoxGeometry(0.12, 5.2, 0.06), strip); m.position.set(Math.sin(a) * 14.8, 3.2, Math.cos(a) * 14.8); m.lookAt(0, 3.2, 0); garage.add(m); }
  for (const x of [-1.9, 1.9]) { const m = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.05, 6.5), strip); m.position.set(x, 4.6, 0); garage.add(m); }
}
const shade = new THREE.CanvasTexture((() => { const c = document.createElement('canvas'); c.width = 128; c.height = 256; const x = c.getContext('2d')!; x.filter = 'blur(13px)'; x.fillStyle = '#000'; x.beginPath(); x.roundRect(27, 27, 74, 202, 18); x.fill(); return c; })());
const shadow = (): THREE.Mesh => { const m = new THREE.Mesh(new THREE.PlaneGeometry(3, 5.9), new THREE.MeshBasicMaterial({ map: shade, transparent: true, depthWrite: false, opacity: 0.95, polygonOffset: true, polygonOffsetFactor: -4 })); m.rotation.x = -Math.PI / 2; m.position.y = 0.03; m.renderOrder = 1; return m; };
const sw = $('#paints'); for (const [c, n] of PAINTS) { const b = document.createElement('button'); b.style.setProperty('--c', c); b.ariaLabel = n; b.ariaPressed = String(c === paint); b.onclick = () => { paint = c; show?.paint.color.set(c); for (const o of sw.children) o.ariaPressed = String(o === b); try { localStorage.setItem('se.paint', c); } catch { /* storage blocked */ } }; sw.append(b); }

// ---- race view ----
type View = { sim: CarSim; near: Car; far: Car; root: THREE.Group; lean: number; pitch: number; v: number };
let race: Race | undefined, world: World | undefined, mirror: Mirror | undefined, views: View[] = [], auto: Rival | undefined, mode: 'garage' | 'load' | 'race' = 'garage', acc = 0, beat = 4, nightEnv: THREE.Texture | undefined, spin = -0.62;
const lampA = new THREE.PointLight(0xffa552, 24, 22, 1.7), lampB = lampA.clone(), head = new THREE.SpotLight(0xe6eeff, 11, 75, 0.42, 0.7, 0.5), hemi = new THREE.HemisphereLight(0x32406a, 0x2a1a10, 1.1), moon = new THREE.DirectionalLight(0x7d92cc, 0.35); moon.position.set(-6, 5, -7);
const flame = new THREE.Sprite(new THREE.SpriteMaterial({ color: 0x6aa8ff, blending: THREE.AdditiveBlending, depthWrite: false })), camPos = new THREE.Vector3(), look = new THREE.Vector3(); let camYaw = 0, fov = 52;
const makeNight = (): THREE.Texture => { const s = new THREE.Scene(); s.background = new THREE.Color(0x070a16); const add = (w: number, h: number, p: [number, number, number], c: number, k: number): void => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(0, 0, 0); s.add(m); };
  for (let i = -4; i <= 4; i++) { add(1.5, 1.8, [10, 1.6, i * 3], 0xff9838, 3.2); add(1, 1.3, [10, 5, i * 3 + 1], 0xffa850, 1.1); add(0.5, 0.5, [-7, 5, i * 5], 0xffb060, 9); add(0.5, 0.5, [7, 7, i * 5 + 2], 0xffb060, 9); } add(30, 3, [-16, 1.2, 0], 0x25407a, 0.9); add(20, 9, [0, 14, 0], 0x1a2550, 0.8);
  const f = new THREE.Mesh(new THREE.CircleGeometry(30, 24), new THREE.MeshBasicMaterial({ color: 0x0b0906 })); f.rotation.x = -Math.PI / 2; f.position.y = -1; s.add(f); const g = new THREE.PMREMGenerator(r), t = g.fromScene(s, 0.02).texture; g.dispose(); return t; };

const showGarage = async (): Promise<void> => {
  mode = 'garage'; race = undefined; document.body.dataset.mode = 'garage'; sound.play(false); scene.clear(); scene.add(garage); scene.environment = studio; scene.environmentIntensity = 1; scene.fog = null; scene.background = new THREE.Color(0x0a0b0d); r.toneMappingExposure = 1.05; bloom.strength = 0.22;
  if (!show) { show = new Car(await loadCar('hero'), { paint }); show.add(shadow()); show.setWheels(0.3, 0.32); garage.add(show); } show.paint.color.set(paint);
};
const startRace = async (): Promise<void> => {
  mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = T.load; void sound.start();
  const [near, far] = await Promise.all([loadCar('race'), loadCar('far')]);
  race = new Race(); auto = new Rival(race.player, 0.98, 3.2); scene.clear(); world ??= new World(race.track); mirror ??= new Mirror(touch ? 512 : 768); nightEnv ??= makeNight();
  scene.environment = nightEnv; scene.environmentIntensity = 1.5; scene.background = null; scene.fog = new THREE.FogExp2(0x0c0b14, 0.0021); r.toneMappingExposure = 1.15; bloom.strength = 0.42;
  scene.add(world.group, hemi, moon, lampA, lampB, head, head.target); const cols = ['#c8780c', '#c4c6c8', '#0f4a45', paint];
  views = race.cars.map((sim, i) => { const root = new THREE.Group(), n = new Car(near, { paint: cols[i] }), f = new Car(far, { paint: cols[i] }); root.add(n, f, shadow()); scene.add(root); return { sim, near: n, far: f, root, lean: 0, pitch: 0, v: 0 }; });
  flame.material.map ??= world.glow; flame.material.needsUpdate = true; flame.position.set(0, 0.34, 2.4); views[3].root.add(flame);
  const p = race.player;  beat = 4; acc = 0;
  if (test) for (const end = Number(q.get('skip') ?? 0); race.clock < end && !(race.player.done && race.clock > race.player.done + 1.5);) race.step(1 / 120, auto.drive(race.track, race.cars, race.player, race.clock)); last = performance.now(); camYaw = p.h; mode = 'race'; document.body.dataset.mode = 'race'; $('#lapname').textContent = T.lap; sound.play(true);
};
$('#start').onclick = () => void startRace(); $('#again').onclick = () => void startRace(); $('#back').onclick = () => void showGarage();
$('#mute').onclick = () => { sound.setMuted(!sound.muted); $('#mute').classList.toggle('off', sound.muted); };

// ---- HUD ----
const map = $<HTMLCanvasElement>('#map'), mc = map.getContext('2d')!, ARC = 2 * Math.PI * 52 * 0.75; let mapT = 0;
const fmt = (t: number): string => { const m = Math.max(0, t); return `${Math.floor(m / 60)}:${(m % 60).toFixed(2).padStart(5, '0')}`; };
const hud = (dt: number, rev: number): void => {
  const c = race!.player, k = Math.round(c.speed * 3.6); $('#kmh').textContent = String(k); $('#pos').textContent = String(race!.position()); $('#lap').textContent = `${Math.min(LAPS, Math.max(1, c.lap + 1))}/${LAPS}`; $('#time').textContent = fmt(c.done || race!.clock);
  $<SVGCircleElement>('#rev').style.strokeDashoffset = String(ARC * (1 - rev)); $<SVGCircleElement>('#rev').style.stroke = rev > 0.9 ? '#ff4a3a' : '#fff'; $('#fill').style.transform = `scaleX(${c.nitro.toFixed(3)})`; $('#nitro').classList.toggle('ready', c.nitro > 0.25);
  const cd = Math.ceil(-race!.clock); if (race!.phase === 'grid' && cd < beat && cd <= 3) { beat = cd; const e = $('#count'); e.textContent = String(cd); e.classList.remove('pop'); void e.offsetWidth; e.classList.add('pop'); sound.shot('countdown_beep', 0.7); }
  if (race!.phase !== 'grid' && beat > 0) { beat = 0; const e = $('#count'); e.textContent = T.go; e.classList.remove('pop'); void e.offsetWidth; e.classList.add('pop'); sound.shot('countdown_go', 0.8); }
  if (race!.phase === 'finish' && document.body.dataset.mode === 'race' && race!.clock > c.done + 1.6) { document.body.dataset.mode = 'done'; release(); $('#result').textContent = race!.result === 1 ? T.win : T.place(race!.result); $('#rtime').textContent = fmt(c.done); }
  if ((mapT -= dt) < 0) { mapT = 0.06; const t = race!.track, X = (x: number): number => 14 + (x + 16) * 0.46, Z = (z: number): number => 12 + (z + 604) * 0.235; mc.clearRect(0, 0, 140, 260); mc.beginPath(); for (let i = 0; i <= t.n; i += 6) mc.lineTo(X(t.x[i % t.n]), Z(t.z[i % t.n])); mc.closePath(); mc.strokeStyle = 'rgba(8,10,16,.7)'; mc.lineWidth = 11; mc.stroke(); mc.strokeStyle = 'rgba(255,255,255,.85)'; mc.lineWidth = 4; mc.stroke();
    for (const v of race!.cars) { mc.beginPath(); mc.arc(X(v.x), Z(v.z), v === c ? 7.5 : 5, 0, 7); mc.fillStyle = v === c ? '#ff3b30' : '#ffc35c'; mc.fill(); } }
};

// ---- frame ----
const GEAR = [0, 15, 25, 36, 48, 60, 84], gearRev = (v: number): number => { let g = 1; while (g < 6 && v > GEAR[g]) g++; const lo = g === 1 ? 0 : GEAR[g - 1] * 0.62; return Math.min(1, 0.12 + (0.88 * (v - lo)) / (GEAR[g] - lo)); };
let last = performance.now(), slow = 0, frames = 0, tick = 0;
const raceFrame = (dt: number): void => {
  const R = race!, me = R.player; acc = Math.min(acc + dt, 0.1); const inp = test ? auto!.drive(R.track, R.cars, me, R.clock) : read(); if (test && q.has('boost')) inp.nitro = true;
  const hit0 = me.hit; while (acc >= 1 / 120) { R.step(1 / 120, inp); acc -= 1 / 120; } if (me.hit > hit0 + 0.12) { sound.shot('impact_light', Math.min(1, me.hit + 0.2)); if (navigator.userActivation?.hasBeenActive) navigator.vibrate?.(20); }
  for (const w of views) {
    const s = w.sim, d = Math.hypot(s.x - cam.position.x, s.z - cam.position.z), close = s === me || d < 20; w.near.visible = close; w.far.visible = !close; w.root.position.set(s.x, 0, s.z); w.root.rotation.y = s.h;
    const v = s.speed, ac = dt > 0 ? (v - w.v) / dt : 0; w.v = v; w.lean += (Math.max(-0.05, Math.min(0.05, -s.yaw * v * 0.0024)) - w.lean) * Math.min(1, dt * 7); w.pitch += (Math.max(-0.022, Math.min(0.018, ac * 0.0016)) - w.pitch) * Math.min(1, dt * 6);
    const c = close ? w.near : w.far; c.body.rotation.set(w.pitch, 0, w.lean); c.setWheels(s.roll, -s.steer * (0.42 - Math.min(0.32, v * 0.005)) - s.drift * s.steer * -0.35); c.setBrake(s.braking);
  }
  flame.visible = me.boosting; if (me.boosting) { const k = 0.55 + Math.random() * 0.3; flame.scale.set(k, k * 0.75, 1); }
  // Camera follows the travel direction, so a drift shows the car's flank
  const v = me.speed, dir = v > 4 ? Math.atan2(-me.vx, -me.vz) : me.h, mix = me.h + Math.atan2(Math.sin(dir - me.h), Math.cos(dir - me.h)) * 0.65; camYaw += Math.atan2(Math.sin(mix - camYaw), Math.cos(mix - camYaw)) * Math.min(1, dt * 6.5);
  const tall = innerHeight > innerWidth, back = (tall ? 7.6 : 5.7) + (me.boosting ? 0.7 : 0) + v * 0.007, high = tall ? 2.7 : 1.95; camPos.set(me.x + Math.sin(camYaw) * back, high, me.z + Math.cos(camYaw) * back); const n = R.track.near(camPos.x, camPos.z, me.idx), lim = 11.5; if (Math.abs(n.d) > lim) { const o = Math.abs(n.d) - lim, g = Math.sign(n.d); camPos.x += n.tz * g * o; camPos.z -= n.tx * g * o; }
  cam.position.copy(camPos); if (me.hit > 0.2) cam.position.y += Math.sin(performance.now() * 0.06) * me.hit * 0.035; look.set(me.x - Math.sin(camYaw) * 7, 0.95, me.z - Math.cos(camYaw) * 7); cam.lookAt(look);
  fov += ((tall ? 64 : 53) + v * 0.12 + (me.boosting ? 6 : 0) - fov) * Math.min(1, dt * 4); if (Math.abs(cam.fov - fov) > 0.02) { cam.fov = fov; cam.updateProjectionMatrix(); }
  // The two nearest lamps light the player's paint as they pass
  if (world!.lamps.length) { let a = 0, b = 0, da = 1e9, db = 1e9; world!.lamps.forEach((l, i) => { const e = (l.x - me.x) ** 2 + (l.z - me.z) ** 2; if (e < da) { db = da; b = a; da = e; a = i; } else if (e < db) { db = e; b = i; } }); lampA.position.copy(world!.lamps[a]); lampB.position.copy(world!.lamps[b]); }
  head.position.set(me.x - Math.sin(me.h) * 2.7, 0.75, me.z - Math.cos(me.h) * 2.7); head.target.position.set(me.x - Math.sin(me.h) * 26, -0.4, me.z - Math.cos(me.h) * 26); world!.time.value += dt;
  const rev = R.phase === 'grid' ? 0.2 + inp.throttle * 0.45 : gearRev(v), slip = Math.min(1, me.drift + Math.max(0, me.hit - 0.3)); sound.engine(rev, inp.throttle, v > 8 ? slip : 0, me.boosting, false); hud(dt, rev);
};
const drawMirror = (): void => {
  const lod = views.map(w => [w, w.near.visible] as const); for (const [w] of lod) { w.far.visible = true; w.near.visible = false; const s = w.sim; w.far.setWheels(s.roll, 0); w.far.setBrake(s.braking); } mirror!.render(r, scene, cam, world!, []); for (const [w, c] of lod) { w.near.visible = c; w.far.visible = !c; }
};
const frame = (now: number): void => {
  requestAnimationFrame(frame); const dt = Math.min(0.1, (now - last) / 1000); last = now;
  if (mode === 'race') raceFrame(test ? 1 / 30 : dt);
  else if (mode === 'garage') { spin += dt * 0.16; const tall = innerHeight > innerWidth, d = tall ? 12.5 : 7.4; cam.position.set(Math.sin(spin) * -d, 1.45, Math.cos(spin) * -d); cam.fov = 34; cam.lookAt(0, tall ? 0.2 : 0.42, 0); cam.updateProjectionMatrix(); sound.engine(0, 0, 0, false, true); }
  else return;
  r.info.reset(); if (mode === 'race') drawMirror(); fx.render(dt); (window as unknown as { __frames: number }).__frames = ++frames; (window as unknown as { __race: unknown }).__race = race && { phase: race.phase, clock: race.clock, pos: race.position(), d: race.player.d, kmh: race.player.speed * 3.6, lap: race.player.lap, calls: r.info.render.calls, tris: r.info.render.triangles };
  // Hold the frame rate: after a second below 50 fps the picture is drawn at a lower resolution
  if (!test && mode === 'race' && !q.has('scale')) { slow = slow * 0.97 + dt * 0.03; if (++tick > 90) { if (slow > 0.02 && scale > 0.75) { scale = Math.max(0.75, scale * 0.85); fit(); tick = 0; } } }
};
document.addEventListener('visibilitychange', () => { last = performance.now(); if (document.hidden) sound.play(false); else if (mode === 'race') sound.play(true); });
await showGarage(); if (q.has('race') || test) await startRace(); requestAnimationFrame(frame);
