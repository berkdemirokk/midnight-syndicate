/** Parked cars: our own bodies (vehicle.ts), baked into the street's own meshes, so they cost no draw of their own. */
import * as THREE from 'three';
import { hr } from './hour';
import { KERB, hex, mul, seeded, type Bag, type Look, type RGB } from './kit';
import { vehicle, type Body, type Kind } from './vehicle';

/** smart: a well-off street, mostly private saloons and the odd taxi. */
export interface Parked { s: number; d: number; rot: number; seed: number; smart?: boolean; }
/** The soft dark under every parked car: one instanced draw, darkest under the sills and fading out past the body. */
export const shadows = (at: (c: Parked) => THREE.Matrix4, cars: Parked[]): THREE.InstancedMesh => {
  const m = new THREE.InstancedMesh(new THREE.PlaneGeometry(2.7, 6).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2,
    vertexShader: `varying vec2 vU; void main(){ vU=(uv-.5)*vec2(2.7,6.); gl_Position=projectionMatrix*viewMatrix*modelMatrix*instanceMatrix*vec4(position,1.); }`,
    fragmentShader: `varying vec2 vU; void main(){ float d=length(max(abs(vU)-vec2(.55,1.85),0.)); gl_FragColor=vec4(.004,.004,.006,.78*(1.-smoothstep(0.,.75,d))); }` }), cars.length);
  cars.forEach((c, i) => m.setMatrixAt(i, at(c))); m.frustumCulled = false; return m;
};

/** Abroad: Italy's white cabs and little round city cars; Japan's black or dark green cabs and small box cars. */
const MINI = [0xc8b890, 0x8a1c1a, 0x2c4a6a, 0xc4c6c0, 0x5a7a6a, 0x16181c].map(hex), KEI = [0xc4c8c8, 0x8a929a, 0x1c2f4c, 0x8a8778, 0x9a6a70, 0x3a5a5a].map(hex), CAB = { it: [hex(0xc4c6c2), hex(0xc4c6c2)], jp: [hex(0x0b0c0f), hex(0x0c2a1e)] };
const PAINT = [0x7a7d82, 0xb9bbbd, 0x16181c, 0x5a1418, 0x1c2f4c, 0x8a8778, 0x24382e, 0xc9c4b6].map(hex), TAXI = hex(0xd89c10);
export const traffic = async (): Promise<(near: Bag, far: Bag, c: Parked, farther?: Bag) => void> => {
  const made = new Map<string, [Body, Body]>(), model = (k: Kind, land: 'tr' | 'jp' | 'it'): [Body, Body] => { let m = made.get(k + land); if (!m) made.set(k + land, (m = [vehicle(k, true, land), vehicle(k, false, land)])); return m; };
  /** tall: a van's side is one big plate; sky above and road below shade it from shoulder to sill, or it reads as cut from card. */
  const bake = (b: Bag, m: Body, paint: RGB, tall: boolean): void => {
    for (const part of m.parts) {
      const look = (c: RGB): Look => part.name === 'Paint' ? { c: mul([c[0] * paint[0], c[1] * paint[1], c[2] * paint[2]], hr.sun ? 0.62 : 1), gloss: hr.sun ? 0.55 : 0.85 /* a white van must not burn out in the sun */ } : part.name === 'Glass' ? { c, gloss: 1 }
        : part.name === 'LightRear' ? { c: hex(0xa01410), gloss: 0.8 } : part.name === 'LightFront' ? { c: hex(0xc8d0d8), gloss: 1 } : part.name === 'Sign' ? { c: hex(0xffd06a), glow: 0.7 } : { c, gloss: part.name === 'Chrome' ? 0.8 : 0.3 };
      const base = b.p.length / 3; for (let v = 0; v < part.c.length; v++) b.vert(part.p[v * 3], part.p[v * 3 + 1], part.p[v * 3 + 2], part.n[v * 3], part.n[v * 3 + 1], part.n[v * 3 + 2], 0.5, 0.5, look(tall && part.name === 'Paint' ? mul(part.c[v], 0.62 + 0.62 * Math.min(1, Math.max(0, (part.p[v * 3 + 1] - 0.35) / 1.5))) : part.c[v]));
      for (const i of part.i) b.i.push(base + i);
    }
  };
  /** The same car seen from far off: two boxes, the upper one glazed and drawn in, wheels as dark plates, a pair of lamps each end. Some 40 triangles. */
  const box = (b: Bag, m: Body, paint: RGB): void => {
    let x1 = 0, y1 = 0, z0 = 1e9, z1 = -1e9, belt = 1e9; for (const part of m.parts) for (let v = 0; v < part.p.length / 3; v++) { const x = part.p[v * 3], y = part.p[v * 3 + 1], z = part.p[v * 3 + 2]; x1 = Math.max(x1, x); y1 = Math.max(y1, y); z0 = Math.min(z0, z); z1 = Math.max(z1, z); if (part.name === 'Glass') belt = Math.min(belt, y); }
    belt = Math.min(belt, y1 * 0.75); const body: Look = { c: mul(paint, hr.sun ? 0.62 : 1), gloss: hr.sun ? 0.55 : 0.85 }, glass: Look = { c: hex(0x0c1014), gloss: 1 }, w = x1 - 0.02, L = z1 - z0, zc = (z0 + z1) / 2, tall = y1 > 1.8;
    b.box(w * 2, belt - 0.26, L, 0, (belt + 0.26) / 2, zc, body, 'lrtfk');
    const g0 = tall ? z0 + 0.1 : z0 + L * 0.2, g1 = tall ? z1 - L * 0.13 : z1 - L * 0.3, wi = w - 0.1, q = (a: RGB, c: RGB, d: RGB, e: RGB, k: Look): void => b.quad(a, c, d, e, k);
    q([-w, belt, g0], [w, belt, g0], [wi, y1, g0 + 0.15], [-wi, y1, g0 + 0.15], tall ? body : glass); q([w, belt, g1], [-w, belt, g1], [-wi, y1, g1 - (tall ? 0.15 : 0.45)], [wi, y1, g1 - (tall ? 0.15 : 0.45)], glass);
    for (const e of [-1, 1]) q(e > 0 ? [w, belt, g1] : [-w, belt, g0], e > 0 ? [w, belt, g0] : [-w, belt, g1], e > 0 ? [wi, y1, g0 + 0.15] : [-wi, y1, g1 - (tall ? 0.15 : 0.45)], e > 0 ? [wi, y1, g1 - (tall ? 0.15 : 0.45)] : [-wi, y1, g0 + 0.15], tall ? body : glass);
    q([-wi, y1, g0 + 0.15], [wi, y1, g0 + 0.15], [wi, y1, g1 - (tall ? 0.15 : 0.45)], [-wi, y1, g1 - (tall ? 0.15 : 0.45)], body);
    for (const h of m.wheels) { const e = Math.sign(h.x), x = e * (w + 0.01), r = h.y; q(e > 0 ? [x, 0.02, h.z + r] : [x, 0.02, h.z - r], e > 0 ? [x, 0.02, h.z - r] : [x, 0.02, h.z + r], e > 0 ? [x, r * 2, h.z - r] : [x, r * 2, h.z + r], e > 0 ? [x, r * 2, h.z + r] : [x, r * 2, h.z - r], { c: hex(0x101113) }); }
    for (const e of [-1, 1]) { const xa = e * (w - 0.08), xb = e * (w - 0.4), z = z0 - 0.01; q([xa, belt - 0.22, z], [xb, belt - 0.22, z], [xb, belt - 0.07, z], [xa, belt - 0.07, z], { c: hex(0xa01410), gloss: 0.8 }); }
  };
  return (near, far, c, farther) => {
    const r = seeded(c.seed); r(); r(); const q = r(), land = near.lay.place.country; let name: Kind, paint: RGB;
    if (land === 'tr') { const kind = q < (c.smart ? 0.82 : 0.4) ? 0 : q < (c.smart ? 0.94 : 0.75) ? 1 : 2; paint = kind === 0 && (!c.smart || c.seed % 6 === 0) ? TAXI : PAINT[kind ? [0, 5, 3, 4, 6][Math.floor(r() * 5)] : Math.floor(r() * PAINT.length)]; // a van in white reads as a paper model under the lamps
      name = kind === 1 && c.seed % 2 ? 'hatch' : (['taxi', 'van', 'minibus'] as const)[kind]; } // every other van is a small hatchback
    else { const it = land === 'it'; name = q < (it ? 0.1 : 0.18) ? 'taxi' : q < (it ? 0.62 : 0.68) ? (it ? 'mini' : 'kei') : q < 0.85 ? 'hatch' : 'van'; const list = name === 'mini' ? MINI : name === 'kei' ? KEI : PAINT; paint = name === 'taxi' ? CAB[land][c.seed % 2] : list[Math.floor(r() * list.length)]; }
    const body = model(name, land), tall = name === 'van' || name === 'minibus' || name === 'kei';
    if (farther) { farther.at(c.s, c.d, KERB, c.rot + Math.PI); box(farther, body[1], paint); }
    for (const [b, lod] of [[near, 0], [far, 1]] as const) {
      b.at(c.s, c.d, KERB, c.rot + Math.PI); bake(b, body[lod], paint, tall); // the models face +Z
      // Wheels are turned here
      for (const w of body[lod].wheels) { const s = Math.sign(w.x), R = w.y - 0.005, seg = lod ? 6 : 10, u = b.part(w.x + s * 0.11, w.y, w.z, 0, (-Math.PI / 2) * s); b.lathe([[R, -0.2], [R, 0], [R * 0.68, 0.015]], lod ? 5 : seg, { c: hex(0x101113) }); const rim: Look = { c: hex(0x7c8086), gloss: 0.8 }; if (!lod) b.lathe([[R * 0.64, 0], [R * 0.57, -0.02]], seg, rim); b.lathe([[R * (lod ? 0.64 : 0.57), lod ? 0 : -0.02], [0, -0.035]], seg, { c: hex(0x17181b), gloss: 0.5 });
        if (!lod) { for (let k = 0; k < 5; k++) { const a = (k / 5) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a), p = (d: number, o: number): RGB => [x * d + z * o, -0.008, z * d - x * o]; b.quad(p(0.03, -0.028), p(R * 0.6, -0.022), p(R * 0.6, 0.022), p(0.03, 0.028), rim); } b.lathe([[R * 0.16, -0.012], [0, 0.004]], 6, rim); } u(); }
    }
  };
};
