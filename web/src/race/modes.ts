/** The five kinds of race, the drift score, skill rewards, the ghost and the scripted drivers that set targets. No DOM: runs in tests. */
import type { Mode } from '../career';
import { island } from './bypass';
import { CarSim, Race, Rival, type Input, type Spec, type Track } from './sim';
import { MAP_REV, type PlaceId } from './place';
import { ROLLS } from './ramps';

/** Rivals on the road in each mode. */
export const FIELD: Record<Mode, number> = { circuit: 7, knockout: 3, duel: 1, time: 0, drift: 0, chase: 0, free: 0, drag: 1 };
/** Place 1-3 for beating the gold, silver or bronze target, else 4. Time: lower is better; drift: higher. */
export const targetPlace = (value: number, targets: readonly number[], higher: boolean): number => { const i = targets.findIndex(t => (higher ? value >= t : value <= t)); return i < 0 ? 4 : i + 1; };

/** Points build while the tail is out and are banked when it comes back cleanly; a knock on the wall loses them. */
export class DriftScore {
  /** banked points, the chain still in the air, its multiplier and the nitro the simulation gave for it */
  total = 0; chain = 0; mult = 1; gain = 0;
  /** what ended last and how many chains have ended, for the screen */
  end: 'banked' | 'lost' | 'dropped' = 'dropped'; ends = 0;
  private time = 0; private grace = 0; private nitro?: number;
  step(c: CarSim, dt: number): void {
    const sliding = c.drift > 0.15 && c.speed > 12 && c.hit <= 0.25, gained = Math.max(0, c.nitro - (this.nitro ?? c.nitro)); this.nitro = c.nitro;
    if (sliding) { if (!this.chain) { this.time = this.gain = 0; } this.grace = 0.4; this.time += dt; this.mult = Math.min(4, 1 + Math.floor(this.time / 1.2)); this.chain += dt * c.speed * c.drift * 14 * this.mult; }
    if (this.grace <= 0) return;
    if (!c.boosting) this.gain += gained;
    if (c.hit > 0.25) this.close('lost'); else if (!sliding && (this.grace -= dt) <= 0) this.close(this.chain > 60 ? 'banked' : 'dropped');
  }
  private close(end: 'banked' | 'lost' | 'dropped'): void { if (end === 'banked') this.total += this.chain; this.chain = this.grace = 0; this.end = end; this.ends++; }
  /** The line ends a chain: what is in the air counts. */
  finish(): void { if (this.grace > 0) this.close(this.chain > 60 ? 'banked' : 'dropped'); }
  get score(): number { return Math.round((this.total + (this.chain > 60 ? this.chain : 0)) / 10) * 10; }
}

export type Skill = 'launch' | 'perfect' | 'near' | 'sling' | 'wreck' | 'air' | 'lane' | 'bigair' | 'roll' | 'burst' | 'turn';
/** The player's small rewards. Rivals get none of them. */
export class Skills {
  /** the newest reward and how many there have been */
  last: Skill = 'launch'; count = 0;
  /** how often each was earned, and whether any whole lap went by without touching the wall */
  private lane = 0;
  readonly tally: Record<Skill, number> = { launch: 0, perfect: 0, near: 0, sling: 0, wreck: 0, air: 0, lane: 0, bigair: 0, roll: 0, burst: 0, turn: 0 }; cleanLap = false;
  /** the lap in progress has touched the wall */ rubbed = false; private lap = -1;
  /** nitro level window for the second press; undefined: none on offer */
  mark?: [number, number];
  private held = false; private off = 9; private draft = 0; private slung = 0; private gaps: number[] = []; private jumps = 0; private bursts = 0; private turns = 0; private cool: number[] = []; private passed: number[] = [];
  give(s: Skill): void { this.last = s; this.count++; this.tally[s]++; }
  step(race: Race, inp: Input, dt: number): void {
    const me = race.player, pressed = inp.nitro && !this.held; this.held = inp.nitro;
    // Timed start: the press itself has to fall on the signal, holding it from the grid earns nothing
    if (pressed && race.clock > -0.2 && race.clock < 0.3) { me.sling = 1.2; this.give('launch'); }
    if (race.phase !== 'grid') { // the lap that ends at the finish line is counted on the step after it
      if (me.lap > this.lap) { if (this.lap >= 0 && !this.rubbed) this.cleanLap = true; this.rubbed = false; this.lap = me.lap; }
      if (me.scrape > 0) this.rubbed = true;
    }
    if (race.phase !== 'race') return;
    // Air time: paid on the landing
    if (me.landings !== this.jumps) {
      this.jumps = me.landings;
      if (me.lastAir > 0.5) {
        const kind = me.jumped === 'big' && me.lastAir > 1.2 ? 'bigair' : me.jumped === 'twist' && me.lastAir > ROLLS ? 'roll' : 'air';
        me.nitro = Math.min(1, me.nitro + (kind === 'roll' ? 0.18 : kind === 'bigair' ? 0.12 : 0.04) + 0.03 * me.lastAir); this.give(kind);
      }
    }
    // the burst and the full turn are announced as the car begins them
    if (me.bursts !== this.bursts) { this.bursts = me.bursts; this.give('burst'); }
    if (me.turns !== this.turns) { this.turns = me.turns; this.give('turn'); }
    // The side lane, driven to its end
    const w = race.track.way(me.s); if (w && island(w, me.s) > 0 && me.d * w.side > w.near) this.lane = w.b; else if (this.lane && !w) { if (me.s > this.lane) { me.nitro = Math.min(1, me.nitro + 0.08); this.give('lane'); } this.lane = 0; }
    // Perfect nitro: a first press marks a stretch of the bar; a second press inside it pays some back
    if (pressed) {
      if (this.off < 0.6) { if (this.mark && me.nitro >= this.mark[0] && me.nitro <= this.mark[1]) { me.nitro = Math.min(1, me.nitro + 0.1); this.give('perfect'); } this.mark = undefined; }
      else this.mark = me.nitro > 0.3 ? [me.nitro - 0.24, me.nitro - 0.12] : undefined;
    }
    this.off = inp.nitro ? 0 : this.off + dt; if (this.off > 0.6 || (this.mark && me.nitro < this.mark[0])) this.mark = undefined;
    const fx = -Math.sin(me.h), fz = -Math.cos(me.h); let out = false;
    race.live.forEach(o => {
      if (o === me) return; const i = race.cars.indexOf(o), dx = o.x - me.x, dz = o.z - me.z, ahead = dx * fx + dz * fz, side = Math.abs(dz * fx - dx * fz), was = this.gaps[i]; this.gaps[i] = ahead;
      this.cool[i] = (this.cool[i] ?? 0) - dt;
      // Near miss: got past at speed with barely a door's width to spare, and no contact
      if (was > 0 && ahead <= 0 && was < 4 && side > 1.9 && side < 3.2 && me.speed > 40 && me.speed - o.speed > 3 && me.hit < 0.1 && this.cool[i] <= 0) { this.cool[i] = 5; me.nitro = Math.min(1, me.nitro + 0.07); this.give('near'); }
      if (ahead > 0 && ahead < 22 && side > 2.8 && me.speed - o.speed > 2) out = true;
    });
    // The same for traffic, oncoming or not
    const L = race.track.length;
    race.traffic?.cars.forEach((o, i) => {
      const ahead = ((o.s - me.s + L * 1.5) % L) - L / 2, was = this.passed[i]; this.passed[i] = ahead;
      const side = Math.abs(o.d - me.d); if (was > 0 && ahead <= 0 && was < 6 && side > 2.05 && side < 3.3 && me.speed > 32 && me.bumped <= 0 && me.hit < 0.1) { me.nitro = Math.min(1, me.nitro + 0.06); this.give('near'); }
    });
    // Slingshot: a long stretch deep in a rival's air, then clearly out and closing; not again for a while, or it is only noise
    this.slung -= dt;
    if (me.draft > 0.5) this.draft += dt; else if (me.draft < 0.25) { if (this.draft > 2.2 && out && me.speed > 40 && this.slung <= 0) { me.sling = 1.2; this.slung = 14; this.give('sling'); } this.draft = 0; }
  }
}

/** Your own best run: metres from the start line and decimetres across, every half second. */
export interface Ghost { t: number; p: number[]; d: number[] }
export const GHOST_DT = 0.5;
/** A rebuilt road's ghosts are kept apart from the old lap's (place.ts MAP_REV), so an old one is never raced against. */
const ghostKey = (id: string, place?: PlaceId): string => `se.ghost.${id}${place && MAP_REV[place] ? `@${MAP_REV[place]}` : ''}`;
const ints = (a: unknown): a is number[] => Array.isArray(a) && a.length > 1 && a.length <= 1200 && a.every(v => Number.isInteger(v) && Math.abs(v as number) < 1e6);
/** Anything that does not read as a ghost is no ghost. It lives under its own key, apart from the save. */
export const readGhost = (store: { getItem(k: string): string | null }, id: string, place?: PlaceId): Ghost | undefined => {
  try { const g = JSON.parse(store.getItem(ghostKey(id, place)) ?? 'null') as Partial<Ghost> & { v?: number };
    return g && g.v === 1 && typeof g.t === 'number' && g.t > 0 && g.t < 1200 && ints(g.p) && ints(g.d) && g.p.length === g.d.length ? { t: g.t, p: g.p, d: g.d } : undefined;
  } catch { return undefined; }
};
export const writeGhost = (store: { setItem(k: string, v: string): void }, id: string, g: Ghost, place?: PlaceId): void => { try { store.setItem(ghostKey(id, place), JSON.stringify({ v: 1, ...g })); } catch { /* storage full or blocked: race on without it */ } };
/** When the ghost was this far along, seconds. Undefined past its end. */
export const ghostTime = (g: Ghost, progress: number): number | undefined => {
  const i = g.p.findIndex(p => p >= progress); if (i < 0) return undefined; if (i === 0) return 0;
  return (i - 1 + (progress - g.p[i - 1]) / Math.max(1, g.p[i] - g.p[i - 1])) * GHOST_DT;
};
/** Where the ghost is at this moment. */
export const ghostAt = (g: Ghost, clock: number): { p: number; d: number } => {
  const f = Math.max(0, Math.min(g.p.length - 1, clock / GHOST_DT)), i = Math.floor(f), j = Math.min(g.p.length - 1, i + 1), t = f - i;
  return { p: g.p[i] + (g.p[j] - g.p[i]) * t, d: (g.d[i] + (g.d[j] - g.d[i]) * t) / 10 };
};

/**
 * A first-timer at drifting: drives the road, and at a real bend turns in hard, dabs the brake, holds it a moment and lets the car sort itself out.
 * The drift targets are measured with this, so they are ones a beginner can reach.
 * Skill is mostly how soon it goes again: the pace alone hardly changes a score.
 */
export class Drifter {
  private readonly rival: Rival; private last = 0; private dir = 0; private since = 0; private rest = 0; private readonly wait: number;
  constructor(readonly car: CarSim, skill: number) { this.rival = new Rival(car, skill, 3.2); this.wait = Math.max(0.3, 1 + Math.max(0, 0.86 - skill) * 10 - Math.max(0, skill - 0.94) * 8); } // one second where the targets are measured
  drive(t: Track, all: CarSim[], player: CarSim, time: number): Input {
    const c = this.car, o = this.rival.drive(t, all, player, time), k = t.k[(c.idx + Math.round((6 + c.speed * 0.6) / t.step)) % t.n], dt = Math.max(0, Math.min(0.1, time - this.last)); this.last = time; // timed by the clock, not by how often it is asked
    this.rest -= dt;
    if (!this.dir && this.rest <= 0 && Math.abs(k) > 0.004 && c.speed > 19.5 && c.speed < 45) { this.dir = Math.sign(k); this.since = 0; }
    if (!this.dir) return o;
    this.since += dt; o.nitro = false; o.throttle = 1; o.brake = this.since >= 0.34 && this.since < 0.48 ? 1 : 0;
    o.steer = this.dir * (this.since < 0.48 ? 1 : 0.55);
    if (this.since >= 0.78) { this.dir = 0; this.rest = this.wait; }
    return o;
  }
}

const runs = new Map<string, number>();
/** One car alone, driven by script: its time, or its drift score. This is where every target comes from. */
export const soloRun = (mode: 'time' | 'drift', place: PlaceId, laps: number, spec: Spec, skill: number, lanes = false): number => {
  const key = [mode, place, laps, spec.engine, spec.top, spec.grip, spec.brake, spec.wet, skill, lanes].join(); let v = runs.get(key);
  if (v === undefined) {
    const r = new Race([spec], 0, [], laps, place, { mode }), me = mode === 'drift' ? new Drifter(r.player, skill) : new Rival(r.player, skill, 3.2); if (lanes && me instanceof Rival) me.keen = 1;
    while (!r.player.done && r.clock < 600) r.step(1 / 60, me.drive(r.track, r.cars, r.player, r.clock));
    runs.set(key, (v = mode === 'drift' ? r.drift.score : r.player.done));
  }
  return v;
};

/**
 * The two quick-press gestures, from the buttons as they are each frame (t: ms). burst: nitro pressed again within 0.4 s of the last press.
 * turn: the brake tapped, let go, and tapped again, both short: never how a bend is braked for. Each answer holds a moment, so a physics step sees it.
 */
export class Taps {
  private nitro = false; private brake = false; private at = -1e9; private down = -1e9; private up = -1e9; private held = 1e9; private burstTill = 0; private turnTill = 0;
  burst = false; turn = false;
  read(t: number, nitro: boolean, brake: boolean): void {
    if (nitro && !this.nitro) { if (t - this.at < 400) this.burstTill = t + 90; this.at = t; }
    if (brake && !this.brake) { if (t - this.up < 280 && this.held < 220) { this.turnTill = t + 90; this.held = 1e9; } this.down = t; }
    if (!brake && this.brake) { this.up = t; this.held = t - this.down; }
    this.nitro = nitro; this.brake = brake; this.burst = t < this.burstTill; this.turn = t < this.turnTill;
  }
}
