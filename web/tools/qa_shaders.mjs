// QA: does every shader compile for every road and hour a race can have? A shader that fails draws nothing, silently
// (snow once lost every sign and arcade that way). usage: node tools/qa_shaders.mjs <url> <place:time[:rain|snow]>...
// Each combination loads a small race, waits for a few frames and prints the compile errors, if any.
import { launch } from './browser.mjs';
const [url, ...combos] = process.argv.slice(2), b = await launch(); let bad = 0;
for (const k of combos) {
  const [place, time, wx = ''] = k.split(':'), c = await b.newContext({ viewport: { width: 320, height: 160 } }), p = await c.newPage(), errs = [];
  p.on('console', m => { const t = m.text(); if (m.type() === 'error' && /Shader Error|ERROR: \d/.test(t)) errs.push(t.split('\n').filter(l => /ERROR:|Material/.test(l)).join(' | ').slice(0, 400)); });
  p.on('pageerror', e => errs.push(e.message.slice(0, 200)));
  await c.addInitScript(() => localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true,"hints":false}'));
  try { await p.goto(`${url}?auto&scale=0.25&race&car=kagero&place=${place}&time=${time}${wx ? `&${wx}` : ''}`, { timeout: 600000 }); await p.waitForFunction('window.__frames>6', null, { timeout: 900000 }); await p.waitForTimeout(2500); }
  catch (e) { errs.push('LOAD ' + e.message.slice(0, 120)); }
  console.log(errs.length ? 'FAIL' : 'ok', k, errs.join(' || ')); if (errs.length) bad++;
  await c.close();
}
await b.close(); process.exit(bad ? 1 : 0);
