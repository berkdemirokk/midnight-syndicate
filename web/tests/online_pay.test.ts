import test from 'node:test';
import assert from 'node:assert/strict';
import { ONLINE_DAY, ONLINE_PURSE, newSave, readSave, settleOnline } from '../src/career';

test('online pays a small prize by place for the first races of a day, only against people', () => {
  const s = newSave(), m = s.money;
  assert.equal(settleOnline(s, '2027-03-01', 1, 1).money, 0, 'alone (computer drivers only) pays nothing');
  assert.equal(s.money, m);
  let got = 0; for (let i = 0; i < ONLINE_DAY + 3; i++) got += settleOnline(s, '2027-03-01', 1 + (i % 4), 3).money;
  assert.equal(got, [0, 1, 2, 3, 4].reduce((a, i) => a + ONLINE_PURSE[i % 4], 0));
  assert.equal(s.money, m + got);
  assert.equal(settleOnline(s, '2027-03-02', 2, 2).money, ONLINE_PURSE[1], 'a new day pays again');
  assert.deepEqual(readSave(JSON.stringify(s)).online, { day: '2027-03-02', paid: 1 });
  assert.ok(ONLINE_PURSE[0] < 5_000);
});
