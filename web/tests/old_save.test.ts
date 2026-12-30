import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { EVENTS, readSave, starCount } from '../src/career';
import { MAP_REV } from '../src/race/place';

// Written by the 1.3.1 code (99318bf5): a career with 30 races at three stars, a dressed car, a daily streak and a weekly tier.
const text = readFileSync(new URL('./fixtures/save-1.3.1.json', import.meta.url), 'utf8');
test('a 1.3.1 save opens unchanged in this version', () => {
  const was = JSON.parse(text), s = readSave(text);
  for (const k of ['money', 'races', 'wins', 'stars', 'place', 'car', 'daily', 'weekly', 'ach']) assert.deepEqual(s[k as keyof typeof s], was[k], k);
  // bests and drift scores set on the old laps of the rebuilt roads are dropped once; every other best is kept as it was
  const rebuilt = new Set([...EVENTS.filter(e => MAP_REV[e.place]).map(e => e.id), 'c1e4', 'c2e3', 'c7e4' /* the drifts moved off the rebuilt Bosphorus */]), kept = Object.fromEntries(Object.entries(was.best as Record<string, number>).filter(([id]) => !rebuilt.has(id)));
  assert.deepEqual(s.best, kept, 'best'); assert.ok(Object.keys(was.best).some(id => rebuilt.has(id)), 'the old save has a best on a rebuilt road to drop');
  assert.deepEqual(readSave(JSON.stringify(s)).best, s.best, 'read again, nothing more is dropped');
  assert.deepEqual(s.cars.kagero, was.cars.kagero); assert.equal(starCount(s), 90);
  assert.equal(s.tasks, undefined); assert.equal(s.online, undefined);
});
