import assert from 'node:assert/strict';
import { test } from 'node:test';
import { COOL, heat, heatLevel, pacer, warm } from '../src/native';

test('heat steps up at once and comes down one step at a time', () => {
  assert.equal(heatLevel(0, false), 0); assert.equal(heatLevel(2, false), 2); assert.equal(heatLevel(0, true), 2); assert.equal(heatLevel(3, true), 3); assert.equal(heatLevel(99, false), 0);
  heat.want = 3; assert.equal(warm(0.016), 3);
  heat.want = 0; assert.equal(warm(COOL - 1), 3); assert.equal(warm(2), 2); assert.equal(warm(1), 2);
});

test('30 frames a second is every second beat of a 60 Hz screen, also with a little jitter', () => {
  const due = pacer(), drawn: number[] = [];
  for (let i = 0; i < 120; i++) if (due(1000 + i * (1000 / 60) + (i % 3), 30)) drawn.push(i);
  assert.equal(drawn.length, 60); assert.ok(drawn.every((n, k) => k === 0 || n - drawn[k - 1] === 2));
});
