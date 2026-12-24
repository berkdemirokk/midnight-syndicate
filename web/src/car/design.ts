/** The contract between one car's design file and the shared body builder. Offline only: the game loads the baked result. */
import type * as THREE from 'three';
import type { BodyDef, V3 } from './surface';
import type { Projector, Region, View } from './cutter';
import type { P2 } from './field';
import type { Dim } from './fleet';
import type { WheelParts } from './wheel';

export type Mat = 'paint' | 'gloss' | 'trim' | 'glass' | 'mesh' | 'drl' | 'tail' | 'chrome' | 'line' | 'lens' | 'cabin' | 'plate';
export type Quality = 'hero' | 'race' | 'far';
/** Helpers for parts that are not cut from the body. Points are design space (s back from the nose, y up, z out to the left side). */
export interface Kit {
  put(m: Mat, g: THREE.BufferGeometry, both?: boolean): void; // both: also mirrored to the other side
  plate(pts: P2[], view: 'side' | 'front' | 'top', at: number, thick: number, bevel?: number): THREE.BufferGeometry;
  tube(pts: V3[], r: number, closed?: boolean): THREE.BufferGeometry;
  blob(c: V3, r: V3, pow?: number): THREE.BufferGeometry;
  proj: Projector; w(p: V3): THREE.Vector3; mid: number; q: Quality;
}
export interface CarDesign {
  id: string; dim: Dim; body: BodyDef; regions: Region[];
  shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean }[];
  extras(k: Kit): void; cabin?(k: Kit): void; // extras and cabin are skipped at 'far'
  wheel(R: number, width: number, hero: boolean): WheelParts;
}
