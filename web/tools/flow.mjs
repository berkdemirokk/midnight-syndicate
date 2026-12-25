// Real-input check of the whole loop, one fresh save per size: first race (finished by the autopilot hook), prize, a part, reload,
// buying a car, settings, and a hand-steered race. Pictures of every screen land in shots/flow_<size>_*.png.
// usage: npx vite build && node tools/flow.mjs [WxH ...]
import { mkdirSync } from 'node:fs';
import { preview } from 'vite';
import { launch } from './browser.mjs';
mkdirSync('shots', { recursive: true });
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await launch(['--autoplay-policy=no-user-gesture-required']), url = `http://localhost:${v.httpServer.address().port}/`;
const sizes = process.argv.slice(2).length ? process.argv.slice(2) : ['852x393', '667x375']; let bad = 0;
for (const size of sizes) {
  const [width, height] = size.split('x').map(Number), phone = width < 1200;
  const c = await b.newContext({ viewport: { width, height }, hasTouch: phone, isMobile: phone, locale: 'tr-TR' }), p = await c.newPage();
  const fail = m => { bad++; console.log(size, 'FAIL', m); }, ok = (x, m) => x || fail(m);
  p.on('pageerror', e => fail('ERR ' + e.message)); p.on('response', r => { if (r.status() >= 400 && !r.url().includes('favicon')) fail(`${r.status()} ${r.url()}`); });
  const tap = s => (phone ? p.tap(s) : p.click(s)), wait = (f, arg) => p.waitForFunction(f, arg, { timeout: 90000 }), save = () => p.evaluate(() => JSON.parse(localStorage.getItem('se.save') ?? 'null'));
  const open = async query => { await p.goto(`${url}?scale=1&${query}`); await wait('window.__frames>2'); await p.waitForTimeout(1500); };
  /** Picture, then: every control on show is big enough to touch and none sits outside the screen (rows and strips may scroll). */
  const look = async name => {
    await p.waitForTimeout(700); await p.screenshot({ path: `shots/flow_${size}_${name}.png` });
    const wrong = await p.evaluate(() => [...document.querySelectorAll('button,summary')].filter(e => e.checkVisibility({ opacityProperty: true, visibilityProperty: true })).flatMap(e => {
      if (document.querySelector('dialog[open]') && !e.closest('dialog')) return [];
      const r = e.getBoundingClientRect(), id = e.id || e.dataset.id || e.dataset.part || e.textContent.trim().slice(0, 20), scrolls = e.closest('#strip,#parts,#r-list,dialog'), out = [];
      if (r.width < 43.5 || r.height < 43.5) out.push(`${id} small ${Math.round(r.width)}x${Math.round(r.height)}`);
      if (!scrolls && (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1)) out.push(`${id} off screen`);
      return out; }));
    for (const w of wrong) fail(`${name}: ${w}`);
  };
  // First launch: from the main menu into the first race in two taps
  await open(''); await look('00_menu'); await tap('#m-career'); await tap('#how-go'); await wait(() => window.__race?.clock > 0); await tap('#pause'); await tap('#p-quit'); await wait(() => document.body.dataset.mode === 'garage');
  await p.evaluate(() => localStorage.clear()); await open('auto&menu&skip=600'); await look('00_menu2'); await tap('#m-garage'); await look('01_home');
  ok((await p.textContent('#w-money')) === '₺6.000', 'new save shows its money');
  await tap('#start'); await look('02_races'); await tap('#r-list [data-id=c1e1]'); await look('03_controls'); await tap('#how-go');
  await wait(() => document.body.dataset.mode === 'done'); await look('04_result');
  let s = await save(); ok(s.money > 6000 && s.races === 1 && s.stars.c1e1 >= 1, `prize and stars after the first race: ${JSON.stringify(s)}`); const car = s.car, won = s.money;
  await tap('#f-back'); await wait(() => document.body.dataset.mode === 'garage'); await tap('#m-garage'); await tap('#g-tune'); await tap('#parts [data-part=engine]'); await look('05_tune');
  await tap('#g-buy'); s = await save(); ok(s.cars[car].tune.engine === 1 && s.money < won, 'engine bought'); const left = s.money;
  await open('menu'); await tap('#m-garage'); s = await save(); ok(s.money === left && s.cars[car].tune.engine === 1 && s.stars.c1e1, 'state is there after a reload');
  await p.evaluate(() => { const s = JSON.parse(localStorage.getItem('se.save')); s.money = 300000; localStorage.setItem('se.save', JSON.stringify(s)); }); await open('menu'); await tap('#m-garage');
  await tap('#strip [data-id=lumessa]'); await look('06_for_sale'); await tap('#g-buy'); await look('07_confirm'); await tap('#ask-no'); ok(!(await save()).cars.lumessa, 'cancel buys nothing');
  await tap('#g-buy'); await tap('#ask-yes'); await look('08_unlock'); await tap('#unlock'); s = await save(); ok(s.cars.lumessa && s.car === 'lumessa' && s.money === 205000, 'car bought');
  // The strip is wider than the screen on phones: the chosen card must be brought into view
  await tap('#strip [data-id=vantaro]'); await p.waitForTimeout(900);
  ok(await p.evaluate(() => { const a = document.querySelector('#strip [data-id=vantaro]').getBoundingClientRect(), s = document.querySelector('#strip').getBoundingClientRect(), m = (a.left + a.right) / 2; return m > s.left && m < s.right; }), 'chosen card in view');
  await tap('#strip [data-id=lumessa]'); await tap('#paints button:nth-child(2)'); ok((await save()).cars.lumessa.paint === '#1f3560' && (await save()).cars[car].paint !== '#1f3560', 'paint is saved per car');
  await tap('#g-gear'); await look('09_settings'); await tap('#set-reset'); await look('10_reset'); await tap('#ask-no'); ok((await save()).cars.lumessa, 'reset needs a yes');
  await tap('#set-rows >> text=English'); await wait('window.__frames>2'); await p.waitForTimeout(1500); await tap('#m-garage'); ok((await p.textContent('#start')) === 'Race', 'language switches'); await look('11_english');
  await tap('#g-gear'); await tap('#set-rows >> text=Türkçe'); await wait('window.__frames>2'); await p.waitForTimeout(1000); await tap('#m-garage');
  // A race driven by hand: the car must move and turn
  await tap('#start'); await look('12_races_after'); await tap('#r-list [data-id=c1e1]'); await wait('window.__race?.clock>1'); const a = await p.evaluate('window.__race');
  await p.evaluate(() => document.querySelector('#left').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))); if (!phone) await p.keyboard.down('ArrowUp'), await p.keyboard.down('ArrowLeft');
  await wait(t => window.__race.clock > t, a.clock + 0.8); const z = await p.evaluate('window.__race'); ok(z.kmh > a.kmh && z.d < a.d - 0.1, `steering and throttle: ${a.kmh}/${a.d} -> ${z.kmh}/${z.d}`);
  // Pause freezes the clock; going on, starting over and leaving all work
  await p.evaluate(() => document.querySelector('#left').dispatchEvent(new PointerEvent('pointerup', { bubbles: true }))); await tap('#pause'); const t0 = await p.evaluate('window.__race.clock'); await look('13_pause'); ok((await p.evaluate('window.__race.clock')) === t0, 'pause stops the race');
  await tap('#p-go'); await wait(t => window.__race.clock > t + 0.3, t0); await tap('#pause'); await tap('#p-again'); await wait('document.body.dataset.mode === "race" && window.__race.clock < 0'); await wait('window.__race.clock > 0.5');
  await look('14_race'); await tap('#mute'); ok(await p.evaluate(() => document.querySelector('#mute').classList.contains('off')), 'mute'); await tap('#mute'); await tap('#pause'); await tap('#p-quit'); await wait(() => document.body.dataset.mode === 'garage');
  // Online without Game Center says so and offers a quick race
  await tap('#m-online'); await look('15_offline'); await tap('#o-go'); await look('16_quick'); await tap('#q-go'); await wait('window.__race?.clock>0.5'); await look('17_quick_race'); await tap('#pause'); await tap('#p-quit'); await wait(() => document.body.dataset.mode === 'garage');
  await tap('#m-rank'); await look('18_rank'); await tap('#k-close');
  // Damaged and newer saves start cleanly and are kept aside
  await p.evaluate(() => localStorage.setItem('se.save', '{"v":2,"money":7}')); await open('menu'); ok((await p.textContent('#w-money')) === '₺6.000' && (await p.evaluate(() => localStorage.getItem('se.save.bad'))) === '{"v":2,"money":7}', 'unreadable save is kept aside');
  await c.close(); console.log(size, 'done');
}
await b.close(); console.log(bad ? 'FAIL' : 'PASS'); process.exit(bad ? 1 : 0);
