import assert from 'node:assert/strict';
import { test } from 'node:test';
import { FLEET } from '../src/car/fleet';
import { newSave } from '../src/career';
import { PACKS, grant, paintsOf, readWord } from '../src/iap';

test('a pack puts its cars in the garage once and never touches what is there', () => {
  const s = newSave(), money = s.money; s.cars.falke = { tune: { engine: 3, tyres: 0, brakes: 0, aero: 0 }, paint: '#123456' };
  assert.equal(grant(s, ['premium_car_collection']), true); assert.ok(s.cars.halcyon); assert.equal(s.cars.falke.tune.engine, 3); assert.equal(s.money, money);
  assert.equal(grant(s, ['premium_car_collection']), false); assert.equal(grant(s, []), false); assert.equal(Object.keys(s.cars).length, 3);
});
test('packs name finished cars and real colours, each colour once', () => {
  for (const p of PACKS) { assert.ok(p.cars.length + p.paints.length > 0); for (const c of p.cars) assert.ok(FLEET[c].ready && c !== 'funke'); }
  const all = paintsOf(PACKS.map(p => p.sku)).map(p => p[0]); assert.equal(new Set(all).size, all.length); assert.ok(all.every(h => /^#[0-9a-f]{6}$/.test(h))); assert.deepEqual(paintsOf([]), []);
});
test('only well-formed words from the app count', () => {
  assert.deepEqual(readWord({ type: 'products', items: [{ sku: 'starter_pack', price: '₺49,99' }, { sku: 'nope', price: '1' }, { sku: 'vip_collection', price: 5 }, null] }), { type: 'products', prices: { starter_pack: '₺49,99' } });
  assert.deepEqual(readWord({ type: 'owned', skus: ['vip_collection', 'x', 3] }), { type: 'owned', skus: ['vip_collection'] });
  for (const bad of [null, 'owned', {}, { type: 'done', sku: 'x' }, { type: 'end', why: 'free' }, { type: 'owned' }]) assert.equal(readWord(bad), undefined);
});
