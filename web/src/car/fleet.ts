/** Every car in the game: what the runtime needs without loading a design file. */
import type { Spec } from '../race/sim';
export interface Dim { length: number; axleF: number; axleR: number; wheelR: number; trackF: number; trackR: number; tyreWF: number; tyreWR: number; }
export type CarId = 'kagero' | 'aurelion' | 'lumessa' | 'falke' | 'furore' | 'vantaro' | 'funke' | 'halcyon' | 'kante' | 'meridian' | 'sperber' | 'corsaro' | 'vesper' | 'solara' | 'yakamoz';
export interface CarEntry {
  id: CarId; maker: string; name: string; grade: 'S' | 'A' | 'B'; kind: { tr: string; en: string };
  dim: Dim; spec: Spec; paint: string; caliper: string; rim: string; roof?: string; // roof: fixed colour of the 'gloss' roof panel when it is not paint
  engine: 'v6' | 'v8' | 'v12' | 'f6' | 'v8f' | 'v12r' | 'i6t' | 'v8b' | 'i5t' | 'v12g' | 'f6m' | 'v12c' | 'f4a' | 'v8h' | 'i4c'; ready: boolean; // ready: baked, reviewed and selectable
}
export const FLEET: Record<CarId, CarEntry> = {
  kagero: { id: 'kagero', maker: 'Kairova', name: 'Kagero', grade: 'A', kind: { tr: 'Spor kupe', en: 'Sports coupe' }, dim: { length: 4.52, axleF: 1.012, axleR: 3.733, wheelR: 0.372, trackF: 0.825, trackR: 0.82, tyreWF: 0.265, tyreWR: 0.3 },
    spec: { engine: 9.6, top: 74, grip: 16.5, mass: 1450, drift: 1, aero: 1, brake: 14 }, paint: '#8e0f1e', caliper: '#c10d0f', rim: '#8b8d92', engine: 'v6', ready: true },
  aurelion: { id: 'aurelion', maker: 'Aerovane', name: 'Aurelion', grade: 'S', kind: { tr: 'Hiper spor', en: 'Hypercar' }, dim: { length: 4.71, axleF: 1.118, axleR: 4.001, wheelR: 0.372, trackF: 0.83, trackR: 0.812, tyreWF: 0.275, tyreWR: 0.335 },
    spec: { engine: 10.9, top: 85, grip: 18, mass: 1380, drift: 0.9, aero: 0.95, brake: 15.5 }, paint: '#3b3d42', caliper: '#c10d0f', rim: '#77797d', engine: 'v8', ready: true },
  lumessa: { id: 'lumessa', maker: 'Aerovane', name: 'Lumessa', grade: 'A', kind: { tr: 'Gran turismo', en: 'Grand tourer' }, dim: { length: 4.45, axleF: 0.93, axleR: 3.81, wheelR: 0.395, trackF: 0.825, trackR: 0.812, tyreWF: 0.255, tyreWR: 0.305 },
    spec: { engine: 9.8, top: 76, grip: 16.8, mass: 1650, drift: 1.12, aero: 0.92, brake: 13.5 }, paint: '#dcd9d0', caliper: '#d79a0c', rim: '#a7a8aa', roof: '#0a0b0d', engine: 'v12', ready: true },
  falke: { id: 'falke', maker: 'Vexron', name: 'Falke RS', grade: 'A', kind: { tr: 'Arkadan motorlu kupe', en: 'Rear-engined coupe' }, dim: { length: 4.57, axleF: 1.0, axleR: 3.457, wheelR: 0.36, trackF: 0.777, trackR: 0.785, tyreWF: 0.255, tyreWR: 0.315 },
    spec: { engine: 10.4, top: 82, grip: 17.4, mass: 1450, drift: 1.08, aero: 1, brake: 15.5 }, paint: '#d9dbd6', caliper: '#d79a0c', rim: '#b9bbbd', engine: 'f6', ready: true },
  furore: { id: 'furore', maker: 'Aerovane', name: 'Furore', grade: 'S', kind: { tr: 'Ortadan motorlu berlinetta', en: 'Mid-engined berlinetta' }, dim: { length: 4.6, axleF: 1.12, axleR: 3.77, wheelR: 0.36, trackF: 0.84, trackR: 0.83, tyreWF: 0.245, tyreWR: 0.305 },
    spec: { engine: 11, top: 88, grip: 17.8, mass: 1440, drift: 1, aero: 0.96, brake: 15.5 }, paint: '#b3121a', caliper: '#d79a0c', rim: '#6f7276', engine: 'v8f', ready: true },
  vantaro: { id: 'vantaro', maker: 'Aerovane', name: 'Vantaro', grade: 'S', kind: { tr: 'V12 süper spor', en: 'V12 supercar' }, dim: { length: 4.8, axleF: 1.05, axleR: 3.75, wheelR: 0.36, trackF: 0.845, trackR: 0.828, tyreWF: 0.265, tyreWR: 0.355 },
    spec: { engine: 11.2, top: 90, grip: 17.6, mass: 1580, drift: 0.95, aero: 0.96, brake: 15.5 }, paint: '#c8780c', caliper: '#e0a512', rim: '#2a2c30', engine: 'v12r', ready: true },
  funke: { id: 'funke', maker: 'Vexron', name: 'Funke S', grade: 'B', kind: { tr: 'Spor kupe, arkadan itiş', en: 'Rear-drive sports coupe' }, dim: { length: 4.58, axleF: 0.86, axleR: 3.717, wheelR: 0.36, trackF: 0.81, trackR: 0.8, tyreWF: 0.275, tyreWR: 0.285 },
    spec: { engine: 9.2, top: 73, grip: 15.9, mass: 1650, drift: 1.2, aero: 1, brake: 13.8 }, paint: '#1f3f86', caliper: '#1d4fa8', rim: '#2a2c30', engine: 'i6t', ready: true },
  halcyon: { id: 'halcyon', maker: 'Ravenholt', name: 'Halcyon', grade: 'A', kind: { tr: 'Uzun kaputlu gran turismo', en: 'Long-bonnet grand tourer' }, dim: { length: 4.68, axleF: 0.93, axleR: 3.63, wheelR: 0.365, trackF: 0.84, trackR: 0.83, tyreWF: 0.265, tyreWR: 0.295 },
    spec: { engine: 10.4, top: 84, grip: 17, mass: 1640, drift: 1.12, aero: 0.97, brake: 14.5 }, paint: '#8f9498', caliper: '#c10d0f', rim: '#3a3c40', engine: 'v8b', ready: true },
  kante: { id: 'kante', maker: 'Vexron', name: 'Kante GT', grade: 'A', kind: { tr: 'Dört çeker fastback', en: 'All-wheel-drive fastback' }, dim: { length: 4.9, axleF: 0.96, axleR: 3.89, wheelR: 0.375, trackF: 0.83, trackR: 0.83, tyreWF: 0.275, tyreWR: 0.285 },
    spec: { engine: 10.6, top: 80, grip: 17.2, mass: 1950, drift: 0.85, aero: 1, brake: 14.5 }, paint: '#5f666b', caliper: '#c10d0f', rim: '#2a2c30', engine: 'i5t', ready: true },
  meridian: { id: 'meridian', maker: 'Valenhall', name: 'Meridian', grade: 'A', kind: { tr: 'V12 gran turismo', en: 'V12 grand tourer' }, dim: { length: 4.71, axleF: 0.9, axleR: 3.72, wheelR: 0.37, trackF: 0.835, trackR: 0.835, tyreWF: 0.255, tyreWR: 0.305 },
    spec: { engine: 10.8, top: 87, grip: 17.2, mass: 1700, drift: 1.1, aero: 0.97, brake: 15 }, paint: '#2c4a3e', caliper: '#a8792f', rim: '#7d8085', engine: 'v12g', ready: true },
  sperber: { id: 'sperber', maker: 'Vexron', name: 'Sperber', grade: 'A', kind: { tr: 'Ortadan motorlu spor kupe', en: 'Mid-engined sports coupe' }, dim: { length: 4.38, axleF: 0.94, axleR: 3.415, wheelR: 0.345, trackF: 0.765, trackR: 0.77, tyreWF: 0.245, tyreWR: 0.295 },
    spec: { engine: 10.1, top: 80, grip: 17.8, mass: 1390, drift: 1, aero: 0.98, brake: 15.5 }, paint: '#d3a21a', caliper: '#1b1c1f', rim: '#a3a6aa', engine: 'f6m', ready: true },
  corsaro: { id: 'corsaro', maker: 'Valenhall', name: 'Corsaro 62', grade: 'A', kind: { tr: '60’lar yarış GT’si', en: 'Sixties racing GT' }, dim: { length: 4.35, axleF: 1.0, axleR: 3.42, wheelR: 0.345, trackF: 0.715, trackR: 0.72, tyreWF: 0.19, tyreWR: 0.215 },
    spec: { engine: 10.2, top: 81, grip: 16.6, mass: 1150, drift: 1.18, aero: 0.95, brake: 13.6 }, paint: '#c20a0c', roof: '#e9e3d0', caliper: '#3a3c40', rim: '#b9bbbd', engine: 'v12c', ready: true },
  vesper: { id: 'vesper', maker: 'Valenhall', name: 'Vesper 55', grade: 'A', kind: { tr: '50’ler üstü açık yarışçı', en: 'Fifties open racer' }, dim: { length: 3.75, axleF: 0.7, axleR: 2.95, wheelR: 0.33, trackF: 0.655, trackR: 0.66, tyreWF: 0.165, tyreWR: 0.185 },
    spec: { engine: 9.6, top: 75, grip: 15.9, mass: 850, drift: 1.25, aero: 0.92, brake: 13 }, paint: '#b4bac0', caliper: '#3a3c40', rim: '#aeb1b5', engine: 'f4a', ready: true },
  solara: { id: 'solara', maker: 'Ravenholt', name: 'Solara', grade: 'S', kind: { tr: 'Üstü açık hibrit hiper spor', en: 'Open hybrid hypercar' }, dim: { length: 4.7, axleF: 1.04, axleR: 3.74, wheelR: 0.36, trackF: 0.845, trackR: 0.83, tyreWF: 0.27, tyreWR: 0.345 },
    spec: { engine: 11.1, top: 89, grip: 17.9, mass: 1500, drift: 0.97, aero: 0.95, brake: 15.8 }, paint: '#c3101c', caliper: '#e0a512', rim: '#24262a', engine: 'v8h', ready: true },
  yakamoz: { id: 'yakamoz', maker: 'Bosfor', name: 'Yakamoz', grade: 'B', kind: { tr: 'Doksanlar aile sedanı', en: 'Nineties family saloon' }, dim: { length: 4.25, axleF: 0.84, axleR: 3.29, wheelR: 0.3, trackF: 0.74, trackR: 0.735, tyreWF: 0.175, tyreWR: 0.175 },
    spec: { engine: 8.4, top: 62, grip: 15, mass: 1050, drift: 1.3, aero: 1.05, brake: 12.5 }, paint: '#c9b98f', caliper: '#3a3c40', rim: '#aeb1b5', engine: 'i4c', ready: true },
};
export const READY = (): CarEntry[] => Object.values(FLEET).filter(c => c.ready);
