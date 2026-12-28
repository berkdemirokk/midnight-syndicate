import test from 'node:test';
import assert from 'node:assert/strict';
import { WEEKLY_PRIZE, newSave, readSave, seeWeek, settleWeekly, targetsOf, weekBefore, weekEnds, weekKey, weekly, weeksInRow, weekStreak } from '../src/career';

test('week keys follow ISO weeks in UTC, Monday to Monday', () => {
  assert.equal(weekKey(new Date('2026-12-28T00:00:00Z')), '2026-W53'); // Monday
  assert.equal(weekKey(new Date('2027-01-03T23:59:59Z')), '2026-W53'); // the Sunday after
  assert.equal(weekKey(new Date('2027-01-04T00:00:00Z')), '2027-W01');
  assert.equal(weekKey(new Date('2026-01-01T12:00:00Z')), '2026-W01');
  // Istanbul (UTC+3): Monday 02:59 local is still the old week, 03:00 the new one
  assert.equal(weekKey(new Date('2027-01-03T23:59:00Z')), '2026-W53');
  assert.equal(weekEnds(new Date('2026-12-30T10:00:00Z')).toISOString(), '2027-01-04T00:00:00.000Z');
  assert.equal(weekEnds(new Date('2027-01-04T00:00:00Z')).toISOString(), '2027-01-11T00:00:00.000Z');
  assert.equal(weekBefore('2027-W01'), '2026-W53'); assert.equal(weekBefore('2026-W10'), '2026-W09'); assert.equal(weekBefore('2026-W01'), '2025-W52');
});

test('each week is one road and one lent car, the same on every phone, with prize times', () => {
  const a = weekly('2026-W53'), b = weekly('2026-W53');
  assert.deepEqual(a, b); assert.equal(a.mode, 'time'); assert.equal(a.laps, 2); assert.ok(a.car);
  const seen = new Set<string>(); for (let w = 1; w <= 52; w++) { const e = weekly(`2027-W${String(w).padStart(2, '0')}`); seen.add(`${e.place}|${e.car}`); assert.equal(targetsOf(e).length, 3, `${e.id} has prize times`); assert.ok(!e.rain || e.time === 'night'); }
  assert.ok(seen.size > 20, 'the weeks vary');
});

test('a better tier later in the week pays only the difference, once', () => {
  const s = newSave(), m0 = s.money;
  let r = settleWeekly(s, '2026-W53', 1, 130); assert.equal(r.money, WEEKLY_PRIZE[1]); assert.equal(s.money - m0, 10_000); // tier 1 bronze, 3 gold
  r = settleWeekly(s, '2026-W53', 3, 120); assert.equal(r.money, 25_000); // gold now, 35k less the 10k paid
  r = settleWeekly(s, '2026-W53', 3, 118); assert.equal(r.money, 0); assert.equal(r.best, true); assert.equal(s.weekly!.best, 118);
  r = settleWeekly(s, '2026-W53', 0, 140); assert.equal(r.money, 0); assert.equal(r.best, false);
  assert.equal(s.money - m0, 35_000);
});

test('weeks in a row add a tenth each, up to the fourth; a skipped week starts again; a miss keeps the run', () => {
  const s = newSave();
  assert.equal(settleWeekly(s, '2026-W50', 1, 130).money, 10_000);
  assert.equal(weekStreak(s, '2026-W51'), 2);
  assert.equal(settleWeekly(s, '2026-W51', 1, 130).money, 11_000);
  settleWeekly(s, '2026-W52', 0, 150); assert.equal(weeksInRow(s, '2026-W52'), 2, 'a miss this week does not end the run yet');
  assert.equal(settleWeekly(s, '2026-W52', 1, 131).money, 12_000);
  assert.equal(settleWeekly(s, '2026-W53', 1, 130).money, 13_000);
  assert.equal(settleWeekly(s, '2027-W01', 1, 130).money, 13_000, 'the bonus stops at the fourth week');
  assert.equal(weeksInRow(s, '2027-W03'), 0); assert.equal(settleWeekly(s, '2027-W03', 1, 130).money, 10_000, 'a skipped week starts again');
});

test('a clock set back pays nothing for an earlier week; set forward and back, the real week still pays once', () => {
  const s = newSave();
  settleWeekly(s, '2026-W53', 2, 125); const m = s.money;
  const back = settleWeekly(s, '2026-W52', 1, 110); assert.equal(back.stale, true); assert.equal(back.money, 0); assert.equal(s.money, m); assert.equal(s.weekly!.week, '2026-W53');
  // forward to a future week: it pays (offline, the phone cannot know), and then the real week is "earlier" and pays nothing more
  settleWeekly(s, '2027-W05', 1, 110); const m2 = s.money; assert.equal(settleWeekly(s, '2027-W01', 1, 110).money, 0); assert.equal(s.money, m2);
  // the menu showing a week moves "seen" on too
  const t = newSave(); settleWeekly(t, '2026-W50', 1, 130); seeWeek(t, '2026-W52'); assert.equal(settleWeekly(t, '2026-W51', 1, 130).stale, true);
});

test('the race keeps the week it started in: a run finished after Monday midnight pays that week', () => {
  const s = newSave(), e = weekly('2026-W53');
  assert.equal(settleWeekly(s, e.id.slice(5), 2, 121).money, 20_000); assert.equal(s.weekly!.week, '2026-W53');
});

test('the save keeps the weekly record and drops what is damaged', () => {
  const s = newSave(); settleWeekly(s, '2026-W53', 2, 121.5);
  const back = readSave(JSON.stringify(s)); assert.deepEqual(back.weekly, s.weekly);
  assert.equal(readSave(JSON.stringify({ ...s, weekly: { week: 'nope', tier: 9 } })).weekly, undefined);
  assert.equal(readSave(JSON.stringify({ ...s, weekly: { week: '2026-W53', tier: 9, best: -1, before: 2, seen: '2026-W01' } })).weekly!.tier, 3);
  assert.equal(readSave(JSON.stringify({ ...s, weekly: { week: '2026-W53', tier: 9, best: -1, before: 2, seen: '2026-W01' } })).weekly!.seen, '2026-W53');
});
