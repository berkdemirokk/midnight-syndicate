/** Interface and race-moment sounds: one family of soft struck notes, written here as [semitones from A4, start s, length s, strength].
 *  Plain sample arrays like synth.ts, so tests can read them. */
import { SR, peak } from './synth';
type Note = [semi: number, at: number, len: number, gain?: number];
/** buzz: odd harmonics, for "no" and the arrest; top: peak level, which is the cue's place in the mix. */
interface Cue { notes: Note[]; top: number; buzz?: boolean }
export const CUES = {
  tap: { top: 0.16, notes: [[12, 0, 0.07]] },
  back: { top: 0.18, notes: [[7, 0, 0.06], [0, 0.045, 0.09]] },
  seg: { top: 0.14, notes: [[19, 0, 0.05]] },
  car: { top: 0.22, notes: [[0, 0, 0.09], [7, 0.06, 0.16]] },
  no: { top: 0.2, buzz: true, notes: [[-17, 0, 0.08], [-17, 0.11, 0.13]] },
  buy: { top: 0.36, notes: [[0, 0, 0.2], [4, 0.07, 0.2], [7, 0.14, 0.45]] },
  upgrade: { top: 0.36, notes: [[-5, 0, 0.09], [0, 0.05, 0.09], [7, 0.1, 0.12], [12, 0.16, 0.4]] },
  unlock: { top: 0.55, notes: [[0, 0, 0.3], [4, 0.1, 0.3], [7, 0.2, 0.3], [12, 0.32, 0.9], [16, 0.42, 0.9], [19, 0.52, 0.9]] },
  up: { top: 0.4, notes: [[7, 0, 0.1], [12, 0.08, 0.24]] },
  down: { top: 0.4, notes: [[1, 0, 0.1], [-4, 0.08, 0.26]] },
  lastlap: { top: 0.55, notes: [[12, 0, 0.12], [12, 0.15, 0.12], [17, 0.3, 0.5]] },
  finish: { top: 0.55, notes: [[-12, 0, 0.7], [0, 0, 0.6], [7, 0.02, 0.6], [12, 0.04, 0.6]] },
  win: { top: 0.7, notes: [[-12, 0, 1.4, 0.7], [0, 0, 0.3], [4, 0.13, 0.3], [7, 0.26, 0.3], [12, 0.39, 1.3], [16, 0.39, 1.3], [19, 0.55, 1.2], [24, 0.7, 1]] },
  loss: { top: 0.6, notes: [[-9, 0, 0.45], [-11, 0.34, 0.45], [-12, 0.68, 1.3], [-24, 0.68, 1.4, 0.8], [-21, 0.7, 1.3, 0.6]] },
  busted: { top: 0.6, buzz: true, notes: [[-18, 0, 0.3], [-24, 0, 0.3], [-19, 0.34, 1.1], [-25, 0.34, 1.1]] },
  escaped: { top: 0.65, notes: [[-12, 0, 0.12], [-11, 0.07, 0.12], [-8, 0.14, 0.12], [-7, 0.21, 0.12], [-5, 0.28, 0.12], [-4, 0.35, 0.12], [0, 0.42, 0.9], [4, 0.42, 0.9], [7, 0.5, 0.9], [12, 0.58, 0.8]] },
  best: { top: 0.5, notes: [[12, 0, 0.15], [19, 0.09, 0.15], [24, 0.18, 0.7], [16, 0.18, 0.7, 0.5]] },
  star: { top: 0.42, notes: [[19, 0, 0.1], [26, 0.07, 0.55]] },
  achievement: { top: 0.55, notes: [[7, 0, 0.14], [12, 0.11, 0.14], [11, 0.22, 0.14], [14, 0.33, 0.14], [19, 0.46, 0.9], [12, 0.46, 0.9, 0.6]] },
} satisfies Record<string, Cue>;
export type CueName = keyof typeof CUES;
export const cueSound = (name: CueName): Float32Array => {
  const d: Cue = CUES[name], x = new Float32Array(Math.ceil(Math.max(...d.notes.map(([, at, len]) => at + len)) * SR));
  for (const [semi, at, len, gain = 1] of d.notes) {
    const f = 440 * 2 ** (semi / 12), i0 = Math.round(at * SR), n = Math.round(len * SR);
    for (let i = 0; i < n && i0 + i < x.length; i++) {
      const p = (2 * Math.PI * f * i) / SR, env = Math.min(1, i / (0.006 * SR), (n - i) / (0.012 * SR)) * Math.exp((-3.5 * i) / n);
      x[i0 + i] += gain * env * (d.buzz ? Math.sin(p) + 0.45 * Math.sin(3 * p) + 0.25 * Math.sin(5 * p) : Math.sin(p) + 0.22 * Math.sin(2 * p) + 0.08 * Math.sin(3.01 * p));
    }
  }
  const k = d.top / (peak(x) || 1); for (let i = 0; i < x.length; i++) x[i] *= k; x[0] = x[x.length - 1] = 0;
  return x;
};
