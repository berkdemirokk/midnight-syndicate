import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Damage, SPOTS } from '../src/car/damage';

const B = (d: Damage, i = 0) => d.uniforms.uDmgB.value[i];
test('a touch scratches, a hard blow dents, a very hard one breaks', () => {
  const d = new Damage();
  d.knock(1, 0.5, 0, 0.01); assert.equal(d.count, 0);
  d.knock(1, 0.5, 0, 0.2); assert.equal(B(d).x, 0); assert.ok(B(d).y > 0.3); assert.equal(B(d).z, 0);
  d.knock(-1, 0.5, 2, 0.6); assert.ok(B(d, 1).x > 0.02); assert.equal(B(d, 1).z, 0);
  d.knock(0, 0.5, -2, 1); assert.ok(B(d, 2).z > 0.9); assert.ok(d.hurt() > 0.09);
});
test('near blows merge, the places and the depth are bounded, rubbing never dents, a new race is clean', () => {
  const d = new Damage();
  for (let i = 0; i < 40; i++) d.knock(1, 0.5, 0.1 * (i % 2), 1);
  assert.equal(d.count, 1); assert.ok(B(d).x <= 0.06 && B(d).y <= 1);
  for (let i = 0; i < 20; i++) d.knock((i % 2 ? -1 : 1), 0.5, i - 10, 0.5);
  assert.equal(d.count, SPOTS);
  const r = new Damage(); for (let i = 0; i < 100; i++) r.rub(1, 0.5, 0, 0.1); assert.equal(B(r).x, 0); assert.equal(B(r).y, 1);
  d.reset(); assert.equal(d.count, 0); assert.equal(d.hurt(), 0);
});
