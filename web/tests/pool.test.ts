import test from 'node:test';
import assert from 'node:assert/strict';
import { POOL_DAY, POOL_WEEK, daily, weekly } from '../src/career';
import { PLACES } from '../src/race/place';
import { READY } from '../src/car/fleet';

const ISTANBUL = new Set(['coast', 'beyoglu', 'nisantasi', 'galata', 'bagdat', 'yildirim', 'balat']);
const weekId = (n: number): string => `2027-W${String(n).padStart(2, '0')}`;

test('before the pool date the daily and weekly races stay on the old Istanbul roads (same race as 1.3.1)', () => {
  for (let d = 1; d <= 10; d++) assert.ok(ISTANBUL.has(daily(`2027-01-${String(d).padStart(2, '0')}`).place));
  assert.ok(ISTANBUL.has(weekly('2027-W01').place));
  assert.ok(ISTANBUL.has(weekly('2026-W52').place));
});

test('from the pool date the races draw from every road and every finished car', () => {
  const roads = new Set<string>(), cars = new Set<string>(), ready = new Set(READY().map(c => c.id));
  const start = Date.parse(`${POOL_DAY}T00:00:00Z`);
  for (let i = 0; i < 400; i++) { const e = daily(new Date(start + i * 864e5).toISOString().slice(0, 10)); roads.add(e.place); cars.add(e.car!); assert.ok(ready.has(e.car!), e.car); }
  for (let w = 2; w <= 52; w++) { const e = weekly(weekId(w)); roads.add(e.place); cars.add(e.car!); assert.ok(w >= 2 && weekId(w) >= POOL_WEEK); }
  assert.equal(roads.size, Object.keys(PLACES).length);
  assert.equal(cars.size, 14);
});

test('winter weeks of the new pool bring snowy night trials; never before the pool, never in summer', async () => {
  const { weekMonth } = await import('../src/career');
  assert.equal(weekMonth('2027-W01'), 1); assert.equal(weekMonth('2026-W53'), 12); assert.equal(weekMonth('2027-W09'), 3); assert.equal(weekMonth('2027-W27'), 7);
  let snowy = 0;
  for (let w = 2; w <= 52; w++) { const id = `2027-W${String(w).padStart(2, '0')}`, e = weekly(id); if (e.snow) { snowy++; assert.equal(e.time, 'night'); assert.ok(!e.rain); assert.ok([12, 1, 2].includes(weekMonth(id))); assert.equal(e.name.en, 'Winter Trial'); } }
  for (let w = 2; w <= 52; w++) { const e = weekly(`2028-W${String(w).padStart(2, '0')}`); if (e.snow) snowy++; }
  assert.ok(snowy >= 2, `snowy weeks ${snowy}`);
  assert.ok(!weekly('2026-W53').snow && !weekly('2027-W01').snow);
});
