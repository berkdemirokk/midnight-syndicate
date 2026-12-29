/**
 * Race effects: smoke, wheel spray, sparks, debris, streaks, lamp glows, road light, skid marks and nitro jets. Reads the simulation only.
 * Seven instanced or ring-buffered draws with fixed pools, so nothing is allocated per frame (spray and debris draw only while they show).
 * Overdraw is held down by small pools, a cap on puff size against camera distance and a fade close to the lens. Seeded, so a replayed race draws the same.
 */
import * as THREE from 'three';
import { streetTube } from '../car/paint';
import type { Fittings } from './fittings';
import type { CarSim } from './sim';
import { Chips } from './fx_chips';
import { inst, Puffs, quad } from './fx_smoke';
import { Spray } from './fx_spray';
import { hr } from './world/hour';
import { seeded } from './world/kit';

/** One car as the effects see it: the simulation, where its wheels are, and its own lamps and exhaust tips (car space, -Z forward). */
export interface FxCar extends Fittings {
  sim: CarSim; track: number; rearZ: number;
  shown: boolean; blip: number; // blip: 0-1 throttle stab while waiting on the grid
  /** rolled over in the air: the flat lamp glows would hang where the lamps are not */
  rolled: boolean; bursts: number;
  // effect memory
  em: number; spray: number; boost: number; pop: number; was: boolean; gear: number; hit: number; rub: number; landed: number; wheel: Float32Array;
}
export const fxCar = (sim: CarSim, track: number, rearZ: number, at: Fittings): FxCar =>
  ({ sim, track, rearZ, ...at, shown: true, blip: 0, rolled: false, bursts: 0, em: 0, spray: 0, boost: 0, pop: 0, was: false, gear: 1, hit: 0, rub: 0, landed: 0, wheel: new Float32Array(8).fill(NaN) });

const canvas = (w: number, h: number, draw: (c: CanvasRenderingContext2D) => void): THREE.CanvasTexture => { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d')!); return new THREE.CanvasTexture(c); };
const dotTex = (): THREE.CanvasTexture => canvas(64, 64, c => { const g = c.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, '#fff'); g.addColorStop(0.25, '#ffffffb0'); g.addColorStop(0.6, '#ffffff30'); g.addColorStop(1, '#ffffff00'); c.fillStyle = g; c.fillRect(0, 0, 64, 64); });

/** Additive quads: sparks, water droplets and streaks stretched along their motion, the flash of a knock, and lamp glows that face the camera. */
class Glints {
  private readonly pos: THREE.InstancedBufferAttribute; private readonly dir: THREE.InstancedBufferAttribute; private readonly col: THREE.InstancedBufferAttribute;
  private readonly g = quad(); readonly mesh: THREE.Mesh; private k = 0;
  private readonly p: Float32Array; private next = 0; // live sparks: x y z vx vy vz age life kind bounced
  private readonly f = new Float32Array(6 * 5); private nextF = 0; // flashes: x y z age size
  /** Most of the player's velocity: a spark is drawn as the streak it makes past the chase camera. */
  readonly carry = new THREE.Vector3();
  /** The camera's right and up, for the flash. */
  readonly right = new THREE.Vector3(); readonly up = new THREE.Vector3();
  constructor(private readonly n: number, private readonly sparks: number) {
    this.p = new Float32Array(sparks * 10); this.pos = inst(this.g, 'aPos', n, 4); this.dir = inst(this.g, 'aDir', n, 3); this.col = inst(this.g, 'aCol', n, 3);
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { map: { value: dotTex() } },
      vertexShader: `attribute vec4 aPos; attribute vec3 aDir,aCol; varying vec2 vUv; varying vec3 vC;
        void main(){ vec4 mv=viewMatrix*vec4(aPos.xyz,1.); vec3 d=(viewMatrix*vec4(aDir,0.)).xyz; float l=length(d.xy); vec2 ax=l>1e-4?d.xy/l:vec2(1.,0.);
          mv.xy+=ax*position.x*(aPos.w+l)+vec2(-ax.y,ax.x)*position.y*aPos.w; vUv=position.xy*.5+.5; vC=aCol; gl_Position=projectionMatrix*mv; }`,
      fragmentShader: `uniform sampler2D map; varying vec2 vUv; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*texture2D(map,vUv).a,1.); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 7; this.g.instanceCount = 0;
  }
  clear(): void { this.p.fill(0); this.f.fill(0); this.next = this.nextF = 0; this.g.instanceCount = 0; }
  /** kind 0: a spark off metal. 1: a drop of water thrown by a tyre. */
  spark(x: number, y: number, z: number, vx: number, vy: number, vz: number, life: number, kind = 0): void { const o = this.next * 10, p = this.p; this.next = (this.next + 1) % this.sparks; p[o] = x; p[o + 1] = y; p[o + 2] = z; p[o + 3] = vx; p[o + 4] = vy; p[o + 5] = vz; p[o + 6] = 0; p[o + 7] = life; p[o + 8] = kind; p[o + 9] = 0; }
  flash(x: number, y: number, z: number, size: number): void { const o = this.nextF * 5, f = this.f; this.nextF = (this.nextF + 1) % 6; f[o] = x; f[o + 1] = y; f[o + 2] = z; f[o + 3] = 1; f[o + 4] = size; }
  /** One quad for this frame only. */
  put(x: number, y: number, z: number, size: number, r: number, g: number, b: number, dx = 0, dy = 0, dz = 0): void {
    if (this.k >= this.n) return; const i = this.k++, A = this.pos.array as Float32Array, D = this.dir.array as Float32Array, C = this.col.array as Float32Array;
    A[i * 4] = x; A[i * 4 + 1] = y; A[i * 4 + 2] = z; A[i * 4 + 3] = size; D[i * 3] = dx; D[i * 3 + 1] = dy; D[i * 3 + 2] = dz; C[i * 3] = r; C[i * 3 + 1] = g; C[i * 3 + 2] = b;
  }
  begin(dt: number): void {
    this.k = 0; const p = this.p;
    for (let i = 0; i < this.sparks; i++) {
      const o = i * 10; if (!p[o + 7]) continue; const age = (p[o + 6] += dt); if (age >= p[o + 7]) { p[o + 7] = 0; continue; }
      const water = p[o + 8] === 1;
      p[o + 4] -= 13 * dt; p[o] += p[o + 3] * dt; p[o + 1] += p[o + 4] * dt; p[o + 2] += p[o + 5] * dt;
      if (p[o + 1] < 0.03) { if (water || p[o + 9]) { p[o + 7] = 0; continue; } p[o + 9] = 1; p[o + 1] = 0.03; p[o + 4] *= -0.42; p[o + 3] *= 0.75; p[o + 5] *= 0.75; } // one bounce off the road, then out
      const u = age / p[o + 7], h = 1 - u, dx = p[o + 3] - this.carry.x, dz = p[o + 5] - this.carry.z;
      if (water) this.put(p[o], p[o + 1], p[o + 2], 0.008, 0.6 * h, (i & 3 ? 0.46 : 0.12) * h, (i & 3 ? 0.3 : 0.08) * h, dx * 0.011, p[o + 4] * 0.016, dz * 0.011);
      else this.put(p[o], p[o + 1], p[o + 2], 0.006 + 0.008 * h, 13 * h, 10 * h * h * h + 3.2 * h * h, 8 * h * h * h * h, dx * 0.028, p[o + 4] * 0.045, dz * 0.028); // white hot, orange, then a dull red
    }
    const f = this.f, R = this.right, U = this.up;
    for (let i = 0; i < 6; i++) { // a flash is two crossed needles of light, gone in a tenth of a second
      const o = i * 5; if (f[o + 3] <= 0) continue; const a = f[o + 3], l = f[o + 4] * (1.4 - a * 0.4);
      this.put(f[o], f[o + 1], f[o + 2], 0.022 * a, 9 * a, 6 * a, 3 * a, (R.x + U.x * 0.35) * l, (R.y + U.y * 0.35) * l, (R.z + U.z * 0.35) * l);
      this.put(f[o], f[o + 1], f[o + 2], 0.018 * a, 6 * a, 4 * a, 2 * a, (U.x - R.x * 0.45) * l * 0.55, (U.y - R.y * 0.45) * l * 0.55, (U.z - R.z * 0.45) * l * 0.55);
      f[o + 3] -= dt * 10;
    }
  }
  end(): void { this.g.instanceCount = this.k; this.pos.needsUpdate = this.dir.needsUpdate = this.col.needsUpdate = true; }
}

/** Ring of road quads that fade by age: rubber from sliding tyres, and the darker track a tyre presses out of the water. */
class Marks {
  private readonly g = new THREE.BufferGeometry(); private readonly pos: THREE.BufferAttribute; private readonly data: THREE.BufferAttribute; readonly mesh: THREE.Mesh;
  private readonly next = [0, 0]; readonly time = { value: 0 };
  private static readonly RUBBER = 480; private static readonly WATER = 320;
  constructor() {
    const n = Marks.RUBBER + Marks.WATER, idx = new Uint16Array(n * 6);
    for (let i = 0; i < n; i++) idx.set([0, 1, 2, 2, 1, 3].map(k => i * 4 + k), i * 6);
    this.pos = new THREE.BufferAttribute(new Float32Array(n * 12), 3); this.data = new THREE.BufferAttribute(new Float32Array(n * 16), 4);
    this.g.setAttribute('position', this.pos); this.g.setAttribute('aM', this.data); this.g.setIndex(new THREE.BufferAttribute(idx, 1));
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -3, uniforms: { uT: this.time },
      vertexShader: 'attribute vec4 aM; varying vec4 vM; void main(){ vM=aM; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `uniform float uT; varying vec4 vM; void main(){ float age=uT-vM.x, e=1.-smoothstep(.55,1.,abs(vM.w));
        float a=vM.z<.5 ? vM.y*.9*(1.-smoothstep(8.,14.,age)) : vM.y*.34*max(0.,1.-age/.9); if(a*e<.01) discard; gl_FragColor=vec4(vec3(.002,.002,.003),a*e); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 2;
  }
  clear(): void { (this.data.array as Float32Array).fill(0); this.data.needsUpdate = true; this.time.value = 0; }
  add(kind: 0 | 1, x0: number, z0: number, x1: number, z1: number, width: number, strength: number): void {
    const size = kind ? Marks.WATER : Marks.RUBBER, i = (kind ? Marks.RUBBER : 0) + this.next[kind]; this.next[kind] = (this.next[kind] + 1) % size;
    const dx = x1 - x0, dz = z1 - z0, l = Math.hypot(dx, dz) || 1, nx = (-dz / l) * width * 0.5, nz = (dx / l) * width * 0.5, P = this.pos.array as Float32Array, D = this.data.array as Float32Array, y = 0.017 + kind * 0.002;
    for (let v = 0; v < 4; v++) {
      const end = v > 1, side = v & 1 ? -1 : 1, o = i * 12 + v * 3, e = i * 16 + v * 4;
      P[o] = (end ? x1 : x0) + nx * side; P[o + 1] = y; P[o + 2] = (end ? z1 : z0) + nz * side; D[e] = this.time.value; D[e + 1] = strength; D[e + 2] = kind; D[e + 3] = side;
    }
    this.pos.needsUpdate = this.data.needsUpdate = true;
  }
}

/**
 * Nitro jets, lathed, two per car: a blue-violet sheath, a white-hot core pinched into shock diamonds, and a long faint wake that still reads at speed.
 */
class Jets {
  readonly mesh: THREE.InstancedMesh; private readonly power: THREE.InstancedBufferAttribute; private readonly time = { value: 0 }; private k = 0;
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly s = new THREE.Vector3(); private readonly v = new THREE.Vector3(); private readonly up = new THREE.Vector3(0, 1, 0);
  constructor(n: number) {
    const pos: number[] = [], data: number[] = [], idx: number[] = [], R = 10;
    const layer = (kind: number, wide: number, long: number, profile: number[][]): void => {
      const base = pos.length / 3;
      profile.forEach(([u, r], j) => { for (let i = 0; i <= R; i++) { const a = (i / R) * Math.PI * 2; pos.push(Math.cos(a) * r * wide, Math.sin(a) * r * wide, u * long); data.push(u, kind); if (i && j) { const d = base + j * (R + 1) + i, c = d - 1, b = d - R - 1, e = b - 1; idx.push(e, b, c, c, b, d); } } });
    };
    layer(0, 1, 1, [[0, 0.55], [0.07, 0.92], [0.18, 1], [0.34, 0.8], [0.54, 0.55], [0.76, 0.3], [1, 0.02]]);
    layer(1, 0.72, 0.85, Array.from({ length: 21 }, (_, j) => { const u = j / 20; return [u, (1 - u * 0.85) * (0.82 + 0.18 * Math.abs(Math.sin(u * Math.PI * 3 + 0.6)))]; })); // a tapering blade, only lightly waisted: deep necks read as a string of beads from behind
    layer(2, 1, 3.4, [[0, 0.3], [0.2, 0.75], [0.45, 0.6], [0.72, 0.35], [1, 0.02]]);
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(data, 2)); g.setIndex(idx); g.computeVertexNormals();
    this.power = new THREE.InstancedBufferAttribute(new Float32Array(n), 1); g.setAttribute('aP', this.power);
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { uT: this.time },
      vertexShader: `attribute vec2 aD; attribute float aP; uniform float uT; varying vec2 vD; varying float vP; varying vec3 vN,vV;
        void main(){ vec3 p=position; float w=sin(aD.x*19.-uT*61.+instanceMatrix[3][0]*7.)*.5+sin(aD.x*7.-uT*37.+aD.y*3.)*.5; p.xy*=1.+(aD.y>1.5?.7:.24)*w*aD.x; p.z*=1.+.09*sin(uT*47.+instanceMatrix[3][2]);
          vec4 mv=modelViewMatrix*instanceMatrix*vec4(p,1.); vD=aD; vP=aP; vN=normalize(normalMatrix*mat3(instanceMatrix)*normal+vec3(1e-5)); vV=-mv.xyz; gl_Position=projectionMatrix*mv; }`,
      fragmentShader: `uniform float uT; varying vec2 vD; varying float vP; varying vec3 vN,vV;
        void main(){ float u=vD.x, f=abs(dot(normalize(vN),normalize(vV))), left=max(0.,1.-u); vec3 c; float a;
          if(vD.y>1.5){ c=mix(vec3(.1,.45,2.4),vec3(.55,.06,1.1),u); a=f*f*.2*left*smoothstep(0.,.22,u)*(.6+.4*sin(u*31.-uT*55.)); }
          else if(vD.y>.5){ float d=max(0.,1.-abs(fract(u*3.3+(1.-f)*.55-uT*.6)-.5)*3.4); /* slanted across the jet, so each cell is a diamond and not a dot */ c=mix(mix(vec3(.3,1.,3.8),vec3(2.4,3.2,5.2),max(d,1.-smoothstep(.1,.3,u))),vec3(1.4,.3,1.8),smoothstep(.55,1.,u)); a=f*f*(.3+.75*d)*pow(left,.55)*(1.+1.2*(1.-smoothstep(.1,.45,u))); }
          else { c=mix(vec3(.15,.75,3.2),mix(vec3(.02,.12,2.2),vec3(.5,.04,.75),smoothstep(.55,1.,u)),smoothstep(0.,.35,u)); a=(f*.26+.02)*pow(left,.7); }
          vec3 o=c*a*vP*smoothstep(0.,.14,u); gl_FragColor=vec4(o*min(1.,.45/max(o.b,1e-4)),1.); }`, // capped by its blue, so it keeps its colour where it piles up; faded in from the pipe: an open mouth seen from behind is a ring
    });
    this.mesh = new THREE.InstancedMesh(g, m, n); this.mesh.frustumCulled = false; this.mesh.renderOrder = 8; this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); this.mesh.count = 0;
  }
  begin(dt: number): void { this.k = 0; this.time.value += dt; }
  put(x: number, y: number, z: number, h: number, radius: number, length: number, power: number): void {
    if (this.k >= this.mesh.instanceMatrix.count) return;
    this.q.setFromAxisAngle(this.up, h); this.m.compose(this.v.set(x, y, z), this.q, this.s.set(radius, radius, length)); this.mesh.setMatrixAt(this.k, this.m); (this.power.array as Float32Array)[this.k++] = power;
  }
  end(): void { this.mesh.count = this.k; this.mesh.visible = this.k > 0; this.mesh.instanceMatrix.needsUpdate = this.power.needsUpdate = true; }
}

/** The pressure ring of a nitro burst: one hard-edged wave running out over the road from the car, a fainter one behind it. */
class Ring {
  readonly mesh: THREE.Mesh; private age = 1; private vx = 0; private vz = 0; private readonly u = { uA: { value: 1 } };
  constructor() {
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: this.u,
      vertexShader: 'varying vec2 vP; void main(){ vP=position.xz; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `uniform float uA; varying vec2 vP;
        void main(){ float r=length(vP), a=atan(vP.y,vP.x+1e-5), torn=.75+.25*sin(a*23.+uA*31.)*sin(a*9.-uA*17.);
          float lead=smoothstep(.72,.93,r)*(1.-smoothstep(.95,1.,r)), wake=smoothstep(.45,.58,r)*(1.-smoothstep(.58,.72,r))*.35;
          float k=(lead*torn+wake)*(1.-uA)*.9; gl_FragColor=vec4(mix(vec3(1.3,2.2,4.2),vec3(.2,.7,2.6),uA)*k,1.); }`,
    });
    this.mesh = new THREE.Mesh(new THREE.PlaneGeometry(2, 2).rotateX(-Math.PI / 2), m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 6; this.mesh.visible = false;
  }
  clear(): void { this.age = 1; this.mesh.visible = false; }
  go(x: number, y: number, z: number, vx: number, vz: number): void { this.age = 0; this.vx = vx; this.vz = vz; this.mesh.position.set(x, y + 0.45, z); }
  update(dt: number): void {
    if (this.age >= 1) { this.mesh.visible = false; return; }
    this.mesh.visible = true; this.u.uA.value = this.age; const s = 1.6 + 5.6 * (1 - (1 - this.age) ** 2); this.mesh.scale.set(s, 1, s);
    this.mesh.position.x += this.vx * dt; this.mesh.position.z += this.vz * dt; this.age += dt / 0.6;
  }
}

/** Light the cars throw on the wet road: tail red, headlamp white, nitro blue. */
class Pools {
  readonly mesh: THREE.InstancedMesh; private k = 0;
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly s = new THREE.Vector3(); private readonly v = new THREE.Vector3(); private readonly up = new THREE.Vector3(0, 1, 0); private readonly c = new THREE.Color();
  constructor(n: number) {
    this.mesh = new THREE.InstancedMesh(new THREE.PlaneGeometry(2, 2).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: dotTex(), blending: THREE.AdditiveBlending, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -5 }), n);
    for (let i = 0; i < n; i++) this.mesh.setColorAt(i, this.c); this.mesh.frustumCulled = false; this.mesh.renderOrder = 3; this.mesh.count = 0;
  }
  begin(): void { this.k = 0; }
  put(x: number, z: number, h: number, halfW: number, halfL: number, r: number, g: number, b: number): void {
    this.q.setFromAxisAngle(this.up, h); this.m.compose(this.v.set(x, 0.022, z), this.q, this.s.set(halfW, 1, halfL)); this.mesh.setMatrixAt(this.k, this.m); this.mesh.setColorAt(this.k++, this.c.setRGB(r, g, b));
  }
  end(): void { this.mesh.count = this.k; this.mesh.instanceMatrix.needsUpdate = true; this.mesh.instanceColor!.needsUpdate = true; }
}

export class Fx {
  /** The newest instance, for the effect demos (dev only). */
  static last?: Fx;
  private readonly spray: Spray; private readonly chips = new Chips(96); private r = seeded(7); private calm = false; private cars: FxCar[] = [];
  private readonly burst = new Float32Array(3 * 8); private nextB = 0; // landing splashes: x z heading vx vz age strength y
  readonly group = new THREE.Group();
  private readonly puffs: Puffs; private readonly glints: Glints; private readonly marks = new Marks(); private readonly jets = new Jets(16); private readonly pools = new Pools(64); private readonly ring = new Ring();
  /** Not drawn into the road mirror: flat on the road or too soft to matter there. */
  readonly noMirror: THREE.Object3D[];
  /** Share of the full particle rate: lower on the phone, and lower again when it runs hot. */
  rate = 1; private readonly full: number;
  /** From the bonnet the player's own lamps are behind the lens: their glow would hang over the metal as two blobs. */
  hood = false; private readonly streak = new Float32Array(36 * 4); private t = 0;
  // car space to world for the car being drawn; bound once, so a frame allocates nothing
  private ox = 0; private oz = 0; private sh = 0; private ch = 1;
  private readonly wx = (lx: number, lz: number): number => this.ox + this.ch * lx + this.sh * lz;
  private readonly wz = (lx: number, lz: number): number => this.oz - this.sh * lx + this.ch * lz;
  private readonly fwd = new THREE.Vector3(); private readonly near = [0, 0, 0, 0]; private readonly nearD = [0, 0, 0, 0];
  constructor(phone: boolean) {
    this.full = this.rate = phone ? 0.75 : 1; this.puffs = new Puffs(phone ? 420 : 640); this.glints = new Glints(600, 320); this.spray = new Spray(this.puffs.lamps, this.puffs.tails); Fx.last = this;
    this.noMirror = [this.puffs.mesh, this.spray.mesh, this.chips.mesh, this.glints.mesh, this.marks.mesh, this.pools.mesh, this.ring.mesh]; this.group.add(this.ring.mesh, this.marks.mesh, this.pools.mesh, this.chips.mesh, this.puffs.mesh, this.spray.mesh, this.glints.mesh, this.jets.mesh);
  }
  save(share: number): void { this.rate = this.full * share; }
  reset(): void { this.puffs.clear(); this.glints.clear(); this.marks.clear(); this.ring.clear(); this.spray.clear(); this.chips.clear(); this.burst.fill(0); this.streak.fill(0); this.t = 0; this.r = seeded(7); }
  /** Screens' worth of smoke drawn over itself this frame. */
  cover(cam: THREE.PerspectiveCamera): number { return this.puffs.cover(cam); }

  /** calm: reduced motion, so no speed streaks, flashes or ignition burst. */
  update(dt: number, cars: FxCar[], cam: THREE.PerspectiveCamera, lamps: THREE.Vector3[], player: FxCar, calm: boolean): void {
    this.t += dt; this.marks.time.value += dt; this.calm = calm; this.cars = cars; this.lamps(cam, lamps);
    // tail light on smoke and water: the player's car first, then the first three others
    let n = 0; this.tail(n++, player); for (let i = 0; i < cars.length && n < 4; i++) if (cars[i] !== player) this.tail(n++, cars[i]); while (n < 4) this.puffs.tails[n++].w = 0;
    this.glints.right.setFromMatrixColumn(cam.matrixWorld, 0); this.glints.up.setFromMatrixColumn(cam.matrixWorld, 1);
    this.glints.carry.set(player.sim.vx * 0.7, 0, player.sim.vz * 0.7); this.glints.begin(dt); this.jets.begin(dt); this.pools.begin(); this.spray.begin(dt); cam.getWorldDirection(this.fwd);
    for (const c of cars) this.car(dt, c, cam, c === player);
    this.splash(dt);
    if (!calm) this.streaks(dt, player.sim, cam);
    this.glints.end(); this.jets.end(); this.pools.end(); this.spray.end(); this.chips.update(dt); this.puffs.update(dt); this.ring.update(dt);
  }
  private tail(i: number, c: FxCar): void { const s = c.sim; this.puffs.tails[i].set(s.x + Math.sin(s.h) * (c.tail.z + 0.4), c.tail.y + s.y, s.z + Math.cos(s.h) * (c.tail.z + 0.4), s.braking ? 2.4 : 0.55 * hr.lamp); }
  private nearest(x: number, z: number): CarSim | undefined { let best: CarSim | undefined, d = 1e9; for (const c of this.cars) { const e = (c.sim.x - x) ** 2 + (c.sim.z - z) ** 2; if (e < d) { d = e; best = c.sim; } } return best; }

  /** A car comes down off a ramp at x, z: water flies when it rains, dust when it is dry. strength 0-1. */
  land(x: number, z: number, strength: number): void {
    const s = this.nearest(x, z), rnd = this.r, k = Math.min(1, Math.max(0.2, strength)), vx = s?.vx ?? 0, vz = s?.vz ?? 0, h = s?.h ?? 0, sh = Math.sin(h), ch = Math.cos(h), wet = hr.rain;
    if (wet) { const o = this.nextB * 8, b = this.burst; this.nextB = (this.nextB + 1) % 3; b[o] = x; b[o + 1] = z; b[o + 2] = h; b[o + 3] = vx * 0.8; b[o + 4] = vz * 0.8; b[o + 5] = 0; b[o + 6] = k; b[o + 7] = 0; }
    for (let i = Math.round((wet ? 70 : 8) * k); i > 0; i--) {
      const side = i & 1 ? 1 : -1, out = side * (1.5 + rnd() * 5), lz = -1.4 + rnd() * 3, px = x + ch * side * 0.9 + sh * lz, pz = z - sh * side * 0.9 + ch * lz;
      this.glints.spark(px, 0.1, pz, vx * 0.82 + ch * out, 1.5 + rnd() * 4.5 * k, vz * 0.82 - sh * out, 0.25 + rnd() * 0.3, wet ? 1 : 0);
    }
    for (let i = Math.round((wet ? 14 : 30) * k); i > 0; i--) { // two low fans out of the sides and a little behind, not a ring
      const side = i & 1 ? 1 : -1, out = side * (1.5 + rnd() * 4), lz = -0.8 + rnd() * 2.6, px = x + ch * side * 1.05 + sh * lz, pz = z - sh * side * 1.05 + ch * lz;
      this.puffs.add(px, 0.18 + rnd() * 0.2, pz, vx * 0.8 + ch * out, 0.3 + rnd() * 1.3, vz * 0.8 - sh * out, 0.7 + rnd() * 0.7, 0.3, 1.1 + rnd() * 0.9 * k, wet ? 0.3 : 0.6 * k, wet ? 0.9 : 1.15, 2.4);
    }
    if (!wet) for (let i = Math.round(10 * k); i > 0; i--) this.chips.add(x + (rnd() - 0.5) * 2, 0.1, z + (rnd() - 0.5) * 2, vx * 0.7 + (rnd() - 0.5) * 6, 1 + rnd() * 3, vz * 0.7 + (rnd() - 0.5) * 6, 0.025 + rnd() * 0.035, 0x5a5048, 0.9);
  }
  /** The whole bar let go at once: the ring, a fan of needles thrown out of its edge and the air full of what was on the road. */
  private blast(s: CarSim): void {
    this.ring.go(s.x, s.y, s.z, s.vx * 0.85, s.vz * 0.85); const rnd = this.r;
    for (let i = 0; i < 40; i++) { const a = (i / 40) * Math.PI * 2, c = Math.cos(a), n = Math.sin(a), out = 11 + rnd() * 9; this.glints.spark(s.x + c * 1.6, s.y + 0.25 + rnd() * 0.5, s.z + n * 1.6, s.vx * 0.8 + c * out, rnd() * 2.5, s.vz * 0.8 + n * out, 0.18 + rnd() * 0.22, hr.rain ? 1 : 0); }
    for (let i = 0; i < 14; i++) { const a = (i / 14) * Math.PI * 2; this.puffs.add(s.x + Math.cos(a) * 2, s.y + 0.25, s.z + Math.sin(a) * 2, s.vx * 0.6 + Math.cos(a) * 7, 0.4 + rnd(), s.vz * 0.6 + Math.sin(a) * 7, 0.5 + rnd() * 0.3, 0.3, 1.3, hr.rain ? 0.2 : 0.3, 0.9, 3); }
  }
  /** A cone or a crate bursts at x, z in its own colour. */
  smashed(x: number, z: number, colour: number): void {
    const s = this.nearest(x, z), rnd = this.r, vx = (s?.vx ?? 0) * 0.75, vz = (s?.vz ?? 0) * 0.75;
    for (let i = 0; i < 18; i++) this.chips.add(x + (rnd() - 0.5) * 0.5, 0.2 + rnd() * 0.6, z + (rnd() - 0.5) * 0.5, vx + (rnd() - 0.5) * 9, 2 + rnd() * 4.5, vz + (rnd() - 0.5) * 9, 0.07 + rnd() * rnd() * 0.2, i % 6 === 5 ? 0xd8d4cc : colour, 1.1 + rnd() * 0.8);
    for (let i = 0; i < 4; i++) this.puffs.add(x + (rnd() - 0.5) * 0.6, 0.3 + rnd() * 0.4, z + (rnd() - 0.5) * 0.6, vx * 0.8 + (rnd() - 0.5) * 3, 0.4 + rnd(), vz * 0.8 + (rnd() - 0.5) * 3, 0.6 + rnd() * 0.5, 0.25, 1.1, 0.24, 1, 2.4);
    if (!this.calm) this.glints.flash(x, 0.55, z, 0.35);
  }
  /** The water a landing threw, running on for half a second. */
  private splash(dt: number): void {
    const b = this.burst;
    for (let i = 0; i < 3; i++) {
      const o = i * 8, k = b[o + 6]; if (!k) continue; const age = (b[o + 5] += dt), u = age / 0.55; if (u >= 1) { b[o + 6] = 0; continue; }
      b[o] += b[o + 3] * dt; b[o + 1] += b[o + 4] * dt; const drag = Math.exp(-1.6 * dt); b[o + 3] *= drag; b[o + 4] *= drag;
      const h = b[o + 2], sh = Math.sin(h), ch = Math.cos(h), rise = Math.min(1, u * 5 + 0.3);
      for (let side = -1; side <= 1; side += 2) for (let e = -1; e <= 1; e += 2) this.spray.put(b[o] + ch * side * 0.85 + sh * e * 0.9, 0, b[o + 1] - sh * side * 0.85 + ch * e * 0.9, h + side * (1.57 - 0.4 * e), 0.5 + u * 2.2, (0.35 + 0.75 * k) * rise * (1 - u * 0.5), 1.9 * k * (1 - u), side * e);
    }
  }

  /** The four lamps nearest the lens light the smoke. */
  private lamps(cam: THREE.PerspectiveCamera, lamps: THREE.Vector3[]): void {
    const n = this.near, d = this.nearD; d.fill(1e12); n.fill(-1);
    for (let i = 0; i < lamps.length; i++) { const e = (lamps[i].x - cam.position.x) ** 2 + (lamps[i].z - cam.position.z) ** 2; let j = 3; if (e >= d[3]) continue; while (j && e < d[j - 1]) { d[j] = d[j - 1]; n[j] = n[j - 1]; j--; } d[j] = e; n[j] = i; }
    for (let i = 0; i < 4; i++) if (n[i] >= 0) this.puffs.lamps[i].copy(lamps[n[i]]);
  }

  private car(dt: number, c: FxCar, cam: THREE.PerspectiveCamera, mine: boolean): void {
    const s = c.sim, v = s.speed, sh = Math.sin(s.h + s.whirl), ch = Math.cos(s.h + s.whirl), P = this.puffs, rnd = this.r, wx = this.wx, wz = this.wz, y0 = s.y, down = y0 < 0.06; // y0: off a ramp the lamps and jets fly with the car, the wheels throw nothing
    this.ox = s.x; this.oz = s.z; this.sh = sh; this.ch = ch;
    const dist = Math.hypot(s.x - cam.position.x, s.z - cam.position.z), ahead = (s.x - cam.position.x) * this.fwd.x + (s.z - cam.position.z) * this.fwd.z, live = mine || (dist < 80 && ahead > -12);
    // Rear tyres: smoke when they slide; on the wet road a rooster tail, loose drops and a thin mist, and a pressed-out track
    const slip = s.slip, smoking = slip > 0.16 && v > 3 && down, wet = v > (hr.rain ? 6 : 16) && down, stir = 1 + 0.6 * Math.min(1, slip * 2) + 0.35 * Math.abs(s.steer); // the wheel turning or sliding throws more
    const water = !wet || !live ? 0 : hr.rain ? Math.min(1, ((v - 6) / 40) ** 1.5) : Math.min(1, (v - 16) / 50) * 0.45 * hr.wet; // little under 60 km/h, all of it near 170
    c.em = smoking ? c.em + dt * (30 + 56 * slip) * this.rate : 0; c.spray = water ? c.spray + dt * water * (mine ? 30 : 18) * this.rate : 0;
    // a launch spins the wheels in place: a thinner, tighter cloud than a slide, so the car stays readable
    const launch = v < 14 ? 0.55 : 1, travel = v > 5 ? Math.atan2(-s.vx, -s.vz) : s.h, long = Math.min(3.2, 1.1 + v * 0.035);
    for (let w = 0; w < 2; w++) {
      const side = w ? 1 : -1, x = wx(side * c.track, c.rearZ), z = wz(side * c.track, c.rearZ);
      for (let k = 0; k < 2; k++) {
        const o = w * 4 + k * 2, on = down && (k ? wet && hr.wet > 0.3 && dist < 45 : slip > 0.3 && v > 4), step = k ? 1.6 : 0.55, lx = c.wheel[o], lz = c.wheel[o + 1];
        if (!on) { c.wheel[o] = NaN; continue; }
        const run = Math.hypot(x - lx, z - lz);
        if (run > step && run < 6) this.marks.add(k as 0 | 1, lx, lz, x, z, k ? 0.34 : 0.31, k ? Math.min(1, v / 50) : Math.min(1, slip * 1.4));
        if (!(run <= step)) { c.wheel[o] = x; c.wheel[o + 1] = z; } // also picks up a fresh start
      }
      const bx = x + sh * 0.3, bz = z + ch * 0.3; // just behind the contact patch
      for (let e = Math.floor(c.em); e > 0; e--) P.add(bx + (rnd() - 0.5) * 0.35, 0.14 + rnd() * 0.2, bz + (rnd() - 0.5) * 0.35, s.vx * 0.24 + ch * side * rnd() * 1.6 + (rnd() - 0.5) * 1.4, 0.2 + rnd() * 1.1, s.vz * 0.24 - sh * side * rnd() * 1.6 + (rnd() - 0.5) * 1.4, 1.5 + rnd() * 1.3, 0.3 * launch, (1.45 + rnd() * (0.5 + slip)) * launch, (0.2 + 0.22 * slip) * launch, hr.rain ? 1 : 0.8, 2.2);
      if (!water) continue;
      this.spray.put(x + sh * 0.3, y0, z + ch * 0.3, travel, long * (0.6 + 0.7 * water), 0.18 + 0.38 * water, (mine ? 0.85 : 1) * Math.min(1, water * 1.5) * stir, side);
      for (let e = Math.floor(c.spray); e > 0; e--) this.glints.spark(x + sh * 0.3, 0.12, z + ch * 0.3, s.vx * (0.74 + rnd() * 0.14) + ch * side * rnd() * 2.6, 1 + rnd() * 2.6, s.vz * (0.74 + rnd() * 0.14) - sh * side * rnd() * 2.6, 0.18 + rnd() * 0.3, 1);
      if (rnd() < dt * 7 * water) P.add(x + sh * 1.1, 0.3, z + ch * 1.1, s.vx * 0.66 + (rnd() - 0.5) * 2, 0.3 + rnd() * 0.8, s.vz * 0.66 + (rnd() - 0.5) * 2, 0.5 + rnd() * 0.4, 0.3, 1.3, (mine ? 0.09 : 0.15) * water, 0.9, 3.5);
    }
    c.em %= 1; c.spray %= 1;
    if (s.bursts !== c.bursts) { if (s.bursts > c.bursts && live) this.blast(s); c.bursts = s.bursts; }
    // Grid: a stab of throttle coughs a puff from the pipes
    const pipe = c.pipes[0], back = c.pipes[0].z; // tips sit in one plane: the first speaks for where they end
    if (c.blip > 0.6 && rnd() < dt * 26) { const o = c.pipes[Math.floor(rnd() * c.pipes.length)]; P.add(wx(o.x, back + 0.1), o.y, wz(o.x, back + 0.1), sh * 2 + (rnd() - 0.5), 0.25, ch * 2 + (rnd() - 0.5), 1.1, 0.12, 0.8, 0.22, 0.8, 2.5); }
    // Wall: fast sparks where the body rubs, a flash at the contact, a little dust with them
    if (s.scrape > 0.15 && v > 5 && live) {
      const side = s.hitSide * (c.track + 0.16);
      for (c.rub += dt * 190 * s.scrape * this.rate; c.rub >= 1; c.rub--) {
        const lz = -1.2 + rnd() * 3.2, out = -s.hitSide * (rnd() * 4.5 - 0.6); // most of them spray back onto the road
        this.glints.spark(wx(side, lz), y0 + 0.2 + rnd() * 0.45, wz(side, lz), s.vx * (0.62 + rnd() * 0.3) + ch * out, 0.6 + rnd() * 4.5, s.vz * (0.62 + rnd() * 0.3) - sh * out, 0.22 + rnd() * 0.45);
      }
      if (rnd() < dt * 14) P.add(wx(side, 1), y0 + 0.3, wz(side, 1), s.vx * 0.3, 0.6, s.vz * 0.3, 0.9, 0.25, 1.1, 0.18, 0.6, 2.5);
      if (!this.calm && rnd() < dt * 9) this.glints.flash(wx(side, -0.4 + rnd()), y0 + 0.4, wz(side, -0.4 + rnd()), 0.16);
      const gx = wx(side, -0.2), gz = wz(side, -0.2); this.glints.put(gx, y0 + 0.4, gz, 0.22 + rnd() * 0.15, 5 * s.scrape, 2.2 * s.scrape, 0.6 * s.scrape); this.pools.put(gx, gz, s.h, 1.6, 2.6, 0.5 * s.scrape, 0.2 * s.scrape, 0.04);
    }
    // A knock between cars or against a wall throws one burst; a heavy one throws pieces and dust too
    if (s.hit > c.hit + 0.2 && live && s.landings === c.landed) { // a landing raises hit too: land() draws that one
      const side = s.hitSide * c.track;
      for (let i = 6 + s.hit * 26; i > 0; i--) { const lz = (rnd() - 0.5) * 3; this.glints.spark(wx(side, lz), y0 + 0.35 + rnd() * 0.3, wz(side, lz), s.vx * 0.66 + (rnd() - 0.5) * 8, 1 + rnd() * 3.5, s.vz * 0.66 + (rnd() - 0.5) * 8, 0.2 + rnd() * 0.35); }
      if (!this.calm) this.glints.flash(wx(side * 1.1, 0), y0 + 0.5, wz(side * 1.1, 0), 0.2 + s.hit * 0.4);
      if (s.hit > 0.55) {
        for (let i = 0; i < 22; i++) { const lz = (rnd() - 0.5) * 3.4; this.chips.add(wx(side, lz), y0 + 0.3 + rnd() * 0.6, wz(side, lz), s.vx * (0.6 + rnd() * 0.3) + (rnd() - 0.5) * 8, 1.5 + rnd() * 4, s.vz * (0.6 + rnd() * 0.3) + (rnd() - 0.5) * 8, 0.035 + rnd() * rnd() * 0.13, i % 4 === 0 ? 0x9fb0b8 : i % 4 === 1 ? 0x6a2018 : 0x1c1c20, 1 + rnd()); }
        for (let i = 0; i < 8; i++) P.add(wx(side, (rnd() - 0.5) * 2.5), y0 + 0.3 + rnd() * 0.4, wz(side, (rnd() - 0.5) * 2.5), s.vx * 0.55 + (rnd() - 0.5) * 4, 0.4 + rnd() * 1.4, s.vz * 0.55 + (rnd() - 0.5) * 4, 0.9 + rnd() * 0.8, 0.3, 1.6, hr.rain ? 0.24 : 0.36, 0.8, 2.2);
      }
    }
    c.hit = s.hit; c.landed = s.landings;
    // Nitro: a burst of needles and embers on ignition, a hot jet with its wake, a quick collapse with a puff; an upshift pops unburnt fuel
    const lit = s.boosting && !c.was;
    if (lit) c.pop = 1; if (!s.boosting && c.was) for (let i = 0; i < 5; i++) P.add(wx((rnd() - 0.5) * 0.4, back + 0.4), y0 + pipe.y, wz((rnd() - 0.5) * 0.4, back + 0.4), s.vx * 0.5 + (rnd() - 0.5) * 2, 0.4 + rnd(), s.vz * 0.5 + (rnd() - 0.5) * 2, 0.8, 0.2, 1, 0.2, 0.55, 3);
    if (s.gear > c.gear && !s.boosting && v > 22) c.pop = 0.55; c.gear = s.gear; c.was = s.boosting;
    c.boost += ((s.boosting ? 1 : 0) - c.boost) * Math.min(1, dt * (s.boosting ? 18 : 9)); c.pop = Math.max(0, c.pop - dt * 3.2);
    const jet = Math.max(c.boost, s.boosting ? 0 : c.pop * 0.7);
    if (jet > 0.04 && live) {
      const all = s.burst > 0 ? 1 : 0, len = (0.6 + 1.35 * jet + 0.8 * c.pop + 0.8 * all) * (0.9 + rnd() * 0.2), rad = (c.pipes.length === 1 ? 0.12 : 0.084) * (0.6 + 0.4 * jet + 0.7 * c.pop + 0.2 * all), burst = this.calm || !s.boosting ? 0 : Math.max(0, c.pop - 0.45) * 1.8;
      for (const o of c.pipes) {
        const x = wx(o.x, o.z), z = wz(o.x, o.z), y = y0 + o.y;
        this.jets.put(x, y, z, s.h, rad, len, Math.min(1.25, 0.85 * jet + c.pop)); this.glints.put(wx(o.x, o.z + 0.1), y, wz(o.x, o.z + 0.1), 0.07 + 0.2 * c.pop, 0.04 * jet, 0.12 * jet, 0.5 * jet, ch * 0.16, 0, -sh * 0.16);
        if (burst) for (let i = -1; i <= 1; i += 2) { const R = this.glints.right, U = this.glints.up, l = 0.25 + burst * 0.35; this.glints.put(wx(o.x, o.z + 0.2), y, wz(o.x, o.z + 0.2), 0.022, 1.2 * burst, 3 * burst, 7 * burst, (R.x + U.x * i * 0.5) * l, (R.y + U.y * i * 0.5) * l, (R.z + U.z * i * 0.5) * l); }
        if (lit && !this.calm) for (let i = 0; i < 7; i++) this.glints.spark(x, y, z, s.vx * 0.8 + sh * (3 + rnd() * 5) + (rnd() - 0.5) * 3, rnd() * 2.2 - 0.3, s.vz * 0.8 + ch * (3 + rnd() * 5) + (rnd() - 0.5) * 3, 0.15 + rnd() * 0.3);
        else if (s.boosting && rnd() < dt * 16) this.glints.spark(x, y, z, s.vx * 0.72 + (rnd() - 0.5) * 2, rnd() * 1.2, s.vz * 0.72 + (rnd() - 0.5) * 2, 0.12 + rnd() * 0.18);
      }
      // at speed the tail lamps leave two red threads behind the car
      if (s.boosting && !this.calm && v > 30) { const l = Math.min(1.6, (v - 30) * 0.06) * c.boost; for (let side = -1; side <= 1; side += 2) this.glints.put(wx(side * c.tail.x, c.tail.z + 0.15 + l), y0 + c.tail.y, wz(side * c.tail.x, c.tail.z + 0.15 + l), 0.022, 0.55 * c.boost, 0.015, 0.012, sh * l, 0, ch * l); }
      const bz = back + 0.5, spill = 0.15 + 0.85 * hr.lamp, flick = (0.85 + 0.15 * Math.sin(this.t * 53)) * (1 + c.pop * 1.4);
      this.pools.put(wx(0, bz + 1), wz(0, bz + 1), s.h, 1.5, 3, 0.012 * jet * spill * flick, 0.07 * jet * spill * flick, 0.34 * jet * spill * flick);
      this.pools.put(wx(0, bz + 0.3), wz(0, bz + 0.3), s.h, 0.45, 1.1, 0.025 * jet * spill, 0.08 * jet * spill, 0.25 * jet * spill); // the hot patch right under the pipes
    }
    if (!c.shown || c.rolled) return;
    // Lamps that read at night, and what they spill on the wet road
    const behind = (cam.position.x - s.x) * sh + (cam.position.z - s.z) * ch > 0, br = s.braking;
    // The glow is drawn out along the lamp's own width: a tight bar of light, not a disc over the tail
    const lamp = behind ? c.tail : c.head, size = behind ? c.tailR : c.headR, core = Math.min(0.075, Math.max(0.045, size.y)) * (behind && br ? 1.35 : 1), half = Math.max(0, size.x - core * 0.5);
    for (let side = -1; side <= 1; side += 2) {
      const lx = side * lamp.x, x = wx(lx, lamp.z), z = wz(lx, lamp.z), dx = cam.position.x - x, dy = cam.position.y - lamp.y, dz = cam.position.z - z, k = 0.2 / Math.hypot(dx, dy, dz);
      if (behind) this.glints.put(x + dx * k, y0 + lamp.y + dy * k, z + dz * k, 0.24, (br ? 0.2 : 0.075) * hr.lamp, 0.001, 0.001, ch * half * 0.6, 0, -sh * half * 0.6); // red glare in the wet air round the lamp
      if (!mine && hr.wet > 0.3) { // the road holds the lamp as a long thin streak running towards the lens
        const flat = Math.hypot(dx, dz), run = Math.min(9, flat * 0.4), I = (behind ? (br ? 0.3 : 0.12) : 0.2) * hr.wet * Math.min(1, Math.max(0, (flat - 6) / 6));
        if (I > 0.005) this.pools.put(x + (dx / flat) * run * 0.6, z + (dz / flat) * run * 0.6, Math.atan2(dx, dz), 0.16, run, I, behind ? I * 0.02 : I * 1.04, behind ? I * 0.02 : I * 1.2);
      }
      if (behind) this.glints.put(x + dx * k, y0 + lamp.y + dy * k, z + dz * k, core * 0.65, br ? 0.55 : 0.2 * (0.3 + 0.7 * hr.lamp), br ? 0.02 : 0.004, br ? 0.014 : 0.003, ch * half * 0.85, 0, -sh * half * 0.85);
      else if (hr.lamp && !(mine && this.hood)) this.glints.put(x + dx * k, y0 + lamp.y + dy * k, z + dz * k, core * 1.5, 0.3 * hr.lamp, 0.34 * hr.lamp, 0.45 * hr.lamp, ch * half, 0, -sh * half);
    }
    if (hr.rain && hr.lamp && live && Math.hypot(s.x - streetTube.value.x, s.z - streetTube.value.y) > streetTube.value.z) for (let i = 0; i < (mine ? 26 : 10); i++) { // rain shows where the headlamps catch it: short bright ticks in the two cones
      const u = (i * 0.618) % 1, d = 1.5 + u * 8, lx = (i & 1 ? 1 : -1) * (c.head.x + u * 0.5) + Math.sin(i * 12.9) * (0.1 + u * 0.7), y = 0.1 + ((i * 0.377 - this.t * 2.3) % 1 + 1) % 1 * (0.9 - u * 0.35);
      const x = wx(lx, c.head.z - d), z = wz(lx, c.head.z - d), near = Math.min(1, Math.max(0, (Math.hypot(x - cam.position.x, z - cam.position.z) - 5) / 4)), I = 0.55 * (1 - u) * near;
      this.glints.put(x, y, z, 0.012, I * 0.8, I * 0.95, I * 1.3, 0, 0.035, 0);
    }
    const glow = (br ? 0.16 : 0.055) * hr.lamp * (hr.rain ? 0.4 : 1); /* on standing water the lamps' own streaks carry the red; a full pool there read as a carpet */ this.pools.put(wx(0, c.tail.z + 1.1), wz(0, c.tail.z + 1.1), s.h, 1.05, br ? 1.7 : 1.4, glow, glow * 0.02, glow * 0.02);
    if (!mine) this.pools.put(wx(0, c.head.z - 4.5), wz(0, c.head.z - 4.5), s.h, 1.9, 5, 0.05 * hr.lamp, 0.056 * hr.lamp, 0.07 * hr.lamp);
  }

  /** Above 220 km/h a few droplets hang in the air and streak past the edges of the view; never in the middle. */
  private streaks(dt: number, me: CarSim, cam: THREE.PerspectiveCamera): void {
    const k = Math.min(1, Math.max(0, (me.speed - 61) / 14)); if (!k) return;
    const S = this.streak, f = this.fwd, len = me.speed * 0.028, mx = me.vx / me.speed, mz = me.vz / me.speed;
    for (let i = 0; i < 36; i++) {
      const o = i * 4, along = (S[o] - cam.position.x) * f.x + (S[o + 2] - cam.position.z) * f.z;
      if (!S[o + 3] || along < 2 || along > 36) { // hang a new one ahead, well off the axis
        const d = S[o + 3] ? 26 + Math.random() * 10 : 3 + Math.random() * 30, side = (i & 1 ? 1 : -1) * (2.6 + Math.random() * 5), y = 0.4 + Math.random() * 3.4;
        S[o] = cam.position.x + f.x * d - f.z * side; S[o + 1] = y; S[o + 2] = cam.position.z + f.z * d + f.x * side; S[o + 3] = 1;
      }
      const a = 0.22 * k * hr.wet * Math.min(1, Math.max(0, (36 - along) / 12));
      this.glints.put(S[o], S[o + 1], S[o + 2], 0.011, a * 1.1, a * 0.95, a * 0.85, mx * len, 0, mz * len);
    }
  }
}
