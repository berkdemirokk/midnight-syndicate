/** Finds more places for narrow lanes (src/race/bypass.ts) on a road: drives every bend with room for one both ways and prints the seconds won.
 *  usage: npx tsx tools/bypass_find.ts coast tokyo */
import { LANE_W, bypassesOf, type Bypass } from '../src/race/bypass';
import { PLACES, type PlaceId } from '../src/race/place';
import { rampSpots } from '../src/race/ramps';
import { CarSim, KAGERO, Rival, Track } from '../src/race/sim';
const HALF = 7.5, LEAST = 60, MOST = 2, APART = 420, HOUSE = 11;
function bypassSpots(t: Track, ramps: readonly { s: number }[] = [], every = false): Bypass[] {
  const L = t.length, place = PLACES[t.place], near = HALF + place.walk, far = near + LANE_W, out: Bypass[] = [];
  const k = (s: number): number => t.k[Math.floor((((s % L) + L) % L) / t.step) % t.n];
  /** Room for the lane, and for a row of houses behind it, before the next street begins. */
  const room = (s: number, side: number): boolean => {
    if (k(s) * side > 1 / (far + 9)) return false; // the bend is too tight to have an inside
    const p = t.at(s, side * (far + 2)), i0 = Math.floor(s / t.step);
    for (let i = 0; i < t.n; i += 2) { const off = Math.abs(i - i0), way = Math.min(off, t.n - off) * t.step; if (way > 70 && Math.hypot(t.x[i] - p.x, t.z[i] - p.z) < near + HOUSE) return false; }
    return true;
  };
  const fits = (a: number, b: number, side: 1 | -1): boolean => {
    if (a < 170 || b > L - 150) return false;
    if (side < 0 && place.sea && a < place.sea + 20) return false;
    if (place.lots.some(l => (l.side === side || l.what === 'rail') && b > l.s - 8 && a < l.s + l.len + 8)) return false;
    if (ramps.some(r => b > r.s - 40 && a < r.s + 95)) return false;
    for (let s = a; s <= b; s += 6) if (!room(s, side)) return false;
    return true;
  };
  // Every stretch is weighed by the metres it saves; the best ones are taken first
  const all: (Bypass & { saves: number })[] = [];
  for (let a = 170; a < L - 150 - LEAST; a += every ? 12 : 8) for (const len of [200, 230, 260]) {
    let turn = 0; for (let s = a; s < a + len; s += t.step) turn += k(s) * t.step;
    const side = turn > 0 ? 1 : -1, saves = Math.abs(turn) * ((near + far) / 2); if (Math.abs(turn) < 0.35 || !fits(a, a + len, side)) continue;
    all.push({ a, b: a + len, side, near, far, kind: 0, saves: saves - len * 0.03 });
  }
  if (every) return all;
  all.sort((x, y) => y.saves - x.saves);
  for (const { saves: _, ...c } of all) if (out.length < MOST && out.every(o => c.a > o.b + APART / 2 || c.b < o.a - APART / 2)) out.push(c);
  return out.sort((x, y) => x.a - y.a);
}
for (const p of process.argv.slice(2) as PlaceId[]) { const t = new Track(p), all = bypassSpots(t, rampSpots(t), true), res: string[] = [], good: { a: number; b: number; side: number; g: number }[] = [];
  const run = (keen: number, skill: number, a: number, b: number): [number, number] => { const c = new CarSim(KAGERO), r = new Rival(c, skill, 0); r.keen = keen; c.place(t, a - 200, 0); c.lap = 0; let time = 0, t0 = 0, hits = 0, h = 0; c.vx = -Math.sin(c.h) * 30; c.vz = -Math.cos(c.h) * 30;
    while (time < 60) { c.step(1 / 60, t, r.drive(t, [c], c, time)); time += 1 / 60; if (!t0 && c.s > a - 60 && c.s < a) t0 = time; if (c.hit > h + 0.15) hits++; h = c.hit; if (t0 && c.s > b + 60) break; } return [time - t0, hits]; };
  for (const c of all) { t.bypass.length = 0; t.bypass.push(c); const m = run(0, 0.95, c.a, c.b), x = run(1, 0.95, c.a, c.b), y = run(1, 1, c.a, c.b); if (x[1] || y[1]) continue; good.push({ a: c.a, b: c.b, side: c.side, g: m[0] - x[0] }); }
  good.sort((x, y) => y.g - x.g); const pick: typeof good = bypassesOf(p).map(w => ({ a: w.a, b: w.b, side: w.side, g: NaN })); /* the ones already cut stay */ for (const g of good) if (pick.length < 4 && g.g > -0.15 && pick.every(o => g.a > o.b + 90 || g.b < o.a - 90)) pick.push(g);
  console.log(p, Math.round(t.length), all.length, good.length, JSON.stringify(pick.map(g => [g.a, g.b, g.side, +g.g.toFixed(2)]))); }
