/** The contract between one car's design file and the shared body builder. Offline only: the game loads the baked result. */
import type * as THREE from 'three';
import type { BodyDef, V3 } from './surface';
import type { Projector, Region, View } from './cutter';
import type { P2 } from './field';
import type { Dim } from './fleet';
import type { WheelParts } from './wheel';
import type { Detail } from './detail';
import type { Open } from './open';

export type Mat = 'paint' | 'gloss' | 'trim' | 'glass' | 'mesh' | 'drl' | 'tail' | 'chrome' | 'line' | 'lens' | 'cabin' | 'plate' | 'hide' | 'seat'; // hide: tan leather, seat: dark red cloth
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
  open?: Open; // an open car: the cockpit is cut out and furnished (open.ts)
  detail?: Detail; // the shared kit's parts and where they sit (detail.ts)
  shutLines: { view: View; pts: P2[]; where: (p: V3) => boolean; warp?: (p: V3) => V3; race?: true }[]; // warp: follow a warped region; race: drawn at race detail too
  extras(k: Kit): void; cabin?(k: Kit): void; // extras and cabin are skipped at 'far'
  ownHousings?: boolean; // the design draws its own wheel housings in extras
  farExtras?(k: Kit): void; // the few parts whose silhouette must survive at 'far', such as a tall wing
  fineNormals?: true; // 16-bit normals: 8 bits step by half a degree, which breaks up reflections on large, nearly flat panels
  housing?: false; // the design builds its own wheel housings in extras
  wheel(R: number, width: number, hero: boolean): WheelParts;
}
