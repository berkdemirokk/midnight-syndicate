// The player's engine alone through the real graph, driven by a fixed script (no race simulation), so two versions of the
// sound get exactly the same driving. Also times the render and the synthesis in the page.
//   node tools/audio_bench.mjs before|after [kagero halcyon ...]     -> shots/audio/<tag>_<car>.wav + .json
// "before" plays the copy of the old sources in shots/audio/before_src.
import { mkdirSync, writeFileSync } from 'node:fs';
import { createServer } from 'vite';
process.env.SE_GPU = '0'; // offline audio needs no graphics card, so it does not take the lock from the others
const { launch } = await import('./browser.mjs');
const [tag = 'after', ...cars] = process.argv.slice(2), OUT = 'shots/audio'; mkdirSync(OUT, { recursive: true });
const root = tag === 'before' ? '/shots/audio/before_src' : '/src';
const v = await createServer({ server: { port: 0, hmr: false }, logLevel: 'error' }); await v.listen();
const b = await launch();
const wav = (pcm, rate) => { const h = Buffer.alloc(44); h.write('RIFF'); h.writeUInt32LE(36 + pcm.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22); h.writeUInt32LE(rate, 24); h.writeUInt32LE(rate * 4, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(pcm.length, 40); return Buffer.concat([h, pcm]); };
for (const car of cars.length ? cars : ['kagero', 'halcyon', 'kante']) {
  const p = await b.newPage(); p.on('pageerror', e => console.log('ERR', e.message));
  await p.route('**/blank', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html>' }));
  await p.goto(`http://localhost:${v.httpServer.address().port}/blank`);
  const out = await p.evaluate(async ({ car, root }) => {
    let seed = 7; Math.random = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
    const { Sound } = await import(root + '/audio.ts'), { ENGINES } = await import(root + '/audio/synth.ts'), { FLEET } = await import('/src/car/fleet.ts');
    const RATE = 48000, SECONDS = 15, c = new OfflineAudioContext(2, RATE * SECONDS, RATE), S = new Sound(() => c), e = FLEET[car].engine, d = ENGINES[e];
    let t0 = performance.now(); await S.cars([car]); await S.start(); await S.cars([car]); const build = performance.now() - t0;
    S.city.update = () => {}; S.space.update = () => {}; S.passing = () => {}; S.score = () => {};
    const me = { x: 0, z: 0, h: 0, s: 0, d: 0, speed: 0, rev: 0.12, throttle: 0, gear: 1, shift: 1, slip: 0, drift: 0, latG: 0, draft: 0, boosting: false, scrape: 0, lap: 1, hit: 0, air: 0, spec: FLEET[car].spec };
    const R = { player: me, cars: [me], phase: 'race', clock: 10, laps: 1, mode: 'race', endAt: 0, police: undefined, track: { place: 'coast', length: 2000 }, rivals: [], position: () => 1 };
    // [from, to, name, rev from, rev to, throttle, speed, gear]
    const PLAN = [[0, 2, 'idle', 0.12, 0.12, 0, 0, 1], [2, 4, 'mid', 0.55, 0.55, 0.55, 30, 3], [4, 6, 'full', 0.45, 0.93, 1, 40, 3], [6, 7.5, 'change', 0.66, 0.85, 1, 52, 4], [7.5, 10, 'lift', 0.9, 0.55, 0, 50, 4], [10, 12, 'limiter', 1, 1, 1, 70, 5], [12, 15, 'low load', 0.4, 0.4, 0.2, 25, 3]];
    const log = []; let js = 0, frames = 0;
    for (let i = 1; i < SECONDS * 60; i++) void c.suspend(i / 60).then(() => {
      const t = c.currentTime, s = PLAN.find(x => t >= x[0] && t < x[1]) ?? PLAN[6], k = (t - s[0]) / (s[1] - s[0]);
      me.rev = s[3] + (s[4] - s[3]) * k; me.throttle = s[5]; me.speed = s[6]; me.shift = s[7] > me.gear ? 0 : me.shift + 1 / 60; me.gear = s[7]; R.clock += 1 / 60;
      const j = performance.now(); S.race(R, me.throttle); js += performance.now() - j; frames++;
      if (i % 6 === 0) log.push([+t.toFixed(2), Math.round(S.rpm), s[2]]);
      void c.resume();
    });
    t0 = performance.now(); const buf = await c.startRendering(), render = performance.now() - t0;
    const L = buf.getChannelData(0), Rr = buf.getChannelData(1), pcm = new Int16Array(L.length * 2);
    for (let i = 0; i < L.length; i++) { pcm[i * 2] = Math.max(-1, Math.min(1, L[i])) * 32767; pcm[i * 2 + 1] = Math.max(-1, Math.min(1, Rr[i])) * 32767; }
    const bytes = new Uint8Array(pcm.buffer); let s = ''; for (let i = 0; i < bytes.length; i += 32768) s += String.fromCharCode(...bytes.subarray(i, i + 32768));
    return { b64: btoa(s), meta: { car, engine: e, idle: d.idle, red: d.red, build: Math.round(build), render: Math.round(render), jsPerFrame: +(js / frames).toFixed(3), voices: S.voices.most, log, plan: PLAN.map(x => [x[0], x[1], x[2]]) } };
  }, { car, root });
  await p.close();
  writeFileSync(`${OUT}/${tag}_${car}.wav`, wav(Buffer.from(out.b64, 'base64'), 48000)); writeFileSync(`${OUT}/${tag}_${car}.json`, JSON.stringify(out.meta));
  console.log(tag, car, JSON.stringify({ ...out.meta, log: undefined, plan: undefined }));
}
await b.close(); await v.close();
