// QA: pause, app hidden, sound and music gains, multi-touch, finger sliding off, touch cancel, rotation, language. usage: node tools/qa_input.mjs
import { start, open, wait, mode } from './qa_lib.mjs';
const { v, b, url } = await start(), { c, p, errors } = await open(b);
await p.addInitScript(() => {
  const g = (window.__audio = {}), P = AudioNode.prototype, con = P.connect, src = AudioContext.prototype.createMediaElementSource;
  P.connect = function (to, ...r) { if (to instanceof AudioDestinationNode) g.out = this; if (this instanceof MediaElementAudioSourceNode) g.music = to; return con.call(this, to, ...r); };
  AudioContext.prototype.createMediaElementSource = function (m) { g.el = m; g.ctx = this; return src.call(this, m); };
});
const cdp = await c.newCDPSession(p), touches = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
const at = async (id, n = 0) => { const r = await p.locator(id).boundingBox(); return { x: r.x + r.width / 2, y: r.y + r.height / 2, id: n }; };
const on = () => p.evaluate(() => ['left', 'right', 'brake', 'nitro'].filter(k => document.getElementById(k).classList.contains('on')).join('+') || '-');
const R = () => p.evaluate(() => ({ ...window.__race }));
const audio = () => p.evaluate(() => { const a = window.__audio; return { out: a.out?.gain.value.toFixed(2), music: a.music?.gain.value.toFixed(2), paused: a.el?.paused, muted: a.el?.muted, ctx: a.ctx?.state }; });
const say = async (...x) => console.log(...x);
const hide = h => p.evaluate(h => { Object.defineProperty(document, 'hidden', { value: h, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); }, h);
await p.goto(url + '?scale=0.15'); await wait(p, 'window.__frames>2'); await p.waitForTimeout(1500);
await p.tap(await p.isVisible('#m-races') ? '#m-races' : '#start'); await p.tap('#r-list .ev'); await wait(p, 'window.__race?.clock>3', null); await p.waitForTimeout(500);
await say('audio in race', JSON.stringify(await audio()));
// three fingers: steer, nitro, brake
let L = await at('#left', 1), Rt = await at('#right', 1), N = await at('#nitro', 2), B = await at('#brake', 3);
await touches('touchStart', [L]); await touches('touchStart', [L, N]); await touches('touchStart', [L, N, B]); await p.waitForTimeout(300); await say('three fingers:', await on());
await touches('touchEnd', [L, B]); await p.waitForTimeout(100); await say('after nitro finger up:', await on());
await touches('touchEnd', []); await p.waitForTimeout(100); await say('all up:', await on());
// finger slides off left, onto right
await touches('touchStart', [L]); for (let i = 1; i <= 6; i++) await touches('touchMove', [{ x: L.x + ((Rt.x - L.x) * i) / 6, y: L.y, id: 1 }]); await p.waitForTimeout(200); await say('slid left->right:', await on());
for (let i = 1; i <= 6; i++) await touches('touchMove', [{ x: Rt.x + 40 * i, y: Rt.y - 30 * i, id: 1 }]); await p.waitForTimeout(200); await say('slid off into the picture:', await on()); await touches('touchEnd', []); await say('lifted:', await on());
await touches('touchStart', [L]); await touches('touchCancel', []); await p.waitForTimeout(100); await say('after touchcancel:', await on());
// pause with a finger held
await touches('touchStart', [N]); await p.evaluate(() => document.querySelector('#pause').click()); const t0 = (await R()).clock; await p.waitForTimeout(800); await say('paused: clock moved', ((await R()).clock - t0).toFixed(2), 'pads lit', await on(), 'audio', JSON.stringify(await audio()));
await touches('touchEnd', []); await p.tap('#p-go'); await p.waitForTimeout(500); await say('resumed: clock +', ((await R()).clock - t0).toFixed(2), 'pads lit', await on());
// app hidden and shown
await hide(true); await p.waitForTimeout(600); const t1 = (await R()).clock; await p.waitForTimeout(600); await say('hidden: pause open', await p.isVisible('#d-pause'), 'clock moved', ((await R()).clock - t1).toFixed(2), JSON.stringify(await audio()));
await hide(false); await p.waitForTimeout(600); await say('shown: pause open', await p.isVisible('#d-pause'), JSON.stringify(await audio())); await p.tap('#p-go'); await p.waitForTimeout(400); await say('resumed', JSON.stringify(await audio()));
// sound toggle
await p.tap('#mute'); await p.waitForTimeout(500); await say('muted', JSON.stringify(await audio())); await hide(true); await hide(false); await p.tap('#p-go'); await p.waitForTimeout(500); await say('muted after hide/show', JSON.stringify(await audio())); await p.tap('#mute'); await p.waitForTimeout(500); await say('unmuted', JSON.stringify(await audio()));
// rotation in the race
for (const [w, h] of [[393, 852], [852, 393]]) { await p.setViewportSize({ width: w, height: h }); await p.waitForTimeout(1500); await p.screenshot({ path: `shots/qa_rot_${w}x${h}.png` }); await say('rotated', w, h, JSON.stringify(await p.evaluate(() => { const c = document.querySelector('#view canvas'); return { cw: c.clientWidth, ch: c.clientHeight, mode: document.body.dataset.mode }; }))); }
// restart and quit
await p.tap('#pause'); await p.tap('#p-again'); await wait(p, () => document.body.dataset.mode === 'race' && window.__race.clock < 0); await say('restart ok, pos', (await R()).pos);
// wrong way: brake to a stop and drive off backwards is not possible, so turn round by steering
await wait(p, 'window.__race.clock>0.5'); await touches('touchStart', [B]); await p.waitForTimeout(6000); await say('brake held 6 s from start: kmh', (await R()).kmh.toFixed(0), 'd', (await R()).d.toFixed(1), 'warn', await p.isVisible('#warn')); await p.screenshot({ path: 'shots/qa_reverse.png' }); await touches('touchEnd', []);
await p.tap('#pause'); await p.tap('#p-quit'); await wait(p, () => document.body.dataset.mode === 'garage'); await p.waitForTimeout(800); await say('quit ok', await mode(p), JSON.stringify(await audio()));
// music off, then language
await p.tap('#g-gear'); await p.tap('#set-rows > div:nth-child(2) button:nth-child(2)'); await p.waitForTimeout(300); await p.tap('#set-close'); await p.tap(await p.isVisible('#m-races') ? '#m-races' : '#start'); await p.tap('#r-list .ev'); await wait(p, 'window.__race?.clock>1'); await say('music off in race', JSON.stringify(await audio())); await p.tap('#pause'); await p.tap('#p-quit'); await wait(p, () => document.body.dataset.mode === 'garage');
await p.tap('#g-gear'); await p.tap('#set-rows >> text=English'); await p.waitForTimeout(3000); await wait(p, 'window.__frames>2'); await say('english: start=', await p.textContent('#start'), 'pads aria', await p.evaluate(() => ['left', 'right', 'nitro', 'brake', 'mute', 'pause'].map(i => document.getElementById(i).ariaLabel).join(',')), 'html lang', await p.evaluate(() => document.documentElement.lang));
for (const e of errors) console.log('ERR', e.slice(0, 200));
await b.close(); v.httpServer.close(); process.exit(0);
