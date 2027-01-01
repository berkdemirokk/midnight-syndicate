// Triangles and draw calls of a whole race frame (mirror and post passes included) at 8 points of the lap. Fails when a point is over budget.
// usage: npx vite build && node tools/budget.mjs [phone|desk] [place] [night|sunset|day]   (RAIN=1 measures it wet; SHOT=dir saves a picture of each point once the garage has faded, SCALE=1 draws it sharp; DIST=folder measures a build made with --outDir)
import { preview } from 'vite';
import { each, launch } from '/home/claude/se-main/web/tools/browser.mjs';
const tier = process.argv[2] ?? 'phone', place = process.argv[3] ?? 'coast', time = process.argv[4] ?? 'night', max = { phone: [450e3, 250], desk: [900e3, 350] }[tier], points = process.env.POINTS?.split(',').map(Number) ?? [1, 6, 13, 19, 26, 33, 40, 46]; // POINTS=26,46 measures only those seconds
const v = await preview({ preview: { port: 0 }, build: { outDir: process.env.DIST ?? 'dist' }, logLevel: 'error' }), b = await launch(); let bad = 0;
const one = async s => {
  const p = await b.newPage({ viewport: { width: 852, height: 393 } }); // iPhone 16 landscape shape; counts do not depend on resolution, so it is drawn small
  await p.goto(`http://localhost:${v.httpServer.address().port}/?scale=${process.env.SCALE ?? 0.12}&tier=${tier}&place=${place}&time=${time}${process.env.RAIN ? '&rain' : ''}${process.env.SNOW ? '&snow' : ''}${process.env.CAR ? '&car=' + process.env.CAR : ''}${process.env.EVENT ? '&event=' + process.env.EVENT : ''}&auto&skip=${s}`); await p.waitForFunction('window.__frames>1 && window.__race', null, { timeout: 900000 });
  const i = await p.evaluate(() => ({ ...window.__info, ...window.__race, lod: window.__lod })), over = i.tris > max[0] || i.calls > max[1]; if (over) bad++;
  if (process.env.SHOT) await p.waitForTimeout(5000), await p.screenshot({ path: `${process.env.SHOT}/${place}_${time}${process.env.RAIN ? '_rain' : ''}${process.env.SNOW ? '_snow' : ''}_${s}s.png` });
  console.log(`${String(s).padStart(3)} s  ${String(Math.round(i.tris / 1000)).padStart(4)}k triangles  ${String(i.calls).padStart(4)} draws  ${i.textures} textures  place ${i.pos}${i.lod ? `  rivals near ${i.lod.near}, race model ${i.lod.race}, rest ${Math.round(i.lod.rest / 1000)}k + ${Math.round(i.lod.spent / 1000)}k` : ''}${over ? '  OVER' : ''}`); await p.close();
};
await each(points, one);
await b.close(); console.log(bad ? 'FAIL' : 'PASS', `${place} ${tier} ${time}${process.env.RAIN ? ' rain' : ''}${process.env.SNOW ? ' snow' : ''}: at most ${max[0] / 1000}k triangles, ${max[1]} draws`); process.exit(bad ? 1 : 0);
