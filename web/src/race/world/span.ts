/** The 1973 Bosphorus bridge at Ortaköy, built here: two steel portal towers, a slim box deck, parabolic cables, hair-thin hangers and the lamps on
 *  them. Two draws: the solid steel and concrete, and every line of light as one instanced ribbon that does its own antialiasing. */
import * as THREE from 'three';
import type { Glow } from './dress';
import { H, seeded, type Layout, type RGB } from './kit';
import { hr } from './hour';
import { bridgeMaterial, HAZE, time } from './shader';
import type { Shine } from './quay';

/** The colour show: one slow gradient along the whole bridge. p: metres from the near tower / 2600, plus 0.2. */
export const HUE = `vec3 hk(float i){ i=mod(i,8.); return i<.5?vec3(.015,.06,1.):i<1.5?vec3(.26,.012,.95):i<2.5?vec3(.85,.006,.48):i<3.5?vec3(.26,.012,.95):i<4.5?vec3(.015,.06,1.):i<5.5?vec3(.48,.56,1.):i<6.5?vec3(.26,.012,.95):vec3(1.,.008,.04); }
  vec3 hue(float p,float t){ float k=fract(p-t*.012)*8.,i=floor(k); return mix(hk(i),hk(i+1.),smoothstep(0.,1.,k-i)); }`;
const phase = (x: number): number => x / 2600 + 0.2;

/** Metres: main span, back span, tower top, deck top, lateral place of the legs and of the cables. */
const SPAN = 1074, BACK = 231, TOP = 165, DECK = 64, LEG = 19.3, CAB = 18.6, LOW = 68.5;
/** Near tower: on the water left of the mosque. The far one lands on the Asian shore, far enough round to be in the picture from the grid. */
const NEAR = [-128, -285] as const, TURN = (37 * Math.PI) / 180, UX = -Math.cos(TURN), UZ = -Math.sin(TURN);
/** x metres from the near tower towards Asia, z across the deck. */
const W = (x: number, y: number, z: number): THREE.Vector3 => new THREE.Vector3(NEAR[0] + UX * x - UZ * z, y, NEAR[1] + UZ * x + UX * z);
/** The town approach comes down on its piers, far behind the buildings. */
const deckY = (x: number): number => (x < -BACK ? Math.max(18, DECK + (x + BACK) * 0.12) : DECK);
const cableY = (x: number): number => LOW + (TOP - LOW) * ((2 * x) / SPAN - 1) ** 2;

export interface Span { steel: THREE.BufferGeometry; lines: Line[]; }
/** a to b. c: colour, or none for the gradient at x0..x1. w: width in metres, px: least width on a picture 393 high. k0, k1: brightness at a and b. u0, u1: lamps counted along it (equal: a solid line). */
interface Line { a: THREE.Vector3; b: THREE.Vector3; c?: RGB; x0?: number; x1?: number; w: number; px: number; k0: number; k1?: number; u0?: number; u1?: number; }

/** Everything of the bridge; its moving lamps, beacons and images on water and wet road go into the city's own lists. */
export const bridge = (lay: Layout, glow: Glow[], shine: Shine[]): Span => {
  const pos: number[] = [], nor: number[] = [], kind: number[] = [], lines: Line[] = [], e = new THREE.Vector3(), n = new THREE.Vector3();
  /** k: 0 tower steel, 1 deck, 2 concrete. u: metres across the face, for its seams and edges. */
  const quad = (v: THREE.Vector3[], k: number, u0 = 0, u1 = 0): void => { n.subVectors(v[1], v[0]).cross(e.subVectors(v[3], v[0])).normalize(); for (const i of [0, 1, 2, 0, 2, 3]) { pos.push(v[i].x, v[i].y, v[i].z); nor.push(n.x, n.y, n.z); kind.push(k, i === 0 || i === 3 ? u0 : u1, i === 0 || i === 3 ? u1 - u0 : u1 - u0); } };
  /** A block, tapered if the top differs: half sizes along (a) and across (c) the span at the bottom and top. */
  const block = (x: number, z: number, y0: number, y1: number, a0: number, c0: number, k: number, a1 = a0, c1 = c0): void => {
    const ring = (y: number, a: number, c: number): THREE.Vector3[] => [W(x - a, y, z - c), W(x + a, y, z - c), W(x + a, y, z + c), W(x - a, y, z + c)], lo = ring(y0, a0, c0), hi = ring(y1, a1, c1);
    for (let i = 0; i < 4; i++) { const j = (i + 1) % 4; quad([lo[i], lo[j], hi[j], hi[i]], k, 0, 2 * (i % 2 ? c0 : a0)); } quad([hi[0], hi[1], hi[2], hi[3]], k); quad([lo[0], lo[1], lo[2], lo[3]], k);
  };
  // Towers: two tapered box legs, cross beams with open air between, saddles for the cables, a railed platform and its beacon
  for (const x of [0, SPAN]) {
    block(x, 0, -3, 3.5, 9, 27, 2, 7.5, 25);
    for (const z of [-LEG, LEG]) {
      block(x, z, 3.5, TOP, 4.2, 3, 0, 2.7, 2.3); block(x, z, TOP, TOP + 0.9, 3.4, 2.9, 0); block(x, Math.sign(z) * CAB, TOP + 0.9, TOP + 2.3, 2.6, 0.9, 0, 1.3, 0.7); block(x, z + Math.sign(z) * 1.6, TOP + 0.9, TOP + 3.2, 0.5, 0.5, 2);
      glow.push({ p: W(x, TOP + 3.9, z + Math.sign(z) * 1.6), c: [5, 0.08, 0.04], size: 4.5 });
      for (const s of [-1, 1]) glow.push({ p: W(x + s * 6.5, 4.4, z), c: [0.9, 0.5, 0.8], size: 2.2 }); // the floods at the foot
    }
    for (const [y, d] of [[49, 9], [110, 5.5], [154, 7.5]] as const) block(x, 0, y, y + d, 2.3, LEG - 2.4, 0);
  }
  // Deck: an aerodynamic box, 33 wide and 3 deep, chamfered, carried on over the town on slender piers
  const P = [[-16.5, 0], [-16.5, -0.8], [-11, -3], [11, -3], [16.5, -0.8], [16.5, 0], [-16.5, 0]];
  const cuts = [-640, -(BACK + (DECK - 18) / 0.12), -330, -BACK]; for (let x = -BACK + 43; x < SPAN + 520; x += 43) cuts.push(x); cuts.sort((a, b) => a - b);
  for (let i = 1; i < cuts.length; i++) { const a = cuts[i - 1], b = cuts[i]; for (let j = 1; j < P.length; j++) quad([W(a, deckY(a) + P[j - 1][1], P[j - 1][0]), W(b, deckY(b) + P[j - 1][1], P[j - 1][0]), W(b, deckY(b) + P[j][1], P[j][0]), W(a, deckY(a) + P[j][1], P[j][0])], 1, 0, Math.hypot(P[j][0] - P[j - 1][0], P[j][1] - P[j - 1][1])); }
  const onRoad = (x: number): boolean => { const q = W(x, 0, 0); return Math.abs(lay.t.near(q.x, q.z, -1).d) < H + lay.walk + 12 && Math.hypot(q.x, q.z) < 700; };
  for (const x of [-60, -110, -165, -285, -340, -395, -450, -510, -570, -630, SPAN + 60, SPAN + 120, SPAN + 175]) if (!onRoad(x)) for (const z of [-9, 9]) block(x, z, -2, deckY(x) - 3, 1.5, 1.5, 2, 1.1, 1.1);
  // Anchorages: where the back stays go into the ground
  for (const x of [-BACK - 6, SPAN + BACK + 6]) for (const z of [-CAB, CAB]) block(x, z, -2, 24, 17, 5, 2, 8, 3.5);
  // Main cables: true parabolas, lamps every 9 m, continuous from anchorage to anchorage
  const N = 72, cable: [number, number][] = [[-BACK, 23]]; for (let i = 0; i <= N; i++) cable.push([(SPAN * i) / N, i % N ? cableY((SPAN * i) / N) : TOP + 2]); cable.push([SPAN + BACK, 23]);
  for (const z of [-CAB, CAB]) { let s = 0; for (let i = 1; i < cable.length; i++) { const [x0, y0] = cable[i - 1], [x1, y1] = cable[i], l = Math.hypot(x1 - x0, y1 - y0), a = W(x0, y0, z), b = W(x1, y1, z);
      lines.push({ a, b, x0, x1, w: 0.7, px: 0.9, k0: 0.16 }, { a, b, x0, x1, w: 0.8, px: 1.35, k0: 1.05, u0: s / 9, u1: (s + l) / 9 }); s += l; }
    // Hangers: main span only
    for (let i = 0; i < 60; i++) { const x = (SPAN * (i + 0.5)) / 60, y = cableY(x); lines.push({ a: W(x, y, z), b: W(x, DECK, z), x0: x, x1: x, w: 0.22, px: 1.05, k0: 0.28, k1: 0.8 }); }
  }
  // Along the deck: railing, one thin coloured edge line, road lamps on their posts
  for (let i = 1; i < cuts.length; i++) { const a = cuts[i - 1], b = cuts[i]; for (const z of [-16.6, 16.6]) {
    lines.push({ a: W(a, deckY(a) - 0.7, z), b: W(b, deckY(b) - 0.7, z), x0: a, x1: b, w: 0.5, px: 1.1, k0: 0.75 }, { a: W(a, deckY(a) + 1.3, z), b: W(b, deckY(b) + 1.3, z), c: [0.09, 0.1, 0.14], w: 0.15, px: 0.8, k0: 1 });
    lines.push({ a: W(a, deckY(a) + 5.6, z * 0.86), b: W(b, deckY(b) + 5.6, z * 0.86), c: [1.25, 0.68, 0.26], w: 0.9, px: 1.8, k0: 1, u0: a / 30, u1: b / 30 }); } }
  for (let x = -600; x < SPAN + 450; x += 30) for (const z of [-14.3, 14.3]) lines.push({ a: W(x + 15, deckY(x), z), b: W(x + 15, deckY(x) + 5.6, z), c: [0.1, 0.075, 0.05], w: 0.18, px: 0.7, k0: 1 });
  // Traffic on the deck: head lamps one way, tail lamps the other
  const r = seeded(31), run = SPAN + 2 * BACK; for (let i = 0; i < 90; i++) { const f = i % 2 === 0, from = f ? -BACK : SPAN + BACK, to = f ? run : -run;
    glow.push({ p: W(from, DECK + 1, f ? -8 - (i % 3) * 3 : 8 + (i % 3) * 3), c: f ? [2.6, 2.3, 1.9] : [2.4, 0.09, 0.04], size: 1.6, mv: [UX * to, 0, UZ * to, 0.008 + r() * 0.003], fx: [0, r()] }); }
  // Images on the water: tall columns under the towers, a broken row under deck and cables; and a hint of them on the wet road
  for (const x of [0, SPAN]) for (const z of [-LEG, LEG]) shine.push({ p: W(x, 30, z), c: [0.75, 0.75, 0.75], show: phase(x), k: 2.6 }, { p: W(x, 120, z), c: [0.6, 0.6, 0.6], show: phase(x), k: 2 });
  for (let x = 25, i = 0; x < SPAN; x += 27, i++) shine.push(i % 3 ? { p: W(x, DECK, 0), c: [0.32, 0.32, 0.32], show: phase(x), k: 0.9 } : { p: W(x, DECK + 5, 12), c: [0.3, 0.18, 0.08], k: 0.7 });
  for (let x = 45; x < SPAN; x += 90) shine.push({ p: W(x, cableY(x), -CAB), c: [0.4, 0.4, 0.4], show: phase(x), k: 1.2 });
  for (let x = -200; x <= 500; x += 70) shine.push({ p: W(x, x < 0 ? DECK : cableY(x), 0), c: [0.13, 0.13, 0.13], show: phase(x), k: 2, road: true });
  const steel = new THREE.BufferGeometry(); steel.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); steel.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); steel.setAttribute('aK', new THREE.Float32BufferAttribute(kind, 3)); steel.computeBoundingSphere();
  return { steel, lines };
};

/** Ribbons laid out in pixels: at least px wide, edges faded over one pixel, lamps as round dots that run together into an even line far off. */
const ribbons = (lines: Line[]): THREE.Mesh => {
  const g = new THREE.InstancedBufferGeometry(), at = (n: string, size: number, f: (s: Line) => readonly number[]): void => { g.setAttribute(n, new THREE.InstancedBufferAttribute(new Float32Array(lines.flatMap(f)), size)); };
  g.setAttribute('position', new THREE.Float32BufferAttribute([-1, 0, 0, 1, 0, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = lines.length;
  at('aA', 3, l => l.a.toArray()); at('aB', 3, l => l.b.toArray()); at('aC', 3, l => l.c ?? [-1, 0, 0]); at('aS', 4, l => [phase(l.x0 ?? 0), phase(l.x1 ?? 0), l.w, l.px]); at('aI', 4, l => [l.k0, l.k1 ?? l.k0, l.u0 ?? 0, l.u1 ?? 0]);
  const res = { value: new THREE.Vector2(1, 1) }, day = !!hr.sun; // by day the same ribbons are dark steel over the sky; only at sunset do some lamps burn
  const m = new THREE.ShaderMaterial({
    uniforms: { uT: time, uRes: res, nz: bridgeMaterial().uniforms.nz }, transparent: true, depthWrite: false, blending: day ? THREE.NormalBlending : THREE.AdditiveBlending, side: THREE.DoubleSide,
    vertexShader: `attribute vec3 aA,aB,aC; attribute vec4 aS,aI; uniform float uT; uniform vec2 uRes; varying vec3 vC,wP; varying float vU,vX,vH,vL; ${HUE}
      void main(){ mat4 vp=projectionMatrix*viewMatrix; vec4 a=vp*vec4(aA,1.), b=vp*vec4(aB,1.), a0=a, b0=b; float t=position.y;
        if(a0.w<1.&&b0.w>1.) a=mix(a0,b0,(1.-a0.w)/(b0.w-a0.w)); if(b0.w<1.&&a0.w>1.) b=mix(b0,a0,(1.-b0.w)/(a0.w-b0.w));
        vec4 p=mix(a,b,t); wP=mix(aA,aB,t); vec2 d=(b.xy/b.w-a.xy/a.w)*uRes; d=dot(d,d)>1e-8?normalize(d):vec2(0.,1.); vec2 side=vec2(-d.y,d.x);
        float dist=distance(cameraPosition,wP), real=aS.z*uRes.y*.5*projectionMatrix[1][1]/max(p.w,1.), px=max(real,aS.w*uRes.y/393.);
        vH=px*.5; vX=position.x*(vH+1.); vU=mix(aI.z,aI.w,t); vL=aI.w-aI.z;
        vec3 c=aC.x<0.?hue(mix(aS.x,aS.y,t),uT):aC; if(aC.x<0.&&aI.w>aI.z) c=mix(c,vec3(.8,.8,.95),.3);
        vC=c*mix(aI.x,aI.y,t)*(.6+.4*min(1.,real/px*2.))*exp(-dist*.00038);
        gl_Position=p; gl_Position.xy+=side*vX*2./uRes*p.w; if(a0.w<1.&&b0.w<1.) gl_Position=vec4(2.,2.,2.,1.); }`,
    fragmentShader: `${day ? HAZE : ''} varying vec3 vC,wP; varying float vU,vX,vH,vL;
      void main(){ float a=clamp(vH+.5-abs(vX),0.,1.);
        if(vL>0.){ float per=1./max(fwidth(vU),1e-4), q=(fract(vU)-.5)*per, dotA=clamp(vH+.5-length(vec2(q,vX)),0.,1.); a=mix(a*min(1.,2.*vH/per), dotA, smoothstep(2.,3.5,per/(vH+.5))); }
        ${day ? `gl_FragColor=vec4(haze(vec3(.16,.17,.19),wP)+vC*${hr.lamp.toFixed(2)},a*.9);` : 'gl_FragColor=vec4(vC*a,1.);'} }`,
  });
  const s = new THREE.Mesh(g, m); s.frustumCulled = false; s.renderOrder = 1; s.onBeforeRender = r => { const t = r.getRenderTarget(); if (t) res.value.set(t.width, t.height); else r.getDrawingBufferSize(res.value); m.uniformsNeedUpdate = true; }; return s;
};

export const span = ({ steel, lines }: Span): THREE.Mesh => { const s = new THREE.Mesh(steel, bridgeMaterial()); s.add(ribbons(lines)); return s; };
