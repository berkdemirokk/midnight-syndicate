import test from 'node:test';
import assert from 'node:assert/strict';
import { CarSim, KAGERO, Track } from '../src/race/sim';

const DT = 1 / 120;
const run = (manual: boolean, shiftAt?: (c: CarSim) => boolean): { v: number; gear: number } => {
  const t = new Track('coast'), c = new CarSim(KAGERO); c.manual = manual; c.place(t, 30, 0);
  for (let k = 0; k < 120 * 6; k++) c.step(DT, t, { steer: 0, throttle: 1, brake: 0, nitro: false, gearUp: !!shiftAt?.(c) });
  return { v: c.speed, gear: c.gear };
};
test('manual gears: stuck in first the car stops at the limiter; shifting up on time keeps it close to the automatic', () => {
  const auto = run(false), first = run(true), shifted = run(true, c => c.rev > 0.95);
  assert.ok(first.gear === 1 && first.v < auto.v * 0.5, `first ${first.v.toFixed(1)} auto ${auto.v.toFixed(1)}`);
  assert.ok(shifted.gear > 1 && shifted.v > auto.v * 0.85, `shifted ${shifted.v.toFixed(1)} auto ${auto.v.toFixed(1)}`);
});
