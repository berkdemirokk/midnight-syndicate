/** Every sound but the music is made here, as plain sample arrays: nothing to download or decode, and tests can read them.
 *  Loops are periodic by construction (whole engine cycles, filters run round the loop), so they have no seam. */
export const SR = 32000;
export type Engine = 'v6' | 'v8' | 'v12' | 'f6' | 'v8f' | 'v12r' | 'i6t' | 'v8b' | 'i5t' | 'v12g' | 'f6m' | 'v12c' | 'f4a' | 'v8h' | 'i4c';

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
  /** Header of each firing in turn: extra length in seconds and strength. Unequal runners are what makes a five warble. */
  runner?: number[]; lift?: number[];
  feedback?: number; ring?: number; // pipe reflection (0.55); a short metallic resonance, Hz
  turbo?: boolean;
  intake: [number, number]; // airbox resonance, Hz, and how loud it is beside the others
  pops: [number, number]; bark: [number, number]; // overrun: how many and how loud; gear change: loudness and pitch
}
export const ENGINES: Record<Engine, Design> = {
  // 60 degree V6, firing every 120: third order leads, each bank adds a soft 1.5th order.
  v6: { idle: 900, red: 7600, banks: 'ABABAB', pipe: [0.0024, 0.00248], level: [1, 0.9], lag: 0.00022, header: 0.00025, uneven: 0, width: 0.42, drive: 1.6, bright: 5200, rough: 0.14,
    body: [[210, 1.2, 3], [520, 1.6, 4], [1700, 2, 3]], intake: [520, 1], pops: [4, 0.34], bark: [0.28, 1.1] },
  // Cross-plane V8, firing every 90, but each bank gets 90-180-270 gaps: half orders, the burble.
  v8: { idle: 750, red: 7000, banks: 'ABABBABA', pipe: [0.0041, 0.0049], level: [1, 0.84], lag: 0.0008, header: 0.0008, uneven: 0.22, width: 0.6, drive: 2.3, bright: 3600, rough: 0.2,
    body: [[95, 1.4, 3], [420, 1.1, 6], [1150, 2, 2]], intake: [250, 1.2], pops: [7, 0.34], bark: [0.28, 0.85] },
  // V12, two even straight sixes: sixth order leads, clean and high.
  v12: { idle: 1000, red: 9200, banks: 'ABABABABABAB', pipe: [0.0015, 0.00153], level: [1, 0.95], lag: 0.00007, header: 0.00008, uneven: 0, width: 0.5, drive: 1.3, bright: 8200, rough: 0.08,
    body: [[650, 1.4, 2], [1500, 1.8, 3], [3200, 2.2, 5]], intake: [1400, 0.8], pops: [3, 0.16], bark: [0.14, 1.5] },
  // Flat six: opposed banks with long, unlike pipes and a strong reflection, hollow, with a metal edge as it climbs.
  f6: { idle: 950, red: 8800, banks: 'ABABAB', pipe: [0.00155, 0.00162], level: [1, 0.93], lag: 0.0002, header: 0.0004, uneven: 0, width: 0.34, drive: 1.9, bright: 7600, rough: 0.12, feedback: 0.72, ring: 1180,
    body: [[330, 1.6, 4], [1150, 3.5, 6], [2700, 3, 5]], intake: [640, 0.4], pops: [5, 0.3], bark: [0.24, 1.35] },
  // Flat-plane V8: every bank fires evenly, so no burble at all, only second and fourth order, screaming.
  v8f: { idle: 1100, red: 9000, banks: 'ABABABAB', pipe: [0.0017, 0.00174], level: [1, 0.86], lag: 0.00012, header: 0.0001, uneven: 0, width: 0.3, drive: 2.6, bright: 9500, rough: 0.12,
    body: [[240, 1.2, -4], [1400, 1.6, 5], [2900, 2, 7]], intake: [1100, 1.3], pops: [6, 0.34], bark: [0.3, 1.6] },
  // The other V12: longer pipes, harder driven and less even, so it growls low and tears at the top.
  v12r: { idle: 900, red: 8600, banks: 'ABABABABABAB', pipe: [0.0034, 0.00352], level: [1, 0.88], lag: 0.00018, header: 0.0003, uneven: 0, width: 0.72, drive: 3, bright: 5600, rough: 0.24,
    body: [[170, 1.2, 5], [620, 1.4, 4], [2100, 2, 3]], intake: [420, 1], pops: [6, 0.32], bark: [0.3, 1.15] },
  // Straight six with a turbo: one evenly fed pipe, very smooth, the turbine takes the edge off.
  i6t: { idle: 800, red: 7200, banks: 'AAAAAA', pipe: [0.0029, 0.0029], level: [1, 1], lag: 0, header: 0.00006, uneven: 0, width: 0.7, drive: 1.05, bright: 3400, rough: 0.07, turbo: true,
    body: [[160, 1, 3], [480, 1.4, 4], [1300, 2, -2]], intake: [300, 0.5], pops: [2, 0.22], bark: [0.18, 1.0] },
  // The big cross-plane V8: longer, slower and bassier than the hypercar's.
  v8b: { idle: 620, red: 6600, banks: 'ABABBABA', pipe: [0.0062, 0.0071], level: [1, 0.82], lag: 0.0012, header: 0.001, uneven: 0.26, width: 0.85, drive: 2.5, bright: 2500, rough: 0.2,
    body: [[68, 1.3, 6], [190, 1.3, 5], [850, 2, 1]], intake: [170, 1.2], pops: [8, 0.4], bark: [0.34, 0.7] },
  // The grand tourer's V12: two even sixes through long, equal pipes, deeper and rounder than the high-revving one, never raw.
  v12g: { idle: 760, red: 7200, banks: 'ABABABABABAB', pipe: [0.0026, 0.00268], level: [1, 0.93], lag: 0.0001, header: 0.00014, uneven: 0, width: 0.6, drive: 1.7, bright: 4400, rough: 0.1,
    body: [[120, 1.3, 4], [460, 1.4, 4], [1650, 2, 3]], intake: [340, 0.7], pops: [4, 0.24], bark: [0.2, 1.05] },
  // The sixties V12: small cylinders on six carburettors, thin open pipes: rough and hoarse low down, a hard ripping sound at the top.
  v12c: { idle: 1050, red: 7800, banks: 'ABABABABABAB', pipe: [0.0021, 0.00222], level: [1, 0.9], lag: 0.00022, header: 0.00036, uneven: 0.08, width: 0.5, drive: 2.6, bright: 6000, rough: 0.28,
    body: [[210, 1.2, 4], [780, 1.8, 5], [2600, 2.2, 4]], intake: [1800, 1.5], pops: [9, 0.36], bark: [0.3, 1.3] },
  // The mid-engined flat six: no turbo, pipes a little longer and less alike than the rear-engined one's, the intake right behind the
  // seats: a rounder, rasping wail that climbs to a high red line, less metallic ring.
  f6m: { idle: 1000, red: 9000, banks: 'ABABAB', pipe: [0.0019, 0.002], level: [1, 0.9], lag: 0.00025, header: 0.0005, uneven: 0, width: 0.4, drive: 2.1, bright: 6800, rough: 0.11, feedback: 0.6, ring: 1520,
    body: [[280, 1.4, 4], [900, 2.6, 5], [3300, 2.4, 6]], intake: [1250, 1.7], pops: [4, 0.28], bark: [0.22, 1.45] },
  // Air-cooled flat four of the fifties: two banks firing in pairs through short unequal pipes, dry, raspy and busy, fins ringing.
  f4a: { idle: 950, red: 7200, banks: 'AABB', pipe: [0.0036, 0.0042], level: [1, 0.84], lag: 0.0007, header: 0.0009, uneven: 0.14, width: 0.42, drive: 2.5, bright: 4300, rough: 0.27,
    body: [[150, 1.3, 4], [560, 1.9, 6], [1900, 2.6, 4]], intake: [380, 1.6], pops: [8, 0.33], bark: [0.27, 0.92] },
  // Flat-plane V8 with turbos and an electric motor beside it: even firing like the racing one, but lower, fuller and smoothed by the turbines.
  v8h: { idle: 900, red: 8500, banks: 'ABABABAB', pipe: [0.0025, 0.00256], level: [1, 0.9], lag: 0.0001, header: 0.00012, uneven: 0, width: 0.55, drive: 1.9, bright: 5600, rough: 0.1, turbo: true,
    body: [[190, 1.2, 4], [800, 1.6, 5], [2400, 2, 3]], intake: [760, 0.6], pops: [5, 0.3], bark: [0.3, 1.25] },
  // The family saloon's carburetted straight four: one pipe, even pulses on second order, a cheap cast manifold that blurs them a little,
  // the airbox gulping under the bonnet and a thin panel drone in the cabin. Low red line, no drama: busy and honest.
  i4c: { idle: 850, red: 6200, banks: 'AAAA', pipe: [0.0033, 0.0033], level: [1, 1], lag: 0, header: 0.0004, uneven: 0, width: 0.52, drive: 1.7, bright: 3500, rough: 0.2,
    body: [[130, 1.3, 4], [410, 1.7, 5], [1450, 2.2, 2]], intake: [460, 1.4], pops: [2, 0.2], bark: [0.18, 0.9] },
  // Straight five, firing 1-2-4-5-3: even beats at order 2.5, but each runner is a different length, so half orders throb under it.
  i5t: { idle: 850, red: 7400, banks: 'AAAAA', pipe: [0.0026, 0.0026], level: [1, 1], lag: 0, header: 0.0001, uneven: 0, width: 0.5, drive: 1.9, bright: 4800, rough: 0.13, turbo: true,
    runner: [0.0011, 0.00055, 0.00055, 0.0011, 0], lift: [0.78, 1, 1.1, 0.84, 1.22], body: [[260, 1.2, 5], [620, 1.8, 4], [1900, 2.2, 3]], intake: [880, 0.6], pops: [5, 0.36], bark: [0.3, 1.2] },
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
export const level = (x: Float32Array, to: number, top = 0.8): Float32Array => { const k = to / (rms(x) || 1); for (let i = 0; i < x.length; i++) x[i] = top * Math.tanh((x[i] * k) / top); return x; };
export const noise = (n: number, rnd: () => number): Float32Array => Float32Array.from({ length: n }, () => rnd() * 2 - 1);

export interface EngineLoop { data: Float32Array; rpm: number; }
/** One engine at one speed, on or off the throttle. */
export const engineLoop = (engine: Engine, band: number, on: boolean): EngineLoop => {
  const d = ENGINES[engine], want = bandRpm(engine, band);
  // Long enough that the ear does not find the repeat.
  const cycles = Math.max(12, Math.round((1.5 * want) / 120)), n = Math.round((cycles * 120 * SR) / want), rpm = (cycles * 120 * SR) / n;
  const rnd = random(1000 * engine.length + band * 7 + (on ? 1 : 2)), cyl = d.banks.length, gap = n / cycles / cyl, idle = 1 - Math.min(1, band / 2.5);
  const own = Array.from({ length: cyl }, (_, k) => [(1 + (rnd() - 0.5) * (d.runner ? 0.04 : 0.16)) * (d.lift?.[k] ?? 1), (rnd() * d.header + (d.runner?.[k] ?? 0)) * SR]); // each cylinder's strength and pipe
  const bank = [new Float32Array(n), new Float32Array(n)], grit = new Float32Array(n), jitter = (on ? 0.07 : 0.3) + idle * 0.16;
  const len = Math.max(6, Math.round(gap * d.width * (on ? 1 : 1.5))), tau = len / 5;
  // No two turns of a real engine are alike: the charge wanders slowly round the loop and jumps a little every cycle.
  const phase = [rnd() * 7, rnd() * 7], wander = (c: number, k: number): number => { const t = (2 * Math.PI * c) / cycles; return 1 + 0.05 * Math.sin(3 * t + phase[0] + k) + 0.04 * Math.sin(7 * t + phase[1] + 2 * k) + (rnd() - 0.5) * (on ? 0.1 : 0.2); };
  const gulp = new Float32Array(n); // the intake draws half a cycle away from the bang
  for (let c = 0; c < cycles; c++) for (let k = 0; k < cyl; k++) {
    const b = d.banks[k] === 'A' ? 0 : 1; let prev = 1; while (d.banks[(k - prev + cyl) % cyl] !== d.banks[k]) prev++; // gap since this bank last fired
    // Off the throttle some charges barely light and a few light late in the pipe.
    const miss = !on && rnd() < 0.09 ? 0.3 : 1, crack = !on && band > 3 && rnd() < 0.003 * d.pops[0] ? 2.4 : 1;
    const amp = miss * crack * wander(c, k) * own[k][0] * (1 + (rnd() - 0.5) * 2 * jitter) * (1 + d.uneven * Math.max(-1, Math.min(1, prev - 2))) * d.level[b];
    const at = c * cyl * gap + k * gap + own[k][1] + b * d.lag * SR + (rnd() - 0.5) * gap * (0.02 + idle * 0.05), i0 = Math.floor(at), frac = at - i0;
    for (let j = 0; j < len * 2; j++) {
      const t = (j - frac) / tau; if (t < 0) continue; const e = t * Math.exp(1 - t), i = (((i0 + j) % n) + n) % n;
      bank[b][i] += amp * e; grit[i] += amp * e * (rnd() * 2 - 1); gulp[(i + Math.round(n / cycles / 2)) % n] += amp * e;
    }
  }
  const out = new Float32Array(n);
  bank.forEach((x, b) => { // the pipe: a pulse comes back inverted from its open end
    const D = Math.round(d.pipe[b] * SR), y = new Float32Array(n);
    for (let lap = 0; lap < 4; lap++) for (let i = 0; i < n; i++) y[i] = x[i] - (d.feedback ?? 0.55) * y[(i - D + n * 8) % n];
    for (let i = 0; i < n; i++) out[i] += y[i];
  });
  if (d.ring) { const D = Math.round(SR / d.ring), y = new Float32Array(n); for (let lap = 0; lap < 4; lap++) for (let i = 0; i < n; i++) y[i] = out[i] + 0.55 * y[(i - D + n * 8) % n]; out.set(y); }
  filter(out, 'highpass', 28);
  const k = 1 / (rms(out) || 1), drive = d.drive * (on ? 1 : 0.6); for (let i = 0; i < n; i++) out[i] = Math.tanh((out[i] * k * drive) / 2 + (on ? 0.12 : 0));
  filter(out, 'highpass', 28); filter(out, 'lowpass', d.bright * (on ? 0.6 + (0.4 * band) / (BANDS - 1) : 0.32));
  filter(grit, 'bandpass', on ? 1500 : 800, 0.6);
  const g = (d.rough * (on ? 1 : 2.2) * rms(out)) / (rms(grit) || 1); for (let i = 0; i < n; i++) out[i] += grit[i] * g;
  // Intake: under load the airbox honks at each draw and roars with it, more the higher it revs; shut, it is nearly silent.
  if (on) {
    const [f, much] = d.intake, mean = gulp.reduce((s, v) => s + v, 0) / n, honk = filter(gulp.map(v => v - mean), 'bandpass', f, 3);
    const roar = filter(noise(n, rnd), 'bandpass', f * 2.2, 0.9); for (let i = 0; i < n; i++) roar[i] *= gulp[i];
    const lift = much * (0.1 + (0.22 * band) / (BANDS - 1)), kh = (lift * rms(out)) / (rms(honk) || 1), kr = (lift * rms(out)) / (rms(roar) || 1);
    for (let i = 0; i < n; i++) out[i] += honk[i] * kh + roar[i] * kr;
  }
  return { data: level(out, on ? 0.2 : 0.11, 0.7), rpm };
};

export type Noise = 'road' | 'wind' | 'hiss' | 'scrub' | 'squeal' | 'scrape' | 'nitro' | 'turbo' | 'water' | 'street' | 'room' | 'rain' | 'spray' | 'crowd';
const SECONDS: Record<Noise, number> = { road: 2, wind: 3, hiss: 2, scrub: 1.5, squeal: 2, scrape: 1.5, nitro: 1.5, turbo: 1, water: 6, street: 6, room: 3, rain: 3, spray: 2, crowd: 5 };
export const noiseLoop = (kind: Noise): Float32Array => {
  const n = SECONDS[kind] * SR, rnd = random(kind.length * 131 + kind.charCodeAt(0)), x = noise(n, rnd);
  /** Slow swell with a whole number of turns per loop. */
  const swell = (i: number, turns: number, phase = 0): number => Math.sin((2 * Math.PI * turns * i) / n + phase);
  const add = (from: Float32Array, k: number): void => { const g = k / (rms(from) || 1); for (let i = 0; i < n; i++) x[i] += from[i] * g; };
  const scale = (): void => { const g = 1 / (rms(x) || 1); for (let i = 0; i < n; i++) x[i] *= g; };
  if (kind === 'road') { filter(x, 'lowpass', 420); filter(x, 'highpass', 45); scale(); add(filter(noise(n, rnd), 'bandpass', 900, 0.8), 0.25); }
  if (kind === 'wind') { filter(x, 'bandpass', 520, 0.35); for (let i = 0; i < n; i++) x[i] *= 1 + 0.22 * swell(i, 5) + 0.14 * swell(i, 13, 2); scale(); const buffet = filter(noise(n, rnd), 'lowpass', 140); for (let i = 0; i < n; i++) buffet[i] *= 0.6 + 0.4 * swell(i, 23) * swell(i, 9, 1); add(buffet, 0.6); }
  if (kind === 'hiss') { filter(x, 'highpass', 2600); filter(x, 'lowpass', 9000); for (let i = 0; i < n; i++) if (rnd() < 0.004) x[i] += (rnd() - 0.5) * 2.5; } // spray and drops
  if (kind === 'scrub') { filter(x, 'bandpass', 620, 1.1); for (let i = 0; i < n; i++) x[i] *= 1 + 0.45 * swell(i, 41) * swell(i, 7, 1); }
  if (kind === 'squeal') { // rubber sticking and letting go: noise ringing narrowly at a few pitches, so no tone is ever clean
    filter(x, 'bandpass', 1900, 1.5); scale(); for (let i = 0; i < n; i++) x[i] *= 0.3;
    for (const [f, a, turns] of [[780, 1.5, 9], [1010, 0.9, 13], [1570, 0.6, 17], [2350, 0.25, 23]]) { const y = filter(noise(n, rnd), 'bandpass', f, 28); for (let i = 0; i < n; i++) y[i] *= 1 + 0.5 * swell(i, turns * 2) * swell(i, turns, 1); add(y, a); }
  }
  if (kind === 'scrape') { const hit = Float32Array.from({ length: n }, () => (rnd() < 0.006 ? (rnd() - 0.5) * 30 : 0)); filter(x, 'bandpass', 3400, 1.4); scale(); add(filter(hit, 'bandpass', 2100, 14), 1.1); add(filter(noise(n, rnd), 'bandpass', 260, 2), 0.7); for (let i = 0; i < n; i++) x[i] *= 1 + 0.35 * swell(i, 29) * swell(i, 11, 2); }
  if (kind === 'nitro') { // a deep shove: burning roar low down, a little gas hiss on top
    filter(x, 'lowpass', 240); filter(x, 'highpass', 35); scale(); for (let i = 0; i < n; i++) x[i] *= 1 + 0.3 * swell(i, 41) * swell(i, 17, 1); add(filter(noise(n, rnd), 'bandpass', 620, 0.8), 0.45); add(filter(noise(n, rnd), 'bandpass', 3000, 0.7), 0.12); const a = Math.round((55 * n) / SR); for (let i = 0; i < n; i++) x[i] += 0.7 * Math.sin((2 * Math.PI * a * i) / n + 2 * swell(i, 11)); }
  if (kind === 'turbo') { filter(x, 'bandpass', 3600, 1.2); scale(); const a = Math.round((2400 * n) / SR); add(filter(noise(n, rnd), 'bandpass', 2400, 30), 1.3); add(filter(noise(n, rnd), 'bandpass', 4800, 30), 0.35); for (let i = 0; i < n; i++) x[i] += 0.35 * Math.sin((2 * Math.PI * a * i) / n + 1.5 * swell(i, 9)); } // induction air round a breathy whistle
  if (kind === 'water') { filter(x, 'lowpass', 520); scale(); for (let i = 0; i < n; i++) x[i] *= 0.55 + 0.45 * swell(i, 2) * swell(i, 3, 1); const lap = filter(noise(n, rnd), 'bandpass', 1400, 0.9); for (let i = 0; i < n; i++) lap[i] *= Math.max(0, swell(i, 4, 2)) ** 6 + Math.max(0, swell(i, 5)) ** 10; add(lap, 0.5); }
  if (kind === 'street') { filter(x, 'lowpass', 260); scale(); for (let i = 0; i < n; i++) x[i] *= 0.8 + 0.2 * swell(i, 2); const far = filter(noise(n, rnd), 'bandpass', 700, 0.7); for (let i = 0; i < n; i++) far[i] *= Math.max(0, swell(i, 1, 3)) ** 3; add(far, 0.7); add(filter(noise(n, rnd), 'bandpass', 100, 18), 0.35); }
  if (kind === 'room') { filter(x, 'lowpass', 180); scale(); const hum = Math.round((100 * n) / SR); for (let i = 0; i < n; i++) x[i] += 0.5 * Math.sin((2 * Math.PI * hum * i) / n) + 0.15 * Math.sin((4 * Math.PI * hum * i) / n + 1); add(filter(noise(n, rnd), 'bandpass', 2200, 0.5), 0.14); }
  if (kind === 'rain') { // on the roof and the road: a soft bed and thousands of separate drops
    filter(x, 'highpass', 900); filter(x, 'lowpass', 6500); scale(); for (let i = 0; i < n; i++) x[i] *= 0.5 * (1 + 0.15 * swell(i, 2));
    const drops = new Float32Array(n); for (let g = 0; g < 900; g++) { const at = Math.floor(rnd() * n), a = rnd() ** 3 * 9, f = 1800 + rnd() * 3500; for (let i = 0; i < 160; i++) drops[(at + i) % n] += a * Math.exp(-i / 28) * Math.sin((2 * Math.PI * f * i) / SR); }
    add(drops, 0.8);
  }
  if (kind === 'spray') { filter(x, 'bandpass', 2900, 0.55); scale(); for (let i = 0; i < n; i++) x[i] *= 1 + 0.25 * swell(i, 17) * swell(i, 5, 1); add(filter(noise(n, rnd), 'lowpass', 300), 0.3); } // water thrown up by the tyres
  if (kind === 'crowd') { // many throats at once: bands where voices sit, swelling apart, with a few whistles and claps
    filter(x, 'bandpass', 520, 0.9); scale(); for (let i = 0; i < n; i++) x[i] *= 0.6 + 0.4 * swell(i, 3) * swell(i, 7, 2);
    const high = filter(noise(n, rnd), 'bandpass', 1350, 1.6); for (let i = 0; i < n; i++) high[i] *= Math.max(0, swell(i, 4, 1)) ** 2 + 0.3; add(high, 0.7);
    const claps = new Float32Array(n); for (let g = 0; g < 130; g++) { const at = Math.floor(rnd() * n), a = rnd() * 7; for (let i = 0; i < 200; i++) claps[(at + i) % n] += a * (rnd() - 0.5) * Math.exp(-i / 40); } add(claps, 0.35);
    for (const [from, f] of [[0.9, 2300], [3.1, 2700]]) for (let i = 0; i < 0.4 * SR; i++) x[Math.floor(from * SR) + i] += 0.6 * Math.sin((Math.PI * i) / (0.4 * SR)) * Math.sin((2 * Math.PI * (f + 500 * Math.sin((Math.PI * i) / (0.4 * SR))) * i) / SR);
  }
  return level(x, 0.2);
};

export type Hit = 'beep' | 'go' | 'thud' | 'crash' | 'pop1' | 'pop2' | 'pop3' | 'bark' | 'wastegate' | 'surge' | 'release' | 'whoosh' | 'land' | 'smash1' | 'smash2' | 'smash3';
export const HITS: Hit[] = ['beep', 'go', 'thud', 'crash', 'pop1', 'pop2', 'pop3', 'bark', 'wastegate', 'surge', 'release', 'whoosh', 'land', 'smash1', 'smash2', 'smash3'];
export const hitSound = (kind: Hit): Float32Array => {
  const rnd = random(kind.length * 977 + kind.charCodeAt(0) + kind.charCodeAt(kind.length - 1));
  const make = (s: number, f: (t: number, i: number) => number): Float32Array => Float32Array.from({ length: Math.round(s * SR) }, (_, i) => f(i / SR, i));
  const burst = (s: number, decay: number): Float32Array => make(s, t => (rnd() * 2 - 1) * Math.exp(-t / decay));
  const tone = (f: number, t: number): number => Math.sin(2 * Math.PI * f * t);
  let x: Float32Array, top = 0.7;
  if (kind === 'beep' || kind === 'go') { const f = kind === 'go' ? 1320 : 880, s = kind === 'go' ? 0.6 : 0.16; x = make(s, t => (tone(f, t) + 0.25 * tone(f * 2, t) + (kind === 'go' ? 0.5 * tone(f * 1.5, t) : 0)) * Math.min(1, (s - t) / 0.08)); top = 0.55; }
  else if (kind === 'thud' || kind === 'crash') {
    const big = kind === 'crash', body = filter(burst(big ? 0.7 : 0.35, big ? 0.12 : 0.05), 'lowpass', big ? 900 : 500, 0.7, false), crunch = filter(burst(body.length / SR, big ? 0.16 : 0.03), 'bandpass', 2400, 0.8, false);
    x = make(body.length / SR, (t, i) => body[i] * 2 + crunch[i] * (big ? 1.2 : 0.35) + tone(big ? 52 : 80, t) * Math.exp(-t / 0.09) + (big ? 0.18 * tone(431, t) * Math.exp(-t / 0.2) + 0.12 * tone(1187, t) * Math.exp(-t / 0.14) : 0.2 * tone(236, t) * Math.exp(-t / 0.07))); top = 0.85;
    if (big) for (let g = 0; g < 26; g++) { const at = Math.floor((0.06 + rnd() ** 1.6 * 0.55) * SR), f = 1500 + rnd() * 4200, a = 0.5 * rnd() * (1 - at / x.length); for (let i = 0; i < 260 && at + i < x.length; i++) x[at + i] += a * Math.exp(-i / 45) * tone(f, i / SR); } // debris: bits of lamp and trim coming down
  } else if (kind.startsWith('pop')) { const k = Number(kind[3]), b = filter(burst(0.14, 0.012 + k * 0.004), 'lowpass', 1100 + k * 700, 0.9, false); x = make(0.14, (t, i) => b[i] * 2 + tone(150 - k * 22, t) * Math.exp(-t / 0.022)); }
  else if (kind === 'bark') { const b = filter(burst(0.16, 0.04), 'bandpass', 380, 1.2, false); x = make(0.16, (t, i) => b[i] * 3 + 0.8 * tone(96, t) * Math.exp(-t / 0.045)); }
  else if (kind === 'wastegate') { const b = filter(burst(0.5, 0.16), 'bandpass', 2600, 1.1, false); let ph = 0; x = make(0.5, (t, i) => { ph += (2 * Math.PI * (24 - 22 * t)) / SR; return b[i] * Math.min(1, t / 0.01) * (0.35 + Math.max(0, Math.sin(ph)) ** 2); }); top = 0.5; } // the flutter slows as pressure falls
  else if (kind === 'surge') { const b = filter(burst(0.6, 9), 'bandpass', 1500, 0.8, false); x = make(0.6, (t, i) => b[i] * Math.min(1, t / 0.06) * Math.exp(-t / 0.2) + 1.3 * tone(62 - 30 * t, t) * Math.exp(-t / 0.22) * Math.min(1, t / 0.004)); }
  else if (kind === 'release') { const b = filter(burst(0.45, 0.11), 'highpass', 1800, 0.7, false); x = make(0.45, (t, i) => b[i] * Math.min(1, t / 0.008) * (1 + 0.6 * tone(27, t))); top = 0.4; }
  else if (kind === 'land') { // the springs take the weight: a deep thump, the tyres slapping, the body creaking after it
    const slap = filter(burst(0.45, 0.035), 'lowpass', 1400, 0.7, false), creak = filter(burst(0.45, 0.12), 'bandpass', 320, 6, false); let ph = 0;
    x = make(0.45, (t, i) => { ph += (2 * Math.PI * (38 + 55 * Math.exp(-t / 0.04))) / SR; return Math.sin(ph) * Math.exp(-t / 0.11) + slap[i] * 1.3 + creak[i] * 1.6 * Math.min(1, t / 0.05); }); top = 0.85; }
  else if (kind.startsWith('smash')) { // hollow plastic knocks and splitting wood, each of the three its own mix
    const k = Number(kind[5]), snap = filter(burst(0.55, 0.02 + 0.008 * k), 'highpass', 900, 0.7, false); x = make(0.55, (_, i) => snap[i] * 1.4);
    for (let g = 0; g < 7 + 2 * k; g++) {
      const at = Math.floor(g ? rnd() ** 1.5 * 0.34 * SR : 0), wood = rnd() < [0.5, 0.25, 0.75][k - 1], f = wood ? 420 + rnd() * 900 : 150 + rnd() * 380, a = (g ? 0.3 + 0.5 * rnd() : 1) * (1 - at / x.length), tau = (wood ? 0.018 : 0.04) * SR;
      for (let i = 0; i < 5 * tau && at + i < x.length; i++) x[at + i] += a * Math.exp(-i / tau) * (tone(f, i / SR) + 0.6 * tone(f * (wood ? 2.76 : 1.58), i / SR) + (i < 90 ? rnd() - 0.5 : 0));
    }
    top = 0.75; }
  else { const b = filter(burst(0.34, 9), 'bandpass', 950, 0.8, false); x = make(0.34, (t, i) => b[i] * Math.exp(-(((t - 0.13) / 0.055) ** 2))); top = 0.6; }
  const p = peak(x) || 1, fade = Math.round(0.004 * SR); for (let i = 0; i < x.length; i++) x[i] *= (top / p) * Math.min(1, i / 24, (x.length - 1 - i) / fade); // no click at either end
  return x;
};
