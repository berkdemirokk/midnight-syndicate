/** Sources are made only while they can be heard: a phone then mixes at most MAX voices, music included. */
import { SR } from './synth';
export const MAX = 24;
export const toBuffer = (c: BaseAudioContext, data: Float32Array): AudioBuffer => { const b = c.createBuffer(1, data.length, SR); b.getChannelData(0).set(data); return b; };
export class Voices {
  live = 0; most = 0; refused = [0, 0];
  constructor(readonly c: BaseAudioContext) {}
  /** One voice is kept for the music and two more for the player's loops; shots and rivals give way first. */
  private take(extra: boolean): boolean { if (this.live >= MAX - (extra ? 3 : 1)) { this.refused[extra ? 1 : 0]++; return false; } this.most = Math.max(this.most, ++this.live); return true; }
  shot(b: AudioBuffer, to: AudioNode, gain: number, rate = 1, pan = 0, when = 0): void {
    if (gain <= 0.001 || !this.take(true)) return;
    const s = this.c.createBufferSource(), g = this.c.createGain(), nodes: AudioNode[] = [s, g]; s.buffer = b; s.playbackRate.value = rate; g.gain.value = gain; s.connect(g);
    if (pan) { const p = this.c.createStereoPanner(); p.pan.value = pan; g.connect(p); nodes.push(p); }
    nodes[nodes.length - 1].connect(to); s.onended = () => { this.live--; nodes.forEach(n => n.disconnect()); }; s.start(Math.max(when, this.c.currentTime));
  }
  /** A looping voice that starts when first wanted and stops once it has faded out. */
  loop(to: AudioNode, panned = false, spare = false): Loop { return new Loop(this, to, panned, spare); }
  open(b: AudioBuffer, to: AudioNode, panned: boolean, spare: boolean): { s: AudioBufferSourceNode; g: GainNode; p?: StereoPannerNode } | undefined {
    if (!this.take(panned && spare)) return undefined;
    const s = this.c.createBufferSource(), g = this.c.createGain(), p = panned ? this.c.createStereoPanner() : undefined; s.buffer = b; s.loop = true; g.gain.value = 0; s.connect(g);
    if (p) g.connect(p).connect(to); else g.connect(to);
    s.onended = () => { this.live--; s.disconnect(); g.disconnect(); p?.disconnect(); }; s.start(0, Math.random() * b.duration); return { s, g, p };
  }
}
export class Loop {
  private n?: ReturnType<Voices['open']>; private buf?: AudioBuffer; private quiet = 0;
  constructor(private v: Voices, private to: AudioNode, private panned: boolean, private spare: boolean) {}
  /** Call every frame. A change of buffer crossfades at once: revs cross a band faster than a fade-out takes. */
  set(buf: AudioBuffer | undefined, gain: number, rate = 1, pan = 0): void {
    const t = this.v.c.currentTime, want = gain > 0.002; if (this.n && buf !== this.buf) this.release();
    if (want && !this.n && buf) { this.buf = buf; this.n = this.v.open(buf, this.to, this.panned, this.spare); if (this.n) { this.n.s.playbackRate.value = rate; if (this.n.p) this.n.p.pan.value = pan; } }
    const n = this.n; if (!n) return;
    n.g.gain.setTargetAtTime(want ? gain : 0, t, 0.02);
    if (want) { n.s.playbackRate.setTargetAtTime(rate, t, 0.02); n.p?.pan.setTargetAtTime(pan, t, 0.04); this.quiet = 0; return; }
    if (!this.quiet) this.quiet = t; else if (t - this.quiet > 0.2) this.release();
  }
  private release(): void { const n = this.n!, t = this.v.c.currentTime; n.g.gain.setTargetAtTime(0, t, 0.012); n.s.stop(t + 0.09); this.n = undefined; this.quiet = 0; }
}
