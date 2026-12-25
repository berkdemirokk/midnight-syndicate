/** Terraced houses: photographic fronts cut into floors, bays pushed out, shop floor set back; every house differs in height, colour and lit rooms. */
import * as THREE from 'three';
import { tier } from '../../ctx';
import { BLADE, BLADE_GLOW, CONCRETE, MENU, PANE, SHUTTER, SIDE, SIGN, STRIPE, TILES } from './atlas';
import { H, KERB, SEA_TO, WALK, hex, image, canvas, mul, seeded, type Bag, type Layout, type RGB } from './kit';
import { HAZE, lampGLSL, noise, shBox, shMap, sunGLSL, time } from './shader';
import { hr } from './hour';

const W = 7, GROUND = 4.7, V0 = GROUND / 14, DEPTH = 10.8;
/** Per front: where the lower upper-floor ends (atlas v) and the bays to push out [u0, u1, v0, v1 (lower), v0, v1 (upper)]. */
const KIND: { cut: number; bays: [number, number][]; bv: [number, number, number, number] }[] = [
  { cut: 0.652, bays: [[0.315, 0.695]], bv: [0.372, 0.648, 0.66, 0.925] }, { cut: 0.69, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.664, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.655, bays: [], bv: [0, 0, 0, 0] },
  { cut: 0.638, bays: [[0.055, 0.36], [0.64, 0.945]], bv: [0.35, 0.632, 0.645, 0.93] }, { cut: 0.632, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.66, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.632, bays: [], bv: [0, 0, 0, 0] }];
export interface House { s: number; side: 1 | -1; kind: number; floors: number; tall: number; seed: number; i: number; x: number; z: number; turn: number; }

/** Where the houses stand: each starts at the corner of the last and turns with the bend, so a terrace has no gaps to look through. */
export const plan = (lay: Layout): House[] => {
  const t = lay.t, r = seeded(7), out: House[] = [], free = (x: number, z: number): boolean => Math.abs(t.near(x, z, -1).d) > H + WALK - 0.4;
  for (const side of [1, -1] as const) for (let s = 0, k = side > 0 ? 0 : 3; s < t.length - 4; k++) {
    if (side < 0 && !lay.houses(s, -1)) { s += 4; continue; }
    const off = side * (H + WALK), a = t.at(s, off); let e = s + 3, c = t.at(e, off); while (Math.hypot(c.x - a.x, c.z - a.z) < W && e < s + 16) { e += 0.1; c = t.at(e, off); }
    const mid = (s + e) / 2, back = t.at(mid, off + side * 9), town = s > SEA_TO, extra = r(), tall = 0.9 + r() * 0.22, seed = r(), kind = (k * 3 + Math.floor(r() * 2)) % 8;
    if (free(back.x, back.z)) out.push({ s: mid, side, kind, floors: town ? (extra < 0.3 ? 2 : extra < 0.75 ? 3 : 4) : extra < 0.55 ? 2 : 3, tall, seed, i: out.length, x: (a.x + c.x) / 2, z: (a.z + c.z) / 2, turn: Math.atan2(-(c.x - a.x), -(c.z - a.z)) - (side * Math.PI) / 2 });
    s = e;
  }
  return out;
};

/** Front quads for the facade shader. f4: distance along the lap, height, house seed, floor. */
export class Fronts {
  private readonly p: number[] = []; private readonly t: number[] = []; private readonly f: number[] = []; private readonly a: number[] = []; private readonly i: number[] = [];
  house(h: House): void {
    const o = h, a = h.turn, cx = Math.cos(a), sx = Math.sin(a), K = KIND[h.kind], col = h.kind % 4, row = h.kind < 4 ? 0.5 : 0, y = KERB, fl = (GROUND * h.tall);
    const U = (u: number): number => (col + 0.004 + u * 0.992) / 4, V = (v: number): number => row + 0.002 + v * 0.496;
    // Local x to the right seen from the street, z out of the wall
    const q = (c: readonly [number, number, number, number, number][], floor: number): void => { const n = this.p.length / 3; for (const [x, yy, z, u, v] of c) { this.p.push(o.x + x * cx + z * sx, yy, o.z - x * sx + z * cx); this.t.push(U(u), V(v)); this.f.push(h.s - h.side * x, yy, h.seed, floor); this.a.push(cx, -sx); } this.i.push(n, n + 1, n + 2, n, n + 2, n + 3); };
    const wall = (u0: number, u1: number, v0: number, v1: number, y0: number, y1: number, z0: number, z1: number, floor: number, x0 = (u0 - 0.5) * W, x1 = (u1 - 0.5) * W): void => q([[x0, y0, z0, u0, v0], [x1, y0, z1, u1, v0], [x1, y1, z1, u1, v1], [x0, y1, z0, u0, v1]], floor);
    wall(0, 1, 0, V0, y, y + fl, -0.35, -0.35, 0); let at = y + fl;
    for (let f = 0; f < h.floors; f++) {
      const last = f === h.floors - 1, v0 = last ? K.cut : V0, v1 = last ? 1 : K.cut, ht = (v1 - v0) * 14 * h.tall; wall(0, 1, v0, v1, at, at + ht, 0, 0, f + 1);
      for (const [a0, a1] of K.bays) { const b0 = K.bv[last ? 2 : 0], b1 = K.bv[last ? 3 : 1], y0 = at + (b0 - v0) * 14 * h.tall, y1 = at + (b1 - v0) * 14 * h.tall, e = (a1 - a0) * 0.2, z = 0.75; wall(a0 + e, a1 - e, b0, b1, y0, y1, z, z, f + 1); wall(a0, a0 + e, b0, b1, y0, y1, 0, z, f + 1); wall(a1 - e, a1, b0, b1, y0, y1, z, 0, f + 1); }
      at += ht;
    }
  }
  static height(h: House): number { const K = KIND[h.kind]; return KERB + h.tall * 14 * (V0 + (h.floors - 1) * (K.cut - V0) + 1 - K.cut); }
  mesh(mat: THREE.Material): THREE.Mesh {
    const g = new THREE.BufferGeometry(), b = new THREE.Box3().setFromArray(this.p).getCenter(new THREE.Vector3()), p = this.p.map((v, i) => v - b.getComponent(i % 3)); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.t, 2)); g.setAttribute('f4', new THREE.Float32BufferAttribute(this.f, 4)); g.setAttribute('ax', new THREE.Float32BufferAttribute(this.a, 2)); g.setIndex(this.i); g.computeBoundingSphere(); const m = new THREE.Mesh(g, mat); m.position.copy(b); return m;
  }
}

/** By day and at sunset: the delit photograph under the sun and its shadow, and dark panes that carry the sky (at sunset some rooms and the shops are already lit). */
const sunFront = (): string => `uniform sampler2D day,night; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; ${HAZE} ${sunGLSL()}
  vec3 h3(vec3 p){ return fract(sin(vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))))*43758.5453); }
  void main(){ vec3 a=texture2D(day,vU).rgb,n=texture2D(night,vU).rgb;
    // Same opening in the wall as at night: panes lie behind it, and at its side the stone reveal shows
    vec3 E=cameraPosition-wP; float ed=length(E); E/=ed; vec2 pr=clamp(vec2(dot(E.xz,vA),E.y)/max(abs(dot(E.xz,vec2(-vA.y,vA.x))),.18),-2.2,2.2)*.0354; vec2 deep=vU-pr*mix(.26,.34,step(vF.w,.5)); float m0=smoothstep(.10,.30,n.r); vec3 n1=texture2D(night,deep).rgb; float m1=smoothstep(.10,.30,n1.r),rev=m0*(1.-m1)*(1.-smoothstep(45.,90.,ed)); n=mix(n,n1,m0*m1);
    float lu=fract(vU.x*4.)*3.,v=fract(vU.y*2.),y=vF.y,fl=floor(vF.w+.5),up=step(.5,fl); vec3 r=h3(vec3(floor(vF.z*977.),floor(lu),fl)),hs=h3(vec3(floor(vF.z*977.),3.,8.));
    vec3 tint=mix(vec3(1.),mix(mix(vec3(1.12,.98,.80),vec3(.82,.95,.98),hs.x),vec3(1.08,.80,.70),step(.7,hs.y)),.65)*(.78+.4*hs.z);
    vec4 z=texture2D(nz,vec2(vF.x*.045+vF.z,y*.013)),z2=texture2D(nz,vec2(vF.x*.021,y*.05+vF.z)); a*=mix(vec3(1.),tint,up)*(.70+.6*z.g*z2.r+.12); a*=1.-.35*smoothstep(1.4,.1,y); a=mix(a,vec3(.34,.30,.25)*tint,rev*.8);
    vec3 N=normalize(cross(dFdx(wP),dFdy(wP))); if(dot(N,E)<0.) N=-N;
    float lit=sunLit(wP+N*.7);
    // The awning over the shop floor throws its shadow down the window, deeper the higher the sun stands
    float under=(1.-up)*smoothstep(-.06,.06,y-3.75+min(2.4,1.5*SUND.y/max(dot(N,SUND),.12))+.09*step(.5,fract(vF.x*2.2))); lit*=1.-under;
    vec3 c=a*(ambient(N)*(.72+.28*smoothstep(0.,2.5,y))*1.15*(1.-.35*(1.-up)*smoothstep(2.2,3.9,y))+SUNC*max(dot(N,SUND),0.)*lit*(1.-rev*.75)*1.1);
    float glass=smoothstep(.10,.34,n.r)*(1.-rev);
    // A pane mirrors the sky over the roofs opposite, and their shaded fronts below that
    vec3 R=reflect(-E,N); float fr=.06+.94*pow(1.-max(dot(N,E),0.),4.);
    vec3 mir=mix(a*.3+GNDA*.25,skyBase(R),smoothstep(.02,.34,R.y+(z.g-.5)*.3));
    vec3 pane=a*ambient(N)*.35+mir*(fr*.7+.14)*(.65+.7*r.z)+SUNC*pow(max(dot(R,SUND),0.),30.)*lit*.35;
    pane+=n*${hr.lamp.toFixed(2)}*mix(1.3,.9*step(.55,r.x),up);
    c=mix(c,pane,glass); if(v>.965) c*=.6;
    gl_FragColor=vec4(haze(c,wP),1.); }`;

/** Both photo rows in one picture, so a stretch of street is one draw. */
const rows = async (names: string[], size: number): Promise<THREE.CanvasTexture> => { const im = await Promise.all(names.map(image)), t = new THREE.CanvasTexture(canvas(size, size, c => { c.imageSmoothingQuality = 'high'; im.forEach((x, i) => c.drawImage(x, 0, (i * size) / 2, size, size / 2)); })); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
export const frontMaterial = (lay: Layout): THREE.ShaderMaterial => {
  const blank = new THREE.DataTexture(new Uint8Array([20, 18, 16, 255]), 1, 1); blank.needsUpdate = true;
  const m = new THREE.ShaderMaterial({ uniforms: { day: { value: blank }, night: { value: blank }, nz: { value: noise }, uT: time, shMap, shBox }, side: THREE.DoubleSide,
    vertexShader: `attribute vec4 f4; attribute vec2 ax; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; void main(){ vU=uv; vA=ax; vF=f4; vec4 w=modelMatrix*vec4(position,1.); wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: hr.sun ? sunFront() : `uniform sampler2D day,night; uniform float uT; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; ${HAZE} ${lampGLSL(lay)}
      vec3 h3(vec3 p){ return fract(sin(vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))))*43758.5453); }
      void main(){ vec3 a=texture2D(day,vU).rgb,n=texture2D(night,vU).rgb;
        // Panes lie behind the wall: follow the view line into the opening, and where it meets the side of the opening show stone
        vec3 E=cameraPosition-wP; float ed=length(E); E/=ed; vec2 pr=clamp(vec2(dot(E.xz,vA),E.y)/max(abs(dot(E.xz,vec2(-vA.y,vA.x))),.18),-2.2,2.2)*vec2(.0354,.0354); float ground=step(vF.w,.5); vec2 deep=vU-pr*mix(.26,.34,ground); float m0=smoothstep(.10,.30,n.r); vec3 n1=texture2D(night,deep).rgb; float m1=smoothstep(.10,.30,n1.r),rev=m0*(1.-m1)*(1.-smoothstep(45.,90.,ed)); n=mix(n,n1,m0*m1); float lu=fract(vU.x*4.)*3.,v=fract(vU.y*2.),y=vF.y,fl=floor(vF.w+.5),up=step(.5,fl); vec3 r=h3(vec3(floor(vF.z*977.),floor(lu),fl)),hs=h3(vec3(floor(vF.z*977.),3.,8.));
        // House colour: each front is repainted within the range of old Istanbul plaster
        vec3 tint=mix(vec3(1.),mix(mix(vec3(1.12,.98,.80),vec3(.82,.95,.98),hs.x),vec3(1.08,.80,.70),step(.7,hs.y)),.65)*(.78+.4*hs.z);
        vec4 z=texture2D(nz,vec2(vF.x*.045+vF.z,y*.013)),z2=texture2D(nz,vec2(vF.x*.021,y*.05+vF.z)); a*=mix(vec3(1.),tint,up)*(.70+.6*z.g*z2.r+.12); a*=1.-.35*smoothstep(1.4,.1,y);
        // Lamps, shop light thrown up from the pavement, and uplights on some cornices
        float rh=vF.x,own=lampWall(rh,6.,y,4.4)+lampWall(rh,${(6 + lay.sp / 2).toFixed(4)},y,4.4); own*=.5; vec3 L=vec3(.040,.050,.098)*(.7+.03*y)+LAMP*(own*.62+.030)+vec3(1.,.62,.30)*.12*exp(-max(y-1.,0.)*.38);
        float upl=step(.62,vF.z)*up; float lobe=.35+.65*pow(.5+.5*cos(lu*6.2832),2.); L+=vec3(1.,.70,.40)*upl*lobe*.85*exp(-(y-5.)*.24);
        // Rooms: lit or dark, warm, white or blue with a television; curtains break the glow
        float win=smoothstep(.10,.34,n.r)*up*(1.-rev),on=step(.44,r.x); vec3 rc=r.y<.62?vec3(1.,.55,.22):(r.y<.88?vec3(1.,.78,.52):vec3(.42,.62,1.)); float cur=.55+.75*texture2D(nz,vec2(vU.x*21.,vU.y*3.+r.z)).b; float g=smoothstep(.0,1.,fract(v*3.));
        vec3 room=rc*(.16+1.05*r.z*r.z)*cur*(.7+.5*g)*n.r*1.7; vec3 e=mix(n*(up>.5?.25:1.55),mix(vec3(.010,.014,.026),room,on),win); if(v>.965) e*=0.; if(r.y>.88) e*=1.+win*on*(.5*texture2D(nz,vec2(uT*.31+r.z*9.,r.x)).b+.3*sin(uT*7.+r.z*50.)-.25); e*=1.-rev; a=mix(a,vec3(.34,.30,.25)*tint,rev*.8); L*=1.-rev*.35; e+=rev*n*.10;
        vec3 c=a*L*mix(1.,.35,win)+e; gl_FragColor=vec4(haze(c,wP),1.); }` });
  void Promise.all([rows(['tex/row_01_delit.jpg', 'tex/row_02_delit.jpg'], 2048), rows(['tex/row_01_night.jpg', 'tex/row_02_night.jpg'], tier === 'phone' ? 1024 : 2048)]).then(([d, n]) => { m.uniforms.day.value = d; m.uniforms.night.value = n; });
  return m;
};

const PLASTER = [0xb09a80, 0xbdb39c, 0x9a7a72, 0x8e5a44, 0xa5a08c, 0xb3a48e, 0x8c988e, 0xa89a80].map(hex), STONE = hex(0xa89e8c), IRON = hex(0x23252a);
/** Everything of a house that is not its photographic front. */
export const shell = (b: Bag, h: House): void => {
  const r = seeded(1 + h.i * 131), top = Fronts.height(h), g = KERB + GROUND * h.tall, c = PLASTER[h.kind], wall = { c: [c[0] * 1.9, c[1] * 1.75, c[2] * 1.7] as RGB, cell: SIDE, glow: 0.17 }; // the street's glow reaches round the corner for (let i = 0; i < 3; i++) r();
  b.stand(h.x, h.z, h.turn, h.s, h.side * (H + WALK)); const w = W / 2;
  for (const [z0, z1, u0, u1] of [[-3, 0, 0.72, 1], [-DEPTH, -3, 0, 0.72]]) { b.quad([-w, g, z0], [-w, g, z1], [-w, top, z1], [-w, top, z0], wall, [u0, 0.1, u1, 1]); b.quad([w, g, z1], [w, g, z0], [w, top, z0], [w, top, z1], wall, [1 - u1, 0.1, 1 - u0, 1]); } b.quad([-w, 0, -DEPTH], [-w, 0, -0.35], [-w, g, -0.35], [-w, g, -DEPTH], wall, [0, 0, 1, 0.3]); b.quad([w, 0, -0.35], [w, 0, -DEPTH], [w, g, -DEPTH], [w, g, -0.35], wall, [0, 0, 1, 0.3]);
  // Side windows: lit behind curtains, warm or cool, or dark with the sky in them
  for (const x of [-1, 1]) for (const z of [-2.2, -5.6, -8.8]) { if (r() < 0.45) continue; const y = g + 1 + Math.floor(r() * (h.floors - 0.3)) * 4.2 * h.tall, X = x * (w + 0.02), t = r(); b.quad([X, y, z - 0.45 * x], [X, y, z + 0.45 * x], [X, y + 1.6, z + 0.45 * x], [X, y + 1.6, z - 0.45 * x], t < 0.5 ? { c: t < 0.36 ? [1, 0.78, 0.55] : [0.6, 0.75, 1], cell: PANE[0], glow: 0.3 + t } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.8 }); }
  b.quad([-w, g, -0.35], [w, g, -0.35], [w, g, 0], [-w, g, 0], { c: STONE }); // soffit over the shop floor
  b.box(W + 0.08, 0.34, 0.5, 0, top - 0.05, 0.2, { c: STONE, cell: CONCRETE }, 'lrtfb'); b.box(W + 0.02, 0.16, 0.22, 0, g + 0.06, 0.08, { c: STONE }, 'tfb');
  // Every house carries a tiled hip roof with eaves, its chimneys and now and then an aerial: nothing square stands against the sky
  { const e = top + 0.1, p = 1.5 + r() * 1.3, look = { c: hex(0xffffff), cell: TILES, glow: 0.085 }, x = w + 0.15, z0 = 0.5, z1 = -DEPTH - 0.2, X = x * 0.55; b.quad([-x, e, z0], [x, e, z0], [X, e + p, -4.6], [-X, e + p, -4.6], look); b.quad([-x, e, z1], [-x, e, z0], [-X, e + p, -4.6], [-X, e + p, -6], look); b.quad([x, e, z0], [x, e, z1], [X, e + p, -6], [X, e + p, -4.6], look); b.quad([x, e, z1], [-x, e, z1], [-X, e + p, -6], [X, e + p, -6], look); b.quad([-X, e + p, -4.6], [X, e + p, -4.6], [X, e + p, -6], [-X, e + p, -6], look);
    for (let k = r() < 0.5 ? 2 : 1, cx = 2.2 - r() * 1.6; k > 0; k--, cx -= 3) { b.box(0.55, 1.3, 0.5, cx, e + p * 0.55 + 0.5, -3, { c: hex(0x8a5646), glow: 0.12 }, 'lrtf'); b.box(0.68, 0.12, 0.62, cx, e + p * 0.55 + 1.2, -3, { c: STONE, glow: 0.12 }, 'lrtf'); }
    if (r() < 0.45) { const ax = 1.5 - r() * 3, y = e + p, pole = { c: IRON, glow: 0.3 }; b.box(0.04, 1.7, 0.04, ax, y + 0.8, -5, pole, 'f'); for (const q of [1.35, 1.6]) b.box(0.8, 0.035, 0.035, ax, y + q, -5, pole, 'f'); } }
  // Awning with side cheeks and a hanging edge, or a pulled-down shutter on a closed shop
  const closed = r() < 0.12, y1 = KERB + 4.35 * h.tall, y0 = y1 - 0.75, zz = 1.25;
  if (closed) b.box(5.9, 3.3, 0.06, 0, KERB + 1.75, -0.28, { c: [1.15, 1.15, 1.15], cell: SHUTTER }, 'f');
  else { const cloth = r() < 0.45 ? { c: hex(0xffffff), cell: STRIPE[h.i % 2] } : { c: [hex(0x7a1c26), hex(0x24503c), hex(0xc8bca0), hex(0x2c4c62), hex(0x8a5a22)][h.i % 5] }, under = { c: mul(cloth.c, 0.55), glow: 0.55 }, a = 3.15; b.quad([-a, y0, zz], [a, y0, zz], [a, y1, -0.3], [-a, y1, -0.3], cloth); b.quad([-a, y0 - 0.26, zz], [a, y0 - 0.26, zz], [a, y0, zz], [-a, y0, zz], { ...cloth, sway: 0.07, hang: 'v' }, [0, 0, 1, 1]); if (!cloth.cell) b.quad([-a, y0 - 0.02, zz - 0.02], [a, y0 - 0.02, zz - 0.02], [a, y1 - 0.02, -0.3], [-a, y1 - 0.02, -0.3], { ...under, c: [under.c[0], under.c[1] * 0.7, under.c[2] * 0.45] }); }
  const sg = SIGN[(h.i * 7 + 3) % SIGN.length], lit = closed ? 0.12 : 0.62 + r() * 0.5; b.box(5.6, 0.7, 0.14, 0, g + 0.42, 0.1, { c: IRON }, 'lrtb'); b.quad([-2.8, g + 0.07, 0.18], [2.8, g + 0.07, 0.18], [2.8, g + 0.77, 0.18], [-2.8, g + 0.77, 0.18], { c: [1, 0.92, 0.8], cell: sg, glow: lit });
  // A sign that stands out from the wall faces the driver
  if (r() < 0.4) { const x = r() < 0.5 ? -3.1 : 3.1, y = g + 1.05, look = { c: [1, 1, 1] as RGB, cell: BLADE[(h.i * 5) % BLADE.length], glow: BLADE_GLOW[(h.i * 5) % BLADE.length] }, z0 = 0.35, z1 = 1.1, hh = 2.25; b.quad([x + 0.06, y, z1], [x + 0.06, y, z0], [x + 0.06, y + hh, z0], [x + 0.06, y + hh, z1], look); b.quad([x - 0.06, y, z0], [x - 0.06, y, z1], [x - 0.06, y + hh, z1], [x - 0.06, y + hh, z0], look); b.quad([x - 0.06, y, z1], [x + 0.06, y, z1], [x + 0.06, y + hh, z1], [x - 0.06, y + hh, z1], { c: IRON }); b.box(0.05, 0.05, 1, x, y + hh - 0.2, 0.3, { c: IRON }, 'lrt'); }
  if (r() < 0.25) b.box(1.1, 0.7, 0.05, 0, KERB + 1.6, -0.28, { c: [1, 1, 1], cell: MENU }, 'f');
};
