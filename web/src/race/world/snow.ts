/** Snow: soft flakes in two depths that drift down and sway, lit by the lamps nearest the lens like the rain. Everything moves on the graphics card;
 *  a frame only copies those lamps into uniforms. Two draws in all; fewer flakes on a phone. */
import * as THREE from 'three';
import { tier } from '../../ctx';
import { seeded } from './kit';
import { time } from './shader';

const phone = tier === 'phone';
const quad = (n: number, seed: number): THREE.InstancedBufferGeometry => {
  const g = new THREE.InstancedBufferGeometry(), r = seeded(seed); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]);
  g.setAttribute('aS', new THREE.InstancedBufferAttribute(Float32Array.from({ length: n * 4 }, r), 4)); g.instanceCount = n; return g;
};
export const snow = (lamps: THREE.Vector3[]): THREE.Object3D[] => {
  const near = Array.from({ length: 6 }, () => new THREE.Vector3(0, -99, 0)), dist = new Float64Array(6), idx = new Int16Array(6), uniforms = { uT: time, uL: { value: near } };
  // [count, box across and along, height, flake size, brightness]: big close flakes, many small ones further out
  const layers = ([[phone ? 320 : 480, 12, 7, 0.05, 1.3], [phone ? 1100 : 1700, 40, 16, 0.07, 0.85]] as const).map(([n, box, high, size, k], i) => {
    const m = new THREE.Mesh(quad(n, 211 + i), new THREE.ShaderMaterial({ uniforms, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      vertexShader: `attribute vec4 aS; uniform float uT; uniform vec3 uL[6]; varying vec2 vU; varying vec3 vC;
      void main(){ vec3 box=vec3(${box.toFixed(1)},${high.toFixed(1)},${box.toFixed(1)}); float fall=.9+.7*aS.w, t=uT+aS.x*40.;
        vec3 o=mod(aS.xyz*box-cameraPosition+box*.5+vec3(sin(t*.7+aS.y*9.)*.6+uT*.35,0.,cos(t*.5+aS.z*7.)*.5),box)-box*.5+cameraPosition; o.y=mod(aS.y*box.y-fall*uT,box.y);
        vec3 to=cameraPosition-o; float far=length(to); vec3 c=vec3(.3,.33,.42);
        for(int i=0;i<6;i++){ vec3 d=uL[i]-o; c+=vec3(1.,.72,.45)*(10./(4.+dot(d,d))); }
        vec3 r=vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]), u=vec3(viewMatrix[0][1],viewMatrix[1][1],viewMatrix[2][1]);
        float s=${size.toFixed(3)}*(.6+.8*aS.w)+far*.0012; vec3 p=o+(r*position.x+u*position.y)*s;
        vU=position.xy; vC=c*${k.toFixed(2)}*smoothstep(.8,3.,far)*(1.-smoothstep(${(box * 0.32).toFixed(1)},${(box * 0.5).toFixed(1)},length(to.xz)));
        gl_Position=projectionMatrix*viewMatrix*vec4(p,1.); }`,
      fragmentShader: `varying vec2 vU; varying vec3 vC; void main(){ float r=dot(vU,vU); if(r>1.) discard; gl_FragColor=vec4(vC*(1.-r)*(1.-r),1.); }` }));
    m.frustumCulled = false; m.renderOrder = 9; return m;
  });
  layers[0].onBeforeRender = (_r, _s, cam) => { // once a frame: the six lamps nearest the lens
    dist.fill(1e12); idx.fill(-1); for (let i = 0; i < lamps.length; i++) { const e = (lamps[i].x - cam.position.x) ** 2 + (lamps[i].z - cam.position.z) ** 2; let j = 5; if (e >= dist[5]) continue; while (j && e < dist[j - 1]) { dist[j] = dist[j - 1]; idx[j] = idx[j - 1]; j--; } dist[j] = e; idx[j] = i; }
    for (let i = 0; i < 6; i++) if (idx[i] >= 0) near[i].copy(lamps[idx[i]]);
  };
  return layers;
};
