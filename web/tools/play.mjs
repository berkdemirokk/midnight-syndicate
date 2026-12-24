// Drives the built page with the autopilot. Each argument is one shot: name:query:WxH, e.g. coast:auto&skip=12:960x540
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { preview } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
mkdirSync('shots', { recursive: true });
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), port = v.httpServer.address().port;
const b = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }); let bad = 0;
await Promise.all(process.argv.slice(2).map(async a => {
  const [name, query, size = '960x540'] = a.split(':'), [width, height] = size.split('x').map(Number), p = await b.newPage({ viewport: { width, height } }), seen = new Set();
  const say = m => { const k = m.slice(0, 60); if (!seen.has(k)) { seen.add(k); bad++; console.log(name, m.slice(0, 700)); } };
  p.on('pageerror', e => say('ERR ' + e.message)); p.on('console', m => ['error', 'warning'].includes(m.type()) && !/GPU stall|swiftshader|AudioContext|ERR_/i.test(m.text()) && say(m.text()));
  await p.goto(`http://localhost:${port}/?scale=1&${query}`); await p.waitForFunction('window.__frames>9', null, { timeout: 70000 }).catch(() => say('no frames'));
  console.log(name, JSON.stringify(await p.evaluate(() => ({ ...window.__race, ...window.__info })))); await p.screenshot({ path: `shots/${name}.png`, timeout: 60000 });
}));
await b.close(); process.exit(bad ? 1 : 0);
