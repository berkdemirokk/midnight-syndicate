/** Everyday traffic: taxis and vans keeping their lane both ways round the loop. All of it is on the road before the start, so nothing ever appears in front of you. No DOM. */
import type { CarSim, Track } from './sim';

/** Lane centres, metres from the middle: with the race on the right, against it on the left. The middle of the road is always open. */
export const LANE = 3.9;
/** 40 to 60 km/h; one speed each way, so vehicles never run into each other. */
const PACE = { 1: 14.5, [-1]: 12 } as const;
export interface Vehicle { s: number; d: number; dir: 1 | -1; v: number; kind: number; x: number; z: number; h: number; }

export class Traffic {
  readonly cars: Vehicle[] = [];
  /** spacing: metres of road to each vehicle, per direction. */
  constructor(private readonly track: Track, seed: number, spacing = 230) {
    let h = seed | 0; const random = (): number => { h = (h + 0x6d2b79f5) | 0; let t = Math.imul(h ^ (h >>> 15), 1 | h); t ^= t + Math.imul(t ^ (t >>> 7), 61 | t); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
    const L = track.length, n = Math.floor(L / spacing);
    for (const dir of [1, -1] as const) for (let i = 0; i < n; i++) {
      const s = ((i + 0.6 * random()) * L) / n, kind = Math.floor(random() * 3);
      if (s < 190 || s > L - 70) continue; // the grid and the run off it stay clear
      const c: Vehicle = { s, d: dir * LANE, dir, v: PACE[dir], kind, x: 0, z: 0, h: 0 }; this.place(c); this.cars.push(c);
    }
  }
  private place(c: Vehicle): void { const p = this.track.at(c.s, c.d, c); if (c.dir < 0) c.h = p.h + Math.PI; }
  /** Drive on, wait behind whatever is stopped in the lane, and settle back after a shove. */
  step(dt: number, racers: CarSim[]): void {
    const L = this.track.length;
    for (const c of this.cars) {
      let want: number = PACE[c.dir];
      for (const r of racers) { const ahead = ((r.s - c.s) * c.dir + L * 1.5) % L - L / 2; if (ahead > 0 && ahead < 10 + c.v && Math.abs(r.d - c.d) < 2 && (r.speed < 4 || (c.dir > 0 && r.speed < c.v))) want = Math.min(want, ahead < 8 ? 0 : r.speed); }
      for (const o of this.cars) if (o !== c && o.dir === c.dir) { const ahead = ((o.s - c.s) * c.dir + L) % L; if (ahead < 14) want = Math.min(want, o.v); }
      c.v += Math.max(-14 * dt, Math.min(4 * dt, want - c.v)); c.s = (c.s + c.dir * c.v * dt + L) % L; c.d += (c.dir * LANE - c.d) * Math.min(1, dt * 0.8); this.place(c);
    }
  }
  /** A car against a vehicle: it is eased out to the side and pays in speed, once; it is never stopped dead. */
  contact(dt: number, me: CarSim): void {
    const t = this.track, L = t.length;
    if (me.y > 0.9) return; // over their roofs
    for (const c of this.cars) {
      const along = ((c.s - me.s + L * 1.5) % L) - L / 2, side = me.d - c.d; if (Math.abs(along) > (c.kind ? 4.9 : 4.6) || Math.abs(side) > 2.05) continue;
      const sg = Math.sign(side) || -c.dir, i = me.idx % t.n, tx = t.tx[i], tz = t.tz[i], move = Math.min(2.06 - Math.abs(side), 18 * dt) * sg;
      me.x -= tz * move; me.z += tx * move; me.d += move;
      const across = me.vz * tx - me.vx * tz; if (across * sg < 0) { me.vx += tz * across; me.vz -= tx * across; }
      const closing = (me.vx * tx + me.vz * tz - c.dir * c.v) * Math.sign(along), v = me.speed;
      if (me.bumped > 0 || closing < 4 || v < 1) continue;
      const k = Math.max(Math.min(v, 12), v * (c.dir < 0 ? 0.62 : 0.8)) / v; me.vx *= k; me.vz *= k;
      me.bumped = 1.2; me.hit = Math.max(me.hit, Math.min(1, 0.25 + closing / 60)); me.hitSide = -sg; me.kick = Math.max(-0.8, Math.min(0.8, me.kick - sg * 0.3)); c.d -= sg * 0.6; c.v *= 0.7;
    }
  }
}
