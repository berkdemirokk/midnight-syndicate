import test from 'node:test';
import assert from 'node:assert/strict';
import { CarSim, KAGERO, LAPS, Race, ROAD, Rival, Track, type Input } from '../src/race/sim';
import { PLACES, type PlaceId } from '../src/race/place';
const DT = 1 / 120, go: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };

test('track is a closed loop wide enough for its bends', () => {
  const t = new Track(); assert.ok(t.length > 1800 && t.length < 3000, `length ${t.length}`);
  const k = Math.max(...t.k.map(Math.abs)); assert.ok(1 / k > ROAD * 1.6, `tightest radius ${1 / k}`);
  for (const s of [10, 500, 1500]) { const p = t.at(s, 3), n = t.near(p.x, p.z, -1); assert.ok(Math.abs(n.d - 3) < 0.15 && Math.abs(n.s - s) < 1.5, `${s}: ${n.s} ${n.d}`); }
});
test('steer +1 turns right', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 60, 0); for (let i = 0; i < 240; i++) c.step(DT, t, go); const d = c.d;
  for (let i = 0; i < 60; i++) c.step(DT, t, { ...go, steer: 1 }); assert.ok(c.d > d + 0.5, `${d} -> ${c.d}`);
});
test('pace: 0-100 km/h between 2.5 and 4 s', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 40, 0); let s = 0; while (c.speed < 27.78 && s < 9) { c.step(DT, t, go); s += DT; } assert.ok(s > 2.5 && s < 4, `${s}`);
});
test('a wall never lets a car through', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 40, 0); for (let i = 0; i < 120 * 30; i++) { c.step(DT, t, { ...go, steer: 1, nitro: true }); assert.ok(Math.abs(c.d) <= ROAD / 2 && Number.isFinite(c.x)); }
});
test('rivals finish; a player who drives like a rival finishes; holding only the throttle does not win', () => {
  for (const kind of ['driver', 'throttle'] as const) {
    const r = new Race(), auto = new Rival(r.player, 0.97, 3.2); let slow = 0;
    for (let i = 0; i < 120 * 240 && r.phase !== 'finish'; i++) { r.step(DT, kind === 'driver' ? auto.drive(r.track, r.cars, r.player, r.clock) : go); if (r.clock > 6 && Math.min(...r.rivals.map(q => q.car.speed)) < 4) slow++; }
    console.log(kind, 'time', r.player.done.toFixed(1), 'place', r.result, 'rivals', r.rivals.map(q => q.car.done.toFixed(1)).join(' '), 'slow frames', slow);
    if (kind === 'driver') { assert.equal(r.phase, 'finish'); assert.ok(r.player.lap >= LAPS); assert.ok(slow < 60); } else assert.ok(r.result !== 1);
  }
});
test('a quick player who spends the nitro can win', () => {
  const r = new Race(), auto = new Rival(r.player, 1.06, 3.2);
  while (r.phase !== 'finish' && r.clock < 240) { const inp = auto.drive(r.track, r.cars, r.player, r.clock); inp.nitro = r.player.nitro > 0.15 && Math.abs(r.track.k[r.player.idx]) < 0.004; r.step(DT, inp); }
  console.log('quick time', r.player.done.toFixed(1), 'place', r.result, 'rivals', r.rivals.map(q => q.car.done.toFixed(1)).join(' ')); assert.ok(r.result === 1);
});

test('every place: a closed loop of the right length, clear of itself, every bend drivable, and a rival gets round', () => {
  for (const id of Object.keys(PLACES) as PlaceId[]) {
    const t = new Track(id); assert.ok(t.length > 1800 && t.length < 3000, `${id} length ${t.length}`);
    assert.ok(Math.hypot(t.x[0] - t.x[t.n - 1], t.z[0] - t.z[t.n - 1]) < t.step * 1.5, `${id} open`);
    assert.ok(1 / Math.max(...t.k.map(Math.abs)) > ROAD * 1.6, `${id} bend too tight`);
    // stretches more than 140 m apart along the lap keep room for two rows of houses between them
    for (let i = 0; i < t.n; i += 3) for (let j = i + 70; j < t.n; j += 3) { if (t.n - (j - i) < 70) continue; const d = Math.hypot(t.x[i] - t.x[j], t.z[i] - t.z[j]); assert.ok(d >= 45, `${id}: ${d.toFixed(0)} m between ${i * 2} and ${j * 2}`); }
    const r = new Race(undefined, 1, undefined, 1, id), auto = new Rival(r.player, 0.97, 3.2); let slow = 0;
    while (r.phase !== 'finish' && r.clock < 200) { r.step(DT, auto.drive(r.track, r.cars, r.player, r.clock)); if (r.clock > 6 && r.player.speed < 4) slow++; }
    assert.equal(r.phase, 'finish', `${id}: no lap`); assert.ok(slow < 60, `${id}: stuck ${slow}`);
  }
});
