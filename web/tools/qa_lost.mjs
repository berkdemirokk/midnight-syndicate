// QA: context lost on the result, on the pause menu, while a race loads, twice in a row and while hidden. usage: SE_GPU=0 node tools/qa_lost.mjs
import { start, open, wait, save, mode } from './qa_lib.mjs';
if (process.env.SE_GPU !== '0') throw new Error('run with SE_GPU=0');
const { v, b, url } = await start(), { p, errors } = await open(b); p.setDefaultTimeout(200000);
const lose = () => p.evaluate(() => { window.__old = true; document.querySelector('#view canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext(); });
const reborn = () => p.waitForFunction(() => !window.__old && window.__frames > 5 && document.body.dataset.mode === 'garage');
const state = async n => { const s = await save(p); console.log(n.padEnd(26), await mode(p), 'money', s?.money, 'races', s?.races, 'stars', JSON.stringify(s?.stars), 'dialogs', await p.evaluate(() => document.querySelectorAll('dialog[open]').length)); };
const race = async () => { await p.tap('#start'); await p.tap('#r-list .ev'); if (await p.isVisible('#how-go')) await p.tap('#how-go'); };
await p.goto(url + '?auto&menu&skip=600&scale=0.1'); await wait(p, 'window.__frames>2'); await p.waitForTimeout(2000);
await race(); await wait(p, () => document.body.dataset.mode === 'done'); await state('result');
let t = Date.now(); await lose(); await reborn(); console.log('  back after ms', Date.now() - t); await state('lost on result');
await race(); await wait(p, () => document.body.dataset.mode === 'done'); await state('second result');
t = Date.now(); await lose(); await reborn(); console.log('  second loss, back after ms', Date.now() - t); await state('lost soon again');
// a second loss right after a reload: what the player can touch while the guard waits
t = Date.now(); await lose(); await p.waitForTimeout(1500); await p.screenshot({ path: 'shots/qa_lost_guard.png' }); await p.tap('#start'); await p.tap('#r-list .ev'); await p.waitForTimeout(1000); await state('guard: tapped a race'); await reborn(); console.log('  back after ms', Date.now() - t); await state('after guard');
// while loading
await p.goto(url + '?scale=0.1'); await wait(p, 'window.__frames>2'); await p.waitForTimeout(16000);
await p.tap('#start'); await p.tap('#r-list .ev'); await p.evaluate(() => { window.__old = true; const x = document.querySelector('#view canvas').getContext('webgl2').getExtension('WEBGL_lose_context'); document.querySelector('#how-go').click(); x.loseContext(); });
t = Date.now(); await reborn(); console.log('  back after ms', Date.now() - t); await state('lost while loading');
// while paused
await p.waitForTimeout(16000); await race(); await wait(p, 'window.__race?.clock>0.5'); await p.tap('#pause'); await state('paused'); t = Date.now(); await lose(); await reborn(); console.log('  back after ms', Date.now() - t); await state('lost while paused');
// while the app is hidden: the reload waits for it to be shown again
await p.waitForTimeout(16000); await p.evaluate(() => { Object.defineProperty(document, 'hidden', { value: true, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); });
await lose(); await p.waitForTimeout(3000); console.log('hidden: reloaded', await p.evaluate(() => !window.__old)); await p.evaluate(() => { Object.defineProperty(document, 'hidden', { value: false, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); }); await reborn(); await state('shown again');
for (const e of errors) console.log('ERR', e.slice(0, 200));
await b.close(); v.httpServer.close(); process.exit(0);
