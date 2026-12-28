import test from 'node:test';
import assert from 'node:assert/strict';
import { LINKS, shown } from '../src/links';

test('privacy and support links: plain https or hidden', () => {
  assert.ok(shown(LINKS.privacy) && shown(LINKS.support));
  assert.equal(shown(''), false); assert.equal(shown('http://x.org/p'), false); assert.equal(shown('javascript:alert(1)'), false);
});
