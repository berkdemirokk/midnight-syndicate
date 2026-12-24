/** Figures on the garage panel. Nothing is typed in: the race's own car model drives an endless straight and a full-lock turn. */
import { CarSim, type Input, type Spec, type Track } from '../race/sim';
export interface Stats { top: number; sprint: number; grip: number; } // km/h, seconds to 100 km/h, sideways g the tyres hold
/** Endless road without walls; answers only what CarSim asks a track. */
const plain = { length: 1e9, step: 1e9, n: 1, k: new Float32Array(1), v: new Float32Array([99]), x: new Float32Array(1), z: new Float32Array(1), tx: new Float32Array(1), tz: new Float32Array([-1]), near: () => ({ i: 0, s: 0, d: 0, tx: 0, tz: -1 }), at: () => ({ x: 0, z: 0, h: 0 }) } as unknown as Track;
const DT = 1 / 120, seen = new Map<Spec, Stats>();
export const stats = (spec: Spec): Stats => {
  let s = seen.get(spec); if (s) return s; const go: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };
  const c = new CarSim(spec); let t = 0, sprint = 0, was = 0; while (t < 120) { c.step(DT, plain, go); t += DT; if (!sprint && c.speed >= 100 / 3.6) sprint = t; if (Math.round(t / DT) % 240 === 0) { if (c.speed - was < 0.02) break; was = c.speed; } }
  const top = c.speed * 3.6, d = new CarSim(spec); while (d.speed < 30 && d.speed < top / 4) d.step(DT, plain, go); let g = 0; for (let i = 0; i < 90; i++) { d.step(DT, plain, { ...go, steer: 1 }); if (i > 45) g = Math.max(g, (Math.abs(d.yaw) * d.speed) / 9.81); }
  seen.set(spec, (s = { top, sprint, grip: g })); return s;
};
