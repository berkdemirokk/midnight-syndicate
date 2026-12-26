// QA: where leaked WebGL objects are made, and where the time of a slow race load goes. usage: node tools/qa_leakwhere.mjs <unminified-dist>
import { preview } from 'vite';
import { launch } from './browser.mjs';
import { open, wait } from './qa_lib.mjs';
const v = await preview({ preview: { port: 0 }, build: { outDir: process.argv[2] }, logLevel: 'error' }), b = await launch(), url = `http://localhost:${v.httpServer.address().port}/`;
const { c, p, errors } = await open(b, '852x393', { deviceScaleFactor: 3 });
await p.addInitScript(() => {
  const G = WebGL2RenderingContext.prototype, live = (window.__live = new Map()); window.__gen = 0; Error.stackTraceLimit = 30; const bt = G.bindTexture, ts = G.texStorage2D; let cur; G.bindTexture = function (t, o) { cur = live.get(o); return bt.call(this, t, o); }; G.texStorage2D = function (t, l, f, w, h) { if (cur) cur.size = w + 'x' + h + ' levels ' + l; return ts.call(this, t, l, f, w, h); };
  for (const k of ['Buffer', 'Texture', 'Framebuffer', 'VertexArray']) { const mk = G['create' + k], rm = G['delete' + k];
    G['create' + k] = function (...a) { const o = mk.apply(this, a); live.set(o, { k, gen: window.__gen, st: new Error().stack }); return o; };
    G['delete' + k] = function (o) { live.delete(o); return rm.call(this, o); }; }
});
await p.goto(url); await wait(p, 'window.__frames>2');
await p.evaluate(() => { const ids = [1, 2, 3, 4].flatMap(a => [1, 2, 3, 4, 5].map(e => `c${a}e${e}`)); localStorage.setItem('se.save', JSON.stringify({ v: 1, money: 0, car: 'kagero', cars: { kagero: { tune: {}, paint: '#8e0f1e' } }, stars: Object.fromEntries(ids.map(i => [i, 3])) })); localStorage.setItem('se.settings', '{"seen":true}'); });
await p.reload(); await wait(p, 'window.__frames>2'); await p.waitForTimeout(2000);
const race = async id => { await p.tap('#start'); await p.tap(`#r-chapters button:nth-child(${id[1]})`); await p.tap(`#r-list [data-id=${id}]`); await wait(p, () => document.body.dataset.mode === 'race' && window.__race.clock > -2); await p.waitForTimeout(1500); await p.tap('#pause'); await p.tap('#p-quit'); await wait(p, () => document.body.dataset.mode === 'garage'); await p.waitForTimeout(1500); };
const cdp = await c.newCDPSession(p); await cdp.send('Profiler.enable'); await cdp.send('Profiler.setSamplingInterval', { interval: 2000 });
await cdp.send('Profiler.start'); const t0 = Date.now(); await race('c1e2'); console.log('c1e2 round trip ms', Date.now() - t0); const { profile } = await cdp.send('Profiler.stop');
const self = new Map(), byId = new Map(profile.nodes.map(n => [n.id, n])); profile.samples.forEach((s, i) => self.set(s, (self.get(s) ?? 0) + (profile.timeDeltas[i] ?? 0)));
console.log('top self time:'); for (const [id, us] of [...self].sort((a, b) => b[1] - a[1]).slice(0, 10)) { const f = byId.get(id).callFrame; console.log(' ', (us / 1e6).toFixed(2), 's', f.functionName, f.url.split('/').pop() + ':' + (f.lineNumber + 1)); }
await race('c2e1'); await p.evaluate(() => window.__gen = 1); await race('c3e2'); await p.evaluate(() => window.__gen = 2); await race('c1e1'); await p.evaluate(() => window.__gen = 3); await race('c2e1');
// made during the middle two races and still alive after the last one
const out = await p.evaluate(() => { const m = new Map(); for (const x of window.__live.values()) { if ((x.gen !== 1 && x.gen !== 2) || x.k !== 'Texture') continue; const key = x.k + ' ' + x.size + ' | ' + x.st.split('\n').slice(2).filter(l => !/WebGL(RenderingContext|2RenderingContext)/.test(l)).map(l => l.trim().replace(/^at /, '').replace(/https?:\/\/[^/]+\/assets\//, '').replace(/index-[\w-]+\.js:/, '').replace(/:\d+\)$/, ')')).filter(l => !/^WebGL(Attributes|BindingStates|Geometries|Objects|Textures|State|Utils)|WebGLRenderer\.(renderObject|renderBufferDirect)|^(createBuffer|update|setup|bind|getBindingState|createBindingState|createVertexArrayObject|Object\.(update|setup))\b/.test(l)).slice(0, 7).join(' < '); m.set(key, (m.get(key) ?? 0) + 1); } return [...m].sort((a, b) => b[1] - a[1]).slice(0, 14); });
for (const [k, n] of out) console.log(n, k.slice(0, 520));
for (const e of errors.slice(0, 3)) console.log('ERR', e.slice(0, 300));
await b.close(); v.httpServer.close(); process.exit(0);
