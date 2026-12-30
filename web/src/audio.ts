/** The race's sound: synthesised engines, tyres, air and city, the interface and race moments,
 *  music (audio/music.ts and one streamed track), all through a limiter.
 *  Nothing plays before a tap (browser rule). race() and garage() are called once per frame. */
import type { Race } from './race/sim';
import { ROAD } from './race/sim';
import { FLEET, type CarId } from './car/fleet';
import { bandPos, bandsAt, clamp, hear, heatFor, ramp, rpmFor, trackFor } from './audio/model';
import { CUES, type CueName } from './audio/cues';
import { Music, TUNES, layers, type Track } from './audio/music';
import type { Job } from './audio/jobs';
import { Maker } from './audio/maker';
import SynthWorker from './audio/worker?worker&inline'; // inline: the app's own app:// scheme need not serve a second script
import { BANDS, ENGINES, HITS, type Engine, type Hit, type Noise } from './audio/synth';
import { PLACES, tunnelAt } from './race/place';
import { hr } from './race/world/hour';
import { AIR, CITY, City, placeAt } from './audio/city';
import { Space } from './audio/space';
import { Voices, toBuffer, type Loop } from './audio/voices';

const NOISES: Noise[] = ['road', 'wind', 'hiss', 'scrub', 'squeal', 'scrape', 'nitro', 'turbo', 'water', 'street', 'room', 'rain', 'spray', 'crowd'];
const BUSES = ['engine', 'rivals', 'tyres', 'air', 'fx', 'reflect', 'ambience', 'music', 'ui'] as const;
export type Bus = (typeof BUSES)[number];
type Bank = { on: AudioBuffer[]; off?: AudioBuffer[]; rpm: number[]; made: Promise<unknown> }; // off: only the player's engine needs it

export class Sound {
  muted = false;
  /** Level controls per group (tests solo them); nothing else writes their gain. */
  bus = {} as Record<Bus, GainNode>;
  voices?: Voices;
  private c?: BaseAudioContext; private ready = false; private out?: GainNode; private file?: HTMLAudioElement; private playing = false;
  private banks = new Map<Engine, Bank>(); private noise = {} as Record<Noise, AudioBuffer>; private hits = {} as Record<Hit, AudioBuffer>;
  private loop = {} as Record<Noise, Loop>; private eng: { on: Loop; off: Loop }[] = []; private riv: Loop[] = []; private rivBand: number[] = []; private city?: City; private space?: Space; private spool = 0; private sir?: { gain: GainNode; pan: StereoPannerNode; air: BiquadFilterNode; tone: OscillatorNode; stop: (at: number) => void };
  private duck = {} as Record<'engine' | 'music' | 'ambience', GainNode>; private body: BiquadFilterNode[] = []; private tone?: BiquadFilterNode; private cut?: GainNode; private shape = '';
  private ids: CarId[] = []; private maker?: Maker;
  private cues = {} as Record<CueName, AudioBuffer>; private music?: Music; private nap?: ReturnType<typeof setTimeout>; private raceway?: GainNode; private stopAt = 0; private paused = false;
  // The race's moments already told: finish, last lap, place (and how long a new one has held).
  private told = { end: false, last: false, place: 0, held: 0 };
  // What the engine was doing last frame.
  private seen?: Race; private rpm = 900; private load = 0; private gear = 1; private throttle = 0; private blip = 0; private barkAt = 0; private popsAt = 0; private pops: { at: number; hit: Hit; gain: number; rate: number; pan: number }[] = []; private boost = false;
  private bursts = 0; private turns = 0; private limit = 0; private wob = 0; private crackle = 0; private side: number[] = []; private smashed: number[] = []; private t = 0; private lastHit = -1; private hush = 0; private posts: number[] = [];

  /** make: tests pass an OfflineAudioContext. */
  constructor(private readonly make: () => BaseAudioContext = () => new AudioContext()) {
    if (typeof document === 'undefined') return;
    // The first touch opens the sound (so the garage is not silent); later ones bring it back if the phone interrupted it.
    const tap = (): void => { void this.start(); }; for (const e of ['touchend', 'click', 'keydown']) addEventListener(e, tap, { capture: true });
    // Every button answers, from here, so no screen has to remember to. Touch pads in a race stay silent.
    addEventListener('click', e => { const b = (e.target as Element).closest?.('button, summary'); if (!b || (b.closest('#race') && b.id !== 'mute' && b.id !== 'pause')) return; const cue = cueFor(b); if (cue) this.ui(cue); }, { capture: true });
    document.addEventListener('visibilitychange', () => { const c = this.c as AudioContext | undefined; if (!c?.suspend) return; if (document.hidden) { this.fade(0); void c.suspend(); } else if (!this.muted) { void c.resume(); this.fade(1); } });
  }

  async start(): Promise<void> {
    if (this.c) { if (this.muted) return; if (this.playing && this.file?.paused) void this.file.play().catch(() => undefined); await (this.c as AudioContext).resume?.(); return; } // after a phone call or Siri
    let c: BaseAudioContext; try { c = this.make(); } catch (e) { console.warn('audio', e); return; }
    this.c = c; this.voices = new Voices(c);
    if (typeof AudioContext !== 'undefined' && c instanceof AudioContext) { void c.resume(); this.stream(c); } // must happen inside the tap, before any wait
    this.graph(c); if (this.muted) this.sleep();
    // Synthesised off this thread (audio/maker.ts) and copied in one per frame: the engines first, the music last.
    const maker = (this.maker = new Maker(() => new SynthWorker()));
    const copy = async (job: Job, rank = 1): Promise<AudioBuffer> => toBuffer(c, (await maker.want(job, rank)).data);
    await Promise.all([
      this.cars(this.ids),
      ...HITS.map(async h => { this.hits[h] = await copy(['hit', h]); }),
      ...(Object.keys(CUES) as CueName[]).map(async k => { this.cues[k] = await copy(['cue', k]); }),
      ...NOISES.map(async n => { this.noise[n] = await copy(['noise', n]); }),
    ]);
    for (const n of NOISES) if (n !== 'water' && n !== 'street') this.loop[n] = this.voices.loop(n === 'room' || n === 'rain' || n === 'crowd' ? this.bus.ambience : n === 'squeal' || n === 'scrub' || n === 'spray' ? this.bus.tyres : n === 'turbo' ? this.cut! : n === 'scrape' || n === 'nitro' ? this.bus.fx : this.bus.air, n === 'scrape');
    for (let i = 0; i < 2; i++) this.eng.push({ on: this.voices.loop(this.body[0]), off: this.voices.loop(this.body[0]) });
    const city = new City(this.voices, this.bus.ambience, this.noise.water, this.noise.street);
    this.city = city;
    // The street's own sounds take the longest, so nothing waits for them: each joins as it arrives, after the menu's music.
    const streets = Promise.all(CITY.map(async k => { city.add(k, await copy(['city', k], 3)); }));
    this.ready = true;
    await Promise.all([streets, ...TUNES.flatMap(t => Array.from({ length: layers(t) }, async (_, i) => this.music!.add(t, i, await copy(['tune', t, i], 2))))]);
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
    const level: Record<Bus, number> = { engine: 1, rivals: 0.9, tyres: 0.9, air: 1, fx: 0.9, reflect: 0.45, ambience: 1.5, music: 0.42, ui: 1.15 };
    for (const b of BUSES) this.bus[b] = gain(level[b], b === 'engine' || b === 'music' || b === 'ambience' ? this.duck[b] : mix);
    this.music = new Music(c, this.bus.music);
    // What bounces off the street: engines, tyres and bangs.
    this.space = new Space(c, this.bus.reflect); for (const k of ['engine', 'rivals', 'tyres', 'fx'] as const) this.bus[k].connect(this.space.input);
    // Player engine: three fixed resonances, a throttle-opened lowpass, then the gear and limiter cut.
    this.cut = gain(1, this.bus.engine); this.tone = c.createBiquadFilter(); this.tone.type = 'lowpass'; this.tone.Q.value = 0.6; this.tone.connect(this.cut);
    let to: AudioNode = this.tone; for (let i = 0; i < 3; i++) { const f = c.createBiquadFilter(); f.type = 'peaking'; f.gain.value = 0; f.connect(to); this.body.unshift(f); to = f; }
  }

  private stream(c: AudioContext): void {
    if (typeof Audio === 'undefined') return;
    // Through the graph, because iOS ignores an element's own volume. Play once in the tap so later calls are allowed.
    const m = (this.file = Object.assign(new Audio('audio/race_pure_raceway.mp3'), { loop: true }));
    void Promise.resolve().then(() => { try { const g = c.createGain(); g.gain.value = 0; c.createMediaElementSource(m).connect(g).connect(this.bus.music); this.raceway = g; } catch (e) { m.volume = 0.3; console.warn('audio', e); } });
    void m.play().then(() => { if (!this.playing) m.pause(); }).catch(() => undefined);
  }

  /** Which tune is on and how hard it pushes; the others fade out. */
  private score(track: Track | undefined, heat = 0): void {
    this.music?.set(track === 'raceway' ? undefined : track, heat);
    const on = track === 'raceway', t = this.c!.currentTime, m = this.file; this.playing = on;
    this.raceway?.gain.setTargetAtTime(on ? 0.65 + 0.35 * heat : 0, t, on ? 0.4 : 0.3);
    if (on) { this.stopAt = 0; if (m?.paused) void m.play().catch(() => undefined); }
    else if (m && !m.paused) { this.stopAt ||= t + 1.2; if (t > this.stopAt) m.pause(); }
  }

  /** An interface sound or a race moment, by name (audio/cues.ts); delay in seconds. */
  ui(name: CueName, delay = 0): void { const c = this.c; if (c && !this.muted && this.cues[name]) this.voices!.shot(this.cues[name], this.bus.ui, 1, 1, 0, c.currentTime + delay, true); }

  /** Entrants in race order, rivals first and the player last: picks each car's engine. Others are let go. */
  cars(ids: CarId[]): Promise<unknown> {
    this.ids = [...ids]; this.seen = undefined; if (!this.maker) return Promise.resolve(); for (const l of this.riv) l?.set(undefined, 0); // a race with fewer cars leaves no voice running
    const used = new Set(ids.map(id => FLEET[id].engine)); for (const e of this.banks.keys()) if (!used.has(e)) this.banks.delete(e);
    return Promise.all(ids.map((id, i) => this.bank(FLEET[id].engine, i === ids.length - 1).made));
  }
  /** The loops of one engine, asked for once and filled as they arrive; full adds the off-throttle set. */
  private bank(e: Engine, full = false): Bank {
    let b = this.banks.get(e);
    const fill = (on: boolean, into: AudioBuffer[]): Promise<unknown> => Promise.all(Array.from({ length: BANDS }, async (_, i) => { const m = await this.maker!.want(['engine', e, i, on], 0); into[i] = toBuffer(this.c!, m.data); if (on) b!.rpm[i] = m.rpm!; }));
    if (!b) { this.banks.set(e, (b = { on: [], rpm: [], made: Promise.resolve() })); b.made = fill(true, b.on); }
    if (full && !b.off) { b.off = []; b.made = Promise.all([b.made, fill(false, b.off)]); }
    return b;
  }

  private tapped?: MediaStreamAudioDestinationNode;
  /** The game's sound as a stream, for a video of the replay (src/clip.ts); none before the sound has started. */
  tap(): MediaStream | undefined {
    const c = this.c; if (!this.out || !c || !('createMediaStreamDestination' in c)) return undefined;
    if (!this.tapped) { this.tapped = (c as AudioContext).createMediaStreamDestination(); this.out.connect(this.tapped); }
    return this.tapped.stream;
  }
  private fade(v: number): void { if (this.c && this.out) this.out.gain.setTargetAtTime(v, this.c.currentTime, 0.02); }
  setMuted(m: boolean): void {
    this.muted = m; this.fade(m ? 0 : 1); if (this.file) this.file.muted = m;
    clearTimeout(this.nap); if (m) this.sleep(); else void (this.c as AudioContext | undefined)?.resume?.();
  }
  /** Sound off means no sound work: every voice stopped, then the context and the music file paused (the phone runs cooler). */
  private sleep(): void {
    const c = this.c as AudioContext | undefined; if (!c?.close) return; // an offline context (tests) has nothing to put to sleep
    this.nap = setTimeout(() => { if (this.ready) this.quiet(); this.playing = false; this.file?.pause(); void c.suspend(); }, 120); // after the fade
  }
  play(on: boolean): void {
    this.paused = !on; if (this.file) this.file.muted = this.muted;
    if (!on) { this.playing = false; this.file?.pause(); this.quiet(); this.seen = undefined; }
  }
  private quiet(): void { if (!this.c) return; for (const n of NOISES) this.loop[n]?.set(this.noise[n], 0); for (const e of this.eng) { e.on.set(undefined, 0); e.off.set(undefined, 0); } for (const l of this.riv) l?.set(undefined, 0); this.city?.stop(); this.space?.off(); this.siren(0); this.unsiren(); this.music?.set(undefined); }

  /** The police siren from where the nearest car is: two tones wailing, quieter and duller with distance, bent by how fast it closes. level 0 to 1. */
  private siren(level: number, pan = 0, pitch = 1): void {
    const c = this.c; if (!c || (!this.sir && !level)) return;
    if (!this.sir) {
      const o = c.createOscillator(), wail = c.createOscillator(), depth = c.createGain(), air = c.createBiquadFilter(), gain = c.createGain(), side = c.createStereoPanner();
      o.type = 'sawtooth'; o.frequency.value = 900; wail.type = 'triangle'; wail.frequency.value = 0.55; depth.gain.value = 320; wail.connect(depth).connect(o.frequency);
      air.type = 'lowpass'; gain.gain.value = 0; o.connect(air).connect(gain).connect(side).connect(this.bus.rivals); o.start(); wail.start(); this.sir = { gain, pan: side, air, tone: o, stop: at => { o.stop(at); wail.stop(at); o.onended = () => side.disconnect(); } };
    }
    const t = c.currentTime, s = this.sir; s.gain.gain.setTargetAtTime(level * 0.5, t, 0.12); s.pan.pan.setTargetAtTime(pan, t, 0.1); s.air.frequency.setTargetAtTime(900 + 3200 * level, t, 0.15); s.tone.detune.setTargetAtTime(1200 * Math.log2(pitch), t, 0.1);
  }
  /** Its two oscillators would otherwise run for the rest of the session, heard or not. */
  private unsiren(): void { this.sir?.stop(this.c!.currentTime + 0.5); this.sir = undefined; }
  /** Something went by close enough to touch: a hard rush of air. */
  near(): void { if (this.ready && !this.muted) { this.voices!.shot(this.hits.whoosh, this.bus.air, 1, 1.15); this.voices!.shot(this.hits.whoosh, this.bus.air, 0.7, 0.55); } }
  /** 'land': a car coming down, v its strength 0 to 1. 'smash': something plastic or wooden knocked away, three at most at once. */
  shot(n: 'impact_light' | 'countdown_beep' | 'countdown_go' | 'land' | 'smash', v = 1): void {
    const c = this.c, V = this.voices; if (!c || !V || !this.ready || this.muted) return;
    if (n === 'land') V.shot(this.hits.land, this.bus.fx, 0.25 + 0.7 * clamp(v), 1.15 - 0.3 * clamp(v), 0, 0, true);
    else if (n === 'smash') {
      this.smashed = this.smashed.filter(e => e > c.currentTime); if (this.smashed.length >= 3) return; this.smashed.push(c.currentTime + 0.45);
      V.shot(this.hits[(['smash1', 'smash2', 'smash3'] as const)[Math.floor(Math.random() * 3)]], this.bus.fx, 0.35 + 0.45 * clamp(v), 0.8 + Math.random() * 0.45, (Math.random() - 0.5) * 0.5, 0, true);
    } else if (n === 'impact_light') { // strength picks a tap or a crunch
      if (c.currentTime - this.lastHit < 0.18) return; this.lastHit = c.currentTime; const big = v > 0.62;
      V.shot(this.hits[big ? 'crash' : 'thud'], this.bus.fx, (big ? 0.55 : 0.4) + v * 0.4, 0.92 + Math.random() * 0.16, 0, 0, true); this.hush = c.currentTime + 0.25;
    } else { V.shot(this.hits[n === 'countdown_go' ? 'go' : 'beep'], this.bus.ui, v, 1, 0, 0, true); this.hush = c.currentTime + (n === 'countdown_go' ? 0.6 : 0.3); }
  }

  garage(): void {
    if (!this.c || !this.ready || this.muted) return; this.t = this.c.currentTime; this.paused = false; this.score('menu');
    for (const n of NOISES) this.loop[n]?.set(this.noise[n], n === 'room' ? 0.09 : 0);
    for (const e of this.eng) { e.on.set(undefined, 0); e.off.set(undefined, 0); } for (const l of this.riv) l?.set(undefined, 0);
    for (const d of Object.values(this.duck)) d.gain.setTargetAtTime(1, this.t, 0.1); this.city!.stop(); this.space!.off();
  }

  race(R: Race, throttle: number): void {
    const c = this.c, V = this.voices; if (!c || !V || !this.ready || this.muted) return;
    const me = R.player, now = c.currentTime, dt = clamp(now - this.t, 0, 0.1); this.t = now;
    const mine = this.ids[R.cars.length - 1] ?? Object.values(FLEET).find(f => f.spec === me.spec)?.id ?? 'kagero', type = FLEET[mine].engine, d = ENGINES[type], bank = this.bank(type, true);
    if (this.seen !== R) { // a new race: nothing carried over
      this.seen = R; this.told = { end: R.phase === 'finish', last: false, place: 0, held: 0 }; this.rpm = d.idle; this.load = 0; this.gear = me.gear; this.throttle = 0; this.blip = 0; this.barkAt = 0; this.popsAt = 0; this.pops = []; this.boost = false; this.bursts = me.bursts; this.turns = me.turns; this.posts = []; this.spool = 0; this.wob = 0; this.crackle = 0; this.side = []; this.city!.reset();
    }
    if (this.shape !== type) { this.shape = type; d.body.forEach(([f, q, g], i) => { this.body[i].frequency.value = f; this.body[i].Q.value = q; this.body[i].gain.value = g; }); }
    const grid = R.phase === 'grid', v = me.speed, rs = clamp(v / 74), thr = grid ? throttle : me.throttle;

    // Gearbox: an upshift cuts the fire and barks as it catches; a downshift blips to meet the revs.
    const up = !grid && me.gear > this.gear, down = !grid && me.gear < this.gear;
    this.gear = me.gear;
    if (up) { const back = now + Math.max(0.05, 0.12 - me.shift), g = this.cut!.gain; g.setTargetAtTime(0.03, now, 0.006); g.setTargetAtTime(1.35, back, 0.006); g.setTargetAtTime(1, back + 0.05, 0.07); this.barkAt = back; } // fire out, a hole, then the torque comes back with a shove (the model pulls again after 0.13 s)
    if (down) { this.blip = now + 0.16; V.shot(this.hits.pop1, this.bus.fx, d.pops[1] * 0.6, 0.9 + Math.random() * 0.3); }
    if (this.barkAt && now >= this.barkAt) { this.barkAt = 0; V.shot(this.hits.bark, this.bus.fx, d.bark[0] * 1.3, d.bark[1]); V.shot(this.hits.thud, this.bus.fx, 0.18, 1.3); }

    // Revs: in the gate the needle is free; on the road it follows the gearbox, quickly but never in one step.
    const want = grid ? d.idle + (d.red - d.idle) * throttle : rpmFor(type, me.rev, thr, v) + (now < this.blip ? (d.red - d.idle) * 0.13 : 0);
    const tau = grid ? (want > this.rpm ? 0.28 : 0.45) : up || want < this.rpm ? 0.055 : 0.04;
    this.rpm += (want - this.rpm) * (1 - Math.exp(-dt / tau));
    this.load += ((now < this.blip ? 1 : thr) - this.load) * (1 - Math.exp(-dt / 0.045));
    // Limiter: against the red line the fire drops out about thirteen times a second.
    if (this.rpm > d.red * 0.975 && thr > 0.6) { if (this.limit < now) this.limit = now; while (this.limit < now + 0.1) { this.cut!.gain.setTargetAtTime(0.08, this.limit, 0.004); this.cut!.gain.setTargetAtTime(1, this.limit + 0.035, 0.005); this.limit += 0.075; } }
    // Lifting off high in the range lights unburnt fuel in the pipe.
    if (!grid && this.throttle > 0.6 && thr < 0.3 && this.rpm > d.idle + (d.red - d.idle) * 0.5 && now > this.popsAt) {
      this.popsAt = now + 1.2; const [count, loud] = d.pops;
      this.pops = []; for (let i = 0, at = now + 0.06; i < count; i++, at += 0.045 + Math.random() * 0.11) this.pops.push({ at, hit: (['pop1', 'pop2', 'pop3'] as const)[Math.floor(Math.random() * 3)], gain: loud * (1 - (i / count) * 0.5), rate: 0.8 + Math.random() * 0.45, pan: (Math.random() - 0.5) * 0.3 });
    }
    // ...and it goes on crackling, thinner and thinner, while the revs come down with the throttle shut.
    if (this.pops.length) this.crackle = now + 1.6;
    if (thr > 0.35) this.crackle = 0;
    if (now < this.crackle && this.rpm > d.idle + (d.red - d.idle) * 0.3 && Math.random() < dt * d.pops[0] * 1.6 * ((this.crackle - now) / 1.6)) V.shot(this.hits[(['pop1', 'pop2', 'pop3'] as const)[Math.floor(Math.random() * 3)]], this.bus.fx, d.pops[1] * (0.25 + 0.45 * Math.random()), 0.7 + Math.random() * 0.8, (Math.random() - 0.5) * 0.3);
    while (this.pops.length && this.pops[0].at <= now + 0.025) { const p = this.pops.shift()!; V.shot(this.hits[p.hit], this.bus.fx, p.gain, p.rate, p.pan, p.at); }
    // Turbo: spools a moment after the throttle, and vents through the wastegate when it is shut or the gear changes.
    if (d.turbo && this.spool > 0.35 && (up || (this.throttle > 0.6 && thr < 0.3))) { V.shot(this.hits.wastegate, this.bus.fx, 0.75 * this.spool, 0.9 + Math.random() * 0.2); this.spool *= 0.4; }
    const boost = d.turbo ? thr * ramp(this.rpm, d.idle + (d.red - d.idle) * 0.12, d.idle + (d.red - d.idle) * 0.6) : 0;
    this.spool += (boost - this.spool) * (1 - Math.exp(-dt / (boost > this.spool ? 0.4 : 0.15)));
    this.loop.turbo.set(this.noise.turbo, 0.32 * this.spool ** 1.5, 0.55 + 0.75 * this.spool);
    this.throttle = thr;

    const [lo, a, b] = bandsAt(type, this.rpm), L = this.load, rise = 0.68 + 0.32 * ramp(this.rpm, d.idle, d.red);
    // The crank never turns evenly: a small quick wander, widest at idle, and the bounce off the limiter.
    this.wob = this.wob * Math.exp(-dt / 0.06) + (Math.random() - 0.5) * Math.sqrt(dt) * 3;
    const unsteady = 1 + this.wob * 0.008 * (1.6 - ramp(this.rpm, d.idle, d.red)) + (now < this.limit ? 0.018 * Math.sin(now * 84) : 0);
    for (const [i, k] of [[lo, a], [lo + 1, b]]) { // even and odd bands keep their own voice, so a band change never cuts one off
      const e = this.eng[i & 1], rate = (this.rpm / bank.rpm[i]) * unsteady; e.on.set(bank.on[i], k * Math.sqrt(L) * rise, rate); e.off.set(bank.off![i], k * Math.sqrt(1 - L) * rise * 0.78, rate);
    }
    this.tone!.frequency.setTargetAtTime(1500 + 9000 * L * L + 2500 * ramp(this.rpm, d.idle, d.red), now, 0.03);

    // Rivals: where they are, how fast they close, and air taking the top off with distance.
    R.cars.slice(0, -1).forEach((o, i) => {
      const id = this.ids[i] ?? mine, t = FLEET[id].engine, h = hear(me, o), loop = (this.riv[i] ??= V.loop(this.bus.rivals, true, true));
      const rpm = rpmFor(t, o.rev, o.throttle, o.speed), at = bandPos(t, rpm), rb = this.bank(t); // one voice each, on the nearer band
      if (!(Math.abs(at - this.rivBand[i]) < 0.7)) this.rivBand[i] = Math.round(at); // a little hold, so it cannot flutter between two
      const n = this.rivBand[i];
      const near = h.dist < 90 ? (8 / (8 + Math.max(0, h.dist - 3))) * (1 - ramp(h.dist, 60, 90)) * (0.55 + 0.45 * o.throttle) : 0;
      loop.set(rb.on[n], near * (o.shift < 0.12 && o.gear > 1 ? 0.3 : 0.9), (rpm / rb.rpm[n]) * h.doppler, h.pan);
      // Going by, or being gone by, close: the other car's wall of air.
      const ahead = Math.sign(-Math.sin(me.h) * (o.x - me.x) - Math.cos(me.h) * (o.z - me.z)), rush = Math.abs(o.speed - me.speed);
      if (this.side[i] && ahead && ahead !== this.side[i] && h.dist < 9 && rush > 3) V.shot(this.hits.whoosh, this.bus.air, clamp(0.3 + rush / 30) * (1 - h.dist / 14), 0.55 + rush / 60, h.pan);
      this.side[i] = ahead;
    });

    const cop = R.police && R.phase === 'race' ? R.police.cars.map(o => hear(me, o)).reduce((a, b) => (b.dist < a.dist ? b : a)) : undefined;
    this.siren(cop ? 30 / (30 + cop.dist) : 0, cop?.pan, cop?.doppler);
    // Tyres: scrub first, then a squeal that climbs with slide and speed. The road is wet, so it stays soft.
    const skid = Math.max(me.slip, me.drift) * ramp(v, 6, 20), set = (n: Noise, g: number, r = 1, pan = 0): void => this.loop[n].set(this.noise[n], g, r, pan);
    const wet = !!me.spec.wet, dry = wet ? 0.45 : 1; // water under the tyres takes the edge off a squeal and throws a hiss instead
    const lean = ramp(Math.abs(me.latG), 1.05, 1.9) * ramp(v, 8, 22); // loaded in a bend, long before the tail lets go
    set('scrub', Math.max(ramp(skid, 0.12, 0.45) * 0.75, lean * 0.42) * dry, 0.8 + rs * 0.5);
    set('squeal', ramp(skid, 0.3, 0.85) * 1.1 * dry, (0.82 + rs * 0.28 + skid * 0.1 + this.wob * 0.05) * (wet ? 0.86 : 1)); // wet rubber sings lower and weaker
    // Air and road: quiet in town, the loudest thing after the engine at full speed.
    set('road', 0.55 * rs ** 1.1, 0.65 + rs * 0.7); set('wind', 0.75 * rs * rs * (1 - me.draft * 0.45), 0.75 + rs * 0.85); set('hiss', 0.22 * rs ** 1.4 + 0.12 * skid, 0.8 + rs * 0.4);
    set('spray', wet ? 0.5 * rs + 0.35 * skid : 0, 0.7 + rs * 0.6); set('rain', wet ? (0.3 + 0.12 * rs) * (1 - 0.85 * tunnelAt(R.track.place, R.track.fwd(me.s))) : 0, 0.9 + rs * 0.25);
    // The people at the start: loud on the grid, left behind in a few seconds.
    set('crowd', R.clock < 5 ? 0.4 * clamp((5 - R.clock) / 5) : 0);
    // Wall: the model's scrape already grows with the speed along the barrier.
    set('scrape', ramp(me.scrape, 0.05, 0.9) * 0.75 * ramp(v, 1, 6), 0.75 + rs * 0.5, Math.sign(me.d) * 0.7);
    if (me.boosting !== this.boost) { this.boost = me.boosting; V.shot(this.hits[me.boosting ? 'surge' : 'release'], this.bus.fx, me.boosting ? 0.6 : 0.4); }
    set('nitro', me.burst > 0 ? 0.75 : me.boosting ? 0.42 : 0, 0.9 + rs * 0.3 + (me.burst > 0 ? 0.35 : 0));
    // Letting the whole bar go: a deep boom under a hard rush. A full turn: the air going round the car (the tyres sing by themselves)
    if (me.bursts !== this.bursts) { this.bursts = me.bursts; V.shot(this.hits.thud, this.bus.fx, 0.9, 0.55); V.shot(this.hits.surge, this.bus.fx, 0.95, 0.7); V.shot(this.hits.whoosh, this.bus.air, 1, 0.45); }
    if (me.turns !== this.turns) { this.turns = me.turns; V.shot(this.hits.whoosh, this.bus.air, 0.9, 0.7); }
    // The town: what stands around the car, and what its walls throw back.
    const fs = R.track.fwd(me.s), fd = R.track.reverse ? -me.d : me.d; /* the town's sounds are kept along the forward road */ this.city!.update(R.track.base, me, fs, R.clock); const air = AIR[R.track.place], tube = tunnelAt(R.track.place, fs); this.space!.update(placeAt(fs, R.track.length, PLACES[R.track.place].sea), fd, air.wall + (10 - air.wall) * tube, air.ring + (1 - air.ring) * tube, tube); set('room', 0); // between the tunnel's walls everything rings
    this.passing(V, fs, fd, v);

    this.moments(R, dt, now);
    const last = !R.police && R.laps > 1 && me.lap >= R.laps - 1, track = this.paused ? undefined : trackFor(R, { sun: hr.sun, neon: PLACES[R.track.place].country === 'jp' });
    this.score(track, track === 'menu' ? 0 : heatFor(v, me.boosting, last, grid));

    // Room for what matters: music gives way to the engine, everything to the countdown and a crash.
    const hush = now < this.hush;
    this.duck.music.gain.setTargetAtTime(hush ? 0.3 : 1 - 0.3 * L, now, hush ? 0.03 : 0.3); this.duck.ambience.gain.setTargetAtTime(hush ? 0.4 : 1, now, 0.08); this.duck.engine.gain.setTargetAtTime(hush ? 0.7 : 1, now, 0.05);
  }

  /** What the race has to say: a place won or lost, the last lap, the line and how it went. */
  private moments(R: Race, dt: number, now: number): void {
    const t = this.told, me = R.player;
    if (R.phase === 'finish') {
      if (t.end) return; t.end = true; this.hush = now + 2.6;
      this.ui('finish'); this.ui(R.police ? (R.police.peak >= 1 ? 'busted' : 'escaped') : R.result === 1 || (R.cars.length === 1 && R.result <= 3) ? 'win' : 'loss', 0.55);
      return;
    }
    if (R.phase !== 'race') return;
    if (!t.last && !R.police && R.laps > 1 && me.lap === R.laps - 1) { t.last = true; this.ui('lastlap'); }
    if (R.police || R.cars.length < 2) return;
    const p = R.position(); if (!t.place || R.clock < 2.5) { t.place = p; return; }
    if (p === t.place) { t.held = 0; return; } if ((t.held += dt) < 0.45) return; // side by side does not chatter
    this.ui(p < t.place ? 'up' : 'down'); t.place = p; t.held = 0;
  }

  /** Lamp posts every 26 m on each side (and shop fronts past the waterfront) rush by. */
  private passing(V: Voices, s: number, d: number, v: number): void {
    POSTS.forEach(([from, every, side, rate], i) => {
      const n = Math.floor((s - from) / every), was = this.posts[i]; this.posts[i] = n; if (was === undefined || n === was || v < 28 || (every > 26 && placeAt(s, this.seen!.track.length, PLACES[this.seen!.track.place].sea).left < 0.5)) return;
      const gap = Math.abs(side * (ROAD / 2 + 1.1) - d); V.shot(this.hits.whoosh, this.bus.air, 0.42 * ramp(v, 28, 80) * clamp(7 / (gap + 3)), rate * (0.7 + v / 130), side * 0.85);
    });
  }
}

/** What rushes past: [offset along the road, spacing, side, pitch]. */
const POSTS = [[6, 26, -1, 1.25], [19, 26, 1, 1.25], [0, 43, 1, 0.6], [21, 43, -1, 0.6]];

/** The cue a button answers with; none where the screen plays its own (buying). */
const cueFor = (b: Element): CueName | undefined => {
  if (b.getAttribute('aria-disabled') === 'true') return 'no';
  if (b.id === 'g-buy') return undefined;
  if (/back|quit|close|ask-no|g-menu|g-undo/.test(b.id)) return 'back';
  if (b.closest('#strip')) return 'car';
  return b.closest('.seg, #l-cats, #paints, #parts') ? 'seg' : 'tap';
};
