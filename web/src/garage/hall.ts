/** The garage hall: baked concrete, floor mirror, view over the city, lift with parked cars, and the light the show car stands in. */
import * as THREE from 'three';
import { Car, loadCar } from '../car/car';
import { FLEET, READY, type CarId } from '../car/fleet';
import { bloom, r, scene, tier } from '../ctx';
import { loadRoom, type Room } from './room';

const load = (u: string, repeat = false): Promise<THREE.Texture> => new THREE.TextureLoader().loadAsync(`garage/${u}.webp`).then(t => { if (repeat) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = tier === 'phone' ? 4 : 8; } else t.generateMipmaps = false, t.minFilter = THREE.LinearFilter; return t; });
/** Where the panorama was painted from: the middle of the window. */
const LAMPS = 0.13, EYE = new THREE.Vector3(-4.35, 2.2, -9.6), TT = 3.05, LIFT = { x: 2.82, z: -14.6, r: 2.46, floors: [1.72, 4.12] };

/** Hall surface: a standard material whose diffuse light comes only from the bake; the environment adds the gloss. */
const baked = (p: THREE.MeshStandardMaterialParameters, u: Record<string, { value: unknown }>, kind: 'shell' | 'vertex' | 'decal'): THREE.MeshStandardMaterial => {
  const m = new THREE.MeshStandardMaterial(p); m.customProgramCacheKey = () => `garage-${kind}`;
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, u); const lm = kind === 'shell';
    s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>\nvarying vec3 wP,wN; ${lm ? 'attribute vec2 lm; varying vec2 vL;' : 'attribute vec4 lit,color; varying vec4 vLit,vCol;'} varying vec2 vU;`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>\nwP=(modelMatrix*vec4(position,1.)).xyz; wN=normal; vU=${kind === 'vertex' ? 'wP.xz+wP.y*vec2(.8,.6)' : 'uv'}; ${lm ? 'vL=lm;' : 'vLit=lit*lit*6.; vLit.a=lit.a; vCol=color*color; vCol.a=color.a;'}`);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 wP,wN; varying vec2 vU; uniform sampler2D tC,tN; vec3 bakedL; ${lm ? 'varying vec2 vL; uniform sampler2D tL,tD;' : 'varying vec4 vLit,vCol;'}${kind === 'decal' ? 'uniform sampler2D tB2;' : ''}`)
      .replace('#include <map_fragment>', lm ? `
        { vec4 c=texture2D(tC,vU*.25); vec3 big=texture2D(tC,vU*.071+.37).rgb; diffuseColor.rgb=c.rgb*c.rgb*(.40+big.r*.9); float low=exp(-max(wP.y,0.)*2.2); diffuseColor.rgb*=1.-.45*low*big.g; }
        vec3 e=texture2D(tL,vL).rgb; bakedL=e*e*6.;` : `diffuseColor.rgb=vCol.rgb; bakedL=vLit.rgb; { float g=texture2D(tC,vU*.8).r; diffuseColor.rgb*=mix(.72+.5*g,1.,vLit.a); }${kind === 'decal' ? ' { float g=texture2D(tC,wP.zy*.25).r; float a=texture2D(tB2,vU).a; diffuseColor.a=a; }' : ''}`)
      .replace('#include <roughnessmap_fragment>', lm ? 'float roughnessFactor=mix(.62,.95,texture2D(tN,vU*.25).b);' : 'float roughnessFactor=vCol.a;').replace('#include <metalnessmap_fragment>', lm ? 'float metalnessFactor=0.;' : 'float metalnessFactor=vLit.a;')
      .replace('#include <normal_fragment_maps>', lm ? `
        { vec3 N=normalize(wN); vec2 t=texture2D(tN,vU*.25).rg*2.-1.; vec3 px=dFdx(wP),py=dFdy(wP); vec2 ux=dFdx(vU),uy=dFdy(vU); float dt=ux.x*uy.y-uy.x*ux.y; vec3 T=normalize((px*uy.y-py*ux.y)*sign(dt)+1e-9),B=normalize((py*ux.x-px*uy.x)*sign(dt)+1e-9);
          vec3 n=normalize(N+T*t.x*.5+B*t.y*.5),d=normalize(texture2D(tD,vL).rgb*2.-1.); float rel=clamp(max(dot(n,d),0.)/max(dot(N,d),.34),0.,1.6); bakedL*=mix(1.,rel,.8); normal=normalize((viewMatrix*vec4(n,0.)).xyz); }` : '')
      .replace('#include <lights_fragment_begin>', `
        vec3 geometryPosition=-vViewPosition,geometryNormal=normal,geometryViewDir=normalize(vViewPosition),geometryClearcoatNormal=vec3(0.),clearcoatRadiance=vec3(0.); material.dfg=textureLod(dfgLUT,vec2(material.roughness,saturate(dot(geometryNormal,geometryViewDir))),0.).rg;
        vec3 irradiance=bakedL*PI,radiance=vec3(0.);
        #ifdef USE_ENVMAP
          radiance=getIBLRadiance(geometryViewDir,geometryNormal,material.roughness)*clamp(dot(bakedL,vec3(.33))*${lm ? '.5' : '4.'}+${lm ? '.0' : '.06'},0.,1.); // no gloss where no light reaches
        #endif`).replace('#include <lights_fragment_maps>', '')
      .replace('#include <opaque_fragment>', 'outgoingLight=mix(vec3(.010,.0105,.016),outgoingLight,exp(-max(length(cameraPosition-wP)-7.,0.)*.011));\n#include <opaque_fragment>');
  };
  return m;
};
const was = { threshold: bloom.threshold, radius: bloom.radius };
const NOISE = 'float h1(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);} float n1(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}';

/** A car boiled down to three draws: paint, everything dark, everything that glows. For mirror images and the lift. */
export class StaticCar extends THREE.Group {
  readonly paint: THREE.MeshStandardMaterial;
  constructor(src: Car, paint: THREE.ColorRepresentation) {
    super(); src.updateMatrixWorld(true); const bags = [0, 1, 2].map(() => ({ p: [] as number[], n: [] as number[], c: [] as number[], i: [] as number[] })), v = new THREE.Vector3(), nm = new THREE.Matrix3(), white = new THREE.Color(1, 1, 1);
    src.traverse(o => { const m = o as THREE.Mesh; if (!m.isMesh || m.name === 'line') return; const mat = m.material as THREE.MeshStandardMaterial, b = bags[m.name === 'paint' ? 0 : m.name === 'tail' || m.name === 'drl' ? 2 : 1], P = m.geometry.getAttribute('position'), N = m.geometry.getAttribute('normal'), at = b.p.length / 3; nm.getNormalMatrix(m.matrixWorld); const c = m.name === 'paint' ? white : m.name === 'drl' ? new THREE.Color(1.6, 1.8, 2.1) : m.name === 'tail' ? new THREE.Color(1.2, 0.02, 0.03) : mat.map ? new THREE.Color(0x0c0d0f) : mat.color;
      for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i).applyMatrix4(m.matrixWorld); b.p.push(v.x, v.y, v.z); v.fromBufferAttribute(N, i).applyMatrix3(nm).normalize(); b.n.push(v.x, v.y, v.z); b.c.push(c.r, c.g, c.b); } for (const i of m.geometry.index!.array) b.i.push(at + i); });
    this.paint = new THREE.MeshStandardMaterial({ color: paint, metalness: 0.45, roughness: 0.2, side: THREE.DoubleSide }); const mats = [this.paint, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.3, metalness: 0.35, side: THREE.DoubleSide }), new THREE.MeshBasicMaterial({ vertexColors: true })];
    bags.forEach((b, k) => { if (!b.i.length) return; const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(b.p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(new Int8Array(b.n.map(x => Math.round(x * 127))), 3, true)); g.setAttribute('color', new THREE.Float32BufferAttribute(b.c, 3)); g.setIndex(b.i); this.add(new THREE.Mesh(g, mats[k])); });
  }
}

export class Hall {
  readonly group = new THREE.Group(); readonly table = new THREE.Group(); env!: THREE.Texture;
  /** Turntable angle and the soft shadow of the car on it; read by the floor shader. */
  private readonly u = { spin: { value: 0 }, shade: { value: null as THREE.Texture | null }, on: { value: 0 }, tex: { value: null as THREE.Texture | null }, mat: { value: new THREE.Matrix4() } };
  /** Lamp faces: full strength while the car's reflections are captured, held back on screen so they keep their colour. */
  private readonly lamps = new THREE.MeshBasicMaterial({ vertexColors: true }); private floor!: THREE.Mesh; private glass!: THREE.Mesh; private readonly target: THREE.WebGLRenderTarget; private readonly mcam = new THREE.PerspectiveCamera(); private readonly clip = new THREE.Plane(new THREE.Vector3(0, 1, 0), -0.004); private busy = false;
  /** Shown only in the mirror, and only outside it. */
  proxy?: THREE.Object3D; real?: THREE.Object3D;
  constructor() {
    const s = tier === 'phone' ? 640 : 1024; this.target = new THREE.WebGLRenderTarget(s, s >> 1, { type: THREE.HalfFloatType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter }); this.group.add(this.table);
  }
  async load(): Promise<void> {
    const [room, tL, tD, tC, tN, city] = await Promise.all([loadRoom('garage/room.bin'), load('light'), load('light_dir'), load('concrete_c', true), load('concrete_n', true), load('city')]); this.build(room, { tL, tD, tC, tN, city });
  }
  private build({ parts, floor }: Room, t: Record<'tL' | 'tD' | 'tC' | 'tN' | 'city', THREE.Texture>): void {
    const u = { tC: { value: t.tC }, tN: { value: t.tN }, tL: { value: t.tL }, tD: { value: t.tD }, tB2: { value: wornB2() } }, g = this.group, add = (geo: THREE.BufferGeometry, m: THREE.Material): THREE.Mesh => { const o = new THREE.Mesh(geo, m); g.add(o); return o; };
    add(parts.shell, baked({}, u, 'shell')); add(parts.props, baked({}, u, 'vertex')); add(parts.leaves, baked({ side: THREE.DoubleSide }, u, 'vertex')); add(parts.decal, baked({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }, u, 'decal')).renderOrder = 1;
    add(parts.glow, this.lamps); this.floor = add(parts.floor, this.stone(t, floor));
    const sky = add(new THREE.SphereGeometry(60, 48, 32), new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, uniforms: { t: { value: t.city }, eye: { value: EYE } }, vertexShader: 'varying vec3 d; void main(){ d=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `varying vec3 d; uniform sampler2D t; void main(){ vec3 v=normalize(d); float el=degrees(asin(v.y)),az=degrees(atan(v.x,-v.z)); vec3 s=mix(vec3(.056,.07,.128),vec3(.010,.021,.060),smoothstep(0.,27.,el)); vec2 q=vec2((az/.84+62.)/108.,(el/.84+7.)/33.); vec3 c=texture2D(t,clamp(q,.002,.998)).rgb; c=c*c*2.9;
        gl_FragColor=vec4(mix(s,c,smoothstep(1.,.86,q.y)*step(0.,q.x)*step(q.x,1.)),1.); }` })); sky.position.copy(EYE); sky.frustumCulled = false; sky.renderOrder = 2; // after the walls: only the openings are shaded
    this.glass = add(new THREE.CylinderGeometry(LIFT.r + 0.03, LIFT.r + 0.03, 9, 48, 1, true).translate(LIFT.x, 4.4, LIFT.z), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: {}, vertexShader: 'varying vec3 n,w; void main(){ n=normal; w=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: `varying vec3 n,w; ${NOISE} void main(){ vec3 V=normalize(cameraPosition-w); float f=1.-abs(dot(normalize(n),V)),a=atan(n.x,n.z); float st=smoothstep(.55,.95,n1(vec2(a*9.+V.x*3.,w.y*.12)))*.5+smoothstep(.7,.95,n1(vec2(a*31.+V.x*5.,3.)))*.5; gl_FragColor=vec4(vec3(.055,.07,.11)*pow(f,3.)+vec3(.05,.035,.022)*st*(.25+f)+vec3(.004,.005,.008),1.); }` })); this.glass.renderOrder = 4;
  }
  /** Polished, worn stone slabs. Light by world position, slabs turn with the table, mirror image blurred by wear. */
  private stone(t: Record<'tL' | 'tD' | 'tC' | 'tN', THREE.Texture>, f: number[]): THREE.Material {
    const q = this.u; return new THREE.ShaderMaterial({ uniforms: { tL: { value: t.tL }, tC: { value: t.tC }, tN: { value: t.tN }, tM: q.tex, rMat: q.mat, uOn: q.on, uSpin: q.spin, tShade: q.shade, ax: { value: new THREE.Vector3(f[0], f[1], f[2]) }, ay: { value: new THREE.Vector3(f[3], f[4], f[5]) } },
      vertexShader: 'varying vec3 wP; varying vec4 rUv; uniform mat4 rMat; void main(){ vec4 w=modelMatrix*vec4(position,1.); wP=w.xyz; rUv=rMat*w; gl_Position=projectionMatrix*viewMatrix*w; }',
      fragmentShader: `varying vec3 wP; varying vec4 rUv; uniform sampler2D tL,tC,tN,tM,tShade; uniform vec3 ax,ay; uniform float uOn,uSpin; ${NOISE}
        void main(){ float R=length(wP.xz); bool top=R<${(TT + 0.02).toFixed(2)}; float c=cos(uSpin),s=sin(uSpin); vec2 loc=vec2(c*wP.x-s*wP.z,s*wP.x+c*wP.z),p=top?loc:wP.xz;
          vec2 g=(top?p+.62:p)/vec2(1.24,.93); g.x+=.5*mod(floor(g.y),2.); vec2 id=floor(g),e=(.5-abs(fract(g)-.5))*vec2(1.24,.93); float fw=length(fwidth(p)),seam=1.-smoothstep(.004,.009+fw,min(e.x,e.y)),chip=1.-smoothstep(.0,.05,min(e.x,e.y)); float k=h1(id+3.);
          vec3 t1=texture2D(tC,p*.31+k*vec2(3.1,1.7)).rgb,t2=texture2D(tC,p*.09).rgb; float wear=texture2D(tN,p*.16+.3).b,fine=texture2D(tN,p*.55).b;
          vec3 alb=vec3(.15,.137,.127)*t1*t1*(.5+k*.75)*(.5+t2.r)*1.55; alb*=1.-.75*seam;
          float rough=clamp(smoothstep(.34,.70,wear*.7+fine*.38-.04)*.75+(k-.5)*.18+chip*.10,0.05,1.);
          vec2 uv=vec2(dot(ax,vec3(wP.x,-wP.z,1.)),dot(ay,vec3(wP.x,-wP.z,1.))); vec3 L=texture2D(tL,uv).rgb; L=L*L*6.;
          float sh=1.; if(top){ vec2 q=loc/vec2(3.2,6.)+.5; if(all(greaterThan(q,vec2(0.)))&&all(lessThan(q,vec2(1.)))) sh=1.-texture2D(tShade,q).a; }
          if(!top){ float d=max(R-${(TT + 0.125).toFixed(3)},0.); L+=vec3(1.,.44,.13)*(3.4*exp(-d*d*180.)+1.5*exp(-d*9.)+.5*exp(-d*1.7)); } else L+=vec3(1.,.5,.2)*.05*smoothstep(${TT.toFixed(2)}-.5,${TT.toFixed(2)},R);
          vec3 V=normalize(cameraPosition-wP),col=alb*L*sh; float fr=.045+.955*pow(1.-clamp(V.y,0.,1.),5.);
          vec2 m=rUv.xy/rUv.w; m+=(vec2(h1(id),h1(id+7.))-.5)*vec2(.010,.012)+(vec2(n1(p*31.),n1(p*31.+9.))-.5)*.006*(1.+rough); float lod=.6+rough*3.6; vec3 rf=vec3(0.); float w=0.;
          for(int i=0;i<5;i++){ float o=float(i)-1.6; float a=exp(-o*o*.35); rf+=min(textureLod(tM,m+vec2(0.,o*(.006+rough*.028)),lod+abs(o)*.3).rgb,vec3(3.))*a; w+=a; }
          col+=rf/w*fr*(1.-.62*rough)*(1.-.6*seam)*mix(1.,sh,.55)*uOn;
          gl_FragColor=vec4(mix(vec3(.010,.0105,.016),col,exp(-max(length(cameraPosition-wP)-7.,0.)*.011)),1.); }` });
  }
  /** Reflections and soft light for the car, taken from the hall itself, plus studio strips no camera sees. */
  light(): void {
    const s = new THREE.Scene(), home = this.group.children.filter(o => o !== this.table), card = (w: number, h: number, p: [number, number, number], c: number, k: number, to: [number, number, number] = [0, 0.5, 0]): void => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(...to); s.add(m); };
    s.add(...home); card(0.5, 9, [-2.6, 4.4, 1], 0xfff0dc, 5); card(0.5, 9, [2.6, 4.4, 1], 0xffe6c8, 5); card(7, 1, [-4.5, 3.6, 7.5], 0xe4ecff, 5); card(0.35, 5, [-7.5, 2.4, 4.5], 0xe4ecff, 7); card(11, 0.42, [7.6, 2.5, -2.6], 0xffe2bd, 11, [0, 2.5, -2.6]); card(9, 1.1, [7.8, 0.7, -2.6], 0xff9c50, 0.7, [0, 0.7, -2.6]); card(0.5, 3.4, [8.2, 2.2, 1.5], 0xffb872, 7); card(5, 3, [-8.5, 3, -2], 0x6f94e8, 1.3); card(1, 4, [5.6, 2.4, -6.5], 0xffa050, 4);
    this.lamps.color.setScalar(1); const g = new THREE.PMREMGenerator(r); this.env = g.fromScene(s, 0.004, 0.1, 100, { position: new THREE.Vector3(0, 0.8, 0) }).texture; g.dispose(); this.group.add(...home); this.lamps.color.setRGB(LAMPS, LAMPS * 0.6, LAMPS * 0.42);
  }
  async lift(show: CarId): Promise<void> {
    const ready = READY().map(c => c.id), rest = ready.filter(c => c !== show), pick = [rest[0] ?? show, rest[1] ?? rest[0] ?? show]; const key = pick.join(); if (this.wanted === key) return; this.wanted = key; const cars = await Promise.all(pick.map(id => loadCar(id, 'far'))).catch(e => { this.wanted = ''; throw e; }); if (this.wanted !== key) return;
    if (this.lifted) { this.group.remove(this.lifted); this.lifted.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) { m.geometry.dispose(); (m.material as THREE.Material).dispose(); } }); }
    const g = new THREE.Group(); pick.forEach((id, i) => { const c = new StaticCar(new Car(cars[i], { id, join: false }), rest.includes(id) && pick[0] !== pick[1] ? FLEET[id].paint : ['#1d2026', '#8e0f1e'][i]); c.position.set(LIFT.x, LIFT.floors[i], LIFT.z); c.rotation.y = i ? 2.15 : -2.0; g.add(c); }); this.group.add(g); this.lifted = g;
  }
  private lifted?: THREE.Group; private wanted = '';
  /** Contact shadow drawn from the car's own measures: the body's soft pool and four tight tyre patches. */
  shadowFor(id: CarId): THREE.Texture {
    const d = FLEET[id].dim, c = document.createElement('canvas'); c.width = 128; c.height = 240; const x = c.getContext('2d')!, k = 40, mid = (d.axleF + d.axleR) / 2, X = (m: number): number => 64 + m * k, Z = (m: number): number => 120 + m * k;
    // Shapes are drawn off the canvas and only their blurred shadows land on it: Safari has no canvas filter
    x.shadowOffsetX = 1000; x.fillStyle = '#000'; const soft = (blur: number, a: number, l: number, t: number, w: number, h: number, q: number): void => { x.shadowBlur = blur; x.shadowColor = `rgba(0,0,0,${a})`; x.beginPath(); x.roundRect(l - 1000, t, w, h, q); x.fill(); };
    soft(18, 0.8, X(-0.98), Z(-mid - 0.02), 1.96 * k, d.length * k, 16); soft(10, 0.75, X(-0.86), Z(-mid + 0.12), 1.72 * k, (d.length - 0.24) * k, 10);
    for (const [s, z, t, w] of [[-1, d.axleF - mid, d.trackF, d.tyreWF], [1, d.axleF - mid, d.trackF, d.tyreWF], [-1, d.axleR - mid, d.trackR, d.tyreWR], [1, d.axleR - mid, d.trackR, d.tyreWR]]) soft(4, 1, X(s * t - w * 0.55), Z(z) - 7, w * 1.1 * k, 14, 2);
    const t = new THREE.CanvasTexture(c); t.flipY = false; return t;
  }
  show(shade: THREE.Texture): void { this.u.shade.value = shade; }
  turn(a: number): void { this.table.rotation.y = a; this.u.spin.value = a; }
  /** Draws the mirror image before the main pass, so a phone GPU never has to reload its tiles. */
  attach(): void { bloom.threshold = 0.7; bloom.radius = 0.4; scene.onBeforeRender = (_r, _s, c) => { if (this.busy) return; if (this.group.parent === scene) this.mirror(c as THREE.PerspectiveCamera); else { scene.onBeforeRender = () => undefined; bloom.threshold = was.threshold; bloom.radius = was.radius; } }; } // the race gets its own bloom back
  private mirror(cam: THREE.PerspectiveCamera): void {
    const c = this.mcam, d = new THREE.Vector3(0, 0, -1).applyQuaternion(cam.quaternion), up = new THREE.Vector3(0, 1, 0).applyQuaternion(cam.quaternion); c.position.set(cam.position.x, -cam.position.y, cam.position.z); c.up.set(up.x, -up.y, up.z); c.lookAt(c.position.x + d.x, c.position.y - d.y, c.position.z + d.z); c.projectionMatrix.copy(cam.projectionMatrix); c.projectionMatrixInverse.copy(cam.projectionMatrixInverse); c.updateMatrixWorld();
    this.u.mat.value.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1).multiply(c.projectionMatrix).multiply(c.matrixWorldInverse);
    const cl = r.clippingPlanes, tm = r.toneMapping, was = r.getRenderTarget(); this.busy = true; this.floor.visible = this.glass.visible = false; const parked = this.lifted; if (parked) parked.visible = false; /* the platform hides the lift's own reflection */ if (this.proxy && this.real) { this.proxy.visible = true; this.real.visible = false; } r.clippingPlanes = [this.clip]; r.toneMapping = THREE.NoToneMapping; this.u.tex.value = null; this.lamps.color.setScalar(LAMPS * 2.6); r.setRenderTarget(this.target); r.clear(); r.render(scene, c); this.lamps.color.setRGB(LAMPS, LAMPS * 0.6, LAMPS * 0.42);
    r.setRenderTarget(was); r.clippingPlanes = cl; r.toneMapping = tm; this.floor.visible = this.glass.visible = true; if (parked) parked.visible = true; if (this.proxy && this.real) { this.proxy.visible = false; this.real.visible = true; } this.u.tex.value = this.target.texture; this.u.on.value = 1; this.busy = false;
  }
}
/** Stencilled wall mark, flaked away by the same kind of noise that ages the concrete. */
const wornB2 = (): THREE.Texture => {
  const c = document.createElement('canvas'); c.width = 512; c.height = 358; const x = c.getContext('2d')!; x.fillStyle = '#fff'; x.font = '800 400px "Saira Condensed","Arial Narrow",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('B2', 256, 196, 470);
  let s = 5; const R = (): number => (s = (s * 16807) % 2147483647) / 2147483647; x.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 330; i++) { const a = R(), w = 1 + R() ** 7 * 40; x.globalAlpha = 0.25 + R() * 0.7; x.beginPath(); x.ellipse(R() * 512, 30 + a * 330, w, w * (0.3 + R()), R() * 3, 0, 7); x.fill(); } x.globalAlpha = 0.16; x.fillRect(0, 0, 512, 358);
  const t = new THREE.CanvasTexture(c); t.anisotropy = 8; return t;
};
