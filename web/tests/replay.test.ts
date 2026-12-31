// The replay tape: it must show each car where it really was, between the samples as well as on them, the knocked cones as they lay,
// and leave the race exactly as it found it, so the race behind the result screen drives on as if nobody had watched.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { KAGERO, Race, Rival } from '../src/race/sim';
import { TAPE_HZ, Tape } from '../src/race/replay';

const field = (o: { traffic?: boolean; mode?: 'circuit' | 'chase' } = {}): { race: Race; me: Rival } => {
  const race = new Race([KAGERO, KAGERO, KAGERO, KAGERO], 3, [0.92, 0.9, 0.88], 2, 'beyoglu', { mode: o.mode ?? 'circuit', traffic: o.traffic, police: o.mode === 'chase' ? 3 : undefined });
  return { race, me: new Rival(race.player, 0.93, 3.2, 7) };
};

test('between samples the cars run along their true path', () => {
  const { race, me } = field({ traffic: true }), tape = new Tape(race), truth: { t: number; x: number[]; z: number[] }[] = [];
  while (race.clock < 40) { race.step(1 / 120, me.drive(race.track, race.cars, race.player, race.clock)); tape.tick(); truth.push({ t: race.clock, x: race.cars.map(c => c.x), z: race.cars.map(c => c.z) }); }
  assert.ok(Math.abs(tape.count - (tape.end - tape.start) * TAPE_HZ) < 2, `about ${TAPE_HZ} samples a second: ${tape.count}`);
  tape.begin(); let worst = 0, sum = 0, n = 0;
  for (const p of truth) { if (p.t < 0.5 || p.t > tape.end) continue; tape.show(p.t); race.cars.forEach((c, i) => { const e = Math.hypot(c.x - p.x[i], c.z - p.z[i]); worst = Math.max(worst, e); sum += e; n++; }); }
  tape.finish(); if (process.env.SHOW) console.log('path', (sum / n).toFixed(3), worst.toFixed(2));
  assert.ok(sum / n < 0.08, `mean error ${(sum / n).toFixed(3)} m`); assert.ok(worst < 0.8, `worst error ${worst.toFixed(2)} m`);
});

test('watching the replay leaves the race as it was: it drives on to the same finish', () => {
  const run = (watch: boolean): string => {
    const { race, me } = field({ traffic: true }), tape = new Tape(race);
    while (race.clock < 30) { race.step(1 / 120, me.drive(race.track, race.cars, race.player, race.clock)); tape.tick(); }
    if (watch) { tape.begin(); for (let t = tape.start; t <= tape.end; t += 0.37) tape.show(t); tape.show(tape.start + 3); tape.finish(); }
    while (race.clock < 45) { race.step(1 / 120, me.drive(race.track, race.cars, race.player, race.clock)); tape.tick(); }
    return JSON.stringify([race.clock, race.phase, ...race.cars.map(c => [c.x, c.z, c.h, c.s, c.lap]), ...(race.traffic?.cars ?? []).map(v => [v.x, v.z]), Array.from(race.smash?.state ?? [])]);
  };
  assert.equal(run(true), run(false));
});

test('knocked cones lie where they lay at that moment, going on or going back', () => {
  const { race, me } = field(), tape = new Tape(race), S = race.smash!, at: { t: number; state: number[]; x: number[] }[] = [];
  while (race.clock < 60 && S.knocks < 3) { race.step(1 / 120, me.drive(race.track, race.cars, race.player, race.clock)); tape.tick(); }
  // drive straight through what stands, for something to knock over
  for (let k = 0; k < 120 * 25; k++) { race.step(1 / 120, { steer: 0, throttle: 1, brake: 0, nitro: false }); const n = tape.count; tape.tick(); if (tape.count > n) at.push({ t: race.clock, state: Array.from(S.state), x: Array.from(S.x) }); }
  if (process.env.SHOW) console.log('cones knocked', S.knocks, 'samples', at.length, 'lying', S.state.filter(v => v).length);
  assert.ok(S.knocks > 0, 'something was knocked over');
  tape.begin();
  for (const i of [at.length - 1, Math.floor(at.length / 2), 3, at.length - 2]) {
    const want = at[i]; if (!want || want.t < tape.start) continue; /* a moment the full tape has already let go of */ tape.show(want.t);
    assert.deepEqual(Array.from(S.state), want.state, `state at ${want.t.toFixed(1)}`);
    S.x.forEach((x, j) => assert.ok(Math.abs(x - want.x[j]) < 1e-3, `cone ${j} at ${want.t.toFixed(1)}: ${x} not ${want.x[j]}, state ${S.state[j]} ${want.state[j]}, tape ${tape.start.toFixed(1)}-${tape.end.toFixed(1)}, sample ${i} of ${at.length}`));
  }
  tape.finish();
});

test('a chase replays its police and roadblocks', () => {
  const { race, me } = field({ mode: 'chase' }), tape = new Tape(race); let blocked = -1;
  while (race.phase !== 'finish' && race.clock < 200 && (blocked < 0 || race.clock < blocked + 5)) { race.step(1 / 120, me.drive(race.track, race.cars, race.player, race.clock)); tape.tick(); if (blocked < 0 && race.police!.block.length) blocked = race.clock; }
  if (process.env.SHOW) console.log('roadblock at', blocked.toFixed(1));
  tape.begin(); const real = race.police!.block.slice();
  assert.ok(blocked > 0, 'a roadblock went up');
  { tape.show(blocked + 0.5); assert.equal(race.police!.block.length, 2); assert.ok(race.police!.block.every(c => !real.includes(c)), 'stand-ins, not the live ones'); }
  tape.show(tape.start + 1); assert.equal(race.police!.block.length, 0);
  tape.finish(); assert.deepEqual(race.police!.block, real);
});
