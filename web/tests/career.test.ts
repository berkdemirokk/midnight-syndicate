import assert from 'node:assert/strict';
import { test } from 'node:test';
import { FLEET, type CarId } from '../src/car/fleet';
import { EVENTS, MAX_LEVEL, PARTS, PRICE, buyCar, buyPart, isOpen, newSave, partPrice, rating, readSave, rivalSpec, settle, spec, starCount, type Save } from '../src/career';
import { Race, Rival } from '../src/race/sim';

const RIVALS: CarId[] = ['kagero', 'falke', 'lumessa'];
/** Place of a scripted driver of this skill in an event. */
const drive = (s: Save, i: number, skill: number, seed: number): number => {
  const e = EVENTS[i], r = new Race([...RIVALS.map(c => rivalSpec(c, e)), spec(s)], seed, e.skills, e.laps), me = new Rival(r.player, skill, 3.2, seed + 99);
  while (r.phase !== 'finish' && r.clock < 400) r.step(1 / 60, me.drive(r.track, r.cars, r.player, r.clock));
  return r.result || 4;
};
const wins = (s: Save, i: number, skill: number): number => [1, 2, 3, 4, 5].filter(seed => drive(s, i, skill, seed) === 1).length;

test('a new player can win the first race, not the last one', () => {
  const s = newSave(); assert.ok(wins(s, 0, 0.93) >= 3, 'first race'); assert.equal(wins(s, 19, 0.93), 0, 'last race');
});
test('tuning is what makes the late races winnable', () => {
  const s = newSave(); s.money = 1e9; assert.equal(buyCar(s, 'furore'), null); for (const p of PARTS) for (let i = 0; i < MAX_LEVEL; i++) assert.equal(buyPart(s, p), null);
  assert.ok(wins(s, 19, 0.96) >= 3); assert.equal(buyPart(s, 'engine'), 'full');
});
test('playing through once pays for a car and its tuning, without repeats', () => {
  const s = newSave(); let bought = 0, stuck = 0;
  for (const e of EVENTS) {
    if (!isOpen(s, e)) stuck++; settle(s, e, 1, 90, 1);
    for (const c of ['kagero', 'falke'] as CarId[]) if (!s.cars[c] && buyCar(s, c) === null) bought++;
    for (const p of PARTS) buyPart(s, p);
  }
  assert.equal(stuck, 0); assert.ok(bought >= 1, `cars bought ${bought}`); assert.ok(rating(spec(s)) > rating(FLEET.kagero.spec)); assert.ok(s.money < PRICE.vantaro);
});
test('second places alone still open the first chapter, but not the whole game', () => {
  const s = newSave(); let open = 0; for (const e of EVENTS) if (isOpen(s, e)) { open++; settle(s, e, 2, 99, 5); }
  assert.ok(open >= 3 && open < 15, `open ${open}`);
});
test('repeats pay less and never take stars away', () => {
  const s = newSave(), e = EVENTS[0]; assert.deepEqual(settle(s, e, 1, 80, 0).newStars, 3); const again = settle(s, e, 1, 85, 9);
  assert.ok(again.money < e.purse[0] / 2); assert.equal(starCount(s), 3); assert.equal(s.best[e.id], 80); assert.equal(again.record, false);
});
test('nothing is sold without the money', () => {
  const s = newSave(); assert.equal(buyCar(s, 'vantaro'), 'money'); s.money = partPrice('funke', 0) - 1; assert.equal(buyPart(s, 'tyres'), 'money'); assert.equal(buyPart(s, 'tyres', 'vantaro'), 'missing'); assert.equal(buyCar(s, 'funke'), 'owned');
});
test('a save survives storage, and a damaged one does no harm', () => {
  const s = newSave(); settle(s, EVENTS[0], 1, 81.5, 0); buyPart(s, 'engine'); assert.deepEqual(readSave(JSON.stringify(s)), s);
  for (const bad of [null, '', '{', '[]', 'null', '{"v":9}']) assert.deepEqual(readSave(bad), newSave());
  const odd = readSave('{"v":1,"money":-5,"car":"vantaro","cars":{"funke":{"tune":{"engine":99},"paint":"red"},"__proto__":{},"toString":{}},"stars":{"c1e1":7,"x":3}}');
  assert.equal(odd.money, 0); assert.equal(odd.car, 'funke'); assert.equal(odd.cars.funke!.tune.engine, MAX_LEVEL); assert.equal(odd.cars.funke!.paint, FLEET.funke.paint); assert.deepEqual(odd.stars, { c1e1: 3 });
});
