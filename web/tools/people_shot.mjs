// Pavement pictures of the crowd: like play.mjs, but waits for the bake to load and hides the HUD.
// usage: node tools/people_shot.mjs name:query:WxH[:count:framesBetween]
import { mkdirSync } from 'node:fs';
import { preview } from 'vite';
import { each, launch } from './browser.mjs';
mkdirSync('shots', { recursive: true });
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await launch();
await each(process.argv.slice(2), async a => {
  const [name, query, size = '960x540', count = '1', gap = '8'] = a.split(':'), [width, height] = size.split('x').map(Number), p = await b.newPage({ viewport: { width, height } });
  p.on('pageerror', e => console.log(name, 'ERR', e.message)); p.on('console', m => m.type() === 'error' && console.log(name, m.text().slice(0, 900), m.location().url));
  await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=1&${query}`); await p.waitForFunction('window.__people && window.__frames>12', null, { timeout: 80000 }).catch(() => console.log(name, 'no people'));
  if (query.includes('stand=')) await p.addStyleTag({ content: '.ui{display:none!important}' });
  for (let i = 0; i < Number(count); i++) { const n = await p.evaluate('window.__frames'); await p.screenshot({ path: `shots/${name}${count > 1 ? `_${i}` : ''}.png`, timeout: 60000 }); console.log(name, JSON.stringify(await p.evaluate(() => ({ people: window.__people, ...window.__info })))); if (i + 1 < Number(count)) await p.waitForFunction(k => window.__frames >= k, n + Number(gap), { timeout: 60000 }); }
});
await b.close(); process.exit(0);
