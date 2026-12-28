// QA helpers: preview server, one page, real taps. SE_GPU=0 for money and logic checks.
import { preview } from 'vite';
import { launch } from './browser.mjs';
export const start = async (args = []) => { const v = await preview({ ...(process.env.DIST ? { build: { outDir: process.env.DIST } } : {}), preview: { port: 0 }, logLevel: 'error' }), b = await launch(['--autoplay-policy=no-user-gesture-required', ...args]); return { v, b, url: `http://localhost:${v.httpServer.address().port}/` }; };
export const open = async (b, size = '852x393', opts = {}) => {
  const [width, height] = size.split('x').map(Number), c = await b.newContext({ viewport: { width, height }, hasTouch: true, isMobile: true, locale: 'tr-TR', ...opts }), p = await c.newPage(), errors = [];
  const note = m => { errors.push(m); console.log('PAGEERR', m.slice(0, 160).replace(/\n/g, ' ')); }; p.on('pageerror', e => note(e.stack ?? e.message)); p.on('console', m => m.type() === 'error' && note(m.text()));
  return { c, p, errors };
};
export const wait = (p, f, arg, timeout = 90000) => p.waitForFunction(f, arg, { timeout, polling: 100 });
export const go = async (p, url, q = '') => { await p.goto(url + (q ? '?' + q : '')); await wait(p, 'window.__frames>2'); await p.waitForTimeout(500); };
export const save = p => p.evaluate(() => JSON.parse(localStorage.getItem('se.save') ?? 'null'));
export const mode = p => p.evaluate(() => document.body.dataset.mode);
