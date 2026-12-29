// Two pages of one browser race each other through BroadcastChannel: once to the finish, once with the second page closed mid-race.
// Drawn very small so two pictures at once stay light on the graphics card. usage: npx vite build && node tools/online.mjs
import { mkdirSync } from 'node:fs';
import { preview } from 'vite';
import { launch } from './browser.mjs';
mkdirSync('shots', { recursive: true });
const v = await preview({ ...(process.env.DIST ? { build: { outDir: process.env.DIST } } : {}), preview: { port: 0 }, logLevel: 'error' }), b = await launch(['--disable-background-timer-throttling', '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding']), url = `http://localhost:${v.httpServer.address().port}/`;
let bad = 0; const ok = (x, m) => { if (!x) bad++; console.log(x ? 'ok  ' : 'FAIL', m); };
for (const leave of [false, true]) {
  const c = await b.newContext({ viewport: { width: 852, height: 393 }, locale: 'tr-TR', hasTouch: true, isMobile: true }), wait = (p, f) => p.waitForFunction(f, null, { timeout: 280000 });
  await c.addInitScript(() => localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true}'));
  const pages = [];
  for (const name of ['Ada', 'Deniz']) { const p = await c.newPage(); p.on('pageerror', e => { bad++; console.log(name, 'ERR', e.message); }); await p.goto(`${url}?scale=0.3&auto&menu&online=local&name=${name}`); await wait(p, 'window.__frames>2'); pages.push(p); }
  for (const p of pages) await p.tap('#m-online');
  await Promise.all(pages.map(p => wait(p, () => document.querySelectorAll('#o-seats li:not(.empty) img[src^="data:"]').length === 2)));
  await pages[0].tap('#o-go'); await pages[1].waitForTimeout(600);
  if (!leave) await pages[1].screenshot({ path: 'shots/online_lobby.png' });
  await pages[1].tap('#o-go');
  const host = pages[0]; // one of the two leaves mid-race
  await Promise.all(pages.map(p => wait(p, 'document.body.dataset.mode === "race" && window.__race.clock > 6')));
  const at = await Promise.all(pages.map(p => p.evaluate('window.__race')));
  ok(Math.abs(at[0].clock - at[1].clock) < 1.5, `countdown together: clocks ${at.map(r => r.clock.toFixed(2)).join(' / ')}, places ${at.map(r => r.pos).join(' / ')}`);
  if (!leave) for (const [i, p] of pages.entries()) await p.screenshot({ path: `shots/online_race_${i}.png` });
  const stay = pages[1];
  if (leave) { await host.close({ runBeforeUnload: true }); await wait(stay, () => !document.querySelector('#net-note').hidden && document.querySelector('#net-note').textContent.includes('ayrıldı')); ok(true, `told: ${await stay.textContent('#net-note')}`); await stay.screenshot({ path: 'shots/online_left.png' }); }
  const rest = leave ? [stay] : pages;
  await Promise.all(rest.map(p => wait(p, () => document.body.dataset.mode === 'done')));
  const res = await Promise.all(rest.map(p => p.evaluate(() => [document.querySelector('#f-title').textContent, document.querySelector('#f-money').textContent])));
  ok(res.every(r => r[1] !== '–'), `finished: ${JSON.stringify(res)}`);
  if (!leave) { ok(res[0][0] !== res[1][0], 'the two have different places');
    ok((await rest[0].locator('#f-table li').count()) === 4, 'a table of four'); await rest[0].screenshot({ path: 'shots/online_result.png' });
      for (const p of rest) await p.tap('#f-retry'); await Promise.all(rest.map(p => wait(p, () => document.querySelectorAll('#o-seats li:not(.empty)').length === 2))); for (const p of rest) await p.tap('#o-go');
      await Promise.all(rest.map(p => wait(p, 'document.body.dataset.mode === "race" && window.__race.clock < 0'))); ok(true, 'rematch starts'); }
  await c.close();
}
// A friend's invitation, with the app's bridge faked: the old room and its stranger are left first; during a race it waits for the garage
{
  const c = await b.newContext({ viewport: { width: 852, height: 393 }, locale: 'tr-TR', hasTouch: true, isMobile: true }), p = await c.newPage();
  p.on('pageerror', e => { bad++; console.log('invite ERR', e.message); });
  await c.addInitScript(() => { localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true}'); window.sent = []; window.webkit = { messageHandlers: { gc: { postMessage: m => m.cmd !== 'send' && window.sent.push(m.cmd) } } }; });
  await p.goto(`${url}?scale=0.3&auto&menu`); await p.waitForFunction('window.__frames>2', null, { timeout: 280000 });
  const app = e => p.evaluate(e => window.__gc(e), e), since = () => p.evaluate(() => window.sent.splice(0).filter(c => c === 'find' || c === 'leave').join());
  await p.tap('#m-online'); await app({ type: 'me', me: 'm', name: 'Ada' }); await app({ type: 'join', id: 'z', name: 'Yabanci' }); await since();
  await app({ type: 'invited' }); let got = await since(); ok(got === 'leave,find', `invite in the open room leaves it, then looks: ${got}`);
  ok(!(await p.textContent('#o-seats')).includes('Yabanci'), 'the stranger is gone');
  await p.tap('#o-close'); await p.tap('#m-quick'); await p.tap('#q-go'); await p.waitForFunction('window.__race?.clock > 0.5', null, { timeout: 280000 }); await since();
  await app({ type: 'invited' }); got = await since(); ok(!got && !(await p.locator('#d-online[open]').count()), 'invite during a race waits');
  await p.tap('#pause'); await p.tap('#p-quit'); await p.waitForSelector('#d-online[open]', { timeout: 280000 }); got = await since(); ok(got === 'find', `the room opens in the garage: ${got}`);
  await c.close();
}
await b.close(); v.httpServer.close(); console.log(bad ? 'FAIL' : 'PASS'); process.exit(bad ? 1 : 0);
