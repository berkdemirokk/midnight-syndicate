/** Smoke, dust and mist: wisps from a drawn atlas, lit by the four nearest street lamps and the tail lamps, that curl, thin into holes and fade into the road. One draw. */
import { seen } from './world/hills';
import * as THREE from 'three';
import { seeded } from './world/kit';
import { hr, vec } from './world/hour';

export const quad = (): THREE.InstancedBufferGeometry => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); return g; };
export const inst = (g: THREE.InstancedBufferGeometry, name: string, n: number, size: number): THREE.InstancedBufferAttribute => { const a = new THREE.InstancedBufferAttribute(new Float32Array(n * size), size); a.setUsage(THREE.DynamicDrawUsage); g.setAttribute(name, a); return a; };

/** Four wisps side by side in a 2x2 sheet: stretched, swirled noise inside a lopsided envelope, so no two edges are alike and none is a disc. Red is the light in it, alpha how much. */
let sheet: HTMLCanvasElement | undefined;
const wisps = (): HTMLCanvasElement => {
  if (sheet) return sheet;
  const N = 192, c = document.createElement('canvas'); c.width = c.height = N * 2; const x2 = c.getContext('2d')!, img = x2.createImageData(N * 2, N * 2), r = seeded(41);
  const lat = Float32Array.from({ length: 64 * 64 }, r);
  const n = (x: number, y: number): number => { const i = Math.floor(x), j = Math.floor(y), f = x - i, g = y - j, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), a = (j & 63) * 64, b = ((j + 1) & 63) * 64, p = i & 63, q = (i + 1) & 63; return (lat[a + p] * (1 - u) + lat[a + q] * u) * (1 - v) + (lat[b + p] * (1 - u) + lat[b + q] * u) * v; };
  const fbm = (x: number, y: number): number => n(x, y) * 0.55 + n(x * 2.1 + 7, y * 2.1) * 0.28 + n(x * 4.3, y * 4.3 + 3) * 0.17;
  for (let t = 0; t < 4; t++) {
    const lobes = Array.from({ length: 4 }, () => [(r() - 0.5) * 0.8, (r() - 0.5) * 0.6, 0.32 + r() * 0.25, 0.2 + r() * 0.2]);
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const u = (x / (N - 1)) * 2 - 1, v = (y / (N - 1)) * 2 - 1, wx = u + (fbm(u * 2 + t * 9, v * 2) - 0.5) * 0.75, wy = v + (fbm(u * 2 + 5, v * 2 + t * 9) - 0.5) * 0.75;
      let e = 0; for (const [cx, cy, rx, ry] of lobes) e = Math.max(e, 1 - Math.hypot((wx - cx) / (rx * 1.4), (wy - cy) / (ry * 1.4)));
      const f = fbm(wx * 3.2 + t * 13, wy * 5.5), fil = Math.max(0, 1 - Math.abs(fbm(wx * 2.4 + 20, wy * 4 + t) - 0.5) * 7); // filaments along the noise's level lines
      const edge = Math.max(0, Math.min(1, (1 - Math.max(Math.abs(u), Math.abs(v))) * 4)), body = Math.max(0, e), a = Math.max(0, Math.min(1, body * body * (3 - 2 * body) * (0.15 + 1.1 * f) + fil * body * 0.4 - 0.03)) * edge;
      const k = ((y + (t >> 1) * N) * N * 2 + x + (t & 1) * N) * 4; img.data[k] = img.data[k + 1] = img.data[k + 2] = Math.min(255, (f * 0.8 + fil * 0.4) * 300); img.data[k + 3] = a * 255;
    }
  }
  x2.putImageData(img, 0, 0); return (sheet = c);
};

export class Puffs {
  private readonly pos: THREE.InstancedBufferAttribute; private readonly col: THREE.InstancedBufferAttribute; private readonly sr: THREE.InstancedBufferAttribute;
  private readonly g = quad(); readonly mesh: THREE.Mesh; readonly lamps = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
  /** Tail lamps that redden what hangs behind them: x y z and strength. */
  readonly tails = [new THREE.Vector4(), new THREE.Vector4(), new THREE.Vector4(), new THREE.Vector4()];
  private readonly p: Float32Array; private next = 0; private readonly r = seeded(5); // x y z vx vy vz age life size0 size1 alpha shade rot drag
  constructor(private readonly n: number) {
    this.p = new Float32Array(n * 14); this.pos = inst(this.g, 'aPos', n, 3); this.col = inst(this.g, 'aCol', n, 3); this.sr = inst(this.g, 'aSR', n, 3);
    const map = new THREE.CanvasTexture(wisps());
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, uniforms: { map: { value: map }, uL: { value: this.lamps }, uR: { value: this.tails } },
      vertexShader: `attribute vec3 aPos,aCol,aSR; uniform vec3 uL[4]; uniform vec4 uR[4]; varying vec2 vUv,vT; varying vec3 vLit,vBack; varying float vA,vY,vAge;
        void main(){ vec3 R=vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]), U=vec3(viewMatrix[0][1],viewMatrix[1][1],viewMatrix[2][1]);
          vec3 toCam=cameraPosition-aPos; float dist=length(toCam), s=min(aSR.x,dist*.17), c=cos(aSR.y), sn=sin(aSR.y);
          vec2 o=position.xy, q=vec2(c*o.x-sn*o.y*.72, sn*o.x+c*o.y*.72)*s; vec3 off=R*q.x+U*q.y, wp=aPos+off, eye=toCam/dist;
          vec3 N=normalize(off+eye*s*.6);
          vec3 back=vec3(0.);
          ${hr.sun ? `vec3 lit=mix(${vec(hr.ground)},${vec(hr.sky)},N.y*.5+.5)+${vec(hr.col)}*max(dot(N,${vec(hr.dir)})*.5+.5,0.)*.22;` : `vec3 lit=mix(vec3(.075,.08,.11),vec3(.2,.23,.36),N.y*.5+.5);
          for(int i=0;i<4;i++){ vec3 L=uL[i]-wp; float d2=dot(L,L); vec3 l=L*inversesqrt(d2), warm=vec3(1.,.62,.3); lit+=warm*(max(dot(N,l)*.65+.35,0.)*30./(20.+d2));
            float f=max(dot(-eye,l),0.); back+=warm*(f*f*f*f*60./(30.+d2)); }`}
          for(int i=0;i<4;i++){ vec3 L=uR[i].xyz-wp; lit+=vec3(1.,.05,.025)*(uR[i].w/(.5+dot(L,L))); }
          vLit=lit*aCol.y; vBack=back*aCol.y*${hr.sun ? ".3" : "1."}; vA=aCol.x*smoothstep(2.2,6.5,dist); vAge=aCol.z; vY=wp.y; vUv=o*.5+.5; vT=vec2(mod(aSR.z,2.),floor(aSR.z*.5))*.5;
          vec4 mv=viewMatrix*vec4(wp,1.); gl_Position=projectionMatrix*mv;
          vec4 near=projectionMatrix*vec4(mv.xy,mv.z+min(s*.5,.45),1.); gl_Position.z=near.z/near.w*gl_Position.w; }`, // depth tested a little nearer the lens, so a wisp is not sliced where it meets the body
      fragmentShader: `uniform sampler2D map; varying vec2 vUv,vT; varying vec3 vLit,vBack; varying float vA,vY,vAge;
        void main(){ vec2 uv=vUv; vec4 w=texture2D(map,vT+uv*.5); uv+=(vec2(w.r,w.a)-.5)*.22*vAge; // it drags itself into curls as it ages
          vec4 t=texture2D(map,vT+clamp(uv,.01,.99)*.5);
          float hole=vAge*.3, a=smoothstep(hole,hole+.95,t.a)*vA*(1.-.45*vAge)*smoothstep(0.,.55,vY); if(a<.006) discard;
          gl_FragColor=vec4(vLit*(.5+.85*t.r)+vBack*(1.-t.a*.8),a); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 6; this.g.instanceCount = 0;
  }
  clear(): void { this.p.fill(0); this.next = 0; this.g.instanceCount = 0; }
  add(x: number, y: number, z: number, vx: number, vy: number, vz: number, life: number, s0: number, s1: number, alpha: number, shade: number, drag: number): void {
    const o = this.next * 14, p = this.p; this.next = (this.next + 1) % this.n;
    p[o] = x; p[o + 1] = y; p[o + 2] = z; p[o + 3] = vx; p[o + 4] = vy; p[o + 5] = vz; p[o + 6] = 0; p[o + 7] = life; p[o + 8] = s0; p[o + 9] = s1; p[o + 10] = alpha; p[o + 11] = shade; p[o + 12] = this.r() * 6.28; p[o + 13] = drag;
  }
  update(dt: number): void {
    const p = this.p, A = this.pos.array as Float32Array, C = this.col.array as Float32Array, S = this.sr.array as Float32Array; let k = 0;
    for (let i = 0; i < this.n; i++) {
      const o = i * 14, life = p[o + 7]; if (!life) continue; const age = (p[o + 6] += dt); if (age >= life) { p[o + 7] = 0; continue; }
      const d = Math.exp(-p[o + 13] * dt); p[o + 3] = p[o + 3] * d + 0.5 * (1 - d); p[o + 4] *= d; p[o + 5] = p[o + 5] * d + 0.25 * (1 - d); // settles into a light sea breeze
      const swirl = Math.sin(age * 4.5 + p[o + 12] * 3) * 0.55 * dt; // each wisp circles its own path
      p[o] += p[o + 3] * dt + swirl; p[o + 1] += p[o + 4] * dt; p[o + 2] += p[o + 5] * dt - swirl * ((i & 1) * 2 - 1);
      const u = age / life, grow = 1 - (1 - u) * (1 - u), turn = i & 1 ? 1 : -1;
      A[k * 3] = p[o]; A[k * 3 + 1] = p[o + 1]; A[k * 3 + 2] = p[o + 2];
      C[k * 3] = p[o + 10] * Math.min(1, age * 11) * (1 - u); C[k * 3 + 1] = p[o + 11]; C[k * 3 + 2] = u;
      S[k * 3] = p[o + 8] + (p[o + 9] - p[o + 8]) * grow; S[k * 3 + 1] = Math.sin(p[o + 12]) * 0.7 + age * turn * (1.1 - u * 0.6); S[k * 3 + 2] = i & 3; k++;
    }
    this.g.instanceCount = k; this.mesh.visible = k > 0; this.pos.needsUpdate = this.col.needsUpdate = this.sr.needsUpdate = true;
  }
  /** Screens' worth of smoke quads drawn over each other this frame, for the overdraw report. */
  cover(cam: THREE.PerspectiveCamera): number {
    const A = this.pos.array as Float32Array, S = this.sr.array as Float32Array, t = Math.tan((cam.fov * Math.PI) / 360); let sum = 0;
    const v = new THREE.Vector3();
    for (let i = 0; i < this.g.instanceCount; i++) { seen(v.set(A[i * 3], A[i * 3 + 1], A[i * 3 + 2]), cam); const dist = v.distanceTo(cam.position); v.project(cam); if (v.z > 1 || Math.abs(v.x) > 1.3 || Math.abs(v.y) > 1.3) continue; const h = Math.min(S[i * 3], dist * 0.17) / (dist * t); sum += (h * h * 0.72) / cam.aspect; }
    return sum;
  }
}
