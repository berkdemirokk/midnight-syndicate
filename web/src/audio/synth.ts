/** Every sound but the music is made here, as plain sample arrays: nothing to download or decode, and tests can read them.
 *  Loops are periodic by construction (whole engine cycles, filters run round the loop), so they have no seam. */
export const SR = 32000;
export type Engine = 'v6' | 'v8' | 'v12';

interface Design {
  idle: number; red: number;
  /** Cylinder bank of each firing, in crank order; firings are evenly spaced over 720 degrees. */
  banks: string;
  pipe: [number, number]; // exhaust reflection time per bank, seconds: fixed pitch whatever the revs
  level: [number, number]; lag: number; // the two banks reach the ear at different strength and time
  header: number; // spread of header pipe lengths, seconds
  uneven: number; // how much a short gap after the same bank weakens a pulse (scavenging)
  width: number; // pulse length as a share of the firing gap
  drive: number; bright: number; rough: number;
  /** Body resonances of the car, applied live so they never move with the revs: [Hz, Q, dB]. */
  body: [number, number, number][];
}
export const ENGINES: Record<Engine, Design> = {
  // 60 degree V6, firing every 120: third order leads, each bank adds a soft 1.5th order.
  v6: { idle: 900, red: 7600, banks: 'ABABAB', pipe: [0.0024, 0.00248], level: [1, 0.9], lag: 0.00022, header: 0.00025, uneven: 0, width: 0.42, drive: 1.6, bright: 5200, rough: 0.14,
    body: [[210, 1.2, 3], [520, 1.6, 4], [1700, 2, 3]] },
  // Cross-plane V8, firing every 90, but each bank gets 90-180-270 gaps: half orders, the burble.
  v8: { idle: 750, red: 7000, banks: 'ABABBABA', pipe: [0.0041, 0.0049], level: [1, 0.84], lag: 0.0008, header: 0.0008, uneven: 0.22, width: 0.6, drive: 2.3, bright: 3600, rough: 0.2,
    body: [[95, 1.4, 3], [420, 1.1, 6], [1150, 2, 2]] },
  // V12, two even straight sixes: sixth order leads, clean and high.
  v12: { idle: 1000, red: 9200, banks: 'ABABABABABAB', pipe: [0.0015, 0.00153], level: [1, 0.95], lag: 0.00007, header: 0.00008, uneven: 0, width: 0.5, drive: 1.3, bright: 8200, rough: 0.08,
    body: [[650, 1.4, 2], [1500, 1.8, 3], [3200, 2.2, 5]] },
};
/** Ten bands, a constant ratio apart, so no loop is ever repitched by more than about a quarter. */
export const BANDS = 10;
export const bandRpm = (e: Engine, i: number): number => ENGINES[e].idle * (ENGINES[e].red / ENGINES[e].idle) ** (i / (BANDS - 1));

export const random = (seed: number): (() => number) => () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t ^= t + Math.imul(t ^ (t >>> 7), 61 | t); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
export type Kind = 'lowpass' | 'highpass' | 'bandpass';
/** RBJ biquad in place. loop: run one silent lap first so the end flows into the start. */
export const filter = (x: Float32Array, kind: Kind, f: number, q = 0.707, loop = true): Float32Array => {
  const w = (2 * Math.PI * Math.min(f, SR * 0.45)) / SR, al = Math.sin(w) / (2 * q), cs = Math.cos(w), a0 = 1 + al;
  const [b0, b1, b2] = kind === 'lowpass' ? [(1 - cs) / 2, 1 - cs, (1 - cs) / 2] : kind === 'highpass' ? [(1 + cs) / 2, -1 - cs, (1 + cs) / 2] : [al, 0, -al];
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let lap = loop ? 0 : 1; lap < 2; lap++) for (let i = 0; i < x.length; i++) {
    const v = x[i], y = (b0 * v + b1 * x1 + b2 * x2 + 2 * cs * y1 - (1 - al) * y2) / a0; x2 = x1; x1 = v; y2 = y1; y1 = y; if (lap) x[i] = y;
  }
  return x;
};
export const rms = (x: Float32Array): number => Math.sqrt(x.reduce((s, v) => s + v * v, 0) / x.length);
export const peak = (x: Float32Array): number => x.reduce((s, v) => Math.max(s, Math.abs(v)), 0);
/** Scale to a loudness, then fold the few tall samples so no layer peaks over the ceiling. */
const level = (x: Float32Array, to: number, top = 0.8): Float32Array => { const k = to / (rms(x) || 1); for (let i = 0; i < x.length; i++) x[i] = top * Math.tanh((x[i] * k) / top); return x; };
const noise = (n: number, rnd: () => number): Float32Array => Float32Array.from({ length: n }, () => rnd() * 2 - 1);

export interface EngineLoop { data: Float32Array; rpm: number; }
/** One engine at one speed, on or off the throttle. */
export const engineLoop = (engine: Engine, band: number, on: boolean): EngineLoop => {
  const d = ENGINES[engine], want = bandRpm(engine, band), cycles = Math.max(6, Math.round((0.9 * want) / 120)), n = Math.round((cycles * 120 * SR) / want), rpm = (cycles * 120 * SR) / n;
  const rnd = random(1000 * engine.length + band * 7 + (on ? 1 : 2)), cyl = d.banks.length, gap = n / cycles / cyl, idle = 1 - Math.min(1, band / 2.5);
  const own = Array.from({ length: cyl }, () => [1 + (rnd() - 0.5) * 0.16, rnd() * d.header * SR]); // each cylinder's strength and pipe
  const bank = [new Float32Array(n), new Float32Array(n)], grit = new Float32Array(n), jitter = (on ? 0.07 : 0.3) + idle * 0.16;
  const len = Math.max(6, Math.round(gap * d.width * (on ? 1 : 1.5))), tau = len / 5;
  for (let c = 0; c < cycles; c++) for (let k = 0; k < cyl; k++) {
    const b = d.banks[k] === 'A' ? 0 : 1; let prev = 1; while (d.banks[(k - prev + cyl) % cyl] !== d.banks[k]) prev++; // gap since this bank last fired
    const amp = own[k][0] * (1 + (rnd() - 0.5) * 2 * jitter) * (1 + d.uneven * Math.max(-1, Math.min(1, prev - 2))) * d.level[b];
    const at = c * cyl * gap + k * gap + own[k][1] + b * d.lag * SR + (rnd() - 0.5) * gap * (0.02 + idle * 0.05), i0 = Math.floor(at), frac = at - i0;
    for (let j = 0; j < len * 2; j++) {
      const t = (j - frac) / tau; if (t < 0) continue; const e = t * Math.exp(1 - t), i = (((i0 + j) % n) + n) % n;
      bank[b][i] += amp * e; grit[i] += amp * e * (rnd() * 2 - 1);
    }
  }
  const out = new Float32Array(n);
  bank.forEach((x, b) => { // the pipe: a pulse comes back inverted from its open end
    const D = Math.round(d.pipe[b] * SR), y = new Float32Array(n);
    for (let lap = 0; lap < 4; lap++) for (let i = 0; i < n; i++) y[i] = x[i] - 0.55 * y[(i - D + n * 8) % n];
    for (let i = 0; i < n; i++) out[i] += y[i];
  });
  filter(out, 'highpass', 28);
  const k = 1 / (rms(out) || 1), drive = d.drive * (on ? 1 : 0.6); for (let i = 0; i < n; i++) out[i] = Math.tanh((out[i] * k * drive) / 2 + (on ? 0.12 : 0));
  filter(out, 'highpass', 28); filter(out, 'lowpass', d.bright * (on ? 0.6 + (0.4 * band) / (BANDS - 1) : 0.32));
  filter(grit, 'bandpass', on ? 1500 : 800, 0.6);
  const g = (d.rough * (on ? 1 : 2.2) * rms(out)) / (rms(grit) || 1); for (let i = 0; i < n; i++) out[i] += grit[i] * g;
  return { data: level(out, on ? 0.2 : 0.11, 0.7), rpm };
};

export type Noise = 'road' | 'wind' | 'hiss' | 'scrub' | 'squeal' | 'scrape' | 'nitro' | 'water' | 'street' | 'room';
const SECONDS: Record<Noise, number> = { road: 2, wind: 3, hiss: 2, scrub: 1.5, squeal: 2, scrape: 1.5, nitro: 1.5, water: 6, street: 6, room: 3 };
export const noiseLoop = (kind: Noise): Float32Array => {
  const n = SECONDS[kind] * SR, rnd = random(kind.length * 131 + kind.charCodeAt(0)), x = noise(n, rnd);
  /** Slow swell with a whole number of turns per loop. */
  const swell = (i: number, turns: number, phase = 0): number => Math.sin((2 * Math.PI * turns * i) / n + phase);
  const add = (from: Float32Array, k: number): void => { const g = k / (rms(from) || 1); for (let i = 0; i < n; i++) x[i] += from[i] * g; };
  const scale = (): void => { const g = 1 / (rms(x) || 1); for (let i = 0; i < n; i++) x[i] *= g; };
  if (kind === 'road') { filter(x, 'lowpass', 420); filter(x, 'highpass', 45); scale(); add(filter(noise(n, rnd), 'bandpass', 900, 0.8), 0.25); }
  if (kind === 'wind') { filter(x, 'bandpass', 520, 0.35); for (let i = 0; i < n; i++) x[i] *= 1 + 0.22 * swell(i, 5) + 0.14 * swell(i, 13, 2); }
  if (kind === 'hiss') { filter(x, 'highpass', 2600); filter(x, 'lowpass', 9000); for (let i = 0; i < n; i++) if (rnd() < 0.004) x[i] += (rnd() - 0.5) * 2.5; } // spray and drops
  if (kind === 'scrub') { filter(x, 'bandpass', 620, 1.1); for (let i = 0; i < n; i++) x[i] *= 1 + 0.45 * swell(i, 41) * swell(i, 7, 1); }
  if (kind === 'squeal') { // rubber sticking and letting go: a few wandering tones over a band of noise
    filter(x, 'bandpass', 1900, 2.5); scale(); for (let i = 0; i < n; i++) x[i] *= 0.25;
    for (const [f, a, turns] of [[780, 1, 9], [1010, 0.55, 13], [1570, 0.35, 17], [2350, 0.12, 23]]) { const cyc = Math.round((f * n) / SR); for (let i = 0; i < n; i++) x[i] += a * (1 + 0.3 * swell(i, turns * 2)) * Math.sin((2 * Math.PI * cyc * i) / n + 5 * swell(i, turns) + 2 * swell(i, turns * 3, 1)); }
  }
  if (kind === 'scrape') { const hit = Float32Array.from({ length: n }, () => (rnd() < 0.006 ? (rnd() - 0.5) * 30 : 0)); filter(x, 'bandpass', 3400, 1.4); scale(); add(filter(hit, 'bandpass', 2100, 14), 1.1); add(filter(noise(n, rnd), 'bandpass', 260, 2), 0.7); for (let i = 0; i < n; i++) x[i] *= 1 + 0.35 * swell(i, 29) * swell(i, 11, 2); }
  if (kind === 'nitro') { filter(x, 'bandpass', 1300, 0.5); scale(); const cyc = Math.round((2900 * n) / SR); for (let i = 0; i < n; i++) x[i] = x[i] * (1 + 0.15 * swell(i, 47)) + 0.16 * Math.sin((2 * Math.PI * cyc * i) / n + 3 * swell(i, 7)); }
  if (kind === 'water') { filter(x, 'lowpass', 520); scale(); for (let i = 0; i < n; i++) x[i] *= 0.55 + 0.45 * swell(i, 2) * swell(i, 3, 1); const lap = filter(noise(n, rnd), 'bandpass', 1400, 0.9); for (let i = 0; i < n; i++) lap[i] *= Math.max(0, swell(i, 4, 2)) ** 6 + Math.max(0, swell(i, 5)) ** 10; add(lap, 0.5); }
  if (kind === 'street') { filter(x, 'lowpass', 260); scale(); for (let i = 0; i < n; i++) x[i] *= 0.8 + 0.2 * swell(i, 2); const far = filter(noise(n, rnd), 'bandpass', 700, 0.7); for (let i = 0; i < n; i++) far[i] *= Math.max(0, swell(i, 1, 3)) ** 3; add(far, 0.7); add(filter(noise(n, rnd), 'bandpass', 100, 18), 0.35); }
  if (kind === 'room') { filter(x, 'lowpass', 180); scale(); const hum = Math.round((100 * n) / SR); for (let i = 0; i < n; i++) x[i] += 0.5 * Math.sin((2 * Math.PI * hum * i) / n) + 0.15 * Math.sin((4 * Math.PI * hum * i) / n + 1); add(filter(noise(n, rnd), 'bandpass', 2200, 0.5), 0.14); }
  return level(x, 0.2);
};

export type Hit = 'beep' | 'go' | 'thud' | 'crash' | 'pop1' | 'pop2' | 'pop3' | 'bark' | 'surge' | 'release' | 'whoosh';
export const HITS: Hit[] = ['beep', 'go', 'thud', 'crash', 'pop1', 'pop2', 'pop3', 'bark', 'surge', 'release', 'whoosh'];
export const hitSound = (kind: Hit): Float32Array => {
  const rnd = random(kind.length * 977 + kind.charCodeAt(0) + kind.charCodeAt(kind.length - 1));
  const make = (s: number, f: (t: number, i: number) => number): Float32Array => Float32Array.from({ length: Math.round(s * SR) }, (_, i) => f(i / SR, i));
  const burst = (s: number, decay: number): Float32Array => make(s, t => (rnd() * 2 - 1) * Math.exp(-t / decay));
  const tone = (f: number, t: number): number => Math.sin(2 * Math.PI * f * t);
  let x: Float32Array, top = 0.7;
  if (kind === 'beep' || kind === 'go') { const f = kind === 'go' ? 1320 : 880, s = kind === 'go' ? 0.6 : 0.16; x = make(s, t => (tone(f, t) + 0.25 * tone(f * 2, t) + (kind === 'go' ? 0.5 * tone(f * 1.5, t) : 0)) * Math.min(1, (s - t) / 0.08)); top = 0.55; }
  else if (kind === 'thud' || kind === 'crash') {
    const big = kind === 'crash', body = filter(burst(big ? 0.7 : 0.35, big ? 0.12 : 0.05), 'lowpass', big ? 900 : 500, 0.7, false), crunch = filter(burst(body.length / SR, big ? 0.16 : 0.03), 'bandpass', 2400, 0.8, false);
    x = make(body.length / SR, (t, i) => body[i] * 2 + crunch[i] * (big ? 1.2 : 0.35) + tone(big ? 52 : 80, t) * Math.exp(-t / 0.09) + (big ? 0.18 * tone(431, t) * Math.exp(-t / 0.2) + 0.12 * tone(1187, t) * Math.exp(-t / 0.14) : 0)); top = 0.85;
  } else if (kind.startsWith('pop')) { const k = Number(kind[3]), b = filter(burst(0.14, 0.012 + k * 0.004), 'lowpass', 1100 + k * 700, 0.9, false); x = make(0.14, (t, i) => b[i] * 2 + tone(150 - k * 22, t) * Math.exp(-t / 0.022)); }
  else if (kind === 'bark') { const b = filter(burst(0.16, 0.04), 'bandpass', 380, 1.2, false); x = make(0.16, (t, i) => b[i] * 3 + 0.8 * tone(96, t) * Math.exp(-t / 0.045)); }
  else if (kind === 'surge') { const b = filter(burst(0.6, 9), 'bandpass', 1500, 0.8, false); x = make(0.6, (t, i) => (b[i] * 1.6 + 0.2 * tone(500 + 1500 * t, t)) * Math.min(1, t / 0.06) * Math.exp(-t / 0.22) + tone(58, t) * Math.exp(-t / 0.1) * Math.min(1, t / 0.004)); }
  else if (kind === 'release') { const b = filter(burst(0.45, 0.11), 'highpass', 1800, 0.7, false); x = make(0.45, (t, i) => b[i] * Math.min(1, t / 0.008) * (1 + 0.6 * tone(27, t))); top = 0.4; }
  else { const b = filter(burst(0.34, 9), 'bandpass', 950, 0.8, false); x = make(0.34, (t, i) => b[i] * Math.exp(-(((t - 0.13) / 0.055) ** 2))); top = 0.6; }
  const p = peak(x) || 1, fade = Math.round(0.004 * SR); for (let i = 0; i < x.length; i++) x[i] *= (top / p) * Math.min(1, i / 24, (x.length - 1 - i) / fade); // no click at either end
  return x;
};
