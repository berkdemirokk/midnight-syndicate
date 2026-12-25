/** Rain: streaks in three depths, specks and puddle ripples on the road, drips from the shop awnings. Everything moves on the graphics card from the camera and the clock;
 *  a frame only copies the lamps nearest the lens into uniforms. */
import * as THREE from 'three';
import { tier } from '../../ctx';
import { seeded } from './kit';
import { noise, time } from './shader';

const phone = tier === 'phone';
const quad = (n: number, seed: number): THREE.InstancedBufferGeometry => {
  const g = new THREE.InstancedBufferGeometry(), r = seeded(seed); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, 0, 0, 1, 0, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]);
  g.setAttribute('aS', new THREE.InstancedBufferAttribute(Float32Array.from({ length: n * 4 }, r), 4)); g.instanceCount = n; return g;
};
/** Lamp light arriving at a drop: a faint share of the night, and the six lamps nearest the lens. */
const LIT = `uniform vec3 uL[6]; vec3 lit(vec3 p){ vec3 c=vec3(.13,.16,.24); for(int i=0;i<6;i++){ vec3 d=uL[i]-p; c+=vec3(1.,.66,.34)*(14./(5.+dot(d,d))); }
  vec3 d=p-cameraPosition; float l=length(d), ahead=dot(d/l,-vec3(viewMatrix[0][2],viewMatrix[1][2],viewMatrix[2][2])); // the headlamps: a white wedge of drops ahead of the car
  return c+vec3(.55,.62,.75)*smoothstep(.86,.98,ahead)*smoothstep(4.,9.,l)*smoothstep(30.,13.,l)*smoothstep(3.2,.4,p.y); }`;
const add = (g: THREE.InstancedBufferGeometry, uniforms: Record<string, THREE.IUniform>, vertexShader: string, fragmentShader: string): THREE.Mesh => {
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms, vertexShader, fragmentShader, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide })); m.frustumCulled = false; m.renderOrder = 9; return m;
};

/** lamps: all street lamps; drips: points along the lower edge of the awnings, x y z triples. */
export const rain = (lamps: THREE.Vector3[], drips: number[]): THREE.Object3D[] => {
  const near = Array.from({ length: 6 }, () => new THREE.Vector3(0, -99, 0)), dist = new Float64Array(6), idx = new Int16Array(6), vel = new THREE.Vector3(), last = new THREE.Vector3(), step = new THREE.Vector3(); let was = -1;
  const uniforms = { uT: time, uL: { value: near }, uV: { value: vel } };
  // [count, box across and along, height, streak width, brightness]: near drops are few, long and soft; far ones are a fine grain
  const layers = ([[phone ? 420 : 600, 10, 6, 0.006, 0.46], [phone ? 1200 : 1800, 22, 10, 0.011, 0.42], [phone ? 1700 : 2600, 54, 18, 0.022, 0.32]] as const).map(([n, box, high, wide, k], i) => add(quad(n, 71 + i), uniforms,
    `attribute vec4 aS; uniform float uT; uniform vec3 uV; varying vec2 vU; varying vec3 vC; ${LIT}
    void main(){ vec3 size=vec3(${box.toFixed(1)},${high.toFixed(1)},${box.toFixed(1)}), fall=vec3(.9,-(9.+3.*aS.w),.5);
      vec3 o=mod(aS.xyz*size+fall*uT-cameraPosition+size*.5,size)-size*.5+cameraPosition; o.y=mod(aS.y*size.y+fall.y*uT,size.y);
      vec3 rel=fall-uV*.8; vec3 d=rel*.026*(.6+.8*aS.w); vec3 to=cameraPosition-o; float far=length(to); vec3 side=normalize(cross(d,to)+vec3(1e-5));
      vec3 p=o+d*position.y+side*position.x*max(${wide.toFixed(3)},far*.0007);
      vU=vec2(position.x,position.y); vC=lit(o)*${k.toFixed(2)}*smoothstep(1.2,3.5,far)*(1.-smoothstep(${(box * 0.34).toFixed(1)},${(box * 0.5).toFixed(1)},length(to.xz)));
      gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
    `varying vec2 vU; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*(1.-vU.x*vU.x)*sin(vU.y*3.1416),1.); }`));
  // Splashes: mostly a tiny speck that lives a few hundredths of a second, sometimes a faint ripple, and that only where water stands (the road's own noise)
  const splash = add(quad(phone ? 420 : 700, 90), { ...uniforms, nz: { value: noise } },
    `attribute vec4 aS; uniform float uT; uniform vec3 uV; uniform sampler2D nz; varying vec2 vU; varying vec3 vC; varying float vA; ${LIT}
    void main(){ float t=uT*(2.2+aS.z)+aS.w, k=fract(t), n=floor(t); vec2 h=fract(vec2(sin(n*91.7+aS.x*437.),sin(n*53.3+aS.y*311.))*4375.85);
      vec3 f=-vec3(viewMatrix[0][2],viewMatrix[1][2],viewMatrix[2][2]); vec2 mid=cameraPosition.xz+f.xz*8.;
      vec2 at=mid+mod((h+aS.xy)*18.-mid+9.,18.)-9.; float ripple=step(.6,fract(aS.z*7.)), life=clamp(k/mix(.14,.45,ripple),0.,1.); vA=ripple;
      float wet=smoothstep(.02,.14,(texture2D(nz,at*.021).r-.5)*.55+(texture2D(nz,at*.13).g-.5)*.34);
      vec3 p; vec3 to=cameraPosition-vec3(at.x,0.,at.y); float gain;
      if(ripple>.5){ float r=.02+.07*life; vU=vec2(position.x,position.y*2.-1.); p=vec3(at.x+vU.x*r,.012,at.y+vU.y*r); gain=.16*wet; }
      else { vec2 s=normalize(vec2(to.z,-to.x)+1e-5); float w=max(.008,length(to)*.0009); vU=vec2(position.x,position.y*2.-1.); p=vec3(at.x+s.x*position.x*w,.012+life*.035+position.y*w,at.y+s.y*position.x*w); gain=.55+.35*wet; }
      gain*=(1.-life*life)*(1.-smoothstep(6.,9.,length(at-mid)))*(1.-.7*smoothstep(8.,50.,length(uV.xz)));
      vC=lit(p+vec3(0.,.4,0.))*gain; gl_Position=gain>.002?projectionMatrix*viewMatrix*vec4(p,1.):vec4(2.,2.,2.,1.); }`,
    `varying vec2 vU; varying vec3 vC; varying float vA; void main(){ float r=length(vU), a=vA>.5 ? smoothstep(.4,.75,r)*smoothstep(1.,.75,r) : max(0.,1.-r*r); gl_FragColor=vec4(vC*a,1.); }`);
  splash.renderOrder = 4;
  splash.onBeforeRender = (_r, _s, cam) => { // once a frame: how fast the lens moves (it slants the streaks) and which lamps are near it
    if (time.value !== was) { const dt = time.value - was; step.copy(cam.position).sub(last); if (dt > 0 && step.lengthSq() < 25) vel.lerp(step.divideScalar(Math.max(dt, 1 / 120)), 0.2); else vel.set(0, 0, 0); last.copy(cam.position); was = time.value;
      dist.fill(1e12); idx.fill(-1); for (let i = 0; i < lamps.length; i++) { const e = (lamps[i].x - cam.position.x) ** 2 + (lamps[i].z - cam.position.z) ** 2; let j = 5; if (e >= dist[5]) continue; while (j && e < dist[j - 1]) { dist[j] = dist[j - 1]; idx[j] = idx[j - 1]; j--; } dist[j] = e; idx[j] = i; }
      for (let i = 0; i < 6; i++) if (idx[i] >= 0) near[i].copy(lamps[idx[i]]); } };
  const out: THREE.Object3D[] = [...layers, splash];
  if (drips.length) {
    const r = seeded(17), n = drips.length / 3, g = quad(n, 18); g.setAttribute('aP', new THREE.InstancedBufferAttribute(Float32Array.from(drips, v => v + (r() - 0.5) * 0.02), 3));
    out.push(add(g, uniforms, `attribute vec4 aS; attribute vec3 aP; uniform float uT; varying vec2 vU; varying vec3 vC; ${LIT}
      void main(){ vec3 to=cameraPosition-aP; float far=length(to); if(far>40.){ gl_Position=vec4(2.,2.,2.,1.); vC=vec3(0.); vU=vec2(0.); return; }
        float T=sqrt(2.*aP.y/9.8), c=mod(uT*(.9+.5*aS.x)+aS.y*3.,T+.35+aS.z), t=min(c,T); vec3 p=aP; p.y-=4.9*t*t; float len=.015+t*.13; vec2 s=normalize(vec2(to.z,-to.x));
        p+=vec3(s.x,0.,s.y)*position.x*.008; p.y+=position.y*len; vU=vec2(position.x,position.y); vC=(c<T?1.:0.)*(vec3(1.,.66,.36)*.55+lit(p)*.5)*(1.-smoothstep(25.,40.,far)); gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
      `varying vec2 vU; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*(1.-vU.x*vU.x),1.); }`));
  }
  return out;
};
