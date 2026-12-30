import test from 'node:test';
import assert from 'node:assert/strict';
import { newSave } from '../src/career';
import { starterDue } from '../src/iap';

test('starter pack card: only after a win, only with a price from the store, once, never to an owner', () => {
  const s = newSave();
  assert.equal(starterDue(true, '₺49,99', [], false, s), true);
  assert.equal(starterDue(false, '₺49,99', [], false, s), false, 'not after a loss');
  assert.equal(starterDue(true, undefined, [], false, s), false, 'nothing when the product did not load');
  assert.equal(starterDue(true, '₺49,99', [], true, s), false, 'never again once seen');
  assert.equal(starterDue(true, '₺49,99', ['starter_pack'], false, s), false, 'not to an owner');
});
