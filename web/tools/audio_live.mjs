// The real app with a live AudioContext: tap Career, mute, hide the tab, come back, return to the garage. Run after vite build.
import { preview } from 'vite';
import { launch } from './browser.mjs';
const v = await preview({ preview: { port: 0 }, build: { outDir: process.env.DIST ?? 'dist' }, logLevel: 'error' }), b = await launch();
const p = await (await b.newContext({ viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true })).newPage(); let bad = 0;
p.on('pageerror', e => { bad++; console.log('ERR', e.message); }); p.on('console', m => { if (/audio/i.test(m.text())) { bad++; console.log(m.text()); } });
// Watch the context and the sources the game makes.
await p.addInitScript(() => { const A = window.AudioContext; window.__a = { made: 0, live: 0, most: 0 }; window.AudioContext = class extends A { constructor() { super(); window.__ctx = this; window.__a.made++; } createBufferSource() { const s = super.createBufferSource(), a = window.__a, go = s.start.bind(s); s.start = (...x) => { a.most = Math.max(a.most, ++a.live); s.addEventListener('ended', () => a.live--); go(...x); }; return s; } createMediaElementSource(el) { window.__music = el; return super.createMediaElementSource(el); } }; });
await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=0.5`); await p.waitForFunction('window.__frames>1', null, { timeout: 40000 });
const look = async when => { const s = await p.evaluate(() => ({ state: window.__ctx?.state ?? 'none', ...window.__a, music: window.__music ? !window.__music.paused : null })); console.log(when.padEnd(14), JSON.stringify(s)); return s; };
let s = await look('before tap'); if (s.made) bad++;
await p.tap('#m-career'); await p.waitForFunction('window.__race?.clock>1.5 && window.__a.live>3 && window.__music && !window.__music.paused', null, { timeout: 60000 }); s = await look('racing'); if (s.state !== 'running' || !s.live || !s.music) bad++;
// Sound off must also stop the work: context suspended, music file paused, nothing left playing.
await p.tap('#mute'); await p.waitForTimeout(1500); s = await look('muted'); if (s.state !== 'suspended' || s.music) bad++;
await p.tap('#mute'); await p.waitForTimeout(1500); s = await look('unmuted'); if (s.state !== 'running' || !s.live || !s.music) bad++;
const hide = h => p.evaluate(x => { Object.defineProperty(document, 'hidden', { configurable: true, get: () => x }); document.dispatchEvent(new Event('visibilitychange')); }, h);
await hide(true); await p.waitForTimeout(600); s = await look('tab hidden'); if (s.state !== 'suspended' || s.music) bad++;
// A hidden race comes back paused.
await hide(false); await p.tap('#p-go'); await p.waitForTimeout(1500);
s = await look('tab back'); if (s.state !== 'running' || !s.music) bad++;
if (s.most > 23) bad++;
await b.close(); await v.close(); console.log(bad ? 'FAIL' : 'PASS'); process.exit(bad ? 1 : 0);
