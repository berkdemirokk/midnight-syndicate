/** What a race's car paint mirrors at each hour, and the shadow a car throws in the sun. The garage has its own hall and is not touched. */
import * as THREE from 'three';
import { r } from './ctx';
import { hr } from './race/world/hour';
import { streetHour, streetSun } from './car/paint';

/** The caller owns the target: disposing only its texture would leave the framebuffer behind. The little scene is spent once it is baked. */
const bake = (s: THREE.Scene, blur = 0.02): THREE.WebGLRenderTarget => { const g = new THREE.PMREMGenerator(r), t = g.fromScene(s, blur); g.dispose(); s.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) { m.geometry.dispose(); (m.material as THREE.Material).dispose(); } }); return t; };
const night = (): THREE.WebGLRenderTarget => { const s = new THREE.Scene(); s.background = new THREE.Color(0x070a16); const add = (w: number, h: number, p: [number, number, number], c: number, k: number): void => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(0, 0, 0); s.add(m); };
  for (let i = -4; i <= 4; i++) { add(1.5, 1.8, [10, 1.6, i * 3], 0xff9838, 3.2); add(1, 1.3, [10, 5, i * 3 + 1], 0xffa850, 1.1); add(0.5, 0.5, [-7, 5, i * 5], 0xffb060, 9); add(0.5, 0.5, [7, 7, i * 5 + 2], 0xffb060, 9); } add(30, 3, [-16, 1.2, 0], 0x25407a, 0.9); add(20, 9, [0, 14, 0], 0x1a2550, 0.8);
  const f = new THREE.Mesh(new THREE.CircleGeometry(30, 24), new THREE.MeshBasicMaterial({ color: 0x0b0906 })); f.rotation.x = -Math.PI / 2; f.position.y = -1; s.add(f); return bake(s); };
/**
 * What a polished body shows: a bright sky with a small, very bright sun, a sharp horizon with the house row and the far hills cut out against it,
 * and dark ground below. The hard edges are the point: they run along the flanks and the glass as the lines a real car has.
 */
const sunny = (): THREE.WebGLRenderTarget => {
  const set = hr.time === 'sunset', s = new THREE.Scene();
  const rgb = (v: number[]): THREE.Color => new THREE.Color().setRGB(v[0], v[1], v[2]);
  s.add(new THREE.Mesh(new THREE.SphereGeometry(40, 96, 64), new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { S: { value: new THREE.Vector3(...hr.dir) }, sc: { value: rgb([...hr.col]) }, hz: { value: rgb(set ? [1.9, 1.0, 0.45] : [1.7, 1.9, 2.2]) }, up: { value: rgb(set ? [0.08, 0.16, 0.38] : [0.16, 0.36, 0.95]) } },
    vertexShader: 'varying vec3 d; void main(){ d=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `uniform vec3 S,sc,hz,up; varying vec3 d; float h(float n){ return fract(sin(n*127.1)*43758.5453); }
      void main(){ vec3 v=normalize(d); float m=max(dot(v,S),0.),az=atan(v.z,v.x);
        vec3 w=mix(vec3(.45,.55,.8),hz,smoothstep(-.3,.8,dot(normalize(v.xz+1e-5),normalize(S.xz)))); // the horizon is warm only on the sun's side
        vec3 c=mix(up,${set ? 'w' : 'hz'},exp(-max(v.y,0.)*11.)); // only a narrow band is bright: what faces the sky mirrors deep blue and keeps its colour
        c+=hz*.15*smoothstep(.55,.9,sin(az*5.+v.y*9.)*sin(az*3.-v.y*23.))*smoothstep(.08,.2,v.y)*smoothstep(.7,.3,v.y); // cloud bars
        c+=sc*(pow(m,40.)*.5+smoothstep(.9990,.9996,m)*30.);
        float street=smoothstep(-.15,.35,v.x); // houses on the land side, low hills over the water
        float i=floor(az*14.),roof=mix(.035+.03*h(floor(az*6.))+.012*h(i),.17+.20*h(i),street);
        if(v.y<roof){ float lit=max(0.,-S.x)*street; vec3 wall=mix(vec3(.11,.09,.13),vec3(.34,.25,.19)*(.45+.5*h(i+7.))+sc*lit*.16,street);
          wall*=1.-.6*step(.55,fract(v.y*16.))*step(.4,fract(az*56.))*street; c=wall; }
        if(v.y<0.){ c=mix(vec3(.085,.075,.07)+sc*.012,vec3(.022,.02,.022),smoothstep(0.,-.5,v.y)); c+=vec3(.25)*step(abs(v.x-.28),.012)*step(.4,fract(v.z*7.))*step(-.3,v.y); }
        gl_FragColor=vec4(c,1.); }` })));
  return bake(s, 0);
};
export const raceEnv = (): THREE.WebGLRenderTarget => { streetHour.value = hr.time === 'night' ? 0 : hr.time === 'sunset' ? 1 : 2; streetSun.value = [...hr.dir]; return hr.sun ? sunny() : night(); };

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
