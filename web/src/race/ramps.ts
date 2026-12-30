/** Where the jump ramps stand and what kind each is: a pure function of the road, so every phone has the same ones. No DOM. */
import { PLACES, climbAt } from './place';
import type { Track } from './sim';

/** low: a hop. big: a long flight. twist: the deck banks, and the car rolls once round in the air. */
export type RampKind = 'low' | 'big' | 'twist';
/** s: metres along the lap at the foot; d: middle, metres right of the centre line; the deck rises `high` over `len`. */
export interface Ramp { s: number; d: number; half: number; len: number; high: number; kind: RampKind }
export const RAMP = { half: 1.7, len: 7, high: 1.15 };
export const BIG = { half: 1.7, len: 10, high: 1.9 };
const GRAVITY = 9.81;
/** The climb rate and the seconds in the air off the lip at v m/s. The long ones are capped so the wheels stay about 4.7 m up: the sets over the road keep 6.2 m. */
export const launch = (kind: RampKind, high: number, v: number, boosting: boolean): { vy: number; hang: number } => {
  const up = kind === 'low' ? 1.8 + v * 0.042 + (boosting ? 0.6 : 0) : Math.min(7.4, 2.6 + v * 0.068 + (boosting ? 0.6 : 0));
  const vy = up * Math.min(1, v / 25);
  return { vy, hang: (vy + Math.sqrt(vy * vy + 2 * GRAVITY * high)) / GRAVITY };
};
/** A twisted ramp turns the car over only with air enough to come round; slower it is a plain hop. */
export const ROLLS = 1.1;
/** Metres of straight road needed before the foot and after it (the flight at full nitro and room to brake), the flight itself and how far the straight line may leave the road. */
const NEED = { low: { len: RAMP.len, before: 36, after: 96, flight: 85, sway: 2.2 }, long: { len: BIG.len, before: 36, after: 170, flight: 140, sway: 3.6 } };
const APART = 340, MOST = 3;

export function rampSpots(t: Track): Ramp[] {
  const L = t.length, place = PLACES[t.place], at = (s: number): number => Math.floor((((s % L) + L) % L) / t.step) % t.n;
  const clear = (s: number, need: typeof NEED.low): boolean => {
    const { len, before, after, flight, sway } = need;
    if (s < 170 || s > L - Math.max(150, flight + 40)) return false; // the grid and the run to the line
    if (place.tram && s - before < place.tram) return false; // under its wire
    if (place.climb) { const h0 = climbAt(t.place, t.fwd(((s - before) % L + L) % L), L); for (let m = -before; m <= len + flight + 40; m += 10) if (Math.abs(climbAt(t.place, t.fwd((((s + m) % L) + L) % L), L) - h0) > 0.4) return false; } // only where the road is level: the flight is drawn flat
    if (place.lots.some(l => l.what === 'rail' && s > l.s - after && s < l.s + l.len + before)) return false; // a bridge over the road
    if (t.bypass.some(b => b.b > s - 30 && b.a < s + flight + 5)) return false; // never at a side lane's mouth
    for (let m = -before; m <= after; m += 3) { const i = at(s + m); if (Math.abs(t.k[i]) > 0.003 || (m >= 0 && t.v[i] < 42)) return false; }
    // Nobody can steer in the air: the line off the lip has to stay over the road
    const lip = at(s + len), tx = t.tx[lip], tz = t.tz[lip];
    for (let m = 0; m <= flight; m += 3) { const i = at(s + len + m); if (Math.abs((t.x[i] - t.x[lip]) * -tz + (t.z[i] - t.z[lip]) * tx) > sway) return false; }
    return true;
  };
  const out: Ramp[] = [];
  const free = (s: number): boolean => out.every(r => Math.abs(s - r.s) >= APART);
  /** The next spot from `from`, a little into the straight where there is room. */
  const find = (need: typeof NEED.low): number => { for (let s = 170; s < L - 150; s += 6) if (free(s) && clear(s, need)) return free(s + 18) && clear(s + 18, need) ? s + 18 : s; return -1; };
  // The long ones first, where the road has room for them: one of each, and which comes first is the road's own affair
  const first: RampKind = Object.keys(PLACES).indexOf(t.place) % 2 ? 'twist' : 'big';
  for (const kind of [first, first === 'big' ? 'twist' : 'big'] as const) { const s = find(NEED.long); if (s >= 0) out.push({ s, d: 0, ...BIG, kind }); }
  while (out.length < MOST) { const s = find(NEED.low); if (s < 0) break; out.push({ s, d: 0, ...RAMP, kind: 'low' }); }
  out.sort((a, b) => a.s - b.s); out.forEach((r, i) => { r.d = i % 2 ? -0.7 : 0.7; });
  return out;
}
