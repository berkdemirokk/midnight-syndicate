/** Baked car file: u32 header length, JSON header, then position (i16 x3), normal (i8 x4), uv (f32 x2), index (u32) per part. */
import * as THREE from 'three';
import type { WheelParts } from './wheel';
export interface Model { body: Map<string, THREE.BufferGeometry>; front: WheelParts; rear: WheelParts; }
export interface PartHead { name: string; verts: number; idx: number; at: number; n16?: 1; }
export const SCALE = 3; // metres covered by the i16 range on each side

export const parseModel = (buf: ArrayBuffer): Model => {
  const n = new DataView(buf).getUint32(0, true), head = JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 4, n))) as PartHead[], base = 4 + n + ((4 - (n % 4)) % 4);
  const all = new Map<string, THREE.BufferGeometry>();
  for (const h of head) {
    let o = base + h.at; const g = new THREE.BufferGeometry(), q = new Int16Array(buf, o, h.verts * 4), pos = new Float32Array(h.verts * 3); o += h.verts * 8;
    for (let i = 0; i < h.verts; i++) for (let k = 0; k < 3; k++) pos[i * 3 + k] = (q[i * 4 + k] / 32767) * SCALE;
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.BufferAttribute(h.n16 ? new Int16Array(buf, o, h.verts * 4) : new Int8Array(buf, o, h.verts * 4), 4, true)); o += h.verts * (h.n16 ? 8 : 4);
    g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(buf, o, h.verts * 2), 2)); o += h.verts * 8;
    const ix = new Uint32Array(buf, o, h.idx); g.setIndex(new THREE.BufferAttribute(h.verts < 65536 ? new Uint16Array(ix) : ix, 1)); g.computeBoundingSphere(); all.set(h.name, g);
  }
  const wheel = (s: string): WheelParts => { const f = (k: string) => { const g = all.get(`${s}.${k}`)!; all.delete(`${s}.${k}`); return g; }; return { tyre: f('tyre'), rim: f('rim'), disc: f('disc'), caliper: f('caliper') }; };
  return { front: wheel('front'), rear: wheel('rear'), body: all };
};
const cache = new Map<string, Promise<Model>>();
export const loadModel = (url: string): Promise<Model> => {
  let p = cache.get(url);
  if (!p) cache.set(url, (p = fetch(url).then(r => { if (!r.ok) throw new Error(`${url}: ${r.status}`); return r.arrayBuffer(); }).then(parseModel)));
  return p;
};
