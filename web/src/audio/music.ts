/** The music written here: three original loops, synthesised, each a base layer and (on the road) a drive layer that
 *  swells with the pace. Notes wrap round the end of the loop, so there is no seam. Istanbul comes in through the
 *  plucked string, hijaz and nihavend steps and the frame drum; the chase runs in 9/8, counted 2+2+2+3. */
import { SR, filter, level, noise, random } from './synth';

export type Tune = 'menu' | 'rain' | 'chase' | 'neon' | 'sun';
export type Track = Tune | 'raceway'; // raceway is the streamed file
export const TUNES: Tune[] = ['menu', 'rain', 'chase', 'neon', 'sun'];

/** step: seconds per eighth; steps: eighths in a bar; roots: one per bar, semitones from D3. */
const SHEET: Record<Tune, { step: number; steps: number; roots: number[]; scale: number[]; layers: number }> = {
  menu: { step: 60 / 160, steps: 8, roots: [0, 0, 5, 0, 8, 5, 7, 0], scale: [0, 1, 4, 5, 7, 8, 10], layers: 1 },
  rain: { step: 60 / 180, steps: 8, roots: [0, 8, 5, 7, 0, 3, 5, 7], scale: [0, 2, 3, 5, 7, 8, 11], layers: 2 },
  chase: { step: 60 / 360, steps: 9, roots: [0, 0, 1, 0, 5, 5, 1, 0], scale: [0, 1, 4, 5, 7, 8, 10], layers: 2 },
  // Japan's night roads: four on the floor at 120, a minor key, a saw arpeggio over off-beat octave bass
  neon: { step: 60 / 240, steps: 8, roots: [0, 0, 8, 8, 5, 5, 10, 7], scale: [0, 2, 3, 5, 7, 8, 10], layers: 2 },
  // Daylight and sunset: 140, major, a walking bass and handclaps
  sun: { step: 60 / 280, steps: 8, roots: [0, 5, 7, 5, 0, 5, 9, 7], scale: [0, 2, 4, 5, 7, 9, 11], layers: 2 },
};

export const tuneLoop = (tune: Tune, layer: number): Float32Array => {
  const d = SHEET[tune], bar = d.step * d.steps, n = Math.round(bar * d.roots.length * SR), x = new Float32Array(n), rnd = random(tune.length * 91 + layer + 5);
  const hz = (semi: number): number => 146.83 * 2 ** (semi / 12);
  const add = (at: number, len: number, f: (t: number, i: number) => number): void => { const i0 = Math.round(at * SR), m = Math.round(len * SR); for (let i = 0; i < m; i++) x[(i0 + i) % n] += f(i / SR, i) * Math.min(1, (m - i) / 200); };
  /** A scale step (may run past the octave) as semitones. */
  const deg = (k: number): number => d.scale[((k % 7) + 7) % 7] + 12 * Math.floor(k / 7);
  /** Plucked string: a burst of noise going round a delay one period long (Karplus-Strong). */
  const pluck = (at: number, semi: number, g: number, len = 0.9): void => {
    const line = noise(Math.round(SR / hz(semi)), rnd); let low = 0; for (let i = 0; i < line.length; i++) line[i] = low += (line[i] - low) * 0.55;
    add(at, len, (_, i) => { const k = i % line.length, v = line[k]; line[k] = 0.498 * (v + line[(k + 1) % line.length]); return g * v; });
  };
  const bass = (at: number, semi: number, g: number, len: number): void => { const f = hz(semi) / 2; add(at, len, t => g * Math.min(1, t / 0.008) * Math.exp(-t / (len * 0.6)) * (Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(4 * Math.PI * f * t))); };
  const pad = (at: number, semi: number, g: number): void => { for (const s of [0, 7, deg(2)]) for (const detune of [0.997, 1.003]) { const f = hz(semi + s) * detune; add(at, bar * 1.25, t => g * Math.min(1, t / (bar * 0.35), (bar * 1.25 - t) / (bar * 0.4)) * (Math.sin(2 * Math.PI * f * t) + 0.18 * Math.sin(4 * Math.PI * f * t))); } };
  const dum = (at: number, g: number): void => { let p = 0; add(at, 0.3, t => { p += (2 * Math.PI * (52 + 90 * Math.exp(-t / 0.025))) / SR; return g * Math.sin(p) * Math.exp(-t / 0.09) * Math.min(1, t / 0.002); }); };
  const tek = (at: number, g: number, len = 0.09): void => { let was = 0; add(at, len, t => { const v = rnd() * 2 - 1, hi = v - was; was = v; return g * Math.exp(-t / (len / 4)) * (0.5 * hi + 0.4 * Math.sin(2 * Math.PI * 420 * t)) * Math.min(1, t / 0.001); }); };
  /** Saw lead: six harmonics, a quick attack and a falling filter-like brightness. */
  const saw = (at: number, semi: number, g: number, len: number): void => { const f = hz(semi); add(at, len, t => { const env = Math.min(1, t / 0.005) * Math.exp(-t / (len * 0.45)), bright = Math.exp(-t / 0.18); let v = 0; for (let k = 1; k <= 6; k++) v += (Math.sin(2 * Math.PI * k * f * t) / k) * (k === 1 ? 1 : 0.35 + 0.65 * bright); return g * env * v; }); };
  /** Handclap: three quick bursts of noise, then a short tail. */
  const clap = (at: number, g: number): void => { for (const o of [0, 0.011, 0.022]) { let was = 0; add(at + o, o === 0.022 ? 0.16 : 0.012, t => { const v = rnd() * 2 - 1, hi = v - was; was = v; return g * (hi * 0.7 + v * 0.3) * Math.exp(-t / (o === 0.022 ? 0.045 : 0.004)); }); } };
  const hat = (at: number, g: number): void => { let was = 0; add(at, 0.04, t => { const v = rnd() * 2 - 1, hi = v - was; was = v; return g * hi * Math.exp(-t / 0.009); }); };
  d.roots.forEach((root, b) => {
    const t = b * bar, at = (e: number): number => t + e * d.step, k = d.scale.indexOf(root % 12), home = k < 0 ? 4 : k; // the melody's home step over this bar
    if (tune === 'menu') {
      pad(t, root, 0.05); bass(t, root, 0.3, d.step * 4); bass(at(5), root, 0.2, d.step * 3);
      dum(at(0), 0.22); tek(at(1), 0.07); tek(at(3), 0.09); dum(at(4), 0.18); tek(at(6), 0.08); // düyek
      const phrase = [[0, 7], [3, 9], [4, 8], [6, 7]], answer = [[0, 4], [2, 5], [3, 4], [5, 2], [6, 3]];
      for (const [e, s] of b % 2 ? answer : phrase) pluck(at(e), 12 + deg(home + s - 7), 0.28, 1.4);
    } else if (tune === 'neon') {
      if (!layer) {
        for (const e of [0, 2, 4, 6]) dum(at(e), 0.5);
        for (const e of [1, 3, 5, 7]) bass(at(e), root + 12, 0.3, d.step * 0.8);
        if (b % 2 === 0) pad(t, root + 12, 0.03);
      } else {
        clap(at(2), 0.2); clap(at(6), 0.2);
        for (let e = 0; e < 16; e++) hat(at(e / 2), e % 2 ? 0.07 : 0.035);
        const arp = [0, 2, 4, 7, 4, 2, 0, 4];
        for (let e = 0; e < 8; e++) saw(at(e), 12 + deg(home + arp[(e + b) % 8]), 0.07, d.step * 1.6);
      }
    } else if (tune === 'sun') {
      if (!layer) {
        dum(at(0), 0.5); dum(at(3), 0.3); dum(at(4), 0.45);
        for (let e = 0; e < 8; e++) bass(at(e), root + [0, 0, 7, 0, 12, 7, 5, 4][e], e % 2 ? 0.2 : 0.3, d.step * 0.85);
      } else {
        clap(at(2), 0.22); clap(at(6), 0.22);
        for (let e = 0; e < 16; e++) hat(at(e / 2), e % 4 === 2 ? 0.08 : 0.04);
        const tune8 = b % 2 ? [4, 2, 4, 5, 4, 2, 1, 2] : [0, 2, 4, 7, 6, 4, 2, 4];
        tune8.forEach((s, e) => { if (e % 2 === 0 || b % 4 > 1) pluck(at(e), 12 + deg(home + s), 0.24, 0.6); });
      }
    } else if (tune === 'rain') {
      if (!layer) {
        pad(t, root, 0.06); bass(t, root, 0.34, d.step * 6); bass(at(7), root, 0.18, d.step);
        for (const [e, s] of b % 2 ? [[1, 4], [4, 6], [5, 4]] : [[0, 7], [3, 9], [6, 8]]) { pluck(at(e), 12 + deg(home + s - 7), 0.2, 1.8); pluck(at(e) + d.step * 1.5, 12 + deg(home + s - 7), 0.06, 1.2); } // the second is its echo off wet stone
      } else {
        dum(at(0), 0.5); dum(at(3), 0.28); tek(at(4), 0.26, 0.16); dum(at(5), 0.2);
        for (let e = 0; e < 16; e++) hat(at(e / 2), e % 4 === 2 ? 0.09 : 0.04);
        for (let e = 0; e < 8; e++) pluck(at(e), deg(home + [0, 2, 4, 2, 5, 4, 2, 1][e]), 0.12, 0.3);
      }
    } else if (!layer) {
      for (let e = 0; e < 9; e++) bass(at(e), root + (e % 2 && e > 5 ? 12 : 0), e === 0 || e === 2 || e === 4 || e === 6 ? 0.4 : 0.22, d.step * 0.9);
      for (const e of [0, 2, 4, 6]) dum(at(e), e ? 0.34 : 0.5);
      if (b % 2 === 0) pad(t, root, 0.035);
    } else {
      for (const e of [1, 3, 5, 7, 8]) tek(at(e), e === 8 ? 0.18 : 0.26);
      for (let e = 0; e < 18; e++) hat(at(e / 2), 0.05);
      (b % 2 ? [4, 5, 4, 2, 1, 2, 0, 1, 0] : [7, 6, 7, 8, 7, 5, 4, 5, 4]).forEach((s, e) => pluck(at(e), 12 + deg(home + s - 7), 0.24, 0.5));
    }
  });
  filter(x, 'highpass', 35); filter(x, 'lowpass', 7000);
  return level(x, tune === 'menu' ? 0.22 : 0.14); // the menu has nothing else to sit under
};

export const layers = (t: Tune): number => SHEET[t].layers;
type Playing = { out: GainNode; drive?: GainNode; src: AudioBufferSourceNode[] };
/** Plays one tune at a time and cross-fades to the next. At most two voices, four during a fade. */
export class Music {
  private made = new Map<Tune, AudioBuffer[]>(); private parts = new Map<Tune, AudioBuffer[]>(); private live = new Map<Tune, Playing>();
  constructor(private readonly c: BaseAudioContext, private readonly to: AudioNode) {}
  /** A tune can be played once all its layers have arrived. */
  add(t: Tune, layer: number, buf: AudioBuffer): void { const b = this.parts.get(t) ?? []; b[layer] = buf; this.parts.set(t, b); if (b.filter(Boolean).length === layers(t)) this.made.set(t, b); }
  /** heat 0 to 1: how much of the drive layer is heard. */
  set(want: Tune | undefined, heat = 0): void {
    const now = this.c.currentTime;
    for (const [k, p] of this.live) if (k !== want) { p.out.gain.setTargetAtTime(0, now, 0.3); for (const s of p.src) s.stop(now + 1.8); this.live.delete(k); }
    if (!want) return; let p = this.live.get(want);
    if (!p) {
      const b = this.made.get(want); if (!b) return;
      const out = this.c.createGain(); out.gain.value = 0; out.gain.setTargetAtTime(1, now, 0.4); out.connect(this.to);
      p = { out, src: [] };
      b.forEach((buf, i) => { const s = this.c.createBufferSource(); s.buffer = buf; s.loop = true; if (i) { p!.drive = this.c.createGain(); p!.drive.gain.value = 0; p!.drive.connect(out); s.connect(p!.drive); } else s.connect(out); s.start(now); p!.src.push(s); });
      p.src[0].onended = () => out.disconnect(); this.live.set(want, p);
    }
    p.drive?.gain.setTargetAtTime(heat, now, 0.35);
  }
}
