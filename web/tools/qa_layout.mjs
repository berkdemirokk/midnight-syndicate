// QA: every screen at phone sizes with simulated notch insets: small, off screen, inside the inset or overlapping. usage: node tools/qa_layout.mjs [WxH ...]
import { start, open, wait } from './qa_lib.mjs';
const { v, b, url } = await start(), sizes = process.argv.slice(2).length ? process.argv.slice(2) : ['852x393'];
for (const size of sizes) {
  const [W, H] = size.split('x').map(Number), tall = H > W, inset = W >= 1200 ? [0, 0, 0, 0] : tall ? [59, 0, 34, 0] : [0, 59, 21, 59]; // top right bottom left (iPhone 16)
  const { c, p, errors } = await open(b, size, W >= 1200 ? { hasTouch: false, isMobile: false } : {});
  const css = `:root{--st:${inset[0]}px!important;--sr:${inset[1]}px!important;--sb:${inset[2]}px!important;--sl:${inset[3]}px!important}`;
  const shot = async (n) => { if (process.env.SHOTS) await p.screenshot({ path: `shots/qa_lay_${size}_${n}.png` }); };
  const look = async (name, root) => { await p.waitForTimeout(600); const out = await p.evaluate(([root, inset]) => {
      const vis = e => e.checkVisibility({ opacityProperty: true, visibilityProperty: true }), name = e => e.id || e.dataset.id || e.dataset.part || e.tagName.toLowerCase() + ':' + e.textContent.trim().slice(0, 14);
      const all = [...document.querySelectorAll(root)].filter(vis), out = [], box = [];
      for (const e of all) { let r = e.getBoundingClientRect(); if (e.matches('#calltitle,#callsub,#dname,#dscore,#dgain,#warn')) { const g = document.createRange(); g.selectNodeContents(e); r = g.getBoundingClientRect(); } if (!r.width) continue; const scroll = e.closest('#strip,#parts,#r-list,#set-scroll,dialog[id=d-settings] p'); if (scroll) continue; box.push([e, r]);
        if (e.matches('button,summary') && (r.width < 43.5 || r.height < 43.5)) out.push(`${name(e)} small ${Math.round(r.width)}x${Math.round(r.height)}`);
        if (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1) out.push(`${name(e)} OFF SCREEN ${[r.left, r.top, r.right, r.bottom].map(Math.round)}`);
        else if (r.left < inset[3] - 1 || r.top < inset[0] - 1 || r.right > innerWidth - inset[1] + 1 || r.bottom > innerHeight - inset[2] + 1) out.push(`${name(e)} in notch/home inset ${[r.left, r.top, r.right, r.bottom].map(Math.round)}`);
        if (e.scrollWidth > e.clientWidth + 2 && getComputedStyle(e).overflow !== 'auto' && !e.matches('canvas,div#fill,div#bar')) out.push(`${name(e)} text wider than box ${e.scrollWidth}>${e.clientWidth}`); }
      for (let i = 0; i < box.length; i++) for (let j = i + 1; j < box.length; j++) { const [a, r] = box[i], [b, s] = box[j]; if (a.contains(b) || b.contains(a)) continue; const w = Math.min(r.right, s.right) - Math.max(r.left, s.left), h = Math.min(r.bottom, s.bottom) - Math.max(r.top, s.top); if (w > 2 && h > 2) out.push(`OVERLAP ${name(a)} x ${name(b)} ${Math.round(w)}x${Math.round(h)}`); }
      return out; }, [root, inset]); console.log(size, name, out.length ? '\n   ' + out.join('\n   ') : 'clean'); await shot(name); };
  await p.goto(url + '?scale=' + (process.env.SHOTS ? 1 : 0.2)); await p.addStyleTag({ content: css }); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1500);
  const G = '#garage header>*, #g-wallet>*, #g-maker, #garage h1, #g-kind, #g-stats, #paints button, #g-note, #g-actions button, #g-bottom';
  await look('home', G); await p.tap(await p.isVisible('#m-races') ? '#m-races' : '#start'); await look('races', '#s-races header>*, #r-chapters button, #r-list, #r-power');
  const press = s => (W >= 1200 ? p.click(s) : p.tap(s));
  await press('#r-list .ev'); await look('how', '#l-how>*'); await wait(p, 'window.__race?.clock>1'); await p.addStyleTag({ content: css });
  const HUD = '#pos, #lap, #time, #lapinfo, #map, #gauge, #bar, #barname, #left, #right, #brake, #nitro, #pause, #mute, #warn, #call, #drift, #draft';
  // show every banner at once, with the longest Turkish words
  await p.evaluate(() => { const s = document.createElement('style'); s.textContent = '#call,#drift,#draft{opacity:1!important;animation:none!important}#warn{display:block!important;animation:none!important}#lapinfo{display:flex!important}'; document.head.append(s); document.querySelector('#call').classList.add('show'); document.querySelector('#warn').classList.add('show');
    document.querySelector('#calltitle').textContent = '2. sıraya düştün'; document.querySelector('#callsub').textContent = 'Karayel geçti'; document.querySelector('#dname').textContent = 'Drift bozuldu'; document.querySelector('#dscore').textContent = '12450'; document.querySelector('#dmult').textContent = '×4'; document.querySelector('#dgain').textContent = '+38% Nitro'; });
  await p.waitForTimeout(300);
  // banners are full-width strips: measure their text only
  await look('hud', '#pos, #lap, #time, #lapinfo p, #map, #gauge, #bar, #barname, #left, #right, #brake, #nitro, #pause, #mute, #warn, #calltitle, #callsub, #dname, #dscore, #dgain');
  await press('#pause'); await look('pause', '#d-pause>*'); await press('#p-quit'); await wait(p, () => document.body.dataset.mode === 'garage'); await p.addStyleTag({ content: css });
  if (await p.isVisible('#m-garage')) { await press('#m-garage'); await p.waitForTimeout(400); } // quitting lands on the home menu now; tuning lives in the garage
  await press('#g-tune'); await look('tune', G + ', #parts .card'); await press('#g-back');
  await press('#g-gear'); await look('settings', '#d-settings button, #d-settings summary'); await press('#set-reset'); await look('ask', '#d-ask button'); await press('#ask-no'); await press('#set-close').catch(() => {});
  await p.evaluate(() => { const s = JSON.parse(localStorage.getItem('se.save') ?? '{"v":1,"car":"funke","cars":{"funke":{}}}'); s.money = 500000; localStorage.setItem('se.save', JSON.stringify(s)); }); await p.reload(); await p.addStyleTag({ content: css }); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1500);
  if (await p.isVisible('#m-garage')) { await press('#m-garage'); await p.waitForTimeout(600); } await p.evaluate(() => document.querySelector('#strip [data-id=vantaro]')?.scrollIntoView({ inline: 'center', block: 'nearest' }));
  await press('#strip [data-id=vantaro]'); await p.waitForTimeout(1200); await look('for_sale', G); await press('#g-buy'); await press('#ask-yes'); await p.waitForTimeout(500); await look('unlock', '#unlock>*'); await press('#unlock');
  await p.goto(url + '?auto&menu&skip=600&scale=' + (process.env.SHOTS ? 1 : 0.2)); await p.addStyleTag({ content: css }); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1500);
  await press(await p.isVisible('#m-races') ? '#m-races' : '#start'); await press('#r-list .ev'); await wait(p, () => document.body.dataset.mode === 'done', null); await look('result', '#s-result>div>*, #f-actions button');
  for (const e of errors.slice(0, 2)) console.log('ERR', e.slice(0, 200));
  await c.close();
}
await b.close(); v.httpServer.close(); process.exit(0);
