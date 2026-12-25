// QA: with banner, drift score and wrong-way box on together, what is really visible and whether anything covers anything. usage: SE_GPU=0 node tools/qa_banner.mjs
import { start, open, wait } from './qa_lib.mjs';
const { v, b, url } = await start(), { p } = await open(b); p.setDefaultTimeout(150000);
await p.goto(url + '?auto&place=coast&time=sunset&scale=0.1'); await wait(p, 'window.__frames>3');
for (const warn of [false, true]) {
  console.log(warn ? 'with wrong way' : 'banner + drift', JSON.stringify(await p.evaluate(warn => { const q = s => document.querySelector(s);
    q('#call').className = 'show'; q('#calltitle').textContent = '2. sıraya düştün'; q('#callsub').textContent = 'Karayel geçti'; q('#drift').className = 'live'; q('#dname').textContent = 'Drift'; q('#dscore').textContent = '12450'; q('#warn').className = warn ? 'show' : '';
    const box = s => { const e = q(s), g = document.createRange(); g.selectNodeContents(e); const r = g.getBoundingClientRect(); return [Math.round(r.top), Math.round(r.bottom), e.checkVisibility({ visibilityProperty: true })]; };
    return { sub: box('#callsub'), dname: box('#dname'), dscore: box('#dscore'), warn: box('#warn') }; }, warn)));
}
await b.close(); v.httpServer.close(); process.exit(0);
