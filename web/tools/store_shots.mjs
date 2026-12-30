// App Store pictures from the built game: real frames driven by the autopilot, full bleed with a headline over a dark fade.
// At most 4 pictures a run, one GPU page at a time, JPEG (no alpha). Stops on a black frame.
// WAIT=ms lengthens every wait (a CPU renderer in the cloud draws a 3x frame in seconds).
// css: a scene's own rule, for what would sit under the headline.
// usage: npx vite build && node tools/store_shots.mjs <tr|en|tr,en> <scene...> [--medium]
// 6.9" iPhone (2868x1320 / 1320x2868) by default; --medium gives 6.3" (2622x1206 / 1206x2622), which Apple's page lists as required.
import { mkdirSync, writeFileSync } from 'node:fs';
import { preview } from 'vite';
import { launch } from './browser.mjs';

// until: evaluated in the page every frame; when true the race is frozen.
const SCENES = {
  start: { n: 1, q: 'race&car=kagero&place=coast&time=night&skip=-2.4', until: 'window.__race.clock >= -1.6', tr: 'Köprünün altında start', en: 'Start by the bridge' },
  rain: { n: 2, q: 'race&car=falke&place=beyoglu&time=night&rain&skip=9', until: 'window.__race.clock >= 10.5', tr: 'Yağmurda Beyoğlu', en: 'Beyoglu in the rain' },
  chase: { n: 3, q: 'event=c2e2&skip=14', until: 'window.__race.clock >= 16', tr: 'Polisten kaç', en: 'Shake the police' },
  nitro: { n: 4, q: 'race&car=vantaro&place=coast&time=night&boost&skip=4', until: 'window.__cam.boost && window.__race.clock >= 4.8', tr: 'Nitroyu ateşle', en: 'Hit the nitro' },
  drift: { n: 5, q: 'event=c1e4&skip=6', until: 'window.__race.clock >= 7 && window.__cam.drift > 0.5', tr: 'Drift yap, puan topla', en: 'Drift for points' },
  garage: { n: 6, q: 'menu', tr: 'Aracını modifiye et', en: 'Tune your ride' },
  online: { n: 7, q: 'menu', tr: 'Game Center\'da yarış', en: 'Race on Game Center' },
  nisantasi: { n: 8, q: 'race&car=halcyon&place=nisantasi&time=night&skip=10', until: 'window.__race.clock >= 11.5', tr: 'Nişantaşı\'nda gece', en: 'Nisantasi after dark' },
  // 1.4.0 set, in the order the plan puts them: rain, chase, the garage with neon, then Tokyo, snow, daylight and the weekly trial
  streets: { n: 11, q: 'race&car=funke&place=beyoglu&time=night&rain&skip=9', until: 'window.__race.clock >= 10.5', tr: 'İstanbul sokaklarında yarış', en: 'Race the streets of Istanbul' },
  police: { n: 12, q: 'event=c6e1&skip=29', until: 'window.__race.block > 12 && window.__race.block < 26' /* the roadblock across the street ahead */, css: '#chase{visibility:hidden}' /* the chase clock and meter sat under the headline */, tr: 'Polisten kaç', en: 'Outrun the police' },
  neon: { n: 13, q: 'menu', save: { car: 'funke', look: { neon: 2, stripe: 5, finish: 3 }, paint: '#1f4fd8' }, css: '#garage header{visibility:hidden}', tr: 'Arabana sen karar ver', en: 'Make the car yours' },
  tokyo: { n: 14, q: 'race&car=lumessa&place=tokyo&time=night&skip=12', until: 'window.__race.clock >= 13.5', tr: 'Tokyo neonları', en: 'Tokyo neon nights' },
  snow: { n: 15, q: 'race&car=kagero&place=beyoglu&time=night&snow&skip=22', until: 'window.__race.clock >= 22 && window.__race.gap > 6' /* no car cut off at the edge of the picture */, tr: 'Karda yarış', en: 'Race in the snow' },
  day: { n: 16, q: 'race&car=vantaro&place=como&time=day&skip=10', until: 'window.__race.clock >= 11.5', tr: 'Güneşte Como Gölü', en: 'Lake Como in the sun' },
  weekly: { n: 17, q: 'event=weekly&skip=12', until: 'window.__race.clock >= 13.5', tr: 'Her hafta yeni yarış', en: 'A new race every week' },
};

const args = process.argv.slice(2), medium = args.includes('--medium'), [langs = '', ...names] = args.filter(a => a !== '--medium'), lang = langs.split(',');
if (!lang.every(l => l === 'tr' || l === 'en') || !names.length || !names.every(n => Object.hasOwn(SCENES, n)) || lang.length * names.length > 4) {
  console.log(`usage: node tools/store_shots.mjs <tr|en|tr,en> <scene...> [--medium]  (at most 4 pictures a run)\nscenes: ${Object.keys(SCENES).join(' ')}`); process.exit(2);
}
const LONG = medium ? 874 : 956, SHORT = medium ? 402 : 440, FADE = 120; // CSS points at 3x

const v = await preview({ preview: { port: 0 }, logLevel: 'error' }), b = await launch(), url = `http://localhost:${v.httpServer.address().port}/`;
let failed = false;
try {
  for (const l of lang) for (const name of names) {
    const s = SCENES[name], width = LONG, height = SHORT, dir = `shots/store/${l}${medium ? '/63' : ''}`, file = `${dir}/${s.n}_${name}.jpg`;
    const c = await b.newContext({ viewport: { width, height }, deviceScaleFactor: 3, isMobile: true, hasTouch: true, locale: l === 'tr' ? 'tr-TR' : 'en-GB' }), p = await c.newPage(), errors = [];
    p.on('pageerror', e => errors.push(e.message));
    await c.addInitScript(({ online, save }) => {
      localStorage.setItem('se.settings', '{"sound":false,"music":false,"seen":true,"hints":false}');
      // a garage scene can start from a car that already wears its looks, as a player's would after a few races
      if (save) localStorage.setItem('se.save', JSON.stringify({ v: 1, money: 18000, car: save.car, cars: { [save.car]: { tune: { engine: 0, tyres: 0, brakes: 0, aero: 0 }, paint: save.paint, look: save.look } }, stars: {}, best: {}, races: 6, wins: 3, place: {}, score: {}, miss: {}, ach: [] }));
      // The waiting room as the app shows it before anyone has joined: the bridge is there, nobody is invented
      if (online) window.webkit = { messageHandlers: { gc: { postMessage: () => undefined } } };
    }, { online: name === 'online', save: s.save });
    await p.goto(`${url}?auto&${s.q}`); await p.waitForFunction('window.__frames>9', null, { timeout: Number(process.env.WAIT ?? 90000) });
    await p.addStyleTag({ content: `#d-pause,.pad,#pause,#mute,#map,#top,#lapinfo{display:none!important}
      dialog.full{padding-top:66px!important}#d-online h2,#o-close,#o-rank{visibility:hidden}${s.css ?? ''}` }); // touch buttons and corner clutter off, speed and nitro stay
    if (s.until) await p.waitForFunction(`(${s.until}) ? (document.querySelector('#pause').click(), true) : false`, null, { timeout: Number(process.env.WAIT ?? 90000), polling: 'raf' });
    if (name === 'garage' || name === 'neon') await p.tap('#m-garage');
    if (name === 'online') { await p.tap('#m-online'); await p.evaluate(me => window.__gc({ type: 'me', me: 'm', name: me }), l === 'tr' ? 'Sen' : 'You'); }
    await p.waitForTimeout(2500); // entrances and portraits settle
    await p.evaluate(({ text, h, size }) => {
      const d = document.createElement('div'); d.popover = 'manual'; d.textContent = text;
      d.style.cssText = `position:fixed;inset:0 0 auto 0;width:100%;height:${h}px;margin:0;padding:18px 16px 0;border:0;overflow:hidden;box-sizing:border-box;text-align:center;white-space:nowrap;pointer-events:none;background:linear-gradient(#05060af2,#05060ac0 45%,#05060a00);color:#fff;font:800 ${size}px/1.15 'Saira Condensed',sans-serif;text-shadow:0 2px 14px #000c`;
      document.body.append(d); d.showPopover(); // top layer, so it stays above an open dialog
    }, { text: s[l], h: FADE, size: name === 'online' ? 52 : 62 });
    const jpg = await p.screenshot({ type: 'jpeg', quality: 92, timeout: Number(process.env.WAIT ?? 90000) });
    // A black frame means the graphics driver is in trouble: stop at once
    const lum = await p.evaluate(async ({ data, fade }) => {
      const img = new Image(); img.src = data; await img.decode();
      const k = document.createElement('canvas'); k.width = k.height = 64; const g = k.getContext('2d'), top = fade * 3; g.drawImage(img, 0, top, img.width, img.height - top, 0, 0, 64, 64);
      const px = g.getImageData(0, 0, 64, 64).data; let sum = 0, lit = 0;
      for (let i = 0; i < px.length; i += 4) { const y = 0.21 * px[i] + 0.72 * px[i + 1] + 0.07 * px[i + 2]; sum += y; if (y > 60) lit++; }
      return { mean: sum / 4096, lit: lit / 4096 };
    }, { data: `data:image/jpeg;base64,${jpg.toString('base64')}`, fade: FADE });
    await c.close();
    mkdirSync(dir, { recursive: true }); writeFileSync(file, jpg);
    console.log(file, `${width * 3}x${height * 3}`, `mean ${lum.mean.toFixed(1)} lit ${(lum.lit * 100).toFixed(1)}%`, errors.join(' | '));
    if (errors.length) failed = true;
    if (lum.mean < 5 || lum.lit < 0.005) throw new Error(`black frame: ${file}`);
  }
} catch (e) { console.log('STOP', e.message); failed = true; }
await b.close(); v.httpServer.close(); process.exit(failed ? 1 : 0);
