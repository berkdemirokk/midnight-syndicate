/** Rain: streaks in three depths, specks on the road, drips from the shop awnings, a few drops on the lens. Everything moves on the graphics card from the camera and the clock;
 *  a frame only copies the lamps nearest the lens into uniforms. */
import * as THREE from 'three';
import { q, tier } from '../../ctx';
import { seeded } from './kit';
import { noise, time } from './shader';

const phone = tier === 'phone', calm = matchMedia('(prefers-reduced-motion: reduce)').matches || q.has('reduced');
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
  // [count, box across and along, height, streak width, brightness, longest]: few close drops, many short faint ones further out
  const layers = ([[phone ? 130 : 200, 10, 6, 0.0035, 0.34, 0.3], [phone ? 1400 : 2100, 22, 10, 0.006, 0.3, 0.45], [phone ? 3200 : 4600, 54, 18, 0.014, 0.24, 0.8]] as const).map(([n, box, high, wide, k, long], i) => add(quad(n, 71 + i), uniforms,
    `attribute vec4 aS; uniform float uT; uniform vec3 uV,uL[6]; varying vec2 vU; varying vec3 vC;
    void main(){ vec3 size=vec3(${box.toFixed(1)},${high.toFixed(1)},${box.toFixed(1)}), fall=vec3(.9,-(9.+3.*aS.w),.5);
      vec3 o=mod(aS.xyz*size+fall*uT-cameraPosition+size*.5,size)-size*.5+cameraPosition; o.y=mod(aS.y*size.y+fall.y*uT,size.y);
      vec3 rel=fall-uV*.8; vec3 d=rel*.02*(.6+.8*aS.w); d*=min(1.,${long.toFixed(2)}*(.6+.8*aS.w)/length(d)); vec3 to=cameraPosition-o; float far=length(to); vec3 side=normalize(cross(d,to)+vec3(1e-5));
      vec3 p=o+d*position.y+side*position.x*max(${wide.toFixed(4)},far*.0006);
      // a drop shows by the light behind it: bright across a lamp's halo, almost nothing against the dark
      vec3 eye=-to/far, c=vec3(.045,.06,.095);
      for(int i=0;i<6;i++){ vec3 L=uL[i]-cameraPosition; float l=length(L), back=pow(max(dot(eye,L/l),0.),40.)*step(far,l+3.), near=dot(uL[i]-o,uL[i]-o); c+=vec3(1.,.68,.38)*(back*2.2*smoothstep(60.,8.,l)+6./(5.+near)); }
      vU=vec2(position.x,position.y); vC=c*${k.toFixed(2)}*smoothstep(1.5,4.,far)*(1.-smoothstep(${(box * 0.34).toFixed(1)},${(box * 0.5).toFixed(1)},length(to.xz)));
      gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
    `varying vec2 vU; varying vec3 vC; void main(){ float e=sin(vU.y*3.1416); gl_FragColor=vec4(vC*max(0.,1.-vU.x*vU.x)*e*e /* past the edge a thin streak would take light away: black specks */,1.); }`));
  // Splashes: a tiny speck that lives a few hundredths of a second, brighter where water stands (the road's own noise). Ripples are the road shader's
  const splash = add(quad(phone ? 420 : 700, 90), { ...uniforms, nz: { value: noise } },
    `attribute vec4 aS; uniform float uT; uniform vec3 uV; uniform sampler2D nz; varying vec2 vU; varying vec3 vC; ${LIT}
    void main(){ float t=uT*(2.2+aS.z)+aS.w, k=fract(t), n=floor(t); vec2 h=fract(vec2(sin(n*91.7+aS.x*437.),sin(n*53.3+aS.y*311.))*4375.85);
      vec3 f=-vec3(viewMatrix[0][2],viewMatrix[1][2],viewMatrix[2][2]); vec2 mid=cameraPosition.xz+f.xz*8.;
      vec2 at=mid+mod((h+aS.xy)*18.-mid+9.,18.)-9.; float life=clamp(k/.14,0.,1.);
      float wet=smoothstep(.02,.14,(texture2D(nz,at*.021).r-.5)*.55+(texture2D(nz,at*.13).g-.5)*.34);
      vec3 to=cameraPosition-vec3(at.x,0.,at.y); vec2 s=normalize(vec2(to.z,-to.x)+1e-5); float w=max(.008,length(to)*.0009); vU=vec2(position.x,position.y*2.-1.);
      vec3 p=vec3(at.x+s.x*position.x*w,.012+life*.035+position.y*w,at.y+s.y*position.x*w); float gain=.55+.35*wet;
      gain*=(1.-life*life)*(1.-smoothstep(6.,9.,length(at-mid)))*(1.-.7*smoothstep(8.,50.,length(uV.xz)));
      vC=lit(p+vec3(0.,.4,0.))*gain; gl_Position=gain>.002?projectionMatrix*viewMatrix*vec4(p,1.):vec4(2.,2.,2.,1.); }`,
    `varying vec2 vU; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*max(0.,1.-dot(vU,vU)),1.); }`);
  splash.renderOrder = 4;
  splash.onBeforeRender = (_r, _s, cam) => { // once a frame: how fast the lens moves (it slants the streaks) and which lamps are near it
    if (time.value !== was) { const dt = time.value - was; step.copy(cam.position).sub(last); if (dt > 0 && step.lengthSq() < 25) vel.lerp(step.divideScalar(Math.max(dt, 1 / 120)), 0.2); else vel.set(0, 0, 0); last.copy(cam.position); was = time.value;
      dist.fill(1e12); idx.fill(-1); for (let i = 0; i < lamps.length; i++) { const e = (lamps[i].x - cam.position.x) ** 2 + (lamps[i].z - cam.position.z) ** 2; let j = 5; if (e >= dist[5]) continue; while (j && e < dist[j - 1]) { dist[j] = dist[j - 1]; idx[j] = idx[j - 1]; j--; } dist[j] = e; idx[j] = i; }
      for (let i = 0; i < 6; i++) if (idx[i] >= 0) near[i].copy(lamps[idx[i]]); } };
  const out: THREE.Object3D[] = [...layers, splash];
  // Drops on the lens: a handful of short-lived beads placed in the picture itself, never over its middle, that slide down at rest and run outwards with speed
  if (!calm) {
    const lens = add(quad(phone ? 16 : 24, 33), { uT: time, uV: { value: vel } },
      `attribute vec4 aS; uniform float uT; uniform vec3 uV; varying vec2 vU; varying float vA,vS;
      void main(){ float t=uT*(.16+.22*aS.z)+aS.w, k=fract(t), n=floor(t); vec2 h=fract(vec2(sin(n*12.9898+aS.x*78.233),sin(n*39.346+aS.y*11.135))*43758.5453);
        float aspect=projectionMatrix[1][1]/projectionMatrix[0][0], fast=smoothstep(8.,60.,length(uV.xz));
        vec2 at=vec2(h.x*2.-1.,h.y*2.-1.); at.x=sign(at.x)*(.28+.72*abs(at.x)); if(at.y<-.2) at.x=sign(at.x)*max(abs(at.x),.62); // the car and the road ahead stay clear
        vec2 flow=mix(vec2(0.,-1.),normalize(vec2(at.x*aspect,at.y+.1)+1e-4),fast);
        float run=k*k*(.05+.34*fast)*(.5+aS.z), size=.007+.012*aS.y*aS.y, tail=1.6+run/size*.55*(.4+fast);
        vec2 p=at+flow*vec2(1./aspect,1.)*run, sideways=vec2(-flow.y,flow.x);
        vec2 o=sideways*position.x*size*(.62+.22*sin(aS.x*40.))+flow*(position.y*(1.+tail)-tail)*size;
        vU=vec2(position.x,(position.y*(1.+tail)-tail)); vS=aS.x*6.28; vA=smoothstep(0.,.04,k)*(1.-smoothstep(.55,1.,k));
        gl_Position=vec4(p+o*vec2(1./aspect,1.),0.,1.); }`,
      `varying vec2 vU; varying float vA,vS; void main(){
        float y=vU.y, x=vU.x+sin(y*1.7+vS)*.12;
        // head: a lopsided bead, dark in the middle with its rim and one point catching light; behind it the thin wet trail it left
        float r=length(vec2(x*(1.+.25*sin(vS)*y),y>0.?y*1.1:y*.8))+sin(atan(y,x)*3.+vS)*.07;
        float head=smoothstep(1.,.82,r)*(.16+.84*smoothstep(.35,.9,r)*smoothstep(-.6,.5,-y+x*.3)), glint=smoothstep(.34,.06,length(vec2(x+.3,y-.35)));
        float trail=y<0.?smoothstep(.34,0.,abs(x+sin(y*.9+vS)*.18))*smoothstep(-7.,-.5,y)*(.5+.5*sin(y*3.1+vS*2.)):0.;
        float a=(head*.17+glint*.36+trail*.1)*vA; if(a<.004) discard; gl_FragColor=vec4(vec3(.42,.47,.6)*a,1.); }`);
    lens.material = Object.assign(lens.material as THREE.ShaderMaterial, { depthTest: false }); lens.renderOrder = 20; out.push(lens);
  }
  if (drips.length) {
    const r = seeded(17), n = drips.length / 3, g = quad(n, 18); g.setAttribute('aP', new THREE.InstancedBufferAttribute(Float32Array.from(drips, v => v + (r() - 0.5) * 0.02), 3));
    out.push(add(g, uniforms, `attribute vec4 aS; attribute vec3 aP; uniform float uT; varying vec2 vU; varying vec3 vC; ${LIT}
      void main(){ vec3 to=cameraPosition-aP; float far=length(to); if(far>40.){ gl_Position=vec4(2.,2.,2.,1.); vC=vec3(0.); vU=vec2(0.); return; }
        float T=sqrt(2.*aP.y/9.8), c=mod(uT*(.9+.5*aS.x)+aS.y*3.,T+.35+aS.z), t=min(c,T); vec3 p=aP; p.y-=4.9*t*t; float len=.015+t*.13; vec2 s=normalize(vec2(to.z,-to.x));
        p+=vec3(s.x,0.,s.y)*position.x*.008; p.y+=position.y*len; vU=vec2(position.x,position.y); vC=(c<T?1.:0.)*(vec3(1.,.66,.36)*.55+lit(p)*.5)*(1.-smoothstep(25.,40.,far)); gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
      `varying vec2 vU; varying vec3 vC; void main(){ gl_FragColor=vec4(vC*max(0.,1.-vU.x*vU.x),1.); }`));
  }
  return out;
};
