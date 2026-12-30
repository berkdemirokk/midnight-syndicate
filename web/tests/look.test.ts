import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { FLEET, type CarId } from '../src/car/fleet';
import { buyLook, LOOK_MAX, lookCost, newSave, packOnly, plateText, readSave, RIM_COLORS, spec, STRIPE_COLORS, theme, type LookKey } from '../src/career';
import { compare } from '../src/garage/compare';
import { noWing } from '../src/car/look';
import { parseModel } from '../src/car/model';

test('taking a factory wing off removes the wing and nothing low on the tail', () => {
  for (const id of ['kagero', 'aurelion', 'falke'] as const) {
    const f = readFileSync(`public/cars/${id}_race.bin`), m = parseModel(new Uint8Array(f).buffer), g = m.body.get('gloss')!, o = noWing(id, m.body, g);
    const P = g.getAttribute('position'), tri = (i: ArrayLike<number>) => Array.from({ length: i.length / 3 }, (_, t) => [i[t * 3], i[t * 3 + 1], i[t * 3 + 2]]), kept = new Set(tri(o.index!.array).map(String));
    const gone = tri(g.index!.array).filter(t => !kept.has(String(t)));
    assert.ok(gone.length > 100 && gone.length < 1500, `${id}: ${gone.length}`);
    assert.ok(gone.every(t => t.every(i => P.getY(i) > 0.8 && P.getZ(i) > 1.3)), id);
  }
});

test('looks never change how a car drives', () => {
  const s = newSave(); s.money = 1e9; const before = JSON.stringify(spec(s));
  const all: [LookKey, number | string][] = [...Object.entries(LOOK_MAX).flatMap(([k, n]) => Array.from({ length: n }, (_, i): [LookKey, number] => [k as LookKey, i + 1])), ['rimColor', RIM_COLORS[2]], ['stripeColor', STRIPE_COLORS[1]], ['plate', '34 ABC 1234']];
  for (const [k, v] of all) { assert.equal(buyLook(s, k, v), packOnly(k, v) ? 'missing' : null); assert.equal(JSON.stringify(spec(s)), before, k); }
});
test('a bought look is kept and free to put back on; poor or bad values do nothing', () => {
  const s = newSave(); s.money = 6_000; assert.equal(buyLook(s, 'wing', 2), null); assert.equal(s.money, 1_000);
  assert.equal(buyLook(s, 'rim', 1), 'money'); assert.equal(buyLook(s, 'wing', undefined), null); assert.equal(s.cars.funke!.look!.wing, undefined);
  assert.equal(lookCost(s.cars.funke!.look, 'wing', 2), 0); assert.equal(buyLook(s, 'wing', 2), null); assert.equal(s.money, 1_000);
  buyLook(s, 'rim', 99); assert.equal(s.cars.funke!.look!.rim, undefined); assert.equal(s.money, 1_000);
});
test('a damaged look falls back to factory', () => {
  const bad = { rim: 9, rimColor: 'red', wing: -1, stripe: '1', tint: 1.5, plate: '34 <b> 1', had: [1, 'x:1', 'rim:2'], finish: 2 };
  const s = readSave(JSON.stringify({ v: 1, cars: { funke: { paint: '#000000', look: bad }, kagero: { look: 'junk' } } }));
  assert.deepEqual(s.cars.funke!.look, { finish: 2, had: ['rim:2'] }); assert.equal(s.cars.kagero!.look, undefined);
  for (const p of ['34 A 1', '34 ABC 1234']) assert.equal(plateText(p), p);
  for (const p of ['06 A 1', '34 ABCD 1', '34 A 12345', '34 Ş 1', '34  1', 34]) assert.equal(plateText(p), undefined);
});
test('the shop says when a car is slower today but has more room', () => {
  const s = newSave(); for (const k of ['engine', 'tyres', 'brakes', 'aero'] as const) s.cars.funke!.tune[k] = 5;
  const v = compare(s, 'kagero' as CarId); assert.ok(v.today < 0 && v.full > 0, JSON.stringify(v)); assert.ok(FLEET.kagero);
});

test('the Bosphorus night pack: neon, stickers and pearl free on every car while owned, its teal neon only with it; without it all of them still cost game cash', () => {
  const s = newSave(); s.money = 50_000; theme.owned = false;
  assert.ok(lookCost(undefined, 'neon', 1) > 0 && lookCost(undefined, 'stripe', 5) > 0 && lookCost(undefined, 'finish', 3) > 0);
  assert.equal(buyLook(s, 'neon', 6), 'missing');
  theme.owned = true;
  assert.equal(lookCost(undefined, 'neon', 2), 0); assert.equal(lookCost(undefined, 'stripe', 6), 0); assert.equal(lookCost(undefined, 'finish', 3), 0);
  assert.ok(lookCost(undefined, 'wing', 2) > 0 && lookCost(undefined, 'stripe', 2) > 0 && lookCost(undefined, 'finish', 1) > 0, 'nothing else is free');
  assert.equal(buyLook(s, 'neon', 6), null); assert.equal(s.money, 50_000);
  theme.owned = false;
});
