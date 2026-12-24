/** Reads public/garage/room.bin: the hall's meshes with their light already in them. Written by bake/pack.py. */
import * as THREE from 'three';
type Attr = [name: string, type: 'f4' | 'i1' | 'u1' | 'u2', size: number, norm: number, at: number];
interface Head { name: string; verts: number; attrs: Attr[]; idx: number; at: number; wide: number; }
export type RoomPart = 'shell' | 'floor' | 'props' | 'leaves' | 'decal' | 'glow';
export interface Room { floor: number[]; parts: Record<RoomPart, THREE.BufferGeometry>; }
const KIND = { f4: Float32Array, i1: Int8Array, u1: Uint8Array, u2: Uint16Array };

export const loadRoom = async (url: string): Promise<Room> => {
  const res = await fetch(url); if (!res.ok) throw new Error(`${url}: ${res.status}`); const buf = await res.arrayBuffer(), n = new DataView(buf).getUint32(0, true), base = 4 + n;
  const head = JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 4, n))) as { floor: number[]; meshes: Head[] }, parts = {} as Room['parts'];
  for (const h of head.meshes) {
    const g = new THREE.BufferGeometry(); for (const [name, t, size, norm, at] of h.attrs) g.setAttribute(name, new THREE.BufferAttribute(new KIND[t](buf, base + at, h.verts * size), size, !!norm));
    g.setIndex(new THREE.BufferAttribute(new (h.wide ? Uint32Array : Uint16Array)(buf, base + h.at, h.idx), 1)); g.computeBoundingSphere(); parts[h.name as RoomPart] = g;
  }
  return { floor: head.floor, parts };
};
