/** Every car in the game: what the runtime needs without loading a design file. */
import type { Spec } from '../race/sim';
export interface Dim { length: number; axleF: number; axleR: number; wheelR: number; trackF: number; trackR: number; tyreWF: number; tyreWR: number; }
export type CarId = 'kagero' | 'aurelion' | 'lumessa';
export interface CarEntry {
  id: CarId; maker: string; name: string; grade: 'S' | 'A' | 'B'; kind: { tr: string; en: string };
  dim: Dim; spec: Spec; paint: string; caliper: string; rim: string; roof?: string; // roof: fixed colour of the 'gloss' roof panel when it is not paint
  engine: 'v6' | 'v8' | 'v12'; ready: boolean; // ready: baked, reviewed and selectable
}
export const FLEET: Record<CarId, CarEntry> = {
  kagero: { id: 'kagero', maker: 'Kairova', name: 'Kagero', grade: 'A', kind: { tr: 'Spor kupe', en: 'Sports coupe' }, dim: { length: 4.52, axleF: 1.012, axleR: 3.733, wheelR: 0.372, trackF: 0.825, trackR: 0.82, tyreWF: 0.265, tyreWR: 0.3 },
    spec: { engine: 9.6, top: 74, grip: 16.5, mass: 1450, drift: 1, aero: 1, brake: 14 }, paint: '#8e0f1e', caliper: '#c10d0f', rim: '#8b8d92', engine: 'v6', ready: true },
  aurelion: { id: 'aurelion', maker: 'Aerovane', name: 'Aurelion', grade: 'S', kind: { tr: 'Hiper spor', en: 'Hypercar' }, dim: { length: 4.7, axleF: 1.1, axleR: 3.8, wheelR: 0.36, trackF: 0.84, trackR: 0.84, tyreWF: 0.265, tyreWR: 0.325 },
    spec: { engine: 10.6, top: 80, grip: 17.4, mass: 1380, drift: 0.9, aero: 0.95, brake: 15.5 }, paint: '#3b3d42', caliper: '#c10d0f', rim: '#77797d', engine: 'v8', ready: false },
  lumessa: { id: 'lumessa', maker: 'Aerovane', name: 'Lumessa', grade: 'A', kind: { tr: 'Gran turismo', en: 'Grand tourer' }, dim: { length: 4.45, axleF: 0.92, axleR: 3.75, wheelR: 0.37, trackF: 0.82, trackR: 0.82, tyreWF: 0.255, tyreWR: 0.305 },
    spec: { engine: 9.8, top: 76, grip: 16.8, mass: 1650, drift: 1.12, aero: 0.92, brake: 13.5 }, paint: '#dcd9d0', caliper: '#d79a0c', rim: '#a7a8aa', roof: '#0a0b0d', engine: 'v12', ready: false },
};
export const READY = (): CarEntry[] => Object.values(FLEET).filter(c => c.ready);
