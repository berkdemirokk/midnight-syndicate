// QA: what the player sees when the WebGL context is lost and when it comes back, forced by WEBGL_lose_context. CPU renderer only: SE_GPU=0 node tools/qa_context.mjs
import { start, open, wait, save, mode } from './qa_lib.mjs';
if (process.env.SE_GPU !== '0') throw new Error('run with SE_GPU=0');
const { v, b, url } = await start(), { p } = await open(b); p.setDefaultTimeout(200000);
const lose = () => p.evaluate(() => { window.__lose ??= document.querySelector('#view canvas').getContext('webgl2').getExtension('WEBGL_lose_context'); window.__lose.loseContext(); });
const shot = async n => { await p.waitForTimeout(3000); await p.screenshot({ path: `shots/qa_ctx_${n}.png` }); console.log(n, await mode(p), JSON.stringify(await p.evaluate(() => window.__race ?? null))); };
await p.goto(url + '?scale=0.5'); await wait(p, 'window.__frames>2'); await p.waitForTimeout(2000);
// The game answers a lost context by starting again from the save
const reborn = async n => { await p.waitForFunction(() => !window.__lose && window.__frames > 5 && document.body.dataset.mode === 'garage'); await shot(n); };
await lose(); await reborn('garage_back'); await p.tap('#start'); await p.tap('#r-list .ev'); await p.tap('#how-go'); await wait(p, 'window.__race?.clock>0'); await lose(); await reborn('race_back');
await b.close(); v.httpServer.close(); process.exit(0);
