import test from 'node:test';
import assert from 'node:assert/strict';
import { CarSim, KAGERO, Track } from '../src/race/sim';

const DT = 1 / 120;
/** Lets go of the wheel near one edge of a straight-ish stretch and measures how close it ends up. */
const drift = (guard: number, side: number): { d: number; scrape: number } => {
  const t = new Track('coast'), c = new CarSim(KAGERO); let s = 0;
  for (let i = 0; i < t.n; i++) if (!t.way(i * t.step) && Math.abs(t.k[i]) < 0.002 && Math.abs(t.k[(i + 30) % t.n]) < 0.002) { s = i * t.step; break; }
  c.place(t, s, side * 5.2); c.guard = guard; c.vx = -Math.sin(c.h) * 25; c.vz = -Math.cos(c.h) * 25; let scrape = 0;
  for (let k = 0; k < 120 * 2.5; k++) { c.step(DT, t, { steer: side * 0.15, throttle: 0.6, brake: 0, nitro: false }); scrape += c.scrape * DT; }
  return { d: c.d, scrape };
};
test('strong steering help eases the car back from the edge while the thumbs are nearly off', () => {
  for (const side of [1, -1]) {
    const off = drift(0, side), on = drift(1, side);
    assert.ok(Math.abs(on.d) < Math.abs(off.d) - 0.5, `side ${side}: ${off.d.toFixed(2)} without, ${on.d.toFixed(2)} with`);
    assert.ok(on.scrape <= off.scrape + 1e-6);
  }
});
test('every car but the player keeps the plain help, so targets and rivals are unchanged', () => {
  const c = new CarSim(KAGERO); assert.equal(c.guard, 0); assert.equal(c.assist, 0.5);
});
