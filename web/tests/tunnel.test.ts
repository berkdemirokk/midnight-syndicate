import test from 'node:test';
import assert from 'node:assert/strict';
import { PLACES, TUNNEL, hasTunnel, tunnelAt, type PlaceId } from '../src/race/place';
import { Track } from '../src/race/sim';
import { Smash } from '../src/race/smash';

test('every tunnel stands clear of the start, the water, landmarks, ramps with their flight and side lanes', () => {
  for (const place of Object.keys(PLACES) as PlaceId[]) {
    if (!hasTunnel(place)) { assert.ok(['coast', 'balat', 'uludag', 'galata', 'bagdat'].includes(place), `${place} has no tunnel`); /* Bagdat: its tunnel mouth made it look like Rome (Dec 31) */ continue; } // the shore road crosses back on a low bridge; the narrow lanes, Galata's zigzag and the mountain road have none
    const [a, b] = TUNNEL[place], t = new Track(place), P = PLACES[place], clear = (from: number, to: number, what: string): void => assert.ok(b < from || a > to, `${place}: ${what} ${from}-${to} meets the tunnel ${a}-${b}`);
    assert.ok(b - a >= 100 && a > 150 && b < t.length - 60, place);
    clear(-60, P.sea, 'water'); for (const l of P.lots) clear(l.s, l.s + l.len, l.what); for (const r of t.ramps) clear(r.s - 14, r.s + r.len + 90, 'ramp'); for (const w of t.bypass) clear(w.a, w.b, 'side lane');
    for (const o of new Smash(t).things) clear(o.s, o.s, 'breakable thing');
    assert.equal(tunnelAt(place, a - 1), 0); assert.equal(tunnelAt(place, (a + b) / 2), 1);
  }
});
