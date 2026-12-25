// App Store pictures from the built game: real frames driven by the autopilot, with a caption band above the HUD.
// At most 4 pictures a run, one GPU page at a time, JPEG (no alpha). Stops on a black frame.
// usage: npx vite build && node tools/store_shots.mjs <tr|en|tr,en> <scene...> [--medium]
// 6.9" iPhone (2868x1320 / 1320x2868) by default; --medium gives 6.3" (2622x1206 / 1206x2622), which Apple's page lists as required.
import { mkdirSync, writeFileSync } from 'node:fs';
import { preview } from 'vite';
import { launch } from './browser.mjs';

// until: evaluated in the page every frame; when true the race is frozen. tall: held upright.
const SCENES = {
  start: { n: 1, q: 'race&car=kagero&place=coast&time=night&skip=-2.4', until: 'window.__race.clock >= -1.6', tr: 'Işıklı köprünün altında start', en: 'Line up by the lit bridge' },
  rain: { n: 2, q: 'race&car=falke&place=beyoglu&time=night&rain&skip=9', until: 'window.__race.clock >= 10.5', tr: 'Beyoğlu\'nda yağmur yarışı', en: 'Race the rain in Beyoglu' },
  chase: { n: 3, q: 'event=c2e2&skip=14', until: 'window.__race.clock >= 16', tr: 'Polisten kaç', en: 'Shake the police' },
  nitro: { n: 4, q: 'race&car=vantaro&place=coast&time=night&boost&skip=4', until: 'window.__cam.boost && window.__race.clock >= 4.8', tr: 'Nitroyu bas', en: 'Hit the nitro' },
  drift: { n: 5, q: 'event=c1e4&skip=6', until: 'window.__race.clock >= 7 && window.__cam.drift > 0.5', tr: 'Yan yan dön, puan topla', en: 'Slide for points' },
  garage: { n: 6, q: 'menu', tall: true, tr: 'Aracını seç, modifiye et', en: 'Pick a car and tune it' },
  online: { n: 7, q: 'menu', tall: true, tr: 'Game Center ile online yarış', en: 'Race online with Game Center' },
  nisantasi: { n: 8, q: 'race&car=halcyon&place=nisantasi&time=night&skip=10', until: 'window.__race.clock >= 11.5', tr: 'Nişantaşı\'nda gece', en: 'Night in Nisantasi' },
};

const args = process.argv.slice(2), medium = args.includes('--medium'), [langs = '', ...names] = args.filter(a => a !== '--medium'), lang = langs.split(',');
if (!lang.every(l => l === 'tr' || l === 'en') || !names.length || !names.every(n => Object.hasOwn(SCENES, n)) || lang.length * names.length > 4) {
  console.log(`usage: node tools/store_shots.mjs <tr|en|tr,en> <scene...> [--medium]  (at most 4 pictures a run)\nscenes: ${Object.keys(SCENES).join(' ')}`); process.exit(2);
}
const LONG = medium ? 874 : 956, SHORT = medium ? 402 : 440, BAND = 48; // CSS points at 3x

const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await launch(), url = `http://localhost:${v.httpServer.address().port}/`;
let failed = false;
try {
  for (const l of lang) for (const name of names) {
    const s = SCENES[name], width = s.tall ? SHORT : LONG, height = s.tall ? LONG : SHORT, dir = `shots/store/${l}${medium ? '/63' : ''}`, file = `${dir}/${s.n}_${name}.jpg`;
    const c = await b.newContext({ viewport: { width, height }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: l === 'tr' ? 'tr-TR' : 'en-GB' }), p = await c.newPage(), errors = [];
    p.on('pageerror', e => errors.push(e.message));
    await c.addInitScript(({ online }) => {
      localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true,"hints":false}');
      // The waiting room as the app shows it before anyone has joined: the bridge is there, nobody is invented
      if (online) window.webkit = { messageHandlers: { gc: { postMessage: () => undefined } } };
    }, { online: name === 'online' });
    await p.goto(`${url}?auto&${s.q}`); await p.waitForFunction('window.__frames>9', null, { timeout: 90000 });
    await p.addStyleTag({ content: `:root{--st:${BAND}px}#d-pause{display:none!important}dialog.full{padding-top:calc(var(--st) + 10px)!important}` });
    if (s.until) await p.waitForFunction(`(${s.until}) ? (document.querySelector('#pause').click(), true) : false`, null, { timeout: 90000, polling: 'raf' });
    if (name === 'garage') await p.tap('#m-garage');
    if (name === 'online') { await p.tap('#m-online'); await p.evaluate(me => window.__gc({ type: 'me', me: 'm', name: me }), l === 'tr' ? 'Sen' : 'You'); }
    await p.waitForTimeout(2500); // entrances and portraits settle
    await p.evaluate(({ text, h }) => {
      const d = document.createElement('div'); d.popover = 'manual'; d.textContent = text;
      d.style.cssText = `position:fixed;inset:0 0 auto 0;width:100%;height:${h}px;margin:0;padding:0 12px;border:0;box-sizing:border-box;display:flex;align-items:center;justify-content:center;white-space:nowrap;background:#07080c;color:#f4f0e6;font:800 26px 'Saira Condensed',sans-serif;border-bottom:2px solid #c8780c`;
      document.body.append(d); d.showPopover(); // top layer, so it stays above an open dialog
    }, { text: s[l], h: BAND });
    const jpg = await p.screenshot({ type: 'jpeg', quality: 92, timeout: 90000 });
    // A black frame means the graphics driver is in trouble: stop at once
    const lum = await p.evaluate(async ({ data, band }) => {
      const img = new Image(); img.src = data; await img.decode();
      const k = document.createElement('canvas'); k.width = k.height = 64; const g = k.getContext('2d'), top = band * 3; g.drawImage(img, 0, top, img.width, img.height - top, 0, 0, 64, 64);
      const px = g.getImageData(0, 0, 64, 64).data; let sum = 0, lit = 0;
      for (let i = 0; i < px.length; i += 4) { const y = 0.21 * px[i] + 0.72 * px[i + 1] + 0.07 * px[i + 2]; sum += y; if (y > 60) lit++; }
      return { mean: sum / 4096, lit: lit / 4096 };
    }, { data: `data:image/jpeg;base64,${jpg.toString('base64')}`, band: BAND });
    await c.close();
    mkdirSync(dir, { recursive: true }); writeFileSync(file, jpg);
    console.log(file, `${width * 3}x${height * 3}`, `mean ${lum.mean.toFixed(1)} lit ${(lum.lit * 100).toFixed(1)}%`, errors.join(' | '));
    if (errors.length) failed = true;
    if (lum.mean < 5 || lum.lit < 0.005) throw new Error(`black frame: ${file}`);
  }
} catch (e) { console.log('STOP', e.message); failed = true; }
await b.close(); v.httpServer.close(); process.exit(failed ? 1 : 0);
