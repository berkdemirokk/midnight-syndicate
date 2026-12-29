// One phone leaves mid-race: records every note the other page shows, so a short "X left" note cannot be missed. usage: npx vite build && node tools/online_leave.mjs (scale 0.08: two CPU-drawn pages at once)
import { preview } from 'vite';
import { launch } from './browser.mjs';
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), url = `http://localhost:${v.httpServer.address().port}/`, b = await launch(['--autoplay-policy=no-user-gesture-required']);
const c = await b.newContext({ viewport: { width: 852, height: 393 }, locale: 'tr-TR', hasTouch: true, isMobile: true }), wait = (p, f) => p.waitForFunction(f, null, { timeout: 900000, polling: 100 });
await c.addInitScript(() => { localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true}'); addEventListener('DOMContentLoaded', () => { window.__notes = []; const n = document.querySelector('#net-note'); new MutationObserver(() => window.__notes.push([performance.now() | 0, n.hidden, n.textContent])).observe(n, { attributes: true, childList: true, characterData: true, subtree: true }); }); });
const pages = []; const errs = [];
for (const name of ['Ada', 'Deniz']) { const p = await c.newPage(); p.on('pageerror', e => errs.push(name + ' ' + e.message)); p.on('console', m => m.type() === 'error' && errs.push(name + ' console ' + m.text())); await p.goto(`${url}?scale=0.08&auto&menu&online=local&name=${name}`); await wait(p, 'window.__frames>2'); pages.push(p); }
for (const p of pages) await p.tap('#m-online');
await Promise.all(pages.map(p => wait(p, () => document.querySelectorAll('#o-seats li:not(.empty) img[src^="data:"]').length === 2)));
await pages[0].tap('#o-go'); await pages[1].waitForTimeout(600); await pages[1].tap('#o-go');
await Promise.all(pages.map(p => wait(p, 'document.body.dataset.mode === "race" && window.__race.clock > 6')));
console.log('racing', await pages[1].evaluate('JSON.stringify(window.__race)'));
await pages[0].close({ runBeforeUnload: true });
await pages[1].waitForTimeout(150000);
console.log('notes', JSON.stringify(await pages[1].evaluate('window.__notes')));
console.log('mode', await pages[1].evaluate('document.body.dataset.mode'), await pages[1].evaluate('JSON.stringify(window.__race)'));
console.log('errors', errs.slice(0, 6));
await b.close(); await v.close(); process.exit(0);
