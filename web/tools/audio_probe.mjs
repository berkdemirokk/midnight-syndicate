// The mix, measured: each racing sound alone through the real graph at one fast, wet, chased moment, against the engine.
//   node tools/audio_probe.mjs     -> levels on the console, shots/audio/written.wav (every cue and tune) + .json for audio_report.py
import { mkdirSync, writeFileSync } from 'node:fs';
import { createServer } from 'vite';
import { launch } from './browser.mjs';
const OUT = 'shots/audio'; mkdirSync(OUT, { recursive: true });
const v = await createServer({ server: { port: 0, hmr: false }, logLevel: 'error' }); await v.listen();
const b = await launch(), p = await b.newPage(); p.on('pageerror', e => console.log('ERR', e.message));
await p.route('**/blank', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html>' }));
await p.goto(`http://localhost:${v.httpServer.address().port}/blank`);
const out = await p.evaluate(async () => {
  Math.random = () => 0.3; // same loop offsets in every run
  const { Race } = await import('/src/race/sim.ts'), { FLEET } = await import('/src/car/fleet.ts'), { Sound } = await import('/src/audio.ts'), { filter, SR } = await import('/src/audio/synth.ts');
  const car = Object.values(FLEET).find(f => f.engine === 'i6t');
  const db = v => +(20 * Math.log10(v + 1e-9)).toFixed(1), rms = x => Math.sqrt(x.reduce((s, v) => s + v * v, 0) / x.length);
  const PARTS = ['engine', 'turbo', 'blow-off', 'squeal', 'scrub', 'wind', 'road', 'spray', 'hiss', 'rain', 'siren 8 m', 'siren 40 m', 'near miss', 'music menu', 'music rain', 'music chase', 'all'];
  const render = async part => {
    const c = new OfflineAudioContext(2, SR * 3, SR), S = new Sound(() => c); await S.start(); await S.cars(Array(4).fill(car.id));
    const R = new Race(Array(4).fill({ ...car.spec, wet: true }), 1, undefined, 3, 'coast', { police: 1, mode: 'chase' }), me = R.player, all = part === 'all';
    me.place(R.track, 300, 0); R.rivals.forEach(q => q.car.place(R.track, 1300, 0)); R.phase = 'race'; R.clock = 20;
    const h = me.h; Object.assign(me, { vx: -Math.sin(h) * 55, vz: -Math.cos(h) * 55, rev: 0.75, throttle: 1, slip: 0.9, gear: 4 });
    const away = part === 'siren 40 m' ? 40 : 8, cop = R.police.cars[0]; Object.assign(cop, { x: me.x + Math.sin(h) * away, z: me.z + Math.cos(h) * away, h, }); R.police.cars.length = 1;
    const tune = part.startsWith('music') && part.split(' ')[1];
    if (!all) {
      for (const [n, l] of Object.entries(S.loop)) if (n !== part) l.set = () => {};
      if (part !== 'engine') for (const e of S.eng) e.on.set = e.off.set = () => {};
      if (!part.startsWith('siren')) S.siren = () => {};
      if (!['blow-off', 'near miss'].includes(part)) S.voices.shot = () => {};
      S.bus.reflect.gain.value = 0; S.city.update = () => {};
      if (!tune) S.bus.music.gain.value = 0;
    }
    S.score = (s => function (t, heat) { if (tune) s.call(S, tune, 1); else if (all) s.call(S, 'chase', heat); })(S.score);
    for (let i = 1; i < 180; i++) void c.suspend(i / 60).then(() => {
      if (part === 'blow-off') { if (i === 90) { me.throttle = 0; S.voices.shot(S.hits.wastegate, S.bus.fx, 0.75); } }
      else if (part === 'near miss' && i === 90) S.near();
      S.race(R, me.throttle); void c.resume();
    });
    const buf = await c.startRendering(), x = buf.getChannelData(0).map((v, i) => (v + buf.getChannelData(1)[i]) / 2);
    const seg = x.slice(1.5 * SR, (part === 'near miss' || part === 'blow-off' ? 1.85 : 3) * SR);
    return { seg, rms: db(rms(seg)), peak: db(Math.max(...[0, 1].map(k => buf.getChannelData(k).reduce((m, v) => Math.max(m, Math.abs(v)), 0)))), bands: [125, 250, 500, 1000, 2000, 4000, 8000].map(f => db(rms(filter(seg.slice(), 'bandpass', f, 1.4, false)))) };
  };
  const rows = []; let engine;
  for (const part of PARTS) { const m = await render(part); if (part === 'engine') engine = m; const margin = m.bands.map((v, i) => v - engine.bands[i]), best = Math.max(...margin); rows.push({ part, rms: m.rms, peak: m.peak, 'vs engine': +(m.rms - engine.rms).toFixed(1), 'best octave': [125, 250, 500, 1000, 2000, 4000, 8000][margin.indexOf(best)], 'margin there': +best.toFixed(1) }); }
  // Everything written, one after another, for the spectrogram and the level table.
  const { CUES, cueSound } = await import('/src/audio/cues.ts'), { TUNES, tuneLoop } = await import('/src/audio/music.ts');
  const marks = [], pieces = []; let t = 0;
  const add = (name, x) => { marks.push([+t.toFixed(2), name]); const gap = new Float32Array(x.length + SR / 4); gap.set(x); pieces.push(gap); t += gap.length / SR; };
  for (const k of Object.keys(CUES)) add(k, cueSound(k));
  for (const k of TUNES) { const a = tuneLoop(k, 0), d = k === 'menu' ? undefined : tuneLoop(k, 1); add(k, a); if (d) add(k + ' + drive', a.map((v, i) => v + d[i])); }
  const pcm = new Int16Array(Math.round(t * SR) * 2); let at = 0; for (const x of pieces) for (const v of x) { pcm[at] = pcm[at + 1] = Math.max(-1, Math.min(1, v)) * 32767; at += 2; }
  const bytes = new Uint8Array(pcm.buffer); let s = ''; for (let i = 0; i < bytes.length; i += 32768) s += String.fromCharCode(...bytes.subarray(i, i + 32768));
  return { rows, b64: btoa(s), rate: SR, meta: { seconds: t, marks } };
});
await b.close(); await v.close();
console.table(out.rows);
const pcm = Buffer.from(out.b64, 'base64'), h = Buffer.alloc(44); h.write('RIFF'); h.writeUInt32LE(36 + pcm.length, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(2, 22); h.writeUInt32LE(out.rate, 24); h.writeUInt32LE(out.rate * 4, 28); h.writeUInt16LE(4, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(pcm.length, 40);
writeFileSync(`${OUT}/written.wav`, Buffer.concat([h, pcm])); writeFileSync(`${OUT}/written.json`, JSON.stringify(out.meta));
