/** Engine is three looped recordings crossfaded by revs; everything starts on the first tap (browser rule). */
import type { Race } from './race/sim';
const L = ['v6_b1_on', 'v6_b3_on', 'v6_b5_on', 'tyre_squeal_loop', 'nitro_loop', 'city_bed_water'] as const, ONE = ['impact_light', 'countdown_beep', 'countdown_go'] as const;
type Loop = (typeof L)[number]; type Shot = (typeof ONE)[number];
export class Sound {
  private ctx?: AudioContext; private master?: GainNode; private loops = new Map<Loop, { g: GainNode; s: AudioBufferSourceNode }>(); private shots = new Map<Shot, AudioBuffer>(); private music?: HTMLAudioElement; private last = 0; muted = false;
  async start(): Promise<void> {
    if (this.ctx) { await this.ctx.resume(); return; }
    const c = (this.ctx = new AudioContext()); this.master = c.createGain(); this.master.gain.value = this.muted ? 0 : 0.8; this.master.connect(c.destination);
    const load = async (n: string): Promise<AudioBuffer> => c.decodeAudioData(await (await fetch(`audio/${n}.wav`)).arrayBuffer());
    await Promise.all([...L.map(async n => { const b = await load(n), s = c.createBufferSource(), g = c.createGain(); s.buffer = b; s.loop = true; g.gain.value = 0; s.connect(g).connect(this.master!); s.start(); this.loops.set(n, { g, s }); }), ...ONE.map(async n => { this.shots.set(n, await load(n)); })]).catch(e => console.warn('audio', e));
  }
  setMuted(m: boolean): void { this.muted = m; if (this.master) this.master.gain.value = m ? 0 : 0.8; if (this.music) this.music.muted = m; }
  play(on: boolean): void { this.music ??= Object.assign(new Audio('audio/race_pure_raceway.mp3'), { loop: true, volume: 0.32 }); this.music.muted = this.muted; if (on) void this.music.play().catch(() => undefined); else this.music.pause(); }
  shot(n: Shot, v = 1): void { const b = this.shots.get(n); if (!this.ctx || !b || (n === 'impact_light' && this.ctx.currentTime - this.last < 0.18)) return; this.last = this.ctx.currentTime; const s = this.ctx.createBufferSource(), g = this.ctx.createGain(); g.gain.value = v; s.buffer = b; s.connect(g).connect(this.master!); s.start(); }
  /** Once per race frame, with the whole race: rivals can be heard too. */
  race(R: Race, throttle: number): void { const me = R.player; this.engine(R.phase === 'grid' ? 0.2 + throttle * 0.45 : me.rev, throttle, me.speed > 8 ? Math.min(1, me.drift + Math.max(0, me.hit - 0.3)) : 0, me.boosting, false); }
  garage(): void { this.engine(0, 0, 0, false, true); }
  private engine(rev: number, load: number, slip: number, nitro: boolean, idle: boolean): void {
    const c = this.ctx; if (!c) return; const set = (n: Loop, v: number, r = 1): void => { const l = this.loops.get(n); if (l) { l.g.gain.setTargetAtTime(v, c.currentTime, 0.05); l.s.playbackRate.setTargetAtTime(r, c.currentTime, 0.04); } };
    const k = idle ? 0 : 0.35 + load * 0.3, bell = (m: number): number => Math.max(0, 1 - Math.abs(rev - m) * 2.4);
    set('v6_b1_on', k * bell(0.15), 0.8 + rev * 0.9); set('v6_b3_on', k * bell(0.5), 0.62 + rev * 0.76); set('v6_b5_on', k * bell(0.9), 0.5 + rev * 0.56);
    set('tyre_squeal_loop', Math.min(0.4, slip * 0.45), 0.9 + slip * 0.15); set('nitro_loop', nitro ? 0.5 : 0); set('city_bed_water', 0.16);
  }
}
