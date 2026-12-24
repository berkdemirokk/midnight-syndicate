/** Garage mode: the hall, the car on the turntable, the orbiting camera, and the garage screen's HTML (#garage). */
import * as THREE from 'three';
import { Car, loadCar } from './car/car';
import { FLEET, READY, type CarId } from './car/fleet';
import { $, TR, bloom, cam, r, scene, touch } from './ctx';
import { carCard, coverCard } from './garage/cards';
import { Hall, StaticCar } from './garage/hall';
import { stats, type Stats } from './garage/stats';

const PAINTS: [hex: string, tr: string, en: string][] = [['#8e0f1e', 'Kırmızı', 'Red'], ['#1f3560', 'Lacivert', 'Navy'], ['#c4c6c8', 'Gümüş', 'Silver'], ['#0c0d0f', 'Siyah', 'Black'], ['#0f4a45', 'Petrol', 'Petrol green'], ['#c8780c', 'Amber', 'Amber']];
const T = TR ? { race: 'Yarışa başla', credits: 'Yapımcılar', hint: 'Yön ← →, gaz ↑, fren ↓, nitro boşluk. Viraja gir, sonra ↓ tuşuna dokun: drift nitroyu doldurur.', touch: 'Viraja gir, sonra frene dokun: drift nitroyu doldurur.', place: 'İstanbul Garaj', top: 'Maks. hız', sprint: 'Hızlanma 0–100', grip: 'Yol tutuşu', s: 'sn', fleet: 'Koleksiyon', n: (k: number) => `${k} araç`, soon: 'Yakında', paint: 'Renk', grade: 'Sınıf' }
  : { race: 'Start race', credits: 'Credits', hint: 'Steer ← →, throttle ↑, brake ↓, nitro space. Turn into a bend, then tap ↓: drifting fills the nitro.', touch: 'Turn into a bend, then tap brake: drifting fills the nitro.', place: 'Istanbul Garage', top: 'Top speed', sprint: '0–100 km/h', grip: 'Cornering', s: 's', fleet: 'Collection', n: (k: number) => `${k} ${k === 1 ? 'car' : 'cars'}`, soon: 'Soon', paint: 'Paint', grade: 'Class' };
const saved = (k: string): string | null => { try { return localStorage.getItem(k); } catch { return null; } };
const save = (k: string, v: string): void => { try { localStorage.setItem(k, v); } catch { /* storage blocked */ } };
const num = (v: number, d = 0): string => v.toLocaleString(TR ? 'tr' : 'en', { minimumFractionDigits: d, maximumFractionDigits: d });
const HERO = 'race', TILT = -0.62; // HERO: the 210k model took the frame past 350k triangles for no difference at this size. TILT: the car's resting angle, nose to the lower left
type Shown = { root: THREE.Group; car: Car; proxy: StaticCar; shade: THREE.Texture };

export class Garage {
  car: CarId = 'kagero'; paint: string; private readonly hall = new Hall(); private readonly show = new Map<CarId, Promise<Shown>>(); private now?: Shown; private ready?: Promise<void>; private want = 0;
  /** Camera angle round the car, turntable angle, height, and their speeds after a flick. */
  private yaw = 0; private table = 0; private high = 1.02; private vy = 0; private idle = 0; private drag?: { id: number; x: number; y: number }; private readonly eye = new THREE.Vector3();
  constructor() {
    const c = saved('se.car') as CarId | null; if (c && FLEET[c]?.ready) this.car = c; this.paint = saved('se.paint') ?? FLEET[this.car].paint;
    for (const [k, v] of Object.entries({ '#start': T.race, '#credits summary': T.credits, '#hint': touch ? T.touch : T.hint, '#g-place': T.place, '#g-fleet b': T.fleet, '#g-fleet span': T.n(READY().length) })) $(k).textContent = v;
    $('#garage').lang = TR ? 'tr' : 'en'; this.paints(); this.cards(); this.orbit(); this.panel(); addEventListener('resize', () => requestAnimationFrame(this.measure));
  }

  // ---------- panel
  private paints(): void {
    const sw = $('#paints'); sw.setAttribute('aria-label', T.paint); for (const [c, tr, en] of PAINTS) { const b = document.createElement('button'); b.style.setProperty('--c', c); b.ariaLabel = TR ? tr : en; b.ariaPressed = String(c === this.paint); b.onclick = () => { this.paint = c; this.colour(); for (const o of sw.children) o.ariaPressed = String(o === b); save('se.paint', c); }; sw.append(b); }
  }
  private colour(): void { this.now?.car.paint.color.set(this.paint); this.now?.proxy.paint.color.set(this.paint); }
  private cards(): void {
    const s = $('#strip'); for (const e of READY()) { const b = document.createElement('button'); b.className = 'card'; b.dataset.id = e.id; b.innerHTML = `<i></i><span lang="en">${e.name}</span><em aria-label="${T.grade} ${e.grade}">${e.grade}</em>`; b.onclick = () => { void this.select(e.id); b.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' }); }; s.append(b); }
    const d = document.createElement('div'); d.className = 'card soon'; d.innerHTML = `<i></i><span>${T.soon}</span>`; s.append(d);
  }
  /** Text and bars of the chosen car. A bar is the figure against the best in the whole fleet. */
  private panel(): void {
    const e = FLEET[this.car], s = stats(e.spec), all = Object.values(FLEET).map(c => stats(c.spec)), best = (f: (x: Stats) => number, lo = false): number => (lo ? Math.min : Math.max)(...all.map(f));
    $('#g-maker').textContent = e.maker; $('#garage h1').textContent = e.name; $('#g-kind').textContent = TR ? e.kind.tr : e.kind.en;
    $('#g-stats').innerHTML = ([[T.top, `${num(s.top)} km/h`, s.top / best(x => x.top)], [T.sprint, `${num(s.sprint, 1)} ${T.s}`, best(x => x.sprint, true) / s.sprint], [T.grip, `${num(s.grip, 2)} g`, s.grip / best(x => x.grip)]] as [string, string, number][]).map(([a, b, k]) => `<div><dt>${a}</dt><dd>${b}</dd><i style="--k:${Math.max(0.04, 1 - (1 - k) * 3).toFixed(3)}"></i></div>`).join('');
    for (const b of $('#strip').querySelectorAll<HTMLElement>('button')) b.ariaPressed = String(b.dataset.id === this.car);
  }

  // ---------- cars
  private get(id: CarId): Promise<Shown> {
    let p = this.show.get(id); if (!p) this.show.set(id, (p = Promise.all([loadCar(id, HERO), loadCar(id, 'far')]).then(([m, f]) => { const root = new THREE.Group(), car = new Car(m, { id }), low = new Car(f, { id }); car.setWheels(0.3, 0.3); low.setWheels(0.3, 0.3); const proxy = new StaticCar(low, FLEET[id].paint); proxy.visible = false; root.add(car, proxy); const s = { root, car, proxy, shade: this.hall.shadowFor(id) }; this.warm(s); return s; }))); this.show.delete(id); this.show.set(id, p); this.trim(); return p;
  }
  /** Nine cars at full detail would fill a phone: the last three looked at stay on the GPU, the rest wait as plain data. */
  private trim(): void { for (const [id, p] of [...this.show].slice(0, -3)) { if (id === this.car) continue; this.show.delete(id); void p.then(s => { if (s === this.now) return; s.root.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) m.geometry.dispose(); }); s.shade.dispose(); }).catch(() => undefined); } }
  /** Uploads a freshly loaded car while the old one is still on show, so the swap itself costs no frame. */
  private warm(s: Shown): void { const t = new THREE.WebGLRenderTarget(8, 8, { type: THREE.HalfFloatType }), w = new THREE.Scene(), c = new THREE.PerspectiveCamera(60, 1, 0.1, 20), was = r.getRenderTarget(); w.environment = this.hall.env; c.position.set(5, 2, 5); c.lookAt(0, 0, 0); s.proxy.visible = true; w.add(s.root); r.setRenderTarget(t); r.render(w, c); r.setRenderTarget(was); s.proxy.visible = false; w.remove(s.root); r.initTexture(s.shade); t.dispose(); }
  /** Puts a car on the turntable. The old one stays until the new one is loaded, and for good if it cannot be. */
  async select(id: CarId): Promise<void> {
    if (!FLEET[id].ready) id = 'kagero'; const ask = ++this.want, before = this.car, swap = !!this.now && before !== id; this.car = id; save('se.car', id); this.panel();
    const s = await this.get(id).catch(e => { this.show.delete(id); if (!this.now) throw e; console.warn(e); }); if (ask !== this.want) return; if (!s) { this.car = before; save('se.car', before); this.panel(); return; }
    if (this.now !== s) { this.hall.table.clear(); this.hall.table.add(s.root); this.now = s; this.hall.proxy = s.proxy; this.hall.real = s.car; this.hall.show(s.shade); if (swap) this.arrive = 1; } this.colour(); void this.hall.lift(id).catch(e => console.warn(e));
  }
  private async first(): Promise<void> {
    await this.hall.load(); this.hall.light(); this.hall.group.add(this.hall.table); await Promise.all([this.select(this.car), this.hall.lift(this.car)]);
    // Card pictures are taken when a card first scrolls into view, one at a time
    let queue = Promise.resolve(); const seen = new IntersectionObserver(es => { for (const e of es) { if (!e.isIntersecting) continue; seen.unobserve(e.target); const c = e.target as HTMLElement, id = c.dataset.id as CarId | undefined; queue = queue.then(async () => { const u = await (id ? carCard(id, this.hall.env) : coverCard(this.hall.env)); c.querySelector('i')!.style.backgroundImage = `url(${u})`; await new Promise(f => setTimeout(f, 40)); }).catch(x => console.warn(x)); } }, { root: $('#strip'), rootMargin: '0px 80px' }); for (const c of $('#strip').children) seen.observe(c);
  }

  // ---------- camera
  private orbit(): void {
    const v = $('#view'), on = (): boolean => document.body.dataset.mode === 'garage'; v.style.touchAction = 'none';
    v.addEventListener('pointerdown', e => { if (!on() || this.drag) return; this.drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; v.setPointerCapture(e.pointerId); this.vy = 0; });
    v.addEventListener('pointermove', e => { const d = this.drag; if (!d || d.id !== e.pointerId) return; const k = 3.4 / Math.min(innerWidth, 900), dx = (e.clientX - d.x) * k; this.swing(dx); this.vy = this.vy * 0.6 + dx * 60 * 0.4; this.high = THREE.MathUtils.clamp(this.high + (e.clientY - d.y) * 0.006, 0.5, 2.5); d.x = e.clientX; d.y = e.clientY; this.idle = 0; });
    for (const n of ['pointerup', 'pointercancel']) v.addEventListener(n, e => { if (this.drag?.id === (e as PointerEvent).pointerId) this.drag = undefined; });
  }
  /** A drag moves the camera while the hall allows it; the nearer its limit, the more the turntable turns instead. */
  private swing(a: number): void { const lim = 0.62, room = Math.max(0, 1 - Math.max(0, (-Math.sign(a) * this.yaw) / lim) ** 2) * 0.55; this.yaw = THREE.MathUtils.clamp(this.yaw - a * room, -lim, lim); this.table += a * (1 - room); }
  /** Takes over the shared scene. */
  async enter(): Promise<void> {
    scene.clear(); await (this.ready ??= this.first()); scene.clear(); scene.add(this.hall.group); scene.environment = this.hall.env; scene.environmentIntensity = 1.25; scene.fog = null; scene.background = null; r.toneMappingExposure = 1.15; bloom.strength = 0.13; this.hall.attach(); await this.select(this.car); requestAnimationFrame(this.measure);
  }
  frame(dt: number): void {
    this.idle += dt; if (!this.drag && Math.abs(this.vy) > 0.01) { this.swing(this.vy * dt); this.vy *= Math.exp(-dt * 3.2); }
    const t = (this.time += dt), yaw = this.yaw + Math.sin(t * 0.13) * 0.055, tall = innerHeight > innerWidth * 1.05, wide = innerWidth / innerHeight, high = this.high + Math.sin(t * 0.17) * 0.03;
    // The visible width stays the car's width on any screen shape; the hall's walls stop the camera
    const fov = tall ? 44 : 34, want = tall ? 11.4 : Math.max(7.6, 8.35 * Math.min(1.35, 1.72 / wide) ** 0.9), d = Math.min(want, 9.4 / Math.max(0.01, Math.abs(Math.sin(yaw))), 13 / Math.cos(yaw)); this.arrive *= Math.exp(-dt * 3.4); this.hall.turn(this.table - this.arrive * 1.5 + Math.PI + TILT); // a new car swings in and settles
    this.eye.set(Math.sin(yaw) * d, high, Math.cos(yaw) * d); cam.position.copy(this.eye); if (cam.fov !== fov) { cam.fov = fov; cam.updateProjectionMatrix(); } 
    // Upright screens: tilt so that the turntable's front edge always ends just above the car's name, whatever the notch and home bar take
    const edge = tall ? Math.atan((high + 0.07) / (d - 3.2)) - Math.atan((2 * Math.tan((fov * Math.PI) / 360) * (this.name - 22 - innerHeight / 2)) / innerHeight) : 0; cam.lookAt(tall ? -0.12 : -0.06, tall ? high - Math.tan(edge) * d : 0.74 - (high - 1) * 0.22, 0);
  }
  private time = 0; private arrive = 0; private name = 0; private readonly measure = (): void => { this.name = $('#g-maker').getBoundingClientRect().top; };
}
