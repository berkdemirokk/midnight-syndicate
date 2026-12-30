// Reverse races: the same road and town driven the other way. The reversed road must lie exactly on the forward one,
// its side lanes must be where the town built them, and a scripted driver must get round every road that offers it.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { PLACES, type PlaceId } from '../src/race/place';
import { KAGERO, Race, Rival, Track } from '../src/race/sim';

const ALL = Object.keys(PLACES) as PlaceId[];

test('a reversed road lies on the forward one, facing the other way', () => {
  for (const id of ALL) {
    const f = new Track(id), r = new Track(id, true), L = f.length;
    assert.ok(Math.abs(r.length - L) < 1e-6 && r.reverse && !f.reverse);
    for (let s = 0; s < L; s += 37.3) for (const d of [-6, 0, 4]) {
      const a = r.at(s, d), b = f.at(L - s, -d), turn = Math.abs(Math.atan2(Math.sin(a.h - b.h - Math.PI), Math.cos(a.h - b.h - Math.PI)));
      assert.ok(Math.hypot(a.x - b.x, a.z - b.z) < 0.05 && turn < 0.02, `${id} at ${s.toFixed(1)}`);
      assert.ok(Math.abs(r.fwd(s) - ((L - s) % L)) < 1e-6);
    }
    for (let s = 1; s < L; s += 5) { const w = r.way(s), v = f.way(L - s); assert.equal(!!w, !!v, `${id} lane at ${s}`); if (w && v) assert.equal(w.side, -v.side); }
  }
});

test('a scripted driver gets round every road the other way, as quickly as forward', () => {
  for (const id of ALL) {
    const lap = (reverse: boolean): { t: number; laps: number } => {
      const race = new Race([KAGERO, KAGERO, KAGERO, KAGERO], 3, [0.92, 0.9, 0.88], 2, id, { mode: 'circuit', traffic: true, reverse }), me = new Rival(race.player, 0.93, 3.2, 7);
      while (race.phase !== 'finish' && race.clock < 420) { race.step(1 / 60, me.drive(race.track, race.cars, race.player, race.clock)); assert.ok(Number.isFinite(race.player.x + race.player.z), `${id} lost`); }
      return { t: race.clock, laps: race.player.lap };
    };
    const f = lap(false), r = lap(true);
    assert.ok(r.t < 420, `${id} reverse never finished (${f.t.toFixed(0)} s forward)`);
    assert.ok(r.t < f.t * 1.25 && r.t > f.t * 0.75, `${id}: ${r.t.toFixed(0)} s reversed, ${f.t.toFixed(0)} s forward`);
  }
});
