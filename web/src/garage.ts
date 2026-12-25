/** Garage mode: the hall, the car on the turntable, the orbiting camera and the collection strip. The words and buttons around it are screens/screens.ts. */
import * as THREE from 'three';
import type { Look } from './career';
import { Car, loadCar } from './car/car';
import { livery, type Livery } from './car/look';
import { FLEET, READY, type CarId } from './car/fleet';
import { $, bloom, cam, r, scene, test } from './ctx';
import { carCard, coverCard } from './garage/cards';
import { Hall, StaticCar } from './garage/hall';
import { T } from './screens/text';

const HERO = 'race', TILT = -0.62; // HERO: the 210k model took the frame past 350k triangles for no difference at this size. TILT: the car's resting angle, nose to the lower left
type Shown = { root: THREE.Group; car: Car; low: Car; proxy: StaticCar; stripe: Livery; worn: string; shade: THREE.Texture };

export class Garage {
  car: CarId = 'kagero'; paint = FLEET.kagero.paint; private readonly hall = new Hall(); private readonly show = new Map<CarId, Promise<Shown>>(); private now?: Shown; private ready?: Promise<void>; private want = 0;
  /** Camera angle round the car, turntable angle, height, and their speeds after a flick. */
  private yaw = 0; private table = 0; private high = 1.02; private vy = 0; private idle = 0; private drag?: { id: number; x: number; y: number }; private readonly eye = new THREE.Vector3();
  /** Set by the screens: a card was tapped, and which car is now the one on show. */
  onpick: (id: CarId) => void = id => void this.select(id);
  look?: Look; private turnTo?: number;
  /** The main menu's camera: low, slow, always moving. */
  drama = false;
  constructor() { if (test) Object.assign(window, { __garage: this }); this.cards(); this.orbit(); addEventListener('resize', () => requestAnimationFrame(this.measure)); }

  // ---------- panel
  setPaint(hex: string): void { this.paint = hex; this.colour(); }
  /** The car on show wears this from now on; nothing is saved here. */
  setLook(look: Look | undefined): void { this.look = look; this.colour(); }
  /** Turns the car so that the part being chosen faces the camera; a drag takes over. */
  aim(angle: number | undefined): void { this.turnTo = angle; this.vy = 0; }
  private colour(): void { const s = this.now; if (!s) return; this.dress(s); s.car.paint.color.set(this.paint); s.proxy.paint.color.set(this.paint); }
  /** The mirror image is a second, flat copy of the car: its shapes are rebuilt when the look changes, its materials stay. */
  private dress(s: Shown): void {
    s.car.dress(this.look); const worn = JSON.stringify(this.look ?? {}); if (worn === s.worn) return; s.worn = worn;
    s.low.dress(this.look); const next = new StaticCar(s.low, this.paint);
    (s.proxy.children as THREE.Mesh[]).forEach((m, i) => { const n = next.children[i] as THREE.Mesh; m.geometry.dispose(); m.geometry = n.geometry; (n.material as THREE.Material).dispose(); });
    s.stripe.uStripe.value = this.look?.stripe ?? 0; s.stripe.uStripeC.value.set(this.look?.stripeColor ?? '#e9e9e4');
  }
  private cards(): void {
    const s = $('#strip'); for (const e of READY()) { const b = document.createElement('button'); b.className = 'card'; b.dataset.id = e.id; b.innerHTML = `<i></i><u></u><span lang="en">${e.name}</span><em aria-label="${T.grade} ${e.grade}">${e.grade}</em>`; b.onclick = () => this.onpick(e.id); s.append(b); }
    const d = document.createElement('div'); d.className = 'card soon'; d.innerHTML = `<i></i><span>${T.soon}</span>`; s.append(d);
  }
  /** Marks the chosen card and scrolls it to the middle of the strip (the page itself must not move). */
  reveal(smooth = true): void {
    const s = $('#strip'); for (const b of s.querySelectorAll<HTMLElement>('button')) { const on = b.dataset.id === this.car; b.ariaPressed = String(on); if (on) s.scrollTo({ left: b.offsetLeft - s.offsetLeft - (s.clientWidth - b.offsetWidth) / 2, behavior: smooth ? 'smooth' : 'auto' }); }
  }
  /** Slides the whole picture so the car stays clear of a panel: in pixels, + moves the car left. */
  shift(x: number): void { this.pan = x; if (!x) { this.at = 0; cam.clearViewOffset(); } }
  /** The car swings in again, for the moment it becomes yours. */
  swingIn(): void { this.arrive = 1; }

  // ---------- cars
  private get(id: CarId): Promise<Shown> {
    let p = this.show.get(id); if (!p) this.show.set(id, (p = Promise.all([loadCar(id, HERO), loadCar(id, 'far')]).then(([m, f]) => { const root = new THREE.Group(), car = new Car(m, { id }), low = new Car(f, { id }); car.setWheels(0.3, 0.3); low.setWheels(0.3, 0.3); const proxy = new StaticCar(low, FLEET[id].paint), stripe = livery(proxy.paint, id); proxy.visible = false; root.add(car, proxy); const s = { root, car, low, proxy, stripe, worn: '{}', shade: this.hall.shadowFor(id) }; this.warm(s); return s; }))); this.show.delete(id); this.show.set(id, p); this.trim(); return p;
  }
  /** Nine cars at full detail would fill a phone: the last three looked at stay on the GPU, the rest wait as plain data. */
  private trim(): void { for (const [id, p] of [...this.show].slice(0, -3)) { if (id === this.car) continue; this.show.delete(id); void p.then(s => { if (s === this.now) return; s.root.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) m.geometry.dispose(); }); s.shade.dispose(); }).catch(() => undefined); } }
  /** Uploads a freshly loaded car while the old one is still on show, so the swap itself costs no frame. */
  private warm(s: Shown): void { const t = new THREE.WebGLRenderTarget(8, 8, { type: THREE.HalfFloatType }), w = new THREE.Scene(), c = new THREE.PerspectiveCamera(60, 1, 0.1, 20), was = r.getRenderTarget(); w.environment = this.hall.env; c.position.set(5, 2, 5); c.lookAt(0, 0, 0); s.proxy.visible = true; w.add(s.root); r.setRenderTarget(t); r.render(w, c); r.setRenderTarget(was); s.proxy.visible = false; w.remove(s.root); r.initTexture(s.shade); t.dispose(); }
  /** Puts a car on the turntable. The old one stays until the new one is loaded, and for good if it cannot be. */
  async select(id: CarId): Promise<void> {
    if (!FLEET[id].ready) id = 'kagero'; const ask = ++this.want, before = this.car, swap = !!this.now && before !== id; this.car = id; this.reveal();
    const s = await this.get(id).catch(e => { this.show.delete(id); if (!this.now) throw e; console.warn(e); }); if (ask !== this.want) return; if (!s) { this.car = before; this.reveal(); return; }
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
    v.addEventListener('pointerdown', e => { if (!on() || this.drag) return; this.turnTo = undefined; this.drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; v.setPointerCapture(e.pointerId); this.vy = 0; });
    v.addEventListener('pointermove', e => { const d = this.drag; if (!d || d.id !== e.pointerId) return; const k = 3.4 / Math.min(innerWidth, 900), dx = (e.clientX - d.x) * k; this.swing(dx); this.vy = this.vy * 0.6 + dx * 60 * 0.4; this.high = THREE.MathUtils.clamp(this.high + (e.clientY - d.y) * 0.006, 0.5, 2.5); d.x = e.clientX; d.y = e.clientY; this.idle = 0; });
    for (const n of ['pointerup', 'pointercancel']) v.addEventListener(n, e => { if (this.drag?.id === (e as PointerEvent).pointerId) this.drag = undefined; });
  }
  /** A drag moves the camera while the hall allows it; the nearer its limit, the more the turntable turns instead. */
  private swing(a: number): void { const lim = 0.62, room = Math.max(0, 1 - Math.max(0, (-Math.sign(a) * this.yaw) / lim) ** 2) * 0.55; this.yaw = THREE.MathUtils.clamp(this.yaw - a * room, -lim, lim); this.table += a * (1 - room); }
  /** Takes over the shared scene. */
  async enter(): Promise<void> {
    scene.clear(); await (this.ready ??= this.first()); scene.clear(); scene.add(this.hall.group); scene.environment = this.hall.env; scene.environmentIntensity = 1.25; scene.fog = null; scene.background = null; r.toneMappingExposure = 1.15; bloom.strength = 0.13; this.hall.attach(); await this.select(this.car); requestAnimationFrame(() => { this.measure(); this.reveal(false); });
  }
  frame(dt: number): void {
    if (this.pan || this.at) { this.at += (this.pan - this.at) * Math.min(1, dt * 7); if (Math.abs(this.pan - this.at) < 0.5) this.at = this.pan; cam.setViewOffset(innerWidth, innerHeight, this.at, 0, innerWidth, innerHeight); }
    this.idle += dt; if (!this.drag && Math.abs(this.vy) > 0.01) { this.swing(this.vy * dt); this.vy *= Math.exp(-dt * 3.2); }
    if (this.turnTo !== undefined) { const off = THREE.MathUtils.euclideanModulo(this.turnTo - this.table + Math.PI, Math.PI * 2) - Math.PI; this.table += off * Math.min(1, dt * 5); }
    const t = (this.time += dt), drama = this.drama, yaw = this.yaw + (drama ? Math.sin(t * 0.085) * 0.34 : Math.sin(t * 0.13) * 0.055), tall = innerHeight > innerWidth * 1.05, wide = innerWidth / innerHeight, high = drama ? 0.66 + Math.sin(t * 0.11) * 0.22 : this.high + Math.sin(t * 0.17) * 0.03;
    if (drama && !this.drag) this.table += dt * 0.07;
    // The visible width stays the car's width on any screen shape; the hall's walls stop the camera
    const fov = (tall ? 44 : 34) + (drama ? Math.sin(t * 0.07) * 2.5 - 2 : 0), want = tall ? 11.4 : Math.max(7.6, 8.35 * Math.min(1.35, 1.72 / wide) ** 0.9), d = Math.min(want, 9.4 / Math.max(0.01, Math.abs(Math.sin(yaw))), 13 / Math.cos(yaw)); this.arrive *= Math.exp(-dt * 3.4); this.hall.turn(this.table - this.arrive * 1.5 + Math.PI + TILT); // a new car swings in and settles
    this.eye.set(Math.sin(yaw) * d, high, Math.cos(yaw) * d); cam.position.copy(this.eye); if (Math.abs(cam.fov - fov) > 0.01) { cam.fov = fov; cam.updateProjectionMatrix(); } 
    // Upright screens: tilt so that the turntable's front edge always ends just above the car's name, whatever the notch and home bar take
    const edge = tall ? Math.atan((high + 0.07) / (d - 3.2)) - Math.atan((2 * Math.tan((fov * Math.PI) / 360) * (this.name - 22 - innerHeight / 2)) / innerHeight) : 0; cam.lookAt(tall ? -0.12 : -0.06, tall ? high - Math.tan(edge) * d : 0.74 - (high - 1) * 0.22, 0);
  }
  private time = 0; private arrive = 0; private name = 0; private pan = 0; private at = 0;
  /** Where the car's name begins, for the upright framing; unchanged while another screen hides it. */
  readonly measure = (): void => { this.name = $(this.drama ? '#m-list' : '#g-maker').getBoundingClientRect().top || this.name; };
}
