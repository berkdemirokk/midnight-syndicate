import assert from 'node:assert/strict';
import { test } from 'node:test';
import { FLEET, type CarId } from '../src/car/fleet';
import { EVENTS, isSolo, PRICE, MAX_LEVEL, PARTS, buyCar, buyPart, isOpen, newSave, partPrice, rating, readSave, settle, spec, starCount, loadSave, lockReason, starter, wallCounter, difficulty, eventSpecs, tuned, newTune, SAVE_KEY, targetsOf, eased, settleDaily, award, ACHIEVEMENTS, type Save, FREE_DAY, freePay, settleFree } from '../src/career';
import { stats } from '../src/garage/stats';
import { Race, Rival } from '../src/race/sim';
import { Drifter, FIELD } from '../src/race/modes';

const RIVALS: CarId[] = ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber'];
/** Place of a scripted driver of this skill in an event. */
const drive = (s: Save, i: number, skill: number, seed: number): number => {
  const e = EVENTS[i], r = new Race(eventSpecs(e, spec(s), RIVALS), seed, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police }), me = new Rival(r.player, skill, 3.2, seed + 99);
  while (r.phase !== 'finish' && r.clock < 400) r.step(1 / 60, me.drive(r.track, r.cars, r.player, r.clock));
  return r.result || 4;
};
const wins = (s: Save, i: number, skill: number): number => [1, 2, 3, 4, 5].filter(seed => drive(s, i, skill, seed) === 1).length;

test('a new player can win the first race, not the last one', () => {
  const s = newSave(); assert.ok(wins(s, 0, 0.93) >= 3, 'first race'); assert.equal(wins(s, 19, 0.93), 0, 'last race');
});
test('tuning is what makes the late races winnable', () => {
  const s = newSave(); s.money = 1e9; assert.equal(buyCar(s, 'furore'), null); for (const p of PARTS) for (let i = 0; i < MAX_LEVEL; i++) assert.equal(buyPart(s, p), null);
  assert.ok(wins(s, 19, 0.96) >= 3); assert.equal(buyPart(s, 'engine'), 'full');
});
test('one pass of the first two seasons pays for three cars, fully tuned, and not for the whole lot', () => {
  const s = newSave(); let stuck = 0;
  for (const e of EVENTS.slice(0, 40)) { if (!isOpen(s, e)) stuck++; settle(s, e, 1, 90, 1); }
  assert.equal(stuck, 0); const full = (c: CarId): void => { for (const p of PARTS) for (let i = 0; i < MAX_LEVEL; i++) assert.equal(buyPart(s, p, c), null, `${c} ${p} ${i}`); };
  full('funke'); for (const c of ['falke', 'furore'] as CarId[]) { assert.equal(buyCar(s, c), null, c); full(c); }
  assert.ok(s.money < 1_600_000, `left ${s.money}`);
});
test('the night league opens with the finale, counts its own stars, and a class limit holds everyone', () => {
  const s = newSave(), league = EVENTS.slice(20, 40); assert.equal(league.length, 20); assert.ok(league.every(e => e.time === 'night' || e.time === 'day')); assert.ok(league.some(e => e.time === 'day')); // one race a chapter or so by daylight
  for (const e of EVENTS.slice(0, 19)) settle(s, e, 1, 90, 0); assert.equal(isOpen(s, league[0]), false); settle(s, EVENTS[19], 1, 90, 0); assert.ok(isOpen(s, league[0]));
  assert.equal(starCount(s, 1), 0); assert.equal(lockReason(s, league[3])!.stars, 3);
  const e = league.find(x => x.cap)!; for (const car of eventSpecs(e, FLEET.vantaro.spec, RIVALS)) assert.ok(rating(car) <= e.cap! + 1, `${rating(car)}`);
});
test('second places alone never lock the career', () => {
  const s = newSave(); let open = 0; for (const e of EVENTS) if (isOpen(s, e)) { open++; settle(s, e, 2, 99, 5); }
  assert.equal(open, EVENTS.length);
});
test('repeats pay less and never take stars away', () => {
  const s = newSave(), e = EVENTS[0]; assert.deepEqual(settle(s, e, 1, 80, 0).newStars, 3); const again = settle(s, e, 1, 85, 9);
  assert.ok(again.money < e.purse[0] / 2); assert.equal(starCount(s), 3); assert.equal(s.best[e.id], 80); assert.equal(again.record, false);
});
test('nothing is sold without the money', () => {
  const s = newSave(); assert.equal(buyCar(s, 'vantaro'), 'money'); s.money = partPrice('funke', 0) - 1; assert.equal(buyPart(s, 'tyres'), 'money'); assert.equal(buyPart(s, 'tyres', 'vantaro'), 'missing'); assert.equal(buyCar(s, 'funke'), 'owned');
});
test('a save survives storage, and a damaged one does no harm', () => {
  const s = newSave(); settle(s, EVENTS[0], 1, 81.5, 0); buyPart(s, 'engine'); assert.deepEqual(readSave(JSON.stringify(s)), s);
  for (const bad of [null, '', '{', '[]', 'null', '{"v":9}']) assert.deepEqual(readSave(bad), newSave());
  const odd = readSave('{"v":1,"money":-5,"car":"vantaro","cars":{"funke":{"tune":{"engine":99},"paint":"red"},"__proto__":{},"toString":{}},"stars":{"c1e1":7,"x":3}}');
  assert.equal(odd.money, 0); assert.equal(odd.car, 'funke'); assert.equal(odd.cars.funke!.tune.engine, MAX_LEVEL); assert.equal(odd.cars.funke!.paint, FLEET.funke.paint); assert.deepEqual(odd.stars, { c1e1: 3 });
});

const store = (init: Record<string, string> = {}) => ({ data: init, getItem: (k: string) => init[k] ?? null, setItem: (k: string, v: string) => { init[k] = v; } });
test('the starter is the Kagero until the Funke is ready, and old saves keep working', () => {
  assert.equal(starter(), FLEET.funke.ready ? 'funke' : 'kagero'); assert.ok(FLEET[starter()].ready);
  const old = newSave('funke'); old.money = 123; const s = readSave(JSON.stringify(old), 'kagero'); assert.equal(s.money, 123); assert.ok(FLEET[s.car].ready); assert.ok(s.cars.funke && s.cars.kagero);
});
test('a save this build cannot read is kept aside, never dropped', () => {
  for (const bad of ['{', '{"v":2,"money":5}']) { const t = store({ [SAVE_KEY]: bad }); loadSave(t); assert.equal(t.data[`${SAVE_KEY}.bad`], bad); loadSave(t); assert.equal(t.data[`${SAVE_KEY}.bad`], bad); }
  const t = store({ [SAVE_KEY]: JSON.stringify(newSave()), 'se.paint': '#000000' }); loadSave(t); assert.equal(t.data[`${SAVE_KEY}.bad`], undefined);
  assert.equal(loadSave(store({ 'se.paint': '#1f3560' }), 'kagero').cars.kagero!.paint, '#1f3560');
});
test('a locked event says what is missing, and the best place is remembered', () => {
  const s = newSave(); assert.equal(lockReason(s, EVENTS[0]), null); assert.equal(lockReason(s, EVENTS[1])!.after, EVENTS[0]);
  settle(s, EVENTS[0], 2, 90, 0); settle(s, EVENTS[0], 4, 99, 0); assert.equal(s.place.c1e1, 2); assert.equal(readSave(JSON.stringify(s)).place.c1e1, 2); assert.equal(lockReason(s, EVENTS[1]), null);
  const far = lockReason(s, EVENTS[19])!; assert.equal(far.stars, EVENTS[19].stars - 1);
});
test('rubbing along a wall is one hit, coming back later is another', () => {
  const w = wallCounter(); for (let i = 0; i < 60; i++) w.step(1 / 120, i % 3 ? 0.4 : 0); assert.equal(w.hits, 1); for (let i = 0; i < 90; i++) w.step(1 / 120, 0); w.step(1 / 120, 1); assert.equal(w.hits, 2);
});
test('every part moves at least one figure the garage shows', () => {
  const s = newSave('kagero'), base = stats(spec(s)); s.money = 1e9;
  for (const p of PARTS) { const before = stats(spec(s)); buyPart(s, p); assert.notDeepEqual(stats(spec(s)), before, p); }
  assert.ok(stats(spec(s)).brake < base.brake && base.brake > 20 && base.brake < 60); assert.equal(stats(tuned(FLEET.kagero.spec, { ...newTune(), engine: 5 })).brake, base.brake);
});
test('difficulty rises along the career and falls with a better car', () => {
  const s = newSave('kagero'); assert.equal(difficulty(s, EVENTS[0]), 0); assert.equal(difficulty(s, EVENTS[19]), 3);
  s.money = 1e9; buyCar(s, 'furore'); for (const p of PARTS) for (let i = 0; i < MAX_LEVEL; i++) buyPart(s, p); assert.ok(difficulty(s, EVENTS[19]) < 3);
});

test('the daily streak pays more up to the seventh day', () => {
  const s = newSave(), pay = [1, 2, 3, 4, 5, 6, 7, 8].map(d => settleDaily(s, `2027-03-0${d}`, 1).money);
  assert.deepEqual(pay, [12000, 15000, 18000, 21000, 24000, 27000, 30000, 30000]);
});
test('achievements are earned once and kept, and a save without them loads', () => {
  const s = newSave(), feat = { place: 1, mode: 'circuit' as const, wallHits: 0, cleanLap: true, near: 10, wreck: 0, launch: false, score: 0, peak: 1 };
  assert.deepEqual(award(s, feat).map(a => a.id), ['win', 'lap', 'spotless', 'near']); assert.equal(award(s, feat).length, 0); assert.equal(ACHIEVEMENTS.length, 20);
  assert.deepEqual(readSave(JSON.stringify(s)).ach, s.ach); assert.deepEqual(readSave('{"v":1,"ach":["win","nope",3]}').ach, ['win']);
  const old = JSON.parse(JSON.stringify(newSave())); delete old.ach; assert.deepEqual(readSave(JSON.stringify(old)), newSave());
});
test('a boss eases after every loss, and no further than four steps', () => {
  const e = EVENTS.find(x => x.mode === 'duel')!; assert.equal(eased(e, 0), e); assert.ok(eased(e, 1).skills[0] < e.skills[0]); assert.ok(eased(e, 2).skills[0] < eased(e, 1).skills[0]);
  assert.deepEqual(eased(e, 99), eased(e, 4)); assert.ok(Math.abs(e.skills[0] - eased(e, 99).skills[0] - 4 * 0.06) < 1e-9); const time = EVENTS.find(x => x.mode === 'time')!; assert.equal(eased(time, 99), time);
  // a circuit eases from the second loss: the back of the field and the cars' strength, four steps at most
  const c = EVENTS.find(x => x.mode === 'circuit')!; assert.equal(eased(c, 1), c); assert.ok(eased(c, 2).skills[2] < c.skills[2] && eased(c, 2).power < c.power); assert.equal(eased(c, 2).skills[0], c.skills[0]); assert.deepEqual(eased(c, 99), eased(c, 5));
});

test('no event of either season stops a slow driver with a sensible tune for more than five tries', () => {
  const s = newSave(), slow: string[] = [];
  for (const base of EVENTS) {
    let tries = 0, place = 4;
    for (; tries < 8 && place > 3; tries++) {
      const e = eased(base, s.miss[base.id]), targets = targetsOf(e, s.miss[e.id]);
      // a chase turns on luck with the police, so it is the middle of three runs
      const run = (seed: number): { result: number; score: number } => { const r = new Race(eventSpecs(e, e.car ? FLEET[e.car].spec : spec(s), RIVALS), seed, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police, targets });
      const me = e.mode === 'drift' ? new Drifter(r.player, 0.75) : new Rival(r.player, 0.75, 3.2, FIELD[e.mode] ? seed + 99 : 0);
      while (r.phase !== 'finish' && r.clock < 600) r.step(1 / 60, me.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars));
      return { result: r.result || 4, score: r.drift.score }; };
      const runs = (e.mode === 'chase' ? [1, 2, 3] : [1]).map(k => run(k + tries * 6)).sort((a, b) => a.result - b.result), mid = runs[runs.length >> 1];
      place = mid.result; settle(s, e, place, 90, 3, mid.score);
    }
    if (tries > 5 || place > 3) slow.push(`${base.id} ${base.mode} ${tries}`);
    if (place > 3) s.stars[base.id] = 1; // go on, so one run names every gate
    // sensible: the best car that can be afforded, then parts on the lowest level
    const next = (Object.keys(PRICE) as CarId[]).filter(c => !s.cars[c] && PRICE[c] * 1.15 < s.money).sort((a, b) => rating(FLEET[b].spec) - rating(FLEET[a].spec))[0];
    if (next && rating(FLEET[next].spec) > rating(spec(s)) - 25) buyCar(s, next);
    for (let i = 0; i < 4; i++) { const p = [...PARTS].sort((a, b) => s.cars[s.car]!.tune[a] - s.cars[s.car]!.tune[b])[0]; if (partPrice(s.car, s.cars[s.car]!.tune[p]) < s.money * 0.4) buyPart(s, p); }
  }
  assert.deepEqual(slow, []);
});

test('the cup opens with the league finale and is run on the new roads in the sun and the rain', () => {
  const s = newSave(), cup = EVENTS.slice(40, 60); assert.equal(cup.length, 20); for (const e of EVENTS.slice(0, 40)) { assert.equal(isOpen(s, cup[0]), false); settle(s, e, 1, 90, 0); } assert.ok(isOpen(s, cup[0]));
  assert.ok(cup.filter(e => e.place === 'galata' || e.place === 'bagdat').length >= 15); assert.equal(new Set(EVENTS.map(e => e.id)).size, 115); assert.ok(cup.every(e => e.name && e.laps));
});
test('the quarter cup opens with the cup finale, is run in Yildirim at night and in the rain (one race by day), and every timed race there has targets', () => {
  const s = newSave(), quarter = EVENTS.slice(60, 70); assert.equal(quarter.length, 10); for (const e of EVENTS.slice(0, 60)) { assert.equal(isOpen(s, quarter[0]), false); settle(s, e, 1, 90, 0); } assert.ok(isOpen(s, quarter[0]));
  assert.ok(quarter.filter(e => e.place === 'yildirim').length >= 8); assert.ok(quarter.every(e => (e.time === 'night' || (e.time === 'day' && !e.rain)) && e.name && e.laps && e.chapter >= 12));
  for (const e of quarter.filter(x => isSolo(x.mode))) assert.equal(targetsOf(e).length, 3, e.id);
  for (const mode of ['time', 'drift'] as const) assert.equal(targetsOf({ ...EVENTS[0], mode, place: 'yildirim', car: 'funke' }).length, 3, mode);
});
test('Balat: five races on its cobbles, mostly wet, opened by the Yildirim finale, the last a boss, every timed race with targets', () => {
  const s = newSave(), balat = EVENTS.slice(70, 75); assert.equal(balat.length, 5); assert.ok(balat.every(e => e.place === 'balat' && e.chapter === 14 && (e.time === 'night' || (e.time === 'day' && !e.rain)) && e.name && e.laps));
  assert.ok(balat.filter(e => e.rain).length >= 3); assert.equal(balat[4].mode, 'duel'); assert.equal(EVENTS[74], balat[4]);
  for (const e of EVENTS.slice(0, 70)) { assert.equal(isOpen(s, balat[0]), false); settle(s, e, 1, 90, 0); } assert.ok(isOpen(s, balat[0]));
  for (const e of balat.filter(x => isSolo(x.mode))) assert.equal(targetsOf(e).length, 3, e.id);
  for (const mode of ['time', 'drift'] as const) for (const rain of [false, true]) assert.equal(targetsOf({ ...EVENTS[0], mode, rain, place: 'balat', car: 'funke' }).length, 3, mode);
});
test('Tokyo closes the cup on its neon: five races at night, mostly wet, opened by the Balat finale, the last a boss, every timed race with targets', () => {

  const s = newSave(), tokyo = EVENTS.slice(75, 80); assert.equal(tokyo.length, 5); assert.ok(tokyo.every(e => e.place === 'tokyo' && e.chapter === 15 && e.time === 'night' && e.name && e.laps));

  assert.ok(tokyo.filter(e => e.rain).length >= 3); assert.equal(tokyo[4].mode, 'duel');

  for (const e of EVENTS.slice(0, 75)) { assert.equal(isOpen(s, tokyo[0]), false); settle(s, e, 1, 90, 0); } assert.ok(isOpen(s, tokyo[0])); assert.equal(lockReason(s, tokyo[0]), null);

  for (const e of tokyo.filter(x => isSolo(x.mode))) assert.equal(targetsOf(e).length, 3, e.id);

  for (const mode of ['time', 'drift'] as const) for (const rain of [false, true]) assert.equal(targetsOf({ ...EVENTS[0], mode, rain, place: 'tokyo', car: 'funke' }).length, 3, mode);

});

test('the world tour: Naples and Como, five races each, never wet by day, opened in order, each closed by a boss; timed races have targets', () => {
  const s = newSave(), tour = EVENTS.slice(80, 90); assert.equal(tour.length, 10); tour.forEach((e, i) => { assert.equal(e.place, i < 5 ? 'napoli' : 'como'); assert.equal(e.chapter, i < 5 ? 16 : 17); assert.ok(e.time !== 'day' || !e.rain, e.id); assert.ok(e.name && e.laps); if (isSolo(e.mode)) assert.equal(targetsOf(e).length, 3, e.id); });
  for (const i of [4, 9]) assert.equal(tour[i].mode, 'duel');
  for (const e of EVENTS.slice(0, 80)) { assert.equal(isOpen(s, tour[0]), false); settle(s, e, 1, 90, 0); } assert.ok(isOpen(s, tour[0])); assert.equal(isOpen(s, tour[5]), false);
  for (const place of ['napoli', 'como'] as const) for (const mode of ['time', 'drift'] as const) for (const rain of [false, true]) assert.equal(targetsOf({ ...EVENTS[0], mode, rain, place, car: 'funke' }).length, 3, `${place} ${mode}`);
});
test('Rome, Osaka, Kyoto, Izmir and Ankara: five races each in order, chapters 18 to 22, never wet by day, never Osaka by day, each block ends in a duel, solo races have three targets, each block opens after the finale before it, the first is closed until EVENTS[89] is done', () => {
  const blocks = ['roma', 'osaka', 'kyoto', 'izmir', 'ankara'] as const, road = EVENTS.slice(90); assert.equal(road.length, 25); assert.equal(new Set(EVENTS.map(e => e.id)).size, EVENTS.length);
  road.forEach((e, i) => {
    const b = Math.floor(i / 5); assert.equal(e.place, blocks[b], e.id); assert.equal(e.chapter, 18 + b, e.id); assert.ok(e.time !== 'day' || (!e.rain && e.place !== 'osaka'), e.id); assert.ok(e.name && e.laps);
    if (i % 5 === 4) assert.equal(e.mode, 'duel', e.id); if (isSolo(e.mode)) assert.equal(targetsOf(e).length, 3, e.id);
  });
  assert.equal(isOpen(newSave(), road[0]), false);
  for (let b = 0; b < 5; b++) {
    const s = newSave(), start = 90 + 5 * b; for (const e of EVENTS.slice(0, start - 1)) settle(s, e, 1, 90, 0);
    assert.equal(isOpen(s, EVENTS[start]), false, `block ${b}`); settle(s, EVENTS[start - 1], 1, 90, 0); assert.ok(isOpen(s, EVENTS[start]), `block ${b}`);
  }
});
test('free driving pays a little, never past the day’s limit, and survives the save', () => {
  const s = newSave(), had = s.money; assert.equal(freePay(0, 0, 0), 0); assert.equal(settleFree(s, '2027-01-01', 15_000), 15_000); assert.equal(settleFree(s, '2027-01-01', 15_000), FREE_DAY - 15_000); assert.equal(settleFree(s, '2027-01-01', 900), 0);
  assert.equal(settleFree(s, '2027-01-02', 900), 900); assert.equal(s.money, had + FREE_DAY + 900); assert.deepEqual(readSave(JSON.stringify(s)), s);
  const r = new Race([FLEET.funke.spec], 1, [], 999, 'galata', { mode: 'free', traffic: true }), me = new Rival(r.player, 0.9, 3.2); for (let i = 0; i < 60 * 150; i++) r.step(1 / 60, me.drive(r.track, r.live, r.player, r.clock, r.traffic!.cars)); assert.equal(r.phase, 'race'); r.stop(); assert.equal(r.phase, 'finish'); assert.equal(r.result, 1);
});
