/** The chase: police cars that close in and box you, and the meter that says how near you are to being caught. No DOM. */
import { island, through, type Bypass } from './bypass';
import type { Vehicle } from './traffic';
import { CarSim, type Spec, type Track } from './sim';

/** Seconds of one round, and how many of them they spend on your bumper. */
const PRESS = [18, 12] as const;
/** Where each car wants to be, metres along from and across from the one it hunts: one on a rear corner, one alongside where you can see it, one to get in front. */
const ROLES = [[1, -3.7], [4.5, 3.7], [13, 0]] as const;
/** Centre to centre across the road while alongside: two metres of air between the flanks, so none fills the picture. */
const CLEAR = 3.7;
/** How hard they run when behind: engine, grip and the share of the road's safe speed they dare. This is what lets them draw level. */
const HOT = { engine: 1.22, top: 1.1, grip: 1.12, pace: 1.14 };
/** When the roadblocks of the harder chases go up, seconds, and how far ahead of you. */
const BLOCKS = [24, 52], AHEAD = 230;
/** Hands off this long, seconds, and they have you, as long as they can see you: no driver, no getaway. */
const LET_GO = 4, SIGHT = 120;
/** Two cars are easier to shake than three; three that now draw level press a little less each. */
const PAIR = 0.75, TRIO = 0.82;
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
const clamp = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

/** Behind the island of w, not on the road beside it. */
const inside = (w: Bypass, c: CarSim): boolean => island(w, c.s) > 0 && c.d * w.side > (7.5 + w.near) / 2;

export class Police {
  readonly cars: CarSim[] = [];
  /** 0 clear, 1 caught; and the fullest it has been */
  meter = 0; peak = 0;
  /** the roadblock on the road now (two cars across it), which side is left open (+1 right) and how many have gone up */
  readonly block: CarSim[] = []; gap = 1; blocks = 0; blockAt = 0; private readonly due: number[];
  constructor(track: Track, spec: Spec, count: number) {
    // Much the same car as yours, a touch quicker: nitro and the corners are how you get away
    const own: Spec = { ...spec, engine: spec.engine * HOT.engine, top: spec.top * HOT.top, grip: spec.grip * HOT.grip, mass: 1800 };
    this.due = count >= 3 ? [...BLOCKS] : [];
    for (let i = 0; i < count; i++) { const c = new CarSim(own); c.place(track, -24 - 13 * i, i % 2 ? 2.8 : -2.8); c.lap = -1; this.cars.push(c); }
  }
  step(dt: number, t: Track, me: CarSim, traffic: Vehicle[], clock: number): void {
    const L = t.length; let near = 0, nearest = 1e9;
    if (this.block.length && (((me.s - this.blockAt + L * 1.5) % L) - L / 2) > 60) { this.block.length = 0; me.detour = undefined; }
    if (!this.block.length && clock >= (this.due[0] ?? 1e9)) {
      this.due.shift(); this.blockAt = (me.s + AHEAD) % L; const by = t.way(this.blockAt); if (by) this.blockAt = by.b + 40; // never beside a side lane, which would lead round it
      const h = t.halfAt(this.blockAt); // the opening stays a car and a half wide however narrow the street: the two cars move over, the outer one onto the pavement
      this.gap = this.blocks++ % 2 ? -1 : 1; me.detour = { s: this.blockAt, d: this.gap * (h - 2.6) };
      for (const d of [h - 13.1, h - 8.5]) { const c = new CarSim({ ...this.cars[0].spec, mass: 14000 }); c.place(t, this.blockAt, this.gap * d); c.h += Math.PI / 2; this.block.push(c); }
    }
    this.cars.forEach((c, i) => {
      // They press for a while, then drop back: the breather is when the meter falls
      const [on, across] = ROLES[i % ROLES.length], along = (clock + i * 2) % PRESS[0] < PRESS[1] ? on : -14, gap = ((me.s - c.s + L * 1.5) % L) - L / 2, v = c.speed;
      // Left far behind, a car rejoins well back, out of sight
      if (gap > 130) { c.place(t, (me.s - 85 - 12 * i + L) % L, across); const p = t.at(c.s, c.d); c.vx = -Math.sin(p.h) * me.speed; c.vz = -Math.cos(p.h) * me.speed; }
      const look = 9 + v * 0.5, close = Math.abs(gap) < 25, edge = Math.min(5.6, t.halfAt(c.s) - 1.2); let d = close ? me.d + across : me.d * 0.5;
      // no room that side of you: take the other; the one that gets in front only moves over once it is past
      if (close && across && Math.abs(me.d + across) > edge) d = me.d - across;
      if (!across && close && gap > -7) d = me.d > 0 ? me.d - CLEAR : me.d + CLEAR;
      for (const o of traffic) { const g = ((o.s - c.s + L * 1.5) % L) - L / 2; if (g > -4 && g < 12 + (v - o.dir * o.v) * 1.2 && Math.abs(o.d - d) < 2.6) d = o.d - Math.sign(o.d) * 2.9; }
      for (const o of this.block) { const g = ((o.s - c.s + L * 1.5) % L) - L / 2; if (g > -4 && g < 60) d = this.gap * Math.min(5, edge - 0.6); }
      // Into the side lane after you while the island is still ahead; beside it, the side a car is on decides
      const w = t.way(c.s + look) ?? t.way(c.s), lane = w && (island(w, c.s) > 0 ? inside(w, c) : gap > 0 && t.way(me.s) === w && inside(w, me));
      const p = t.at(c.s + look, lane ? through(w, c.s + look, clamp(d, -edge, edge)) : clamp(d, -edge, edge)), going = v > 5 ? Math.atan2(-c.vx, -c.vz) : c.h;
      const want = Math.min(t.v[Math.floor((c.s + v * 0.3) / t.step) % t.n] * (c.spec.wet ? 1.05 : HOT.pace), Math.max(me.speed < 8 ? 0 : 14, me.speed + clamp((gap + along) * 0.7, -12, 13)), me.speed < 8 ? Math.max(0, (gap - 4) * 1.5) : 99);
      c.step(dt, t, { steer: clamp(-wrap(Math.atan2(-(p.x - c.x), -(p.z - c.z)) - going) * 3.2, -0.93, 0.93), throttle: v < want ? 1 : 0, brake: v > want + 3 ? Math.min(1, (v - want) / 8) : 0, nitro: false });
      if (c.spin > 0) return;
      const far = Math.hypot(c.x - me.x, c.z - me.z); nearest = Math.min(nearest, far); if (far < 9) near++;
    });
    // Stopped with them on you fills it fast, being boxed in fills it, a clear road empties it; a car nobody is driving fills it near or not
    const hunt = this.cars.length < 3 ? PAIR : TRIO, fill = me.speed < 12 && nearest < 24 ? 0.14 : near >= 2 ? 0.015 * near * hunt : near ? 0.01 * hunt : nearest > 14 ? -0.055 : -0.02;
    this.meter = clamp(this.meter + dt * (me.untouched > LET_GO && nearest < SIGHT ? Math.max(0.07, fill) : fill), 0, 1);
    this.peak = Math.max(this.peak, this.meter);
  }
}
/** Escaped: places 1 to 3 by how full the meter ever got. */
export const chasePlace = (peak: number): number => (peak >= 1 ? 4 : peak < 0.35 ? 1 : peak < 0.65 ? 2 : 3);
/** Seconds a chase lasts. */
export const CHASE_TIME = 80;
