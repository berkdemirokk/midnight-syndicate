import test from 'node:test';
import assert from 'node:assert/strict';
import { DRAG_ROADS, EVENTS, LAPS_BY_MODE } from '../src/career';
import { FIELD } from '../src/race/modes';
import { DRAG, KAGERO, Race, Rival, Track } from '../src/race/sim';

const DT = 1 / 120;
/** Both cars driven by the autopilot; the player's driver is given as `skill`. */
const run = (place = 'coast' as const, skill = 0.98): Race => {
  const r = new Race([KAGERO, KAGERO], 3, [0.95], 1, place, { mode: 'drag' }), me = new Rival(r.player, skill, 2.8);
  for (let k = 0; k < 120 * 40 && r.phase !== 'finish'; k++) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  return r;
};
test('drag: two cars side by side on the line, the race ends 402 m on, a loss is no podium', () => {
  const r = new Race([KAGERO, KAGERO], 3, [0.95], 1, 'coast', { mode: 'drag' });
  assert.equal(r.cars.length, 2); assert.ok(Math.abs(r.cars[0].s - r.cars[1].s) < 0.01); assert.ok(r.cars[0].d < 0 && r.cars[1].d > 0);
  assert.equal(r.track.ramps.length, 0); assert.equal(r.smash, undefined);
  const done = run();
  assert.equal(done.phase, 'finish');
  const t = done.player.done; assert.ok(t > 8 && t < 25, `402 m in ${t.toFixed(1)} s`);
  assert.ok(done.player.progress(done.track) >= DRAG - 1 && done.player.progress(done.track) < DRAG + 60);
  assert.ok(done.result === 1 || done.result === 4, `result ${done.result}`);
});
test('drag roads: the strip from the grid to 402 m on is nearly straight on each; drag races in the career run only there, with one rival and no traffic', () => {
  for (const p of DRAG_ROADS) {
    const t = new Track(p); let k = 0;
    for (let s = -12; s < DRAG + 20; s += t.step) k = Math.max(k, Math.abs(t.k[Math.floor(((s % t.length) + t.length) % t.length / t.step) % t.n]));
    assert.ok(k < 1 / 350, `${p}: bend of radius ${Math.round(1 / k)} m on the strip`);
  }
  const drags = EVENTS.filter(e => e.mode === 'drag'); assert.ok(drags.length >= 4);
  for (const e of drags) { assert.ok(DRAG_ROADS.includes(e.place), e.id); assert.equal(e.traffic, false, e.id); assert.equal(e.laps, 1); }
  assert.equal(FIELD.drag, 1); assert.equal(LAPS_BY_MODE.drag, 1);
});
