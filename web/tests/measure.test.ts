import test from 'node:test';
import assert from 'node:assert/strict';
import { COLLECT, _measure, body, canSend, flush, mark, plain, progressFrom, share, sharing } from '../src/measure';
import { LINKS, shown } from '../src/links';

test('nothing leaves the phone while no collector is set', () => {
  _measure.reset(); assert.equal(COLLECT, ''); assert.equal(canSend(), false);
  mark('open'); let calls = 0;
  assert.equal(flush(() => { calls++; return true; }), 0); assert.equal(calls, 0);
});

test('lines carry progress and no id; the log is capped at 200', () => {
  _measure.reset(); progressFrom(() => ({ races: 7, chapter: 2 }));
  for (let i = 0; i < 230; i++) mark('start', { e: `c1e${i % 5}` });
  const l = _measure.lines(); assert.equal(l.length, 200);
  assert.deepEqual(l.at(-1)!.p, { races: 7, chapter: 2, day: 0 });
  assert.ok(!JSON.stringify(l).match(/"(id|uid|device|name|plate)"/));
});

test('a set collector gets each new line once, and only while sharing is on', () => {
  _measure.reset(); _measure.to('https://collector.example/in'); mark('open'); mark('start', { e: 'c1e1' });
  const got: string[] = []; const send = (_u: string, b: string): boolean => (got.push(b), true);
  assert.equal(flush(send), 2); assert.equal(flush(send), 0);
  mark('finish', { e: 'c1e1', pos: 1 }); assert.equal(flush(send), 1);
  assert.equal(JSON.parse(got[1]).lines[0].k, 'finish');
  share(false); assert.equal(sharing(), false); mark('quit'); assert.equal(flush(send), 0);
  share(true); assert.equal(flush(send), 0, 'what was held back while off stays unsent');
  mark('open'); assert.equal(flush(send), 1);
  assert.equal(flush(() => false), 0); // a failed send keeps the lines for next time
});

test('a failed send keeps the lines', () => {
  _measure.reset(); _measure.to('https://collector.example/in'); mark('open');
  assert.equal(flush(() => false), 0); assert.equal(_measure.sent(), 0);
  assert.equal(flush(() => true), 1);
});

test('errors keep message and line, never the page address, and stop after five a start', () => {
  _measure.reset();
  for (let i = 0; i < 9; i++) _measure.caught(new Error('boom at app://localhost/assets/index-abc.js:12'), 'app://localhost/assets/index-abc.js:12');
  const e = _measure.lines().filter(l => l.k === 'error'); assert.equal(e.length, 5);
  assert.ok(!JSON.stringify(e).includes('app://')); assert.match(String(e[0].d!.at), /index-abc\.js:12/);
  assert.equal(plain('x'.repeat(500)).length, 120);
});

test('privacy and support links: plain https or hidden', () => {
  assert.ok(shown(LINKS.privacy) && shown(LINKS.support));
  assert.equal(shown(''), false); assert.equal(shown('http://x.org/p'), false); assert.equal(shown('javascript:alert(1)'), false);
});

test('PostHog format: anonymous events, one random id per start, no person profile; needs a project token', () => {
  _measure.reset(); progressFrom(() => ({ races: 3, chapter: 1 }));
  _measure.to('https://eu.i.posthog.com/batch/', 'posthog', ''); assert.equal(canSend(), false);
  _measure.to('https://eu.i.posthog.com/batch/', 'posthog', 'phc_test123'); assert.equal(canSend(), true);
  mark('finish', { e: 'c1e1', pos: 2 }); mark('quit', { e: 'c1e2', s: 40 });
  const b = JSON.parse(body(_measure.lines(), 'posthog', 'phc_test123'));
  assert.equal(b.api_key, 'phc_test123'); assert.equal(b.batch.length, 2);
  assert.equal(b.batch[0].event, 'se_finish'); assert.equal(b.batch[0].properties.$process_person_profile, false);
  assert.equal(b.batch[0].properties.races, 3); assert.equal(b.batch[0].distinct_id, b.batch[1].distinct_id);
  assert.ok(!Number.isNaN(Date.parse(b.batch[0].timestamp)));
});
