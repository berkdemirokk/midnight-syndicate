import test from 'node:test';
import assert from 'node:assert/strict';
import { ACHIEVEMENTS, CHAPTERS, EVENTS, PART_NAME, SEASONS, daily, weekly } from '../src/career';
import { FLEET } from '../src/car/fleet';
import { PACKS } from '../src/iap';
import { PACK } from '../src/lang';
import { LANGS, isLang, pickLang } from '../src/lang/pick';
import { PLACES } from '../src/race/place';
import { MORE } from '../src/screens/paints';
import { en } from '../src/screens/text';

/** Every English text the game looks up in `words` out of a data table. */
const DATA = [
  ...Object.values(PLACES).map(p => p.name), ...CHAPTERS, ...SEASONS, ...EVENTS.map(e => e.name), ...ACHIEVEMENTS.flatMap(a => [a.name, a.how]), ...Object.values(PART_NAME),
  ...Object.values(FLEET).map(c => c.kind), ...PACKS.map(p => p.name), daily('2026-12-28').name, weekly('2026-W53').name,
].map(t => t.en).concat([...MORE, ...PACKS.flatMap(p => p.paints)].map(p => p[2]), 'Quick Race', 'Online Race', 'Against the computer');

/** Digits and arrows of a text; thousands separators differ by language. */
const marks = (s: string): string[] => (s.replace(/(\d)[.,\s\u00a0\u202f](?=\d{3}(\D|$))/g, '$1').match(/\d+|[↑↓←→◀▶★]/g) ?? []).sort();

/** Same keys and types; functions are called with sample arguments. */
const same = (base: unknown, got: unknown, at: string): void => {
  assert.equal(typeof got, typeof base, `${at} is missing or of another type`);
  if (typeof base === 'function') {
    const f = got as (...a: unknown[]) => unknown;
    for (const k of [1, 2, 3]) for (const s of [f(String(k), String(k + 10), String(k + 20))].flat()) assert.ok(typeof s === 'string' && s.length && !s.includes('undefined'), `${at}(${k}) gave ${JSON.stringify(s)}`);
  } else if (typeof base === 'string') {
    if (base) assert.ok((got as string).length, `${at} is empty`);
    assert.deepEqual(marks(got as string), marks(base), `${at}: numbers or signs differ from the English`);
  } else if (base && typeof base === 'object') {
    assert.deepEqual(Object.keys(got as object).sort(), Object.keys(base).sort(), `${at} has other keys`);
    for (const [k, v] of Object.entries(base)) same(v, (got as Record<string, unknown>)[k], `${at}.${k}`);
  }
};

for (const [lang, pack] of Object.entries(PACK)) {
  test(`${lang}: every screen, HUD and pad text is there`, () => {
    same(en, pack.ui, `${lang}.ui`);
    // hud.ts and input.ts need a DOM; tsc holds these to their types, here the four are held to each other
    same(PACK.it.hud, pack.hud, `${lang}.hud`); same(PACK.it.pads, pack.pads, `${lang}.pads`); same(PACK.it.lines, pack.lines, `${lang}.lines`);
  });
  test(`${lang}: every data text has a word, with its numbers kept`, () => {
    const missing = [...new Set([...DATA, ...Object.keys(PACK.it.words), ...Object.keys(PACK.de.words)])].filter(t => !pack.words[t]);
    assert.deepEqual(missing, [], `src/lang/${lang}.ts is missing words for: ${missing.map(t => JSON.stringify(t)).join(', ')}`);
    for (const [k, v] of Object.entries(pack.words)) assert.deepEqual(marks(v), marks(k), `${lang} "${k}" -> "${v}"`);
  });
}

test('the saved language wins, else the phone’s, else English', () => {
  assert.equal(pickLang('fr', 'it-IT'), 'fr'); assert.equal(pickLang(undefined, 'it-IT'), 'it'); assert.equal(pickLang(undefined, 'nl-NL'), 'en');
  assert.equal(pickLang(undefined, 'tr'), 'tr'); assert.equal(pickLang(undefined, undefined), 'en'); assert.equal(pickLang('xx', 'es-419'), 'es');
  assert.ok(!isLang('toString')); assert.equal(Object.keys(LANGS).length, 6);
});
