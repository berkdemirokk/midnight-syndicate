/** The road tunnel of each lap (place.ts, TUNNEL): a lined vault with rows of lamps, a stone portal at both ends, and the light and dark it lays on the
 *  road. Two draws. For the eye only: the walls stand outside the ones the cars are held by. */
import * as THREE from 'three';
import { TUNNEL, type PlaceId } from '../place';
import { H, KERB, hex, type Layout, type RGB } from './kit';
import { hr, vec, type Block } from './hour';
import { HAZE, noise } from './shader';

/** Metres: half width at the foot, height of the upright wall, height of the crown, top of the portal, distance between lamps along the lap. */
const W = H + 2.6, FOOT = 3.9, CROWN = 8.4, TOP = 12.5, LAMPS = 9, STEP = 4;
/** lamp: colour of the ceiling lamps; line: of the thin line of light along the wall; wall, stone: lining and portal; brick: courses instead of enamel panels. */
interface Style { lamp: RGB; line: RGB; wall: RGB; stone: RGB; brick?: boolean; }
const S = (lamp: number, line: number, wall: number, stone: number, brick = false): Style => ({ lamp: hex(lamp), line: hex(line), wall: hex(wall), stone: hex(stone), brick });
const STYLE: Record<PlaceId, Style> = {
  coast: S(0xffb768, 0x30c8ff, 0xb8bcc0, 0x9a8f80), beyoglu: S(0xffc27a, 0xff3a30, 0xc4bcae, 0x8f867a), nisantasi: S(0xfff0d8, 0xffc060, 0xc8c4bc, 0xa8a092),
  galata: S(0xffa850, 0xffa040, 0x8a5a44, 0x9a8c78, true), bagdat: S(0xe8f0ff, 0x40e0a0, 0xc0c6c8, 0x9c9a94), yildirim: S(0xffb060, 0x40d080, 0xa89c88, 0x94897a, true),
  balat: S(0xffa04a, 0xffb050, 0x86604c, 0x8e8270, true), tokyo: S(0xe4eeff, 0xff3a90, 0xb4bcc4, 0x70747c), osaka: S(0xffd8a8, 0x38d8ff, 0xb0b4bc, 0x7c7a78),
  kyoto: S(0xffb870, 0xffa050, 0x7c4a3c, 0x86786a, true), napoli: S(0xffb45c, 0xffc060, 0xb09a78, 0xa08c70), como: S(0xffc888, 0x80d0ff, 0xa8a49a, 0x8c8a84),
  roma: S(0xffbc6c, 0xffa858, 0xc0ae90, 0xb09c80), izmir: S(0xfff0e0, 0x30c0e0, 0xc4c8c8, 0xb0a898), ankara: S(0xf4f0ff, 0xff5040, 0xb8b4b0, 0x9a9288),
  uludag: S(0xffc070, 0xffa040, 0x6e665c, 0x7a7266, true),
};

/** Half the cross-section, from the foot of the wall to the crown: [x, y, normal x, normal y], the normal looking into the tunnel. */
const PROFILE: [number, number, number, number][] = [[W, 0, -1, 0], [W, FOOT, -1, 0], ...Array.from({ length: 7 }, (_, i): [number, number, number, number] => {
  const a = ((i + 1) / 7) * Math.PI / 2, x = Math.cos(a), y = Math.sin(a), nx = x / W, ny = y / (CROWN - FOOT), l = Math.hypot(nx, ny); return [W * x, FOOT + (CROWN - FOOT) * y, -nx / l, -ny / l]; })];

/** Where a tunnel's inside is, for the paint of the cars in it: middle and half length. Far away on a road without one. */
export const tube = (lay: Layout): THREE.Vector3 => { const [a, b] = TUNNEL[lay.t.place], p = lay.t.at((a + b) / 2, 0), q = lay.t.at(a, 0); return new THREE.Vector3(p.x, p.z, Math.hypot(p.x - q.x, p.z - q.z)); };

/** What the tunnel's mass keeps the sun off. */
export const tunnelShade = (lay: Layout): Block[] => { const [a, b] = TUNNEL[lay.t.place], out: Block[] = []; if (b <= a) return out; for (let s = a + 3; s < b; s += 6) { const p = lay.t.at(s, 0); out.push({ x: p.x + Math.sin(p.h) * 3.4, z: p.z + Math.cos(p.h) * 3.4, turn: p.h, half: W + 1, deep: 6.8, high: TOP }); } return out; };

export const tunnel = (lay: Layout): THREE.Mesh[] => {
  const t = lay.t, [a, b] = TUNNEL[t.place], st = STYLE[t.place], n = Math.round((b - a) / STEP), pos: number[] = [], nor: number[] = [], at: number[] = [], idx: number[] = [];
  /** at: metres along the lap, metres across (or up the portal), kind (0 inside, 1 portal, 2 lit edge). */
  const vert = (s: number, x: number, y: number, nx: number, ny: number, nz: number, u: number, v: number, kind: number): number => { const p = t.at(s, x), c = Math.cos(p.h), q = Math.sin(p.h); pos.push(p.x, y, p.z); nor.push(nx * c + nz * q, ny, -nx * q + nz * c); at.push(u, v, kind); return pos.length / 3 - 1; };
  const quad = (i: number[]): void => { idx.push(i[0], i[1], i[2], i[0], i[2], i[3]); };
  // Inside: both halves, mirrored
  for (const e of [-1, 1]) for (let j = 1; j < PROFILE.length; j++) for (let i = 0; i < n; i++) {
    const [s0, s1] = [a + ((b - a) * i) / n, a + ((b - a) * (i + 1)) / n], P = (s: number, [x, y, nx, ny]: (typeof PROFILE)[number]): number => vert(s, e * x, y, e * nx, ny, 0, s, e * x, 0);
    quad([P(s0, PROFILE[j - 1]), P(s1, PROFILE[j - 1]), P(s1, PROFILE[j]), P(s0, PROFILE[j])]); }
  // Portals: the arch cut out of a wall that closes the gap between the last houses, a cornice, a deep reveal and a lit edge round the opening
  const side = H + lay.walk + 9;
  for (const [s, z] of [[a, 1], [b, -1]] as const) for (const e of [-1, 1]) {
    const P = (x: number, y: number, o = 0, kind = 1): number => vert(s - z * o, e * x, y, 0, 0, z, x, y, kind);
    quad([P(W, 0), P(side, 0), P(side, FOOT), P(W, FOOT)]); quad([P(W, FOOT), P(side, FOOT), P(side, TOP), P(W, TOP)]);
    for (let j = 2; j < PROFILE.length; j++) { const [x0, y0] = PROFILE[j - 1], [x1, y1] = PROFILE[j]; quad([P(x1, y1), P(x0, y0), P(x0, TOP), P(x1, TOP)]); }
    const lip = (x0: number, x1: number, y0: number, y1: number, o: number): void => { quad([P(x0, y0, o), P(x1, y0, o), P(x1, y1, o), P(x0, y1, o)]); const T = (x: number, q: number, y: number, ny: number): number => vert(s - z * q, e * x, y, 0, ny, 0, x, y, 1); quad([T(x0, 0, y1, 1), T(x1, 0, y1, 1), T(x1, o, y1, 1), T(x0, o, y1, 1)]); quad([T(x0, 0, y0, -1), T(x1, 0, y0, -1), T(x1, o, y0, -1), T(x0, o, y0, -1)]); };
    lip(0, side, TOP - 1.1, TOP - 0.5, 0.55); lip(0, side, TOP - 0.5, TOP, 0.8); lip(W + 1.4, W + 3, 0, TOP - 1.1, 0.5); lip(side - 1.6, side, 0, TOP - 1.1, 0.5);
    for (let j = 1; j < PROFILE.length; j++) { const [x0, y0] = PROFILE[j - 1], [x1, y1] = PROFILE[j], k = 1.045, up = (y: number): number => y + Math.max(0, y - FOOT) * 0.07; quad([P(x0, y0, 0.06, 2), P(x0 * k, up(y0), 0.06, 2), P(x1 * k, up(y1), 0.06, 2), P(x1, y1, 0.06, 2)]); }
  }
  // The back of it, seen over the roofs from other streets and from the lanes behind
  for (let i = 0; i < n; i += 2) { const s0 = a + ((b - a) * i) / n, s1 = a + ((b - a) * Math.min(n, i + 2)) / n, T = (s: number, x: number, y: number, nx: number, ny: number): number => vert(s, x, y, nx, ny, 0, s, y, 1);
    quad([T(s0, -W - 1, TOP - 1.2, 0, 1), T(s0, W + 1, TOP - 1.2, 0, 1), T(s1, W + 1, TOP - 1.2, 0, 1), T(s1, -W - 1, TOP - 1.2, 0, 1)]); for (const e of [-1, 1]) quad([T(s0, e * (W + 1), 0, e, 0), T(s1, e * (W + 1), 0, e, 0), T(s1, e * (W + 1), TOP - 1.2, e, 0), T(s0, e * (W + 1), TOP - 1.2, e, 0)]); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('aT', new THREE.Float32BufferAttribute(at, 3)); g.setIndex(idx); g.computeBoundingSphere();
  const f = (x: number): string => x.toFixed(3), ends = `float inside=min(vT.x-${f(a)},${f(b)}-vT.x); float day=exp(-max(inside,0.)/8.);`, sun = hr.sun, SKY = sun ? vec([hr.sky[0] + hr.ground[0], hr.sky[1] + hr.ground[1], hr.sky[2] + hr.ground[2]]) : 'vec3(.05,.05,.08)';
  const lining = new THREE.Mesh(g, new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { nz: { value: noise } },
    vertexShader: 'attribute vec3 aT; varying vec3 vT,wP,vN; void main(){ vT=aT; vN=normal; vec4 w=modelMatrix*vec4(position,1.); wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }',
    fragmentShader: `${HAZE.includes('uniform sampler2D nz') ? '' : 'uniform sampler2D nz;'} varying vec3 vT,wP,vN; ${HAZE}
      const vec3 LAMPC=${vec(st.lamp)}, LINE=${vec(st.line)};
      float joint(float v,float p,float w){ float d=abs(fract(v/p+.5)-.5)*p, f=max(fwidth(v),1e-3); return clamp((w-d)/f+.5,0.,1.)*min(1.,w*2./f); }
      void main(){ vec3 N=normalize(vN),V=normalize(cameraPosition-wP); vec4 n=texture2D(nz,vec2(vT.x*.05,wP.y*.07));
        if(vT.z>1.5){ gl_FragColor=vec4(haze(LINE*${sun && !hr.lamp ? '1.4' : '3.2'},wP),1.); return; }
        if(vT.z>.5){ float row=floor(wP.y/.62), q=vT.y>-900.?vT.x:0.; float j=max(joint(wP.y,.62,.02),joint(q+row*.55,1.3,.02));
          vec3 A=${vec(st.stone)}*(.82+.3*n.g)*(1.-.4*j)*(1.-.35*(1.-smoothstep(0.,1.6,wP.y)));
          vec3 c=A*(${sun ? `mix(${vec(hr.ground)},${vec(hr.sky)},N.y*.5+.5)*1.2+${vec(hr.col)}*max(dot(N,${vec(hr.dir)}),0.)` : `vec3(.05,.055,.09)*(1.+N.y)+LAMPC*(.55*exp(-abs(wP.y-1.)*.28)+.06)`});
          ${hr.lamp ? `c+=A*LINE*exp(-max(length(vec2(vT.x,max(vT.y-${f(FOOT)},0.)*1.6))-${f(W)},0.)*.9)*step(0.,vT.x)*.9;` : ''}
          gl_FragColor=vec4(haze(c,wP),1.); return; }
        ${ends}
        // Two rows of lamps on the haunches: a pool of light under each, dark between, the light dying towards the floor
        float x=abs(vT.y), y=wP.y, s=vT.x-${f(a)}, z=(fract(s/${f(LAMPS)})-.5)*${f(LAMPS)};
        float lx=${f(W * 0.62)}, ly=${f(FOOT + (CROWN - FOOT) * 0.785)}, near2=(x-lx)*(x-lx)+(y-ly)*(y-ly);
        float light=.16+2.6/(1.6+near2+z*z*.8)+1.1/(9.+near2*.7);
        float head=smoothstep(.34,.26,abs(x-lx))*smoothstep(1.7,1.55,abs(z))*step(5.,y);
        vec3 A=${vec(st.wall)}*(.8+.35*n.g);
        ${st.brick ? 'float row=floor(y/.14); A*=1.-.45*max(joint(y,.14,.012),joint(vT.x+row*.17,.34,.012)); A*=.8+.4*fract(sin(row*17.3+floor((vT.x+row*.17)/.34)*41.7)*437.5);' : `A*=1.-.5*max(joint(vT.x,3.,.03),joint(y,1.3,.02)*step(y,${f(FOOT + 0.4)})); A*=mix(1.,.42,step(${f(FOOT + 0.3)},y));`}
        float foot=1.-smoothstep(.95,1.05,y); A=mix(A,vec3(.045,.045,.05),foot*.85); A*=1.-.5*smoothstep(.5,.8,n.r)*(1.-smoothstep(1.,3.2,y));
        vec3 c=A*(LAMPC*light*${sun ? '1.' : '.72'}+LINE*.5*exp(-abs(y-1.25)*2.2)+${SKY}*day*${sun ? '1.1' : '.6'});
        // Lamps mirrored in the lining, drawn out along it
        vec3 R=reflect(-V,N); float fr=${st.brick ? '.05' : '.12+.6*pow(1.-clamp(dot(N,V),0.,1.),3.)'}; c+=LAMPC*fr*.8*exp(-pow((R.y-.3)*5.,2.))*(.55+.45*cos(z*.698))*step(y,${f(FOOT + 0.2)});
        c+=LINE*2.6*smoothstep(.06,.03,abs(y-1.25)); c=mix(c,LAMPC*7.,head);
        gl_FragColor=vec4(haze(c,wP),1.); }` }));
  // What it does to the road: by day the shade has to be darker than a street's, and under the lamps lie pools of their light
  const w = H + 2.5, flat: number[] = [], fa: number[] = [], fi: number[] = [], m = Math.round((b - a + 12) / 3); for (let i = 0; i <= m; i++) { const s = a - 6 + ((b - a + 12) * i) / m; for (const x of [-w, -H, H, w]) { const p = t.at(s, x); flat.push(p.x, Math.abs(x) > H ? KERB + 0.02 : 0.018, p.z); fa.push(s, x, 0); } if (i) for (let k = 0; k < 3; k++) { const o = (i - 1) * 4 + k; fi.push(o, o + 1, o + 5, o, o + 5, o + 4); } }
  const r = new THREE.BufferGeometry(); r.setAttribute('position', new THREE.Float32BufferAttribute(flat, 3)); r.setAttribute('aT', new THREE.Float32BufferAttribute(fa, 3)); r.setIndex(fi); r.computeBoundingSphere();
  const floor = new THREE.Mesh(r, new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
    vertexShader: 'attribute vec3 aT; varying vec3 vT; void main(){ vT=aT; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `varying vec3 vT; void main(){ ${ends} float in_=smoothstep(-2.,9.,inside), s=vT.x-${f(a)}, z=(fract(s/${f(LAMPS)})-.5)*${f(LAMPS)}, x=abs(vT.y)-${f(W * 0.62)}; float p=1./(1.+(x*x+z*z)*.12);
      gl_FragColor=vec4(${vec(st.lamp)}*p*${sun ? '.085' : '.05'}*in_,${sun ? '.62' : '.25'}*in_*(1.-.45*p)); }` }));
  floor.renderOrder = 0.5; return [lining, floor];
};
