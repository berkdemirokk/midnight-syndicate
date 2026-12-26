import assert from 'node:assert/strict';
import { test } from 'node:test';
import { COOL, LIVELY, SHARE, STEPS, governor, heat, heatLevel, idleFps, pacer, warm } from '../src/native';

test('heat steps up at once and comes down one step at a time', () => {
  assert.equal(heatLevel(0, false), 0); assert.equal(heatLevel(2, false), 2); assert.equal(heatLevel(0, true), 2); assert.equal(heatLevel(3, true), 3); assert.equal(heatLevel(99, false), 0);
  heat.want = 3; assert.equal(warm(0.016), 3);
  heat.want = 0; assert.equal(warm(COOL - 1), 3); assert.equal(warm(2), 2); assert.equal(warm(1), 2);
});

test('every step of heat costs less than the one before, and the first already takes a third of the pixels', () => {
  const work = STEPS.map(s => s.scale ** 2 * s.fps); for (let i = 1; i < work.length; i++) assert.ok(work[i] < work[i - 1]); assert.ok(work[1] <= work[0] * 0.67);
  assert.equal(idleFps(0, 60), 60); assert.equal(idleFps(LIVELY, 60), 30); assert.equal(idleFps(LIVELY, 30), 30);
});

test('30 frames a second is every second beat of a 60 Hz screen, also with a little jitter', () => {
  const due = pacer(), drawn: number[] = [];
  for (let i = 0; i < 120; i++) if (due(1000 + i * (1000 / 60) + (i % 3), 30)) drawn.push(i);
  assert.equal(drawn.length, 60); assert.ok(drawn.every((n, k) => k === 0 || n - drawn[k - 1] === 2));
});

test('the picture steps down only after two slow seconds and comes back slowly', () => {
  const net = governor(), run = (dt: number, seconds: number): number => { let v = 1; for (let t = 0; t < seconds; t += dt) v = net(dt, 60); return v; };
  assert.equal(run(1 / 40, 1.5), 1); assert.equal(run(1 / 40, 1), SHARE[1]); assert.equal(run(1 / 40, 2.1), SHARE[2]);
  assert.equal(run(1 / 60, 7), SHARE[2]); assert.equal(run(1 / 60, 2), SHARE[1]);
});
