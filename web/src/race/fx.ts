/**
 * Race effects: smoke, spray, sparks, streaks, lamp glows, road light, skid marks and nitro jets. Reads the simulation only.
 * Five instanced or ring-buffered draws with fixed pools, so nothing is allocated per frame.
 * Overdraw is held down by small pools, a cap on puff size against camera distance and a fade close to the lens.
 */
import * as THREE from 'three';
import type { Fittings } from './fittings';
import type { CarSim } from './sim';
import { hr, vec } from './world/hour';

/** One car as the effects see it: the simulation, where its wheels are, and its own lamps and exhaust tips (car space, -Z forward). */
export interface FxCar extends Fittings {
  sim: CarSim; track: number; rearZ: number;
  shown: boolean; blip: number; // blip: 0-1 throttle stab while waiting on the grid
  // effect memory
  em: number; spray: number; boost: number; pop: number; was: boolean; gear: number; hit: number; rub: number; wheel: Float32Array;
}
export const fxCar = (sim: CarSim, track: number, rearZ: number, at: Fittings): FxCar =>
  ({ sim, track, rearZ, ...at, shown: true, blip: 0, em: 0, spray: 0, boost: 0, pop: 0, was: false, gear: 1, hit: 0, rub: 0, wheel: new Float32Array(8).fill(NaN) });

const canvas = (w: number, h: number, draw: (c: CanvasRenderingContext2D) => void): THREE.CanvasTexture => { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d')!); return new THREE.CanvasTexture(c); };
/** A broken-edged puff: value noise inside a round falloff, red channel carries the thickness for shading. */
const puffTex = (): THREE.CanvasTexture => canvas(128, 128, c => {
  const img = c.createImageData(128, 128), h = (x: number, y: number): number => { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };
  const n = (x: number, y: number): number => { const i = Math.floor(x), j = Math.floor(y), f = x - i, g = y - j, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g); return (h(i, j) * (1 - u) + h(i + 1, j) * u) * (1 - v) + (h(i, j + 1) * (1 - u) + h(i + 1, j + 1) * u) * v; };
  for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) {
    const f = n(x / 22, y / 22) * 0.55 + n(x / 10 + 5, y / 10) * 0.3 + n(x / 4.5, y / 4.5 + 9) * 0.15, d = Math.hypot(x - 63.5, y - 63.5) / 63.5;
    const a = Math.max(0, Math.min(1, (1 - d - (1 - f) * 0.45) * 1.5)) ** 1.5, k = (y * 128 + x) * 4; img.data[k] = img.data[k + 1] = img.data[k + 2] = Math.min(255, f * 300); img.data[k + 3] = a * 255;
  }
  c.putImageData(img, 0, 0);
});
const dotTex = (): THREE.CanvasTexture => canvas(64, 64, c => { const g = c.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, '#fff'); g.addColorStop(0.25, '#ffffffb0'); g.addColorStop(0.6, '#ffffff30'); g.addColorStop(1, '#ffffff00'); c.fillStyle = g; c.fillRect(0, 0, 64, 64); });

const quad = (): THREE.InstancedBufferGeometry => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); return g; };
const inst = (g: THREE.InstancedBufferGeometry, name: string, n: number, size: number): THREE.InstancedBufferAttribute => { const a = new THREE.InstancedBufferAttribute(new Float32Array(n * size), size); a.setUsage(THREE.DynamicDrawUsage); g.setAttribute(name, a); return a; };

/** Smoke, spray and mist. Lit in the vertex shader by the four nearest street lamps, faded where it meets the road. */
class Puffs {
  private readonly pos: THREE.InstancedBufferAttribute; private readonly col: THREE.InstancedBufferAttribute; private readonly sr: THREE.InstancedBufferAttribute;
  private readonly g = quad(); readonly mesh: THREE.Mesh; readonly lamps = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  /** Tail lamps that redden what hangs behind them: x y z and strength. */
  readonly tails = [new THREE.Vector4(), new THREE.Vector4(), new THREE.Vector4(), new THREE.Vector4()];
  private readonly p: Float32Array; private next = 0; // x y z vx vy vz age life size0 size1 alpha shade rot drag
  constructor(private readonly n: number) {
    this.p = new Float32Array(n * 14); this.pos = inst(this.g, 'aPos', n, 3); this.col = inst(this.g, 'aCol', n, 2); this.sr = inst(this.g, 'aSR', n, 2);
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, uniforms: { map: { value: puffTex() }, uL: { value: this.lamps }, uR: { value: this.tails } },
      vertexShader: `attribute vec3 aPos; attribute vec2 aCol,aSR; uniform vec3 uL[4]; uniform vec4 uR[4]; varying vec2 vUv; varying vec3 vLit; varying float vA,vY;
        void main(){ vec3 R=vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]), U=vec3(viewMatrix[0][1],viewMatrix[1][1],viewMatrix[2][1]);
          vec3 toCam=cameraPosition-aPos; float dist=length(toCam), s=min(aSR.x,dist*.22), c=cos(aSR.y), sn=sin(aSR.y);
          vec2 o=position.xy, q=vec2(c*o.x-sn*o.y, sn*o.x+c*o.y)*s; vec3 off=R*q.x+U*q.y, wp=aPos+off;
          vec3 N=normalize(off+toCam/dist*s*.8);
          ${hr.sun ? `vec3 lit=mix(${vec(hr.ground)},${vec(hr.sky)},N.y*.5+.5)+${vec(hr.col)}*max(dot(N,${vec(hr.dir)})*.5+.5,0.)*.22;` : `vec3 lit=mix(vec3(.10,.10,.14),vec3(.22,.25,.38),N.y*.5+.5);
          for(int i=0;i<4;i++){ vec3 L=uL[i]-wp; float d2=dot(L,L); lit+=vec3(1.,.60,.28)*(max(dot(N,L*inversesqrt(d2))*.6+.4,0.)*34./(22.+d2)); }`}
          vLit=lit*aCol.y; for(int i=0;i<4;i++){ vec3 L=uR[i].xyz-wp; vLit+=vec3(1.,.04,.02)*(uR[i].w/(.6+dot(L,L))); } vA=aCol.x*smoothstep(2.5,8.,dist); vY=wp.y; vUv=o*.5+.5; gl_Position=projectionMatrix*viewMatrix*vec4(wp,1.); }`,
      fragmentShader: `uniform sampler2D map; varying vec2 vUv; varying vec3 vLit; varying float vA,vY;
        void main(){ vec4 t=texture2D(map,vUv); float a=t.a*vA*smoothstep(0.,.4,vY); if(a<.008) discard; gl_FragColor=vec4(vLit*(.55+.7*t.r),a); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 6; this.g.instanceCount = 0;
  }
  clear(): void { this.p.fill(0); this.g.instanceCount = 0; }
  add(x: number, y: number, z: number, vx: number, vy: number, vz: number, life: number, s0: number, s1: number, alpha: number, shade: number, drag: number): void {
    const o = this.next * 14, p = this.p; this.next = (this.next + 1) % this.n;
    p[o] = x; p[o + 1] = y; p[o + 2] = z; p[o + 3] = vx; p[o + 4] = vy; p[o + 5] = vz; p[o + 6] = 0; p[o + 7] = life; p[o + 8] = s0; p[o + 9] = s1; p[o + 10] = alpha; p[o + 11] = shade; p[o + 12] = Math.random() * 6.28; p[o + 13] = drag;
  }
  update(dt: number): void {
    const p = this.p, A = this.pos.array as Float32Array, C = this.col.array as Float32Array, S = this.sr.array as Float32Array; let k = 0;
    for (let i = 0; i < this.n; i++) {
      const o = i * 14, life = p[o + 7]; if (!life) continue; const age = (p[o + 6] += dt); if (age >= life) { p[o + 7] = 0; continue; }
      const d = Math.exp(-p[o + 13] * dt); p[o + 3] = p[o + 3] * d + 0.5 * (1 - d); p[o + 4] *= d; p[o + 5] = p[o + 5] * d + 0.25 * (1 - d); // settles into a light sea breeze
      p[o] += p[o + 3] * dt; p[o + 1] += p[o + 4] * dt; p[o + 2] += p[o + 5] * dt;
      const u = age / life, grow = 1 - (1 - u) * (1 - u);
      A[k * 3] = p[o]; A[k * 3 + 1] = p[o + 1]; A[k * 3 + 2] = p[o + 2];
      C[k * 2] = p[o + 10] * Math.min(1, age * 14) * (1 - u) * (1 - u * 0.3); C[k * 2 + 1] = p[o + 11];
      S[k * 2] = p[o + 8] + (p[o + 9] - p[o + 8]) * grow; S[k * 2 + 1] = p[o + 12] + age * 0.35 * (i & 1 ? 1 : -1); k++;
    }
    this.g.instanceCount = k; this.pos.needsUpdate = this.col.needsUpdate = this.sr.needsUpdate = true;
  }
}

/** Additive quads: sparks and streaks stretched along their motion, and lamp glows that face the camera. */
class Glints {
  private readonly pos: THREE.InstancedBufferAttribute; private readonly dir: THREE.InstancedBufferAttribute; private readonly col: THREE.InstancedBufferAttribute;
  private readonly g = quad(); readonly mesh: THREE.Mesh; private k = 0;
  private readonly p: Float32Array; private next = 0; // live sparks: x y z vx vy vz age life
  /** Most of the player's velocity: a spark is drawn as the streak it makes past the chase camera. */
  readonly carry = new THREE.Vector3();
  constructor(private readonly n: number, private readonly sparks: number) {
    this.p = new Float32Array(sparks * 8); this.pos = inst(this.g, 'aPos', n, 4); this.dir = inst(this.g, 'aDir', n, 3); this.col = inst(this.g, 'aCol', n, 3);
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { map: { value: dotTex() } },
      vertexShader: `attribute vec4 aPos; attribute vec3 aDir,aCol; varying vec2 vUv; varying vec3 vC;
        void main(){ vec4 mv=viewMatrix*vec4(aPos.xyz,1.); vec3 d=(viewMatrix*vec4(aDir,0.)).xyz; float l=length(d.xy); vec2 ax=l>1e-4?d.xy/l:vec2(1.,0.);
          mv.xy+=ax*position.x*(aPos.w+l)+vec2(-ax.y,ax.x)*position.y*aPos.w; vUv=position.xy*.5+.5; vC=aCol; gl_Position=projectionMatrix*mv; }`,
      fragmentShader: `uniform sampler2D map; varying vec2 vUv; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*texture2D(map,vUv).a,1.); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 7; this.g.instanceCount = 0;
  }
  clear(): void { this.p.fill(0); this.g.instanceCount = 0; }
  spark(x: number, y: number, z: number, vx: number, vy: number, vz: number, life: number): void { const o = this.next * 8, p = this.p; this.next = (this.next + 1) % this.sparks; p[o] = x; p[o + 1] = y; p[o + 2] = z; p[o + 3] = vx; p[o + 4] = vy; p[o + 5] = vz; p[o + 6] = 0; p[o + 7] = life; }
  /** One quad for this frame only. */
  put(x: number, y: number, z: number, size: number, r: number, g: number, b: number, dx = 0, dy = 0, dz = 0): void {
    if (this.k >= this.n) return; const i = this.k++, A = this.pos.array as Float32Array, D = this.dir.array as Float32Array, C = this.col.array as Float32Array;
    A[i * 4] = x; A[i * 4 + 1] = y; A[i * 4 + 2] = z; A[i * 4 + 3] = size; D[i * 3] = dx; D[i * 3 + 1] = dy; D[i * 3 + 2] = dz; C[i * 3] = r; C[i * 3 + 1] = g; C[i * 3 + 2] = b;
  }
  begin(dt: number): void {
    this.k = 0; const p = this.p;
    for (let i = 0; i < this.sparks; i++) {
      const o = i * 8; if (!p[o + 7]) continue; const age = (p[o + 6] += dt); if (age >= p[o + 7]) { p[o + 7] = 0; continue; }
      p[o + 4] -= 13 * dt; p[o] += p[o + 3] * dt; p[o + 1] += p[o + 4] * dt; p[o + 2] += p[o + 5] * dt;
      if (p[o + 1] < 0.03) { p[o + 1] = 0.03; p[o + 4] *= -0.4; p[o + 3] *= 0.7; p[o + 5] *= 0.7; }
      const h = 1 - age / p[o + 7]; this.put(p[o], p[o + 1], p[o + 2], 0.026, 12 * h, 5.5 * h * h, 1.8 * h * h * h, (p[o + 3] - this.carry.x) * 0.018, p[o + 4] * 0.028, (p[o + 5] - this.carry.z) * 0.018);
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

/** Nitro jets: a lathed tongue with a white-blue core inside a blue-violet sheath, two per car. */
class Jets {
  readonly mesh: THREE.InstancedMesh; private readonly power: THREE.InstancedBufferAttribute; private readonly time = { value: 0 }; private k = 0;
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly s = new THREE.Vector3(); private readonly v = new THREE.Vector3(); private readonly up = new THREE.Vector3(0, 1, 0);
  constructor(n: number) {
    const pos: number[] = [], data: number[] = [], idx: number[] = [], R = 10, profile = [[0, 0.55], [0.07, 0.92], [0.18, 1], [0.34, 0.8], [0.54, 0.55], [0.76, 0.3], [1, 0.02]];
    for (const [layer, wide, long] of [[0, 1, 1], [1, 0.6, 0.6]]) {
      const base = pos.length / 3;
      profile.forEach(([u, r], j) => { for (let i = 0; i <= R; i++) { const a = (i / R) * Math.PI * 2; pos.push(Math.cos(a) * r * wide, Math.sin(a) * r * wide, u * long); data.push(u, layer); if (i && j) { const d = base + j * (R + 1) + i, c = d - 1, b = d - R - 1, e = b - 1; idx.push(e, b, c, c, b, d); } } });
    }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(data, 2)); g.setIndex(idx); g.computeVertexNormals();
    this.power = new THREE.InstancedBufferAttribute(new Float32Array(n), 1); g.setAttribute('aP', this.power);
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { uT: this.time },
      vertexShader: `attribute vec2 aD; attribute float aP; uniform float uT; varying vec2 vD; varying float vP; varying vec3 vN,vV;
        void main(){ vec3 p=position; float w=sin(aD.x*19.-uT*61.+instanceMatrix[3][0]*7.)*.5+sin(aD.x*7.-uT*37.+aD.y*3.)*.5; p.xy*=1.+.28*w*aD.x; p.z*=1.+.09*sin(uT*47.+instanceMatrix[3][2]);
          vec4 mv=modelViewMatrix*instanceMatrix*vec4(p,1.); vD=aD; vP=aP; vN=normalize(normalMatrix*mat3(instanceMatrix)*normal); vV=-mv.xyz; gl_Position=projectionMatrix*mv; }`,
      fragmentShader: `varying vec2 vD; varying float vP; varying vec3 vN,vV;
        void main(){ float u=vD.x, f=abs(dot(normalize(vN),normalize(vV)));
          vec3 c=vD.y>.5 ? mix(vec3(3.,4.4,6.5),vec3(.18,.85,4.6),smoothstep(0.,.7,u)) : mix(vec3(.15,.75,3.2),mix(vec3(.02,.12,2.2),vec3(.5,.04,.75),smoothstep(.55,1.,u)),smoothstep(0.,.35,u));
          float a=(vD.y>.5?pow(f,2.4)*(.3+.6*pow(abs(sin(u*11.+.4)),4.)):f*.45+.06)*pow(max(0.,1.-u),.7); /* shock diamonds in the core */ gl_FragColor=vec4(c*a*vP,1.); }`,
    });
    this.mesh = new THREE.InstancedMesh(g, m, n); this.mesh.frustumCulled = false; this.mesh.renderOrder = 8; this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); this.mesh.count = 0;
  }
  begin(dt: number): void { this.k = 0; this.time.value += dt; }
  put(x: number, y: number, z: number, h: number, radius: number, length: number, power: number): void {
    this.q.setFromAxisAngle(this.up, h); this.m.compose(this.v.set(x, y, z), this.q, this.s.set(radius, radius, length)); this.mesh.setMatrixAt(this.k, this.m); (this.power.array as Float32Array)[this.k++] = power;
  }
  end(): void { this.mesh.count = this.k; this.mesh.visible = this.k > 0; this.mesh.instanceMatrix.needsUpdate = this.power.needsUpdate = true; }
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
  readonly group = new THREE.Group();
  private readonly puffs: Puffs; private readonly glints: Glints; private readonly marks = new Marks(); private readonly jets = new Jets(16); private readonly pools = new Pools(40);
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
    this.full = this.rate = phone ? 0.75 : 1; this.puffs = new Puffs(phone ? 480 : 720); this.glints = new Glints(360, 200);
    this.noMirror = [this.puffs.mesh, this.glints.mesh, this.marks.mesh, this.pools.mesh]; this.group.add(this.marks.mesh, this.pools.mesh, this.puffs.mesh, this.glints.mesh, this.jets.mesh);
  }
  save(share: number): void { this.rate = this.full * share; }
  reset(): void { this.puffs.clear(); this.glints.clear(); this.marks.clear(); this.streak.fill(0); this.t = 0; }

  /** calm: reduced motion, so no speed streaks. */
  update(dt: number, cars: FxCar[], cam: THREE.PerspectiveCamera, lamps: THREE.Vector3[], player: FxCar, calm: boolean): void {
    this.t += dt; this.marks.time.value += dt; this.lamps(cam, lamps);
    for (let i = 0; i < 4; i++) { const c = cars[i], r = this.puffs.tails[i]; if (c) r.set(c.sim.x + Math.sin(c.sim.h) * (c.tail.z + 0.4), c.tail.y, c.sim.z + Math.cos(c.sim.h) * (c.tail.z + 0.4), c.sim.braking ? 2.4 : 0.4 * hr.lamp); else r.w = 0; }
    this.glints.carry.set(player.sim.vx * 0.7, 0, player.sim.vz * 0.7); this.glints.begin(dt); this.jets.begin(dt); this.pools.begin(); cam.getWorldDirection(this.fwd);
    for (const c of cars) this.car(dt, c, cam, c === player);
    if (!calm) this.streaks(dt, player.sim, cam);
    this.glints.end(); this.jets.end(); this.pools.end(); this.puffs.update(dt);
  }
  /** The four lamps nearest the lens light the smoke. */
  private lamps(cam: THREE.PerspectiveCamera, lamps: THREE.Vector3[]): void {
    const n = this.near, d = this.nearD; d.fill(1e12); n.fill(-1);
    for (let i = 0; i < lamps.length; i++) { const e = (lamps[i].x - cam.position.x) ** 2 + (lamps[i].z - cam.position.z) ** 2; let j = 3; if (e >= d[3]) continue; while (j && e < d[j - 1]) { d[j] = d[j - 1]; n[j] = n[j - 1]; j--; } d[j] = e; n[j] = i; }
    for (let i = 0; i < 4; i++) if (n[i] >= 0) this.puffs.lamps[i].copy(lamps[n[i]]);
  }

  private car(dt: number, c: FxCar, cam: THREE.PerspectiveCamera, mine: boolean): void {
    const s = c.sim, v = s.speed, sh = Math.sin(s.h), ch = Math.cos(s.h), P = this.puffs, rnd = Math.random, wx = this.wx, wz = this.wz;
    this.ox = s.x; this.oz = s.z; this.sh = sh; this.ch = ch;
    const dist = Math.hypot(s.x - cam.position.x, s.z - cam.position.z), ahead = (s.x - cam.position.x) * this.fwd.x + (s.z - cam.position.z) * this.fwd.z, live = mine || (dist < 80 && ahead > -12);
    // Rear tyres: smoke when they slide, spray and a pressed-out track on the wet road when they roll fast
    const slip = s.slip, smoking = slip > 0.16 && v > 3, wet = v > (hr.rain ? 6 : 16);
    c.em = smoking ? c.em + dt * (16 + 40 * slip) * this.rate : 0; c.spray = wet && live ? c.spray + dt * (hr.rain ? Math.min(1, v / 30) * (mine ? 34 : 44) : Math.min(1, (v - 16) / 40) * (mine ? 16 : 30) * hr.wet) * this.rate : 0;
    // a launch spins the wheels in place: a thinner, tighter cloud than a slide, so the car stays readable
    const launch = v < 14 ? 0.55 : 1;
    for (let w = 0; w < 2; w++) {
      const side = w ? 1 : -1, x = wx(side * c.track, c.rearZ), z = wz(side * c.track, c.rearZ);
      for (let k = 0; k < 2; k++) {
        const o = w * 4 + k * 2, on = k ? wet && hr.wet > 0.3 && dist < 45 : slip > 0.3 && v > 4, step = k ? 1.6 : 0.55, lx = c.wheel[o], lz = c.wheel[o + 1];
        if (!on) { c.wheel[o] = NaN; continue; }
        const run = Math.hypot(x - lx, z - lz);
        if (run > step && run < 6) this.marks.add(k as 0 | 1, lx, lz, x, z, k ? 0.34 : 0.31, k ? Math.min(1, v / 50) : Math.min(1, slip * 1.4));
        if (!(run <= step)) { c.wheel[o] = x; c.wheel[o + 1] = z; } // also picks up a fresh start
      }
      for (let e = Math.floor(c.em); e > 0; e--) P.add(x + (rnd() - 0.5) * 0.3, 0.22 + rnd() * 0.15, z + (rnd() - 0.5) * 0.3, s.vx * 0.22 + (rnd() - 0.5) * 2.2, 0.35 + rnd() * 1.1, s.vz * 0.22 + (rnd() - 0.5) * 2.2, 1.6 + rnd() * 1.2, 0.42 * launch, (1.7 + rnd() * slip) * launch, (0.22 + 0.3 * slip) * launch, 0.6, 2.2);
      for (let e = Math.floor(c.spray); e > 0; e--) P.add(x - sh * -0.45 + (rnd() - 0.5) * 0.35, 0.16 + rnd() * 0.22, z - ch * -0.45 + (rnd() - 0.5) * 0.35, s.vx * 0.62 + (rnd() - 0.5) * 3, 0.5 + rnd() * 1.7, s.vz * 0.62 + (rnd() - 0.5) * 3, (hr.rain ? 0.6 : 0.35) + rnd() * 0.45, hr.rain ? 0.3 : 0.18, (hr.rain ? 1.3 : 0.75) + rnd() * 0.6, (hr.rain ? (mine ? 0.07 : 0.12) * Math.min(1, v / 35) : (mine ? 0.085 : 0.16) * Math.min(1, (v - 12) / 30)), hr.rain ? 0.85 : 1.15, hr.rain ? 4.5 : 3.2);
    }
    c.em %= 1; c.spray %= 1;
    // Grid: a stab of throttle coughs a puff from the pipes
    const pipe = c.pipes[0], back = c.pipes[0].z; // tips sit in one plane: the first speaks for where they end
    if (c.blip > 0.6 && rnd() < dt * 26) { const o = c.pipes[Math.floor(rnd() * c.pipes.length)]; P.add(wx(o.x, back + 0.1), o.y, wz(o.x, back + 0.1), sh * 2 + (rnd() - 0.5), 0.25, ch * 2 + (rnd() - 0.5), 1.1, 0.12, 0.8, 0.22, 0.8, 2.5); }
    // Wall: sparks where the body rubs, a little dust with them
    if (s.scrape > 0.15 && v > 5 && live) {
      const side = s.hitSide * (c.track + 0.16);
      for (c.rub += dt * 170 * s.scrape * this.rate; c.rub >= 1; c.rub--) {
        const lz = -1.2 + rnd() * 3.2, out = -s.hitSide * (rnd() * 4 - 0.6); // most of them spray back onto the road
        this.glints.spark(wx(side, lz), 0.2 + rnd() * 0.45, wz(side, lz), s.vx * (0.72 + rnd() * 0.24) + ch * out, 0.6 + rnd() * 4.5, s.vz * (0.72 + rnd() * 0.24) - sh * out, 0.22 + rnd() * 0.45);
      }
      if (rnd() < dt * 14) P.add(wx(side, 1), 0.3, wz(side, 1), s.vx * 0.3, 0.6, s.vz * 0.3, 0.9, 0.25, 1.1, 0.18, 0.6, 2.5);
      const gx = wx(side, -0.2), gz = wz(side, -0.2); this.glints.put(gx, 0.4, gz, 0.4 + rnd() * 0.25, 5 * s.scrape, 2.2 * s.scrape, 0.6 * s.scrape); this.pools.put(gx, gz, s.h, 1.6, 2.6, 0.5 * s.scrape, 0.2 * s.scrape, 0.04);
    }
    // A knock between cars or against a wall throws one burst
    if (s.hit > c.hit + 0.2 && live) for (let i = 4 + s.hit * 14; i > 0; i--) { const side = s.hitSide * c.track, lz = (rnd() - 0.5) * 3; this.glints.spark(wx(side, lz), 0.35 + rnd() * 0.3, wz(side, lz), s.vx * 0.7 + (rnd() - 0.5) * 6, 1 + rnd() * 3, s.vz * 0.7 + (rnd() - 0.5) * 6, 0.2 + rnd() * 0.3); }
    c.hit = s.hit;
    // Nitro: a long flash on ignition, a steady jet, a quick collapse with a puff; an upshift pops unburnt fuel
    if (s.boosting && !c.was) c.pop = 1; if (!s.boosting && c.was) for (let i = 0; i < 5; i++) P.add(wx((rnd() - 0.5) * 0.4, back + 0.4), pipe.y, wz((rnd() - 0.5) * 0.4, back + 0.4), s.vx * 0.5 + (rnd() - 0.5) * 2, 0.4 + rnd(), s.vz * 0.5 + (rnd() - 0.5) * 2, 0.8, 0.2, 1, 0.2, 0.55, 3);
    if (s.gear > c.gear && !s.boosting && v > 22) c.pop = 0.55; c.gear = s.gear; c.was = s.boosting;
    c.boost += ((s.boosting ? 1 : 0) - c.boost) * Math.min(1, dt * (s.boosting ? 18 : 9)); c.pop = Math.max(0, c.pop - dt * 3.2);
    const jet = Math.max(c.boost, s.boosting ? 0 : c.pop * 0.7);
    if (jet > 0.04 && live) {
      const len = (0.45 + 1.1 * jet + 0.8 * c.pop) * (0.9 + rnd() * 0.2), rad = (c.pipes.length === 1 ? 0.095 : 0.068) * (0.6 + 0.4 * jet + 0.7 * c.pop);
      for (const o of c.pipes) { this.jets.put(wx(o.x, o.z), o.y, wz(o.x, o.z), s.h, rad, len, Math.min(1.25, 0.85 * jet + c.pop)); this.glints.put(wx(o.x, o.z + 0.1), o.y, wz(o.x, o.z + 0.1), 0.11 + 0.3 * c.pop, 0.04 * jet, 0.12 * jet, 0.5 * jet); this.glints.put(wx(o.x, o.z + 0.16), o.y, wz(o.x, o.z + 0.16), rad * 0.4, 1.4 * jet, 2.2 * jet, 3.5 * jet); }
      const bz = back + 0.5, spill = 0.15 + 0.85 * hr.lamp;
      this.pools.put(wx(0, bz + 1), wz(0, bz + 1), s.h, 1.5, 3, 0.012 * jet * spill, 0.07 * jet * spill, 0.34 * jet * spill);
    }
    if (!c.shown) return;
    // Lamps that read at night, and what they spill on the wet road
    const behind = (cam.position.x - s.x) * sh + (cam.position.z - s.z) * ch > 0, br = s.braking;
    // The glow is drawn out along the lamp's own width: a tight bar of light, not a disc over the tail
    const lamp = behind ? c.tail : c.head, size = behind ? c.tailR : c.headR, core = Math.min(0.075, Math.max(0.045, size.y)) * (behind && br ? 1.35 : 1), half = Math.max(0, size.x - core * 0.5);
    for (let side = -1; side <= 1; side += 2) {
      const lx = side * lamp.x, x = wx(lx, lamp.z), z = wz(lx, lamp.z), dx = cam.position.x - x, dy = cam.position.y - lamp.y, dz = cam.position.z - z, k = 0.2 / Math.hypot(dx, dy, dz);
      if (behind) this.glints.put(x + dx * k, lamp.y + dy * k, z + dz * k, 0.24, (br ? 0.2 : 0.075) * hr.lamp, 0.001, 0.001, ch * half * 0.6, 0, -sh * half * 0.6); // red glare in the wet air round the lamp
      if (!mine && hr.wet > 0.3) { // the road holds the lamp as a long thin streak running towards the lens
        const flat = Math.hypot(dx, dz), run = Math.min(9, flat * 0.4), I = (behind ? (br ? 0.3 : 0.12) : 0.2) * hr.wet * Math.min(1, Math.max(0, (flat - 6) / 6));
        if (I > 0.005) this.pools.put(x + (dx / flat) * run * 0.6, z + (dz / flat) * run * 0.6, Math.atan2(dx, dz), 0.16, run, I, behind ? I * 0.02 : I * 1.04, behind ? I * 0.02 : I * 1.2);
      }
      if (behind) this.glints.put(x + dx * k, lamp.y + dy * k, z + dz * k, core * 0.65, br ? 0.55 : 0.2 * (0.3 + 0.7 * hr.lamp), br ? 0.02 : 0.004, br ? 0.014 : 0.003, ch * half * 0.85, 0, -sh * half * 0.85);
      else if (hr.lamp && !(mine && this.hood)) this.glints.put(x + dx * k, lamp.y + dy * k, z + dz * k, core * 1.5, 0.3 * hr.lamp, 0.34 * hr.lamp, 0.45 * hr.lamp, ch * half, 0, -sh * half);
    }
    if (hr.rain && hr.lamp && live) for (let i = 0; i < (mine ? 26 : 10); i++) { // rain shows where the headlamps catch it: short bright ticks in the two cones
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
