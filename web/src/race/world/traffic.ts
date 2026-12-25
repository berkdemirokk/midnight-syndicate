/** Parked cars: the Godot game's licensed traffic models (cab, van, panel van), thinned at load and baked into the street's own meshes, so they cost no draw of their own. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
// @ts-expect-error three ships this without types
import { MeshoptSimplifier } from 'three/examples/jsm/libs/meshopt_simplifier.module.js';
import { hr } from './hour';
import { KERB, hex, mul, seeded, type Bag, type Look, type RGB } from './kit';

/** smart: a well-off street, mostly private saloons and the odd taxi. */
export interface Parked { s: number; d: number; rot: number; seed: number; smart?: boolean; }
/** A part of one model after thinning: positions, normals, own shade of each vertex, triangles. */
interface Part { name: string; p: number[]; n: number[]; c: RGB[]; i: number[]; }

/** Vertices of one part that share a cell become one. */
const thin = (m: THREE.Mesh, cell: number): Part => { // far off only the outline counts
  const P = m.geometry.getAttribute('position'), N = m.geometry.getAttribute('normal'), C = m.geometry.getAttribute('color'), ix = m.geometry.index!, id = new Map<string, number>(), map: number[] = [], count: number[] = [], out: Part = { name: (m.material as THREE.Material).name, p: [], n: [], c: [], i: [] }, v = new THREE.Vector3(), n = new THREE.Vector3(), seen = new Set<string>();
  for (let k = 0; k < P.count; k++) {
    v.fromBufferAttribute(P, k).applyMatrix4(m.matrixWorld); n.fromBufferAttribute(N, k).transformDirection(m.matrixWorld);
    const key = `${Math.round(v.x / cell)},${Math.round(v.y / cell)},${Math.round(v.z / cell)}`; let j = id.get(key);
    if (j === undefined) { id.set(key, (j = count.length)); count.push(0); out.p.push(0, 0, 0); out.n.push(0, 0, 0); out.c.push(C ? [C.getX(k), C.getY(k), C.getZ(k)] : [1, 1, 1]); }
    map.push(j); count[j]++; [v.x, v.y, v.z].forEach((q, a) => { out.p[j * 3 + a] += q; }); [n.x, n.y, n.z].forEach((q, a) => { out.n[j * 3 + a] += q; });
  }
  count.forEach((q, j) => { for (let a = 0; a < 3; a++) out.p[j * 3 + a] /= q; });
  for (let k = 0; k < ix.count; k += 3) { const a = map[ix.getX(k)], b = map[ix.getX(k + 1)], c = map[ix.getX(k + 2)]; if (a === b || b === c || a === c) continue; const key = [a, b, c].sort((x, y) => x - y).join(); if (seen.has(key)) continue; seen.add(key); out.i.push(a, b, c); }
  return out;
};

/**
 * Clustering wanders the panels and averages normals over corners, so up close the car looks crushed. Up close the paint is thinned by edge
 * collapse instead (flat panels, every corner its own normal) and the small pieces (glass, trim, lamps) stay as modelled: they collapse into shards.
 */
const tidy = (m: THREE.Mesh, share: number): Part => {
  const name = (m.material as THREE.Material).name, P = m.geometry.getAttribute('position'), N = m.geometry.getAttribute('normal'), C = m.geometry.getAttribute('color'), pos = new Float32Array(P.count * 3), att = new Float32Array(P.count * 3), v = new THREE.Vector3();
  for (let k = 0; k < P.count; k++) { v.fromBufferAttribute(P, k).applyMatrix4(m.matrixWorld).toArray(pos, k * 3); v.fromBufferAttribute(N, k).transformDirection(m.matrixWorld).toArray(att, k * 3); }
  let ix = new Uint32Array(m.geometry.index!.array); if (share < 1 && /Paint/.test(name)) [ix] = MeshoptSimplifier.simplifyWithAttributes(ix, pos, 3, att, 3, [0.8, 0.8, 0.8], null, Math.floor((ix.length * share) / 3) * 3, 0.04, []) as [Uint32Array<ArrayBuffer>, number];
  const out: Part = { name, p: [], n: [], c: [], i: [] }, map = new Map<number, number>();
  for (const k of ix) { let j = map.get(k); if (j === undefined) { map.set(k, (j = out.c.length)); out.p.push(pos[k * 3], pos[k * 3 + 1], pos[k * 3 + 2]); out.n.push(att[k * 3], att[k * 3 + 1], att[k * 3 + 2]); out.c.push(C ? [C.getX(k), C.getY(k), C.getZ(k)] : [1, 1, 1]); } out.i.push(j); }
  return out;
};

/** The soft dark under every parked car: one instanced draw, darkest under the sills and fading out past the body. */
export const shadows = (at: (c: Parked) => THREE.Matrix4, cars: Parked[]): THREE.InstancedMesh => {
  const m = new THREE.InstancedMesh(new THREE.PlaneGeometry(2.7, 6).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2,
    vertexShader: `varying vec2 vU; void main(){ vU=(uv-.5)*vec2(2.7,6.); gl_Position=projectionMatrix*viewMatrix*modelMatrix*instanceMatrix*vec4(position,1.); }`,
    fragmentShader: `varying vec2 vU; void main(){ float d=length(max(abs(vU)-vec2(.55,1.85),0.)); gl_FragColor=vec4(.004,.004,.006,.78*(1.-smoothstep(0.,.75,d))); }` }), cars.length);
  cars.forEach((c, i) => m.setMatrixAt(i, at(c))); m.frustumCulled = false; return m;
};

const PAINT = [0x7a7d82, 0xb9bbbd, 0x16181c, 0x5a1418, 0x1c2f4c, 0x8a8778, 0x24382e, 0xc9c4b6].map(hex), TAXI = hex(0xd89c10);
/** Cell size in metres of the far copy. */
const FAR = 0.55;
interface Model { lod: Part[][]; wheels: THREE.Vector3[]; }

export const traffic = async (): Promise<(near: Bag, far: Bag, c: Parked) => void> => {
  await MeshoptSimplifier.ready;
  const ld = new GLTFLoader(), models: Model[] = await Promise.all(['cab', 'van', 'panel_van'].map(async f => {
    const root = (await ld.loadAsync(`models/traffic_${f}.glb`)).scene, meshes: THREE.Mesh[] = [], wheels: THREE.Vector3[] = []; root.updateMatrixWorld(true);
    root.traverse(o => { const m = o as THREE.Mesh; if (/^wheel_/.test(o.name)) wheels.push(o.position.clone()); if (m.isMesh && !/^(col_|brake_|interior|exhaust|wheel_)/.test(o.name)) meshes.push(m); });
    return { lod: [meshes.map(m => tidy(m, 1)), meshes.map(m => (hr.sun && !/Trim/.test((m.material as THREE.Material).name) ? tidy(m, 0.2) : thin(m, FAR)))] /* far off, torn trim does not show */, wheels };
  }));
  const bake = (b: Bag, m: Model, lod: number, paint: RGB): void => {
    for (const part of m.lod[lod]) {
      const look = (c: RGB): Look => /Paint/.test(part.name) ? { c: mul([c[0] * paint[0], c[1] * paint[1], c[2] * paint[2]], hr.sun ? 0.62 : 1), gloss: hr.sun ? 0.55 : 0.85 /* a white van must not burn out in the sun */ } : /Glass/.test(part.name) ? { c: hex(hr.sun ? 0x252b33 : 0x0a0d12), gloss: 1 } : /Tire/.test(part.name) ? { c: mul(c, 0.012) }
        : /LightRear/.test(part.name) ? { c: hex(0xa01410), gloss: 0.8 } : /Lens|LightFront/.test(part.name) ? { c: hex(0xc8d0d8), gloss: 1 } : { c: mul(c, /Chrome/.test(part.name) ? 0.7 : 0.45), gloss: 0.3 };
      const base = b.p.length / 3; for (let v = 0; v < part.c.length; v++) b.vert(part.p[v * 3], part.p[v * 3 + 1], part.p[v * 3 + 2], part.n[v * 3], part.n[v * 3 + 1], part.n[v * 3 + 2], 0.5, 0.5, look(part.c[v]));
      for (const i of part.i) b.i.push(base + i);
    }
  };
  return (near, far, c) => {
    const r = seeded(c.seed); r(); r(); const q = r(), kind = q < (c.smart ? 0.82 : 0.4) ? 0 : q < (c.smart ? 0.94 : 0.75) ? 1 : 2, m = models[kind], paint = kind === 0 && (!c.smart || c.seed % 6 === 0) ? TAXI : PAINT[kind ? [0, 2, 3, 4, 6][Math.floor(r() * 5)] : Math.floor(r() * PAINT.length)]; // a van in white reads as a paper model under the lamps
    for (const [b, lod] of [[near, 0], [far, 1]] as const) {
      b.at(c.s, c.d, KERB, c.rot + Math.PI); bake(b, m, lod, paint); // the models face +Z
      // Wheels are turned here: the models' own cost a third of a car
      for (const w of m.wheels) { const s = Math.sign(w.x), R = w.y - 0.005, seg = lod ? 6 : 10, u = b.part(w.x + s * 0.11, w.y, w.z, 0, (-Math.PI / 2) * s); b.lathe([[R, -0.2], [R, 0], [R * 0.68, 0.015]], lod ? 5 : seg, { c: hex(0x101113) }); const rim: Look = { c: hex(0x7c8086), gloss: 0.8 }; if (!lod) b.lathe([[R * 0.64, 0], [R * 0.57, -0.02]], seg, rim); b.lathe([[R * (lod ? 0.64 : 0.57), lod ? 0 : -0.02], [0, -0.035]], seg, { c: hex(0x17181b), gloss: 0.5 });
        if (!lod) { for (let k = 0; k < 5; k++) { const a = (k / 5) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a), p = (d: number, o: number): RGB => [x * d + z * o, -0.008, z * d - x * o]; b.quad(p(0.03, -0.028), p(R * 0.6, -0.022), p(R * 0.6, 0.022), p(0.03, 0.028), rim); } b.lathe([[R * 0.16, -0.012], [0, 0.004]], 6, rim); } u(); }
    }
  };
};
