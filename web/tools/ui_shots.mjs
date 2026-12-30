// Interface pictures at iPhone point sizes, with notch and home-bar insets faked, against a running dev server.
// usage (cwd web/): npx vite --port 5182 & node tools/ui_shots.mjs <outdir> <WxH> <tr|en|it|de|fr|es> <screen> [screen ...]
// SET='{...}' merges into the saved settings first (large text, clear colours...).
// screens: menu quick garage store settings hud pause result races online rank weekhud weekresult. SE_URL picks another server. A desktop browser, not an iPhone: sizes and insets only.
import { launch } from './browser.mjs';
const [out, size, lang, ...screens] = process.argv.slice(2), [W, H] = size.split('x').map(Number), url = process.env.SE_URL ?? 'http://localhost:5182/';
const inset = H > W ? [59, 0, 34, 0] : [0, 59, 21, 59]; // top right bottom left, iPhone 16 class with Dynamic Island
const b = await launch(), errors = [];
const c = await b.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 2, hasTouch: true, isMobile: true, locale: { en: 'en-US', it: 'it-IT', de: 'de-DE', fr: 'fr-FR', es: 'es-ES' }[lang] ?? 'tr-TR' });
// the same insets the ?insets= flag sets, also for builds without it
await c.addInitScript(i => { addEventListener('DOMContentLoaded', () => { const s = document.createElement('style'); s.textContent = `:root{--st:${i[0]}px!important;--sr:${i[1]}px!important;--sb:${i[2]}px!important;--sl:${i[3]}px!important}`; document.head.append(s); }); }, inset);
if (process.env.SET) await c.addInitScript(j => { const s = JSON.parse(localStorage.getItem('se.settings') ?? '{}'); localStorage.setItem('se.settings', JSON.stringify({ ...s, ...JSON.parse(j) })); }, process.env.SET); // e.g. SET='{"text":"large"}'
const p = await c.newPage(); p.on('pageerror', e => errors.push(e.message)); p.on('console', m => m.type() === 'error' && errors.push(m.text()));
const wait = (f, t = 300000) => p.waitForFunction(f, null, { timeout: t, polling: 200 });
const go = async q => { await p.goto(`${url}?auto&touch&scale=0.5&insets=${inset}&${q}`, { timeout: 300000 }); await wait('window.__frames>2'); await p.waitForTimeout(1500); };
const tap = async s => { await p.tap(s); await p.waitForTimeout(900); };
const shot = async name => { await p.evaluate(() => { window.__raf ??= window.requestAnimationFrame; window.requestAnimationFrame = () => 0; }); await p.waitForTimeout(300); await p.screenshot({ path: `${out}/${name}_${size}_${lang}.png`, timeout: 300000 }); await p.evaluate(() => { window.requestAnimationFrame = window.__raf; window.__raf.call(window, () => {}); }); console.log('shot', name, size, lang); };
const thaw = () => p.evaluate(() => { if (window.__raf) window.requestAnimationFrame = window.__raf; });
for (const s of screens) {
  if (s === 'menu') { await go('menu'); await shot('menu'); }
  else if (s === 'quick') { await go('menu'); await tap('#m-quick'); await shot('quick'); }
  else if (s === 'garage') { await go('menu'); await tap('#m-garage'); await shot('garage'); }
  else if (s === 'races') { await go('menu'); await tap('#m-races'); await shot('races'); }
  else if (s === 'store') { await go('menu&shop'); await tap('#g-shop'); await p.waitForTimeout(600); await shot('store'); }
  else if (s === 'online') { await go('menu&sample'); await p.evaluate(() => document.querySelector('#m-online').click()); await p.waitForTimeout(2500); await shot('online'); }
  else if (s === 'rank') { await go('menu&sample'); await p.evaluate(() => document.querySelector('#m-rank').click()); await p.waitForTimeout(2500); await shot('rank'); }
  else if (s === 'settings') { await go('menu'); await tap('#g-gear'); if (process.env.SCROLL) await p.evaluate(() => { const d = document.querySelector('#d-settings'); d.scrollTop = 1e4; document.querySelector('#set-scroll').scrollTop = 1e4; }); await shot('settings'); }
  else if (s === 'hud' || s === 'pause') {
    await go('event=c1e3&skip=22'); await wait('window.__race?.clock>23'); await p.waitForTimeout(400);
    if (s === 'pause') { await tap('#pause'); } await shot(s); await thaw();
  } else if (s === 'weekhud') { await go('event=weekly&skip=22'); await wait('window.__race?.clock>23'); await p.waitForTimeout(400); await shot('weekhud'); await thaw();
  } else if (s === 'weekresult') { await go('event=weekly&skip=999'); await wait(() => document.body.dataset.mode === 'done'); await p.waitForTimeout(2600); await shot('weekresult');
  } else if (s === 'result') { await go('event=c1e1&skip=999'); await wait(() => document.body.dataset.mode === 'done'); await p.waitForTimeout(2600); await shot('result'); }
}
for (const e of errors.slice(0, 4)) console.log('ERR', e.slice(0, 200));
await b.close(); process.exit(0);
