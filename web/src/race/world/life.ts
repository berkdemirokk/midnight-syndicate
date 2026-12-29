/** Things that move: the crowd (see people.ts), gulls, damp air under the lamps, steam. All instanced; only what stands near the camera is sent. */
import * as THREE from 'three';
import { outer, wallAt } from '../bypass';
import { q, tier } from '../../ctx';
import { H, seeded, type Layout, type Rnd } from './kit';
import { People, crowd, type Clip, type Crowd, CLIPS } from './people';
import { HAZE, NIGHT_HAZE, inMirror, noise, time } from './shader';
import { hr, sunAt, vec } from './hour';

export type Pose = 'walk' | 'stand' | 'sit';
export interface Spot { s: number; d: number; rot: number; pose: Pose; seed: number; look?: number; y?: number; }
/** Damp-air effects: a cone under a lamp or a wisp of steam. */
export interface Wisp { p: THREE.Vector3; kind: 'cone' | 'steam'; }
// phone: 8 × 3.5k + 28 × 0.5k + 6 mirrored triangles stays under 45k
const CAP = tier === 'phone' ? { fine: 8, plain: 28, mirror: 6, fineTo: 16, air: 7, airTo: 60 } : { fine: 20, plain: 60, mirror: 12, fineTo: 26, air: 14, airTo: 95 };
/** One person. v > 0 walks the pavement for good, dir along or against the lap; otherwise stays and plays its clip. */
interface Actor { s: number; d: number; rot: number; clip: Clip; fig: number; size: number; seed: number; v: number; dir: number; y: number; tint: readonly number[]; /** watches the race: turns to the cars and cheers, or films them */ fan?: boolean; }
const TINT = [[1, 1, 1], [0.5, 0.5, 0.58], [1.3, 1.12, 0.85], [0.75, 0.42, 0.38], [0.48, 0.66, 0.52], [0.34, 0.34, 0.38], [1.15, 1.15, 1.2], [0.8, 0.7, 0.55]] as const;
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches || q.has('reduced');
const fract = (x: number): number => x - Math.floor(x);
/** Walking lanes, metres out from the kerb: between the lamps and trees and the café chairs. One direction each. */
const LANE = [2.4, 3.05], SPEED = [[1.18, 0.98], [1.3, 1.08]];

/** Turns the street's pavement spots into people who do not walk through each other, the cafés or the cart. */
const cast = (lay: Layout, spots: Spot[], wisps: Wisp[]): { actors: Actor[]; carts: Spot[] } => {
  const out: Actor[] = [], L = lay.t.length, xz = (s: number, d: number) => lay.t.at(s, d), gap = (a: { x: number; z: number }, b: { x: number; z: number }): number => Math.hypot(a.x - b.x, a.z - b.z);
  const add = (s: number, d: number, rot: number, clip: Clip, seed: number, more: Partial<Actor> = {}): Actor => {
    const h = fract(seed * 91.7 + s * 0.013), a: Actor = { s, d, rot, clip, seed: h, fig: Math.floor(fract(h * 7.31) * 8), size: 0.955 + fract(h * 13.7) * 0.08, v: 0, dir: 1, y: 0, tint: TINT[Math.floor(fract(h * 29.3) * TINT.length)], ...more }; out.push(a); return a;
  };
  const steam = wisps.filter(w => w.kind === 'steam').map(w => w.p), stand = spots.filter(p => p.pose === 'stand'), carts = stand.filter(p => steam.some(w => gap(w, xz(p.s, p.d)) < 2.2));
  const sat = spots.filter(p => p.pose === 'sit'), seats = sat.map(p => xz(p.s, p.d));
  for (const p of sat) add(p.s, p.d, p.rot, fract(p.seed * 17) < 0.45 ? 'sit' : 'sittalk', p.seed, { y: p.y ?? 0 });
  for (const p of carts) add(p.s, p.d, p.rot, Math.abs(p.d) > H + 3 ? 'idle' : 'talk', p.seed);
  // Two places on the water with a player and two who stopped to listen
  const taken: { x: number; z: number }[] = [...seats, ...carts.map(p => xz(p.s, p.d))];
  for (const s of lay.sea ? [292, 655] : []) { const d = -(H + 4.6); taken.push(xz(s, d), xz(s - 1, d + 0.9), xz(s + 1.1, d + 0.8)); add(s, d, -Math.PI / 2, 'play', 0.21 + s * 0.001, { fig: 0 }); add(s - 1, d + 0.9, 0.7, 'idle', 0.4, { fig: 5 }); add(s + 1.1, d + 0.8, 2.3, 'phone', 0.8, { fig: 1 }); }
  // Those who stand: by the rail over the water, or out of the way against the shop fronts, two of them facing each other
  const pairs = new Map<number, Spot[]>(); let last: Spot | undefined;
  for (const p of stand) { if (carts.includes(p)) continue; if (last && p.look !== undefined && Math.abs(p.s - last.s) < 1.3) pairs.get(last.s)!.push(p); else pairs.set(p.s, [(last = p)]); }
  for (const [p, mate] of pairs.values()) {
    const sd = Math.sign(p.d), sea = sd < 0 && p.s < lay.sea, h = fract(p.seed * 57.3), lean = sea && h < 0.65, d = sd * (H + (lean ? lay.walk - 0.62 : sea ? 4.5 : 4.75)), at = xz(p.s, d);
    if (taken.some(q => gap(q, at) < 1.5)) continue; taken.push(at);
    const street = (sd * Math.PI) / 2, to = lean ? -street : street;
    if (mate && hr.rain) { add(p.s, d, to, 'umbrella', p.seed); add(p.s + 0.82, d, to, 'umbrella', p.seed + 0.37); }
    else if (mate) { taken.push(xz(p.s + 0.8, d)); if (lean) { add(p.s, d, to + 0.12, 'lean', p.seed); add(p.s + 0.72, d, to - 0.2, h < 0.3 ? 'lean' : 'talk', p.seed + 0.37); } else { add(p.s, d, sd * 0.3, 'talk', p.seed); add(p.s + 0.82, d, Math.PI - sd * 0.3, h < 0.5 ? 'idle' : 'talk', p.seed + 0.37); } }
    else add(p.s, d, to + (h - 0.5) * 0.5, lean ? 'lean' : hr.rain ? 'umbrella' : h < 0.8 ? 'phone' : 'idle', p.seed);
  }
  // The race draws a crowd: both kerbs at the start line, thinner on the way in, in twos and threes with gaps between
  for (const sd of lay.sea ? [1] : [1, -1]) for (let s = -34, i = 0; s < 46; i++) { const h = fract(Math.sin(i * 12.9 + sd * 4.1) * 43758.5); s += h < 0.3 ? 3.4 : 0.85 + h * 0.5; const q = (s + L) % L, d = sd * (H + 1.15 + fract(h * 9.7) * 0.5), at = xz(q, d); if (taken.some(p => gap(p, at) < 0.8)) continue; taken.push(at); add(q, d, (sd * Math.PI) / 2, h > 0.78 ? 'phone' : 'idle', h, { fan: true }); }
  // Walkers: each lane moves at one pace, so nobody runs into the back of anybody; two who share a seed walk together
  const groups = new Map<number, Spot[]>(); for (const p of spots) if (p.pose === 'walk') { const g = groups.get(p.seed); if (g) g.push(p); else groups.set(p.seed, [p]); }
  for (const sd of [1, -1]) for (const lane of [0, 1]) {
    let end = -9; const row = [...groups.values()].filter(g => Math.sign(g[0].d) === sd && Math.floor(g[0].seed * 97) % 2 === lane).sort((a, b) => a[0].s - b[0].s);
    for (const g of row) {
      const s = g[0].s; if (s - end < 2.6 || s > L - 2) continue; end = s; const dir = lane ? -1 : 1, v = SPEED[sd > 0 ? 0 : 1][lane], brolly = hr.rain || fract(g[0].seed * 41.7) < 0.22, clip: Clip = brolly && (g.length === 1 || hr.rain) ? 'umbrella' : 'walk';
      const a = add(s, sd * (H + LANE[lane] - (g.length > 1 ? 0.2 : 0)), 0, clip, g[0].seed, { v, dir });
      if (g.length > 1) add((s - dir * 0.3 + L) % L, sd * (H + LANE[lane] + 0.22), 0, clip, g[0].seed + 0.37, { v, dir, fig: (a.fig + 3) % 8 });
    }
  }
  return { actors: out, carts };
};

/** Soft shadow under the feet. */
const shadowMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, side: THREE.DoubleSide,
  ...(hr.sun ? sunShadow() : {   vertexShader: `attribute vec4 iP; varying vec2 vU; void main(){ vU=position.xz; gl_Position=projectionMatrix*viewMatrix*vec4(iP.xyz+position*.85+vec3(0.,.006,0.),1.); }`,
  fragmentShader: `varying vec2 vU; void main(){ float r=length(vU)*2.; gl_FragColor=vec4(0.,0.,0.,.72*pow(max(0.,1.-r),1.3)); }` }) });
/** In the sun a person throws a long shape away from it (iP.w: 1 in the sun, 0 in a house's shade); the dark under the feet stays in both. */
const sunShadow = (): { vertexShader: string; fragmentShader: string } => {
  const [x, y, z] = hr.dir, flat = Math.hypot(x, z), len = Math.min(8, (1.65 * flat) / y);
  return { vertexShader: `attribute vec4 iP; varying vec3 vU; void main(){ vec2 a=vec2(${(-x / flat).toFixed(4)},${(-z / flat).toFixed(4)}),b=vec2(-a.y,a.x); float l=mix(-.45,${(len + 0.3).toFixed(2)},position.x+.5); vec2 p=a*l+b*position.z*.8; vU=vec3(l,position.z*.8,iP.w); gl_Position=projectionMatrix*viewMatrix*vec4(iP.x+p.x,iP.y+.008,iP.z+p.y,1.); }`,
    fragmentShader: `varying vec3 vU; void main(){ float foot=max(0.,1.-length(vU.xy)*2.4); float t=clamp(vU.x/${len.toFixed(2)},0.,1.); float shade=(1.-smoothstep(.10,.30,length(vec2(vU.x-t*${len.toFixed(2)},vU.y))))*(1.-t*.55)*vU.z; gl_FragColor=vec4(.01,.012,.03,max(foot*.55,shade*.5)); }` };
};
const airMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({ uniforms: { nz: { value: noise }, uT: time }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
  vertexShader: `attribute vec4 iP,iA; varying vec2 vU; varying vec3 vK; void main(){ vec3 f=cameraPosition-iP.xyz; float d=length(f.xz); vec2 r=vec2(f.z,-f.x)/max(d,.01); vU=vec2(position.x*2.,position.y); vK=vec3(iP.w,iA.z,iA.w*smoothstep(3.,9.,d)*exp(-d*.012)); vec3 w=iP.xyz+vec3(r.x*position.x*iA.x,position.y*iA.y,r.y*position.x*iA.x); gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
  fragmentShader: `uniform sampler2D nz; uniform float uT; varying vec2 vU; varying vec3 vK;
    void main(){ float a; vec3 c; if(vK.x<.5){ float w=mix(1.,.10,vU.y),x=abs(vU.x)/w; a=pow(max(0.,1.-x*x),1.6)*pow(max(vU.y,0.),1.7)/(w*3.2+.35)*(.55+.9*texture2D(nz,vec2(vU.x*.12+vK.y,vU.y*.18-uT*.012)).r); c=vec3(1.,.60,.27); }
      else { vec2 q=vec2(vU.x*.10+vK.y+sin(vU.y*5.-uT*1.4+vK.y*9.)*.02,vU.y*.22-uT*.10); float n=texture2D(nz,q).g*texture2D(nz,q*2.3+.4).r*2.; float w=.25+.75*vU.y; a=n*max(0.,1.-pow(abs(vU.x)/w,2.))*smoothstep(0.,.12,vU.y)*pow(max(1.-vU.y,0.),1.3); c=vec3(1.,.78,.55); }
      gl_FragColor=vec4(c*a*vK.z,1.); }` });

interface Pool { m: THREE.Mesh; g: THREE.InstancedBufferGeometry; a: THREE.InstancedBufferAttribute[]; }
const pool = (g: THREE.InstancedBufferGeometry, m: THREE.Material, n: number, names: [string, number][]): Pool => { const a = names.map(([k, z]) => { const b = new THREE.InstancedBufferAttribute(new Float32Array(n * z), z); b.setUsage(THREE.DynamicDrawUsage); g.setAttribute(k, b); return b; }); g.instanceCount = 0; const o = new THREE.Mesh(g, m); o.frustumCulled = false; return { m: o, g, a }; };

export class Life {
  readonly objects: THREE.Object3D[]; private readonly fine: Crowd; private readonly plain: Crowd; private readonly mirrored: Crowd; private readonly shade: Pool; private readonly air: Pool; private readonly gulls: THREE.Mesh;
  private readonly people = new People(noise); private readonly actors: Actor[]; private readonly carts: Spot[]; private readonly l = [0, 0, 0]; private readonly fwd = new THREE.Vector3();
  constructor(private readonly lay: Layout, spots: Spot[], private readonly wisps: Wisp[], private readonly near: (s: number) => boolean) {
    ({ actors: this.actors, carts: this.carts } = cast(lay, spots, wisps));
    const [hi, lo] = this.people.material;
    // People shaders belong to people.ts: give them this hour's air, and the sun's colour where the lamp's was
    for (const m of [hi, lo]) m.fragmentShader = m.fragmentShader.replace(NIGHT_HAZE, HAZE); // rain has its own air too
    if (hr.sun) for (const m of [hi, lo]) { m.vertexShader = m.vertexShader.replace(/vec3\(1\.,\.6,\.29\)|vec3\(1\.,\.66,\.36\)/g, vec(hr.col.map(v => v / hr.col[0]) as [number, number, number])); }
    this.fine = crowd(hi, CAP.fine); this.plain = crowd(lo, CAP.plain); this.mirrored = crowd(lo, CAP.fine, this.fine);
    // the nearest few are drawn again, coarser, in the wet road's mirror image and nowhere else
    this.mirrored.m.userData.mirror = true; this.mirrored.m.onBeforeRender = () => { this.mirrored.g.instanceCount = inMirror.value ? Math.min(CAP.mirror, this.fine.g.instanceCount) : 0; };
    const floor = new THREE.InstancedBufferGeometry(); floor.setAttribute('position', new THREE.Float32BufferAttribute([-0.5, 0, -0.5, -0.5, 0, 0.5, 0.5, 0, 0.5, 0.5, 0, -0.5], 3)); floor.setIndex([0, 1, 2, 0, 2, 3]); this.shade = pool(floor, shadowMaterial(), CAP.fine + CAP.plain, [['iP', 4]]); this.shade.m.renderOrder = 1;
    void this.people.load(`${import.meta.env.BASE_URL}people/`).then(m => { this.fine.g.setDrawRange(0, m.lods[0].tris * 3); for (const c of [this.plain, this.mirrored]) c.g.setDrawRange(0, m.lods[1].tris * 3); });
    const quad = new THREE.InstancedBufferGeometry(); quad.setAttribute('position', new THREE.Float32BufferAttribute([-0.5, 0, 0, 0.5, 0, 0, 0.5, 1, 0, -0.5, 1, 0], 3)); quad.setIndex([0, 1, 2, 0, 2, 3]); this.air = pool(quad, airMaterial(), CAP.air, [['iP', 4], ['iA', 4]]); this.air.m.renderOrder = 4;
    this.gulls = gulls(lay); this.objects = [this.fine.m, this.plain.m, this.mirrored.m, this.shade.m, this.air.m, this.gulls];
  }
  /** Where an actor is now: walkers go round the lap, and behind the cart where one stands. */
  private where(a: Actor, t: number): { s: number; d: number; turn: number } {
    if (!a.v) return { s: a.s, d: a.d, turn: a.rot };
    const L = this.lay.t.length, s = (((a.s + a.dir * a.v * t) % L) + L) % L, sd = Math.sign(a.d);
    const out = (q: number): number => { let d = Math.abs(a.d); const w = this.lay.lane(q, sd); if (w) { const o = outer(w, q); d = o + ((d - H) * (wallAt(w, q) - o)) / this.lay.walk; } /* behind the side lane they keep to the houses */ for (const c of this.carts) if (Math.sign(c.d) === sd) { const k = Math.min(1, Math.max(0, (5 - Math.abs(q - c.s)) / 2.6)); if (k) d += (H + 4.45 + (d - H - 2.4) * 0.5 - d) * k * k * (3 - 2 * k); } return d; };
    const d = out(s), slope = (out(s + a.dir * 0.3) - d) / 0.3;
    return { s, d: sd * d, turn: (a.dir < 0 ? Math.PI : 0) - a.dir * sd * Math.atan(slope) };
  }
  update(cam: THREE.PerspectiveCamera): void {
    const c = cam.position, f = cam.getWorldDirection(this.fwd), t = time.value, L = this.lay, meta = this.people.meta, seen: { a: Actor; s: number; d: number; x: number; z: number; yaw: number; far: number }[] = [];
    if (meta) for (const a of this.actors) {
      const w = this.where(a, t), p = L.t.at(w.s, w.d), dx = p.x - c.x, dz = p.z - c.z, far = Math.hypot(dx, dz); if (far > 120 || L.tunnel(w.s) /* nobody walks through the tunnel */ || dx * f.x + dz * f.z < -3 || !this.near(w.s)) continue;
      seen.push({ a, s: w.s, d: w.d, x: p.x, z: p.z, yaw: p.h + w.turn, far });
    }
    seen.sort((a, b) => a.far - b.far); const n = [0, 0], pools = [this.fine, this.plain], shade = this.shade.a[0]; let floors = 0;
    for (const o of seen) {
      const k = o.far < CAP.fineTo && n[0] < CAP.fine ? 0 : 1; if (k && n[1] >= CAP.plain) break;
      const { a } = o, [iP, iA, iL, iW, iT] = pools[k].a, j = n[k]++, y = 0.17 + a.y, l = this.l, size = a.size;
      const phase = a.v ? (t * a.v) / (meta!.stride[a.fig] * size) + a.seed : t / meta!.clips[a.clip][2] + a.seed;
      iP.setXYZW(j, o.x, y, o.z, a.fan ? Math.atan2(c.x + f.x * 7 - o.x, c.z + f.z * 7 - o.z) : o.yaw); iA.setXYZW(j, a.fig, CLIPS.indexOf(a.clip) + (a.fan && !calm && a.clip === 'idle' ? 16 : 0), fract(phase), size); iT.setXYZ(j, a.tint[0], a.tint[1], a.tint[2]);
      const sun = hr.sun ? sunAt(o.x, 1.3, o.z) : 0;
      if (a.clip !== 'sit' && a.clip !== 'sittalk') shade.setXYZW(floors++, o.x, y, o.z, sun);
      if (hr.sun) { const e = hr.col[0] * sun * 0.5, [sx, sy, sz] = hr.dir; iL.setXYZ(j, hr.sky[0] * 1.15 + hr.ground[0] * 0.6, hr.sky[1] * 1.15 + hr.ground[1] * 0.6, hr.sky[2] * 1.15 + hr.ground[2] * 0.6); iW.setXYZ(j, sx * e + 1e-3, sy * e, sz * e); continue; }
      L.light(o.x, 1.2, o.z, 0, 1, 0, o.s, o.d, l); iL.setXYZ(j, l[0] * 1.3 + 0.03, l[1] * 1.35 + 0.03, l[2] * 1.5 + 0.04); const w = (nx: number, nz: number): number => { L.light(o.x, 1.2, o.z, nx, 0, nz, o.s, o.d, l); return l[0]; }, wx = w(1, 0) - w(-1, 0), wz = w(0, 1) - w(0, -1); iW.setXYZ(j, wx, Math.hypot(wx, wz) * 0.6 + 0.02, wz);
    }
    pools.forEach((p, k) => { p.g.instanceCount = n[k]; p.m.visible = n[k] > 0; for (const a of p.a) a.needsUpdate = true; });
    this.mirrored.m.visible = n[0] > 0; this.shade.g.instanceCount = floors; this.shade.m.visible = floors > 0; shade.needsUpdate = true;
    const near = this.wisps.filter(w => hr.lamp > 0.8 || w.kind === 'steam').map(w => ({ w, d: w.p.distanceTo(c), a: (w.p.x - c.x) * f.x + (w.p.z - c.z) * f.z })).filter(q => q.a > -4 && q.d < CAP.airTo).sort((a, b) => a.d - b.d).slice(0, CAP.air), [aP, aA] = this.air.a;
    near.forEach(({ w }, i) => { const cone = w.kind === 'cone'; aP.setXYZW(i, w.p.x, w.p.y, w.p.z, cone ? 0 : 1); aA.setXYZW(i, cone ? 6.4 : 0.9, cone ? 5.1 : 1.9, (w.p.x * 0.37 + w.p.z * 0.71) % 1, cone ? 0.115 : 0.55); }); this.air.g.instanceCount = near.length; this.air.m.visible = near.length > 0; aP.needsUpdate = aA.needsUpdate = true;
    this.gulls.visible = this.lay.sea > 0 && c.x < 60;
    if (meta) (window as unknown as { __people: number[] }).__people = n; // review tools wait for the bake and count who is drawn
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
