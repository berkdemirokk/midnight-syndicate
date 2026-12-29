import test from 'node:test';
import assert from 'node:assert/strict';
import { newSave, readSave, type Feat } from '../src/career';
import { TASKS, countTasks, tasksFor, today } from '../src/tasks';

const feat = (o: Partial<Feat> = {}): Feat => ({ place: 2, mode: 'circuit', wallHits: 1, cleanLap: false, near: 0, wreck: 0, launch: false, score: 0, peak: 1, ...o });

test('three different tasks a day, the same on every phone, and they change from day to day', () => {
  const seen = new Set<string>();
  for (let d = 1; d <= 28; d++) { const day = `2027-02-${String(d).padStart(2, '0')}`, t = tasksFor(day); assert.equal(new Set(t).size, 3); assert.deepEqual(t, tasksFor(day)); seen.add(t.join()); t.forEach(id => seen.add(id)); }
  assert.ok([...seen].filter(x => !x.includes(',')).length === Object.keys(TASKS).length, 'every task comes up in a month');
  assert.ok([...seen].filter(x => x.includes(',')).length > 15);
});

test('a task pays once when finished; nothing is taken for one left undone; a new day starts again', () => {
  const day = '2027-02-03', ids = tasksFor(day), s = newSave(), money = s.money;
  let paid = 0;
  for (let i = 0; i < 10; i++) paid += countTasks(s, day, feat({ place: 1, wallHits: 0, near: 3, launch: true }), 'night').reduce((a, j) => a + j.pay, 0);
  const all = ids.filter(id => id !== 'drift').reduce((a, id) => a + TASKS[id].pay, 0);
  assert.equal(paid, all); assert.equal(s.money, money + all);
  assert.equal(countTasks(s, day, feat({ place: 1 }), 'night').length, 0);
  const next = today(s, '2027-02-04'); assert.deepEqual(next.got, [0, 0, 0]);
  const t = newSave(); countTasks(t, day, feat({ place: 9 }), 'day'); assert.equal(t.money, money);
});

test('the progress is kept in the save and a damaged record starts the day again', () => {
  const s = newSave(); countTasks(s, '2027-02-03', feat(), 'night');
  assert.deepEqual(readSave(JSON.stringify(s)).tasks, s.tasks);
  assert.equal(readSave(JSON.stringify({ ...s, tasks: { day: 'x', got: [1], paid: [] } })).tasks, undefined);
  assert.deepEqual(readSave(JSON.stringify({ ...s, tasks: { day: '2027-02-03', got: [5, 'a', -1], paid: [true] } })).tasks, { day: '2027-02-03', got: [5, 0, 0], paid: [true, false, false] });
});
