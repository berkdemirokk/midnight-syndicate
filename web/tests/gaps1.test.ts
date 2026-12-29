import test from 'node:test';
import assert from 'node:assert/strict';
import { distance, kmh, speed, speedUnit, unitsFor } from '../src/units';
import { GAP_DAYS, MIN_RACES, lastAsked, wouldAsk } from '../src/review';
import { lastEnd } from '../src/measure';

test('speed and distance in km or miles', () => {
  assert.equal(speed(27.7778, 'km'), 100); assert.equal(speed(26.8224, 'mi'), 60);
  assert.equal(speedUnit('km'), 'km/h'); assert.equal(speedUnit('mi'), 'mph');
  assert.equal(Math.round(kmh(160.934, 'mi')), 100); assert.equal(kmh(200, 'km'), 200);
  const fmt = (v: number, d: number) => v.toFixed(d);
  assert.equal(distance(12_345, fmt, 'km'), '12.3 km'); assert.equal(distance(16_093.44, fmt, 'mi'), '10.0 mi');
  assert.equal(unitsFor('en-US'), 'mi'); assert.equal(unitsFor('en-GB'), 'mi'); assert.equal(unitsFor('tr-TR'), 'km'); assert.equal(unitsFor(undefined), 'km');
});

test('a rating is asked only after an earned win, late enough, and not again within 120 days', () => {
  const now = Date.parse('2027-02-01T12:00:00Z');
  assert.equal(wouldAsk(undefined, true, MIN_RACES, now), true);
  assert.equal(wouldAsk(undefined, false, 50, now), false, 'never after a loss');
  assert.equal(wouldAsk(undefined, true, MIN_RACES - 1, now), false, 'never in the first races');
  assert.equal(wouldAsk(now - (GAP_DAYS - 1) * 864e5, true, 40, now), false);
  assert.equal(wouldAsk(now - GAP_DAYS * 864e5, true, 40, now), true);
  assert.equal(lastAsked(null), undefined); assert.equal(lastAsked('nonsense'), undefined); assert.equal(lastAsked(String(now)), now);
});

test('a run that ended without going to the background is noticed on the next start', () => {
  assert.equal(lastEnd(null), undefined, 'first start ever');
  assert.equal(lastEnd('0'), undefined, 'went to the background last time');
  assert.equal(lastEnd('race'), 'race'); assert.equal(lastEnd('garage'), 'garage');
});
