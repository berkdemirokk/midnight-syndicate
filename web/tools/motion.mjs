// Several pictures of one fixed pavement view, to check what moves: name:query:WxH:framesBetween:count (use &stand=distance,offset,turn,pitch,height)
import { createRequire } from 'node:module';
import { preview } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
await Promise.all(process.argv.slice(2).map(async a => {
  const [name, query, size = '480x270', gap = '6', count = '4'] = a.split(':'), [width, height] = size.split('x').map(Number), p = await b.newPage({ viewport: { width, height } }); p.on('pageerror', e => console.log(name, e.message));
  await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=1&auto&${query}`); await p.waitForFunction('window.__frames>4', null, { timeout: 80000 }); await p.addStyleTag({ content: '.ui{display:none!important}' });
  for (let i = 0; i < Number(count); i++) { const n = await p.evaluate('window.__frames'); await p.screenshot({ path: `shots/${name}_${i}.png`, timeout: 60000 }); console.log(name, i, n); await p.waitForFunction(k => window.__frames >= k, n + Number(gap), { timeout: 60000 }); }
}));
await b.close(); process.exit(0);
