/** How the slide feels on two buttons: easy to start, long to hold, easy to link, paid on the way out. */
import test from 'node:test';
import assert from 'node:assert/strict';
import { DT, held, pad, rolling, slides, slipAngle } from '../tools/telemetry';
import { KAGERO, type CarSim, type Track } from '../src/race/sim';
const go = { steer: 0, throttle: 1, brake: 0, nitro: false };
const drive = (c: CarSim, t: Track, secs: number, steer: number | ((s: number) => number), brake: (s: number) => number = () => 0): void => { for (let i = 0; i < Math.round(secs / DT); i++) c.step(DT, t, { ...go, steer: typeof steer === 'number' ? steer : steer(i * DT), brake: brake(i * DT) }); };
/** A car that has just been flicked into a right-hand slide. */
const sliding = (t = pad(), v = 45): CarSim => { const c = rolling(v, KAGERO, t); drive(c, t, 1, 1, s => +(s > 0.3 && s < 0.45)); return c; };

test('entry: the wheel only a moment ahead of the brake is enough, and the full angle is there under half a second', () => {
  const t = pad(), c = rolling(40, KAGERO, t); drive(c, t, 0.8, 1, s => +(s >= 0.05 && s < 0.25)); assert.ok(c.drift > 0.5, `${c.drift}`);
  assert.ok(held().full < 0.5, `${held().full}`);
});
test('a thumb that taps to shape the line does not lose the slide', () => {
  const t = pad(), c = sliding(t); drive(c, t, 2, s => (s % 0.45 < 0.22 ? 1 : 0)); assert.ok(c.drift > 0.5, `${c.drift}`);
});
test('the slide says how long it has run and what it will pay', () => {
  const t = pad(), c = rolling(45, KAGERO, t); assert.equal(c.driftLevel, 0);
  drive(c, t, 0.7, 1, s => +(s > 0.3 && s < 0.45)); assert.equal(c.driftLevel, 0); assert.ok(c.driftTime > 0.1);
  drive(c, t, 0.8, 1); assert.equal(c.driftLevel, 1); drive(c, t, 0.9, 1); assert.equal(c.driftLevel, 2); drive(c, t, 1.4, 1); assert.equal(c.driftLevel, 3); assert.ok(c.driftTime > 3.3);
});
test('leaving a well held slide gives one short pull, bigger the longer it was held; a short one gives none', () => {
  const out = (hold: number): CarSim => { const t = pad(), c = rolling(45, KAGERO, t); drive(c, t, 0.45 + hold, 1, s => +(s > 0.3 && s < 0.45)); drive(c, t, 0.7, 0); return c; };
  const short = out(0.3); assert.equal(short.driftBoosts, 0); assert.equal(short.sling, 0);
  const mid = out(1.8), long = out(3.6); assert.equal(mid.driftBoosts, 1); assert.equal(mid.boostLevel, 2); assert.equal(long.boostLevel, 3); assert.equal(long.driftLevel, 0); assert.equal(long.driftTime, 0);
  assert.ok(long.speed - long.sling > 0 && Math.abs(slipAngle(long)) < 0.07);
  const t = pad(), c = rolling(45, KAGERO, t); drive(c, t, 3, 1, s => +(s > 0.3 && s < 0.45)); c.hit = 0.8; drive(c, t, 0.7, 0); assert.equal(c.driftBoosts, 0, 'a knock takes it');
});
test('into the opposite bend the other button flicks the slide across without ending it', () => {
  const t = pad(); t.k[0] = 0.01; const c = sliding(t), before = slipAngle(c), time = c.driftTime;
  t.k[0] = -0.01; drive(c, t, 0.9, -1);
  assert.ok(Math.sign(slipAngle(c)) === -Math.sign(before) && c.drift > 0.5, `${slipAngle(c)} ${c.drift}`); assert.ok(c.driftTime > time + 0.8); assert.equal(c.driftBoosts, 0);
});
test('with no opposite bend the other button still catches the car', () => {
  const t = pad(); t.k[0] = 0.01; const c = sliding(t); drive(c, t, 0.9, -1, () => 0); t.k[0] = 0; drive(c, t, 0.3, 0); assert.ok(c.drift < 0.1, `${c.drift}`);
});
test('on tight roads sliding every bend is never faster than the clean line', () => {
  for (const place of ['beyoglu', 'tokyo', 'como', 'roma'] as const) { const s = slides(place), g = slides(place, true); assert.ok(s.time > g.time * 0.99, `${place}: ${s.time} vs ${g.time}`); }
});
