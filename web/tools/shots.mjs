// Renders the lab page at the design-sheet cameras. usage: node tools/shots.mjs [--car=kagero] [--q=hero] [cam ...]
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { createServer } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const args = process.argv.slice(2), cams = args.filter(a => !a.startsWith('--')), extra = args.filter(a => a.startsWith('--')).map(a => a.slice(2)).join('&');
mkdirSync('shots', { recursive: true });
const v = await createServer({ server: { port: 0 }, logLevel: 'error' }); await v.listen();
const b = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
await Promise.all((cams.length ? cams : ['side', 'front', 'rear', 'fq', 'rq']).map(async cam => {
  const wide = cam === 'side', p = await b.newPage({ viewport: { width: wide ? 1500 : 1000, height: wide ? 520 : 640 } });
  p.on('pageerror', e => console.log(cam, 'ERR', e.message)); p.on('console', m => m.type() === 'error' && console.log(cam, m.text()));
  await p.goto(`http://localhost:${v.httpServer.address().port}/lab.html?cam=${cam}&${extra}`); await p.waitForFunction('window.__ready', null, { timeout: 60000 }).catch(e => console.log(cam, e.message));
  console.log(cam, JSON.stringify(await p.evaluate('window.__ready'))); await p.screenshot({ path: `shots/${cam}.png` });
}));
await b.close(); await v.close();
