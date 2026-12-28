import assert from 'node:assert/strict';
import { test } from 'node:test';
import { EVENTS, eventSpecs } from '../src/career';
import { CarSim, KAGERO, Race, Rival, Track } from '../src/race/sim';
import { Drama } from '../src/race/drama';
import { Teacher } from '../src/race/teach';
import { stirs, tiltSteer as tilt } from '../src/race/tilt';

test('the police draw level and get ahead, where they can be seen', () => {
  const e = EVENTS.find(x => x.id === 'c2e2')!, r = new Race(eventSpecs(e, KAGERO, []), 2, [], e.laps, e.place, { mode: 'chase', traffic: e.traffic, police: e.police }), a = new Rival(r.player, 0.75, 3.2);
  let level = 0, all = 0;
  while (r.phase !== 'finish') { r.step(1 / 60, a.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars)); const L = r.track.length; all++; if (r.police!.cars.some(c => { const g = ((c.s - r.player.s + L * 1.5) % L) - L / 2; return g > -3 && g < 16; })) level++; }
  assert.ok(level / all > 0.35, `${level / all}`); assert.ok(r.result <= 3);
});

test('drift: the wheel over, then the brake held; braking before turning never slides', () => {
  const r = new Race(); const slide = (brakeFrom: number, steerFrom: number): number => {
    const c = r.player; c.place(r.track, 40, 0); c.vx = -Math.sin(c.h) * 50; c.vz = -Math.cos(c.h) * 50; let most = 0;
    for (let i = 0; i < 200; i++) { const s = i / 120; c.step(1 / 120, r.track, { steer: s >= steerFrom ? 1 : 0, brake: s >= brakeFrom && s < brakeFrom + 0.7 ? 1 : 0, throttle: s >= brakeFrom ? 0 : 1, nitro: false }); most = Math.max(most, c.drift); }
    return most;
  };
  assert.ok(slide(0.45, 0) > 0.35, 'held brake with the wheel over'); assert.ok(slide(0.1, 0.3) < 0.2, 'brake, then turn');
});

test('each prompt goes once it is done, and drama is spaced out', () => {
  const r = new Race(), t = new Teacher(), d = new Drama();
  r.phase = 'race'; r.clock = 3; t.done.clear(); r.player.steer = 0;
  let shown; for (let i = 0; i < 90; i++) shown = t.step(r, 1 / 60); assert.equal(shown, 'steer');
  r.player.steer = 1; for (let i = 0; i < 40; i++) shown = t.step(r, 1 / 60); assert.ok(t.done.has('steer')); assert.notEqual(shown, 'steer');
  r.skills.give('wreck'); assert.ok(d.step(r, 1 / 60) < 0.5); for (let i = 0; i < 120; i++) d.step(r, 1 / 60); r.skills.give('wreck'); assert.equal(d.step(r, 1 / 60), 1);
});

test('a long jump gets one slow moment, a short one none', () => {
  const r = new Race(), d = new Drama(), c = r.player; r.phase = 'race';
  Object.assign(c, { air: 0.4, hang: 0.9 }); assert.equal(d.step(r, 1 / 60), 1);
  c.hang = 1.4; assert.equal(d.step(r, 1 / 60), 1, 'a low ramp is not a long jump'); c.jumped = 'big'; assert.ok(d.step(r, 1 / 60) < 0.5 && d.began); for (let i = 0; i < 600; i++) d.step(r, 1 / 60); assert.ok(!d.began && d.step(r, 1 / 60) === 1);
});
test('the first grid names the buttons, then asks for the timed start; both once', () => {
  const r = new Race(), t = new Teacher(); t.done.clear(); const at = (clock: number): string | undefined => { r.clock = clock; return t.step(r, 1 / 60); };
  assert.equal(r.phase, 'grid'); assert.equal(at(-3.5), 'pads'); assert.equal(at(-2), 'pads'); assert.equal(at(-1.2), 'launch'); assert.ok(t.done.has('pads'));
  r.skills.tally.launch = 1; assert.equal(at(-0.5), undefined); assert.ok(t.done.has('launch'));
});

test('tilt: level is straight, the right edge down steers right, whichever way the phone is turned', () => {
  assert.equal(tilt(0, -9.8, 0, 0, true, 'normal'), 0);
  assert.ok(tilt(-9, -4, -3, 90, true, 'normal') > 0.3); assert.ok(tilt(9, 4, -3, 270, true, 'normal') > 0.3);
});

/** Seconds since a hand was on the car after five seconds of this input. */
const left = (hand?: boolean): number => { const c = new CarSim(KAGERO), t = new Track(); c.place(t, 40, 0); for (let i = 0; i < 600; i++) c.step(1 / 120, t, { steer: 0, throttle: 1, brake: 0, nitro: false, hand }); return c.untouched; };
test('police: your own throttle counts as a hand on the car', () => assert.equal(left(true), 0));
test('police: a phone held level counts when it stirs, one lying still does not', () => {
  assert.ok(stirs([0, -9.8, 0], [0.2, -9.8, 0.1])); assert.ok(!stirs([0, -9.8, 0], [0.04, -9.79, 0.03]));
});
test('police: the automatic gas alone is nobody, so an untouched car is still caught', () => assert.ok(left() > 4));
