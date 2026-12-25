// The longest stall of the menu while the sound is being made after the first touch (desktop; a phone is slower). Run after vite build.
import { preview } from 'vite';
import { launch } from './browser.mjs';
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await launch();
const p = await (await b.newContext({ viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true })).newPage(); p.on('pageerror', e => console.log('ERR', e.message));
await p.addInitScript(() => { let last = performance.now(); window.__gap = 0; const c = new MessageChannel(); c.port1.onmessage = () => { const t = performance.now(); window.__gap = Math.max(window.__gap, t - last); last = t; c.port2.postMessage(0); }; c.port2.postMessage(0); window.addEventListener('touchstart', () => { window.__gap = 0; }, { capture: true, once: true }); });
await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=0.5`); await p.waitForFunction('window.__frames>1', null, { timeout: 40000 }); await p.waitForTimeout(5000);
await p.evaluate(() => { window.__gap = 0; }); await p.waitForTimeout(3000); const idle = await p.evaluate(() => window.__gap);
await p.touchscreen.tap(5, 195); await p.waitForTimeout(8000); const after = await p.evaluate(() => window.__gap);
console.log(`longest block, ms: menu idle ${idle.toFixed(0)}, after the first touch ${after.toFixed(0)}, workers ${p.workers().length}`);
await b.close(); await v.close();
