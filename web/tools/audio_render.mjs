// Renders the real sound graph offline in Chromium over a scripted race, one WAV per engine.
//   --before: the copy of the earlier sources in shots/audio/before_src.
//   node tools/audio_render.mjs [v6 f6 v8f ...] [--solo | --only=engine] [--tour] [--old=<git rev>]     -> shots/audio/*.wav + *.json
//   --tour: the same car at walking-to-town pace in six places round the lap, so the town and the echo can be compared.
//   --place=galata|bagdat|...: the race (or tour) on another road than the coast.
import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'vite';
import { launch } from './browser.mjs';
const args = process.argv.slice(2), solo = args.includes('--solo'), old = args.find(a => a.startsWith('--old='))?.slice(6), prev = args.includes('--before'), tour = args.includes('--tour'), one = args.find(a => a.startsWith('--only='))?.slice(7), place = args.find(a => a.startsWith('--place='))?.slice(8);
const engines = args.filter(a => !a.startsWith('--')), OUT = 'shots/audio'; mkdirSync(OUT, { recursive: true });
const git = p => execFileSync('git', ['show', `${old}:web/${p}`], { maxBuffer: 1 << 26 });
if (old) writeFileSync(`${OUT}/old_audio.ts`, git('src/audio.ts').toString().replaceAll("'./race/sim'", "'../../src/race/sim'"));
const v = await createServer({ server: { port: 0, hmr: false }, logLevel: 'error' }); await v.listen();
const base = `http://localhost:${v.httpServer.address().port}/`, b = await launch();
const wav = (pcm, rate) => { const h = Buffer.alloc(44); h.write('RIFF'); h.writeUInt32LE(36 + pcm.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22); h.writeUInt32LE(rate, 24); h.writeUInt32LE(rate * 4, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(pcm.length, 40); return Buffer.concat([h, pcm]); };

async function render(engine, only) {
  const p = await b.newPage(); p.on('pageerror', e => console.log('ERR', e.message)); p.on('console', m => m.type() === 'warning' && console.log('warn', m.text()));
  await p.route('**/blank', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html>' }));
  if (old) await p.route('**/audio/*.wav', r => r.fulfill({ body: git(`public/audio/${r.request().url().split('/').pop()}`), contentType: 'audio/wav' }));
  await p.goto(base + 'blank');
  const out = await p.evaluate(async ({ engine, only, old, tour, place, prev }) => {
    let seed = 7; Math.random = () => ((seed = (seed * 16807) % 2147483647) / 2147483647); // same lap, same sound
    const { Race, Rival, ROAD } = await import('/src/race/sim.ts'), { FLEET } = await import('/src/car/fleet.ts');
    const RATE = 48000, SECONDS = 48, c = new OfflineAudioContext(2, RATE * SECONDS, RATE), car = Object.values(FLEET).find(f => f.engine === engine);
    let S, cost = { build: 0, frames: 0, js: 0 };
    if (old) { window.AudioContext = function () { return c; }; const { Sound } = await import('/shots/audio/old_audio.ts'); S = new Sound(); await S.start(); S.play = () => undefined; }
    else { const { Sound } = await import(prev ? '/shots/audio/before_src/audio.ts' : '/src/audio.ts'); S = new Sound(() => c); const t = performance.now(); await S.start(); const all = Object.keys(FLEET), k = all.indexOf(car.id); await S.cars([1, 2, 3].map(i => all[(k + i) % all.length]).concat(car.id)); cost.build = performance.now() - t; }
    // The music stands in for the streamed element.
    const music = await c.decodeAudioData(await (await fetch('/audio/race_pure_raceway.mp3')).arrayBuffer());
    const ms = c.createBufferSource(), mg = c.createGain(); ms.buffer = music; mg.gain.value = old ? 0.32 : 1; ms.connect(mg).connect(old ? c.destination : S.bus.music); ms.start(3.6);
    if (only) for (const k of Object.keys(S.bus)) if (k !== only) {
      // The echo alone needs its sources playing: they feed the street but not the mix.
      if (only === 'reflect' && ['engine', 'rivals', 'tyres', 'fx'].includes(k)) { S.bus[k].disconnect(); S.bus[k].connect(S.space.input); } else S.bus[k].gain.value = 0;
    }
    const R = new Race(Array(4).fill(car.spec), 1, undefined, undefined, place), me = R.player, auto = new Rival(me, 0.99, 3.2), marks = [], log = [];
    let beat = 4, hit0 = 0, was = '';
    const mark = n => { if (n !== was) { was = n; marks.push([+c.currentTime.toFixed(2), n]); } };
    const STOPS = [[30, 'quay at the start'], [300, 'coast road, plane trees'], [880, 'shop street, cafe'], [1096, 'street musician'], [1305, 'simit cart'], [2090, 'cafe near the line']];
    if (place && place !== 'coast') STOPS.splice(0, 6, ...[0.02, 0.2, 0.36, 0.52, 0.7, 0.86].map((f, i) => { const at = place === 'galata' && i === 1 ? 490 : Math.round(f * R.track.length); return [at, `${place} at ${at} m`]; })); if (place) { const { TUNNEL } = await import('/src/race/place.ts'), [a, z] = TUNNEL[place]; STOPS[4] = [(a + z) / 2 + 10, `${place} tunnel`]; }
    let stop = -1, way = 0;
    const visit = () => { // hold town speed, then lift off so the city can be heard under the engine
      const t = c.currentTime, n = Math.min(5, Math.floor(t / 8));
      if (n !== stop) { stop = n; mark(STOPS[n][1]); const s = STOPS[n][0] - 40; me.place(R.track, s, 0); const h = me.h; me.vx = -Math.sin(h) * 12; me.vz = -Math.cos(h) * 12; R.rivals.forEach((q, i) => q.car.place(R.track, s + 1100 + i * 9, 0)); }
      const on = t % 8 < 4, a = auto.drive(R.track, [me], me, R.clock), inp = { steer: a.steer, throttle: on && me.speed < 16 ? 0.8 : 0, brake: me.speed > 17 || (!on && me.speed > 3) ? 0.3 : 0, nitro: false };
      R.phase = 'race'; R.clock += 1 / 60; for (let i = 0; i < 2; i++) me.step(1 / 120, R.track, inp); S.race(R, inp.throttle); cost.frames++;
      if (cost.frames % 6 === 0) log.push([+t.toFixed(2), +me.rev.toFixed(3), me.gear, +(me.speed * 3.6).toFixed(0), Math.round(S.rpm), S.voices.live, Math.round(me.s)]);
    };
    const frame = () => {
      const t = c.currentTime, dt = 1 / 60;
      if (tour) return visit();
      if (t < 1) { mark('garage'); S.garage(); return; }
      // Grid: sit at idle, then blip and hold on the limiter.
      let inp = { steer: 0, throttle: 0, brake: 0, nitro: false };
      if (R.phase === 'grid') { const g = t - 1; inp.throttle = g < 1.3 ? 0 : g < 1.8 ? 0.8 : g < 2.2 ? 0 : 1; mark(g < 1.3 ? 'idle' : 'free rev and limiter'); }
      else {
        const a = auto.drive(R.track, R.cars, me, R.clock), r = R.clock;
        const hold = d => Math.max(-1, Math.min(1, (d - me.d) * 0.18 + Math.sin(me.h - R.track.at(me.s + 14, 0).h) * 2.6)); // steer to a line, following the road
        if (r < 15) { inp = { steer: a.steer, throttle: 1, brake: 0, nitro: false }; if (a.brake > 0.2 && r > 9) inp = a; mark('full throttle through the gears'); }
        else if (r < 17) { inp = { steer: a.steer, throttle: 0, brake: 0, nitro: false }; mark('lift off (overrun)'); }
        else if (r < 20) { inp = { steer: a.steer, throttle: 0, brake: me.speed > 24 ? 0.7 : 0, nitro: false }; mark('braking, downshifts'); }
        else if (r < 25) { inp = { ...a }; mark('corner exit and rivals close'); }
        else if (r < 28) { way ||= hold(0) > 0 ? 1 : -1; inp = { steer: way, throttle: 1, brake: r > 25.3 && r < 25.9 ? 1 : 0, nitro: false }; mark('drift'); } // wheel hard over, then the brake is stabbed
        else if (r < 31) { inp = a; mark('recover'); }
        else if (r < 34) { inp = { steer: hold(ROAD), throttle: 0.8, brake: 0, nitro: false }; mark('wall scrape'); }
        else if (r < 40) { inp = { ...a, nitro: r > 35 && r < 38 }; if (r > 35 && r < 38) me.nitro = Math.max(me.nitro, 0.5); mark(r > 35 && r < 38 ? 'nitro' : 'flat out'); }
        else { inp = a; mark('cruise'); }
      }
      hit0 = me.hit; for (let i = 0; i < 2; i++) R.step(1 / 120, inp);
      if (me.hit > hit0 + 0.12) { S.shot('impact_light', Math.min(1, me.hit + 0.2)); mark('impact'); }
      const j = performance.now(); S.race(R, inp.throttle); cost.js += performance.now() - j; cost.frames++;
      const cd = Math.ceil(-R.clock); if (R.phase === 'grid' && cd < beat && cd <= 3) { beat = cd; S.shot('countdown_beep', 0.7); } if (R.phase !== 'grid' && beat > 0) { beat = 0; S.shot('countdown_go', 0.8); }
      if (cost.frames % 6 === 0) log.push([+t.toFixed(2), +me.rev.toFixed(3), me.gear, +(me.speed * 3.6).toFixed(0), S.rpm ? Math.round(S.rpm) : 0, S.voices?.live ?? 0, +Math.min(...R.rivals.map(q => Math.hypot(q.car.x - me.x, q.car.z - me.z))).toFixed(0)]);
    };
    // Grid clock starts at -3.6, so GO falls at 4.6 s.
    for (let i = 1; i < SECONDS * 60; i++) void c.suspend(i / 60).then(() => { try { frame(); } catch (e) { console.warn(e.stack); } void c.resume(); });
    const t0 = performance.now(), buf = await c.startRendering(); cost.render = performance.now() - t0; cost.voices = S.voices?.most; cost.refused = S.voices?.refused;
    const L = buf.getChannelData(0), R2 = buf.getChannelData(1), pcm = new Int16Array(L.length * 2); let top = 0, over = 0;
    for (let i = 0; i < L.length; i++) for (const [k, x] of [L[i], R2[i]].entries()) { top = Math.max(top, Math.abs(x)); if (Math.abs(x) >= 0.999) over++; pcm[i * 2 + k] = Math.max(-32768, Math.min(32767, Math.round(x * 32767))); }
    const bytes = new Uint8Array(pcm.buffer); let s = ''; for (let i = 0; i < bytes.length; i += 32768) s += String.fromCharCode(...bytes.subarray(i, i + 32768));
    return { b64: btoa(s), meta: { engine, only, seconds: SECONDS, peak: top, over, cost, marks, log } };
  }, { engine, only, old, tour, place, prev });
  await p.close();
  const name = `${OUT}/${old || prev ? 'before' : tour ? 'tour' : 'after'}_${place ? place + '_' : ''}${engine}${only ? '_' + only : ''}`;
  writeFileSync(name + '.wav', wav(Buffer.from(out.b64, 'base64'), 48000)); writeFileSync(name + '.json', JSON.stringify(out.meta));
  console.log(name, 'peak', (20 * Math.log10(out.meta.peak)).toFixed(2), 'dBFS, clipped', out.meta.over, JSON.stringify(out.meta.cost));
}
for (const e of engines.length ? engines : ['v6', 'v8', 'v12']) for (const only of solo ? ['engine', 'rivals', 'tyres', 'air', 'fx', 'reflect', 'ambience', 'music', 'ui'] : [one]) await render(e, only);
await b.close(); await v.close(); if (old) rmSync(`${OUT}/old_audio.ts`);
