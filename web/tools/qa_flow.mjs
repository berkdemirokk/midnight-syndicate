// QA: money, saves, the whole career with real taps (autopilot drives). usage: SE_GPU=0 node tools/qa_flow.mjs [pay|shop|saves|career]; the first three do not depend on each other and may run side by side; edge runs all three
import { start, open, go, save, wait, mode } from './qa_lib.mjs';
const part = process.argv[2] ?? 'edge', { v, b, url } = await start();
let bad = 0; const fail = m => { bad++; console.log('FAIL', m); }, ok = (x, m) => { if (!x) fail(m); else console.log('ok', m); };
const fast = 'auto&menu&skip=600&scale=0.1';
const { c, p, errors } = await open(b); p.setDefaultTimeout(60000);
// The race list opens from the menu or from the garage; the garage opens from the menu
const list = async x => x.tap(await x.isVisible('#m-races') ? '#m-races' : '#start'), shop = async x => { if (await x.isVisible('#m-garage')) await x.tap('#m-garage'); };
const done = () => wait(p, () => document.body.dataset.mode === 'done', null, 400000), garage = () => wait(p, () => document.body.dataset.mode === 'garage', null, 400000);
// The prize counts up from zero on screen: read it once it has stood still
const prize = async () => { const read = async () => Number((await p.textContent('#f-money')).replace(/\D/g, '')); let was = -1, now = await read(); for (let i = 0; i < 60 && (now !== was || !now); i++) { was = now; await p.waitForTimeout(700); now = await read(); } return now; }; // a slow renderer can hold it at 0 for seconds
const raceFirst = async () => { await list(p); await p.tap('#r-list .next'); await done(); };

const doing = x => part === x || part === 'edge';
if (doing('pay')) {
  await go(p, url, fast);
  // the first race shows the controls on its loading screen, and only the first
  await list(p); await p.tap('#r-list .ev:not(.today)'); await wait(p, () => document.body.dataset.mode !== 'garage'); ok(await p.evaluate(() => document.querySelector('#loading').classList.contains('how')), 'controls on the first loading screen'); await done();
  let s = await save(p), pz = await prize(); ok(s.money === 6000 + pz && s.races === 1, `first pay-out ${pz}, money ${s.money}`);
  // double tap retry / next: one race each
  await p.evaluate(() => { const b = document.querySelector('#f-retry'); b.click(); b.click(); b.click(); }); await wait(p, () => document.body.dataset.mode !== 'done'); await done(); let t = await save(p); ok(t.races === 2 && t.money === s.money + await prize(), `triple retry = one race (races ${t.races}, +${t.money - s.money})`);
  s = t; await p.evaluate(() => { const b = document.querySelector('#f-next'); b.click(); b.click(); document.querySelector('#f-back').click(); }); await p.waitForTimeout(4000); t = await save(p); console.log('next,next,back ->', await mode(p), 'races', t.races, 'money +', t.money - s.money);
  if (await mode(p) !== 'garage') { await done(); await p.tap('#f-back'); } await garage(); // the second Next may have started a race: let it finish
  // reload on the result screen
  await raceFirst(); s = await save(p); await go(p, url, fast); t = await save(p); ok(t.money === s.money && t.races === s.races, 'reload on result: nothing gained or lost');
  // reload in the middle of a race
  await go(p, url, 'auto&menu&scale=0.1'); await list(p); await p.tap('#r-list .next'); await wait(p, 'window.__race?.clock>1'); await go(p, url, fast); t = await save(p); ok(t.money === s.money && t.races === s.races, 'reload mid race: no change');
  // close the page the moment the line is crossed
  await list(p); await p.tap('#r-list .next'); await wait(p, () => window.__race?.phase === 'finish', null, 120000);
  const shown = await p.evaluate(() => JSON.parse(localStorage.getItem('se.save'))); await p.close(); const p2 = await c.newPage(); await go(p2, url, fast); t = await save(p2); ok(t.money === shown.money && t.races === s.races + 1, `closed during pay-out: paid once (races ${s.races}->${t.races}, +${t.money - s.money})`); await p2.close();
}
if (doing('shop')) {
  const q = await c.newPage(); q.on('pageerror', e => errors.push(e.message)); await go(q, url, fast);
  // upgrade: hammer the button with exactly enough for one level
  await shop(q); await q.tap('#g-tune'); await q.evaluate(() => { const s = JSON.parse(localStorage.getItem('se.save')) ?? { v: 1 }; s.money = 4300; localStorage.setItem('se.save', JSON.stringify(s)); }); await go(q, url, fast); await shop(q); await q.tap('#g-tune');
  const before = await save(q); await q.evaluate(() => { const b = document.querySelector('#g-buy'); for (let i = 0; i < 10; i++) b.click(); }); let a = await save(q); ok(a.money >= 0 && a.money <= before.money, `10 fast upgrade taps: money ${before.money}->${a.money}, engine ${a.cars[a.car].tune.engine}`);
  // buying: double taps on buy and on yes
  await q.evaluate(() => { const s = JSON.parse(localStorage.getItem('se.save')) ?? { v: 1 }; s.money = 100000; localStorage.setItem('se.save', JSON.stringify(s)); }); await go(q, url, fast);
  await shop(q); await q.tap('#strip [data-id=lumessa]'); await q.evaluate(() => { const b = document.querySelector('#g-buy'); b.click(); try { b.click(); } catch {} }); await q.evaluate(() => { const y = document.querySelector('#ask-yes'); y.click(); y.click(); }); await q.waitForTimeout(500);
  a = await save(q); ok(a.money === 5000 && a.cars.lumessa, `double buy: money ${a.money}`);
  await go(q, url, fast); ok((await save(q)).money === 5000, 'buy kept after reload');
  // locked race does nothing
  await list(q); await q.tap('#r-chapters button:nth-child(4)'); await q.tap('#r-list .ev:not(.today)', { force: true }); await q.waitForTimeout(1500); ok(await mode(q) === 'garage', 'locked race stays shut');
  await q.close();
}
if (doing('saves')) {
  // damaged saves
  const r = await c.newPage(); let errs = []; r.on('pageerror', e => errs.push(e.message)); await go(r, url, fast);
  for (const text of ['{', 'null', '[]', '""', '{"v":1}', '{"v":1,"money":-5,"car":"__proto__","cars":{"constructor":{}}}', '{"v":1,"money":1e99,"cars":"x","stars":[1]}', '{"v":1,"cars":{"kagero":{"tune":{"engine":99},"paint":"red"}},"car":"kagero"}', '{"v":2,"money":50}']) {
    await r.evaluate(x => { localStorage.setItem('se.save', x); localStorage.removeItem('se.save.bad'); }, text); errs = []; await r.reload(); await wait(r, 'window.__frames>2', null, 60000).catch(() => fail('no frames for ' + text));
    console.log('save', text.slice(0, 60), '-> wallet', await r.textContent('#w-money'), 'car', await r.textContent('#garage h1'), 'kept aside', !!(await r.evaluate(() => localStorage.getItem('se.save.bad'))), errs.join('|') || 'no errors');
  }
  // corrupt settings
  await r.evaluate(() => localStorage.setItem('se.settings', '{{{')); errs = []; await r.reload(); await wait(r, 'window.__frames>2'); ok(!errs.length, 'bad settings start clean');
  // blocked / full storage
  await r.addInitScript(() => { Storage.prototype.setItem = () => { throw new DOMException('full', 'QuotaExceededError'); }; }); errs = []; await r.reload(); await wait(r, 'window.__frames>2'); ok(!errs.length, 'full storage starts: ' + errs.join('|'));
  await r.close();
}
if (part === 'career') {
  // the whole career, buying as we go
  await go(p, url, fast);
  let lost = 0;
  for (let n = 0; n < 90; n++) {
    let s = await save(p) ?? { money: 6000, races: 0, stars: {} };
    await list(p); const next = p.locator('#r-list .next'); if (!(await next.count())) { console.log('no next race'); break; }
    const id = await next.getAttribute('data-id'); await next.tap(); await done();
    const t = await save(p), pz = await prize(); if (t.money !== s.money + pz || t.races !== s.races + 1) fail(`${id}: money ${s.money}+${pz} != ${t.money}`);
    const stars = Object.values(t.stars).reduce((x, y) => x + y, 0); console.log(n, id, 'place', t.place[id], 'stars', t.stars[id] ?? 0, 'total', stars, 'money', t.money, 'car', t.car);
    lost = t.stars[id] && t.stars[id] >= 1 && s.stars[id] === t.stars[id] ? lost + 1 : 0;
    await p.tap('#f-back'); await garage(); await shop(p);
    // shop: the dearest car we can pay for that is stronger, then cheapest parts
    for (const car of ['vantaro', 'furore', 'aurelion', 'falke', 'halcyon', 'kante']) { const u = await save(p); if (u.cars[car]) break; await p.tap(`#strip [data-id=${car}]`); const can = await p.evaluate(() => document.querySelector('#g-buy').ariaDisabled !== 'true'); if (can) { await p.tap('#g-buy'); await p.tap('#ask-yes'); await p.tap('#unlock'); console.log('  bought', car); break; } await p.tap('#g-back'); }
    await p.tap('#g-tune'); for (let k = 0; k < 8; k++) { const part = ['engine', 'tyres', 'brakes', 'aero'][k % 4]; await p.tap(`#parts [data-part=${part}]`); if (await p.evaluate(() => document.querySelector('#g-buy').ariaDisabled !== 'true')) await p.tap('#g-buy'); } await p.tap('#g-back');
    if (t.stars.c12e5) { console.log('CAREER COMPLETE after', t.races, 'races'); break; }
    if (lost >= 6) { console.log('STUCK'); break; }
  }
}
for (const e of errors) fail('page error ' + e);
await b.close(); v.httpServer.close(); console.log(bad ? 'FAIL ' + bad : 'PASS'); process.exit(bad ? 1 : 0);
