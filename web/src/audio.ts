/** The race's sound: synthesised engines, tyres, air and city, one streamed music track, all through a limiter.
 *  Nothing plays before a tap (browser rule). race() and garage() are called once per frame. */
import type { Race } from './race/sim';
import { ROAD } from './race/sim';
import { FLEET, type CarId } from './car/fleet';
import { bandsAt, clamp, hear, ramp, rpmFor } from './audio/model';
import { BANDS, ENGINES, HITS, engineLoop, hitSound, noiseLoop, type Engine, type Hit, type Noise } from './audio/synth';
import { Voices, toBuffer, type Loop } from './audio/voices';

const NOISES: Noise[] = ['road', 'wind', 'hiss', 'scrub', 'squeal', 'scrape', 'nitro', 'water', 'street', 'room'];
const BUSES = ['engine', 'rivals', 'tyres', 'air', 'fx', 'ambience', 'music', 'ui'] as const;
export type Bus = (typeof BUSES)[number];
const SEA_TO = 760; // the waterfront part of the lap, as in race/world.ts
type Bank = { on: AudioBuffer[]; off: AudioBuffer[]; rpm: number[] };
/** Fields the driving model may or may not have yet. */
type Extra = { slip?: number; draft?: number; scrape?: number };

export class Sound {
  muted = false;
  /** Level controls per group (tests solo them); nothing else writes their gain. */
  bus = {} as Record<Bus, GainNode>;
  voices?: Voices;
  private c?: BaseAudioContext; private ready = false; private out?: GainNode; private music?: HTMLAudioElement; private playing = false;
  private banks = new Map<Engine, Bank>(); private noise = {} as Record<Noise, AudioBuffer>; private hits = {} as Record<Hit, AudioBuffer>;
  private loop = {} as Record<Noise, Loop>; private eng: { on: Loop; off: Loop }[] = []; private riv: Loop[] = [];
  private duck = {} as Record<'engine' | 'music' | 'ambience', GainNode>; private body: BiquadFilterNode[] = []; private tone?: BiquadFilterNode; private cut?: GainNode; private shape = '';
  private ids: CarId[] = [];
  // What the engine was doing last frame.
  private seen?: Race; private rpm = 900; private load = 0; private gear = 1; private throttle = 0; private blip = 0; private barkAt = 0; private popsAt = 0; private boost = false;
  private limit = 0; private t = 0; private lastHit = -1; private hush = 0; private posts: number[] = [];

  /** make: tests pass an OfflineAudioContext. */
  constructor(private readonly make: () => BaseAudioContext = () => new AudioContext()) {
    if (typeof document === 'undefined') return;
    // The first touch opens the sound (so the garage is not silent); later ones bring it back if the phone interrupted it.
    const tap = (): void => { void this.start(); }; for (const e of ['touchend', 'click', 'keydown']) addEventListener(e, tap, { capture: true });
    document.addEventListener('visibilitychange', () => { const c = this.c as AudioContext | undefined; if (!c?.suspend) return; if (document.hidden) { this.fade(0); void c.suspend(); } else { void c.resume(); this.fade(this.muted ? 0 : 1); } });
  }

  async start(): Promise<void> {
    if (this.c) { await (this.c as AudioContext).resume?.(); return; }
    let c: BaseAudioContext; try { c = this.make(); } catch (e) { console.warn('audio', e); return; }
    this.c = c; this.voices = new Voices(c);
    if (typeof AudioContext !== 'undefined' && c instanceof AudioContext) { void c.resume(); this.stream(c); } // must happen inside the tap, before any wait
    this.graph(c);
    // Made a piece at a time, so the loading screen keeps moving on a phone.
    const breathe = (): Promise<void> => new Promise(r => setTimeout(r));
    for (const h of HITS) this.hits[h] = toBuffer(c, hitSound(h));
    for (const n of NOISES) { this.noise[n] = toBuffer(c, noiseLoop(n)); await breathe(); }
    for (const n of NOISES) this.loop[n] = this.voices.loop(n === 'room' || n === 'water' || n === 'street' ? this.bus.ambience : n === 'squeal' || n === 'scrub' ? this.bus.tyres : n === 'scrape' || n === 'nitro' ? this.bus.fx : this.bus.air, n === 'scrape');
    for (let i = 0; i < 2; i++) this.eng.push({ on: this.voices.loop(this.body[0]), off: this.voices.loop(this.body[0]) });
    for (const id of this.ids) { await breathe(); this.bank(FLEET[id].engine); }
    this.ready = true;
  }

  private graph(c: BaseAudioContext): void {
    const gain = (v: number, to: AudioNode): GainNode => { const g = c.createGain(); g.gain.value = v; g.connect(to); return g; };
    this.out = gain(this.muted ? 0 : 1, c.destination);
    // Limiter: a curve that cannot exceed 0.86 (-1.3 dBFS), with a compressor in front so it rarely has to bend.
    const knee = 0.66, top = 0.86, curve = Float32Array.from({ length: 2049 }, (_, i) => { const x = (i / 1024 - 1) * 2, a = Math.abs(x); return a < knee ? x : Math.sign(x) * (knee + (top - knee) * Math.tanh((a - knee) / (top - knee))); });
    const clip = c.createWaveShaper(); clip.curve = curve; clip.connect(this.out);
    const half = gain(0.5, clip), comp = c.createDynamicsCompressor(); comp.threshold.value = -12; comp.knee.value = 8; comp.ratio.value = 4; comp.attack.value = 0.004; comp.release.value = 0.22; comp.connect(half);
    const mix = gain(0.62, comp);
    for (const k of ['engine', 'music', 'ambience'] as const) this.duck[k] = gain(1, mix);
    const level: Record<Bus, number> = { engine: 1, rivals: 0.9, tyres: 0.9, air: 1, fx: 0.9, ambience: 0.8, music: 0.5, ui: 1.15 };
    for (const b of BUSES) this.bus[b] = gain(level[b], b === 'engine' || b === 'music' || b === 'ambience' ? this.duck[b] : mix);
    // Player engine: three fixed resonances, a throttle-opened lowpass, then the gear and limiter cut.
    this.cut = gain(1, this.bus.engine); this.tone = c.createBiquadFilter(); this.tone.type = 'lowpass'; this.tone.Q.value = 0.6; this.tone.connect(this.cut);
    let to: AudioNode = this.tone; for (let i = 0; i < 3; i++) { const f = c.createBiquadFilter(); f.type = 'peaking'; f.gain.value = 0; f.connect(to); this.body.unshift(f); to = f; }
  }

  private stream(c: AudioContext): void {
    if (typeof Audio === 'undefined') return;
    // Through the graph, because iOS ignores an element's own volume. Play once in the tap so later calls are allowed.
    const m = (this.music = Object.assign(new Audio('audio/race_pure_raceway.mp3'), { loop: true }));
    void Promise.resolve().then(() => { try { c.createMediaElementSource(m).connect(this.bus.music); } catch (e) { m.volume = 0.3; console.warn('audio', e); } });
    void m.play().then(() => { if (!this.playing) m.pause(); }).catch(() => undefined);
  }

  /** Entrants in race order, rivals first and the player last: picks each car's engine. */
  cars(ids: CarId[]): void { this.ids = [...ids]; this.seen = undefined; if (this.ready) for (const id of ids) this.bank(FLEET[id].engine); }
  /** The loops of one engine, made once (tens of milliseconds). */
  private bank(e: Engine): Bank {
    let b = this.banks.get(e); if (b) return b;
    const c = this.c!, on = Array.from({ length: BANDS }, (_, i) => engineLoop(e, i, true)), off = on.map((_, i) => engineLoop(e, i, false));
    b = { on: on.map(l => toBuffer(c, l.data)), off: off.map(l => toBuffer(c, l.data)), rpm: on.map(l => l.rpm) }; this.banks.set(e, b); return b;
  }

  private fade(v: number): void { if (this.c && this.out) this.out.gain.setTargetAtTime(v, this.c.currentTime, 0.02); }
  setMuted(m: boolean): void { this.muted = m; this.fade(m ? 0 : 1); if (this.music) this.music.muted = m; }
  play(on: boolean): void {
    this.playing = on; if (this.music) { this.music.muted = this.muted; if (on) void this.music.play().catch(() => undefined); else this.music.pause(); }
    if (!on) { this.quiet(); this.seen = undefined; }
  }
  private quiet(): void { if (!this.c) return; for (const n of NOISES) this.loop[n]?.set(this.noise[n], 0); for (const e of this.eng) { e.on.set(undefined, 0); e.off.set(undefined, 0); } for (const l of this.riv) l?.set(undefined, 0); }

  shot(n: 'impact_light' | 'countdown_beep' | 'countdown_go', v = 1): void {
    const c = this.c, V = this.voices; if (!c || !V || !this.ready) return;
    if (n === 'impact_light') { // strength picks a tap or a crunch
      if (c.currentTime - this.lastHit < 0.18) return; this.lastHit = c.currentTime; const big = v > 0.62;
      V.shot(this.hits[big ? 'crash' : 'thud'], this.bus.fx, (big ? 0.55 : 0.4) + v * 0.4, 0.92 + Math.random() * 0.16); this.hush = c.currentTime + 0.25;
    } else { V.shot(this.hits[n === 'countdown_go' ? 'go' : 'beep'], this.bus.ui, v); this.hush = c.currentTime + (n === 'countdown_go' ? 0.6 : 0.3); }
  }

  garage(): void {
    if (!this.c || !this.ready) return; this.t = this.c.currentTime;
    for (const n of NOISES) this.loop[n].set(this.noise[n], n === 'room' ? 0.09 : 0);
    for (const e of this.eng) { e.on.set(undefined, 0); e.off.set(undefined, 0); } for (const l of this.riv) l?.set(undefined, 0);
    for (const d of Object.values(this.duck)) d.gain.setTargetAtTime(1, this.t, 0.1);
  }

  race(R: Race, throttle: number): void {
    const c = this.c, V = this.voices; if (!c || !V || !this.ready) return;
    const me = R.player, x = me as typeof me & Extra, now = c.currentTime, dt = clamp(now - this.t, 0, 0.1); this.t = now;
    const mine = this.ids[R.cars.length - 1] ?? Object.values(FLEET).find(f => f.spec === me.spec)?.id ?? 'kagero', type = FLEET[mine].engine, d = ENGINES[type], bank = this.bank(type);
    if (this.seen !== R) { // a new race: nothing carried over
      this.seen = R; this.rpm = d.idle; this.load = 0; this.gear = me.gear; this.throttle = 0; this.blip = 0; this.barkAt = 0; this.popsAt = 0; this.boost = false; this.posts = [];
    }
    if (this.shape !== type) { this.shape = type; d.body.forEach(([f, q, g], i) => { this.body[i].frequency.value = f; this.body[i].Q.value = q; this.body[i].gain.value = g; }); }
    const grid = R.phase === 'grid', v = me.speed, rs = clamp(v / 74), thr = grid ? throttle : me.throttle;

    // Gearbox: an upshift cuts the fire and barks as it catches; a downshift blips to meet the revs.
    const up = !grid && me.gear > this.gear, down = !grid && me.gear < this.gear;
    this.gear = me.gear;
    if (up) { this.cut!.gain.setTargetAtTime(0.12, now, 0.006); this.cut!.gain.setTargetAtTime(1, now + 0.085, 0.012); this.barkAt = now + 0.085; }
    if (down) { this.blip = now + 0.16; V.shot(this.hits.pop1, this.bus.fx, type === 'v12' ? 0.1 : 0.2, 0.9 + Math.random() * 0.3); }
    if (this.barkAt && now >= this.barkAt) { this.barkAt = 0; V.shot(this.hits.bark, this.bus.fx, type === 'v12' ? 0.14 : 0.28, type === 'v8' ? 0.85 : type === 'v12' ? 1.5 : 1.1); }

    // Revs: in the gate the needle is free; on the road it follows the gearbox, quickly but never in one step.
    const want = grid ? d.idle + (d.red - d.idle) * throttle : rpmFor(type, me.rev, thr, v) + (now < this.blip ? (d.red - d.idle) * 0.13 : 0);
    const tau = grid ? (want > this.rpm ? 0.28 : 0.45) : up || want < this.rpm ? 0.055 : 0.04;
    this.rpm += (want - this.rpm) * (1 - Math.exp(-dt / tau));
    this.load += ((now < this.blip ? 1 : thr) - this.load) * (1 - Math.exp(-dt / 0.045));
    // Limiter: against the red line the fire drops out about thirteen times a second.
    if (this.rpm > d.red * 0.975 && thr > 0.6) { if (this.limit < now) this.limit = now; while (this.limit < now + 0.1) { this.cut!.gain.setTargetAtTime(0.3, this.limit, 0.004); this.cut!.gain.setTargetAtTime(1, this.limit + 0.035, 0.005); this.limit += 0.075; } }
    // Lifting off high in the range lights unburnt fuel in the pipe.
    if (!grid && this.throttle > 0.6 && thr < 0.3 && this.rpm > d.idle + (d.red - d.idle) * 0.5 && now > this.popsAt) {
      this.popsAt = now + 1.2; const count = type === 'v8' ? 7 : type === 'v6' ? 4 : 3;
      for (let i = 0, at = now + 0.06; i < count; i++, at += 0.045 + Math.random() * 0.11) V.shot(this.hits[(['pop1', 'pop2', 'pop3'] as const)[Math.floor(Math.random() * 3)]], this.bus.fx, (type === 'v12' ? 0.16 : 0.34) * (1 - (i / count) * 0.5), 0.8 + Math.random() * 0.45, (Math.random() - 0.5) * 0.3, at);
    }
    this.throttle = thr;

    const [lo, a, b] = bandsAt(type, this.rpm), L = this.load, rise = 0.68 + 0.32 * ramp(this.rpm, d.idle, d.red);
    for (const [i, k] of [[lo, a], [lo + 1, b]]) { // even and odd bands keep their own voice, so a band change never cuts one off
      const e = this.eng[i & 1], rate = this.rpm / bank.rpm[i]; e.on.set(bank.on[i], k * Math.sqrt(L) * rise, rate); e.off.set(bank.off[i], k * Math.sqrt(1 - L) * rise * 0.9, rate);
    }
    this.tone!.frequency.setTargetAtTime(1500 + 9000 * L * L + 2500 * ramp(this.rpm, d.idle, d.red), now, 0.03);

    // Rivals: where they are, how fast they close, and air taking the top off with distance.
    R.cars.slice(0, -1).forEach((o, i) => {
      const id = this.ids[i] ?? mine, t = FLEET[id].engine, h = hear(me, o), loop = (this.riv[i] ??= V.loop(this.bus.rivals, true, true));
      const rpm = rpmFor(t, o.rev, o.throttle, o.speed), [j, p, q] = bandsAt(t, rpm), n = q > p ? j + 1 : j, rb = this.bank(t); // one voice each: the nearer band
      const near = h.dist < 90 ? (8 / (8 + Math.max(0, h.dist - 3))) * (1 - ramp(h.dist, 60, 90)) * (0.55 + 0.45 * o.throttle) : 0;
      loop.set(rb.on[n], near * 0.9, (rpm / rb.rpm[n]) * h.doppler, h.pan);
    });

    // Tyres: scrub first, then a squeal that climbs with slide and speed. The road is wet, so it stays soft.
    const lat = Math.abs(me.vx * Math.cos(me.h) - me.vz * Math.sin(me.h)), slip = clamp(Math.abs(x.slip ?? Math.max(me.drift, (lat / Math.max(v, 8)) * 3)));
    const skid = Math.max(slip, me.braking && v > 25 ? 0.3 : 0) * ramp(v, 6, 20), set = (n: Noise, g: number, r = 1, pan = 0): void => this.loop[n].set(this.noise[n], g, r, pan);
    set('scrub', ramp(skid, 0.12, 0.45) * 0.45, 0.8 + rs * 0.5);
    set('squeal', ramp(skid, 0.3, 0.85) * 0.45, 0.82 + rs * 0.28 + skid * 0.1);
    // Air and road: quiet in town, the loudest thing after the engine at full speed.
    const draft = clamp(x.draft ?? 0);
    set('road', 0.55 * rs ** 1.1, 0.65 + rs * 0.7); set('wind', 0.75 * rs * rs * (1 - draft * 0.45), 0.75 + rs * 0.85); set('hiss', 0.22 * rs ** 1.4 + 0.12 * skid, 0.8 + rs * 0.4);
    // Wall: the model holds a touching car exactly at the limit.
    const rub = x.scrape !== undefined ? clamp(Number(x.scrape)) : Math.abs(me.d) > ROAD / 2 - 1.12 && v > 3 ? 1 : 0;
    set('scrape', rub * (0.3 + 0.45 * clamp(v / 40)), 0.75 + rs * 0.5, Math.sign(me.d) * 0.7);
    if (me.boosting !== this.boost) { this.boost = me.boosting; V.shot(this.hits[me.boosting ? 'surge' : 'release'], this.bus.fx, me.boosting ? 0.6 : 0.4); }
    set('nitro', me.boosting ? 0.28 : 0, 0.9 + rs * 0.3);
    // Waterfront until the lap turns inland, then the shop street; speed drowns both.
    const s = me.s, L2 = R.track.length, sea = ramp(s, -1, 0) * (1 - ramp(s, SEA_TO - 60, SEA_TO + 40)) + ramp(s, L2 - 80, L2), under = 1 - rs * 0.55;
    set('water', 0.3 * sea * under); set('street', 0.24 * (1 - sea) * under); set('room', 0);
    this.passing(V, s, me.d, v);

    // Room for what matters: music gives way to the engine, everything to the countdown and a crash.
    const hush = now < this.hush;
    this.duck.music.gain.setTargetAtTime(hush ? 0.3 : 1 - 0.3 * L, now, hush ? 0.03 : 0.3); this.duck.ambience.gain.setTargetAtTime(hush ? 0.4 : 1, now, 0.08); this.duck.engine.gain.setTargetAtTime(hush ? 0.7 : 1, now, 0.05);
  }

  /** Lamp posts every 26 m on each side (and shop fronts past the waterfront) rush by. */
  private passing(V: Voices, s: number, d: number, v: number): void {
    [[6, 26, -1, 1.25], [19, 26, 1, 1.25], [0, 43, 1, 0.6], [21, 43, -1, 0.6]].forEach(([from, every, side, rate], i) => {
      const n = Math.floor((s - from) / every), was = this.posts[i]; this.posts[i] = n; if (was === undefined || n === was || v < 28 || (every > 26 && s < SEA_TO + 12)) return;
      const gap = Math.abs(side * (ROAD / 2 + 1.1) - d); V.shot(this.hits.whoosh, this.bus.air, 0.42 * ramp(v, 28, 80) * clamp(7 / (gap + 3)), rate * (0.7 + v / 130), side * 0.85);
    });
  }
}
