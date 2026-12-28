/**
 * Water off the wheels on a wet road: for each rear wheel a rooster tail of one ribbon that climbs and falls back and two ragged curtains across it,
 * drawn as running droplet streaks and lit red by the tail lamps, gold by the street lamps. The same sheets throw the splash of a landing. One draw, all motion on the graphics card.
 */
import * as THREE from 'three';
import { hr } from './world/hour';
import { seeded } from './world/kit';

const N = 24; // 6 cars x 2 wheels and 12 for landings
export class Spray {
  readonly mesh: THREE.Mesh; private readonly g = new THREE.InstancedBufferGeometry(); private k = 0;
  private readonly at: THREE.InstancedBufferAttribute; private readonly how: THREE.InstancedBufferAttribute; private readonly time = { value: 0 };
  constructor(lamps: THREE.Vector3[], tails: THREE.Vector4[]) {
    const pos: number[] = [], idx: number[] = [];
    // position: u along 0-1, v across -1..1, kind (0 ribbon, 1 curtain)
    const strip = (cols: number, rows: number, at: (i: number, j: number) => [number, number, number]): void => {
      const base = pos.length / 3; for (let j = 0; j <= rows; j++) for (let i = 0; i <= cols; i++) pos.push(...at(i / cols, j / rows));
      for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const a = base + j * (cols + 1) + i, b = a + cols + 1; idx.push(a, a + 1, b, b, a + 1, b + 1); }
    };
    strip(2, 8, (i, j) => [j, i * 2 - 1, 0]);
    for (const u of [0.3, 0.62]) strip(4, 2, (i, j) => [u, i * 2 - 1, 1 + j]);
    this.g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); this.g.setIndex(idx);
    const inst = (name: string): THREE.InstancedBufferAttribute => { const a = new THREE.InstancedBufferAttribute(new Float32Array(N * 4), 4); a.setUsage(THREE.DynamicDrawUsage); this.g.setAttribute(name, a); return a; };
    this.at = inst('aAt'); this.how = inst('aHow');
    const r = seeded(23), data = new Uint8Array(64 * 64 * 4); for (let i = 0; i < data.length; i++) data[i] = r() * 256;
    const nz = new THREE.DataTexture(data, 64, 64); nz.wrapS = nz.wrapT = THREE.RepeatWrapping; nz.magFilter = nz.minFilter = THREE.LinearFilter; nz.needsUpdate = true;
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { nz: { value: nz }, uT: this.time, uL: { value: lamps }, uR: { value: tails } },
      // aAt: x y z and heading; aHow: length, height, strength, side (-1 or 1)
      vertexShader: `attribute vec4 aAt,aHow; uniform float uT; uniform vec3 uL[4]; uniform vec4 uR[4]; varying vec2 vU,vQ; varying vec3 vC; varying float vA,vK; varying vec3 vP;
        void main(){ float u=position.x, v=position.y, k=step(.5,position.z), top=max(position.z-1.,0.), len=aHow.x, high=aHow.y, side=aHow.w;
          float arc=pow(sin(min(u*2.1,3.14159)),.8)*(.92+.08*sin(uT*23.+aAt.x*3.+u*9.)), wide=.14+u*.42;
          float across=v*wide+side*u*u*.5, up=high*arc*mix(1.-v*v*.35,top*(1.-v*v*.65)*1.25,k), back=u*len-v*v*u*.35;
          float c=cos(aAt.w), s=sin(aAt.w); vec3 p=vec3(aAt.x+c*across+s*back, aAt.y+.04+up, aAt.z-s*across+c*back);
          vP=p; vec3 to=cameraPosition-p; float far=length(to); vec3 eye=to/far;
          vec3 lit=${hr.sun ? 'vec3(.55,.6,.68)' : 'vec3(.07,.085,.125)'};
          ${hr.sun ? '' : 'for(int i=0;i<4;i++){ vec3 L=uL[i]-p; float d2=dot(L,L); float f=max(dot(-eye,L*inversesqrt(d2)),0.); lit+=vec3(1.,.64,.26)*(9./(14.+d2)+f*f*f*f*f*f*34./(40.+d2)); }'}
          for(int i=0;i<4;i++){ vec3 L=uR[i].xyz-p; lit+=vec3(1.,.045,.02)*((uR[i].w+.12)*.85/(.55+dot(L,L))); }
          vC=lit; vK=k; vQ=vec2(v, k>.5 ? top : u); vU=vec2(v*wide+aAt.w*.7+side*.31+u*.9*k, mix(u*len,up,k)); vA=aHow.z*(1.-u*u)*smoothstep(2.,4.2,far)*mix(1.,.55,k)*(k>.5 ? 1. : smoothstep(0.,.08,u));
          gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
      fragmentShader: `uniform sampler2D nz; uniform float uT; varying vec2 vU,vQ; varying vec3 vC,vP; varying float vA,vK;
        void main(){ vec2 run=vK>.5 ? vec2(vU.x*.75,vU.y*.42-uT*1.3) : vec2(vU.x*1.9+vU.y*.05,vU.y*.13-uT*1.9);
          float a=texture2D(nz,run).r, b=texture2D(nz,run*vec2(2.3,1.9)+vec2(.37,-uT*.9)).g, ragged=texture2D(nz,vU*vec2(.11,.06)+vec2(0.,-uT*.7)).b;
          // torn outline: the noise eats the sides and the crest, so no sheet shows its own shape
          float edge=1.-smoothstep(.15,1.,abs(vQ.x)+(ragged-.5)*1.1), crest=vK>.5 ? 1.-smoothstep(.2,1.,vQ.y+(ragged-.5)*.9) : 1.;
          float drop=smoothstep(.56,1.,a*.55+b*.62), mist=smoothstep(.0,.95,ragged*.75+a*.25);
          float o=(drop*.24+mist*.5)*vA*edge*crest;
          // a sheet seen from its edge piles up into a line: it thins there, so the plume has no outline
          vec3 n=normalize(cross(dFdx(vP),dFdy(vP))+1e-9); o*=.12+.88*smoothstep(.08,.7,abs(dot(n,normalize(cameraPosition-vP)))); if(o<.004) discard; gl_FragColor=vec4(vC*o,1.); }`,
    });
    this.mesh = new THREE.Mesh(this.g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = 6; this.g.instanceCount = 0; this.mesh.visible = false;
  }
  clear(): void { this.g.instanceCount = 0; this.mesh.visible = false; this.time.value = 0; }
  begin(dt: number): void { this.k = 0; this.time.value += dt; }
  /** One tail for this frame: at the wheel's contact patch, trailing towards the car's back. */
  put(x: number, y: number, z: number, h: number, length: number, height: number, strength: number, side: number): void {
    if (this.k >= N) return; const i = this.k++ * 4, A = this.at.array as Float32Array, H = this.how.array as Float32Array;
    A[i] = x; A[i + 1] = y; A[i + 2] = z; A[i + 3] = h; H[i] = length; H[i + 1] = height; H[i + 2] = strength; H[i + 3] = side;
  }
  end(): void { this.g.instanceCount = this.k; this.mesh.visible = this.k > 0; this.at.needsUpdate = this.how.needsUpdate = true; }
}
