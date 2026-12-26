// QA: a finger sliding from left to right, starting on the icon and starting on the bare button. usage: SE_GPU=0 node tools/qa_slide.mjs
import { start, open, wait } from './qa_lib.mjs';
const { v, b, url } = await start(), { c, p } = await open(b); p.setDefaultTimeout(150000);
await p.goto(url + '?scale=0.1'); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1500);
await p.tap('#start'); await p.tap('#r-list .ev'); await p.tap('#how-go'); await wait(p, 'window.__race?.clock>0.5');
const cdp = await c.newCDPSession(p), touch = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
const L = await p.locator('#left').boundingBox(), R = await p.locator('#right').boundingBox();
const on = () => p.evaluate(() => ['left', 'right'].filter(k => document.getElementById(k).classList.contains('on')).join('+') || '-');
for (const [name, fx, fy] of [['on the icon', 0.5, 0.5], ['above the icon', 0.5, 0.15]]) {
  const a = { x: L.x + L.width * fx, y: L.y + L.height * fy, id: 1 }, z = { x: R.x + R.width * fx, y: R.y + R.height * fy, id: 1 };
  console.log(name, 'target', await p.evaluate(([x, y]) => { const e = document.elementFromPoint(x, y); return e.tagName + '#' + e.id; }, [a.x, a.y]));
  await touch('touchStart', [a]); for (let i = 1; i <= 8; i++) await touch('touchMove', [{ x: a.x + ((z.x - a.x) * i) / 8, y: a.y, id: 1 }]); await p.waitForTimeout(300); console.log('  slid to right:', await on()); await touch('touchEnd', []); await p.waitForTimeout(200); console.log('  lifted:', await on());
}
await b.close(); v.httpServer.close(); process.exit(0);
