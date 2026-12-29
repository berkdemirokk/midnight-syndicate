import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { readSave, starCount } from '../src/career';

// Written by the 1.3.1 code (99318bf5): a career with 30 races at three stars, a dressed car, a daily streak and a weekly tier.
const text = readFileSync(new URL('./fixtures/save-1.3.1.json', import.meta.url), 'utf8');
test('a 1.3.1 save opens unchanged in this version', () => {
  const was = JSON.parse(text), s = readSave(text);
  for (const k of ['money', 'races', 'wins', 'stars', 'best', 'place', 'car', 'daily', 'weekly', 'ach']) assert.deepEqual(s[k as keyof typeof s], was[k], k);
  assert.deepEqual(s.cars.kagero, was.cars.kagero); assert.equal(starCount(s), 90);
  assert.equal(s.tasks, undefined); assert.equal(s.online, undefined);
});
