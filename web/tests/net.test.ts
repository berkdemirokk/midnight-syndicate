import assert from 'node:assert/strict';
import { test } from 'node:test';
import { AHEAD, Buffer, DELAY, ONLINE_SPEC, cleanName, onlineEvent, packEvent, photoUrl, ranked, readBoard, packState, readEvent, readState, Session, TALK, type State, type Transport } from '../src/net';
import { Race, Rival } from '../src/race/sim';

const st = (t: number, x = t * 10): State => ({ slot: 1, t, x, y: 0, z: 0, h: 0, vx: 10, vz: 0, prog: x, done: 0, steer: 0.5, drift: 0.2, brake: true, boost: false });
test('packets: round trip, and anything odd is refused', () => {
  const b = packState(st(3)), back = readState(b)!; assert.equal(back.x, 30); assert.ok(back.brake && !back.boost && Math.abs(back.steer - 0.5) < 0.01);
  for (const bad of [b.slice(1), new Uint8Array(37), Uint8Array.from(b, (v, i) => (i === 1 ? 9 : v)), packState({ ...st(1), x: 1e9 }), packState({ ...st(1), vx: NaN })]) assert.equal(readState(bad), null);
  assert.ok(Math.abs(readState(packState({ ...st(3), y: 2.3 }))!.y - 2.3) < 0.02, 'how high the car is');
  for (const [turn, burst] of [[1, false], [-1, true], [0, true]] as const) { const r = readState(packState({ ...st(3), turn, burst }))!; assert.ok(r.turn === turn && r.burst === burst && r.brake && !r.boost, 'the full turn and the burst'); }
  const hello = readEvent(packEvent({ t: 'hello', car: 'kante', paint: '#112233', look: { rim: 2, plate: '34 AB 1', had: ['rim:2'] } }))!; assert.deepEqual(hello, { t: 'hello', car: 'kante', paint: '#112233', look: { rim: 2 } });
  for (const bad of ['{', '{"t":"hello","car":"<img>","paint":"#112233"}', '{"t":"hello","car":"kante","paint":"red"}', '{"t":"start","seed":1,"place":"moon","sky":"night","ids":["a"]}', '{"t":"start","seed":1,"place":"coast","sky":"night","ids":["a","a"]}', '{"t":"start","seed":1,"place":"coast","sky":"day","ids":["a"]}', 'x', `{"t":"go","pad":"${'x'.repeat(700)}"}`]) assert.equal(readEvent(new TextEncoder().encode(bad)), null, bad);
});
test('interpolation: a lost packet is bridged, a late one finds its place, silence stops the car', () => {
  const q = new Buffer(); for (const t of [0, 0.066, 0.2, 0.133]) q.push(st(t), t); // 0.133 arrives after 0.2
  assert.ok(Math.abs(q.at(0.15 + DELAY)!.x - 1.5) < 0.1);
  const lost = new Buffer(); lost.push(st(0), 0); lost.push(st(0.2), 0.2); assert.ok(Math.abs(lost.at(0.1 + DELAY)!.x - 1) < 1e-6);
  assert.ok(Math.abs(q.at(9)!.x - (2 + 10 * AHEAD)) < 1e-6);
  q.push(st(-5), 1); assert.ok(q.at(DELAY)!.x === 0, 'a very old packet is dropped');
});

/** Phones on one table: every message arrives at once unless the line is cut. */
const table = (ids: string[]) => {
  const ends = new Map<string, { msg: (f: string, d: Uint8Array) => void; peer: (i: string, j: boolean, n: string) => void }>(); let clock = 0;
  const make = (me: string): Session => {
    const end = { msg: (_f: string, _d: Uint8Array): void => undefined, peer: (_i: string, _j: boolean, _n: string): void => undefined }; ends.set(me, end);
    const tr: Transport = { me, send: d => { if (ends.has(me)) for (const [id, o] of ends) if (id !== me) o.msg(me, d); }, onMessage: f => { end.msg = f; }, onPeer: f => { end.peer = f; }, close: () => { ends.delete(me); } };
    return new Session(tr, { car: 'kagero', paint: '#8e0f1e' }, () => clock);
  };
  const all = ids.map(make); for (const [id, e] of ends) for (const o of ids) if (o !== id) e.peer(o, true, o);
  for (const s of all) (s as unknown as { say(e: unknown): void }).say({ t: 'hello', v: TALK, car: 'kagero', paint: '#8e0f1e' });
  return { all, cut: (id: string) => ends.delete(id), pass: (dt: number) => { clock += dt; } };
};
test('two phones race, the host leaves, and the other takes the rivals over and finishes', () => {
  const t = table(['a', 'b']), [a, b] = t.all; assert.ok(a.host && !b.host && a.ready);
  a.start('coast', 'rain', 'race', 7); assert.deepEqual(b.setup?.ids, ['a', 'b']);
  const e = onlineEvent('coast', 'rain'), side = t.all.map(s => { const race = new Race(Array(4).fill(ONLINE_SPEC), 7, e.skills, e.laps, 'coast'); s.attach(race); return { s, race, me: new Rival(race.player, 0.98, 3.2) }; });
  const run = (sides: typeof side, seconds: number): void => { for (let i = 0; i < seconds * 60; i++) { t.pass(1 / 60); for (const x of sides) { x.s.tick(); if (x.s.running) x.s.step(1 / 60, x.me.drive(x.race.track, x.race.live, x.race.player, x.race.clock)); } } };
  run(side, 20);
  const [A, B] = side, seenA = B.race.cars[0]; assert.ok(Math.hypot(seenA.x - A.race.player.x, seenA.z - A.race.player.z) < 25, 'b sees a where a is'); assert.ok(B.race.player.progress(B.race.track) > 500);
  t.cut('a'); run([B], 8); assert.equal(seenA.out, 1, 'silent host is dropped'); assert.ok(b.host); assert.equal(B.race.rivals.length, 2);
  run([B], 200); assert.equal(B.race.phase, 'finish'); assert.ok(B.race.result >= 1 && B.race.result <= 3);
});
test('a jump is seen on the other phone', () => {
  const t = table(['a', 'b']), [a, b] = t.all; a.start('coast', 'night', 'race', 7);
  const e = onlineEvent('coast', 'night'), side = t.all.map(s => { const race = new Race(Array(4).fill(ONLINE_SPEC), 7, e.skills, e.laps, 'coast'); s.attach(race); return { s, race, me: new Rival(race.player, 0.98, 3.2) }; });
  const mine = side[0].race.player, seen = side[1].race.cars[0]; let own = 0, other = 0;
  for (let i = 0; i < 60 * 80; i++) { t.pass(1 / 60); for (const x of side) { x.s.tick(); if (x.s.running) x.s.step(1 / 60, x.me.drive(x.race.track, x.race.live, x.race.player, x.race.clock)); } own = Math.max(own, mine.y); other = Math.max(other, seen.y); }
  assert.ok(b && own > 1.4 && Math.abs(own - other) < 0.4, `${own} seen as ${other}`);
});
test('ready and votes: all must be ready, the most voted wins, the host breaks a tie, and no daylight', () => {
  const t = table(['a', 'b']), [a, b] = t.all;
  a.update({ ready: true, place: 'coast', sky: 'sunset' }); assert.ok(!a.all && !b.all);
  b.update({ ready: true, place: 'beyoglu', sky: 'sunset' }); assert.ok(a.all && b.all);
  assert.deepEqual(a.tally(), { place: 'coast', sky: 'sunset', kind: 'race' }); assert.deepEqual(b.tally(), a.tally(), 'both phones count the same');
  a.start('coast', 'sunset', 'race', 3); assert.ok(!a.mine.ready && !b.mine.ready, 'a rematch needs everyone again');
  b.rematch(); a.rematch(); assert.ok(!a.setup && !b.setup); a.update({ ready: true }); b.update({ ready: true }); assert.ok(a.all);
  assert.equal(onlineEvent('coast', 'rain').time, 'night');
});
test('the app and other players are not trusted', () => {
  assert.equal(cleanName('a\u202eb\nc' + 'x'.repeat(40)).length, 24); assert.equal(cleanName({}), '');
  assert.equal(photoUrl('abc"); x'), undefined); assert.equal(photoUrl('A'.repeat(30_000)), undefined); assert.equal(photoUrl('QUJD'), 'data:image/jpeg;base64,QUJD');
  assert.equal(readBoard({ type: 'board', place: 'moon', scope: 'world', state: 'ok' }), null);
  const board = readBoard({ type: 'board', place: 'coast', scope: 'world', state: 'ok', rows: [{ rank: 2, cs: 9000, name: 'B', me: 'yes' }, { rank: 1, cs: -1 }, null, { rank: 1, cs: 8000, name: 7 }] })!;
  assert.deepEqual(board.rows.map(r => [r.rank, r.name, r.me]), [[1, '?', false], [2, 'B', false]]);
});
test('which races reach the leaderboard: two laps of the same road in your own car', () => {
  const e = onlineEvent('coast', 'night'); assert.ok(ranked(e, true) && !ranked(e, false));
  assert.ok(ranked({ ...e, mode: 'time' }, false)); assert.ok(!ranked({ ...e, laps: 3 }, true) && !ranked({ ...e, mode: 'time', car: 'kagero' }, true) && !ranked({ ...e, mode: 'duel' }, true));
});
test('a phone with an older game is not kept in the room', () => {
  const t = table(['a', 'b']), old = t.all[1] as unknown as { say(e: unknown): void }; assert.equal(t.all[0].peers.size, 1);
  old.say({ t: 'hello', car: 'kagero', paint: '#8e0f1e' }); assert.equal(t.all[0].peers.size, 0);
});
