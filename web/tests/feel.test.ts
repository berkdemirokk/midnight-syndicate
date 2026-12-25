import assert from 'node:assert/strict';
import { test } from 'node:test';
import { EVENTS, eventSpecs } from '../src/career';
import { KAGERO, Race, Rival } from '../src/race/sim';

test('the police draw level and get ahead, where they can be seen', () => {
  const e = EVENTS.find(x => x.id === 'c2e2')!, r = new Race(eventSpecs(e, KAGERO, []), 2, [], e.laps, e.place, { mode: 'chase', traffic: e.traffic, police: e.police }), a = new Rival(r.player, 0.75, 3.2);
  let level = 0, all = 0;
  while (r.phase !== 'finish') { r.step(1 / 60, a.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars)); const L = r.track.length; all++; if (r.police!.cars.some(c => { const g = ((c.s - r.player.s + L * 1.5) % L) - L / 2; return g > -3 && g < 16; })) level++; }
  assert.ok(level / all > 0.35, `${level / all}`); assert.ok(r.result <= 3);
});
