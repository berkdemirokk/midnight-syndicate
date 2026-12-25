// QA: the lap times the HUD shows against the race clock at each line crossing. usage: npx vite build && node tools/qa_lap.mjs
import { start, open, wait } from './qa_lib.mjs';
const { v, b, url } = await start(), { p, errors } = await open(b); p.setDefaultTimeout(150000);
await p.addInitScript(() => { window.__laps = []; let lap = -1; const tick = () => { const r = window.__race; if (r && r.lap > lap) { lap = r.lap; const shown = document.querySelector('#last')?.textContent, best = document.querySelector('#best')?.textContent; window.__laps.push({ lap, clock: +r.clock.toFixed(2), shown, best, banner: document.querySelector('#calltitle')?.textContent }); } requestAnimationFrame(tick); }; requestAnimationFrame(tick); });
await p.goto(url + '?auto&place=coast&time=sunset&scale=0.4'); await wait(p, "window.__race?.phase==='finish'"); await p.waitForTimeout(300);
for (const l of await p.evaluate('window.__laps')) console.log(JSON.stringify(l));
for (const e of errors.slice(0, 3)) console.log('ERR', e.slice(0, 200));
await b.close(); v.httpServer.close(); process.exit(0);
