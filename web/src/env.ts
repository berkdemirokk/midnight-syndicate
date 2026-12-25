/** What a race's car paint mirrors at each hour, and the shadow a car throws in the sun. The garage has its own hall and is not touched. */
import * as THREE from 'three';
import { r } from './ctx';
import { hr } from './race/world/hour';

const bake = (s: THREE.Scene): THREE.Texture => { const g = new THREE.PMREMGenerator(r), t = g.fromScene(s, 0.02).texture; g.dispose(); return t; };
const night = (): THREE.Texture => { const s = new THREE.Scene(); s.background = new THREE.Color(0x070a16); const add = (w: number, h: number, p: [number, number, number], c: number, k: number): void => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(0, 0, 0); s.add(m); };
  for (let i = -4; i <= 4; i++) { add(1.5, 1.8, [10, 1.6, i * 3], 0xff9838, 3.2); add(1, 1.3, [10, 5, i * 3 + 1], 0xffa850, 1.1); add(0.5, 0.5, [-7, 5, i * 5], 0xffb060, 9); add(0.5, 0.5, [7, 7, i * 5 + 2], 0xffb060, 9); } add(30, 3, [-16, 1.2, 0], 0x25407a, 0.9); add(20, 9, [0, 14, 0], 0x1a2550, 0.8);
  const f = new THREE.Mesh(new THREE.CircleGeometry(30, 24), new THREE.MeshBasicMaterial({ color: 0x0b0906 })); f.rotation.x = -Math.PI / 2; f.position.y = -1; s.add(f); return bake(s); };
/** Sky gradient with the sun in it, house fronts as blocks of light and shade to the sides, the road below: the lines that run along a car's flank. */
const sunny = (): THREE.Texture => {
  const set = hr.time === 'sunset', s = new THREE.Scene(), sun = new THREE.Vector3(...hr.dir);
  s.add(new THREE.Mesh(new THREE.SphereGeometry(40, 32, 16), new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { S: { value: sun }, hz: { value: new THREE.Color().setRGB(...(set ? [1.1, 0.45, 0.2] : [0.7, 0.82, 1]) as [number, number, number]) }, up: { value: new THREE.Color().setRGB(...(set ? [0.06, 0.09, 0.26] : [0.12, 0.28, 0.7]) as [number, number, number]) }, gd: { value: new THREE.Color().setRGB(...hr.ground) }, sc: { value: new THREE.Color().setRGB(...hr.col) } },
    vertexShader: 'varying vec3 d; void main(){ d=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: 'uniform vec3 S,hz,up,gd,sc; varying vec3 d; void main(){ vec3 v=normalize(d); float m=max(dot(v,S),0.); vec3 c=v.y>0.?mix(hz,up,smoothstep(0.,.6,v.y))+sc*(pow(m,12.)*.35+pow(m,900.)*14.):gd*.45; gl_FragColor=vec4(c,1.); }' })));
  for (const side of [-1, 1]) for (let i = -6; i <= 6; i++) {
    if (side < 0 && i > -2) continue; // the water side is open
    const lit = Math.max(0, -side * sun.x), h = 3 + ((i * i * 7 + side + 9) % 4), col = new THREE.Color().setRGB(0.24, 0.19, 0.15); col.multiply(new THREE.Color().setRGB(...hr.sky).add(new THREE.Color().setRGB(...hr.col).multiplyScalar(lit)));
    const m = new THREE.Mesh(new THREE.PlaneGeometry(2.6, h), new THREE.MeshBasicMaterial({ color: col, side: THREE.DoubleSide })); m.position.set(side * 10, h / 2 - 1, i * 3); m.rotation.y = Math.PI / 2; s.add(m);
  }
  return bake(s);
};
export const raceEnv = (): THREE.Texture => (hr.sun ? sunny() : night());

/** A car's shadow by sun: the dark under the floor, and the footprint swept away from the sun. One draw, like the night's soft patch it replaces. */
export const sunShadow = (): { mesh: THREE.Mesh; off: THREE.Vector2; lit: { value: number } } => {
  const off = new THREE.Vector2(), lit = { value: 1 };
  const m = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, uniforms: { off: { value: off }, lit },
    vertexShader: 'uniform vec2 off; varying vec2 p; void main(){ p=position.xz*vec2(1.7,3.2); p+=mix(min(off,0.),max(off,0.),step(0.,position.xz)); gl_Position=projectionMatrix*modelViewMatrix*vec4(p.x,.03,p.y,1.); }',
    fragmentShader: `uniform vec2 off; uniform float lit; varying vec2 p; float box(vec2 q){ vec2 d=abs(q)-vec2(.66,1.95); return length(max(d,0.))+min(max(d.x,d.y),0.)-.34; }
      void main(){ float e=1e3; for(int i=0;i<7;i++) e=min(e,box(p-off*float(i)/6.)); gl_FragColor=vec4(.008,.01,.022,max(.86*(1.-smoothstep(-.5,.22,box(p))),.7*lit*(1.-smoothstep(-.1,.16,e)))); }` });
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, 0, -1, -1, 0, 1, 1, 0, 1, 1, 0, -1], 3)); g.setIndex([0, 1, 2, 0, 2, 3]);
  const mesh = new THREE.Mesh(g, m); mesh.renderOrder = 1; mesh.frustumCulled = false; return { mesh, off, lit };
};
