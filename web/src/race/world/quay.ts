/** The square on the water by the mosque: food stalls with lit signs, tables, strings of lamps, fishing boats. And the long broken streaks far lights lay on the Bosphorus. */
import * as THREE from 'three';
import { CONCRETE, STALL, STRIPE } from './atlas';
import { boat, cafe, type Glow } from './dress';
import type { Spot, Wisp } from './life';
import { Bag, H, KERB, hex, mul, seeded, type Layout, type Look, type RGB } from './kit';
import { noise, time } from './shader';
import { HUE } from './span';

/** Distances along the lap the square covers; the quay's rails and moored boats leave it free. */
/** The square on the water: its stretch of the quay. The Bosphorus shore is short since the climb to the bridge, so it stands earlier there. */
export const square = (lay: Layout): readonly [number, number] => (lay.t.place === 'coast' ? [236, 324] : [436, 524]);

export const quaySquare = (lay: Layout, glow: Glow[], spots: Spot[], wisps: Wisp[]): Bag => {
  const b = new Bag(lay), r = seeded(612), edge = -(H + lay.walk + 0.4), far = edge - 13, [from, to] = square(lay);
  const P = (s: number, d: number, y: number): RGB => { const p = lay.t.at(s, d); return [p.x, y, p.z]; };
  const light = (p: RGB, i: number, c: RGB): void => { b.extra.push({ p: new THREE.Vector3(...p), i, c }); };
  for (let s = from + 6; s < to; s += 12) light(P(s, edge - 7, 3.2), 22, [1, 0.62, 0.28]);
  for (let s = from; s < to - 0.1; s += 8) { b.origin(s, edge - 6);
    for (let j = 0; j < 4; j++) { const a = edge - (13 * j) / 4, c = edge - (13 * (j + 1)) / 4; b.quad(P(s + 8, a, KERB + 0.04), P(s, a, KERB + 0.04), P(s, c, KERB + 0.04), P(s + 8, c, KERB + 0.04), { c: mul(hex(0x948a7c), ((s - from) / 8 + j) % 2 ? 1 : 0.8), cell: CONCRETE, gloss: 0.05, soft: true }, [0, 0, 1, 1], [[0, 1, 0], [0, 1, 0], [0, 1, 0], [0, 1, 0]]); }
    for (const y of [0.55, 1.05]) b.quad(P(s, far + 0.1, y - 0.03), P(s + 8, far + 0.1, y - 0.03), P(s + 8, far + 0.1, y + 0.03), P(s, far + 0.1, y + 0.03), { c: hex(0x4a5058), gloss: 0.6 });
    for (let k = 0; k < 8; k += 2) { b.at(s + k, far + 0.1); b.box(0.07, 1.05, 0.07, 0, KERB + 0.52, 0, { c: hex(0x30343a), gloss: 0.5 }, 'lrfk'); } b.origin(s, edge - 6);
    b.quad(P(s, far, -1.8), P(s + 8, far, -1.8), P(s + 8, far, KERB + 0.04), P(s, far, KERB + 0.04), { c: hex(0x4a463e), cell: CONCRETE }); }
  // Stalls, turned a little towards the traffic coming up so the signs can be read
  STALL.forEach((cell, i) => { const s = from + 8 + i * 13.5, d = edge - 8.5 - (i % 2) * 1.2, wood: Look = { c: hex([0x8a2028, 0x1f4a5c, 0x6a4a28, 0x2c5a40, 0x7a3a18, 0x23304a][i]) };
    b.at(s, d, 0, Math.PI / 2 - 0.75); light(b.point(0, 2.1, 0.6).toArray(), 3.2, [1, 0.7, 0.36]);
    b.box(3, 1.05, 1.3, 0, KERB + 0.52, 0, wood, 'lrf'); b.box(3.2, 0.09, 1.5, 0, KERB + 1.09, 0, { c: hex(0xc8b89a) }, 'lrtf');
    b.box(2.9, 1.5, 0.1, 0, KERB + 1.85, -0.7, { c: [1, 0.66, 0.34], glow: 0.55 }, 'f'); // the lit back wall the vendor stands against
    for (let k = 0; k < 7; k++) { const x = -1.2 + k * 0.4, h = 0.14 + r() * 0.22; b.box(0.24, h, 0.24, x, KERB + 1.14 + h / 2, 0.2, { c: hex([0xd8a040, 0xb03028, 0x6a8a30, 0xe0d0a8][k % 4]), glow: 0.75 }, 'lrtf'); }
    for (const x of [-1.5, 1.5]) for (const z of [-0.65, 0.65]) b.box(0.07, 2.7, 0.07, x, KERB + 1.35, z, { c: hex(0x1d2024) }, 'lrfk');
    b.quad([-1.75, KERB + 2.45, 1.25], [1.75, KERB + 2.45, 1.25], [1.6, KERB + 2.9, -0.7], [-1.6, KERB + 2.9, -0.7], { c: [1.1, 1, 0.9], cell: STRIPE[i % 2], glow: 0.3 }, [0, 0, 1, 1]);
    b.box(3.3, 0.55, 0.08, 0, KERB + 3.1, 0.1, { c: hex(0x14110d), glow: 0.4 }, 'lrfkt'); b.quad([-1.6, KERB + 2.86, 0.16], [1.6, KERB + 2.86, 0.16], [1.6, KERB + 3.36, 0.16], [-1.6, KERB + 3.36, 0.16], { c: [1, 0.95, 0.85], cell, glow: 1.7 });
    for (let x = -1.6; x <= 1.61; x += 0.4) glow.push({ p: b.point(x, KERB + 2.38, 1.27), c: [2.2, 1.4, 0.65], size: 0.34 });
    glow.push({ p: b.point(0, KERB + 2.1, 0.5), c: [1.2, 0.75, 0.35], size: 2.6 }); if (i < 3) wisps.push({ p: b.point(0.9, KERB + 1.35, 0.3), kind: 'steam' });
    const v = b.point(0.2, 0, -0.35), c = b.point(-0.4, 0, 1.55), at = (p: THREE.Vector3): { s: number; d: number } => { const n = lay.t.near(p.x, p.z, -1, { i: 0, s: 0, d: 0, tx: 0, tz: 0 }); return { s: n.s, d: n.d }; };
    spots.push({ ...at(v), rot: Math.PI / 2 - 0.75 + Math.PI, pose: 'stand', seed: r(), y: 0.04 }, { ...at(c), rot: Math.PI / 2 - 0.75, pose: 'stand', seed: r(), y: 0.04 }); });
  // Tables under umbrellas along the pavement, people sitting at them
  for (let s = from + 3, i = 0; s < to - 3; s += 6.5, i++) { const d = edge - 2.4 - (i % 3) * 0.7; b.at(s, d); cafe(b, r, true, i % 3 !== 1); for (let k = 0; k < 2; k++) if (r() < 0.7) spots.push({ s: s - (k ? -0.78 : 0.78), d, rot: k ? Math.PI / 2 : -Math.PI / 2, pose: 'sit', seed: r() }); glow.push({ p: b.point(0, KERB + 0.9, 0), c: [1.3, 0.8, 0.4], size: 0.7 }); }
  // Strings of lamps zig-zag over the square between slim poles
  for (let s = from + 1, i = 0; s < to - 1; s += 11, i++) { const a = P(s, i % 2 ? edge - 0.3 : far + 0.3, 4.4), c = P(Math.min(to, s + 11), i % 2 ? far + 0.3 : edge - 0.3, 4.4);
    b.origin(s, edge - 6); b.tube([[a[0], 0.2, a[2]], a], 0.045, 4, { c: hex(0x1d2024) });
    for (let k = 1; k < 26; k++) { const f = k / 26; glow.push({ p: new THREE.Vector3(a[0] + (c[0] - a[0]) * f, 4.4 - 0.9 * 4 * f * (1 - f), a[2] + (c[2] - a[2]) * f), c: [2.4, 1.55, 0.7], size: 0.36 }); } }
  for (let s = from + 2, k = 0; s < to; s += 7.5, k++) { b.at(s, far - 1.6 - (k % 2) * 2.6, -1.45, k % 3 ? 0.12 : -0.3); boat(b, k, true); if (k % 2 === 0) { b.tube([[0, 0.4, -0.6], [0, 2.6, -0.6]], 0.03, 4, { c: hex(0x8a8272) }); glow.push({ p: b.point(0, 2.65, -0.6), c: [2.6, 1.7, 0.8], size: 1.1 }); } }
  return b;
};

/** A light over the water: its place, colour, and for the bridge's lights the place in the colour show (see HUE). */
export interface Shine { p: THREE.Vector3; c: RGB; show?: number; k?: number; /** on the wet road instead of the sea */ road?: boolean; }
const SEA = -1.7;
/**
 * Where a lamp's image lies on rippled water: at the mirror point between lens and lamp, drawn out towards the viewer. One instanced draw, worked out
 * on the graphics card from the camera, so it costs nothing per frame here. The quay and the land stand above it and hide it.
 */
export const streaks = (lights: Shine[]): THREE.Mesh => {
  const g = new THREE.InstancedBufferGeometry(), at = (n: string, size: number, f: (l: Shine) => number[]): void => { g.setAttribute(n, new THREE.InstancedBufferAttribute(new Float32Array(lights.flatMap(f)), size)); };
  g.setAttribute('position', new THREE.Float32BufferAttribute([-1, 0, 0, 1, 0, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = lights.length;
  at('aL', 3, l => [l.p.x, l.p.y, l.p.z]); at('aC', 3, l => [...l.c]); at('aS', 3, l => [l.show ?? -10, l.k ?? 1, l.road ? 0.025 : SEA + 0.03]);
  const m = new THREE.ShaderMaterial({
    uniforms: { nz: { value: noise }, uT: time }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
    vertexShader: `attribute vec3 aL,aC; attribute vec3 aS; uniform float uT; varying vec2 vU; varying vec3 vC; varying vec4 vW;
      ${HUE}
      void main(){ float ch=max(cameraPosition.y-aS.z,.5), h=max(aL.y-aS.z,.5); vec2 to=aL.xz-cameraPosition.xz; float far=length(to), d=far*ch/(ch+h); to/=far;
        float a0=ch/d, a=mix(a0*.82, a0+.012+min(.06,h*.0011), position.y), r=ch/max(a,1e-4); vec2 w=cameraPosition.xz+to*r+vec2(-to.y,to.x)*position.x*(.35+r*.0032)*aS.y;
        vU=vec2(position.x, (a-a0)/(.012+min(.06,h*.0011))); vW=vec4(w, a, far);
        vec3 c=aC; if(aS.x>-9.) c*=hue(aS.x,uT);
        vC=c*exp(-far*.0006); gl_Position=projectionMatrix*viewMatrix*vec4(w.x,aS.z,w.y,1.); }`,
    fragmentShader: `uniform sampler2D nz; uniform float uT; varying vec2 vU; varying vec3 vC; varying vec4 vW;
      void main(){ // ripples cut the image into short slivers that shift sideways and come and go
        float n=texture2D(nz,vec2(vW.z*23.+uT*.05, vW.x*.013-uT*.02)).g, m=texture2D(nz,vec2(vW.x*.09+uT*.03, vW.y*.09-uT*.025)).b;
        float x=vU.x+(n-.5)*1.5, side=max(0.,1.-x*x), along=exp(-vU.y*vU.y*(vU.y<0.?18.:2.6));
        float cut=smoothstep(.40,.64,texture2D(nz,vec2(vW.z*71.-uT*.11, vW.x*.031+uT*.04)).g);
        gl_FragColor=vec4(vC*side*along*(.07+.85*cut)*(.4+1.2*m),1.); }`,
  });
  const s = new THREE.Mesh(g, m); s.frustumCulled = false; s.renderOrder = 2; return s;
};
