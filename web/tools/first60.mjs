// The first minute of a new player, screen by screen: launch, menu, controls card, loading, countdown, the first seconds on the road,
// the finish moment and the result. One fresh save per run. Pictures land in shots/first60/<tag>_<size>_<lang>_NN_name.png.
// usage: npx vite build [--outDir d] && [DIST=d] CHROME=/path node tools/first60.mjs <tag> [WxH ...] [--en] [--tr] [--part=open|road|end]
import { mkdirSync } from 'node:fs';
import { preview } from 'vite';
import { launch } from './browser.mjs';
const args = process.argv.slice(2), tag = args[0] ?? 'now', sizes = args.filter(a => /^\d+x\d+$/.test(a)), langs = args.filter(a => a === '--en' || a === '--tr').map(a => a.slice(2));
const scale = args.find(a => a.startsWith('--scale='))?.slice(8) ?? '1';
const part = args.find(a => a.startsWith('--part='))?.slice(7) ?? 'all';
mkdirSync('shots/first60', { recursive: true });
const v = await preview({ preview: { port: 0 }, build: { outDir: process.env.DIST ?? 'dist' }, logLevel: 'error' }), b = await launch(['--autoplay-policy=no-user-gesture-required']), url = `http://localhost:${v.httpServer.address().port}/`;
let bad = 0;
for (const size of sizes.length ? sizes : ['852x393']) for (const lang of langs.length ? langs : ['tr']) {
  const [width, height] = size.split('x').map(Number), name = `${tag}_${size}_${lang}`;
  const c = await b.newContext({ viewport: { width, height }, hasTouch: true, isMobile: true, locale: lang === 'tr' ? 'tr-TR' : 'en-GB' }), p = await c.newPage();
  const fail = m => { bad++; console.log(name, 'FAIL', m); };
  p.on('pageerror', e => fail('ERR ' + e.message)); p.on('console', m => { if (m.type() === 'error') fail('CONSOLE ' + m.text().slice(0, 200)); });
  const wait = (f, arg, timeout = 120000) => p.waitForFunction(f, arg, { timeout, polling: 50 });
  let n = 0; const t0 = Date.now();
  /** Picture, and every visible control that is too small or off screen. */
  const look = async (what, settle = 400) => {
    if (settle) await p.waitForTimeout(settle); const file = `shots/first60/${name}_${String(++n).padStart(2, '0')}_${what}.png`; await p.screenshot({ path: file, timeout: 180000 });
    const wrong = await p.evaluate(() => [...document.querySelectorAll('button,summary')].filter(e => e.checkVisibility({ opacityProperty: true, visibilityProperty: true })).flatMap(e => {
      if (document.querySelector('dialog[open]') && !e.closest('dialog')) return [];
      const r = e.getBoundingClientRect(), id = e.id || e.dataset.id || e.textContent.trim().slice(0, 20), out = [];
      if (r.width < 43.5 || r.height < 43.5) out.push(`${id} small ${Math.round(r.width)}x${Math.round(r.height)}`);
      if (!e.closest('#strip,#parts,#r-list,dialog') && (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1)) out.push(`${id} off screen`);
      return out; }));
    const state = await p.evaluate(() => ({ mode: document.body.dataset.mode, race: window.__race && { ...window.__race, d: undefined }, hint: document.querySelector('#hint.show')?.textContent }));
    console.log(`${((Date.now() - t0) / 1000).toFixed(1).padStart(6)}s ${file} ${JSON.stringify(state)}${wrong.length ? ' SMALL/OFF: ' + wrong.join(', ') : ''}`);
  };
  if (part === 'all' || part === 'open' || part === 'road') {
    await p.goto(`${url}?scale=${scale}`); await p.waitForTimeout(250); await look('boot', 0);
    await wait('window.__frames>2'); await look('menu', 1500);
    await p.tap('#m-career'); if (await p.isVisible('#d-how')) { await look('how', 1500); await p.tap('#how-go'); }
    await look('loading', 150);
    if (part !== 'open') {
      await wait('window.__race?.clock > -2.9'); await look('count3', 0);
      await wait('window.__race?.clock > -0.95'); await look('count1', 0);
      await wait('window.__race?.clock > 0.15'); await look('go', 0);
      await wait('window.__race?.clock > 2.5'); await look('road2', 0);
      await wait('window.__race?.clock > 6'); await look('road6', 0);
      if (part === 'road') { await p.tap('#right'); await wait('window.__race?.clock > 9'); await look('road9', 0); }
    }
  }
  if (part === 'all' || part === 'end') {
    // The end: the autopilot drives the same first race to just before the line, then the finish moment and the result
    await p.goto(url); await p.evaluate(() => localStorage.clear()); await p.goto(`${url}?scale=${scale}&auto&menu&skip=600`); await wait('window.__frames>2'); await p.waitForTimeout(800);
    await p.tap('#m-career'); if (await p.isVisible('#d-how')) await p.tap('#how-go'); await wait(() => document.body.dataset.mode === 'done'); const end = (await p.evaluate(() => JSON.parse(localStorage.getItem('se.save')).best.c1e1)) ?? 90;
    await p.evaluate(() => localStorage.clear()); await p.goto(`${url}?scale=${scale}&auto&menu&skip=${(end - 1.2).toFixed(2)}`); await wait('window.__frames>2'); await p.waitForTimeout(800);
    await p.tap('#m-career'); if (await p.isVisible('#d-how')) await p.tap('#how-go');
    await wait('window.__race?.phase === "finish"'); await look('line', 0); await p.waitForTimeout(500); await look('moment', 0);
    await wait(() => document.body.dataset.mode === 'done'); await look('result', 100); await look('result_settled', 1600);
    await p.tap('#f-back'); await wait(() => document.body.dataset.mode === 'garage'); await look('menu_after', 1200);
  }
  await c.close();
}
await b.close(); await v.close(); console.log(bad ? `FAIL ${bad}` : 'PASS'); process.exit(bad ? 1 : 0);
