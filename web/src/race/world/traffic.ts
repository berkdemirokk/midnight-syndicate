/** Parked cars: our own bodies (vehicle.ts), baked into the street's own meshes, so they cost no draw of their own. */
import * as THREE from 'three';
import { hr } from './hour';
import { KERB, hex, mul, seeded, type Bag, type Look, type RGB } from './kit';
import { vehicle, type Body } from './vehicle';

/** smart: a well-off street, mostly private saloons and the odd taxi. */
export interface Parked { s: number; d: number; rot: number; seed: number; smart?: boolean; }
/** The soft dark under every parked car: one instanced draw, darkest under the sills and fading out past the body. */
export const shadows = (at: (c: Parked) => THREE.Matrix4, cars: Parked[]): THREE.InstancedMesh => {
  const m = new THREE.InstancedMesh(new THREE.PlaneGeometry(2.7, 6).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2,
    vertexShader: `varying vec2 vU; void main(){ vU=(uv-.5)*vec2(2.7,6.); gl_Position=projectionMatrix*viewMatrix*modelMatrix*instanceMatrix*vec4(position,1.); }`,
    fragmentShader: `varying vec2 vU; void main(){ float d=length(max(abs(vU)-vec2(.55,1.85),0.)); gl_FragColor=vec4(.004,.004,.006,.78*(1.-smoothstep(0.,.75,d))); }` }), cars.length);
  cars.forEach((c, i) => m.setMatrixAt(i, at(c))); m.frustumCulled = false; return m;
};

const PAINT = [0x7a7d82, 0xb9bbbd, 0x16181c, 0x5a1418, 0x1c2f4c, 0x8a8778, 0x24382e, 0xc9c4b6].map(hex), TAXI = hex(0xd89c10);
export const traffic = async (): Promise<(near: Bag, far: Bag, c: Parked) => void> => {
  const models = (['taxi', 'van', 'minibus', 'hatch'] as const).map(k => [vehicle(k, true), vehicle(k, false)] as [Body, Body]);
  /** tall: a van's side is one big plate; sky above and road below shade it from shoulder to sill, or it reads as cut from card. */
  const bake = (b: Bag, m: Body, paint: RGB, tall: boolean): void => {
    for (const part of m.parts) {
      const look = (c: RGB): Look => part.name === 'Paint' ? { c: mul([c[0] * paint[0], c[1] * paint[1], c[2] * paint[2]], hr.sun ? 0.62 : 1), gloss: hr.sun ? 0.55 : 0.85 /* a white van must not burn out in the sun */ } : part.name === 'Glass' ? { c, gloss: 1 }
        : part.name === 'LightRear' ? { c: hex(0xa01410), gloss: 0.8 } : part.name === 'LightFront' ? { c: hex(0xc8d0d8), gloss: 1 } : part.name === 'Sign' ? { c: hex(0xffd06a), glow: 0.7 } : { c, gloss: part.name === 'Chrome' ? 0.8 : 0.3 };
      const base = b.p.length / 3; for (let v = 0; v < part.c.length; v++) b.vert(part.p[v * 3], part.p[v * 3 + 1], part.p[v * 3 + 2], part.n[v * 3], part.n[v * 3 + 1], part.n[v * 3 + 2], 0.5, 0.5, look(tall && part.name === 'Paint' ? mul(part.c[v], 0.62 + 0.62 * Math.min(1, Math.max(0, (part.p[v * 3 + 1] - 0.35) / 1.5))) : part.c[v]));
      for (const i of part.i) b.i.push(base + i);
    }
  };
  return (near, far, c) => {
    const r = seeded(c.seed); r(); r(); const q = r(), kind = q < (c.smart ? 0.82 : 0.4) ? 0 : q < (c.smart ? 0.94 : 0.75) ? 1 : 2, m = models[kind], paint = kind === 0 && (!c.smart || c.seed % 6 === 0) ? TAXI : PAINT[kind ? [0, 5, 3, 4, 6][Math.floor(r() * 5)] : Math.floor(r() * PAINT.length)]; // a van in white reads as a paper model under the lamps
    const body = kind === 1 && c.seed % 2 ? models[3] : m; // every other van is a small hatchback
    for (const [b, lod] of [[near, 0], [far, 1]] as const) {
      b.at(c.s, c.d, KERB, c.rot + Math.PI); bake(b, body[lod], paint, kind > 0 && body !== models[3]); // the models face +Z
      // Wheels are turned here
      for (const w of body[lod].wheels) { const s = Math.sign(w.x), R = w.y - 0.005, seg = lod ? 6 : 10, u = b.part(w.x + s * 0.11, w.y, w.z, 0, (-Math.PI / 2) * s); b.lathe([[R, -0.2], [R, 0], [R * 0.68, 0.015]], lod ? 5 : seg, { c: hex(0x101113) }); const rim: Look = { c: hex(0x7c8086), gloss: 0.8 }; if (!lod) b.lathe([[R * 0.64, 0], [R * 0.57, -0.02]], seg, rim); b.lathe([[R * (lod ? 0.64 : 0.57), lod ? 0 : -0.02], [0, -0.035]], seg, { c: hex(0x17181b), gloss: 0.5 });
        if (!lod) { for (let k = 0; k < 5; k++) { const a = (k / 5) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a), p = (d: number, o: number): RGB => [x * d + z * o, -0.008, z * d - x * o]; b.quad(p(0.03, -0.028), p(R * 0.6, -0.022), p(R * 0.6, 0.022), p(0.03, 0.028), rim); } b.lathe([[R * 0.16, -0.012], [0, 0.004]], 6, rim); } u(); }
    }
  };
};
