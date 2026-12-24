// Real-input check: tap Start in the garage, wait for GO, steer with a held touch button, confirm the car moves and turns.
import { createRequire } from 'node:module';
import { preview } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const [width, height] = (process.argv[2] ?? '667x375').split('x').map(Number); // smallest iPhone on iOS 16 by default
const c = await b.newContext({ viewport: { width, height }, hasTouch: true, isMobile: true }), p = await c.newPage(); let bad = 0;
p.on('pageerror', e => { bad++; console.log('ERR', e.message); }); p.on('requestfailed', q => console.log('failed', q.url())); p.on('response', r => { if (r.status() >= 400 && !r.url().includes('favicon')) { bad++; console.log(r.status(), r.url()); } });
await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=0.5`); await p.waitForFunction('window.__frames>1', null, { timeout: 40000 }); await p.tap('#start');
await p.waitForFunction('window.__race?.clock>1', null, { timeout: 60000 }); const a = await p.evaluate('window.__race');
await p.evaluate(() => document.querySelector('#left').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))); const x0 = a.d; await p.waitForFunction(t => window.__race.clock > t, a.clock + 0.8, { timeout: 30000 });
const z = await p.evaluate('window.__race'); console.log(JSON.stringify(a), JSON.stringify(z)); if (!(z.kmh > a.kmh && z.d < x0 - 0.1)) { bad++; console.log('steering or throttle did not respond'); }
await b.close(); console.log(bad ? 'FAIL' : 'PASS'); process.exit(bad ? 1 : 0);
