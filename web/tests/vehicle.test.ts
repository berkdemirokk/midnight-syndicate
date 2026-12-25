import assert from 'node:assert';
import { test } from 'node:test';
import { vehicle } from '../src/race/world/vehicle';

test('street vehicles stay cheap, whole and inside their own length', () => {
  for (const k of ['taxi', 'van', 'minibus', 'hatch'] as const) for (const fine of [true, false]) {
    const b = vehicle(k, fine), tris = b.parts.reduce((n, p) => n + p.i.length / 3, 0);
    console.log(k, fine, tris);
    assert.ok(tris < (fine ? 4000 : 900), `${k} ${fine} ${tris}`);
    for (const p of b.parts) for (let v = 0; v < p.c.length; v++) {
      assert.ok(Math.abs(Math.hypot(p.n[v * 3], p.n[v * 3 + 1], p.n[v * 3 + 2]) - 1) < 1e-6);
      assert.ok(Math.abs(p.p[v * 3 + 2]) < b.half + 0.15 && p.p[v * 3 + 1] > 0.05);
    }
  }
});
