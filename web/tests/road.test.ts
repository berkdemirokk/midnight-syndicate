import assert from 'node:assert/strict';
import { test } from 'node:test';
import { EVENTS, eventSpecs } from '../src/career';
import { Race, Rival, KAGERO, type Input } from '../src/race/sim';
import { chasePlace } from '../src/race/police';
import { LANE, Traffic } from '../src/race/traffic';
import { PLACES, type PlaceId } from '../src/race/place';
import { Track } from '../src/race/sim';

const DT = 1 / 60, idle: Input = { steer: 0, throttle: 0, brake: 0, nitro: false }, go: Input = { ...idle, throttle: 1 };

test('traffic: seeded, 40 to 60 km/h, clear of the grid, and the middle of the road always open', () => {
  for (const id of Object.keys(PLACES) as PlaceId[]) {
    const t = new Track(id), a = new Traffic(t, 7), b = new Traffic(t, 7); assert.deepEqual(a.cars, b.cars); assert.ok(a.cars.length >= 10);
    for (const c of a.cars) { assert.ok(c.s > 185 && c.s < t.length - 65, `${id} on the grid: ${c.s}`); assert.ok(c.v * 3.6 >= 40 && c.v * 3.6 <= 60); }
    for (let i = 0; i < 60 * 120; i++) a.step(DT, []);
    for (const c of a.cars) assert.ok(Math.abs(Math.abs(c.d) - LANE) < 0.1 && Math.sign(c.d) === c.dir);
  }
});
test('traffic: hitting one costs speed and never stops the car dead', () => {
  const r = new Race([KAGERO], 1, [], 2, 'coast', { traffic: true }), me = r.player, v = r.traffic!.cars.find(c => c.dir < 0)!;
  r.clock = 0.01; me.place(r.track, v.s - 25, v.d); const p = r.track.at(me.s, me.d); me.vx = -Math.sin(p.h) * 50; me.vz = -Math.cos(p.h) * 50;
  let low = 99; for (let i = 0; i < 90; i++) { r.step(DT, go); low = Math.min(low, me.speed); }
  assert.ok(low > 11 && low < 45, `lowest ${low}`); assert.ok(Math.abs(me.d - v.d) > 1.9, 'eased out of the lane');
});
test('rivals get round the traffic', () => {
  let slow = 0, crawl = 0;
  for (const seed of [1, 2, 3]) {
    const r = new Race(undefined, seed, undefined, 2, 'coast', { traffic: true }), auto = new Rival(r.player, 0.97, 3.2);
    while (r.phase !== 'finish' && r.clock < 250) { r.step(DT, auto.drive(r.track, r.live, r.player, r.clock, r.traffic!.cars)); for (const q of r.rivals) { if (q.car.bumped > 1.19) crawl++; if (r.clock > 6 && q.car.speed < 8) slow++; } }
    assert.equal(r.phase, 'finish');
  }
  assert.ok(crawl < 18, `rival hits in nine drives: ${crawl}`); assert.ok(slow < 120, `${slow}`);
});
test('a hard blow from the side spins a rival for two seconds; a rival never does it to the player', () => {
  const r = new Race(undefined, undefined, undefined, undefined, 'nisantasi'); /* a road of the usual width: the blow is measured across it */ r.clock = 10; r.phase = 'race'; const [o, , , me] = r.cars; r.cars.forEach((c, i) => c.place(r.track, 300 + i * 300, 0));
  const set = (mine: number, theirs: number): void => { o.place(r.track, 300, 2); me.place(r.track, 300, 0.1); const t = r.track.at(300, 0); for (const [c, lat] of [[me, mine], [o, theirs]] as const) { c.vx = -Math.sin(t.h) * 40 + Math.cos(t.h) * lat; c.vz = -Math.cos(t.h) * 40 - Math.sin(t.h) * lat; } };
  set(0, -12); r.step(1 / 120, go); assert.equal(o.spin, 0, 'their blow'); assert.equal(me.spin, 0);
  set(12, 0); const nitro = me.nitro; r.step(1 / 120, go); assert.ok(o.spin > 1.9); assert.equal(me.spin, 0); assert.ok(me.nitro > nitro + 0.1); assert.equal(r.skills.last, 'wreck');
  for (let i = 0; i < 260; i++) r.step(1 / 120, go); assert.ok(o.spin <= 0); assert.ok(o.speed > 5); assert.ok(o.spun > 0);
});
test('chase: stopping is busted, driving well escapes, places by how full the meter got', () => {
  assert.deepEqual([0.1, 0.5, 0.9, 1].map(chasePlace), [1, 2, 3, 4]);
  for (const e of EVENTS.filter(x => x.mode === 'chase')) {
    const make = (): Race => new Race(eventSpecs(e, KAGERO, []), 2, [], e.laps, e.place, { mode: 'chase', traffic: e.traffic, police: e.police });
    const still = make(); while (still.phase !== 'finish' && still.clock < 120) still.step(DT, idle); assert.equal(still.result, 4, `${e.id} parked`); assert.ok(still.clock < 40, `${still.clock}`);
    const r = make(), auto = new Rival(r.player, 0.97, 3.2); assert.equal(r.cars.length, 1); assert.equal(r.police!.cars.length, e.police);
    while (r.phase !== 'finish') r.step(DT, auto.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars));
    console.log(e.id, 'peak', r.police!.peak.toFixed(2), 'at', r.clock.toFixed(0)); assert.ok(r.result <= 3, `${e.id} ${r.police!.peak}`);
  }
});
