/** Race effects: road spray off wet tyres, drift smoke, contact sparks. Two draw calls, fixed pools, no allocation per frame. */
import * as THREE from 'three';
import { FLEET, type CarId } from '../car/fleet';
import type { CarSim } from './sim';

const VERT = `attribute float size; attribute float alpha; attribute vec3 tint; uniform float uScale; varying float vA; varying vec3 vC;
void main() { vec4 mv = modelViewMatrix * vec4(position, 1.0); gl_Position = projectionMatrix * mv; gl_PointSize = min(260.0, size * uScale / max(0.5, -mv.z)); vA = alpha * smoothstep(2.0, 6.5, -mv.z); vC = tint; }`; // particles fade out before they reach the lens
const FRAG = `uniform sampler2D uMap; varying float vA; varying vec3 vC;
void main() { float m = texture2D(uMap, gl_PointCoord).a; if (vA * m < 0.004) discard; gl_FragColor = vec4(vC, vA * m); }`;

/** One pool of point sprites. Particles live in flat typed arrays; dead ones have zero alpha. */
class Pool {
  readonly points: THREE.Points; private readonly geo = new THREE.BufferGeometry(); private next = 0;
  private readonly pos: Float32Array; private readonly vel: Float32Array; private readonly life: Float32Array; private readonly max: Float32Array;
  private readonly size: Float32Array; private readonly grow: Float32Array; private readonly alpha: Float32Array; private readonly a0: Float32Array; private readonly tint: Float32Array;
  constructor(readonly n: number, map: THREE.Texture, additive: boolean, private readonly gravity: number, private readonly drag: number) {
    this.pos = new Float32Array(n * 3); this.vel = new Float32Array(n * 3); this.tint = new Float32Array(n * 3);
    this.life = new Float32Array(n); this.max = new Float32Array(n).fill(1); this.size = new Float32Array(n); this.grow = new Float32Array(n); this.alpha = new Float32Array(n); this.a0 = new Float32Array(n);
    this.geo.setAttribute('position', new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
    this.geo.setAttribute('size', new THREE.BufferAttribute(this.size, 1).setUsage(THREE.DynamicDrawUsage));
    this.geo.setAttribute('alpha', new THREE.BufferAttribute(this.alpha, 1).setUsage(THREE.DynamicDrawUsage));
    this.geo.setAttribute('tint', new THREE.BufferAttribute(this.tint, 3).setUsage(THREE.DynamicDrawUsage));
    const mat = new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, uniforms: { uMap: { value: map }, uScale: { value: 400 } }, transparent: true, depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending });
    this.points = new THREE.Points(this.geo, mat); this.points.frustumCulled = false; this.points.renderOrder = 2;
  }
  set scale(v: number) { (this.points.material as THREE.ShaderMaterial).uniforms.uScale.value = v; }
  emit(x: number, y: number, z: number, vx: number, vy: number, vz: number, life: number, size: number, grow: number, alpha: number, c: THREE.Color): void {
    const i = this.next, j = i * 3; this.next = (i + 1) % this.n;
    this.pos[j] = x; this.pos[j + 1] = y; this.pos[j + 2] = z; this.vel[j] = vx; this.vel[j + 1] = vy; this.vel[j + 2] = vz;
    this.life[i] = life; this.max[i] = life; this.size[i] = size; this.grow[i] = grow; this.a0[i] = alpha; this.alpha[i] = alpha; this.tint[j] = c.r; this.tint[j + 1] = c.g; this.tint[j + 2] = c.b;
  }
  step(dt: number): void {
    const k = Math.max(0, 1 - this.drag * dt);
    for (let i = 0; i < this.n; i++) {
      if (this.life[i] <= 0) { this.alpha[i] = 0; continue; }
      const j = i * 3; this.life[i] -= dt; const t = 1 - this.life[i] / this.max[i];
      this.vel[j] *= k; this.vel[j + 1] = this.vel[j + 1] * k - this.gravity * dt; this.vel[j + 2] *= k;
      this.pos[j] += this.vel[j] * dt; this.pos[j + 1] = Math.max(0.05, this.pos[j + 1] + this.vel[j + 1] * dt); this.pos[j + 2] += this.vel[j + 2] * dt;
      this.size[i] += this.grow[i] * dt; this.alpha[i] = this.a0[i] * (t < 0.12 ? t / 0.12 : (1 - t) * (1 - t) / 0.774); // quick fade-in, slow fade-out
    }
    for (const a of ['position', 'size', 'alpha', 'tint']) this.geo.getAttribute(a).needsUpdate = true;
  }
  clear(): void { this.life.fill(0); this.alpha.fill(0); this.geo.getAttribute('alpha').needsUpdate = true; }
}

const SPRAY = new THREE.Color(0.62, 0.66, 0.74), SMOKE = new THREE.Color(0.55, 0.52, 0.5), SPARK = new THREE.Color(1.0, 0.55, 0.18);
const tmp = new THREE.Color();
type Rider = { sim: CarSim; id: CarId; spray: number; smoke: number; spark: number };

/** Owned by RaceView. Reads CarSim values, never writes them. */
export class Fx {
  readonly group = new THREE.Group(); private readonly mist: Pool; private readonly hot: Pool; private riders: Rider[] = []; private rnd = 1;
  constructor(map: THREE.Texture, phone: boolean) {
    this.mist = new Pool(phone ? 420 : 700, map, false, -0.15, 1.4); this.hot = new Pool(phone ? 90 : 160, map, true, 9, 0.6);
    this.group.add(this.mist.points, this.hot.points);
  }
  private random(): number { this.rnd = (this.rnd * 16807) % 2147483647; return this.rnd / 2147483647; }
  reset(cars: { sim: CarSim; id: CarId }[]): void { this.mist.clear(); this.hot.clear(); this.riders = cars.map(c => ({ ...c, spray: 0, smoke: 0, spark: 0 })); }
  /** scale: pixels per metre at one metre away (canvas height / (2 tan(fov/2))). near: cars close enough to show effects for. */
  frame(dt: number, scale: number, near: (s: CarSim) => boolean, player: CarSim): void {
    this.mist.scale = scale; this.hot.scale = scale;
    for (const w of this.riders) {
      const s = w.sim, v = s.speed; if (!near(s)) continue;
      const d = FLEET[w.id].dim, back = (d.axleR - d.axleF) / 2 + 0.1, half = d.trackR + 0.05, ch = Math.cos(s.h), sh = Math.sin(s.h), me = s === player;
      const at = (lx: number, lz: number): [number, number] => [s.x + lx * ch + lz * sh, s.z - lx * sh + lz * ch];
      // Wet road: a fan of fine spray behind each rear tyre, more with speed
      w.spray += dt * Math.max(0, v - 9) * (me ? 1.5 : 1.1);
      while (w.spray > 1) { w.spray -= 1; for (const side of [-1, 1]) { const [x, z] = at(side * half, back + 0.25); tmp.copy(SPRAY).multiplyScalar(0.85 + this.random() * 0.3);
        this.mist.emit(x, 0.15, z, s.vx * 0.72 + (this.random() - 0.5) * 1.6 + side * ch * 0.9, 0.7 + this.random() * 1.3, s.vz * 0.72 + (this.random() - 0.5) * 1.6 - side * sh * 0.9, 0.4 + this.random() * 0.25, 0.3, 2.2, 0.1, tmp); } }
      // Drift and wheelspin: thick smoke that hangs in the air
      const burn = Math.max(s.drift, s.slip > 0.35 ? s.slip : 0); w.smoke += dt * burn * (me ? 42 : 26);
      while (w.smoke > 1) { w.smoke -= 1; for (const side of [-1, 1]) { const [x, z] = at(side * half, back); tmp.copy(SMOKE).multiplyScalar(0.8 + this.random() * 0.35);
        this.mist.emit(x, 0.3, z, s.vx * 0.18 + (this.random() - 0.5) * 1.4, 0.4 + this.random() * 0.7, s.vz * 0.18 + (this.random() - 0.5) * 1.4, 1.4 + this.random() * 0.8, 0.7, 2.4, 0.3 + 0.12 * burn, tmp); } }
      // Rubbing a wall or another car: sparks from the touched side
      const rub = Math.max(s.scrape, s.hit > 0.35 ? s.hit : 0); w.spark += dt * rub * (v > 6 ? 90 : 0);
      while (w.spark > 1) { w.spark -= 1; const [x, z] = at(s.hitSide * (half + 0.15), (this.random() - 0.3) * 2.4);
        this.hot.emit(x, 0.25 + this.random() * 0.3, z, s.vx * 0.75 + (this.random() - 0.5) * 5, 1.5 + this.random() * 3, s.vz * 0.75 + (this.random() - 0.5) * 5, 0.22 + this.random() * 0.2, 0.09, -0.15, 0.95, SPARK); }
    }
    this.mist.step(dt); this.hot.step(dt);
  }
}
