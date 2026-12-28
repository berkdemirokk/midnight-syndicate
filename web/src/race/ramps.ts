/** Where the jump ramps stand: a pure function of the road, so every phone has the same ones. No DOM. */
import { PLACES } from './place';
import type { Track } from './sim';

/** s: metres along the lap at the foot; d: middle, metres right of the centre line; the deck rises `high` over `len`. */
export interface Ramp { s: number; d: number; half: number; len: number; high: number }
export const RAMP = { half: 1.7, len: 7, high: 1.15 };
/** Metres of straight road needed before the foot and after it: the approach, the flight at full nitro and room to brake. */
const BEFORE = 36, AFTER = 96, APART = 340, MOST = 3, FLIGHT = 85, SWAY = 2.2;

export function rampSpots(t: Track): Ramp[] {
  const L = t.length, place = PLACES[t.place], at = (s: number): number => Math.floor((((s % L) + L) % L) / t.step) % t.n;
  const clear = (s: number): boolean => {
    if (s < 170 || s > L - 150) return false; // the grid and the run to the line
    if (place.tram && s - BEFORE < place.tram) return false; // under its wire
    if (place.lots.some(l => l.what === 'rail' && s > l.s - AFTER && s < l.s + l.len + BEFORE)) return false; // a bridge over the road
    for (let m = -BEFORE; m <= AFTER; m += 3) { const i = at(s + m); if (Math.abs(t.k[i]) > 0.003 || (m >= 0 && t.v[i] < 42)) return false; }
    // Nobody can steer in the air: the line off the lip has to stay over the road
    const lip = at(s + RAMP.len), tx = t.tx[lip], tz = t.tz[lip];
    for (let m = 0; m <= FLIGHT; m += 3) { const i = at(s + RAMP.len + m); if (Math.abs((t.x[i] - t.x[lip]) * -tz + (t.z[i] - t.z[lip]) * tx) > SWAY) return false; }
    return true;
  };
  const out: Ramp[] = [];
  for (let s = 170; s < L - 150 && out.length < MOST; s += 6) {
    if ((out.length && s - out[out.length - 1].s < APART) || !clear(s)) continue;
    out.push({ s: clear(s + 18) ? s + 18 : s, d: out.length % 2 ? -0.7 : 0.7, ...RAMP }); // a little into the straight where there is room
  }
  return out;
}
