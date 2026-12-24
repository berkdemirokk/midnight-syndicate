// Triangles and draw calls of a whole race frame (mirror and post passes included) at 8 points of the lap. Fails when a point is over budget.
// usage: npx vite build && node tools/budget.mjs [phone|desk]
import { createRequire } from 'node:module';
import { preview } from 'vite';
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright');
const tier = process.argv[2] ?? 'phone', max = { phone: [450e3, 250], desk: [900e3, 350] }[tier], points = [1, 6, 13, 19, 26, 33, 40, 46];
const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }); let bad = 0;
const one = async s => {
  const p = await b.newPage({ viewport: { width: 852, height: 393 } }); // iPhone 16 landscape shape; counts do not depend on resolution, so it is drawn small
  await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=0.12&tier=${tier}&auto&skip=${s}`); await p.waitForFunction('window.__frames>1 && window.__race', null, { timeout: 95000 });
  const i = await p.evaluate(() => ({ ...window.__info, ...window.__race })), over = i.tris > max[0] || i.calls > max[1]; if (over) bad++;
  console.log(`${String(s).padStart(3)} s  ${String(Math.round(i.tris / 1000)).padStart(4)}k triangles  ${String(i.calls).padStart(4)} draws  ${i.textures} textures  place ${i.pos}${over ? '  OVER' : ''}`); await p.close();
};
await Promise.all(points.map(one));
await b.close(); console.log(bad ? 'FAIL' : 'PASS', `${tier}: at most ${max[0] / 1000}k triangles, ${max[1]} draws`); process.exit(bad ? 1 : 0);
