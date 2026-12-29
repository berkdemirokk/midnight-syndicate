import assert from 'node:assert/strict';
import { test } from 'node:test';
import { EVENTS, eventSpecs, rivalSpec, type RaceEvent } from '../src/career';
import { KAGERO, Race, Rival } from '../src/race/sim';
import { FIELD } from '../src/race/modes';
import { standings } from '../src/race/standings';

const DT = 1 / 60, first = (mode: string): RaceEvent => EVENTS.find(e => e.mode === mode)!;
const race = (e: RaceEvent, seed = 3): Race => new Race(eventSpecs(e, rivalSpec('kagero', e), ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), seed, e.skills, e.laps, e.place, { mode: e.mode, models: [...['Kagero', 'Falke RS', 'Lumessa', 'Halcyon', 'Kante GT', 'Meridian', 'Sperber'].slice(0, FIELD[e.mode]), 'Funke S'] });

test('finishing order: places 1 to N, finishers by time with gaps to the winner, the rest guessed until they are in', () => {
  const e = first('circuit'), r = race(e), me = new Rival(r.player, 0.97, 3.2);
  while (r.phase !== 'finish' && r.clock < 400) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  const at = standings(r);
  assert.deepEqual(at.map(s => s.place), [1, 2, 3, 4, 5, 6, 7, 8]); assert.equal(at.filter(s => s.me).length, 1); assert.equal(at.find(s => s.me)!.place, r.result);
  assert.equal(new Set(at.map(s => s.index)).size, 8); assert.equal(r.models[at.find(s => s.me)!.index], 'Funke S');
  // the moment the player is in, everyone ahead has a time and everyone behind a guess
  for (const s of at) if (s.place < r.result) assert.ok(s.done > 0); else if (s.place > r.result) { assert.equal(s.done, 0); assert.ok(s.guess > 0 && s.guess < 60, `guess ${s.guess}`); }
  // the race goes on behind the result: once all are in, the guesses were near and the gaps climb
  const guessed = at.filter(s => !s.done).map(s => [s.car, s.guess] as const);
  while (r.cars.some(c => !c.done) && r.clock < 500) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  const end = standings(r);
  assert.ok(end.every(s => s.done > 0)); assert.equal(end[0].gap, 0);
  for (let i = 1; i < end.length; i++) { assert.ok(end[i].done >= end[i - 1].done); assert.ok(Math.abs(end[i].gap - (end[i].done - end[0].done)) < 1e-6); }
  for (const [car, g] of guessed) { const s = end.find(x => x.car === car)!; assert.ok(Math.abs(s.gap - g) < Math.max(3, s.gap * 0.5), `guessed ${g.toFixed(1)}, came in ${s.gap.toFixed(1)} behind`); }
});

test('finishing order in a knockout: the winner first, then the knocked out, the last one out ahead', () => {
  const e = first('knockout'), r = race(e), me = new Rival(r.player, 1.04, 3.2);
  while (r.phase !== 'finish' && r.clock < 400) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  const at = standings(r); assert.equal(r.result, 1); assert.ok(at[0].me && at[0].done > 0);
  assert.deepEqual(at.slice(1).map(s => s.car), [...r.fallen].reverse()); assert.deepEqual(at.slice(1).map(s => s.out), [3, 2, 1]);
  for (const s of at.slice(1)) { assert.equal(s.done, 0); assert.equal(s.gap, 0); assert.equal(s.guess, 0); }
});

test('finishing order in a duel: two rows, and a lost duel shows the rival first', () => {
  const e = first('duel'), r = new Race(eventSpecs(e, KAGERO, ['kagero']), 1, e.skills, e.laps, e.place, { mode: 'duel' }), me = new Rival(r.player, 0.8, 3.2);
  while (r.phase !== 'finish' && r.clock < 400) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  const at = standings(r); assert.equal(at.length, 2); assert.equal(r.result, 4); assert.ok(!at[0].me && at[0].done > 0); assert.ok(at[1].me && at[1].done > 0 && at[1].gap > 0);
});
