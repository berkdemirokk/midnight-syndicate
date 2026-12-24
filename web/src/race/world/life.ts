/** Things that move: people with walking legs, gulls, damp air under the lamps, steam. All instanced; only what stands near the camera is sent. */
import * as THREE from 'three';
import { tier } from '../../ctx';
import { seeded, type Layout, type Rnd } from './kit';
import { HAZE, noise, time } from './shader';

export type Pose = 'walk' | 'stand' | 'sit';
export interface Spot { s: number; d: number; rot: number; pose: Pose; seed: number; look?: number; y?: number; }
/** Damp-air effects: a cone under a lamp or a wisp of steam. */
export interface Wisp { p: THREE.Vector3; kind: 'cone' | 'steam'; }
const CAP = tier === 'phone' ? { fine: 10, plain: 46, fineTo: 17, air: 7, airTo: 60 } : { fine: 26, plain: 90, fineTo: 32, air: 14, airTo: 95 };

/** Limb 0 body, 1/2 legs, 3/4 arms, 5 bag, 6 hat; tone 0 coat, 1 trousers, 2 skin, 3 hair, 4 shoe, 5 scarf or hat, 6 leather. Faces -Z, 1.75 m tall. */
const figure = (fine: boolean): THREE.InstancedBufferGeometry => {
  const P: number[] = [], N: number[] = [], T: number[] = [], I: number[] = [];
  const turned = (rings: readonly (readonly [number, number, number, number])[], seg: number, x: number, limb: number, tone: number | ((j: number) => number)): void => { // rings: y, half width, half depth, z
    const base = P.length / 3; rings.forEach(([y, w, d, z], j) => { for (let i = 0; i < seg; i++) { const a = (i / seg) * Math.PI * 2, c = Math.cos(a), s = Math.sin(a), l = Math.hypot(c * d, s * w) || 1; P.push(x + c * w, y, z + s * d); const up = j === rings.length - 1 ? 0.7 : 0; N.push((c * d) / l, up, (s * w) / l); T.push(limb, typeof tone === 'function' ? tone(j) : tone); if (j) { const k = base + j * seg + i, n = base + j * seg + ((i + 1) % seg); I.push(k - seg, n - seg, n, k - seg, n, k); } } });
    const top = base + (rings.length - 1) * seg; for (let i = 1; i < seg - 1; i++) I.push(top, top + i, top + i + 1);
  };
  const A = fine ? 10 : 6, B = fine ? 6 : 4;
  turned(fine ? [[0.8, 0.178, 0.135, 0.005], [0.93, 0.182, 0.13, 0.01], [1.09, 0.158, 0.108, 0], [1.24, 0.178, 0.122, -0.005], [1.36, 0.196, 0.118, 0.005], [1.425, 0.178, 0.09, 0.012], [1.47, 0.105, 0.07, 0.012], [1.5, 0.06, 0.055, 0.008]] : [[0.8, 0.178, 0.135, 0], [1.09, 0.158, 0.108, 0], [1.34, 0.196, 0.118, 0], [1.44, 0.16, 0.08, 0.01], [1.5, 0.06, 0.055, 0.008]], A, 0, 0, 0);
  if (fine) turned([[1.435, 0.095, 0.085, -0.008], [1.475, 0.092, 0.088, -0.012], [1.515, 0.07, 0.07, -0.005]], 8, 0, 0, 5); // scarf or collar
  turned(fine ? [[1.47, 0.05, 0.052, 0], [1.525, 0.056, 0.066, -0.016], [1.565, 0.068, 0.084, -0.018], [1.63, 0.075, 0.094, -0.01], [1.7, 0.066, 0.085, 0.002], [1.74, 0.035, 0.045, 0.01]] : [[1.47, 0.05, 0.052, 0], [1.56, 0.068, 0.082, -0.016], [1.66, 0.073, 0.092, -0.006], [1.74, 0.035, 0.045, 0.01]], fine ? 9 : 5, 0, 0, 2);
  turned([[1.545, 0.07, 0.045, 0.055], [1.63, 0.083, 0.078, 0.034], [1.7, 0.081, 0.088, 0.014], [1.745, 0.06, 0.066, 0.01], [1.765, 0.02, 0.02, 0.01]], fine ? 9 : 5, 0, 0, 3); // hair sits a little behind the face
  if (fine) turned([[1.675, 0.088, 0.1, 0.004], [1.72, 0.085, 0.096, 0.006], [1.775, 0.05, 0.055, 0.01], [1.79, 0.012, 0.012, 0.01]], 9, 0, 6, 5); // knitted hat, on some heads
  turned(fine ? [[0.7, 0.05, 0.1, 0.02], [0.74, 0.062, 0.14, 0.02], [0.93, 0.055, 0.13, 0.02], [0.96, 0.02, 0.1, 0.02]] : [[0.72, 0.06, 0.13, 0.02], [0.95, 0.045, 0.12, 0.02]], fine ? 7 : 4, 0.25, 5, 6); // shoulder bag
  for (const s of [-1, 1]) {
    turned(fine ? [[0.05, 0.047, 0.055, 0.012], [0.28, 0.056, 0.066, 0.014], [0.46, 0.056, 0.062, 0], [0.66, 0.072, 0.082, 0], [0.87, 0.088, 0.105, 0]] : [[0.05, 0.05, 0.058, 0], [0.46, 0.058, 0.065, 0], [0.87, 0.086, 0.1, 0]], B, s * 0.092, s < 0 ? 1 : 2, 1);
    turned([[0, 0.048, 0.125, -0.05], [0.045, 0.046, 0.115, -0.045], [0.085, 0.042, 0.06, 0]], B, s * 0.095, s < 0 ? 1 : 2, 4);
    turned(fine ? [[0.77, 0.018, 0.024, -0.012], [0.82, 0.03, 0.038, -0.008], [0.865, 0.026, 0.028, 0], [0.875, 0.037, 0.04, 0], [1.13, 0.045, 0.05, 0.004], [1.3, 0.052, 0.058, 0.004], [1.4, 0.05, 0.058, 0.006], [1.435, 0.025, 0.035, 0.006]] : [[0.78, 0.026, 0.034, -0.01], [0.87, 0.035, 0.038, 0], [1.13, 0.045, 0.05, 0], [1.42, 0.045, 0.05, 0.005]], B, s * 0.205, s < 0 ? 3 : 4, j => (j < (fine ? 3 : 1) ? 2 : 0));
  }
  const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); g.setAttribute('part', new THREE.Float32BufferAttribute(T, 2)); g.setIndex(I); return g;
};
const crowdMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({ uniforms: { nz: { value: noise }, uT: time }, side: THREE.DoubleSide,
  vertexShader: `attribute vec2 part; attribute vec4 iP,iA; attribute vec3 iL,iW; varying vec3 vC,wP,vL,vF; uniform float uT;
    const vec3 COAT[8]=vec3[8](vec3(.10,.11,.14),vec3(.20,.055,.04),vec3(.26,.19,.10),vec3(.06,.11,.15),vec3(.30,.28,.24),vec3(.09,.035,.06),vec3(.035,.075,.05),vec3(.12,.11,.10));
    void turn(inout vec3 p,inout vec3 n,float y,float a){ float c=cos(a),s=sin(a); vec2 r=vec2(p.y-y,p.z); p.y=y+r.x*c+r.y*s; p.z=r.y*c+r.x*s; n.yz=vec2(n.y*c+n.z*s,n.z*c+n.y*s); }
    void main(){ vF=position; vL=vec3(position.x+iA.w*9.,position.y,part.y+part.x*.1); vec3 p=position,n=normal; float limb=part.x,pose=iA.y,sd=iA.w,ph=uT*5.6*iA.x+sd*40.; bool walk=pose<.5,sit=pose>1.5; float side=(limb==1.||limb==3.)?1.:-1.,sw=walk?sin(ph)*side:0.;
      // Long coats and skirts widen the hem; the hem of a walker swings a little
      float cut=fract(sd*7.3),v=fract(sd*13.7); if(limb<.5&&part.y<.5&&p.y<.99){ p.xz*=1.+cut*.22; if(!sit&&p.y<.85) p.y-=cut*.34; if(walk) p.z+=sin(ph*2.)*.02*cut; }
      if((limb>4.5&&limb<5.5&&(fract(sd*17.3)>.45||sit))||(limb>5.5&&fract(sd*23.1)>.3)) p=vec3(0.,1.3,0.);
      if(limb==1.||limb==2.){ float hip=sit?1.42:sw*.46,kn=sit?-1.42:(walk?-max(0.,sin(ph*1.+(side>0.?0.:3.1416)-1.9))*.8-.06:(limb==2.?-.22:0.)); if(!walk&&!sit&&limb==2.) hip=.16; if(p.y<.46) turn(p,n,.46,kn); turn(p,n,.86,hip); }
      if(limb>2.5&&limb<4.5){ // walking swing; at rest: hands in pockets, phone, folded arms, or talking with the hands
        float sx=limb<3.5?-1.:1.,idle=sin(uT*.9+sd*30.)*.04,talk=.5+.5*sin(uT*(1.7+cut)+sx+sd*50.),el=.25,sh=0.,in_=.12; if(walk){ sh=-sw*.40; el=.28+max(0.,-sw)*.35; } else if(sit){ sh=.62; el=1.0+(v>.6?.8*step(0.,sx):0.); in_=.35; }
        else if(v<.3){ sh=-.12; el=.62; in_=.55; } else if(v<.5){ sh=sx>0.?.42:-.1; el=sx>0.?1.95:.55; in_=.45; } else if(v<.68){ sh=.34+sx*.04; el=1.62; in_=1.15; } else { sh=.18+idle; el=.45+talk*1.1*step(.0,sx+v*2.-1.3); in_=.3; }
        float y0=p.y; p.x-=sx*.205; p.xz*=1.12; if(y0<1.13){ turn(p,n,1.13,el); float c=cos(in_*sx),s=sin(in_*sx); p.xz=vec2(p.x*c+p.z*s,p.z*c-p.x*s); n.xz=vec2(n.x*c+n.z*s,n.z*c-n.x*s); } p.x+=sx*(.192+(1.42-p.y)*.075); turn(p,n,1.41,sh); }
      if(limb>-.5&&(limb<.5||limb>2.5)){ float tw=walk?sin(ph)*.09:0.; p.x+=p.z*tw; if(!sit) p.z-=max(0.,p.y-.9)*(walk?.05:.0); }
      if(walk) p.y+=abs(cos(ph))*.03-.015; if(sit) p.y-=.40; if(!walk&&!sit) p.x+=(.02+.02*cut)*sin(sd*77.)*p.y+sin(uT*.6+sd*20.)*.012*p.y;
      float h=iA.z; p*=h; float c=cos(iP.w),s=sin(iP.w); vec3 w=vec3(iP.x+p.x*c+p.z*s,iP.y+p.y,iP.z-p.x*s+p.z*c); vec3 N=vec3(n.x*c+n.z*s,n.y,-n.x*s+n.z*c); wP=w; float k=part.y; int q=int(fract(sd*3.7)*8.);
      vec3 col=k<.5?COAT[q]:(k<1.5?mix(vec3(.018,.02,.03),vec3(.06,.07,.10),fract(sd*5.1)):(k<2.5?mix(vec3(.42,.24,.15),vec3(.55,.34,.23),fract(sd*9.)):(k<3.5?mix(vec3(.022,.017,.014),vec3(.11,.065,.035),step(.55,fract(sd*11.))):(k<4.5?vec3(.014):(k<5.5?mix(vec3(.30,.05,.04),vec3(.42,.36,.26),fract(sd*29.)):vec3(.10,.055,.03))))));
      if(k<.5&&limb<.5) col*=1.-.45*smoothstep(.035,.0,abs(position.x))*step(position.z,0.);
      N=normalize(N); vC=col*(iL*(.55+.45*N.y)+vec3(1.,.6,.29)*length(iW)*max(0.,dot(N,normalize(iW+1e-4))*.75+.25)); gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
  fragmentShader: `varying vec3 vC,wP,vL,vF; ${HAZE} void main(){ vec3 c=vC; float t=floor(vL.z+.001); // folds, weave and seams of cloth
      if(t<1.5){ vec4 f=texture2D(nz,vec2(vL.x*.55,vL.y*.13)),g=texture2D(nz,vL.xy*vec2(.9,.5)+.3); c*=(.55+.9*f.g)*(.82+.36*g.r); c*=1.-.35*smoothstep(.012,.0,abs(vL.y-1.12))*step(t,.5)*.6; } else if(t<2.5&&vF.y>1.5&&vF.z<0.){ float x=abs(vF.x); c*=1.-.72*smoothstep(1.,.45,length(vec2((x-.031)/.019,(vF.y-1.638)/.011)))-.45*smoothstep(.008,.002,abs(vF.y-1.664-x*.05))*step(x,.052)*step(.012,x)-.4*smoothstep(.007,.002,abs(vF.y-1.572))*step(x,.024)-.18*smoothstep(.014,.0,x)*step(vF.y,1.63)*step(1.59,vF.y); c*=1.-.25*smoothstep(.04,.075,x); } else if(t>2.5&&t<3.5) c*=.6+.8*texture2D(nz,vec2(vL.x*2.2,vL.y*.3)).g;
      gl_FragColor=vec4(haze(c,wP),1.); }` });
const airMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({ uniforms: { nz: { value: noise }, uT: time }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
  vertexShader: `attribute vec4 iP,iA; varying vec2 vU; varying vec3 vK; void main(){ vec3 f=cameraPosition-iP.xyz; float d=length(f.xz); vec2 r=vec2(f.z,-f.x)/max(d,.01); vU=vec2(position.x*2.,position.y); vK=vec3(iP.w,iA.z,iA.w*smoothstep(3.,9.,d)*exp(-d*.012)); vec3 w=iP.xyz+vec3(r.x*position.x*iA.x,position.y*iA.y,r.y*position.x*iA.x); gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
  fragmentShader: `uniform sampler2D nz; uniform float uT; varying vec2 vU; varying vec3 vK;
    void main(){ float a; vec3 c; if(vK.x<.5){ float w=mix(1.,.10,vU.y),x=abs(vU.x)/w; a=pow(max(0.,1.-x*x),1.6)*pow(vU.y,1.7)/(w*3.2+.35)*(.55+.9*texture2D(nz,vec2(vU.x*.12+vK.y,vU.y*.18-uT*.012)).r); c=vec3(1.,.60,.27); }
      else { vec2 q=vec2(vU.x*.10+vK.y+sin(vU.y*5.-uT*1.4+vK.y*9.)*.02,vU.y*.22-uT*.10); float n=texture2D(nz,q).g*texture2D(nz,q*2.3+.4).r*2.; float w=.25+.75*vU.y; a=n*max(0.,1.-pow(abs(vU.x)/w,2.))*smoothstep(0.,.12,vU.y)*pow(1.-vU.y,1.3); c=vec3(1.,.78,.55); }
      gl_FragColor=vec4(c*a*vK.z,1.); }` });

interface Pool { m: THREE.Mesh; g: THREE.InstancedBufferGeometry; a: THREE.InstancedBufferAttribute[]; }
const pool = (g: THREE.InstancedBufferGeometry, m: THREE.Material, n: number, names: [string, number][]): Pool => { const a = names.map(([k, z]) => { const b = new THREE.InstancedBufferAttribute(new Float32Array(n * z), z); b.setUsage(THREE.DynamicDrawUsage); g.setAttribute(k, b); return b; }); g.instanceCount = 0; const o = new THREE.Mesh(g, m); o.frustumCulled = false; return { m: o, g, a }; };

export class Life {
  readonly objects: THREE.Object3D[]; private readonly fine: Pool; private readonly plain: Pool; private readonly air: Pool; private readonly gulls: THREE.Mesh;
  private readonly at: { x: number; z: number; h: number }[]; private readonly l = [0, 0, 0]; private readonly fwd = new THREE.Vector3();
  constructor(private readonly lay: Layout, private readonly spots: Spot[], private readonly wisps: Wisp[], private readonly near: (s: number) => boolean) {
    const mat = crowdMaterial(), names: [string, number][] = [['iP', 4], ['iA', 4], ['iL', 3], ['iW', 3]]; this.fine = pool(figure(true), mat, CAP.fine, names); this.plain = pool(figure(false), mat, CAP.plain, names); this.at = spots.map(p => lay.t.at(p.s, p.d));
    const quad = new THREE.InstancedBufferGeometry(); quad.setAttribute('position', new THREE.Float32BufferAttribute([-0.5, 0, 0, 0.5, 0, 0, 0.5, 1, 0, -0.5, 1, 0], 3)); quad.setIndex([0, 1, 2, 0, 2, 3]); this.air = pool(quad, airMaterial(), CAP.air, [['iP', 4], ['iA', 4]]); this.air.m.renderOrder = 4;
    this.gulls = gulls(lay); this.objects = [this.fine.m, this.plain.m, this.air.m, this.gulls];
  }
  update(cam: THREE.PerspectiveCamera): void {
    const c = cam.position, f = cam.getWorldDirection(this.fwd), t = time.value, L = this.lay, n = [0, 0], pools = [this.fine, this.plain];
    for (let i = 0; i < this.spots.length; i++) {
      const o = this.spots[i], b = this.at[i], dx0 = b.x - c.x, dz0 = b.z - c.z; if (dx0 * f.x + dz0 * f.z < -9 || dx0 * dx0 + dz0 * dz0 > 14400 || !this.near(o.s)) continue;
      let x = b.x, z = b.z, yaw = b.h + o.rot, s = o.s; const v = 0.95 + o.seed * 0.5;
      if (o.pose === 'walk') { // there and back along the pavement, turning at each end
        const span = 11, q = ((t * v + o.seed * 90) % (span * 2)) / span, back = q > 1, e = (back ? 2 - q : q) * span - span / 2; s += e; const p = L.t.at(s, o.d); x = p.x; z = p.z; const turn = Math.min(1, Math.min(q % 1, 1 - (q % 1)) * 24); yaw = p.h + (back ? Math.PI : 0) + (1 - turn) * 1.5 * (q % 1 > 0.5 ? 1 : -1); }
      const dx = x - c.x, dz = z - c.z, d = Math.hypot(dx, dz), k = d < CAP.fineTo && n[0] < CAP.fine ? 0 : 1; if (k && n[1] >= CAP.plain) continue; const [iP, iA, iL, iW] = pools[k].a, j = n[k]++, y = 0.17 + (o.y ?? 0), l = this.l;
      iP.setXYZW(j, x, y, z, yaw); iA.setXYZW(j, v, o.pose === 'walk' ? 0 : o.pose === 'stand' ? 1 : 2, 0.93 + (((o.look ?? o.seed) * 17) % 1) * 0.13, o.look ?? o.seed);
      L.light(x, 1.2, z, 0, 1, 0, s, o.d, l); iL.setXYZ(j, l[0] * 1.3 + 0.03, l[1] * 1.35 + 0.03, l[2] * 1.5 + 0.04); const w = (nx: number, nz: number): number => { L.light(x, 1.2, z, nx, 0, nz, s, o.d, l); return l[0]; }, wx = w(1, 0) - w(-1, 0), wz = w(0, 1) - w(0, -1); iW.setXYZ(j, wx, Math.hypot(wx, wz) * 0.6 + 0.02, wz);
    }
    pools.forEach((p, k) => { p.g.instanceCount = n[k]; p.m.visible = n[k] > 0; for (const a of p.a) a.needsUpdate = true; });
    const near = this.wisps.map(w => ({ w, d: w.p.distanceTo(c), a: (w.p.x - c.x) * f.x + (w.p.z - c.z) * f.z })).filter(q => q.a > -4 && q.d < CAP.airTo).sort((a, b) => a.d - b.d).slice(0, CAP.air), [aP, aA] = this.air.a;
    near.forEach(({ w }, i) => { const cone = w.kind === 'cone'; aP.setXYZW(i, w.p.x, w.p.y, w.p.z, cone ? 0 : 1); aA.setXYZW(i, cone ? 6.4 : 0.9, cone ? 5.1 : 1.9, (w.p.x * 0.37 + w.p.z * 0.71) % 1, cone ? 0.115 : 0.55); }); this.air.g.instanceCount = near.length; this.air.m.visible = near.length > 0; aP.needsUpdate = aA.needsUpdate = true;
    this.gulls.visible = c.x < 60;
  }
}

/** A dozen gulls circling over the quay and the ferries, lit from below by the city. */
const gulls = (lay: Layout): THREE.Mesh => {
  const g = new THREE.InstancedBufferGeometry(), r: Rnd = seeded(808), W = [0, 0.02, -0.13, 0.36, 0.06, -0.16, 0.36, 0.06, 0.06, 0, 0.02, 0.12, 0.74, 0, -0.02, 0.4, 0.06, 0.08], P: number[] = [], I = [0, 1, 2, 0, 2, 3, 1, 4, 5, 1, 5, 2], X: number[] = [];
  for (const s of [1, -1]) { const b = P.length / 3; for (let i = 0; i < W.length; i += 3) P.push(W[i] * s, W[i + 1], W[i + 2]); X.push(...I.map(i => i + b)); } const b = P.length / 3; P.push(0, 0, -0.34, 0.055, 0, -0.05, 0, 0.06, -0.05, -0.055, 0, -0.05, 0, -0.06, -0.05, 0.05, 0.01, 0.3, -0.05, 0.01, 0.3); for (const [i, j] of [[1, 2], [2, 3], [3, 4], [4, 1]]) X.push(b, b + i, b + j); X.push(b + 1, b + 2, b + 5, b + 2, b + 3, b + 6, b + 2, b + 5, b + 6, b + 1, b + 4, b + 5, b + 3, b + 4, b + 6);
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setIndex(X); const n = 14, a = new Float32Array(n * 4), c = new Float32Array(n * 4); for (let i = 0; i < n; i++) { const p = lay.t.at(60 + i * 48, -30 - r() * 45); a.set([p.x, 9 + r() * 13, p.z, 9 + r() * 16], i * 4); c.set([r() * 6.28, (0.35 + r() * 0.25) * (r() < 0.5 ? 1 : -1), r() * 9, 0.9 + r() * 0.3], i * 4); }
  g.setAttribute('iP', new THREE.InstancedBufferAttribute(a, 4)); g.setAttribute('iA', new THREE.InstancedBufferAttribute(c, 4)); g.instanceCount = n;
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: { nz: { value: noise }, uT: time }, side: THREE.DoubleSide, vertexShader: `attribute vec4 iP,iA; uniform float uT; varying vec3 wP; varying float vS; void main(){ vec3 p=position*iA.w; float glide=smoothstep(-.2,.5,sin(uT*.5+iA.z)),f=sin(uT*9.+iA.z)*glide; p.y+=abs(p.x)*(f*.75+.12)-abs(f)*.06; p.x*=1.-abs(f)*.12; float a=iA.x+uT*iA.y,s=sign(iA.y),h=-a+(s>0.?0.:3.1416); vec3 o=vec3(cos(a)*iP.w,iP.y+sin(uT*.6+iA.z)*1.2,sin(a)*iP.w*.7); p.y+=p.x*.35*s; float c=cos(h),q=sin(h); p=vec3(p.x*c-p.z*q*-1.,p.y,-p.x*q+p.z*c); vec4 w=vec4(iP.x+o.x+p.x,o.y+p.y,iP.z+o.z+p.z,1.); wP=w.xyz; vS=.7+.3*sin(iA.z); gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `varying vec3 wP; varying float vS; ${HAZE} void main(){ gl_FragColor=vec4(haze(vec3(.21,.18,.165)*vS,wP),1.); }` })); m.frustumCulled = false; return m;
};
