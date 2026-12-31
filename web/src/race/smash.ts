/** Light things that fly when a car hits them. On the road, only what really stands in a road: cones, plastic barriers, crates, boards, the short
 *  fence before a side lane. On the pavement just behind the kerb, what each city has there: simit carts and tea tables in Istanbul, drink machines
 *  in Japan, a red parasol over its bench in Kyoto, parked scooters in Italy, Rome's iron fountain, café tables, bins, stands. A car's centre stops
 *  a metre short of the kerb, so those break when a car scrapes the wall beside them. Placed from the road alone; no DOM. */
import { outer } from './bypass';
import { PLACES, TUNNEL, type PlaceId } from './place';
import { type CarSim, type Near, type Track } from './sim';

export const CONE = 0, BARRIER = 1, CRATE = 2, BOARD = 3, POST = 4, RAIL = 5, PIECE = 6;
export const CART = 0, TEA = 1, VENDING = 2, SCOOTER = 3, PARASOL = 4, NASONE = 5, CAFE = 6, BINS = 7, NEWS = 8, MARKET = 9;
const H = 7.5, KERB = 0.16; // H is ROAD / 2, written out: sim.ts imports this file, so ROAD is not there yet when this line runs
/** By thing: metres behind the kerb, turned to face the road, and where its pieces sit (the thing's own frame, +z its front). */
const THING: [number, boolean, [number, number, number][]][] = [
  [0.95, true, [[0, 0.95, 0], [0, 2.2, 0], [-0.35, 0.3, 0.4], [-0.35, 0.3, -0.4]]], [0.75, true, [[0, 0.4, 0], [-0.62, 0.25, 0], [0.62, 0.25, 0]]],
  [1.45, true, [[0, 1, 0]]], [0.6, false, [[0, 0.6, 0]]], [1, true, [[0, 0.35, 0], [1.2, 1.9, 0]]], [0.55, true, [[0, 0.6, 0]]],
  [1.5, true, [[0, 0.45, 0], [0, 2.5, 0], [0.75, 0.45, 0.2], [-0.6, 0.45, 0.5]]], [0.7, true, [[-0.24, 0.45, 0], [0.24, 0.45, 0]]],
  [1, true, [[0, 0.8, 0], [0, 2.1, 0]]], [0.8, true, [[-0.6, 0.3, 0], [0, 0.3, 0], [0.6, 0.3, 0]]],
];
/** What each city has on its pavements, in turn down the road. */
const KERBSIDE: Record<PlaceId, number[]> = {
  coast: [TEA, CART, BINS, NEWS], beyoglu: [CART, TEA, NEWS, BINS], galata: [TEA, CART, NEWS, BINS], balat: [TEA, MARKET, CART, BINS], yildirim: [CART, MARKET, TEA, BINS],
  nisantasi: [CAFE, CART, BINS, NEWS], bagdat: [CAFE, CART, NEWS, BINS], izmir: [CAFE, CART, BINS, NEWS], ankara: [CART, TEA, NEWS, BINS],
  tokyo: [VENDING, BINS, VENDING], osaka: [VENDING, MARKET, VENDING], kyoto: [PARASOL, VENDING, PARASOL],
  napoli: [SCOOTER, CAFE, MARKET, SCOOTER], uludag: [], como: [CAFE, SCOOTER, MARKET], roma: [NASONE, CAFE, SCOOTER],
};
/** A thing on the pavement: what it is, where, and which of the pieces below are its own. */
export interface Thing { what: number; s: number; d: number; rot: number; first: number; n: number; }

/** 0 standing, 1 flying, 2 lying where it stopped. */
export class Smash {
  readonly n: number; readonly kind: Uint8Array; readonly state: Uint8Array; readonly things: Thing[] = [];
  /** where each is, its turn and how far it has tipped over */
  readonly x: Float32Array; readonly y: Float32Array; readonly z: Float32Array; readonly h: Float32Array; readonly tip: Float32Array;
  private readonly vx: Float32Array; private readonly vy: Float32Array; private readonly vz: Float32Array; private readonly at: Int32Array;
  /** pieces of one thing share a number and go together; 0: on its own */
  private readonly group: Int16Array;
  private readonly found: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 };
  /** for the sound: how many the player has hit and how hard the last one was, 0 to 1; flying: how many are moving */
  knocks = 0; power = 0; flying = 0;

  constructor(readonly track: Track) {
    const t = track, list: number[][] = [], L = t.length, put = (kind: number, s: number, d: number, up = 0, group = 0): void => { const p = t.at(s, d); list.push([kind, p.x, up, p.z, p.h, group]); };
    for (const r of t.ramps) {
      for (const e of [-1, 1]) { for (const back of [10, 6]) put(CONE, r.s - back, r.d + e * (r.half + 0.3)); put(BOARD, r.s - 13, e * 5.9); }
    }
    for (let s = 150, k = 0; s < L - 90; s += 95, k++) {
      if (Math.abs(t.k[Math.floor(s / t.step) % t.n]) > 0.005 || t.ramps.some(r => Math.abs(r.s - s) < 45)) continue;
      if (PLACES[t.place].street.wild || (typeof t.halfAt === 'function' && t.halfAt(s) < 5.5)) continue; // no road works on a mountain road, and none to fill a narrow lane
      const side = k % 2 ? 1 : -1, what = k % 3; if (t.way(s)?.side === side || t.way(s + 11)?.side === side) continue; // the way into a side lane stays clear
      if (what === 0) for (let i = 0; i < 4; i++) put(CONE, s + i * 3.5, side * 6.1);
      else if (what === 1) for (let i = 0; i < 3; i++) put(BARRIER, s + i * 2.1, side * 6.3);
      else { put(CRATE, s, side * 6.2); put(CRATE, s + 0.8, side * 6.15); put(CRATE, s + 0.4, side * 6.2, 0.65); }
    }
    let g = 0;
    // before a side lane opens, along the edge it opens from; over before the kerb does, so the way in stays clear
    for (const b of t.bypass) {
      if (b.a < 80 || t.ramps.some(r => Math.abs(r.s - b.a) < 45)) continue;
      for (let i = 0; i < 3; i++) { const s = b.a - 12 + i * 3.6, d = b.side * (outer(b, s) - 0.6); g++; put(POST, s, d, 0, g); put(RAIL, s + 1.7, d, 0.6, g); }
    }
    // The pavement: the free spot at the end of each stretch between two lamps (after the parked cars, before the next post), about one every 300 m
    const sp = L / Math.round(L / 26), place = PLACES[t.place], turn = KERBSIDE[t.place];
    for (let i = 3, k = 0, last = -999; turn.length && (i + 1) * sp < L && list.length <= 112; i++) {
      const side = k % 2 ? -1 : 1, s = 6 + (side > 0 ? sp / 2 : 0) + i * sp + 23.9 - sp;
      if (s < 70 || s - last < (t.place === 'kyoto' ? 140 : 300) || (t.fwd(s) > TUNNEL[t.place][0] - 3 && t.fwd(s) < TUNNEL[t.place][1] + 3) || [-10, 0, 10].some(o => Math.abs(t.k[Math.floor((s + o) / t.step) % t.n]) > (t.place === 'kyoto' ? 0.03 : 0.0045)) /* Kyoto's lanes bend all the way round: its works stand on the gentler bends too */ || [-6, 0, 6].some(o => t.way(s + o)?.side === side) || t.ramps.some(r => Math.abs(r.s - s) < 45) || place.lots.some(l => l.side === (t.reverse ? -side : side) && t.fwd(s) > l.s - 3 && t.fwd(s) < l.s + l.len + 3) /* the town's lots are kept along the forward road */) continue;
      const what = turn[k++ % turn.length], [back, faces, pieces] = THING[what], d = side * (H + back), rot = faces ? (-side * Math.PI) / 2 : 0, c = Math.cos(rot), q = Math.sin(rot);
      last = s; g++; this.things.push({ what, s, d, rot, first: list.length, n: pieces.length });
      for (const [x, y, z] of pieces) put(PIECE, s - (-x * q + z * c), d + x * c + z * q, KERB + y, g);
    }
    const n = (this.n = list.length), F = (): Float32Array => new Float32Array(n);
    this.kind = new Uint8Array(n); this.state = new Uint8Array(n); this.at = new Int32Array(n).fill(-1); this.group = new Int16Array(n);
    this.x = F(); this.y = F(); this.z = F(); this.h = F(); this.tip = F(); this.vx = F(); this.vy = F(); this.vz = F();
    list.forEach(([kind, x, y, z, h, group], i) => { this.kind[i] = kind; this.x[i] = x; this.y[i] = y; this.z[i] = z; this.h[i] = h; this.group[i] = group; });
  }

  step(dt: number, t: Track, cars: readonly CarSim[], player: CarSim): void {
    for (const c of cars) this.hit(c, c === player);
    if (!this.flying) return;
    for (let i = 0; i < this.n; i++) {
      if (this.state[i] !== 1) continue;
      this.vy[i] -= 9.81 * dt; this.x[i] += this.vx[i] * dt; this.y[i] += this.vy[i] * dt; this.z[i] += this.vz[i] * dt;
      const spin = Math.hypot(this.vx[i], this.vz[i]); this.h[i] += spin * dt * 0.25; this.tip[i] += spin * dt * 0.45;
      // never into the houses; what starts on the pavement may stay on it
      const n = t.near(this.x[i], this.z[i], this.at[i], this.found), over = Math.abs(n.d) - (this.kind[i] === PIECE ? H + 2.6 : H - 0.3); this.at[i] = n.i;
      if (over > 0) { const g = Math.sign(n.d), nx = -n.tz * g, nz = n.tx * g, out = this.vx[i] * nx + this.vz[i] * nz; this.x[i] -= nx * over; this.z[i] -= nz * over; if (out > 0) { this.vx[i] -= 1.4 * out * nx; this.vz[i] -= 1.4 * out * nz; } }
      // a piece comes to rest a hand above the ground under it: its pivot is its middle
      const floor = this.kind[i] === PIECE ? (Math.abs(n.d) > H ? KERB : 0) + 0.25 : 0;
      if (this.y[i] > floor) continue;
      this.y[i] = floor; this.vy[i] = this.vy[i] < -2 ? -this.vy[i] * 0.3 : 0;
      const k = Math.exp(-dt * 30); this.vx[i] *= k; this.vz[i] *= k;
      if (!this.vy[i] && spin < 1) { this.state[i] = 2; this.flying--; this.tip[i] = Math.PI / 2; }
    }
  }

  private hit(c: CarSim, mine: boolean): void {
    if (c.y > 0.9) return; // over them
    const v = c.speed; if (v < 3) return;
    const fx = -Math.sin(c.h), fz = -Math.cos(c.h), scraping = Math.abs(c.d) > H - 1.3 && Math.abs(c.d) < H;
    for (let i = 0; i < this.n; i++) {
      if (this.state[i]) continue;
      const dx = this.x[i] - c.x, dz = this.z[i] - c.z; if (Math.abs(dx) + Math.abs(dz) > 5) continue;
      const along = dx * fx + dz * fz, side = dz * fx - dx * fz;
      // on the road, the car's own box; on the pavement, a car against the kerb on that side reaches over it
      if (Math.abs(along) > 2.4 || Math.abs(side) > (this.kind[i] !== PIECE ? 1.35 : scraping ? 3 : 0)) continue;
      // one knock for the whole thing, however many pieces it comes apart into
      const g = this.group[i]; for (let j = 0; j < this.n; j++) if ((j === i || (g && this.group[j] === g)) && !this.state[j]) this.launch(j, c, v, fx, fz, side);
      const keep = this.kind[i] === BARRIER ? 0.994 : g ? 0.996 : 0.997; c.vx *= keep; c.vz *= keep;
      if (mine) { this.knocks++; this.power = Math.min(1, v / 55); }
    }
  }
  /** Away with the car, a little quicker than it, up and off to whichever side it was caught; heavier things leave more slowly. */
  private launch(i: number, c: CarSim, v: number, fx: number, fz: number, side: number): void {
    const k = this.kind[i] === BARRIER || this.kind[i] === PIECE ? 0.75 : this.kind[i] === CONE ? 1.1 : 0.9, out = (Math.sign(side) || 1) * (1.5 + v * 0.05 + (i % 3));
    this.vx[i] = c.vx * k - fz * out; this.vz[i] = c.vz * k + fx * out; this.vy[i] = 2 + v * 0.07 + (i % 4) * 0.5;
    this.state[i] = 1; this.flying++;
  }
}
