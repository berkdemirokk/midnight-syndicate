import { test } from 'node:test'; import assert from 'node:assert/strict';
import { between, into, island, LANE_W, outer, wallAt } from '../src/race/bypass';
import { PLACES, type PlaceId } from '../src/race/place';
import { rampSpots } from '../src/race/ramps';
import { CarSim, KAGERO, Rival, Track } from '../src/race/sim';
const ids = Object.keys(PLACES) as PlaceId[], DT = 1 / 60;

test('every road has a side lane clear of the start, the finish, the water, the lots and the ramps', () => {
  for (const id of ids) {
    const t = new Track(id), p = PLACES[id]; assert.equal(t.bypass.length, 1, id);
    for (const w of t.bypass) {
      assert.ok(w.a > 170 && w.b < t.length - 150, id); if (w.side < 0) assert.ok(w.a > p.sea, `${id}: in the water`);
      assert.ok(!p.lots.some(l => (l.side === w.side || l.what === 'rail') && w.b > l.s && w.a < l.s + l.len), `${id}: through a building`);
      assert.ok(!rampSpots(t).some(r => w.b > r.s - 30 && w.a < r.s + 90), `${id}: at a ramp`);
      // no other stretch of road runs where the lane or its houses are
      for (let s = w.a; s < w.b; s += 5) { const q = t.at(s, w.side * wallAt(w, s)); for (let i = 0; i < t.n; i++) { const off = Math.abs(i - s / t.step), way = Math.min(off, t.n - off) * t.step; if (way > 80) assert.ok(Math.hypot(t.x[i] - q.x, t.z[i] - q.z) > 7.5 + p.walk, `${id}: two streets in one place`); } }
    }
  }
});
test('the lane opens and closes without a step and is one car wide and a half throughout', () => {
  for (const id of ids) { const w = new Track(id).bypass[0], e: [number, number, number] = [0, 0, 0];
    assert.ok(Math.abs(outer(w, w.a) - 7.5) < 1e-9 && island(w, w.a) === 0);
    for (let s = w.a; s < w.b; s += 1) { assert.ok(Math.abs(outer(w, s + 1) - outer(w, s)) < 0.4); if (into(w, s) > 81 && into(w, s + 1) > 81) { between(w, s, (w.near + w.far) / 2, e); assert.ok(e[2] === 1 && Math.abs(e[1] - e[0] - LANE_W) < 0.01); } } }
});
/** Drives one car from before the lane to past it. */
const run = (id: PlaceId, keen: number, seed = 0): { time: number; hits: number; far: number; done: boolean } => {
  const t = new Track(id), w = t.bypass[0], c = new CarSim(KAGERO), r = new Rival(c, 0.95, 0, seed); r.keen = keen; c.place(t, w.a - 150, 0); c.lap = 0; c.vx = -Math.sin(c.h) * 28; c.vz = -Math.cos(c.h) * 28; let time = 0, h = 0, hits = 0, far = 0;
  while (c.s < w.b + 60 && time < 40) { c.step(DT, t, r.drive(t, [c], c, time)); time += DT; if (c.hit > h + 0.15) hits++; h = c.hit; if (c.s > w.a && c.s < w.b) far = Math.max(far, c.d * w.side); } return { time, hits, far, done: c.s >= w.b + 60 };
};
test('a driver gets through the lane clean, and it is worth taking but no gift', () => {
  let won = 0; for (const id of ids) { const main = run(id, 0), side = run(id, 1), gain = main.time - side.time; assert.ok(side.done && !side.hits, `${id}: ${JSON.stringify(side)}`); assert.ok(side.far > new Track(id).bypass[0].near && main.far < 7.5, id); assert.ok(gain > -0.4 && gain < 1.6, `${id}: ${gain.toFixed(2)} s`); won += gain; }
  assert.ok(won / ids.length > 0.2, `mean ${(won / ids.length).toFixed(2)} s`);
});
test('no way of driving into the lane, its nose or its walls leaves a car outside or stuck', () => {
  const e: [number, number, number] = [0, 0, 0];
  for (const id of ids) for (const [from, d, steer] of [[-20, 6, 0], [20, 5, 0.3], [30, 11, -0.3], [36, 10.5, 0], [70, 0, 1], [90, 15, 0.5], [90, 15, -0.5]] as const) {
    const t = new Track(id), w = t.bypass[0], c = new CarSim(KAGERO); c.place(t, w.a + from, d * w.side); c.lap = 0; c.vx = -Math.sin(c.h) * 45; c.vz = -Math.cos(c.h) * 45;
    for (let i = 0; i < 60 * 4; i++) { c.step(DT, t, { steer: steer * w.side, throttle: 1, brake: 0, nitro: false }); c.walls(t); const b = t.way(c.s); if (b) between(b, c.s, c.d * b.side, e); const q = b ? c.d * b.side : Math.abs(c.d); assert.ok(Number.isFinite(c.x) && (b ? q < e[1] + 0.4 && q > e[0] - 0.4 : q < 7.9), `${id} from ${from}/${d}: ${c.d.toFixed(1)} at ${c.s.toFixed(0)}`); }
    // whoever hits the nose can drive on
    const r = new Rival(c, 0.9, 0), s0 = c.progress(t); for (let i = 0; i < 60 * 6; i++) c.step(DT, t, r.drive(t, [c], c, i * DT)); assert.ok(c.progress(t) - s0 > 40, `${id} from ${from}/${d}: stuck`);
  }
});
