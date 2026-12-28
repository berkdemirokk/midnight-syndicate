/** Light things that fly when a car hits them: cones, plastic barriers, crates, boards. Placed from the road alone; no DOM. */
import { ROAD, type CarSim, type Near, type Track } from './sim';

export const CONE = 0, BARRIER = 1, CRATE = 2, BOARD = 3;
/** 0 standing, 1 flying, 2 lying where it stopped. */
export class Smash {
  readonly n: number; readonly kind: Uint8Array; readonly state: Uint8Array;
  /** where each is, its turn and how far it has tipped over */
  readonly x: Float32Array; readonly y: Float32Array; readonly z: Float32Array; readonly h: Float32Array; readonly tip: Float32Array;
  private readonly vx: Float32Array; private readonly vy: Float32Array; private readonly vz: Float32Array; private readonly at: Int32Array;
  private readonly found: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 };
  /** for the sound: how many the player has hit and how hard the last one was, 0 to 1; flying: how many are moving */
  knocks = 0; power = 0; flying = 0;

  constructor(t: Track) {
    const list: number[][] = [], L = t.length, put = (kind: number, s: number, d: number, up = 0): void => { const p = t.at(s, d); list.push([kind, p.x, up, p.z, p.h]); };
    for (const r of t.ramps) {
      for (const e of [-1, 1]) { for (const back of [10, 6]) put(CONE, r.s - back, r.d + e * (r.half + 0.3)); put(BOARD, r.s - 13, e * 5.9); }
    }
    for (let s = 150, k = 0; s < L - 90; s += 95, k++) {
      if (Math.abs(t.k[Math.floor(s / t.step) % t.n]) > 0.005 || t.ramps.some(r => Math.abs(r.s - s) < 45)) continue;
      const side = k % 2 ? 1 : -1, what = k % 3; if (t.way(s)?.side === side || t.way(s + 11)?.side === side) continue; // the way into a side lane stays clear
      if (what === 0) for (let i = 0; i < 4; i++) put(CONE, s + i * 3.5, side * 6.1);
      else if (what === 1) for (let i = 0; i < 3; i++) put(BARRIER, s + i * 2.1, side * 6.3);
      else { put(CRATE, s, side * 6.2); put(CRATE, s + 0.8, side * 6.15); put(CRATE, s + 0.4, side * 6.2, 0.65); }
    }
    const n = (this.n = list.length), F = (): Float32Array => new Float32Array(n);
    this.kind = new Uint8Array(n); this.state = new Uint8Array(n); this.at = new Int32Array(n).fill(-1);
    this.x = F(); this.y = F(); this.z = F(); this.h = F(); this.tip = F(); this.vx = F(); this.vy = F(); this.vz = F();
    list.forEach(([kind, x, y, z, h], i) => { this.kind[i] = kind; this.x[i] = x; this.y[i] = y; this.z[i] = z; this.h[i] = h; });
  }

  step(dt: number, t: Track, cars: readonly CarSim[], player: CarSim): void {
    for (const c of cars) this.hit(c, c === player);
    if (!this.flying) return;
    for (let i = 0; i < this.n; i++) {
      if (this.state[i] !== 1) continue;
      this.vy[i] -= 9.81 * dt; this.x[i] += this.vx[i] * dt; this.y[i] += this.vy[i] * dt; this.z[i] += this.vz[i] * dt;
      const spin = Math.hypot(this.vx[i], this.vz[i]); this.h[i] += spin * dt * 0.25; this.tip[i] += spin * dt * 0.45;
      // never into the houses
      const n = t.near(this.x[i], this.z[i], this.at[i], this.found), over = Math.abs(n.d) - (ROAD / 2 - 0.3); this.at[i] = n.i;
      if (over > 0) { const g = Math.sign(n.d), nx = -n.tz * g, nz = n.tx * g, out = this.vx[i] * nx + this.vz[i] * nz; this.x[i] -= nx * over; this.z[i] -= nz * over; if (out > 0) { this.vx[i] -= 1.4 * out * nx; this.vz[i] -= 1.4 * out * nz; } }
      if (this.y[i] > 0) continue;
      this.y[i] = 0; this.vy[i] = this.vy[i] < -2 ? -this.vy[i] * 0.3 : 0;
      const k = Math.exp(-dt * 30); this.vx[i] *= k; this.vz[i] *= k;
      if (!this.vy[i] && spin < 1) { this.state[i] = 2; this.flying--; this.tip[i] = Math.PI / 2; }
    }
  }

  private hit(c: CarSim, mine: boolean): void {
    if (c.y > 0.9) return; // over them
    const v = c.speed; if (v < 3) return;
    const fx = -Math.sin(c.h), fz = -Math.cos(c.h);
    for (let i = 0; i < this.n; i++) {
      if (this.state[i]) continue;
      const dx = this.x[i] - c.x, dz = this.z[i] - c.z; if (Math.abs(dx) + Math.abs(dz) > 4.5) continue;
      const along = dx * fx + dz * fz, side = dz * fx - dx * fz; if (Math.abs(along) > 2.4 || Math.abs(side) > 1.35) continue;
      // away with the car, a little quicker than it, up and off to whichever side it was caught; heavier things leave more slowly
      const k = this.kind[i] === BARRIER ? 0.75 : this.kind[i] === CONE ? 1.1 : 0.9, out = (Math.sign(side) || 1) * (1.5 + v * 0.05 + (i % 3));
      this.vx[i] = c.vx * k - fz * out; this.vz[i] = c.vz * k + fx * out; this.vy[i] = 2 + v * 0.07 + (i % 4) * 0.5;
      this.state[i] = 1; this.flying++;
      const keep = this.kind[i] === BARRIER ? 0.994 : 0.997; c.vx *= keep; c.vz *= keep;
      if (mine) { this.knocks++; this.power = Math.min(1, v / 55); }
    }
  }
}
