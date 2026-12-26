// How different the nine engines are, and on the throttle from off it: third-octave spectra of the loops through each car's
// body resonances and throttle filter, level taken out. No browser.   npx tsx tools/audio_cars.mjs
import { BANDS, ENGINES, SR, engineLoop, rms } from '../src/audio/synth.ts';
import { bandsAt } from '../src/audio/model.ts';

const FC = Array.from({ length: 22 }, (_, i) => 50 * 2 ** (i / 3)); // 50 Hz to 6.4 kHz
const N = 8192;
const fft = (re, im) => {
  for (let i = 1, j = 0; i < N; i++) { let bit = N >> 1; for (; j & bit; bit >>= 1) j ^= bit; j ^= bit; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
  for (let len = 2; len <= N; len <<= 1) { const a = (-2 * Math.PI) / len; for (let i = 0; i < N; i += len) for (let k = 0; k < len / 2; k++) { const c = Math.cos(a * k), s = Math.sin(a * k), p = i + k, q = p + len / 2, vr = re[q] * c - im[q] * s, vi = re[q] * s + im[q] * c; re[q] = re[p] - vr; im[q] = im[p] - vi; re[p] += vr; im[p] += vi; } }
};
/** RBJ peaking and lowpass as Web Audio runs them, round the loop. */
const biquad = (x, f, q, gain) => {
  const w = (2 * Math.PI * f) / SR, cs = Math.cos(w); let b, a;
  if (gain === undefined) { const al = Math.sin(w) / (2 * 10 ** (q / 20)); b = [(1 - cs) / 2, 1 - cs, (1 - cs) / 2]; a = [1 + al, -2 * cs, 1 - al]; }
  else { const A = 10 ** (gain / 40), al = Math.sin(w) / (2 * q); b = [1 + al * A, -2 * cs, 1 - al * A]; a = [1 + al / A, -2 * cs, 1 - al / A]; }
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let lap = 0; lap < 2; lap++) for (let i = 0; i < x.length; i++) { const v = x[i], y = (b[0] * v + b[1] * x1 + b[2] * x2 - a[1] * y1 - a[2] * y2) / a[0]; x2 = x1; x1 = v; y2 = y1; y1 = y; if (lap) x[i] = y; }
  return x;
};
const loops = new Map();
const loop = (e, b, on) => { const k = `${e} ${b} ${on}`; if (!loops.has(k)) loops.set(k, engineLoop(e, b, on)); return loops.get(k); };
/** What the player's engine sounds like held at a share of the rev range: the two loops mixed, repitched and filtered. */
const held = (e, share, on) => {
  const d = ENGINES[e], rpm = d.idle + (d.red - d.idle) * share, [lo, a, b] = bandsAt(e, rpm), out = new Float32Array(SR);
  for (const [i, k] of [[lo, a], [lo + 1, b]]) { const l = loop(e, i, on), rate = rpm / l.rpm, n = l.data.length; for (let t = 0; t < out.length; t++) { const p = (t * rate) % n, j = p | 0; out[t] += k * (l.data[j] + (p - j) * (l.data[(j + 1) % n] - l.data[j])); } }
  for (const [f, q, g] of d.body) biquad(out, f, q, g);
  const L = on ? 1 : 0; return biquad(out, Math.min(15000, 1500 + 9000 * L * L + 2500 * Math.max(0, share)), 0.6);
};
const spectrum = x => {
  const p = new Float64Array(N / 2);
  for (let at = 0; at + N <= x.length; at += N / 2) { const re = new Float64Array(N), im = new Float64Array(N); for (let i = 0; i < N; i++) re[i] = x[at + i] * (0.5 - 0.5 * Math.cos((2 * Math.PI * i) / N)); fft(re, im); for (let i = 0; i < N / 2; i++) p[i] += re[i] * re[i] + im[i] * im[i]; }
  const bands = FC.map(f => { let s = 0; for (let i = Math.floor((f * 2 ** (-1 / 6) * N) / SR); i <= Math.ceil((f * 2 ** (1 / 6) * N) / SR); i++) s += p[i]; return s; });
  const top = Math.max(...bands); return bands.map(v => Math.max(-36, 10 * Math.log10(v / top + 1e-12))); // below -36 dB under the strongest nothing is heard in a mix
};
const dist = (a, b) => a.reduce((s, v, i) => s + Math.abs(v - b[i]), 0) / a.length;
const SHARES = [0, 0.35, 0.65, 0.95], engines = Object.keys(ENGINES);
const on = {}, off = {}, loud = {};
for (const e of engines) { const x = SHARES.map(s => held(e, s, true)), y = SHARES.map(s => held(e, s, false)); on[e] = x.map(spectrum); off[e] = y.map(spectrum); loud[e] = SHARES.map((_, i) => 20 * Math.log10(rms(x[i]) / rms(y[i]))); }
const pair = (a, b) => SHARES.reduce((s, _, i) => s + dist(on[a][i], on[b][i]), 0) / SHARES.length;
console.log('mean third-octave difference between cars, dB (idle, 35, 65, 95 % of the range)');
console.table(Object.fromEntries(engines.map(a => [a, Object.fromEntries(engines.map(b => [b, +pair(a, b).toFixed(1)]))])));
const all = engines.flatMap((a, i) => engines.slice(i + 1).map(b => [pair(a, b), `${a}/${b}`])).sort((x, y) => x[0] - y[0]);
console.log('closest:', all.slice(0, 5).map(([d, n]) => `${n} ${d.toFixed(1)}`).join(', '), '| mean', (all.reduce((s, v) => s + v[0], 0) / all.length).toFixed(1));
console.log('on against off the throttle: level dB / spectrum dB, at each rev share');
for (const e of engines) console.log('  ', e.padEnd(5), SHARES.map((_, i) => `${loud[e][i].toFixed(1)}/${dist(on[e][i], off[e][i]).toFixed(1)}`.padStart(10)).join(''));
