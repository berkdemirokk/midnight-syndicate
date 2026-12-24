// The real app with a live AudioContext: tap Start, mute, hide the tab, come back, return to the garage. Run after vite build.
import { createRequire } from 'node:module';
import { preview } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await (await b.newContext({ viewport: { width: 420, height: 200 }, hasTouch: true, isMobile: true })).newPage(); let bad = 0;
p.on('pageerror', e => { bad++; console.log('ERR', e.message); }); p.on('console', m => { if (/audio/i.test(m.text())) { bad++; console.log(m.text()); } });
// Watch the context and the sources the game makes.
await p.addInitScript(() => { const A = window.AudioContext; window.__a = { made: 0, live: 0, most: 0 }; window.AudioContext = class extends A { constructor() { super(); window.__ctx = this; window.__a.made++; } createBufferSource() { const s = super.createBufferSource(), a = window.__a, go = s.start.bind(s); s.start = (...x) => { a.most = Math.max(a.most, ++a.live); s.addEventListener('ended', () => a.live--); go(...x); }; return s; } createMediaElementSource(el) { window.__music = el; return super.createMediaElementSource(el); } }; });
await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=0.5`); await p.waitForFunction('window.__frames>1', null, { timeout: 40000 });
const look = async when => { const s = await p.evaluate(() => ({ state: window.__ctx?.state ?? 'none', ...window.__a, music: window.__music ? !window.__music.paused : null })); console.log(when.padEnd(14), JSON.stringify(s)); return s; };
let s = await look('before tap'); if (s.made) bad++;
await p.tap('#start'); await p.waitForFunction('window.__race?.clock>1.5', null, { timeout: 60000 }); s = await look('racing'); if (s.state !== 'running' || !s.live || !s.music) bad++;
await p.tap('#mute'); await p.waitForTimeout(500); await look('muted'); await p.tap('#mute');
const hide = h => p.evaluate(x => { Object.defineProperty(document, 'hidden', { configurable: true, get: () => x }); document.dispatchEvent(new Event('visibilitychange')); }, h);
await hide(true); await p.waitForTimeout(600); s = await look('tab hidden'); if (s.state !== 'suspended' || s.music) bad++;
await hide(false); await p.waitForTimeout(1500); s = await look('tab back'); if (s.state !== 'running' || !s.music) bad++;
if (s.most > 23) bad++;
await b.close(); await v.close(); console.log(bad ? 'FAIL' : 'PASS'); process.exit(bad ? 1 : 0);
