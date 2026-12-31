/** Terraced houses: photographic fronts cut into floors, bays pushed out, shop floor set back; every house differs in height, colour and lit rooms.
 *  Some places mix in rounded early-modern apartment blocks, built whole here. */
import * as THREE from 'three';
import { BLADE, BLADE_GLOW, BOARD, BRICK, CONCRETE, CRATE, FIGURE, LOUVRE, MENU, PANE, PLANT, RAIL, ROOM, SHUTTER, SIGN, STRIPE, TILES } from './atlas';
import { H, KERB, hex, image, canvas, mul, seeded, type Bag, type Cell, type Layout, type Look, type RGB } from './kit';
import { cat, dish } from './props';
import { plates } from './detail';
import { HAZE, lampGLSL, noise, shBox, shMap, sunGLSL, time } from './shader';
import { hr } from './hour';
import { tenants } from './tokyo';
import { palazzo } from './italy';
import { townhouse } from './streets';
import { CITIES } from './cities';

const GROUND = 4.7, V0 = GROUND / 14, DEPTH = 10.8;
/** Per front: where the lower upper-floor ends (atlas v) and the bays to push out [u0, u1, v0, v1 (lower), v0, v1 (upper)]. */
const KIND: { cut: number; bays: [number, number][]; bv: [number, number, number, number] }[] = [
  { cut: 0.652, bays: [[0.315, 0.695]], bv: [0.372, 0.648, 0.66, 0.925] }, { cut: 0.69, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.664, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.655, bays: [], bv: [0, 0, 0, 0] },
  { cut: 0.638, bays: [[0.055, 0.36], [0.64, 0.945]], bv: [0.35, 0.632, 0.645, 0.93] }, { cut: 0.632, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.66, bays: [], bv: [0, 0, 0, 0] }, { cut: 0.632, bays: [], bv: [0, 0, 0, 0] }];
/** The window part of each photographed shop floor: u0, u1, and v at the foot of the awning. */
const SHOPFRONT = [[0.105, 0.9, 0.257], [0.07, 0.935, 0.248], [0.085, 0.915, 0.243], [0.1, 0.905, 0.257], [0.125, 0.94, 0.25], [0.08, 0.925, 0.25], [0.11, 0.9, 0.243], [0.08, 0.915, 0.25]] as const;
/** d: metres right of the centre line of the wall's foot; w: width; block: a rounded apartment block; arcade: a passage entrance; shato: the owner's restaurant. */
export interface House { s: number; side: 1 | -1; kind: number; floors: number; tall: number; seed: number; i: number; x: number; z: number; turn: number; d: number; w: number; block: boolean; arcade: boolean; shato: boolean;
  /** Distance along the lap of the street door, where a block of flats has one (set when it is built): parked cars leave it free. */
  door?: number;
  /** Height of the eaves, where a house built whole knows it (set when it is built): lines strung across the lane hang below it. */
  top?: number;
  /** How far its eaves reach out over the pavement, where a house built whole knows it: the rain drips off their edge. */
  eave?: number; }

/** Where the houses stand: each starts at the corner of the last and turns with the bend, so a terrace has no gaps to look through. */
export const plan = (lay: Layout): House[] => {
  const t = lay.t, r = seeded(7), out: House[] = [], free = (x: number, z: number): boolean => Math.abs(t.near(x, z, -1).d) > H + lay.walk - 0.4, mix = lay.place.houses;
  let shato = lay.place.shato;
  for (const side of [1, -1] as const) for (let s = 0, k = side > 0 ? 0 : 3; s < t.length - 4; k++) {
    const lot = lay.lot(s + 3.5, side);
    if ((side < 0 && lay.sea && !lay.houses(s, -1)) || lay.open(s + 3.5, side) || (lot && lot.what !== 'square' && lot.what !== 'tower' && lot.what !== 'mosque')) { s += 4; continue; }
    const foot = (q: number): number => side * (lay.wall(q, side) + (lot?.set ?? 0)), off = foot(s), room = lay.lane(s, side) ? 40 : 9, extra = r(), tall = (0.9 + r() * 0.22) * mix.tall, seed = r(), near = out.slice(-2).map(o => o.kind); let kind = mix.kinds[(k * 3 + Math.floor(r() * 2)) % mix.kinds.length]; for (let n = 1; n < 6 && near.includes(kind); n++) kind = mix.kinds[(k * 3 + n) % mix.kinds.length];
    const mine = side > 0 && shato !== undefined && s >= shato && !lot, block = (seed < mix.block && !lot && !mine) || !!mix.cumba, width = mix.cumba ? 4.4 + r() * 2.6 : mix.tokyo ? 5.6 + r() * 5 : mix.front ? mix.front[0] + r() * mix.front[1] : block ? 11 + r() * 4.5 : 6.5 + r() * 1.9, a = t.at(s, off); let e = s + 3, c = t.at(e, foot(e)); while (Math.hypot(c.x - a.x, c.z - a.z) < width && e < s + width + room) { e += 0.1; c = t.at(e, foot(e)); }
    const mid = (s + e) / 2, back = t.at(mid, foot(mid) + side * 9);
    if (free(back.x, back.z)) { if (mine) shato = undefined;
      out.push({ s: mid, side, kind, floors: mix.plain && !block ? (extra < 0.55 ? 2 : 3) /* an older house among the flats: ground floor and two or three above */ : mix.floors(s, extra), tall, seed, i: out.length, x: (a.x + c.x) / 2, z: (a.z + c.z) / 2, turn: Math.atan2(-(c.x - a.x), -(c.z - a.z)) - (side * Math.PI) / 2, d: foot(mid), w: width, block, arcade: !mine && mix.arcade > 0 && out.length % mix.arcade === 4, shato: mine }); }
    s = e;
  }
  return out;
};

/** Front quads for the facade shader. f4: distance along the lap, height, house seed, floor. */
export class Fronts {
  private readonly p: number[] = []; private readonly t: number[] = []; private readonly f: number[] = []; private readonly a: number[] = []; private readonly i: number[] = [];
  constructor(private readonly lay: Layout) {}
  get tris(): number { return this.i.length / 3; }
  /** Metres this corner is held above or below the land under it, so the house stands level; 0 at its foot, which follows the street. */
  private hold(h: House, x: number, y: number, z: number): number { const f = this.lay.rise; return f && y > KERB + 0.02 ? f(h.x, h.z) - f(x, z) || 1e-4 : 0; }
  /** One photographed shop front without its wall and awning, for the ground floor of a block: x0..x1 along the wall, y0..y1 up it. */
  shop(h: House, kind: number, x0: number, x1: number, y0: number, y1: number): void {
    const [u0, u1, v1] = SHOPFRONT[kind], cx = Math.cos(h.turn), sx = Math.sin(h.turn), n = this.p.length / 3, U = (u: number): number => ((kind % 4) + 0.004 + u * 0.992) / 4, V = (v: number): number => (kind < 4 ? 0.5 : 0) + 0.002 + v * 0.496;
    for (const [x, y, u, v] of [[x0, y0, u0, 0.012], [x1, y0, u1, 0.012], [x1, y1, u1, v1], [x0, y1, u0, v1]]) { this.p.push(h.x + x * cx, y, h.z - x * sx); this.t.push(U(u), V(v)); this.f.push(h.s - h.side * x, y, h.seed, 0); this.a.push(cx, -sx, this.hold(h, h.x + x * cx, y, h.z - x * sx)); } this.i.push(n, n + 1, n + 2, n, n + 2, n + 3);
  }
  house(h: House): void {
    const o = h, a = h.turn, cx = Math.cos(a), sx = Math.sin(a), K = KIND[h.kind], col = h.kind % 4, row = h.kind < 4 ? 0.5 : 0, y = KERB, fl = (GROUND * h.tall);
    const flip = h.seed * 977 % 1 < 0.5, U = (u: number, up: boolean): number => (col + 0.004 + (up && flip ? 1 - u : u) * 0.992) / 4, V = (v: number): number => row + 0.002 + v * 0.496;
    // Local x to the right seen from the street, z out of the wall
    const q = (c: readonly [number, number, number, number, number][], floor: number): void => { const n = this.p.length / 3; const m = floor > 0 && flip ? -1 : 1; for (const [x, yy, z, u, v] of c) { this.p.push(o.x + x * cx + z * sx, yy, o.z - x * sx + z * cx); this.t.push(U(u, floor > 0), V(v)); this.f.push(h.s - h.side * x, yy, h.seed, floor); this.a.push(cx * m, -sx * m, this.hold(h, o.x + x * cx + z * sx, yy, o.z - x * sx + z * cx)); } this.i.push(n, n + 1, n + 2, n, n + 2, n + 3); };
    const wall = (u0: number, u1: number, v0: number, v1: number, y0: number, y1: number, z0: number, z1: number, floor: number, x0 = (u0 - 0.5) * h.w, x1 = (u1 - 0.5) * h.w): void => q([[x0, y0, z0, u0, v0], [x1, y0, z1, u1, v0], [x1, y1, z1, u1, v1], [x0, y1, z0, u0, v1]], floor);
    const gap = PASS / h.w; for (const [a0, a1] of h.arcade ? [[0, 0.5 - gap], [0.5 + gap, 1]] : [[0, 1]]) wall(a0, a1, 0, V0, y, y + fl, -0.35, -0.35, 0); // a passage leaves the ground floor open
    let at = y + fl;
    for (let f = 0; f < h.floors; f++) {
      const last = f === h.floors - 1, v0 = last ? K.cut : V0, v1 = last ? 1 : K.cut, ht = (v1 - v0) * 14 * h.tall; wall(0, 1, v0, v1, at, at + ht, 0, 0, f + 1);
      for (const [a0, a1] of K.bays) { const b0 = K.bv[last ? 2 : 0], b1 = K.bv[last ? 3 : 1], y0 = at + (b0 - v0) * 14 * h.tall, y1 = at + (b1 - v0) * 14 * h.tall, e = (a1 - a0) * 0.2, z = 0.75; wall(a0 + e, a1 - e, b0, b1, y0, y1, z, z, f + 1); wall(a0, a0 + e, b0, b1, y0, y1, 0, z, f + 1); wall(a1 - e, a1, b0, b1, y0, y1, z, 0, f + 1); }
      at += ht;
    }
  }
  static height(h: House): number { const K = KIND[h.kind]; return KERB + h.tall * 14 * (V0 + (h.floors - 1) * (K.cut - V0) + 1 - K.cut); }
  mesh(mat: THREE.Material): THREE.Mesh {
    const g = new THREE.BufferGeometry(), b = new THREE.Box3().setFromArray(this.p).getCenter(new THREE.Vector3()), p = this.p.map((v, i) => v - b.getComponent(i % 3)); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.t, 2)); g.setAttribute('f4', new THREE.Float32BufferAttribute(this.f, 4)); g.setAttribute('ax', new THREE.Float32BufferAttribute(this.a, 3)); g.setIndex(this.i); g.computeBoundingSphere(); const m = new THREE.Mesh(g, mat); m.position.copy(b); return m;
  }
}

/** The photograph's own light and dark, read a few centimetres higher, stands in for relief: every sill, joint and moulding gets an edge. Dirt has run down, and rain darkens the foot. */
const relief = (): string => `float bump=dot(a-texture2D(day,vU+vec2(0.,.0016)).rgb*mix(vec3(1.),tint,up)*(.70+.6*z.g*z2.r+.12),vec3(.333)); a=max(a*(1.+clamp(bump*2.2,-.35,.35)*(1.-smoothstep(30.,70.,ed))*smoothstep(3.,12.,ed)),0.);
  a*=1.-.26*smoothstep(.55,.82,texture2D(nz,vec2(vF.x*.055+vF.z,y*.006)).g); a*=1.-${hr.rain ? '.45' : '.12'}*(1.-smoothstep(.4,1.7,y+(z2.g-.5)*1.4));`;
/** By day and at sunset: the delit photograph under the sun and its shadow, and dark panes that carry the sky (at sunset some rooms and the shops are already lit). */
/** How a quarter weathers the photographed fronts above the shop floor: Beyoglu's tall stone darkened by a century of soot, Galata's old
 *  lime plaster, warm terracotta, ochre and rose, streaked by the rain. Elsewhere the paint stays as it is. */
const WEAR: Partial<Record<string, string>> = {
  beyoglu: '{ float g=dot(a,vec3(.3,.45,.25)); a=mix(a,mix(vec3(g)*vec3(.96,.90,.82),a,.3)*(.6+.12*z.r),up); }',
  // Yildirim: blocks of flats in plain plaster, off-white, salmon, pale green, butter, grey; rain streaks under the sills
  yildirim: '{ float g=dot(a,vec3(.3,.45,.25)); vec3 hue=hs.y<.24?vec3(1.06,1.02,.94):hs.y<.42?vec3(1.16,.9,.8):hs.y<.58?vec3(.96,1.05,.92):hs.y<.74?vec3(1.12,1.06,.8):vec3(.95,.96,.98); a=mix(a,max(g,.46)*hue*(.92+.26*z.b*z2.g),up*.9); a*=1.-.2*up*smoothstep(.55,0.,fract(vF.x*.43+z.r*.7))*smoothstep(2.,9.,y); }',
  // Ankara: offices faced in pale cut stone, sand to honey, with darker joints between the courses
  ankara: '{ float g=dot(a,vec3(.3,.45,.25)); vec3 hue=mix(vec3(1.12,1.02,.84),vec3(1.2,.98,.74),hs.y); a=mix(a,max(g,.5)*hue*(.9+.2*z.g),up*.92); a*=1.-.16*up*step(.9,fract(y*1.1)); }',
  // Izmir: the quay's white and cream flats, sun-bleached, a few in pale blue or ochre
  izmir: '{ float g=dot(a,vec3(.3,.45,.25)); vec3 hue=hs.y<.55?vec3(1.1,1.08,1.04):hs.y<.75?vec3(1.12,1.04,.88):hs.y<.88?vec3(.92,1.0,1.08):vec3(1.16,.98,.76); a=mix(a,max(g,.56)*hue*(.95+.18*z.b),up*.9); }',
  // Kyoto: dark timber and lattice on the upper floor, the plaster between it pale
  kyoto: '{ float g=dot(a,vec3(.3,.45,.25)); float beam=step(.82,fract(vF.x*1.6))+step(.86,fract(y*.9)); a=mix(a,mix(vec3(.92,.88,.8)*max(g,.5),vec3(.2,.13,.08)*(.8+.4*z.g),clamp(beam,0.,1.)*.9+.25*step(.5,hs.x)),up*.9); }',
  // Rome: ochre, burnt sienna, rose and old yellow palaces, the plaster worn patchy
  roma: '{ float g=dot(a,vec3(.3,.45,.25)); vec3 hue=hs.y<.3?vec3(1.3,.86,.5):hs.y<.55?vec3(1.24,.7,.46):hs.y<.78?vec3(1.24,.92,.66):vec3(1.26,1.04,.6); a=mix(a,max(g,.45)*hue*(.9+.34*z.b*z2.g),up*.88); }',
  galata: '{ float g=dot(a,vec3(.3,.45,.25)); vec3 hue=hs.y<.3?vec3(1.3,.68,.42):hs.y<.55?vec3(1.3,1.02,.5):hs.y<.8?vec3(1.22,.8,.72):vec3(1.22,1.14,.9); a=mix(a,max(g,.42)*hue*(1.05+.3*z.b*z2.g),up*.85); a*=1.-.22*up*smoothstep(.5,0.,fract(vF.x*.31+z.r*.6))*smoothstep(1.5,9.,y); }', // warm lime plaster in terracotta, ochre, rose and cream, worn and streaked
};
const sunFront = (wear = ''): string => `uniform sampler2D day,night; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; ${HAZE} ${sunGLSL()}
  vec3 h3(vec3 p){ return fract(sin(vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))))*43758.5453); }
  void main(){ vec3 a=texture2D(day,vU).rgb,n=texture2D(night,vU).rgb;
    // Same opening in the wall as at night: panes lie behind it, and at its side the stone reveal shows
    vec3 E=cameraPosition-wP; float ed=length(E); E/=ed; vec2 pr=clamp(vec2(dot(E.xz,vA),E.y)/max(abs(dot(E.xz,vec2(-vA.y,vA.x))),.18),-2.2,2.2)*.0354; vec2 deep=vU-pr*mix(smoothstep(.2,.65,abs(dot(E.xz,vec2(-vA.y,vA.x))))*smoothstep(3.,10.,ed),1.,step(.5,vF.w))*mix(.26,.34,step(vF.w,.5)); float m0=smoothstep(.10,.30,n.r); vec3 n1=texture2D(night,deep).rgb; float m1=smoothstep(.10,.30,n1.r),rev=m0*(1.-m1)*(1.-smoothstep(45.,90.,ed)); n=mix(n,n1,m0*m1);
    float lu=fract(vU.x*4.)*3.,v=fract(vU.y*2.),y=vF.y,fl=floor(vF.w+.5),up=step(.5,fl); vec3 r=h3(vec3(floor(vF.z*977.),floor(lu),fl)),hs=h3(vec3(floor(vF.z*977.),3.,8.));
    vec3 tint=mix(vec3(1.),mix(mix(vec3(1.12,.98,.80),vec3(.82,.95,.98),hs.x),vec3(1.08,.80,.70),step(.7,hs.y)),.65)*(.78+.4*hs.z);
    vec4 z=texture2D(nz,vec2(vF.x*.045+vF.z,y*.013)),z2=texture2D(nz,vec2(vF.x*.021,y*.05+vF.z)); a*=mix(vec3(1.),tint,up)*(.70+.6*z.g*z2.r+.12); a*=1.-.35*smoothstep(1.4,.1,y); ${relief()} ${wear} a=mix(a,vec3(.34,.30,.25)*tint,rev*.8);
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
    vertexShader: `attribute vec4 f4; attribute vec3 ax; float hlLev=0.; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; void main(){ hlLev=ax.z; vU=uv; vA=ax.xy; vF=f4; vec4 w=modelMatrix*vec4(position,1.); wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: hr.sun ? sunFront(WEAR[lay.t.place]) : `uniform sampler2D day,night; uniform float uT; varying vec2 vU,vA; varying vec4 vF; varying vec3 wP; ${HAZE} ${lampGLSL(lay)}
      vec3 h3(vec3 p){ return fract(sin(vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))))*43758.5453); }
      void main(){ vec3 a=texture2D(day,vU).rgb,n=texture2D(night,vU).rgb;
        // Panes lie behind the wall: follow the view line into the opening, and where it meets the side of the opening show stone
        vec3 E=cameraPosition-wP; float ed=length(E); E/=ed; vec2 pr=clamp(vec2(dot(E.xz,vA),E.y)/max(abs(dot(E.xz,vec2(-vA.y,vA.x))),.18),-2.2,2.2)*vec2(.0354,.0354); float ground=step(vF.w,.5); vec2 deep=vU-pr*mix(smoothstep(.2,.65,abs(dot(E.xz,vec2(-vA.y,vA.x))))*smoothstep(3.,10.,ed),1.,step(.5,vF.w))*mix(.26,.34,ground); float m0=smoothstep(.10,.30,n.r); vec3 n1=texture2D(night,deep).rgb; float m1=smoothstep(.10,.30,n1.r),rev=m0*(1.-m1)*(1.-smoothstep(45.,90.,ed)); n=mix(n,n1,m0*m1); float lu=fract(vU.x*4.)*3.,v=fract(vU.y*2.),y=vF.y,fl=floor(vF.w+.5),up=step(.5,fl); vec3 r=h3(vec3(floor(vF.z*977.),floor(lu),fl)),hs=h3(vec3(floor(vF.z*977.),3.,8.));
        // House colour: each front is repainted within the range of old Istanbul plaster
        vec3 tint=mix(vec3(1.),mix(mix(vec3(1.12,.98,.80),vec3(.82,.95,.98),hs.x),vec3(1.08,.80,.70),step(.7,hs.y)),.65)*(.78+.4*hs.z);
        vec4 z=texture2D(nz,vec2(vF.x*.045+vF.z,y*.013)),z2=texture2D(nz,vec2(vF.x*.021,y*.05+vF.z)); a*=mix(vec3(1.),tint,up)*(.70+.6*z.g*z2.r+.12); a*=1.-.35*smoothstep(1.4,.1,y); ${relief()} ${WEAR[lay.t.place] ?? ''}
        // Lamps, shop light thrown up from the pavement, and uplights on some cornices
        float rh=vF.x,own=lampWall(rh,6.,y,4.4)+lampWall(rh,${(6 + lay.sp / 2).toFixed(4)},y,4.4); own*=.5; vec3 L=vec3(.040,.050,.098)*(.7+.03*y)+LAMP*(own*.62+.030)+vec3(1.,.62,.30)*.12*exp(-max(y-1.,0.)*.38);
        float upl=step(.62,vF.z)*up; float lobe=.35+.65*pow(.5+.5*cos(lu*6.2832),2.); L+=vec3(1.,.70,.40)*upl*lobe*.85*exp(-(y-5.)*.24);
        // Rooms: lit or dark, warm, white or blue with a television; curtains break the glow
        float win=smoothstep(.10,.34,n.r)*up*(1.-rev),on=step(.44,r.x); vec3 rc=r.y<.62?vec3(1.,.55,.22):(r.y<.88?vec3(1.,.78,.52):vec3(.42,.62,1.)); float cur=.55+.75*texture2D(nz,vec2(vU.x*21.,vU.y*3.+r.z)).b; float g=smoothstep(.0,1.,fract(v*3.));
        vec3 room=rc*(.16+1.05*r.z*r.z)*cur*(.7+.5*g)*n.r*1.7; vec3 e=mix(n*(up>.5?.25:1.55),mix(vec3(.010,.014,.026),room,on),win); if(v>.965) e*=0.; if(r.y>.88) e*=1.+win*on*(.5*texture2D(nz,vec2(uT*.31+r.z*9.,r.x)).b+.3*sin(uT*7.+r.z*50.)-.25); e*=1.-rev; a=mix(a,vec3(.34,.30,.25)*tint,rev*.8); L*=1.-rev*.35; e+=rev*n*.10;
        vec3 c=a*L*mix(1.,.35,win)+e; gl_FragColor=vec4(haze(c,wP),1.); }` });
  void Promise.all([rows(['tex/row_01_delit.jpg', 'tex/row_02_delit.jpg'], 2048), rows(['tex/row_01_night.jpg', 'tex/row_02_night.jpg'], 2048)]).then(([d, n]) => { m.uniforms.day.value = d; m.uniforms.night.value = n; });
  return m;
};

/** Gold lettering for the few fronts with a name of their own, and the tram's route board: a free strip of the dressing atlas, two by four. */
const spot = (i: number): [number, number] => (i < 8 ? [1024 + (i % 2) * 256, 320 + (i >> 1) * 48] : [1536 + (i % 2) * 256, 416 + ((i - 8) >> 1) * 48]), sign = (col: number, row: number): Cell => { const [x, y] = spot(row * 2 + col); return [(x + 2) / 2048, 1 - (y + 46) / 1024, (x + 254) / 2048, 1 - (y + 2) / 1024]; };
const NAMES = ['Shato Steak House', 'GÜMÜŞ KEMER PASAJI', 'YILDIZ PASAJI', 'MAISON LÂLE', 'ATELIER NEVA', 'DEFNE & KIZLARI', 'TÜNEL · TAKSİM', 'KUMRU AYAKKABI', 'LİMAN KİTAP', 'YELKEN GÖMLEK', 'Erik Dalı Kahve', 'VAPUR PASTANESİ'];
/** The corner shops of the quarter, painted boards in a free square of the atlas: the trade alone, as such boards say it. */
const CORNER: [string, string, string][] = [['BAKKAL', '#f2ece0', '#b3121c'], ['MANAV', '#1f5a2c', '#fff4d6']], corner = (i: number): Cell => [(1280 + 2) / 2048, 1 - (256 + i * 32 + 30) / 1024, (1408 - 2) / 2048, 1 - (256 + i * 32 + 2) / 1024];
export const ROUTE = sign(0, 3);
const SHATO = sign(0, 0), PASAJ = [sign(1, 0), sign(0, 1)], LUXE = [sign(1, 1), sign(0, 2), sign(1, 2)];
/** Shops of an apartment block, in the order they follow each other along the street. room: a drawn room with figures in the window; photo: a photographed front. */
const LOCAL: { photo: number; names: Cell[] }[] = [{ photo: 2, names: [corner(0)] }, { photo: 6, names: [corner(1)] }, { photo: 1, names: [corner(0), SIGN[8]] }, { photo: 3, names: [SIGN[14]] }, { photo: 5, names: [SIGN[15], corner(0)] }, { photo: 0, names: [SIGN[6]] }];
const TRADES: { room?: number; photo?: number; names: Cell[] }[] = [{ room: 0, names: LUXE }, { photo: 2, names: [sign(0, 6), SIGN[2]] }, { room: 1, names: [sign(1, 3), SIGN[13]] }, { photo: 6, names: [sign(1, 5), SIGN[1]] }, { room: 0, names: [sign(0, 5), SIGN[10]] }, { photo: 1, names: [SIGN[4], SIGN[11]] }, { room: 2, names: [sign(0, 4), SIGN[3]] }, { photo: 3, names: [SIGN[12]] }];
export const signs = (c: CanvasRenderingContext2D): void => { plates(c, 'tr'); c.textAlign = 'center'; c.textBaseline = 'middle';
  CORNER.forEach(([n, bg, fg], i) => { const y = 256 + i * 32; c.fillStyle = bg; c.fillRect(1280, y, 128, 32); c.fillStyle = fg; c.fillRect(1283, y + 3, 122, 2); c.fillRect(1283, y + 27, 122, 2); c.font = '800 21px "Arial Narrow","Helvetica Neue",Arial,sans-serif'; c.fillText(n, 1344, y + 17, 116); });
  NAMES.forEach((n, i) => { const [x, y] = spot(i); c.fillStyle = i ? '#14110d' : '#3a0d10'; c.fillRect(x, y, 256, 48); if (i < 7) { c.strokeStyle = '#c9a256'; c.lineWidth = 2; c.strokeRect(x + 4, y + 4, 248, 40); } c.fillStyle = i < 7 ? '#ffdf96' : '#fff4e2'; c.font = `${i ? '600' : 'italic 700'} 27px Georgia,"Times New Roman",serif`; c.fillText(n, x + 128, y + 26, 232); }); };

const PLASTER = [0xb09a80, 0xbdb39c, 0x9a7a72, 0x8e5a44, 0xa5a08c, 0xb3a48e, 0x8c988e, 0xa89a80].map(hex), STONE = hex(0xa89e8c), IRON = hex(0x23252a);
/** A side wall of rendered masonry: plaster in the front's tone, stained unevenly, a line at each floor, brick where the render has fallen, a few framed windows. */
const flank = (b: Bag, h: House, X: number, g: number, top: number, c: RGB, r: () => number, open: boolean): void => {
  const e = Math.sign(X), ys = [0, g]; for (let y = g + 4.2 * h.tall; y < top - 1.5; y += 4.2 * h.tall) ys.push(y); ys.push(top);
  // Shade is a function of the corner, so neighbouring pieces meet in one soft stain; lamps and shops warm the foot
  const at = (y: number, z: number): number => { return b.vert(X, y, z, e, 0, 0, 0.5, 0.5, { c: [c[0] * 1.15, c[1], c[2] * 0.82], glow: (0.1 + 0.18 * Math.exp(-y / 6)) * (y > top - 0.1 ? 0.55 : 0.55 + 0.9 * ((Math.abs(Math.sin(y * 3.1 + z * 1.7 + h.seed * 40)) * 9) % 1)) }); };
  const flat = (y0: number, y1: number, z0: number, z1: number, o: number, k: Look): void => { const x = X + e * o; b.quad([x, y0, z0 + (z1 - z0) * (e < 0 ? 0 : 1)], [x, y0, z0 + (z1 - z0) * (e < 0 ? 1 : 0)], [x, y1, z0 + (z1 - z0) * (e < 0 ? 1 : 0)], [x, y1, z0 + (z1 - z0) * (e < 0 ? 0 : 1)], k); };
  for (let i = 1; i < ys.length; i++) for (const [z0, z1] of [[0, -DEPTH]]) { const q = [at(ys[i - 1], z0), at(ys[i - 1], z1), at(ys[i], z1), at(ys[i], z0)]; b.i.push(q[0], q[1], q[2], q[0], q[2], q[3]); }
  for (let i = 1; i < ys.length - 1; i++) { flat(ys[i] - 0.02, ys[i] + 0.13, 0, -DEPTH, 0.02, { c: STONE, glow: 0.34 }); }
  if (open) b.box(0.4, 0.4, DEPTH + 0.3, X + e * 0.12, top - 0.1, -DEPTH / 2, { c: STONE, cell: CONCRETE }, e < 0 ? 'ltfkb' : 'rtfkb');
  if (r() < 0.75 && e > 0) { const y = g + r() * Math.max(1, top - g - 2), z = -1 - r() * 7; for (let i = 0; i < 4; i++) for (let j = 0, a = r() * 0.6; j < 3 - Math.abs(i - 2) % 2; j++) flat(y + i * 0.14, y + i * 0.14 + 0.11, z - a - j * 0.34, z - a - j * 0.34 - 0.3, 0.012, { c: hex(0xa8482c), glow: 0.22 + 0.14 * r() }); }
  // The end of a terrace stands in full view: there every floor has its row of windows, like a front
  for (let i = open ? 1 : 2; i < ys.length; i++) for (const z of open ? [-1.8, -4.3, -6.8, -9.3] : [-2.6, -7.6]) { if ((!open && r() < 0.65) || ys[i] - ys[i - 1] < 2.6) continue; const y = ys[i - 1] + 0.9, t = r();
    flat(y - 0.1, y + 1.75, z + 0.6, z - 0.6, 0.02, { c: STONE, glow: 0.2 }); flat(y, y + 1.62, z + 0.47, z - 0.47, 0.035, hr.lamp && t < 0.45 ? { c: [1, 0.76, 0.5], cell: PANE[0], glow: 0.35 + t } : { c: [1, 1, 1], cell: PANE[1], glow: 0.18, gloss: 0.8 }); flat(y, y + 1.62, z + 0.025, z - 0.025, 0.05, { c: IRON }); b.box(0.14, 0.09, 1.34, X + e * 0.07, y - 0.12, z, { c: STONE, glow: 0.24 }, e < 0 ? 'ltb' : 'rtb'); }
};

/** Everything of a house that is not its photographic front. neon: lit signs that are drawn whole at every distance, where the place has them. */
export const shell = (b: Bag, h: House, f: Fronts, neon: Bag): void => {
  const style = b.lay.place.houses.style; if (style) { townhouse(b, h, style); return; } // a street with houses of its own (world/streets.ts)
  const city = CITIES[b.lay.t.place]; if (city) { city.house(b, neon, h); b.extra.length = 0; return; }
  if (b.lay.place.houses.tokyo) { tenants(b, neon, h); return; }
  if (b.lay.place.houses.italy) { palazzo(b, h); return; }
  if (b.lay.place.houses.cumba) { cumba(b, h); return; }
  if (h.block) { block(b, h, f); return; }
  const lay = b.lay, r = seeded(1 + h.i * 131), top = Fronts.height(h), g = KERB + GROUND * h.tall, c = PLASTER[h.kind];
  b.stand(h.x, h.z, h.turn, h.s, h.d); const w = h.w / 2, crown = h.seed * 61 % 1;
  const open = h.side < 0 && lay.sea > 0 && !lay.houses(h.s - 12, -1); flank(b, h, -w, g, top, c, r, open); flank(b, h, w, g, top, c, r, open);
  b.quad([-w, g, -0.35], [w, g, -0.35], [w, g, 0], [-w, g, 0], { c: STONE }); // soffit over the shop floor
  b.box(h.w + 0.08, crown < 0.3 ? 0.55 : 0.34, crown < 0.3 ? 0.8 : 0.5, 0, top - 0.05, 0.2, { c: STONE, cell: CONCRETE }, 'lrtfb'); b.box(h.w + 0.02, 0.16, 0.22, 0, g + 0.06, 0.08, { c: STONE }, 'tfb');
  // The roof line changes from house to house: a pediment with a round window, a parapet with urns, a set-back attic, or plain tiles
  const trim = { c: STONE, glow: 0.16 }, face = { c: mul(c, 1.5), cell: CONCRETE, glow: 0.14 };
  if (crown < 0.22) { const a = w * 0.7, y = top + 0.1; b.tri([-a, y, 0.3], [a, y, 0.3], [0, y + 1.9, 0.3], face); for (const e of [-1, 1]) b.tube([[e * (a + 0.2), y, 0.36], [0, y + 2.05, 0.36]], 0.13, 3, trim); b.lathe([[0.36, 0], [0, 0.04]], 8, { c: [1, 0.72, 0.42], glow: r() < 0.5 ? 0.8 : 0.08 }, 0, y + 0.75, 0.33); }
  else if (crown < 0.42) { b.box(h.w, 0.8, 0.22, 0, top + 0.5, 0.06, face, 'lrtf'); b.box(h.w + 0.1, 0.12, 0.36, 0, top + 0.96, 0.08, trim, 'lrtfb'); for (const x of [-w + 0.3, 0, w - 0.3]) b.lathe([[0.16, 0], [0.07, 0.12], [0.2, 0.34], [0, 0.62]], 4, trim, x, top + 1.02, 0.1); }
  else if (crown < 0.62) { b.box(h.w - 0.5, 2.3, 0.2, 0, top + 1.25, -1.5, face, 'lrtf'); b.box(h.w - 0.2, 0.18, 0.7, 0, top + 2.45, -1.35, trim, 'lrtfb'); for (const x of [-w * 0.55, 0, w * 0.55]) b.quad([x - 0.55, top + 0.6, -1.39], [x + 0.55, top + 0.6, -1.39], [x + 0.55, top + 2.1, -1.39], [x - 0.55, top + 2.1, -1.39], { c: [1, 0.76, 0.5], cell: PANE[0], glow: r() < 0.45 ? 0.7 : 0.07 }); b.box(h.w, 0.06, 0.06, 0, top + 1.1, 0.3, { c: IRON }, 'tf'); }
  { const e = top + (crown >= 0.42 && crown < 0.62 ? 2.5 : 0.1), p = (crown < 0.42 ? 0.6 : 1.2) + r() * 1.5, look = { c: hex(0xffffff), cell: TILES, glow: 0.085 }, x = w + 0.15, z0 = crown < 0.22 ? -0.1 : crown < 0.42 ? -0.4 : crown < 0.62 ? -1.5 : 0.5, z1 = -DEPTH - 0.2, X = x * 0.55; b.quad([-x, e, z0], [x, e, z0], [X, e + p, -4.6], [-X, e + p, -4.6], look); b.quad([-x, e, z1], [-x, e, z0], [-X, e + p, -4.6], [-X, e + p, -6], look); b.quad([x, e, z0], [x, e, z1], [X, e + p, -6], [X, e + p, -4.6], look); b.quad([x, e, z1], [-x, e, z1], [-X, e + p, -6], [X, e + p, -6], look); b.quad([-X, e + p, -4.6], [X, e + p, -4.6], [X, e + p, -6], [-X, e + p, -6], look);
    for (let k = r() < 0.5 ? 2 : 1, cx = 2.2 - r() * 1.6; k > 0; k--, cx -= 3) { b.box(0.55, 1.3, 0.5, cx, e + p * 0.55 + 0.5, -3, { c: hex(0x8a5646), glow: 0.12 }, 'lrtf'); b.box(0.68, 0.12, 0.62, cx, e + p * 0.55 + 1.2, -3, { c: STONE, glow: 0.12 }, 'lrtf'); }
    if (r() < 0.45) { const ax = 1.5 - r() * 3, y = e + p, pole = { c: IRON, glow: 0.3 }; b.box(0.04, 1.7, 0.04, ax, y + 0.8, -5, pole, 'f'); for (const q of [1.35, 1.6]) b.box(0.8, 0.035, 0.035, ax, y + q, -5, pole, 'f'); } }
  // Awning with side cheeks and a hanging edge, or a pulled-down shutter on a closed shop
  const closed = r() < 0.12 && !h.shato, y1 = KERB + 4.35 * h.tall, y0 = y1 - 0.75, zz = 1.25;
  if (h.arcade) { passage(b, h, g); return; }
  if (closed) b.box(5.9, 3.3, 0.06, 0, KERB + 1.75, -0.28, { c: [1.15, 1.15, 1.15], cell: SHUTTER }, 'f');
  else { const cloth = r() < 0.45 ? { c: hex(0xffffff), cell: STRIPE[h.i % 2] } : { c: [hex(0x7a1c26), hex(0x24503c), hex(0xc8bca0), hex(0x2c4c62), hex(0x8a5a22)][h.i % 5] }, under = { c: mul(cloth.c, 0.55), glow: 0.55 }, a = 3.15; b.quad([-a, y0, zz], [a, y0, zz], [a, y1, -0.3], [-a, y1, -0.3], cloth); b.quad([-a, y0 - 0.26, zz], [a, y0 - 0.26, zz], [a, y0, zz], [-a, y0, zz], { ...cloth, sway: 0.07, hang: 'v' }, [0, 0, 1, 1]); if (!cloth.cell) b.quad([-a, y0 - 0.02, zz - 0.02], [a, y0 - 0.02, zz - 0.02], [a, y1 - 0.02, -0.3], [-a, y1 - 0.02, -0.3], { ...under, c: [under.c[0], under.c[1] * 0.7, under.c[2] * 0.45] }); }
  const sg = h.shato ? SHATO : SIGN[(h.i * 7 + 3) % SIGN.length], lit = closed ? 0.12 : h.shato ? 1.5 : 0.62 + r() * 0.5; b.box(5.6, 0.7, 0.14, 0, g + 0.42, 0.1, { c: IRON }, 'lrtb'); b.quad([-2.8, g + 0.07, 0.18], [2.8, g + 0.07, 0.18], [2.8, g + 0.77, 0.18], [-2.8, g + 0.77, 0.18], { c: [1, 0.92, 0.8], cell: sg, glow: lit });
  // A sign that stands out from the wall faces the driver
  if (r() < 0.4 && !h.shato) { const x = r() < 0.5 ? -3.1 : 3.1, y = g + 1.05, look = { c: [1, 1, 1] as RGB, cell: BLADE[(h.i * 5) % BLADE.length], glow: BLADE_GLOW[(h.i * 5) % BLADE.length] }, z0 = 0.35, z1 = 1.1, hh = 2.25; b.quad([x + 0.06, y, z1], [x + 0.06, y, z0], [x + 0.06, y + hh, z0], [x + 0.06, y + hh, z1], look); b.quad([x - 0.06, y, z0], [x - 0.06, y, z1], [x - 0.06, y + hh, z1], [x - 0.06, y + hh, z0], look); b.quad([x - 0.06, y, z1], [x + 0.06, y, z1], [x + 0.06, y + hh, z1], [x - 0.06, y + hh, z1], { c: IRON }); b.box(0.05, 0.05, 1, x, y + hh - 0.2, 0.3, { c: IRON }, 'lrt'); }
  if (r() < 0.25) b.box(1.1, 0.7, 0.05, 0, KERB + 1.6, -0.28, { c: [1, 1, 1], cell: MENU }, 'f');
};

/** Half width of a passage's opening. */
const PASS = 2.45;
/** A passage: a stone arch open to a vaulted arcade that really runs back through the house, lit shops on both sides, a rib and a lantern at every bay. */
const passage = (b: Bag, h: House, g: number): void => {
  const stone: Look = { c: STONE }, X = PASS, spring = g - 1.9, N = 8, top = g - 0.5, Z = [-0.3, -2.6, -4.9, -7.2, -9.5];
  const arc = (i: number, x = X, rise = 1.3): [number, number] => { const a = (i / N) * Math.PI; return [-Math.cos(a) * x, spring + Math.sin(a) * rise]; };
  for (let i = 0; i < N; i++) { const [x0, y0] = arc(i), [x1, y1] = arc(i + 1); b.quad([x0, y0, Z[0]], [x1, y1, Z[0]], [x1, top, Z[0]], [x0, top, Z[0]], stone); }
  b.quad([-X, KERB, Z[0]], [X, KERB, Z[0]], [X, KERB + 0.12, Z[0]], [-X, KERB + 0.12, Z[0]], stone); // a step up from the pavement
  for (let j = 0; j < 4; j++) { const z0 = Z[j], z1 = Z[j + 1], m = (z0 + z1) / 2, k = 0.2 + j * 0.07, wall: Look = { c: hex(0xb98a58), glow: k }, a = 0.85, y0 = KERB + 0.5, y1 = KERB + 2.35;
    b.quad([-X, KERB + 0.12, z0], [X, KERB + 0.12, z0], [X, KERB + 0.12, z1], [-X, KERB + 0.12, z1], { c: hex(0xa08a70), glow: k * 0.9 });
    for (const e of [-1, 1]) { const side = (y: number, t: number, w: number, o: number, l: Look): void => { const x = e * (X - o), n = m - e * w, f = m + e * w; b.quad([x, y, n], [x, y, f], [x, t, f], [x, t, n], l); }; // left wall faces right, right wall faces left
      side(KERB, spring, (z0 - z1) / 2, 0, wall); side(y0 - 0.08, y1 + 0.4, a + 0.08, 0.02, { c: hex(0x2c1a10), glow: 0.5 }); side(y0, y1, a, 0.04, { c: [1, 1, 1], cell: ROOM[(h.i + j + (e > 0 ? 1 : 0)) % 3], glow: 0.75 }); }
    for (let i = 0; i < N; i++) { const [p, q] = arc(i), [u, v] = arc(i + 1); b.quad([p, q, z0], [u, v, z0], [u, v, z1], [p, q, z1], { c: hex(0xd8b483), glow: k * (0.8 + 0.5 * Math.sin(((i + 0.5) / N) * Math.PI)) }); }
    if (j) { const rib: Look = { c: STONE, glow: k * 0.8 }; for (const e of [-1, 1]) b.box(0.2, spring - KERB, 0.24, e * (X - 0.1), (spring + KERB) / 2, z0, rib, 'lrf'); for (let i = 0; i < N; i++) { const [p, q] = arc(i), [u, v] = arc(i + 1), [r, s] = arc(i, X - 0.2, 1.1), [t, w] = arc(i + 1, X - 0.2, 1.1); b.quad([r, s, z0 + 0.1], [t, w, z0 + 0.1], [u, v, z0 + 0.1], [p, q, z0 + 0.1], rib); } }
    b.box(0.03, 0.7, 0.03, 0, spring + 0.9, m, { c: IRON }, 'lrf'); b.box(0.26, 0.36, 0.26, 0, spring + 0.4, m, { c: hex(0xffd690), glow: 1.7 }, 'lrfb'); }
  // The far end: a glazed wall with the next street's light behind it
  b.quad([-X, KERB, Z[4]], [X, KERB, Z[4]], [X, g, Z[4]], [-X, g, Z[4]], { c: hex(0x6a4a2e), glow: 0.5 });
  for (const x of [-1.45, 0, 1.45]) b.quad([x - 0.6, KERB + 0.1, Z[4] + 0.03], [x + 0.6, KERB + 0.1, Z[4] + 0.03], [x + 0.6, spring + 0.4, Z[4] + 0.03], [x - 0.6, spring + 0.4, Z[4] + 0.03], { c: [1, 0.8, 0.55], cell: PANE[0], glow: 0.7 });
  for (const x of [-2.75, 2.75]) { b.box(0.6, g - KERB, 0.5, x, (g + KERB) / 2, -0.15, stone, 'lrf'); b.box(0.72, 0.55, 0.62, x, KERB + 0.27, -0.12, stone, 'lrtf'); b.box(0.72, 0.16, 0.62, x, spring, -0.12, stone, 'lrtbf'); }
  b.box(6.1, 0.55, 0.35, 0, g - 0.25, -0.1, stone, 'tbf');
  const k = PASAJ[h.i % 2]; b.quad([-2, g + 0.08, 0.18], [2, g + 0.08, 0.18], [2, g + 1.08, 0.18], [-2, g + 1.08, 0.18], { c: [1, 0.92, 0.8], cell: k, glow: 1.1 });
};

/** Plan of an early-modern block seen from above: both front corners rounded. Left to right, x and z (z toward the street). */
const round = (w: number, back: number, R: number): [number, number][] => { const out: [number, number][] = [[-w, -back]]; for (let i = 0; i <= 3; i++) { const a = (i / 6) * Math.PI; out.push([-w + R - Math.cos(a) * R, -R + Math.sin(a) * R]); } for (let i = 0; i <= 3; i++) { const a = (i / 6) * Math.PI; out.push([w - R + Math.sin(a) * R, -R + Math.cos(a) * R]); } out.push([w, -back]); return out; };
/** A wall round a plan, from y0 to y1. */
export const ring = (b: Bag, P: [number, number][], y0: number, y1: number, k: Look, uv?: readonly [number, number, number, number]): void => { for (let i = 1; i < P.length; i++) { const [a, c] = [P[i - 1], P[i]]; b.quad([a[0], y0, a[1]], [c[0], y0, c[1]], [c[0], y1, c[1]], [a[0], y1, a[1]], k, uv); } };
/** Shade under a ring of slab, lying just off the wall behind it. */
const under = (b: Bag, P: [number, number][], y: number, drop: number): void => { for (let i = 1; i < P.length; i++) { const [a, c] = [P[i - 1], P[i]]; b.veil(a[0], c[0], y, a[1] + 0.065, drop, 1, c[1] + 0.065); } };
/** The flat ring between two plans with the same points, facing up (or down). */
const shelf = (b: Bag, P: [number, number][], Q: [number, number][], y: number, k: Look, up = true): void => { for (let i = 1; i < P.length; i++) { const [a, c, d, e] = [P[i - 1], P[i], Q[i], Q[i - 1]].map(([x, z]): RGB => [x, y, z]); if (up) b.quad(e, d, c, a, k); else b.quad(a, c, d, e, k); } };
/** A flat piece on the wall between two points of a plan: u0..u1 along the segment, lifted off the wall by o. */
const pane = (b: Bag, a: [number, number], c: [number, number], u0: number, u1: number, y0: number, y1: number, k: Look, o = 0.04): void => { const dx = c[0] - a[0], dz = c[1] - a[1], l = Math.hypot(dx, dz) || 1, nx = -dz / l, nz = dx / l, p = (u: number, y: number): RGB => [a[0] + dx * u + nx * o, y, a[1] + dz * u + nz * o]; b.quad(p(u0, y0), p(u1, y0), p(u1, y1), p(u0, y1), k); };

/** Nisantasi's renders: white, ivory and pale grey, kept clean. */
const WHITE = [0xf2efe8, 0xe8e4da, 0xdcdcd8, 0xefe6d6, 0xe2ddd2].map(hex);
const CREAM = [0xd9cbb0, 0xb9aa98, 0xe6e0d4, 0xc3a27c, 0xd2c0a8, 0x9ea598, 0xb88e7c, 0xa9adb4].map(hex);
/** Paint of the later flats: pale yellow, salmon, sage, a washed blue, beige, off-white, ochre, a dusty pink. */
const PAINT = [0xd8c48e, 0xc8957a, 0xaebb98, 0x9eadb8, 0xd0c2a4, 0xdcd5c6, 0xc49c62, 0xc0a0a0, 0xe6e1d3, 0x9cb8a4, 0xd9a888, 0xb3aea6, 0xe0bf6a, 0x8ea6bc].map(hex);
/** Second colours of the flats: white trim, a grey or a darker band of the same paint; the ground floor in grey stone cladding or the paint darkened. */
const TRIM = hex(0xe9e5dc), CLAD = hex(0x7a756c);
/** A balcony glazed in by its owner: a painted panel to the rail, aluminium frames, glass to the slab above and a roof of its own, lit or dark behind. */
const glazed = (b: Bag, x: number, half: number, y: number, fl: number, paint: RGB, up: number, lit: boolean, r: () => number): void => {
  const z = 0.6, y1 = y + 0.9, y2 = y + fl - 0.2, frame: Look = { c: hex(0xb9bcbe), glow: up + 0.05, gloss: 0.5 }, panel: Look = { c: paint, glow: up * 1.4 }, glass: Look = lit ? { c: r() < 0.75 ? [1, 0.8, 0.56] : [0.7, 0.8, 1], cell: PANE[0], glow: 0.25 + r() * 0.45 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.95 };
  b.quad([x - half, y, z], [x + half, y, z], [x + half, y1, z], [x - half, y1, z], panel); b.quad([x - half, y1, z], [x + half, y1, z], [x + half, y2, z], [x - half, y2, z], glass);
  for (const e of [-1, 1]) { const X = x + e * half, q = (a: RGB, c: RGB, d: RGB, f: RGB, k: Look): void => (e > 0 ? b.quad(a, c, d, f, k) : b.quad(c, a, f, d, k)); q([X, y, z], [X, y, 0], [X, y1, 0], [X, y1, z], panel); q([X, y1, z], [X, y1, 0], [X, y2, 0], [X, y2, z], glass); }
  b.box(half * 2 + 0.06, 0.12, z + 0.04, x, y2 + 0.06, z / 2, { ...panel, glow: up }, 'lrtfb'); b.box(half * 2, 0.05, 0.05, x, y1, z + 0.01, frame, 'tf');
  for (let k = 1; k < 3; k++) b.box(0.05, y2 - y1, 0.04, x - half + (2 * half * k) / 3, (y1 + y2) / 2, z + 0.02, frame, 'f');
};
/** Cream render over a dark stone ground floor of bright shop windows; ribbon balconies that turn the corners, lit from below. */
const block = (b: Bag, h: House, photo: Fronts): void => {
  // A quarter's flats differ from one another by a second hand of dice, so the rest of each block stays as it was: a rounded corner where the
  // street bends round it, open ribbon balconies, balconies here and there, or stacked glazed ones; paint, trim, windows and shutters
  const plain = !!b.lay.place.houses.plain, v = seeded(5 + h.i * 37), corner = plain && b.lay.curve(h.s) * h.side > 0.012 && v() < 0.55;
  const r = seeded(17 + h.i * 71), w = h.w / 2 - 0.05, R = plain ? (corner ? 2.2 + r() * 1.3 : 0 * r()) : 0.9 + r() * 1.8, pick = Math.floor(r() * 3), style = plain ? (corner ? 0 : [0, 1, 2, 3, 3][Math.floor(v() * 5)]) : pick, wall = round(w, DEPTH, R), slab = round(w + 0.04, 0.4, R + 0.2).map(([x, z]): [number, number] => [x, z + 0.55]), inner = round(w, 0.4, R), paints = plain ? PAINT : b.lay.t.place === 'nisantasi' ? WHITE : CREAM, cream = paints[(h.i * 3 + Math.floor(r() * 3)) % paints.length], g = KERB + 4.6, fl = (3.0 + r() * 0.55) * h.tall, floors = Math.max(plain ? 3 : 1, h.floors + Math.floor(r() * 2.3) - 1), bays = Math.max(3, Math.round((h.w - 2 * R) / (1.9 + r() * 0.8)));
  const trim = plain && v() < 0.5 ? (v() < 0.6 ? TRIM : mul(cream, 0.78)) : cream, wf = plain ? 0.52 + v() * 0.22 : 0.6, wtop = plain ? 0.38 + v() * 0.3 : 0.55, blinds = plain ? v() * 0.45 : 0, clad = plain && v() < 0.35;
  b.stand(h.x, h.z, h.turn, h.s, h.d);
  // Ground floor: polished dark stone cut open for one or two shops, each with its own window, name and trade
  const front = [[wall[1], wall[2]], [wall[2], wall[3]], [wall[3], wall[4]], [wall[4], wall[5]], [wall[5], wall[6]], [wall[6], wall[7]], [wall[7], wall[8]]] as const, stone: Look = plain ? { c: clad ? CLAD : mul(cream, 0.62), cell: CONCRETE, glow: 0.2 } : { c: hex(0x2c2824), gloss: 0.7 }, F = w - R, units = F > 4.1 ? 2 : 1, U = (2 * F) / units, y1 = KERB + 3.45;
  ring(b, wall.slice(0, 5), KERB, g, stone); ring(b, wall.slice(5), KERB, g, stone); b.quad([-F, y1, 0], [F, y1, 0], [F, g, 0], [-F, g, 0], stone);
  if (plain) local(b, h, photo, F, y1, g, stone, r);
  else for (let k = 0; k < units; k++) { const n = h.i * 2 + k, t = TRADES[n % TRADES.length], x0 = -F + k * U + 0.22, x1 = x0 + U - 0.44, sw = Math.min(U * 0.72, 4), name = t.names[(n >> 3) % t.names.length], sh = (sw * 44) / 252 * (name[2] - name[0] > 0.2 ? 0.72 : 1), m = (x0 + x1) / 2;
    // Nisantasi's fronts carry no awnings: plate glass under a clean render (rebuilt Dec 31)
    for (const [a, c] of [[x0 - 0.22, x0], [x1, x1 + 0.22]]) b.quad([a, KERB, 0], [c, KERB, 0], [c, y1, 0], [a, y1, 0], stone); b.quad([m - sw / 2, g - 0.72 - sh / 2, 0.08], [m + sw / 2, g - 0.72 - sh / 2, 0.08], [m + sw / 2, g - 0.72 + sh / 2, 0.08], [m - sw / 2, g - 0.72 + sh / 2, 0.08], { c: [1, 0.92, 0.8], cell: name, glow: 1.1 });
    if (t.photo !== undefined) { photo.shop(h, t.photo, x0, x1, KERB, y1); continue; }
    // The room lies a metre behind the glass, so it slides past its frame as you drive by
    const y0 = KERB + 0.35, Z = -1, lit: Look = { c: [1, 1, 1], cell: ROOM[t.room!], glow: 1.05 }, side: Look = { c: hex(0x9a7450), glow: 0.3 }; b.quad([x0, KERB, 0], [x1, KERB, 0], [x1, y0, 0], [x0, y0, 0], stone); b.quad([x0, y0, Z], [x1, y0, Z], [x1, y1, Z], [x0, y1, Z], lit);
    b.quad([x0, y0, 0], [x1, y0, 0], [x1, y0, Z], [x0, y0, Z], { c: hex(0xb08050), glow: 0.5 }); b.quad([x0, y0, 0], [x0, y0, Z], [x0, y1, Z], [x0, y1, 0], side); b.quad([x1, y0, Z], [x1, y0, 0], [x1, y1, 0], [x1, y1, Z], side); b.quad([x0, y1, Z], [x1, y1, Z], [x1, y1, 0], [x0, y1, 0], { c: hex(0x2a1c12), glow: 0.4 });
    for (const x of [x0 + 0.03, m, x1 - 0.03]) b.quad([x - 0.03, y0, 0.01], [x + 0.03, y0, 0.01], [x + 0.03, y1, 0.01], [x - 0.03, y1, 0.01], { c: hex(0x14100c) });
    if (t.room !== 2) for (const [j, u] of [0.17, 0.33, 0.7, 0.86].entries()) { if (j === 1 && r() < 0.4) continue; const x = x0 + (x1 - x0) * u, z = -0.45 - r() * 0.25; b.quad([x - 0.43, y0, z], [x + 0.43, y0, z], [x + 0.43, y0 + 1.97, z], [x - 0.43, y0 + 1.97, z], { c: [1, 1, 1], cell: FIGURE[Math.floor(r() * 4)], glow: 0.8 }); } }
  if (!plain) for (const [a, c] of [front[1], front[5]]) { const q = ROOM[0], e = (q[2] - q[0]) * 0.14; pane(b, a, c, 0.1, 0.9, KERB + 0.35, y1, { c: [1, 1, 1], cell: [q[0] + e * 0.8, q[1], q[0] + e * 2, q[3]], glow: 0.7 }); }
  shelf(b, inner, slab, g, { c: trim }); ring(b, slab, g - 0.2, g, { c: trim, glow: 0.14 }); shelf(b, inner, slab, g - 0.2, { c: trim, glow: 0.2 }, false); under(b, inner, g - 0.2, 0.8);
  // Which end walls stand open to a square: those get a front's rows of windows; the others a small window or two from the third floor up
  const open = [-1, 1].map(e => plain && !!b.lay.lot(h.s, h.side) !== !!b.lay.lot(h.s - h.side * e * (w + 1.5), h.side)), ends: [[number, number], [number, number]][] = [[wall[0], wall[1]], [wall[8], wall[9]]];
  for (let f = 0; f < floors; f++) {
    const y = g + f * fl, up = 0.17 * Math.exp(-f * 0.5) + 0.035; // uplight from the pavement, fading with height
    // Stained render, warm near the lamps and cooling towards the roof
    const warm = Math.exp(-f * 0.55), tone: RGB = [cream[0] * (1.9 + 0.45 * warm), cream[1] * 1.9, cream[2] * (1.95 - 0.5 * warm)]; ring(b, wall, y, y + fl * 0.55, { c: tone, cell: CONCRETE, glow: up }); ring(b, wall, y + fl * 0.55, y + fl, { c: tone, cell: CONCRETE, glow: up * 0.72 });
    for (let j = 0; j < front.length; j++) { const [a, c] = front[j], n = j === 3 ? bays : j === 1 || j === 5 ? 1 : 0;
      for (let k = 0; k < n; k++) { const u0 = (k + (1 - wf) / 2) / n, u1 = (k + (1 + wf) / 2) / n, lit = r() < 0.5 && hr.lamp > 0, e = 0.13 / (Math.hypot(c[0] - a[0], c[1] - a[1]) || 1), top = y + fl - wtop; pane(b, a, c, u0 - e, u1 + e, y + 0.13, top + 0.15, { c: mul(trim, 1.12), glow: up * 1.7 }, 0.03); pane(b, a, c, u0, u1, y + 0.25, top, lit ? { c: r() < 0.8 ? [1, 0.8, 0.56] : [0.7, 0.8, 1], cell: PANE[0], glow: 0.3 + r() * 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.22, gloss: 0.9 }, 0.05);
        if (v() < blinds) pane(b, a, c, u0, u1, top - (top - y - 0.25) * (0.25 + v() * 0.6), top, { c: mul(trim, 0.8), cell: SHUTTER, glow: up * 1.2 + 0.04 }, 0.055); } } // a roller blind let down part way
    if (plain) for (const [j, [a, c]] of ends.entries()) { if (!open[j] && (f < 2 || v() < 0.45)) continue; for (const u of open[j] ? [0.18, 0.5, 0.82] : [0.3 + v() * 0.4]) { const lit = r() < 0.45 && hr.lamp > 0, hw = open[j] ? 0.07 : 0.04; pane(b, a, c, u - hw - 0.012, u + hw + 0.012, y + 0.6, y + fl - 0.45, { c: mul(trim, 1.1), glow: up * 1.5 }, 0.03); pane(b, a, c, u - hw, u + hw, y + 0.72, y + fl - 0.55, lit ? { c: [1, 0.8, 0.56], cell: PANE[0], glow: 0.3 + r() * 0.5 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.9 }, 0.05); } }
    if (style === 0) { if (f && f < floors) { shelf(b, inner, slab, y, { c: trim }); ring(b, slab, y - 0.16, y, { c: trim, glow: up }); shelf(b, inner, slab, y - 0.16, { c: trim, glow: up * 1.5 }, false); under(b, inner, y - 0.16, 0.9); }
      ring(b, slab, y, y + 0.95, { c: [1, 1, 1], cell: RAIL }, [0, 0, 1, 1]); continue; }
    // otherwise a string course, and balconies on their own: under every other bay, or one long one in the middle floor
    ring(b, round(w + 0.06, 0.4, R + 0.06).map(([x, z]): [number, number] => [x, z + 0.04]), y - 0.1, y + 0.05, { c: trim, glow: up * 1.3 });
    const span = w - R, step = (2 * span) / bays, rail: Look = { c: [1, 1, 1], cell: RAIL };
    const cols = bays > 4 ? [1, bays - 2] : [0, bays - 1], spots: number[][] = style === 3 ? cols.map(k => [-span + step * (k + 0.5), step * 0.47]) : style === 1 ? Array.from({ length: bays }, (_, k) => k).filter(k => (k + f) % 2 === 0).map(k => [-span + step * (k + 0.5), step * 0.42]) : f % 2 === 0 ? [[0, span * 0.8]] : [[-span * 0.62, step * 0.4], [span * 0.62, step * 0.4]];
    for (const [x, half] of spots) {
      b.box(half * 2, 0.14, 0.62, x, y - 0.07, 0.31, { c: trim, glow: up * 1.4 }, 'lrtfb'); b.veil(x - half - 0.05, x + half + 0.05, y - 0.14, 0.065, 0.95);
      // Owners glaze their balconies in, one by one: a stack of them on some blocks, the odd one on the rest
      if (plain && (style === 3 ? v() < 0.82 : v() < 0.22)) { glazed(b, x, half, y, fl, mul(trim, 1.05), up, r() < 0.5 && hr.lamp > 0, r); continue; }
      b.quad([x - half, y, 0.6], [x + half, y, 0.6], [x + half, y + 0.95, 0.6], [x - half, y + 0.95, 0.6], rail); for (const e of [-1, 1]) b.quad([x + e * half, y, 0], [x + e * half, y, 0.6], [x + e * half, y + 0.95, 0.6], [x + e * half, y + 0.95, 0], rail, [0, 0, 0.3, 1]); }
  }
  // Fins between the bays on one kind of front
  if (style === 2 && !plain) for (let k = 0; k <= bays; k++) b.box(0.22, floors * fl, 0.22, -(w - R) + (2 * (w - R) * k) / bays, g + (floors * fl) / 2, 0.09, { c: cream, glow: 0.09 }, 'lrf');
  const top = g + floors * fl; if (plain) { flat(b, h, w, top, floors, fl, g, trim, r); return; } shelf(b, inner, slab, top, { c: cream }); ring(b, slab, top - 0.3, top + 0.12, { c: cream, glow: 0.07 }); shelf(b, inner, slab, top - 0.3, { c: cream, glow: 0.1 }, false);
  // Parapet; most carry a set-back top floor with its lights on, the rest a pergola of thin posts; then the flat roof
  ring(b, round(w - 0.1, DEPTH, R - 0.1), top, top + 0.7, { c: cream, glow: 0.05 });
  if (r() < 0.35) { for (let x = -w + 1.2; x <= w - 1.1; x += 1.3) { b.box(0.09, 2.1, 0.09, x, top + 1.05, -1.2, { c: IRON }, 'lrf'); b.box(0.09, 0.09, 2.6, x, top + 2.14, -2.3, { c: IRON }, 'lrb'); } b.box(h.w - 2.2, 0.1, 0.1, 0, top + 2.1, -1.2, { c: IRON }, 'fb'); for (const x of [-w + 2, w - 2]) b.box(1.2, 0.7, 0.4, x, top + 0.9, -0.8, { c: hex(0x2c4a2a), glow: 0.1 }, 'lrtf'); }
  else { const pent = round(w - 1.4, DEPTH - 1.5, 1.4).map(([x, z]): [number, number] => [x, z - 1.5]); ring(b, pent, top, top + 2.6, { c: cream, glow: 0.04 }); for (const x of [-w * 0.45, 0, w * 0.45]) b.quad([x - 0.7, top + 0.7, -1.45], [x + 0.7, top + 0.7, -1.45], [x + 0.7, top + 2.3, -1.45], [x - 0.7, top + 2.3, -1.45], { c: [1, 0.78, 0.52], cell: PANE[0], glow: r() < 0.5 ? 0.6 : 0.1 }); }
  b.quad([-w, top + 0.02, -DEPTH], [w, top + 0.02, -DEPTH], [w, top + 0.02, -1], [-w, top + 0.02, -1], { c: hex(0x1a1a1c) });
};

/** Ground floor of a block of flats: a corner shop under a painted board and a roller shutter box, then the door to the stairs with its lamp and bells. */
const local = (b: Bag, h: House, photo: Fronts, F: number, y1: number, g: number, wall: Look, r: () => number): void => {
  // Most blocks have one shop and the door to the stairs; some wide ones a row of two shops side by side, each under its own awning
  const wide = 2 * F > 7.5, row = wide && 2 * F > 9 && (h.i * 7) % 5 < 2, v = seeded(9 + h.i * 29);
  const one = (n: number, x0: number, x1: number): void => {
    const t = LOCAL[n % LOCAL.length], name = t.names[(n >> 2) % t.names.length], m = (x0 + x1) / 2;
    photo.shop(h, t.photo, x0, x1, KERB, y1); b.box(x1 - x0 + 0.2, 0.34, 0.3, m, y1 + 0.17, 0.15, { c: hex(0x8a8c8e), glow: 0.3 }, 'lrtfb');
    const cw = (name[2] - name[0]) * 2048, ch = (name[3] - name[1]) * 1024, sw = Math.min(x1 - x0 - 0.3, 4.2), sh = Math.min(0.95, (sw * ch) / cw), sy = y1 + 0.34 + 0.12 + sh / 2;
    b.quad([m - sw / 2, sy - sh / 2, 0.1], [m + sw / 2, sy - sh / 2, 0.1], [m + sw / 2, sy + sh / 2, 0.1], [m - sw / 2, sy + sh / 2, 0.1], { c: [1, 0.95, 0.88], cell: name, glow: 1.2 });
    // A folding awning out over the pavement: striped or plain canvas, a hanging edge, lit from the window below
    if (row || v() < 0.45) { const a0 = x0 + 0.05, a1 = x1 - 0.05, ya = y1 - 0.02, yb = y1 - 0.62, zz = 1.15, k = v(), cloth: Look = k < 0.5 ? { c: [1, 1, 1], cell: STRIPE[Math.floor(k * 4) % 2], glow: 0.45 } : { c: [hex(0x8a2028), hex(0x2a5a48), hex(0x2c4c72), hex(0xb07a22)][Math.floor(k * 8) % 4], glow: 0.45 };
      b.quad([a0, yb, zz], [a1, yb, zz], [a1, ya, 0.05], [a0, ya, 0.05], cloth); b.quad([a0, yb - 0.24, zz], [a1, yb - 0.24, zz], [a1, yb, zz], [a0, yb, zz], { ...cloth, sway: 0.06, hang: 'v' }, [0, 0, 1, 1]); b.quad([a1, yb, zz - 0.02], [a0, yb, zz - 0.02], [a0, ya, 0.03], [a1, ya, 0.03], { c: mul(cloth.cell ? [0.9, 0.7, 0.5] : cloth.c, 0.8), glow: 0.6 }); b.veil(x0, x1, y1 - 0.3, 0.07, 1.2); }
    // Crates of fruit and a stand of bottles under the board when the grocer is open
    if (t.photo === 2 || t.photo === 6) for (let i = 0; i < 3 && x0 + 0.5 + i * 0.68 < x1 - 0.3; i++) { b.box(0.62, 0.3, 0.45, x0 + 0.5 + i * 0.68, KERB + 0.55, 0.45, { c: [1, 1, 1], cell: CRATE, glow: 0.55 }, 'lrtf'); b.box(0.66, 0.5, 0.4, x0 + 0.5 + i * 0.68, KERB + 0.25, 0.45, { c: hex(0x3a3630), glow: 0.3 }, 'lrf'); }
  };
  if (row) { one(h.i, -F + 0.25, -0.15); one(h.i + 3, 0.15, F - 0.25); b.box(0.3, y1 - KERB, 0.06, 0, (y1 + KERB) / 2, 0.02, wall, 'f'); return; }
  one(h.i, -F + 0.25, wide ? F - 2.4 : F - 0.25);
  if (!wide) return;
  // The door: glazed, lit hall behind it, a slab over it and a lamp
  const d0 = F - 2.05, d1 = F - 0.55, dy = KERB + 2.35; h.door = h.s - h.side * ((d0 + d1) / 2); b.quad([d0, KERB, -0.25], [d1, KERB, -0.25], [d1, dy, -0.25], [d0, dy, -0.25], { c: [1, 0.86, 0.62], cell: PANE[0], glow: hr.lamp ? 0.75 : 0.3 });
  for (const x of [d0, d1]) b.box(0.08, dy - KERB, 0.3, x, (dy + KERB) / 2, -0.12, { c: hex(0x2a2826) }, 'lrf'); b.box(0.08, 0.08, 0.3, (d0 + d1) / 2, (dy + KERB) / 2, -0.2, { c: hex(0x2a2826) }, 'f');
  b.box(d1 - d0 + 0.8, 0.12, 0.85, (d0 + d1) / 2, dy + 0.4, 0.42, { ...wall, glow: 0.35 }, 'lrtfb'); b.box(0.22, 0.14, 0.12, (d0 + d1) / 2, dy + 0.22, 0.06, { c: [1, 0.85, 0.6], glow: 3 }, 'lrfb');
  b.quad([d1 + 0.12, KERB + 1.2, 0.03], [d1 + 0.36, KERB + 1.2, 0.03], [d1 + 0.36, KERB + 1.62, 0.03], [d1 + 0.12, KERB + 1.62, 0.03], { c: hex(0xb8b0a0), glow: 0.4 });
  if (r() < 0.6) b.quad([d0 - 0.3, KERB + 2.6, 0.02], [d0 - 0.05, KERB + 2.6, 0.02], [d0 - 0.05, KERB + 2.9, 0.02], [d0 - 0.3, KERB + 2.9, 0.02], { c: hex(0x2a4ea0), glow: 0.5 });
};
/** Top of a block of flats: a plain cornice, a hipped roof of tiles, a chimney or two, and what hangs off the front: air conditioners, a dish, a few plants. */
const flat = (b: Bag, h: House, w: number, top: number, floors: number, fl: number, g: number, cream: RGB, r: () => number): void => {
  b.box(h.w + 0.3, 0.32, 0.7, 0, top + 0.1, 0.05, { c: mul(cream, 1.1), glow: 0.07 }, 'lrtfb');
  const e = top + 0.26, p = 2.2 + r() * 1.2, x = w + 0.35, z0 = 0.4, z1 = -DEPTH - 0.3, X = Math.max(0.5, w - (DEPTH * 0.5)), zm0 = -DEPTH * 0.5 + 0.5, zm1 = zm0 - 0.4, look: Look = { c: hex(0xc87a5a), cell: TILES, glow: 0.09 };
  b.quad([-x, e, z0], [x, e, z0], [X, e + p, zm0], [-X, e + p, zm0], look); b.quad([x, e, z1], [-x, e, z1], [-X, e + p, zm1], [X, e + p, zm1], look);
  b.quad([-x, e, z1], [-x, e, z0], [-X, e + p, zm0], [-X, e + p, zm1], look); b.quad([x, e, z0], [x, e, z1], [X, e + p, zm1], [X, e + p, zm0], look); b.quad([-X, e + p, zm0], [X, e + p, zm0], [X, e + p, zm1], [-X, e + p, zm1], look);
  for (let k = r() < 0.5 ? 2 : 1, cx = w * 0.5 - r() * w; k > 0; k--, cx -= w * 0.7) { b.box(0.5, 1.4, 0.5, cx, e + p * 0.6 + 0.4, -3.2, { c: mul(cream, 0.8), glow: 0.09 }, 'lrtf'); b.box(0.62, 0.1, 0.62, cx, e + p * 0.6 + 1.1, -3.2, { c: hex(0x6a645c), glow: 0.08 }, 'lrtf'); }
  const fx = (k: number): number => -w + 1 + ((2 * w - 2) * ((k * 0.37 + h.seed) % 1));
  for (let f = 0; f < floors; f++) { const y = g + f * fl; if (r() < 0.45) b.box(0.78, 0.52, 0.3, fx(f + 1), y + fl * 0.62, 0.16, { c: hex(0xc8c8c2), glow: 0.16 }, 'lrtfb'); if (r() < 0.12) dish(b, fx(f + 3), y + fl * 0.55); }
};
/** Balat's paint: oxblood, ochre, teal, rose, yellow, a strong blue, olive green, burnt orange, lilac, cream. Old brick and weathered boards stand among them. */
const STRONG = [0xa8322a, 0xcc9233, 0x2f7f7a, 0xd98c93, 0xe2bd45, 0x3f6f9e, 0x6f9a52, 0xd36d3b, 0x9c80ae, 0xe3d6b8, 0xb84a3a, 0x3a8a8c].map(hex);
const FRAME = [0xf0ebe0, 0xe8dcc0, 0x2a2622, 0xf4f0e8].map(hex), LEAF = [0x2c4a32, 0x5a3a22, 0x1f5a5c, 0x2a4060, 0x7a2420, 0x6a6a66, 0x3c5a2a].map(hex);
/** Balat's doors: painted as strongly as its walls. */
const DOOR = [0xc8362a, 0xe8b020, 0x1f8f88, 0x2c62a8, 0xb82c50, 0x3c8a3a].map(hex);
/** Who keeps which trade on the ground floor: a café, the antique dealer, a bakery, a tea house, a corner shop; signs from the atlas. */
const BALAT_SHOP: { sign: Cell; room?: number; blade?: number }[] = [{ sign: SIGN[1], blade: 1 }, { sign: SIGN[12], room: 2 }, { sign: SIGN[8] }, { sign: SIGN[6], blade: 4 }, { sign: SIGN[14] }, { sign: SIGN[12], room: 0 }, { sign: SIGN[1], room: 1 }];

/** A Balat row house, built whole: a stone footing that steps with the hill, a ground floor of shop or door, upper floors in strong paint
 *  with shuttered windows, a bay window (cumba) on wooden corbels over the lane, deep eaves and a tiled roof. */
const cumba = (b: Bag, h: House): void => {
  const lay = b.lay, r = seeded(23 + h.i * 89), w = h.w / 2, climb = Math.round((lay.place.houses.cumba!.climb(h.s, h.side) + (r() - 0.5) * 0.25) * 6) / 6, y0 = KERB + Math.max(0, climb);
  const kindDie = r(), brick = kindDie < 0.14, board = !brick && kindDie < 0.27, paint = STRONG[(h.i * 5 + Math.floor(r() * 3)) % STRONG.length], trim = FRAME[Math.floor(r() * (brick ? 2 : 4)) % FRAME.length], leaf = LEAF[(h.i + Math.floor(r() * 3)) % LEAF.length];
  const g = (climb > 0.5 ? 3.0 : 3.5) * h.tall, fl = (2.75 + r() * 0.35) * h.tall, up = Math.max(1, h.floors - 1), yb = y0 + g, top = yb + up * fl; h.top = top;
  const wallLook: Look = brick ? { c: [1.05, 1, 0.95], cell: BRICK } : board ? { c: mul(paint, 1.1), cell: BOARD } : { c: mul(paint, 0.92) }; // the concrete picture, stretched over a floor, striped the paint
  const stone: Look = { c: hex(0x9a907e), cell: CONCRETE }, dark: Look = { c: hex(0x14110e) }, trimK: Look = { c: trim }, wood: Look = { c: hex(0x4a3020) };
  b.stand(h.x, h.z, h.turn, h.s, h.d);
  const F = (x0: number, x1: number, y1: number, y2: number, z: number, k: Look): void => { if (k.cell !== BRICK) { b.quad([x0, y1, z], [x1, y1, z], [x1, y2, z], [x0, y2, z], k); return; }
    // brick keeps its size: one cell is 1.2 by 2.4 metres of wall
    const nx = Math.max(1, Math.round((x1 - x0) / 1.2)), ny = Math.max(1, Math.round((y2 - y1) / 2.4)); for (let i = 0; i < nx; i++) for (let j = 0; j < ny; j++) { const a = x0 + ((x1 - x0) * i) / nx, c = x0 + ((x1 - x0) * (i + 1)) / nx, e = y1 + ((y2 - y1) * j) / ny, f = y1 + ((y2 - y1) * (j + 1)) / ny; b.quad([a, e, z], [c, e, z], [c, f, z], [a, f, z], k); } };
  /** A window: painted frame, glass lit or dark, a sill, and louvred shutters open beside it or closed over it. */
  const win = (x: number, y: number, ww: number, wh: number, z: number, side = true): void => {
    const lit = hr.lamp > 0 && r() < 0.46, shut = r(); F(x - ww / 2 - 0.09, x + ww / 2 + 0.09, y - 0.07, y + wh + 0.09, z + 0.015, trimK);
    F(x - ww / 2, x + ww / 2, y, y + wh, z + 0.03, lit ? { c: r() < 0.8 ? [1, 0.78, 0.5] : [0.72, 0.8, 1], cell: PANE[0], glow: 0.35 + r() * 0.6 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.16, gloss: 0.9 });
    b.box(ww + 0.32, 0.07, 0.2, x, y - 0.06, z + 0.09, trimK, 'tfb');
    const lv: Look = { c: mul(leaf, 1.6), cell: LOUVRE };
    if (shut < 0.22 && !lit) { F(x - ww / 2, x, y, y + wh, z + 0.05, lv); F(x, x + ww / 2, y, y + wh, z + 0.05, lv); }
    else if (side && shut < 0.8) for (const e of [-1, 1]) { const a = x + e * (ww / 2 + 0.11), c = a + e * ww * 0.5; F(Math.min(a, c), Math.max(a, c), y, y + wh, z + 0.03, lv); }
    if (r() < 0.22) b.quad([x - ww / 2 - 0.1, y + 0.01, z + 0.2], [x + ww / 2 + 0.1, y + 0.01, z + 0.2], [x + ww / 2 + 0.1, y + 0.45, z + 0.2], [x - ww / 2 - 0.1, y + 0.45, z + 0.2], { c: [1, 1, 1], cell: PLANT, soft: true });
  };
  // Footing of coursed stone where the lane climbs, its capping slab, and steps up to the door along the wall
  const doorX = (r() < 0.5 ? -1 : 1) * (w - 0.95);
  if (climb > 0.12) { F(-w, w, KERB, y0, 0, stone); b.box(h.w, 0.1, 0.26, 0, y0 - 0.05, 0.1, { c: hex(0xb8ae9a), cell: CONCRETE }, 'tf');
    const n = Math.max(1, Math.round(climb / 0.19)), rise = climb / n, run = Math.min(0.3, (w * 2 - 1.6) / n), dir = -Math.sign(doorX), x0 = doorX - Math.sign(doorX) * 0.55;
    for (let i = 0; i < n; i++) b.box(run + 0.02, rise * (i + 1), 0.95, x0 + dir * (n - 1 - i + 0.5) * run, KERB + (rise * (i + 1)) / 2, 0.48, { c: mul(hex(0xa89e8a), 0.85 + (i % 2) * 0.12), cell: CONCRETE }, i === 0 ? 'tfrl' : 'tf' + (dir < 0 ? 'l' : 'r'));
    if (r() < 0.5) F(-w + 0.4, -w + 1.1, KERB + 0.15, Math.min(y0 - 0.1, KERB + 0.6), 0.02, { c: hex(0x1a1612) }); }
  // Ground floor: a shop at lane level, or a house door with a lamp over it and a window behind a grille
  const shop = climb < 0.4 && r() < 0.55, stoneFloor = brick || r() < 0.4;
  F(-w, w, y0, yb, 0, stoneFloor ? { c: hex(0x8a8270), cell: CONCRETE } : { ...wallLook, c: mul(wallLook.c, 0.85) });
  if (shop) { const t = BALAT_SHOP[(h.i * 3 + Math.floor(r() * 2)) % BALAT_SHOP.length], x0 = -w + 0.35, x1 = w - 0.35, wy = y0 + 2.5;
    F(x0 - 0.06, x1 + 0.06, y0 + 0.25, wy + 0.08, 0.01, wood); const closed = hr.lamp > 0 && r() < 0.15;
    if (closed) F(x0, x1, y0 + 0.3, wy, 0.03, { c: [1.1, 1.1, 1.1], cell: SHUTTER });
    else { F(x0, x1, y0 + 0.3, wy, 0.03, t.room !== undefined || hr.lamp === 0 ? { c: [1, 1, 1], cell: ROOM[t.room ?? h.i % 3], glow: 1 } : { c: [1, 0.84, 0.6], cell: PANE[0], glow: 0.95 }); /* by day a drawn room behind glass, not a lit pane */ for (const x of [x0 + (x1 - x0) / 3, x0 + (2 * (x1 - x0)) / 3]) F(x - 0.04, x + 0.04, y0 + 0.3, wy, 0.04, wood); b.extra.push({ p: b.point(0, y0 + 1.4, 1.1), i: 3.5, c: [1, 0.66, 0.34] }); }
    const sw = Math.min(x1 - x0, 3.6), sh = sw * 0.125; F(-sw / 2, sw / 2, wy + 0.18, wy + 0.18 + sh, 0.06, { c: [1, 0.92, 0.8], cell: t.sign, glow: closed ? 0.2 : 1.05 }); b.box(sw + 0.1, sh + 0.1, 0.06, 0, wy + 0.18 + sh / 2, 0.02, dark, 'lrtb');
    if (t.blade !== undefined && r() < 0.6) { const x = w - 0.15, y = yb + 0.25, look: Look = { c: [1, 1, 1], cell: BLADE[t.blade], glow: BLADE_GLOW[t.blade] * (closed ? 0.2 : 1) }; b.quad([x + 0.05, y, 0.95], [x + 0.05, y, 0.2], [x + 0.05, y + 1.6, 0.2], [x + 0.05, y + 1.6, 0.95], look); b.quad([x - 0.05, y, 0.2], [x - 0.05, y, 0.95], [x - 0.05, y + 1.6, 0.95], [x - 0.05, y + 1.6, 0.2], look); }
    if (!closed && r() < 0.6) { const a0 = -w + 0.2, a1 = w - 0.2, ya = wy + 0.05, yz = ya - 0.55, cloth: Look = r() < 0.5 ? { c: [1, 1, 1], cell: STRIPE[h.i % 2], glow: 0.4 } : { c: [hex(0x8a2028), hex(0x2a5a48), hex(0xb07a22), hex(0x2c4c72)][h.i % 4], glow: 0.4 };
      b.quad([a0, yz, 1.05], [a1, yz, 1.05], [a1, ya, 0.05], [a0, ya, 0.05], cloth); b.quad([a0, yz - 0.22, 1.05], [a1, yz - 0.22, 1.05], [a1, yz, 1.05], [a0, yz, 1.05], { ...cloth, sway: 0.05, hang: 'v' }); b.veil(a0, a1, yz + 0.1, 0.055, 1); } }
  else { const dw = 0.55, dh = Math.min(2.3, g - 0.5), lamp = r() < 0.55 && hr.lamp > 0, dc = DOOR[(h.i * 3 + Math.floor(h.seed * 7)) % DOOR.length];
    F(doorX - dw - 0.12, doorX + dw + 0.12, y0, y0 + dh + 0.14, 0.01, trimK); F(doorX - dw, doorX + dw, y0, y0 + dh, 0.03, { c: dc }); F(doorX - 0.025, doorX + 0.025, y0, y0 + dh, 0.04, dark);
    for (const e of [-1, 1]) for (const [a, c] of [[0.12, 0.45], [0.55, 0.92]]) F(doorX + e * dw * 0.15 - (e < 0 ? dw * 0.7 : 0), doorX + e * dw * 0.15 + (e > 0 ? dw * 0.7 : 0), y0 + dh * a, y0 + dh * c, 0.045, { c: mul(dc, 0.75) });
    F(doorX - dw, doorX + dw, y0 + dh - 0.42, y0 + dh - 0.05, 0.05, lamp ? { c: [1, 0.8, 0.5], cell: PANE[0], glow: 0.8 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2 });
    if (lamp) { b.box(0.14, 0.24, 0.14, doorX, y0 + dh + 0.42, 0.28, { c: [1, 0.78, 0.48], glow: 3 }, 'lrfb'); b.box(0.04, 0.04, 0.28, doorX, y0 + dh + 0.58, 0.14, dark, 'tf'); b.extra.push({ p: b.point(doorX, y0 + dh + 0.42, 0.5), i: 1.6, c: [1, 0.7, 0.4] }); }
    const wx = doorX > 0 ? -w * 0.35 : w * 0.35; win(wx, y0 + 0.9, Math.min(1, w * 0.6), 1.4, 0, false); for (let x = wx - 0.45; x <= wx + 0.46; x += 0.15) F(x - 0.015, x + 0.015, y0 + 0.88, y0 + 2.32, 0.12, { c: hex(0x1a1a1c), gloss: 0.4 }); }
  b.box(h.w, 0.16, 0.2, 0, yb, 0.1, trimK, 'tfb');
  // Upper floors: the wall, then the bay window over the lane and windows on either side of it
  F(-w, w, yb, top, 0, wallLook);
  const D = 0.8 + r() * 0.2, cw = Math.min(w - 0.5, 1.2 + r() * 0.8), cx = (w - 0.5 - cw) * (r() < 0.5 ? -1 : 1) * (r() < 0.55 ? 0 : 1), bay = up >= 1 && h.w > 4.6, bayLook: Look = brick || board || r() < 0.3 ? { c: mul(board ? paint : STRONG[(h.i * 5 + 4) % STRONG.length], 1.05), cell: BOARD } : wallLook;
  if (bay) { const x0 = cx - cw, x1 = cx + cw, yt = top;
    F(x0, x1, yb, yt, D, bayLook); b.quad([x1, yb, D], [x1, yb, 0], [x1, yt, 0], [x1, yt, D], bayLook); b.quad([x0, yb, 0], [x0, yb, D], [x0, yt, D], [x0, yt, 0], bayLook);
    b.quad([x0, yb, 0], [x1, yb, 0], [x1, yb, D], [x0, yb, D], { c: mul(trim, 0.7) }); b.veil(x0 - 0.2, x1 + 0.2, yb, 0.056, 1.15, 0.7); b.veil(x0, x1, top, D + 0.056, 0.45); b.box(cw * 2 + 0.1, 0.12, 0.1, cx, yb + 0.06, D + 0.02, trimK, 'tfb');
    for (const x of [x0 + 0.12, cx, x1 - 0.12]) { b.tri([x + 0.05, yb, 0], [x + 0.05, yb, D * 0.92], [x + 0.05, yb - 0.85, 0], wood); b.tri([x - 0.05, yb, D * 0.92], [x - 0.05, yb, 0], [x - 0.05, yb - 0.85, 0], wood); b.quad([x - 0.05, yb - 0.85, 0.01], [x + 0.05, yb - 0.85, 0.01], [x + 0.05, yb, D * 0.92], [x - 0.05, yb, D * 0.92], wood); }
    const nw = cw * 2 > 2.7 ? 3 : 2;
    for (let f = 0; f < up; f++) { const y = yb + f * fl + 0.75, wh = Math.min(1.45, fl - 1.05); if (f) b.box(cw * 2 + 0.04, 0.1, 0.06, cx, yb + f * fl, D + 0.01, trimK, 'tf');
      for (let k = 0; k < nw; k++) win(x0 + ((k + 0.5) * cw * 2) / nw, y, Math.min(0.82, (cw * 2) / nw - 0.32), wh, D, false);
      for (const e of [-1, 1]) { const X = e > 0 ? x1 : x0, lit = hr.lamp > 0 && r() < 0.4, k: Look = lit ? { c: [1, 0.78, 0.5], cell: PANE[0], glow: 0.4 + r() * 0.4 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.16, gloss: 0.9 }, o = e * 0.02;
        if (e > 0) { b.quad([X + o, y - 0.06, D - 0.18], [X + o, y - 0.06, 0.18], [X + o, y + wh + 0.06, 0.18], [X + o, y + wh + 0.06, D - 0.18], trimK); b.quad([X + o * 2, y, D - 0.26], [X + o * 2, y, 0.26], [X + o * 2, y + wh, 0.26], [X + o * 2, y + wh, D - 0.26], k); }
        else { b.quad([X + o, y - 0.06, 0.18], [X + o, y - 0.06, D - 0.18], [X + o, y + wh + 0.06, D - 0.18], [X + o, y + wh + 0.06, 0.18], trimK); b.quad([X + o * 2, y, 0.26], [X + o * 2, y, D - 0.26], [X + o * 2, y + wh, D - 0.26], [X + o * 2, y + wh, 0.26], k); } } } }
  // Windows of the flat wall beside the bay, or across the front where there is none
  const spans: [number, number][] = bay ? [[-w, cx - cw], [cx + cw, w]] : [[-w, w]];
  for (const [a, c] of spans) { const n = Math.floor((c - a) / 1.45); if (n < 1) continue; for (let f = 0; f < up; f++) for (let k = 0; k < n; k++) win(a + ((k + 0.5) * (c - a)) / n, yb + f * fl + 0.75, 0.72, Math.min(1.45, fl - 1.05), 0, (c - a) / n > 1.7); }
  // Side walls in plain render or brick, the eaves deep over the bay, and the tiled roof with its gables
  const side: Look = { c: brick ? hex(0x9a6a58) : mul(paint, 0.62), cell: brick ? CONCRETE : undefined };
  b.quad([w, KERB, 0], [w, KERB, -DEPTH], [w, top, -DEPTH], [w, top, 0], side); b.quad([-w, KERB, -DEPTH], [-w, KERB, 0], [-w, top, 0], [-w, top, -DEPTH], side);
  const E = bay ? D + 0.35 : 0.55; h.eave = E; b.veil(-w, w, top, 0.056, 0.75); const et = top + 0.16, p = 1.3 + r() * 0.9, zr = -DEPTH * 0.45, tile: Look = { c: hex(0xffffff), cell: TILES }, ew = w + 0.06;
  b.box(ew * 2, 0.16, E, 0, top + 0.08, E / 2, { c: mul(trim, 0.95) }, 'tf'); b.quad([-ew, top, E], [ew, top, E], [ew, top, 0], [-ew, top, 0], { c: hex(0x3a2a1e) });
  b.quad([-ew, et, E], [ew, et, E], [ew, et + p, zr], [-ew, et + p, zr], tile); b.quad([ew, et, -DEPTH - 0.2], [-ew, et, -DEPTH - 0.2], [-ew, et + p, zr], [ew, et + p, zr], tile);
  b.tri([w, top, 0], [w, top, -DEPTH], [w, et + p - 0.05, zr], side); b.tri([-w, top, -DEPTH], [-w, top, 0], [-w, et + p - 0.05, zr], side);
  if (r() < 0.45) { const x = (r() - 0.5) * w; b.box(0.5, 1.3, 0.5, x, et + p * 0.6 + 0.4, zr + 1.2, { c: mul(brick ? hex(0x9a5a48) : paint, 0.75), cell: CONCRETE }, 'lrtfk'); b.box(0.64, 0.1, 0.64, x, et + p * 0.6 + 1.08, zr + 1.2, stone, 'lrtf'); }
  // A cat on the footing or the doorstep, a dish on the odd wall
  if (r() < (climb > 0.3 ? 0.2 : 0.07)) cat(b, r, (r() - 0.5) * w, climb > 0.3 ? y0 : KERB, climb > 0.3 ? 0.14 : 0.5, r() * 6);
  if (r() < 0.12) dish(b, (r() < 0.5 ? -1 : 1) * (w - 0.4), top - 1.4);
  b.extra.length = 0;
};
