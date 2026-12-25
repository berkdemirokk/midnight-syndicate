/** The chase: police cars that close in and box you, and the meter that says how near you are to being caught. No DOM. */
import type { Vehicle } from './traffic';
import { CarSim, type Spec, type Track } from './sim';

/** Seconds of one round, and how many of them they spend on your bumper. */
const PRESS = [20, 12] as const;
/** Where each car wants to be, metres along from and across from the one it hunts: two on the rear corners, one to get in front. */
const ROLES = [[-4.5, -2.3], [-5, 2.3], [9, 0]] as const;
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
const clamp = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

export class Police {
  readonly cars: CarSim[] = [];
  /** 0 clear, 1 caught; and the fullest it has been */
  meter = 0; peak = 0;
  constructor(track: Track, spec: Spec, count: number) {
    // Much the same car as yours, a touch quicker: nitro and the corners are how you get away
    const own: Spec = { ...spec, engine: spec.engine * 1.05, top: spec.top * 1.02, mass: 1800 };
    for (let i = 0; i < count; i++) { const c = new CarSim(own); c.place(track, -40 - 16 * i, i % 2 ? 2.8 : -2.8); c.lap = -1; this.cars.push(c); }
  }
  step(dt: number, t: Track, me: CarSim, traffic: Vehicle[], clock: number): void {
    const L = t.length; let near = 0, nearest = 1e9;
    this.cars.forEach((c, i) => {
      // They press for a while, then drop back: the breather is when the meter falls
      const [on, across] = ROLES[i % ROLES.length], along = (clock + i * 2) % PRESS[0] < PRESS[1] ? on : -38, gap = ((me.s - c.s + L * 1.5) % L) - L / 2, v = c.speed;
      // Left far behind, a car rejoins well back, out of sight
      if (gap > 130) { c.place(t, (me.s - 85 - 12 * i + L) % L, across); const p = t.at(c.s, c.d); c.vx = -Math.sin(p.h) * me.speed; c.vz = -Math.cos(p.h) * me.speed; }
      const look = 9 + v * 0.5, close = Math.abs(gap) < 25; let d = close ? me.d + across : me.d * 0.5;
      for (const o of traffic) { const g = ((o.s - c.s + L * 1.5) % L) - L / 2; if (g > -4 && g < 12 + (v - o.dir * o.v) * 1.2 && Math.abs(o.d - d) < 2.6) d = o.d - Math.sign(o.d) * 2.9; }
      const p = t.at(c.s + look, clamp(d, -5.6, 5.6)), going = v > 5 ? Math.atan2(-c.vx, -c.vz) : c.h;
      const want = Math.min(t.v[Math.floor((c.s + v * 0.3) / t.step) % t.n] * 1.04, Math.max(me.speed < 8 ? 0 : 14, me.speed + clamp((gap + along) * 0.7, -12, 13)), me.speed < 8 ? Math.max(0, (gap - 4) * 1.5) : 99);
      c.step(dt, t, { steer: clamp(-wrap(Math.atan2(-(p.x - c.x), -(p.z - c.z)) - going) * 3.2, -0.93, 0.93), throttle: v < want ? 1 : 0, brake: v > want + 3 ? Math.min(1, (v - want) / 8) : 0, nitro: false });
      if (c.spin > 0) return;
      const far = Math.hypot(c.x - me.x, c.z - me.z); nearest = Math.min(nearest, far); if (far < 9) near++;
    });
    // Stopped with them on you fills it fast, being boxed in fills it, a clear road empties it
    this.meter = clamp(this.meter + dt * (me.speed < 12 && nearest < 24 ? 0.14 : near >= 2 ? 0.045 * near : near ? 0.022 : nearest > 22 ? -0.06 : -0.02), 0, 1);
    this.peak = Math.max(this.peak, this.meter);
  }
}
/** Escaped: places 1 to 3 by how full the meter ever got. */
export const chasePlace = (peak: number): number => (peak >= 1 ? 4 : peak < 0.35 ? 1 : peak < 0.65 ? 2 : 3);
/** Seconds a chase lasts. */
export const CHASE_TIME = 80;
