// QA: many races in one page switching place and hour (real taps, no autopilot). Counts live WebGL objects, GPU bytes and JS heap after each
// return to the garage, and times tap-to-first-frame and the frame gaps after it. Desktop numbers. usage: node tools/qa_leak.mjs [races] [WxH]
import { start, open, wait } from './qa_lib.mjs';
const count = Number(process.argv[2] ?? 14), size = process.argv[3] ?? '852x393';
const { v, b, url } = await start(['--enable-precise-memory-info']);
const { c, p, errors } = await open(b, size, { deviceScaleFactor: 3 });
await p.addInitScript(() => {
  const G = WebGL2RenderingContext.prototype, live = {}, bytes = new Map(); let bufBytes = 0;
  for (const k of ['Buffer', 'Texture', 'Program', 'Framebuffer', 'Renderbuffer', 'VertexArray', 'Shader']) {
    const set = (live[k] = new Set()), mk = G['create' + k], rm = G['delete' + k];
    G['create' + k] = function (...a) { const o = mk.apply(this, a); set.add(o); return o; };
    G['delete' + k] = function (o) { if (set.delete(o) && k === 'Buffer') { bufBytes -= bytes.get(o) ?? 0; bytes.delete(o); } return rm.call(this, o); };
  }
  const bound = {}, bind = G.bindBuffer, data = G.bufferData;
  G.bindBuffer = function (t, o) { bound[t] = o; return bind.call(this, t, o); };
  G.bufferData = function (t, d, ...rest) { const o = bound[t], n = typeof d === 'number' ? d : d?.byteLength ?? 0; if (o) { bufBytes += n - (bytes.get(o) ?? 0); bytes.set(o, n); } return data.call(this, t, d, ...rest); };
  window.__gl = () => ({ ...Object.fromEntries(Object.entries(live).map(([k, s]) => [k, s.size])), bufMB: +(bufBytes / 1048576).toFixed(1) });
  let lost = 0; addEventListener('webglcontextlost', () => lost++, true); window.__lost = () => lost;
});
const cdp = await c.newCDPSession(p);
const mem = async () => { await cdp.send('HeapProfiler.collectGarbage'); await cdp.send('HeapProfiler.collectGarbage'); const u = await cdp.send('Runtime.getHeapUsage'); return { heapMB: +(u.usedSize / 1048576).toFixed(0), arrMB: +((u.backingStorageSize ?? 0) / 1048576).toFixed(0) }; };
await p.goto(url); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1000);
// a save with everything open
await p.evaluate(() => { const ids = ['c1e1','c1e2','c1e3','c1e4','c1e5','c2e1','c2e2','c2e3','c2e4','c2e5','c3e1','c3e2','c3e3','c3e4','c3e5','c4e1','c4e2','c4e3','c4e4','c4e5'], car = paint => ({ tune: { engine: 0, tyres: 0, brakes: 0, aero: 0 }, paint });
  localStorage.setItem('se.save', JSON.stringify({ v: 1, money: 0, car: 'kagero', cars: { funke: car('#8e0f1e'), kagero: car('#8e0f1e'), lumessa: car('#1f3560') }, stars: Object.fromEntries(ids.map(i => [i, 3])), best: {}, races: 20, wins: 20, place: {} }));
  localStorage.setItem('se.settings', JSON.stringify({ sound: true, music: true, seen: true })); });
await p.reload(); await wait(p, 'window.__frames>2'); await p.waitForTimeout(2500);
const log = async name => console.log(name.padEnd(28), JSON.stringify({ ...(await p.evaluate(() => window.__gl())), ...(await mem()), lost: await p.evaluate(() => window.__lost()) }));
await log('start garage');
// sunset, beyoglu night, nisantasi day, coast day, beyoglu sunset, nisantasi night, coast night, nisantasi sunset, beyoglu night; then the first ones again
const order = process.env.ORDER?.split(',') ?? ['c1e1', 'c2e1', 'c3e2', 'c1e2', 'c2e4', 'c3e4', 'c1e4', 'c4e3', 'c4e2', 'c1e1', 'c2e1', 'c3e2', 'c1e2', 'c2e4', 'c3e4', 'c1e4'];
for (let n = 0; n < Math.min(count, order.length); n++) {
  const id = order[n], chapter = Number(id[1]);
  await p.tap('#m-garage'); await p.tap('#start'); await p.tap('#r-season button:nth-child(1)'); await p.tap(`#r-chapters button:nth-child(${chapter})`);
  await p.evaluate(() => { window.__t = null; addEventListener('pointerdown', () => { const t0 = performance.now(), f0 = window.__frames, gaps = []; let last = 0, first = 0, hold = 0;
    const tick = () => { const now = performance.now(); if (!first && document.body.dataset.mode === 'race' && window.__frames > f0) { first = now - t0; last = now; } else if (first) { gaps.push(now - last); last = now; hold += gaps.at(-1); }
      if (!first || hold < 10000) requestAnimationFrame(tick); else { const s = [...gaps].sort((a, b) => a - b); window.__t = { firstMs: Math.round(first), maxGapMs: Math.round(s.at(-1)), p99: Math.round(s[Math.floor(s.length * 0.99)]), median: Math.round(s[s.length >> 1]), over50: s.filter(x => x > 50).length, frames: gaps.length, early: gaps.slice(0, 4).map(Math.round) }; } };
    requestAnimationFrame(tick); }, { once: true, capture: true }); });
  await p.tap(`#r-list [data-id=${id}]`);
  if (await p.isVisible('#how-go')) await p.tap('#how-go');
  await wait(p, 'window.__t'); const t = await p.evaluate('window.__t');
  if (n < 4) await p.screenshot({ path: `shots/qa_leak_${n}_${id}.png` });
  console.log('  ', id, JSON.stringify(t));
  await p.tap('#pause'); await p.tap('#p-quit'); await wait(p, () => document.body.dataset.mode === 'garage'); await p.waitForTimeout(1200);
  if (process.env.SWITCH && n % 3 === 2) { await p.tap('#m-garage'); await p.tap(`#strip [data-id=${['funke', 'lumessa', 'kagero'][(n / 3 | 0) % 3]}]`); await p.waitForTimeout(1500); await p.tap('#g-menu'); }
  await log(`after ${n + 1} ${id}`);
}
for (const e of errors.slice(0, 5)) console.log('ERR', e.slice(0, 300));
await b.close(); v.httpServer.close(); process.exit(0);
