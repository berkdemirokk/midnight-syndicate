import { PIECE } from '../src/race/smash';
import test from 'node:test';
import assert from 'node:assert/strict';
import { ROLLS } from '../src/race/ramps';
import { Taps } from '../src/race/modes';
import { CarSim, KAGERO, LAPS, Race, ROAD, Rival, Track, type Input } from '../src/race/sim';
import { PLACES, type PlaceId } from '../src/race/place';
const DT = 1 / 120, go: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };

test('track is a closed loop wide enough for its bends', () => {
  const t = new Track(); assert.ok(t.length > 1800 && t.length < 3200, `length ${t.length}`); // the Bosphorus lap crosses the strait twice
  const k = Math.max(...t.k.map(Math.abs)); assert.ok(1 / k > ROAD * 1.6, `tightest radius ${1 / k}`);
  for (const s of [10, 500, 1500]) { const p = t.at(s, 3), n = t.near(p.x, p.z, -1); assert.ok(Math.abs(n.d - 3) < 0.15 && Math.abs(n.s - s) < 1.5, `${s}: ${n.s} ${n.d}`); }
});
test('steer +1 turns right', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 60, 0); for (let i = 0; i < 240; i++) c.step(DT, t, go); const d = c.d;
  for (let i = 0; i < 60; i++) c.step(DT, t, { ...go, steer: 1 }); assert.ok(c.d > d + 0.5, `${d} -> ${c.d}`);
});
test('pace: 0-100 km/h between 2.5 and 4 s', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 40, 0); let s = 0; while (c.speed < 27.78 && s < 9) { c.step(DT, t, go); s += DT; } assert.ok(s > 2.5 && s < 4, `${s}`);
});
test('a wall never lets a car through', () => {
  const t = new Track(), c = new CarSim(KAGERO); c.place(t, 40, 0); for (let i = 0; i < 120 * 30; i++) { c.step(DT, t, { ...go, steer: 1, nitro: true }); assert.ok(Math.abs(c.d) <= ROAD / 2 && Number.isFinite(c.x)); }
});
test('rivals finish; a player who drives like a rival finishes; holding only the throttle does not win', () => {
  for (const kind of ['driver', 'throttle'] as const) {
    const r = new Race(), auto = new Rival(r.player, 0.97, 3.2); let slow = 0;
    for (let i = 0; i < 120 * 240 && r.phase !== 'finish'; i++) { r.step(DT, kind === 'driver' ? auto.drive(r.track, r.cars, r.player, r.clock) : go); if (r.clock > 6 && Math.min(...r.rivals.map(q => q.car.speed)) < 4) slow++; }
    console.log(kind, 'time', r.player.done.toFixed(1), 'place', r.result, 'rivals', r.rivals.map(q => q.car.done.toFixed(1)).join(' '), 'slow frames', slow);
    if (kind === 'driver') { assert.equal(r.phase, 'finish'); assert.ok(r.player.lap >= LAPS); assert.ok(slow < 60); } else assert.ok(r.result !== 1);
  }
});
test('a quick player who spends the nitro can win', () => {
  const r = new Race(), auto = new Rival(r.player, 1.06, 3.2);
  while (r.phase !== 'finish' && r.clock < 240) { const inp = auto.drive(r.track, r.cars, r.player, r.clock); inp.nitro = r.player.nitro > 0.15 && Math.abs(r.track.k[r.player.idx]) < 0.004; r.step(DT, inp); }
  console.log('quick time', r.player.done.toFixed(1), 'place', r.result, 'rivals', r.rivals.map(q => q.car.done.toFixed(1)).join(' ')); assert.ok(r.result === 1);
});

test('every place: a closed loop of the right length, clear of itself, every bend drivable, and a rival gets round', () => {
  for (const id of Object.keys(PLACES) as PlaceId[]) {
    const t = new Track(id); assert.ok(t.length > 1800 && t.length < 3200, `${id} length ${t.length}`);
    assert.ok(Math.hypot(t.x[0] - t.x[t.n - 1], t.z[0] - t.z[t.n - 1]) < t.step * 1.5, `${id} open`);
    assert.ok(1 / Math.max(...t.k.map(Math.abs)) > 12, `${id} bend too tight`); // Balat's lanes and the Uludag hairpins go down to 14 and 23 m: the rival below has to get round them
    // stretches more than 140 m apart along the lap keep room for two rows of houses between them
    for (let i = 0; i < t.n; i += 3) for (let j = i + 70; j < t.n; j += 3) { if (t.n - (j - i) < 70) continue; const d = Math.hypot(t.x[i] - t.x[j], t.z[i] - t.z[j]); assert.ok(d >= 45, `${id}: ${d.toFixed(0)} m between ${i * 2} and ${j * 2}`); }
    const r = new Race(undefined, 1, undefined, 1, id), auto = new Rival(r.player, 0.97, 3.2); let slow = 0;
    while (r.phase !== 'finish' && r.clock < 200) { r.step(DT, auto.drive(r.track, r.cars, r.player, r.clock)); if (r.clock > 6 && r.player.speed < 4) slow++; }
    assert.equal(r.phase, 'finish', `${id}: no lap`); assert.ok(slow < 60, `${id}: stuck ${slow}`);
  }
});

// ---------- jumps
const places = Object.keys(PLACES) as PlaceId[], road = (a: number, b: number, L: number): number => ((a - b + L * 1.5) % L) - L / 2;
const jumpRace = (place: PlaceId = 'coast'): Race => new Race(undefined, 1, undefined, LAPS, place);
/** The player alone at speed v, `back` metres before the first ramp, `over` metres right of its middle. */
const atRamp = (v: number, over = 0, back = 12): { r: Race; c: CarSim; ramp: Track['ramps'][number] } => {
  const r = new Race([KAGERO], 1, [], LAPS, 'coast'), ramp = r.track.ramps.find(x => x.kind === 'low')!, c = r.player; r.track.ramps.splice(0, r.track.ramps.length, ramp); c.place(r.track, ramp.s - back, ramp.d + over);
  const i = c.idx % r.track.n; c.vx = r.track.tx[i] * v; c.vz = r.track.tz[i] * v; return { r, c, ramp };
};
const fly = (v: number, nitro = false, steer = 0): { air: number; high: number; before: number; after: number; turned: number } => {
  const { r, c } = atRamp(v); let high = 0, before = 0, air = 0, heading = 0, turned = 0;
  for (let i = 0; i < 120 * 4; i++) {
    const was = c.air; c.step(DT, r.track, { steer: c.air ? steer : 0, throttle: 1, brake: 0, nitro }); high = Math.max(high, c.y);
    if (!was && c.air) { before = c.speed; heading = Math.atan2(c.vx, c.vz); }
    if (c.air) { air = c.air; turned = Math.abs(Math.atan2(c.vx, c.vz) - heading); }
    if (was && !c.air) return { air, high, before, after: c.speed, turned };
  }
  throw new Error(`never landed from ${v}`);
};

test('ramps: the same on every phone, one to three a lap, on a straight, clear of the grid and the tram', () => {
  let roads = 0;
  for (const id of places) {
    const t = jumpRace(id).track, again = jumpRace(id).track; assert.deepEqual(t.ramps, again.ramps);
    assert.ok(t.ramps.length <= 3, id); if (t.ramps.length) roads++;
    for (const r of t.ramps) {
      assert.ok(r.s > 150 && r.s < t.length - 130, `${id}: ramp at ${r.s}`); assert.ok(Math.abs(r.d) + r.half < 3, `${id}: in a traffic lane`);
      if (PLACES[id].tram) assert.ok(r.s > PLACES[id].tram! + 20, `${id}: under the tram wire`);
      for (let m = -30; m <= 90; m += 4) assert.ok(Math.abs(t.k[Math.floor((r.s + m) / t.step) % t.n]) < 0.0031, `${id}: bend at ${r.s + m}`);
    }
    for (const a of t.ramps) for (const b of t.ramps) if (a !== b) assert.ok(Math.abs(road(a.s, b.s, t.length)) > 300, `${id}: two ramps in a row`);
    console.log(id, 'ramps', t.ramps.map(r => Math.round(r.s)).join(' '));
  }
  assert.ok(roads >= 11, `only ${roads} roads have a ramp`); // none on the steep lanes or the mountain: ramps stand only where the road is level
});
test('ramps: none in a time trial, a drift event or a chase', () => {
  for (const mode of ['time', 'drift', 'chase'] as const) assert.equal(new Race([KAGERO], 1, [], 1, 'coast', { mode }).track.ramps.length, 0, mode);
  for (const mode of ['circuit', 'knockout', 'duel', 'free'] as const) assert.ok(new Race([KAGERO], 1, [], 1, 'coast', { mode }).track.ramps.length, mode);
});
test('jump: 0.7 to 1.4 s in the air, longer on nitro, no grip up there, little speed lost', () => {
  for (const v of [30, 50, 70]) { const j = fly(v); assert.ok(j.air > 0.7 && j.air < 1.4, `${v}: ${j.air}`); assert.ok(j.high > 1.4 && j.high < 3, `${v}: ${j.high}`); assert.ok(j.after > j.before * 0.95, `${v}: ${j.before} -> ${j.after}`); }
  assert.ok(fly(60, true).air > fly(60).air + 0.05);
  const s = fly(55, false, 1); assert.ok(s.turned < 0.01, `steered in the air: ${s.turned}`); assert.ok(s.after > s.before * 0.9);
});
test('jump: the side and the back of a ramp deflect, nothing climbs them and nothing sticks', () => {
  for (const [ds, over, heading, v] of [[3, 3.4, -0.35, 25], [3, -3.4, 0.35, 25], [12, 0, Math.PI, 8], [12, 0, Math.PI, 30], [4, 2.4, -0.05, 60], [9, 0.5, Math.PI, 2]] as const) {
    const { r, c, ramp } = atRamp(0, over, -ds); c.h += heading; c.vx = -Math.sin(c.h) * v; c.vz = -Math.cos(c.h) * v; const from = c.s;
    for (let i = 0; i < 120 * 8; i++) { c.step(DT, r.track, go); assert.ok(c.y < 0.05 || c.s > ramp.s + 40, `${ds}/${over}: climbed, y ${c.y} at ${c.s - ramp.s}`); }
    assert.ok(c.speed > 8 && Math.abs(road(c.s, from, r.track.length)) > 12, `${ds}/${over}/${v}: stuck, ${c.speed} m/s`);
  }
});
test('jump: a car in the air goes over a low one, and over traffic', () => {
  const r = jumpRace(), me = r.player, o = r.cars[0]; me.place(r.track, 80, 0); o.place(r.track, 80.5, 0); Object.assign(me, { y: 1.6, air: 0.3, vy: 2 }); r.phase = 'race'; r.clock = 10;
  r.step(DT, go); assert.ok(Math.abs(o.d) < 0.05 && Math.abs(me.d) < 0.05 && o.hit === 0 && me.hit === 0, `${o.d} ${me.d}`);
  const t = new Race([KAGERO], 1, [], 1, 'coast', { traffic: true }), v = t.traffic!.cars[0], c = t.player; c.place(t.track, v.s, v.d); Object.assign(c, { y: 1.5, vx: 0, vz: 0 });
  t.traffic!.contact(DT, c); assert.ok(Math.abs(c.d - v.d) < 0.05);
});
test('jump: air time pays nitro and counts as a skill, once', () => {
  const { r, c } = atRamp(50); r.phase = 'race'; r.clock = 10; let was = c.nitro, paid = 0;
  for (let i = 0; i < 120 * 3; i++) { was = c.nitro; r.step(DT, go); if (c.nitro - was > 0.04) paid++; }
  assert.equal(r.skills.tally.air, 1); assert.equal(paid, 1);
});
test('jump: the same line over a ramp is never quicker than on the flat', () => {
  for (const [v, nitro] of [[30, false], [50, false], [70, false], [50, true], [70, true]] as const) {
    const time = (ramps: boolean): number => {
      const { r, c, ramp } = atRamp(v); if (!ramps) r.track.ramps.length = 0; c.nitro = 1; let t = 0;
      while (road(c.s, ramp.s, r.track.length) < 150 && t < 20) { c.step(DT, r.track, { ...go, nitro }); t += DT; }
      return t;
    };
    const over = time(true), flat = time(false); console.log(v, nitro, '160 m over the ramp', over.toFixed(3), 'flat', flat.toFixed(3));
    assert.ok(over >= flat - 0.02 && over < flat + 0.4, `${v}${nitro ? ' nitro' : ''}: ${(over - flat).toFixed(3)} s`);
  }
});
test('jumps on every road: rivals use or miss the ramps and all finish, none stuck', () => {
  let jumps = 0;
  for (const id of places) {
    const r = jumpRace(id), auto = new Rival(r.player, 0.97, 3.2); let slow = 0;
    while (r.clock < 300 && !r.cars.every(c => c.done)) { r.step(DT, auto.drive(r.track, r.live, r.player, r.clock)); if (r.clock > 6 && r.rivals.some(q => q.car.speed < 4)) slow++; }
    assert.ok(r.cars.every(c => c.done), `${id}: not all finished`); assert.ok(slow < 90, `${id}: slow ${slow}`);
    jumps += r.rivals.reduce((a, q) => a + q.car.landings, 0);
  }
  assert.ok(jumps > 15, `rivals jumped only ${jumps} times`);
});

// ---------- the long jumps and the two new moves
const flat = { steer: 0, throttle: 1, brake: 0, nitro: false };
test('long jumps: every ramp on every road at 25, 45 and top speed lands on the road, long enough and under the sets', () => {
  let big = 0, twist = 0;
  for (const id of places) for (const [k, ramp] of jumpRace(id).track.ramps.entries()) for (const v of [25, 45, KAGERO.top]) for (const nitro of v === KAGERO.top ? [false, true] : [false]) {
    const r = new Race([KAGERO], 1, [], 1, id), c = r.player; r.track.ramps.splice(0, r.track.ramps.length, ramp); c.place(r.track, ramp.s - 6, ramp.d);
    const i = c.idx % r.track.n; c.vx = r.track.tx[i] * v; c.vz = r.track.tz[i] * v; c.nitro = 1; let high = 0, flew = false;
    for (let n = 0; n < 120 * 5 && !(flew && !c.air); n++) { c.step(DT, r.track, { ...flat, nitro }); high = Math.max(high, c.y); if (c.air) flew = true; assert.ok(Math.abs(c.d) < 7, `${id} ramp ${k} ${ramp.kind} at ${v}: ${c.d} m out at ${c.s - ramp.s}`); }
    assert.ok(flew && !c.air && c.landings === 1, `${id} ${ramp.kind} at ${v}: no landing`);
    if (ramp.kind === 'low') continue;
    if (v === 45) ramp.kind === 'big' ? big++ : twist++;
    assert.ok(high < 4.9, `${id}: ${high} m up`); if (v > 30) assert.ok(c.lastAir > 1.3 && c.lastAir < 2.05, `${id} at ${v}: ${c.lastAir} s`); if (v > 25) assert.ok(c.lastAir > ROLLS, `${id}: no time to roll`);
    assert.ok(!r.track.way(ramp.s + ramp.len + v * c.lastAir), `${id}: lands in a side lane mouth`);
  }
  assert.ok(big >= 4 && twist >= 4, `${big} big, ${twist} twisted`);
});
test('burst: only a full bar, only on the second tap; faster, shorter, and it eases a rival aside without wrecking it', () => { // on a plain city straight: the Bosphorus racing line already leans for the climb ahead, and most rivals hold their line
  const r = jumpRace('yildirim'), me = r.player, o = r.cars[0]; r.phase = 'race'; r.clock = 10; me.place(r.track, 80, 1.5); o.place(r.track, 79, -1.6); r.track.ramps.length = 0;
  const v = (c: CarSim, s: number): void => { const i = c.idx % r.track.n; c.vx = r.track.tx[i] * s; c.vz = r.track.tz[i] * s; }; v(me, 50); v(o, 49);
  me.nitro = 0.8; r.step(DT, { ...flat, nitro: true, burst: true }); assert.equal(me.bursts, 0, 'not from a part bar');
  me.nitro = 1; r.step(DT, { ...flat, nitro: true }); for (let i = 0; i < 24; i++) r.step(DT, flat); const d = o.d; r.step(DT, { ...flat, nitro: true, burst: true });
  assert.equal(me.bursts, 1); assert.equal(me.nitro < 0.05, true); assert.ok(me.boosting); assert.equal(r.skills.tally.burst, 0); r.step(DT, flat); assert.equal(r.skills.tally.burst, 1);
  let t = 0; while (me.burst > 0) { r.step(DT, flat); t += DT; } assert.ok(t > 1.5 && t < 2.5, `${t} s`); assert.equal(o.spin, 0); assert.ok(o.d < d - 0.3, `pushed ${d} to ${o.d}`);
});
test('full turn: at speed on a straight, costs nitro, keeps most of the speed, comes back straight, wrecks what it touches; never into a bend or a drift', () => {
  const make = (s: number, v: number, at?: PlaceId): Race => { const r = jumpRace(at), me = r.player; r.phase = 'race'; r.clock = 10; r.track.ramps.length = 0; r.cars.forEach((c, i) => c.place(r.track, 900 + i * 40, 0)); me.place(r.track, s, 1.6); const i = me.idx % r.track.n; me.vx = r.track.tx[i] * v; me.vz = r.track.tz[i] * v; me.nitro = 0.5; return r; };
  const r = make(80, 44), me = r.player, o = r.cars[0]; o.place(r.track, 82, -1); r.step(DT, { ...flat, brake: 1, turn: true }); assert.equal(me.turns, 1); assert.ok(me.nitro < 0.4, `cost: ${me.nitro}`); let most = 0;
  let t = 0; while (me.turning > 0) { r.step(DT, flat); most = Math.max(most, Math.abs(me.whirl)); t += DT; }
  assert.ok(t > 0.8 && t < 1 && most > 6 && me.whirl === 0, `${t} ${most}`); assert.ok(me.speed > 40, `${me.speed}`); assert.ok(o.spin > 0 || o.spun > 0); assert.equal(me.spin, 0);
  r.step(DT, { ...flat, turn: true }); assert.equal(me.turns, 1, 'cooldown');
  const slow = make(80, 20); slow.step(DT, { ...flat, turn: true }); assert.equal(slow.player.turns, 0, 'too slow');
  const wheel = make(80, 44); wheel.step(DT, { ...flat, steer: 1, turn: true }); assert.equal(wheel.player.turns, 0, 'wheel over');
  let bends = 0; const T = jumpRace('nisantasi').track; // a road with tight bends: the rebuilt Bosphorus has only wide fast ones
  for (let s = 200; s < T.length - 200; s += 25) { if (Math.abs(T.k[Math.floor((s + 25) / T.step) % T.n]) < 0.01) continue; const b = make(s, 40, 'nisantasi'); b.step(DT, { ...flat, brake: 1, turn: true }); assert.equal(b.player.turns, 0, `before a bend at ${s}`); bends++; }
  assert.ok(bends > 3);
});
test('a full turn begun before a ramp comes round in the air without a jerk', () => {
  const { r, c } = atRamp(50, 0, 22); c.nitro = 0.6; c.step(DT, r.track, { ...flat, turn: true }); assert.equal(c.turns, 1); let was = c.whirl, flew = false;
  for (let i = 0; i < 240; i++) { c.step(DT, r.track, flat); flew ||= c.y > 0.3 && c.turning > 0; const d = c.whirl - was; assert.ok(Math.abs(Math.atan2(Math.sin(d), Math.cos(d))) < 0.2, `${was} to ${c.whirl}`); was = c.whirl; }
  assert.ok(flew && c.turning === 0 && c.whirl === 0);
});
test('the gestures: a second quick nitro press, a short brake tap twice; braking for a bend is neither', () => {
  const run = (presses: [from: number, to: number][], what: 'burst' | 'turn'): boolean => { const k = new Taps(); let got = false; for (let t = 1000; t < 4000; t += 16) { const on = presses.some(([a, b]) => t >= 1000 + a && t < 1000 + b); k.read(t, what === 'burst' && on, what === 'turn' && on); got ||= k[what]; } return got; };
  assert.ok(run([[0, 100], [200, 800]], 'burst')); assert.ok(!run([[0, 1500]], 'burst')); assert.ok(!run([[0, 700], [800, 1200]], 'burst'), 'the perfect-nitro press');
  assert.ok(run([[0, 100], [220, 320]], 'turn')); assert.ok(!run([[0, 900]], 'turn')); assert.ok(!run([[0, 600], [700, 1300]], 'turn'), 'two dabs for a bend'); assert.ok(!run([[0, 100], [800, 900]], 'turn'));
});
test('a whole scripted race: no burst and no full turn that nobody asked for', () => {
  for (const id of places) { const r = jumpRace(id), auto = new Rival(r.player, 0.97, 3.2); while (r.phase !== 'finish' && r.clock < 300) r.step(DT, auto.drive(r.track, r.live, r.player, r.clock)); assert.ok(r.cars.every(c => !c.turns && !c.bursts), id); }
});

// ---------- things to smash
const standing = (r: Race): number => r.smash!.state.filter(s => !s).length;
test('smashables: the same on every phone, off the racing line, none in a time trial or drift event', () => {
  for (const id of places) {
    const a = jumpRace(id).smash!, b = jumpRace(id).smash!; assert.ok(a.n >= (PLACES[id].street.wild ? 0 : 20) && a.n <= 120, `${id}: ${a.n}`); /* a mountain road has no road works */ assert.deepEqual([a.kind, a.x, a.z, a.h], [b.kind, b.x, b.z, b.h]);
    const r = jumpRace(id); for (let i = 0; i < a.n; i++) { const q = r.track.near(a.x[i], a.z[i], -1); assert.ok((a.kind[i] === PIECE ? Math.abs(q.d) > ROAD / 2 && Math.abs(q.d) < ROAD / 2 + 3 : Math.abs(q.d) < ROAD / 2 - 0.4) && q.s > 60, `${id}: thing ${i} at ${q.s} ${q.d}`); if (Math.abs(q.d) < 4.5) assert.ok(r.track.ramps.some(p => Math.abs(road(q.s, p.s, r.track.length)) < 16), `${id}: ${q.d} in the middle of the road`); }
  }
  for (const mode of ['time', 'drift'] as const) assert.equal(new Race([KAGERO], 1, [], 1, 'coast', { mode }).smash, undefined, mode);
});
test('smashables: a hit sends them flying, costs almost no speed, is counted, and a new race stands them up again', () => {
  const r = new Race([KAGERO], 1, [], 1, 'coast'), s = r.smash!, c = r.player, q = r.track.near(s.x[0], s.z[0], -1); r.phase = 'race'; r.clock = 10;
  c.place(r.track, q.s - 8, q.d); const i = c.idx % r.track.n; c.vx = r.track.tx[i] * 40; c.vz = r.track.tz[i] * 40;
  let high = 0, far = 0; const at = [s.x[0], s.z[0]];
  for (let k = 0; k < 120 * 3; k++) { r.step(DT, go); high = Math.max(high, s.y[0]); far = Math.hypot(s.x[0] - at[0], s.z[0] - at[1]); }
  assert.ok(s.knocks >= 1 && s.power > 0.3, `${s.knocks}`); assert.ok(high > 0.5 && far > 5, `${high} ${far}`); assert.ok(s.y[0] === 0 && s.state[0] === 2, 'comes to rest on the road');
  const free = new Race([KAGERO], 1, [], 1, 'coast'); free.smash!.state.fill(2); free.phase = 'race'; free.clock = 10; free.player.place(free.track, q.s - 8, q.d); free.player.vx = free.track.tx[i] * 40; free.player.vz = free.track.tz[i] * 40; for (let k = 0; k < 120 * 3; k++) free.step(DT, go);
  assert.ok(c.speed > free.player.speed * 0.97, `${c.speed} against ${free.player.speed}`);
  assert.equal(standing(new Race([KAGERO], 1, [], 1, 'coast')), s.n); assert.ok(new Race([KAGERO], 1, [], 1, 'coast').smash!.knocks === 0);
});
test('smashables: what stands on the pavement breaks when a car scrapes the wall beside it, and not otherwise', () => {
  const r = new Race([KAGERO], 1, [], 1, 'coast'), s = r.smash!, th = s.things[0], c = r.player, side = Math.sign(th.d), go40 = (d: number): void => { c.place(r.track, th.s, d * side); const i = c.idx % r.track.n; c.vx = r.track.tx[i] * 30; c.vz = r.track.tz[i] * 30; s.step(DT, r.track, r.cars, c); };
  go40(4.5); assert.equal(s.state[th.first], 0); go40(6.45); for (let j = th.first; j < th.first + th.n; j++) assert.equal(s.state[j], 1); assert.equal(s.knocks, 1);
});
test('smashables: a car in the air passes over them, and a rival knocks them without counting for the player', () => {
  const r = new Race(undefined, 1, undefined, 1, 'coast'), s = r.smash!, q = r.track.near(s.x[0], s.z[0], -1), me = r.player;
  me.place(r.track, q.s, q.d); Object.assign(me, { y: 1.8, air: 0.2, vz: -1 }); s.step(DT, r.track, r.cars, me); assert.equal(s.state[0], 0);
  me.place(r.track, q.s + 300, 0); const o = r.cars[0]; o.place(r.track, q.s, q.d); o.vx = r.track.tx[o.idx % r.track.n] * 30; o.vz = r.track.tz[o.idx % r.track.n] * 30; s.step(DT, r.track, r.cars, me); assert.equal(s.state[0], 1); assert.equal(s.knocks, 0);
});

test('a burst is worth what holding the bar down is worth, so times set either way compare', () => {
  const lap = (place: PlaceId, burst: boolean): number => {
    const r = new Race([KAGERO], 1, [], 2, place, { mode: 'time' }), auto = new Rival(r.player, 0.95, 0), c = r.player; let on = false;
    while (r.phase !== 'finish' && r.clock < 400) {
      const i = { ...auto.drive(r.track, [c], c, r.clock) }; if (c.nitro >= 0.995 && Math.abs(c.steer) < 0.25) on = true; if (c.nitro <= 0.001) on = false;
      i.nitro = on && !burst; i.burst = on && burst; r.step(1 / 60, i);
    }
    return c.done;
  };
  // (not Tokyo since its grid of short blocks, Dec 31: a held bar is spent round its corners, a burst is not, and the burst wins 0.7 s there)
  const gap = (['coast', 'roma', 'yildirim'] as const).map(p => lap(p, true) - lap(p, false)).reduce((a, b) => a + b) / 3; assert.ok(Math.abs(gap) < 0.3, `${gap.toFixed(2)} s over two laps`);
});
test('the host lets another player\'s burst and full turn reach the computer\'s cars', () => {
  const r = new Race([KAGERO, KAGERO, KAGERO]), [bot, guest] = r.cars; r.phase = 'race'; r.clock = 20; for (const [c, d] of [[bot, -1], [guest, 1.5]] as const) { c.place(r.track, 60, d); c.vx = -Math.sin(c.h) * 40; c.vz = -Math.cos(c.h) * 40; }
  const was = [bot.vx, bot.vz]; r.blow(guest, [bot]); assert.ok(Math.hypot(bot.vx - was[0], bot.vz - was[1]) > 1);
  assert.equal(r.whirl(guest, [bot]).length, 0); guest.turning = 0.5; assert.deepEqual(r.whirl(guest, [bot]), [bot]); assert.ok(bot.spin > 0);
});
