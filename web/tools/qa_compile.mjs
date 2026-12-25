// QA: which shader makes a race load slow. usage: npx vite build && node tools/qa_compile.mjs [event]
import { start, open, wait } from './qa_lib.mjs';
const id = process.argv[2] ?? 'c1e2', { v, b, url } = await start(), { p, errors } = await open(b, '852x393', { deviceScaleFactor: 3 });
await p.addInitScript(() => {
  const G = WebGL2RenderingContext.prototype, f = G.getProgramInfoLog; window.__slow = []; let lost = 0; addEventListener('webglcontextlost', () => window.__slow.push('CONTEXT LOST at ' + Math.round(performance.now())), true);
  G.getProgramInfoLog = function (pr) { const t = performance.now(), out = f.call(this, pr), ms = performance.now() - t; if (ms > 700) { const fs = this.getAttachedShaders(pr)?.map(s => this.getShaderSource(s)) ?? []; const src = fs[1] ?? ''; window.__slow.push(`${Math.round(ms)} ms, frag ${src.length} chars: ${(src.match(/uniform [^;]+;/g) ?? []).slice(-14).join(' ')} | link log: ${out.slice(0, 100)}`); } return out; };
});
await p.goto(url); await wait(p, 'window.__frames>2');
await p.evaluate(() => { const ids = [1, 2, 3, 4].flatMap(a => [1, 2, 3, 4, 5].map(e => `c${a}e${e}`)); localStorage.setItem('se.save', JSON.stringify({ v: 1, money: 0, car: 'funke', cars: { funke: { tune: {}, paint: '#8e0f1e' } }, stars: Object.fromEntries(ids.map(i => [i, 3])) })); localStorage.setItem('se.settings', '{"seen":true}'); });
await p.reload(); await wait(p, 'window.__frames>2'); await p.waitForTimeout(2000);
await p.tap('#start'); await p.tap(`#r-chapters button:nth-child(${id[1]})`); const t0 = Date.now(); await p.tap(`#r-list [data-id=${id}]`); await wait(p, () => document.body.dataset.mode === 'race'); await p.waitForTimeout(1000);
await p.waitForTimeout(3000); await p.screenshot({ path: `shots/qa_fresh_${id}.png` });
console.log(id, 'tap to race ms', Date.now() - t0 - 1000); for (const s of await p.evaluate('window.__slow')) console.log(' ', s.slice(0, 600)); for (const e of errors.slice(0, 3)) console.log('ERR', e.slice(0, 200));
await b.close(); v.httpServer.close(); process.exit(0);
