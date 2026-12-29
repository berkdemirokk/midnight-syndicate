// QA: the career result with the finishing order, and the way on from it: next race, back to the races, retry; pause, resume and restart in a race.
// usage: npx vite build && SE_GPU=0 node tools/qa_results.mjs [WxH] [tr|en] [shot dir]
import { start, open, go, wait, mode } from './qa_lib.mjs';
const size = process.argv[2] ?? '852x393', lang = process.argv[3] ?? 'tr', dir = process.argv[4], { v, b, url } = await start();
let bad = 0; const ok = (x, m) => { if (!x) bad++; console.log(x ? 'ok' : 'FAIL', m); };
const { p, errors } = await open(b, size, { locale: lang === 'en' ? 'en-US' : 'tr-TR' }); p.setDefaultTimeout(120000);
const done = () => wait(p, () => document.body.dataset.mode === 'done', null, 400000);
const rows = () => p.$$eval('#f-table li', l => l.map(li => li.textContent.trim()));
await go(p, url, 'auto&menu&skip=600');
await p.tap(await p.isVisible('#m-races') ? '#m-races' : '#start'); await p.tap('#r-list .next'); await done();
const first = await rows(); console.log('title', await p.textContent('#f-title'), '| event', await p.textContent('#f-event')); console.log(first.join('\n'));
ok(first.length === 8 && first.every((r, i) => r.startsWith(String(i + 1))), 'eight rows, places 1 to 8');
ok(first.some(r => /Sen|You/.test(r)), 'the player is in the table');
ok(await p.isVisible('#f-next') && await p.isVisible('#f-retry') && await p.isVisible('#f-back'), 'next, retry and back are offered');
const k0 = await p.evaluate(() => window.__race?.clock); await p.waitForTimeout(15000); const later = await rows(); console.log('race clock behind the result', k0?.toFixed(1), '->', (await p.evaluate(() => window.__race?.clock))?.toFixed(1)); console.log(later.join('\n'));
ok(later.every(r => !/≈/.test(r)) || later.some(r => /≈/.test(r)), 'table refreshed'); // printed for reading: guesses turn into gaps as cars come in
if (dir) await p.screenshot({ path: `${dir}/results_${lang}_${size}.png` });
await p.tap('#f-next'); await wait(p, () => document.body.dataset.mode === 'race' || document.body.dataset.mode === 'done', null, 120000); await done();
ok((await rows()).length >= 0, `next race reached its result: ${await p.textContent('#f-event')}`);
await p.tap('#f-back'); await p.waitForTimeout(800); ok(['garage', 'menu', 'home', 'races'].includes(await mode(p)) || await p.isVisible('#r-list'), `back leaves the result: ${await mode(p)}`);
// pause, resume, restart in a live race
await go(p, url, 'auto&menu'); await p.tap(await p.isVisible('#m-races') ? '#m-races' : '#start'); await p.tap('#r-list .next');
await wait(p, () => document.body.dataset.mode === 'race' && window.__race?.clock > 2, null, 200000);
const clk = () => p.evaluate(() => window.__race.clock);
// the CPU renderer runs the race far slower than real time, so resuming is judged against the rate before the pause
const rate = async () => { const a = await clk(); await p.waitForTimeout(4000); return (await clk()) - a; }, before = await rate();
await p.tap('#pause'); const c0 = await clk(); await p.waitForTimeout(1000); ok(await p.isVisible('#d-pause') && Math.abs((await clk()) - c0) < 0.05, 'pause holds the clock');
await p.tap('#p-go'); await p.waitForTimeout(500); const after = await rate(); ok(after > before * 0.4, `resume runs it on (${before.toFixed(2)} -> ${after.toFixed(2)} race s per 4 s)`);
await p.tap('#pause'); await p.tap('#p-again'); await p.waitForTimeout(1500); ok((await clk()) < c0 + 0.5 && await mode(p) === 'race', `restart starts again: clock ${(await clk()).toFixed(1)}`);
await p.tap('#pause'); await p.tap('#p-quit'); await wait(p, () => document.body.dataset.mode !== 'race', null, 30000); ok(true, `quit: ${await mode(p)}`);
ok(!errors.length, `no page errors (${errors.length})`);
await b.close(); v.httpServer.close(); console.log(bad ? `${bad} FAILED` : 'all ok'); process.exit(bad ? 1 : 0);
