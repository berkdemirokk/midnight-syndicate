/** The newer cities, each in a file of its own: what it builds in place of the shared Istanbul parts. A part left out keeps the shared one. */
import type * as THREE from 'three';
import type { Lot, PlaceId } from '../place';
import type { Glow } from './dress';
import type { House } from './houses';
import type { Bag, Layout } from './kit';
import type { Shine } from './quay';
import { ankara } from './ankara';
import { izmir } from './izmir';
import { kyoto } from './kyoto';
import { osaka } from './osaka';
import { roma } from './roma';

/** What lies across the water. bridge: always drawn; mosque: a landmark near the quay, drawn finer up close; shore: the quay's foot. */
export interface Shore { bridge: Bag; mosque: Bag; shore: Bag; shine: Shine[]; far: THREE.Mesh; spans?: undefined; ferries: { b: Bag; at: THREE.Vector3; way: THREE.Vector3 }[]; }
export interface City {
  /** Builds one house whole into b; signs that must read from far down the street go into neon. Sets h.top (eaves) and h.eave. */
  house: (b: Bag, neon: Bag, h: House) => void;
  /** Paints this city's words over the shared ones in the 2048 x 1024 dressing atlas, inside the same frames. */
  signs?: (c: CanvasRenderingContext2D) => void;
  /** The place's 'own' lots, n counting from 0. Origin at the back of the lot, +z towards the street, l.set metres off. */
  lot: (b: Bag, l: Lot, n: number, glow: Glow[], r: () => number) => void;
  /** Only for a road by the water. */
  shore?: (lay: Layout, glow: Glow[]) => Shore;
  /** Things on the skyline, seen from everywhere. */
  far?: (b: Bag, glow: Glow[]) => void;
  /** The word painted on the road before a bend. */
  slow?: string;
}
export const CITIES: Partial<Record<PlaceId, City>> = { roma, osaka, kyoto, izmir, ankara };
