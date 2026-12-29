import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CHAPTERS, EVENTS, daily, dailyDone, dayKey, eventSpecs, measureTargets, newSave, onRoad, readSave, rivalSpec, settle, spec, settleDaily, targetsOf, type RaceEvent } from '../src/career';
import { READY } from '../src/car/fleet';
import { DriftScore, Drifter, ghostAt, ghostTime, readGhost, soloRun, targetPlace, writeGhost } from '../src/race/modes';
import { CarSim, KAGERO, Race, Rival, Track, type Input } from '../src/race/sim';

const newSpec = () => spec(newSave());
const DT = 1 / 60, idle: Input = { steer: 0, throttle: 0, brake: 0, nitro: false };
const run = (e: RaceEvent, skill = 0.95): Race => {
  const r = new Race(eventSpecs(e, rivalSpec('kagero', e), ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), 3, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police, targets: targetsOf(e) });
  const me = e.mode === 'drift' ? new Drifter(r.player, skill) : new Rival(r.player, skill, 3.2);
  while (r.phase !== 'finish' && r.clock < 400) r.step(DT, me.drive(r.track, r.live, r.player, r.clock));
  assert.equal(r.phase, 'finish', e.id); assert.ok(r.result >= 1 && r.result <= 4); return r;
};
const first = (mode: string): RaceEvent => EVENTS.find(e => e.mode === mode)!;

test('the modes are spread over the career', () => {
  assert.deepEqual(EVENTS.slice(0, 2).map(e => e.mode), ['circuit', 'circuit']);
  CHAPTERS.forEach((_, c) => { const m = EVENTS.filter(e => e.chapter === c).map(e => e.mode); assert.ok(new Set(m).size >= 3); assert.equal(m[4], 'duel'); });
});
test('circuit: eight cars, first over the line', () => { const r = run(first('circuit')); assert.equal(r.cars.length, 8); assert.equal(r.result, r.position()); });
test('knockout: one car out a lap, and the player who is last is stopped there', () => {
  const e = first('knockout'), r = run(e, 1.04); assert.equal(r.result, 1); assert.equal(r.fallen.length, 3); assert.equal(new Set(r.fallen).size, 3);
  const slow = new Race(eventSpecs(e, KAGERO, ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), 1, e.skills, e.laps, e.place, { mode: 'knockout' });
  while (slow.phase !== 'finish' && slow.clock < 300) slow.step(DT, idle);
  assert.equal(slow.result, 4); assert.equal(slow.fallen[0], slow.player); assert.equal(slow.player.done, 0); assert.ok(slow.endAt > 0);
  for (const c of r.fallen) assert.ok(!r.live.includes(c));
  const s = newSave(); assert.equal(settle(s, e, 4, 0, 0).record, false); assert.equal(s.best[e.id], undefined);
});
test('duel: one rival, win or lose', () => {
  const e = first('duel'); assert.equal(run(e, 1.04).result, 1); const r = run(e, 0.8); assert.equal(r.cars.length, 2); assert.equal(r.result, 4);
});
test('time: alone against measured targets', () => {
  const e = first('time'), t = targetsOf(e); assert.ok(t[0] < t[1] && t[1] < t[2], `${t}`);
  assert.equal(targetPlace(t[0], t, false), 1); assert.equal(targetPlace(t[2] + 0.1, t, false), 4);
  const r = run(e, 1.02); assert.equal(r.cars.length, 1); assert.equal(r.result, 1); assert.ok(r.record.p.length > 100 && r.record.t === r.player.done);
});
test('drift: a scripted drifter scores, a wall loses the chain, the result uses the same number', () => {
  const e = first('drift'), r = run(e, 0.9), t = targetsOf(e); assert.ok(t[0] > t[1] && t[1] > t[2] && t[2] > 0);
  assert.equal(r.result, targetPlace(r.drift.score, t, true)); assert.ok(r.result <= 3, `${r.drift.score} ${t}`);
  const c = new CarSim(KAGERO), d = new DriftScore(); c.place(new Track(), 50, 0); Object.assign(c, { drift: 1, vx: 0, vz: 30 });
  for (let i = 0; i < 120; i++) d.step(c, DT); assert.ok(d.chain > 60); c.hit = 1; d.step(c, DT); assert.equal(d.score, 0); assert.equal(d.end, 'lost'); d.step(c, DT); assert.equal(d.ends, 1);
  const s = newSave(); settle(s, e, 1, 100, 0, 5000); assert.equal(s.score[e.id], 5000); assert.equal(settle(s, e, 1, 90, 0, 4000).record, false); assert.equal(s.best[e.id], undefined);
  assert.deepEqual(readSave(JSON.stringify(s)), s);
  const old = JSON.parse(JSON.stringify(newSave())); delete old.score; assert.deepEqual(readSave(JSON.stringify(old)), newSave());
});
test('targets: baked table matches the measuring, bronze is open to any car, and eases after misses', () => {
  const time = first('time'); measureTargets(time).forEach((v, i) => assert.ok(Math.abs(v - targetsOf(time)[i]) < 0.01, `stale targets: run npx tsx tools/targets.ts (${v} ${targetsOf(time)[i]})`));
  for (const e of EVENTS.filter(x => x.mode === 'drift')) for (const c of READY()) for (const k of [0.88, 0.92]) {
    const got = soloRun('drift', e.place, e.laps, onRoad(c.spec, e), k); assert.ok(got >= targetsOf(e)[2], `${e.id} ${c.id} ${k}: ${got} under ${targetsOf(e)[2]}`); }
  const d = first('drift'), s = newSave(); for (let i = 0; i < 3; i++) settle(s, d, 4, 100, 0, 0); assert.equal(s.miss[d.id], 3);
  assert.ok(targetsOf(d, 3)[2] < targetsOf(d)[2]); assert.ok(targetsOf(time, 9)[2] > targetsOf(time)[2]); assert.equal(targetsOf(d, 99)[2], targetsOf(d, 6)[2]);
  settle(s, d, 3, 100, 0, 1e5); assert.equal(s.miss[d.id], undefined);
});
test('skills: a press on the signal pays, holding from the grid does not', () => {
  for (const [from, got] of [[-0.05, 1], [-2, 0]] as const) {
    const r = new Race(); while (r.clock < 1) r.step(DT, { ...idle, throttle: 1, nitro: r.clock >= from && r.clock < from + 3 }); assert.equal(r.skills.count, got); }
  const r = new Race(); while (r.clock < 2) r.step(DT, { ...idle, throttle: 1 });
  const me = r.player; me.nitro = 0.8; r.step(DT, { ...idle, nitro: true }); const [lo, hi] = r.skills.mark!; me.nitro = (lo + hi) / 2; r.step(DT, idle); const had = me.nitro;
  r.step(DT, { ...idle, nitro: true }); assert.equal(r.skills.last, 'perfect'); assert.ok(me.nitro > had + 0.08);
});
test('the ghost is kept under its own key and checked on the way back', () => {
  const data: Record<string, string> = {}, store = { getItem: (k: string) => data[k] ?? null, setItem: (k: string, v: string) => { data[k] = v; } };
  const g = { t: 2, p: [-30, -10, 20, 60, 100], d: [0, 5, 10, 5, 0] }; writeGhost(store, 'x', g); assert.deepEqual(readGhost(store, 'x'), g); assert.deepEqual(Object.keys(data), ['se.ghost.x']);
  assert.equal(ghostTime(g, 20), 1); assert.equal(ghostTime(g, 999), undefined); assert.equal(ghostAt(g, 0.25).p, -20);
  for (const bad of ['{', '[]', 'null', '{"v":1,"t":-1,"p":[1,2],"d":[1,2]}', '{"v":1,"t":5,"p":[1,"a"],"d":[1,2]}', '{"v":1,"t":5,"p":[1,2,3],"d":[1,2]}']) { data['se.ghost.x'] = bad; assert.equal(readGhost(store, 'x'), undefined); }
  writeGhost({ setItem: () => { throw new Error('full'); } }, 'x', g);
});
test('the daily race: same for a date, pays once, never twice by turning the clock back', () => {
  assert.deepEqual(daily('2026-12-25'), daily('2026-12-25')); assert.equal(dayKey(new Date(2026, 0, 5)), '2026-01-05');
  const modes = new Set<string>(); for (let d = 1; d <= 28; d++) modes.add(daily(`2027-01-${String(d).padStart(2, '0')}`).mode); assert.equal(modes.size, 6);
  const s = newSave(); assert.equal(settleDaily(s, '2026-12-31', 4).money, 0); assert.equal(dailyDone(s, '2026-12-31'), false);
  assert.equal(settleDaily(s, '2026-12-31', 1).streak, 1); const money = s.money; assert.equal(settleDaily(s, '2026-12-31', 1).money, 0);
  assert.equal(settleDaily(s, '2026-12-30', 1).money, 0); assert.equal(s.money, money); assert.equal(settleDaily(s, '2027-01-01', 2).streak, 2); assert.equal(settleDaily(s, '2027-01-09', 1).streak, 1);
  assert.deepEqual(readSave(JSON.stringify(s)).daily, s.daily);
  run(daily('2026-12-25'));
});
test('a car nobody touches never wins: busted in every chase, off the podium everywhere else', () => {
  const hands: Input = { ...idle, throttle: 1 }; // the gas is automatic on a phone
  const third: string[] = []; // a knockout in traffic can be that close: the pack loses one rival to it now and then
  for (const e of EVENTS) for (const seed of e.mode === 'chase' ? [1, 4, 6] : [1]) {
    const r = new Race(eventSpecs(e, newSpec(), ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), seed, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police, targets: targetsOf(e) });
    while (r.phase !== 'finish' && r.clock < 400) r.step(DT, hands);
    if (e.mode === 'knockout' && r.result === 3) third.push(e.id); else assert.ok((r.result || 4) >= 4, `${e.id} seed ${seed}`);
  }
  assert.ok(third.length <= 1, third.join(' '));
});

test('solo stars follow the targets shown, and the third one asks for a clean run', () => {
  const e = first('drift'), place = targetPlace(11_790, [16_400, 8_200, 3_900], true); assert.equal(place, 2);
  assert.equal(settle(newSave(), e, place, 90, 9, 11_790).stars, 2); assert.equal(settle(newSave(), e, 3, 90, 0, 4_000).stars, 1);
  assert.equal(settle(newSave(), e, 1, 90, e.clean, 17_000).stars, 3); assert.equal(settle(newSave(), e, 1, 90, e.clean + 1, 17_000).stars, 2);
});
test('night first: the first race is by night and at most two races are at sunset', () => {
  const s = EVENTS.slice(0, 20); assert.equal(s[0].time, 'night'); assert.ok(s.filter(e => e.time === 'sunset').length <= 2);
});
