import test from 'node:test';
import assert from 'node:assert/strict';
import { TALK, onlineEvent, packEvent, readEvent } from '../src/net';

test('online drift: the kind and the score travel between phones and are checked', () => {
  assert.equal(TALK, 5);
  assert.deepEqual(readEvent(packEvent({ t: 'score', s: 18250 })), { t: 'score', s: 18250 });
  assert.equal(readEvent(packEvent({ t: 'score', s: -1 } as never)), null);
  assert.equal(readEvent(packEvent({ t: 'score', s: 2.5 } as never)), null);
  const st = readEvent(packEvent({ t: 'start', seed: 4, place: 'coast', sky: 'night', ids: ['a', 'b'], kind: 'drift' }));
  assert.equal(st && st.t === 'start' && st.kind, 'drift');
  const odd = readEvent(new TextEncoder().encode(JSON.stringify({ t: 'start', seed: 4, place: 'coast', sky: 'night', ids: ['a'], kind: 'demolition' })));
  assert.ok(odd && odd.t === 'start' && odd.kind === undefined, 'an unknown kind is dropped, so the race is a plain one');
  assert.equal(onlineEvent('coast', 'night', 'drift').mode, 'drift'); assert.equal(onlineEvent('coast', 'night').mode, 'circuit');
});
