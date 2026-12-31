import test from 'node:test';
import assert from 'node:assert/strict';
import { CarSim, KAGERO, Race, ROAD, type Spec } from '../src/race/sim';
import { DT, braking, cornering, drift, pad, race, recovery, rolling, slipAngle, sprint, tap, wall } from '../tools/telemetry';
const go = { steer: 0, throttle: 1, brake: 0, nitro: false };
const within = (v: number, lo: number, hi: number, what: string): void => assert.ok(v >= lo && v <= hi, `${what}: ${v} not in ${lo}..${hi}`);

test('straight line: launch, six gears with a torque cut, drag-limited top speed, stable braking', () => {
  const s = sprint(); within(s.to100, 2.5, 4, '0-100'); within(s.to200, 7, 12, '0-200'); within(s.top, 255, 268, 'top'); assert.equal(s.shifts.length, 5);
  const c = rolling(30); let slow = 9, last = c.speed; for (let i = 0; i < 600; i++) { c.step(DT, pad(), go); if (c.shift < 0.1) slow = Math.min(slow, (c.speed - last) / DT); last = c.speed; } assert.ok(slow < 3, `torque cut ${slow}`);
  const b = braking(); within(b.dist, 30, 34, '100-0'); assert.ok(b.drift < 0.01);
  const lift = rolling(40); for (let i = 0; i < 120; i++) lift.step(DT, pad(), { ...go, throttle: 0 }); within(40 - lift.speed, 2, 5, 'engine braking and drag');
});
test('two-button steering: a tap is a nudge at 200, a press is strong at 80, turn-in carries weight', () => {
  within(tap(200), 0.6, 1.4, 'tap 200'); within(tap(80), 0.7, 1.6, 'tap 80');
  const a = cornering(80), b = cornering(160); within(a.g, 1.4, 2, 'g 80'); within(a.delay, 0.08, 0.25, 'delay 80'); assert.ok(b.delay > a.delay && b.delay < 0.3, `${b.delay}`);
});
test('a loaded nose turns harder than a coasting one', () => {
  const turn = (brake: number): number => { const c = rolling(45); for (let i = 0; i < 120; i++) c.step(DT, pad(), { ...go, throttle: brake ? 0 : 1, brake, steer: i > 40 ? 0.8 : 0 }); return Math.abs(c.yaw); };
  assert.ok(turn(0.25) > turn(0) * 1.08);
});
test('drift: brake with the wheel over, hold, fill nitro, countersteer out without a snap', () => {
  const d = drift(); within(d.entry, 0.1, 0.5, 'entry'); within(d.angle, 25, 40, 'angle'); within(d.loss, -15, 25, 'speed lost km/h'); within(d.nitro, 0.35, 1, 'nitro'); within(d.exit, 0.15, 0.9, 'exit'); within(d.over, 0, 8, 'overshoot'); within(d.maxJerk, 0, 15, 'jerk');
  const angle = (steer: number): number => { const t = pad(), c = rolling(45); for (let i = 0; i < 210; i++) c.step(DT, t, { ...go, steer: i < 90 ? 1 : steer, brake: i >= 40 && i < 70 ? 1 : 0 }); return Math.abs(slipAngle(c)); };
  assert.ok(angle(1) > angle(0) + 0.12, `steering holds the angle: ${angle(1)} ${angle(0)}`);
  const c = rolling(45); for (let i = 0; i < 120; i++) c.step(DT, pad(), { ...go, steer: 0.93, brake: 0.5 }); assert.ok(c.drift < 0.3, 'less than full lock never starts one');
});
test('braking in a bend never starts a drift by surprise: it takes a hard wheel first, then a stab of the brake', () => {
  const slid = (script: (s: number) => [steer: number, brake: number]): number => { const c = rolling(45); let worst = 0; for (let i = 0; i < 360; i++) { const [steer, brake] = script(i * DT); c.step(DT, pad(), { ...go, steer, brake, throttle: brake ? 0 : 1 }); worst = Math.max(worst, Math.abs(slipAngle(c))); } return worst; };
  const cases = { light: slid(s => [1, s > 0.5 && s < 1.5 ? 0.5 : 0]), brakeThenSteer: slid(s => [s > 0.4 ? 1 : 0, s < 1.5 ? 1 : 0]), together: slid(s => [1, s < 1.5 ? 1 : 0]), dab: slid(s => [1, s > 0.5 && s < 0.56 ? 1 : 0]), tapping: slid(s => [(s * 4) % 1 < 0.6 ? 1 : 0, s > 0.5 && s < 1.5 ? 1 : 0]) };
  for (const [name, a] of Object.entries(cases)) assert.ok(a < 0.15, `${name}: ${a}`);
  assert.ok(slid(s => [1, s > 0.5 && s < 0.8 ? 1 : 0]) > 0.3, 'the deliberate move still works');
});
test('after a head-on hit: heavy loss, then 80 km/h along the road within 3 s', () => {
  for (const deg of [45, 60, 75, 90]) { assert.ok(wall(deg).loss > 70, `loss ${deg}`); within(recovery(deg), 0.8, 3, `recovery ${deg}`); }
});
test('walls scrape and slide; head-on costs; the car is never stuck', () => {
  const g = wall(10), h = wall(70); within(g.loss, -5, 40, 'glance'); assert.ok(h.loss > 90 && h.after > 80, `${h.loss} ${h.after}`);
  for (const deg of [20, 60, 90, 130, 180]) {
    const t = pad(true), c = new CarSim(KAGERO), a = (deg * Math.PI) / 180; c.place(t, 0, ROAD / 2 - 1.3); c.h = -a; for (let i = 0; i < 120 * 6; i++) c.step(DT, t, { ...go, steer: 0 });
    assert.ok(c.speed > 15 && -c.vz > 0, `${deg}: ${c.speed} ${c.vz}`);
  }
});
test('slipstream pulls a following car', () => {
  const r = new Race(undefined, undefined, undefined, undefined, 'nisantasi'); r.clock = 0; const [a, , , me] = r.cars; for (const c of r.cars) c.place(r.track, 1000 + r.cars.indexOf(c) * 200, 0);
  a.place(r.track, 60, 0); me.place(r.track, 48, 0); for (const c of [a, me]) { c.vz = -50; } for (let i = 0; i < 120; i++) r.step(DT, go); assert.ok(me.draft > 0.4 && a.draft === 0, `${me.draft} ${a.draft}`);
});
test('car to car: weight counts, nothing overlaps or flies off', () => {
  for (const mass of [1450, 2200]) {
    const r = new Race([KAGERO, KAGERO, KAGERO, { ...KAGERO, mass }]); r.clock = 0; const [a, b, c, me] = r.cars; b.place(r.track, 700, 0); c.place(r.track, 900, 0); a.place(r.track, 80, 0); me.place(r.track, 70, 0.4); me.vz = -45; a.vz = -20;
    let worst = 0; for (let i = 0; i < 180; i++) { r.step(DT, go); worst = Math.max(worst, a.speed, me.speed); if (i > 2) assert.ok(Math.hypot(a.x - me.x, a.z - me.z) > 1.9); }
    assert.ok(worst < 60 && Number.isFinite(me.x), `${worst}`); if (mass > 2000) assert.ok(a.speed > me.speed - 8);
  }
});
test('cars with different specs feel different', () => {
  const big: Spec = { ...KAGERO, engine: 11, top: 82, grip: 18, brake: 16, drift: 0.8 };
  assert.ok(sprint(big).to100 < sprint().to100 - 0.2 && sprint(big).top > sprint().top + 20); assert.ok(braking(40, big).dist < braking(40).dist - 3); assert.ok(drift(big).angle < drift().angle - 3); assert.ok(sprint({ ...KAGERO, aero: 1.6 }).top < sprint().top - 15);
});
test('balance with a two-button driver who sees late: throttle loses, ordinary places, good wins, rivals race cleanly', () => {
  // on Como, a road of the usual width with fast and slow bends (the Bosphorus, where the balance was first set, is now wide and fast)
  const seeds = [1, 2, 3, 4, 5, 6], at = 'como' as const, all = { throttle: seeds.map(s => race('throttle', s, undefined, at)), ordinary: seeds.map(s => race('ordinary', s, undefined, at)), good: seeds.map(s => race('good', s, undefined, at)) };
  assert.ok(all.throttle.every(r => r.place > 1), 'throttle never wins');
  within(all.ordinary.filter(r => r.place === 2 || r.place === 3).length, 3, 6, 'ordinary 2nd or 3rd');
  assert.ok(all.good.every(r => r.place === 1)); within(all.good.reduce((s, r) => s + r.margin, 0) / 6, 1.5, 9, 'good margin');
  const rs = Object.values(all).flat(); within(rs.flatMap(r => r.gaps).reduce((a, b) => a + b, 0) / (rs.length * 2), 0.5, 4.5, 'mean rival gap'); // 4.1 s since the rivals pace by the line on the ground (Dec 31): their skills tell a little more
  assert.ok(rs.every(r => r.overlap < 0.15 && r.stuck < 1));
  const touches = (l: typeof rs): number => l.reduce((s, r) => s + r.wallHits, 0) / l.length / 2;
  const touches2 = (l: typeof rs): number => l.reduce((s, r) => s + r.carHits, 0) / l.length / 2;
  // 1.9 a lap over 40 races; six races swing by about half a touch
  within(touches(all.ordinary), 0, 2.5, 'ordinary wall touches per lap'); within(touches(all.good), 0, 2.5, 'good wall touches per lap');
  assert.ok(rs.reduce((s, r) => s + r.rivalWall, 0) / rs.length / 6 <= 0.3, 'rival wall touches per lap');
  // the field gives each other room: every felt knock away from the walls, all four cars, per lap (about 11 before the rivals learned to)
  within(rs.reduce((s, r) => s + r.carHits + r.rivalCar, 0) / rs.length / 2, 0, 3.5, 'car contacts per lap');
  within(touches2(all.ordinary), 0, 3, 'ordinary car hits per lap');
});
test('the same seed gives the same race', () => { assert.deepEqual(race('good', 3), race('good', 3)); });
