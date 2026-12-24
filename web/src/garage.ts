/** Garage mode: the room, the car on show, car and paint choice, and the garage screen's HTML (#garage). */
import * as THREE from 'three';
import { Car, loadCar } from './car/car';
import { FLEET, READY, type CarId } from './car/fleet';
import { $, TR, bloom, cam, r, scene, shadow, touch } from './ctx';
import { studioEnv } from './studio';

const PAINTS: [string, string][] = [['#8e0f1e', 'Kırmızı'], ['#1f3560', 'Lacivert'], ['#c4c6c8', 'Gümüş'], ['#0c0d0f', 'Siyah'], ['#0f4a45', 'Petrol'], ['#c8780c', 'Amber']];
const T = TR ? { race: 'Yarışa başla', credits: 'Yapımcılar', hint: 'Yön: ← →   Gaz: ↑   Fren ve drift: ↓   Nitro: boşluk', touch: 'Gaz otomatik. Virajda fren + yön ile drift yap, nitro dolsun.' }
  : { race: 'Start race', credits: 'Credits', hint: 'Steer: ← →   Throttle: ↑   Brake and drift: ↓   Nitro: space', touch: 'Throttle is automatic. Brake and steer into a bend to drift and fill the nitro.' };
const saved = (k: string): string | null => { try { return localStorage.getItem(k); } catch { return null; } };
const save = (k: string, v: string): void => { try { localStorage.setItem(k, v); } catch { /* storage blocked */ } };

export class Garage {
  readonly room = new THREE.Group(); car: CarId = 'kagero'; paint: string; private readonly env = studioEnv(r); private spin = -0.62; private show = new Map<CarId, Car>();
  constructor() {
    const c = saved('se.car') as CarId | null; if (c && FLEET[c]?.ready) this.car = c; this.paint = saved('se.paint') ?? FLEET[this.car].paint;
    $('#start').textContent = T.race; $('#credits summary').textContent = T.credits; $('#hint').textContent = touch ? T.touch : T.hint;
    this.build(); this.paints(); $('#prev').onclick = () => void this.step(-1); $('#next').onclick = () => void this.step(1); addEventListener('keydown', e => { if (document.body.dataset.mode !== 'garage') return; if (e.key === 'ArrowLeft' || e.key === 'a') void this.step(-1); if (e.key === 'ArrowRight' || e.key === 'd') void this.step(1); });
  }
  private build(): void {
    const garage = this.room;
    const floor = new THREE.Mesh(new THREE.CircleGeometry(16, 64), new THREE.MeshStandardMaterial({ color: 0x17181b, roughness: 0.34, metalness: 0.3 })); floor.rotation.x = -Math.PI / 2; garage.add(floor);
    const wall = new THREE.Mesh(new THREE.CylinderGeometry(15, 15, 9, 48, 1, true), new THREE.MeshStandardMaterial({ color: 0x23252a, roughness: 0.8, side: THREE.BackSide })); wall.position.y = 4.4; garage.add(wall);
    const strip = new THREE.MeshBasicMaterial({ color: new THREE.Color(0xfff1dd).multiplyScalar(2.2) }); for (let i = 0; i < 9; i++) { const a = (i / 9) * Math.PI * 2, m = new THREE.Mesh(new THREE.BoxGeometry(0.12, 5.2, 0.06), strip); m.position.set(Math.sin(a) * 14.8, 3.2, Math.cos(a) * 14.8); m.lookAt(0, 3.2, 0); garage.add(m); }
    for (const x of [-1.9, 1.9]) { const m = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.05, 6.5), strip); m.position.set(x, 4.6, 0); garage.add(m); }
  }
  private paints(): void {
    const sw = $('#paints'); for (const [c, n] of PAINTS) { const b = document.createElement('button'); b.style.setProperty('--c', c); b.ariaLabel = n; b.ariaPressed = String(c === this.paint); b.onclick = () => { this.paint = c; this.show.get(this.car)?.paint.color.set(c); for (const o of sw.children) o.ariaPressed = String(o === b); save('se.paint', c); }; sw.append(b); }
  }
  /** Steps through the ready cars; each car opens in its own paint. */
  async step(by: number): Promise<void> {
    const all = READY(), at = all.findIndex(c => c.id === this.car), next = all[(at + by + all.length) % all.length]; if (!next || next.id === this.car) return;
    this.paint = next.paint; save('se.paint', this.paint); await this.select(next.id);
  }
  async select(id: CarId): Promise<void> {
    this.car = id; save('se.car', id); const e = FLEET[id]; $('#garage h1').textContent = `${e.maker} ${e.name}`; $('#kind').textContent = `${e.grade} · ${TR ? e.kind.tr : e.kind.en}`; $('#pick').classList.toggle('one', READY().length < 2);
    let c = this.show.get(id); if (!c) { c = new Car(await loadCar(id, 'hero'), { id }); c.add(shadow()); c.setWheels(0.3, 0.32); this.show.set(id, c); this.room.add(c); }
    c.paint.color.set(this.paint); for (const [k, o] of this.show) o.visible = k === this.car;
    for (const o of $('#paints').children) (o as HTMLElement).ariaPressed = String((o as HTMLElement).style.getPropertyValue('--c') === this.paint);
  }
  /** Takes over the shared scene. */
  async enter(): Promise<void> {
    scene.clear(); scene.add(this.room); scene.environment = this.env; scene.environmentIntensity = 1; scene.fog = null; scene.background = new THREE.Color(0x0a0b0d); r.toneMappingExposure = 1.05; bloom.strength = 0.22; await this.select(this.car);
  }
  frame(dt: number): void {
    this.spin += dt * 0.16; const tall = innerHeight > innerWidth, d = tall ? 12.5 : 7.4; cam.position.set(Math.sin(this.spin) * -d, 1.45, Math.cos(this.spin) * -d); cam.fov = 34; cam.lookAt(0, tall ? 0.2 : 0.42, 0); cam.updateProjectionMatrix();
  }
}
