import test from 'node:test';
import assert from 'node:assert/strict';
import { EVENTS, newSave } from '../src/career';
import { pick, progress } from '../src/cloud';

const save = (stars: number, races: number, money = 6000): string => { const s = newSave(); EVENTS.slice(0, stars).forEach(e => (s.stars[e.id] = 1)); s.races = races; s.money = money; return JSON.stringify(s); };

test('the save further on is kept: stars, then races, then money; a tie keeps the phone', () => {
  assert.equal(pick(save(3, 10), save(5, 2)), 'cloud');
  assert.equal(pick(save(5, 2), save(3, 10)), 'phone');
  assert.equal(pick(save(3, 10), save(3, 12)), 'cloud');
  assert.equal(pick(save(3, 10, 9000), save(3, 10, 8000)), 'phone');
  assert.equal(pick(save(3, 10, 8000), save(3, 10, 9000)), 'cloud');
  const same = save(4, 4); assert.equal(pick(same, same), 'same');
  assert.equal(pick(save(3, 3), save(3, 3)), 'same');
});

test('a save that cannot be read is never chosen; no save on the phone takes the cloud', () => {
  assert.equal(pick(save(1, 1), 'not json'), 'phone'); assert.equal(pick(save(1, 1), JSON.stringify({ v: 9 })), 'phone');
  assert.equal(pick(save(1, 1), null), 'phone');
  assert.equal(pick(null, save(2, 2)), 'cloud'); assert.equal(pick('broken', save(2, 2)), 'cloud');
  assert.deepEqual(progress(newSave()), [0, 0, 6000]);
});
