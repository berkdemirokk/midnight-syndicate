/** The street around the car. Each wall of shop fronts throws back an early copy from its own side, later and duller
 *  the further off it is; between two walls a fluttering tail builds up. On the coast road the sea side gives nothing. */
import { random } from './synth';
import type { Place } from './city';
/** Half the width from the centre line to the facades. */
export const WALL = 13;
/** Stereo impulse: slaps bouncing between two walls 26 m apart, thickening into a tail of about a second. */
export const streetImpulse = (rate: number): [Float32Array, Float32Array] => {
  const n = Math.round(1.2 * rate), rnd = random(4242), gap = (2 * WALL) / 343;
  return [0, 1].map(ch => {
    const x = new Float32Array(n); let low = 0;
    for (let i = Math.round(0.03 * rate); i < n; i++) { const t = i / rate; low += ((rnd() * 2 - 1) - low) * Math.max(0.12, 0.6 - t * 0.5); x[i] = low * Math.exp(-t / 0.27) * Math.min(1, (t - 0.03) / 0.08) * 0.5; }
    for (let k = 1; k <= 9; k++) { const at = Math.round((k * gap + (ch ? 0.004 : 0) + (rnd() - 0.5) * 0.006) * rate); for (let j = 0; j < 90 && at + j < n; j++) x[at + j] += ((k + ch) % 2 ? 1 : 0.45) * 0.8 ** k * (rnd() * 2 - 1) * (1 - j / 90); }
    let e = 0; for (const v of x) e += v * v; const g = 1 / Math.sqrt(e); for (let i = 0; i < n; i++) x[i] *= g; // unit energy: the send gain alone sets the level
    return x;
  }) as [Float32Array, Float32Array];
};
/** Extra path, in seconds, of the reflection off a wall this many metres to the side, heard from six metres behind. */
export const reflectionDelay = (wall: number): number => (Math.hypot(6, 2 * Math.max(1.5, wall)) - 6) / 343;

export class Space {
  /** Sources connect here. */
  readonly input: GainNode;
  private sides: { delay: DelayNode; lp: BiquadFilterNode; g: GainNode }[] = []; private tail: GainNode;
  constructor(private c: BaseAudioContext, to: AudioNode) {
    this.input = c.createGain();
    for (const side of [-1, 1]) {
      const delay = c.createDelay(0.3), lp = c.createBiquadFilter(), g = c.createGain(), pan = c.createStereoPanner();
      delay.delayTime.value = reflectionDelay(WALL); lp.type = 'lowpass'; lp.frequency.value = 3200; g.gain.value = 0; pan.pan.value = side * 0.85;
      this.input.connect(delay).connect(lp).connect(g).connect(pan).connect(to); this.sides.push({ delay, lp, g });
    }
    const verb = c.createConvolver(), [l, r] = streetImpulse(c.sampleRate), ir = c.createBuffer(2, l.length, c.sampleRate); ir.getChannelData(0).set(l); ir.getChannelData(1).set(r);
    verb.normalize = false; verb.buffer = ir; this.tail = c.createGain(); this.tail.gain.value = 0; this.input.connect(this.tail).connect(verb).connect(to);
  }
  /** d: metres right of the centre line, so drifting towards a wall brings its echo in sooner and louder. half: centre line to the fronts; ring: how long it hangs; tube: 0-1, inside a tunnel, where the vault closes the sound in. */
  update(here: Place, d: number, half = WALL, ring = 1, tube = 0): void {
    const t = this.c.currentTime;
    this.sides.forEach((w, i) => {
      const side = i ? 1 : -1, wall = half - side * d, there = i ? here.right : here.left;
      w.delay.delayTime.setTargetAtTime(reflectionDelay(wall), t, 0.12); w.g.gain.setTargetAtTime(there * Math.min(0.75, 6 / wall) * (1 - 0.35 * here.sea) * (1 + tube), t, 0.15); // one-sided and open on the coast
      w.lp.frequency.setTargetAtTime(2200 + 40000 / (wall + 4), t, 0.15);
    });
    this.tail.gain.setTargetAtTime((0.06 * here.right + 0.5 * here.left * here.right) * ring * (1 + 5 * tube), t, 0.2); // one wall barely rings, two do
  }
  off(): void { const t = this.c.currentTime; for (const w of this.sides) w.g.gain.setTargetAtTime(0, t, 0.05); this.tail.gain.setTargetAtTime(0, t, 0.05); }
}
