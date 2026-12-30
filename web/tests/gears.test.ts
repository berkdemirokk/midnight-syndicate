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
test('manual gears and strong steering help together: shifting still works and the edge guard still eases the car back', () => {
  const t = new Track('coast'), drive = (manual: boolean): { v: number; gear: number } => {
    const c = new CarSim(KAGERO); c.manual = manual; c.assist = 0.72; c.guard = 1; c.place(t, 30, 0);
    for (let k = 0; k < 120 * 6; k++) c.step(DT, t, { steer: 0, throttle: 1, brake: 0, nitro: false, gearUp: manual && c.rev > 0.95 });
    return { v: c.speed, gear: c.gear };
  };
  const auto = drive(false), man = drive(true);
  assert.ok(man.gear > 1 && man.v > auto.v * 0.85, `manual ${man.v.toFixed(1)} (gear ${man.gear}), automatic ${auto.v.toFixed(1)}`);
  let s = 0; for (let i = 0; i < t.n; i++) if (!t.way(i * t.step) && Math.abs(t.k[i]) < 0.002 && Math.abs(t.k[(i + 30) % t.n]) < 0.002) { s = i * t.step; break; }
  const edge = (guard: number): number => {
    const c = new CarSim(KAGERO); c.manual = true; c.assist = 0.72; c.guard = guard; c.place(t, s, 5.2); c.vx = -Math.sin(c.h) * 25; c.vz = -Math.cos(c.h) * 25;
    for (let k = 0; k < 120 * 2.5; k++) c.step(DT, t, { steer: 0.15, throttle: 0.6, brake: 0, nitro: false, gearUp: c.rev > 0.95 });
    return c.d;
  };
  assert.ok(Math.abs(edge(1)) < Math.abs(edge(0)) - 0.5, `with guard ${edge(1).toFixed(2)}, without ${edge(0).toFixed(2)}`);
});
