/**
 * Water off the wheels on a wet road: from each rear tyre a low fan of fine mist and drops that trails back and dissolves, grey-white,
 * lit gold by the street lamps and only faintly red by the tail lamps. The same puffs throw the splash of a landing. One draw, all motion on the graphics card.
 */
import * as THREE from 'three';
import { hr } from './world/hour';
import { seeded } from './world/kit';

const N = 28, P = 16; // tails: 8 cars x 2 wheels and 12 for landings; puffs in each
export class Spray {
  readonly mesh: THREE.Mesh; private readonly g = new THREE.InstancedBufferGeometry(); private k = 0;
  private readonly at: THREE.InstancedBufferAttribute; private readonly how: THREE.InstancedBufferAttribute; private readonly time = { value: 0 };
  constructor(lamps: THREE.Vector3[], tails: THREE.Vector4[]) {
    const pos: number[] = [], idx: number[] = [];
    // position: corner x, corner y, which puff of the tail (0-1)
    for (let i = 0; i < P; i++) { const a = i * 4; pos.push(-1, -1, i / P, 1, -1, i / P, 1, 1, i / P, -1, 1, i / P); idx.push(a, a + 1, a + 2, a, a + 2, a + 3); }
    this.g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); this.g.setIndex(idx);
    const inst = (name: string): THREE.InstancedBufferAttribute => { const a = new THREE.InstancedBufferAttribute(new Float32Array(N * 4), 4); a.setUsage(THREE.DynamicDrawUsage); this.g.setAttribute(name, a); return a; };
    this.at = inst('aAt'); this.how = inst('aHow');
    const r = seeded(23), data = new Uint8Array(64 * 64 * 4); for (let i = 0; i < data.length; i++) data[i] = r() * 256;
    const nz = new THREE.DataTexture(data, 64, 64); nz.wrapS = nz.wrapT = THREE.RepeatWrapping; nz.magFilter = nz.minFilter = THREE.LinearFilter; nz.needsUpdate = true;
    const m = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { nz: { value: nz }, uT: this.time, uL: { value: lamps }, uR: { value: tails } },
      // aAt: x y z and heading; aHow: length, height, strength, side (-1 or 1). Each puff leaves the tyre, spreads out in a fan, falls back and thins.
      vertexShader: `attribute vec4 aAt,aHow; uniform float uT; uniform vec3 uL[4]; uniform vec4 uR[4]; varying vec2 vC, vU; varying vec3 vL; varying float vA, vH;
        float h1(float n){ return fract(sin(n*91.7)*4375.5); }
        void main(){ float id=position.z*${P}., len=aHow.x, high=aHow.y, side=aHow.w;
          float turn=uT*3.1+position.z+h1(aAt.w+side)*.3, n=floor(turn)*13.+id+side*7., u=fract(turn), j=h1(n), k=h1(n+.5);
          float back=.12+u*len*(.85+.3*j), across=side*(.04+u*u*.55)+(k-.5)*(.16+u*.9), up=.05+high*sin(min(u*1.7,1.)*1.5708)*(.25+.95*j*j)-high*.45*u*u;
          float c=cos(aAt.w), s=sin(aAt.w); vec3 p=vec3(aAt.x+c*across+s*back, aAt.y+up, aAt.z-s*across+c*back);
          float size=(.12+u*(.2+.14*len))*(.75+.5*k);
          vec3 right=vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]), top=vec3(viewMatrix[0][1],viewMatrix[1][1],viewMatrix[2][1]);
          vec3 to=cameraPosition-p; float far=length(to); vec3 eye=to/far;
          vA=aHow.z*(1.-u)*sqrt(1.-u)*smoothstep(0.,.1,u)*smoothstep(1.8,4.5,far);
          // fill rate: no puff grows past a share of the picture near the lens, and one too faint to see is not drawn at all
          vec3 q=p+(right*position.x+top*position.y*.72)*min(size,far*.13)*step(.006,vA);
          vH=q.y-aAt.y;
          vec3 lit=${hr.sun ? 'vec3(.42,.46,.52)' : 'vec3(.24,.27,.34)'};
          ${hr.sun ? '' : 'for(int i=0;i<4;i++){ vec3 L=uL[i]-p; float d2=dot(L,L); float f=max(dot(-eye,L*inversesqrt(d2)),0.); lit+=vec3(.9,.7,.45)*(6./(14.+d2)+f*f*f*f*f*f*24./(40.+d2)); }'}
          float red=0.; for(int i=0;i<4;i++){ vec3 L=uR[i].xyz-p; red+=(uR[i].w+.12)*.12/(.6+dot(L,L)); }
          vL=lit+vec3(1.,.08,.05)*min(red,.16); // water has no colour of its own: the tail lamp only tints it, close by
          vC=position.xy; vU=vec2(position.x*.07+j*3.1, position.y*.1+k*5.7-u*.3);
          gl_Position=projectionMatrix*viewMatrix*vec4(q,1.); }`,
      fragmentShader: `uniform sampler2D nz; uniform float uT; varying vec2 vC, vU; varying vec3 vL; varying float vA, vH;
        void main(){ float r=dot(vC,vC); if(r>1.) discard;
          float mist=texture2D(nz,vU).r*.65+texture2D(nz,vU*2.1).g*.35, drop=smoothstep(.62,.9,texture2D(nz,vec2(vC.x*.55,vC.y*.16-uT*1.7)+vU*.5).b);
          // no outline anywhere: it dies out to the rim, and into the road from just above it
          float o=vA*(1.-r)*(1.-r)*(smoothstep(.2,.85,mist)*.95+drop*.25)*smoothstep(-.02,.2,vH); gl_FragColor=vec4(vL*o,1.); }`,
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
