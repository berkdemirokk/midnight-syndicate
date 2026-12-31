/** Race rules, driving model and rivals. No rendering and no DOM, so it runs in tests. Units: metres, seconds, radians. */
import { PLACES, type PlaceId } from './place';
import type { Mode } from '../career';
import { CHASE_TIME, Police, chasePlace } from './police';
import { Traffic, type Vehicle } from './traffic';
import { DriftScore, GHOST_DT, Skills, targetPlace, type Ghost } from './modes';
import { launch, rampSpots, type Ramp, type RampKind } from './ramps';
import { between, bypassesOf, island, outer, through, type Bypass } from './bypass';
import { Smash } from './smash';
export const ROAD = 15;
export const LAPS = 2;

const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
const clamp = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

export interface Near { i: number; s: number; d: number; tx: number; tz: number; } // d: metres right of the centre line

export class Track {
  readonly n: number; readonly length: number; readonly step: number;
  /** jumps on this road; a race that has none leaves it empty */
  readonly ramps: Ramp[] = [];
  /** the narrow lanes behind the pavement */
  readonly bypass: Bypass[] = [];
  /** The one whose kerb is open at s. */
  way(s: number): Bypass | undefined { for (const b of this.bypass) if (s > b.a && s < b.b) return b; return undefined; }
  readonly x: Float32Array; readonly z: Float32Array; readonly tx: Float32Array; readonly tz: Float32Array; readonly k: Float32Array; readonly v: Float32Array;
  /** Half the carriageway's width at each sample, metres. Everything else is laid out for a road of ROAD: at() and near() stretch or squeeze
   *  across the road to this width, and move what stands beside it out or in by the difference, so walls, racing lines, traffic, ramps,
   *  pavements and houses all follow a road that narrows to a lane or opens to a boulevard. */
  readonly half: Float32Array;
  /** Half width at s: metres from the centre line to the kerb. */
  halfAt(s: number): number { const f = (((s % this.length) + this.length) % this.length) / this.step, i = Math.floor(f) % this.n; return this.half[i] + (this.half[(i + 1) % this.n] - this.half[i]) * (f - Math.floor(f)); }
  /** Driven the other way round: the same road and town, s counted back from the line and d to the other side. */
  readonly reverse: boolean;
  /** The road as the town was laid out along it: itself, or for a reversed race the forward road. */
  readonly base: Track;
  /** Where s on this road lies on the forward one, which is how the town's own data (tunnels, quays, lots) is kept. */
  fwd(s: number): number { return this.reverse ? (((this.length - s) % this.length) + this.length) % this.length : s; }
  constructor(readonly place: PlaceId = 'coast', reverse = false) {
    this.reverse = reverse; this.base = reverse ? new Track(place) : this;
    this.bypass.push(...bypassesOf(place));
    const PTS: [number, number][] = PLACES[place].pts as [number, number][], raw: [number, number][] = [], m = PTS.length;
    for (let i = 0; i < m; i++) for (let j = 0; j < 60; j++) {
      const [a, b, c, d] = [PTS[(i + m - 1) % m], PTS[i], PTS[(i + 1) % m], PTS[(i + 2) % m]], t = j / 60;
      const h = (q: 0 | 1): number => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3);
      raw.push([h(0), h(1)]);
    }
    const acc = [0]; for (let i = 1; i <= raw.length; i++) { const a = raw[i - 1], b = raw[i % raw.length]; acc.push(acc[i - 1] + Math.hypot(b[0] - a[0], b[1] - a[1])); }
    this.length = acc[raw.length]; const n = (this.n = Math.round(this.length / 2)); this.step = this.length / n;
    const F = () => new Float32Array(n); this.x = F(); this.z = F(); this.tx = F(); this.tz = F(); this.k = F(); this.v = F(); this.half = F();
    // the width, eased between the place's marks (forward distances; a reversed road reads them back)
    const marks = [...(PLACES[place].width ?? [[0, ROAD / 2]])].sort((a, b) => a[0] - b[0]), L0 = this.length;
    for (let i = 0; i < n; i++) {
      const s = reverse ? (L0 - i * this.step) % L0 : i * this.step; let a = marks[marks.length - 1], b = marks[0], sa = a[0] - L0, sb = b[0];
      for (let k = 0; k < marks.length; k++) if (marks[k][0] <= s) { a = marks[k]; sa = a[0]; b = marks[(k + 1) % marks.length]; sb = k + 1 < marks.length ? b[0] : b[0] + L0; }
      const u = sb > sa ? (s - sa) / (sb - sa) : 0, e = u * u * (3 - 2 * u); this.half[i] = a[1] + (b[1] - a[1]) * e;
    }
    for (let i = 0, j = 0; i < n; i++) {
      const s = i * this.step; while (acc[j + 1] < s) j++;
      const f = (s - acc[j]) / (acc[j + 1] - acc[j]), a = raw[j], b = raw[(j + 1) % raw.length]; this.x[i] = a[0] + (b[0] - a[0]) * f; this.z[i] = a[1] + (b[1] - a[1]) * f;
    }
    if (reverse) { // the same points taken the other way: i here is (n - i) there, and each bypass keeps its place on the ground
      const x = this.x.slice(), z = this.z.slice(); for (let i = 0; i < n; i++) { this.x[i] = x[(n - i) % n]; this.z[i] = z[(n - i) % n]; }
      const L = this.length; for (const b of this.bypass) { const a = b.a; b.a = L - b.b; b.b = L - a; b.side = -b.side as 1 | -1; }
    }
    for (let i = 0; i < n; i++) { const a = (i + n - 1) % n, b = (i + 1) % n, dx = this.x[b] - this.x[a], dz = this.z[b] - this.z[a], l = Math.hypot(dx, dz); this.tx[i] = dx / l; this.tz[i] = dz / l; }
    for (let i = 0; i < n; i++) { const a = (i + n - 4) % n, b = (i + 4) % n; this.k[i] = Math.asin(Math.max(-1, Math.min(1, this.tx[a] * this.tz[b] - this.tz[a] * this.tx[b]))) / (8 * this.step); }
    // Speed the tyres allow, then a backward pass so rivals brake before the bend.
    for (let i = 0; i < n; i++) this.v[i] = Math.min(78, Math.sqrt(13.5 / Math.max(Math.abs(this.k[i]), 1e-4)));
    for (let r = 0; r < 2; r++) for (let i = n - 1; i >= 0; i--) this.v[i] = Math.min(this.v[i], Math.sqrt(this.v[(i + 1) % n] ** 2 + 2 * 10 * this.step));
  }
  near(x: number, z: number, hint: number, out: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 }): Near {
    let b = 0, bd = Infinity; const n = this.n, all = hint < 0, r = all ? Math.ceil(n / 2) : 14;
    for (let o = -r; o < r; o++) { const i = ((Math.round(hint < 0 ? 0 : hint) + o) % n + n) % n, d = (this.x[i] - x) ** 2 + (this.z[i] - z) ** 2; if (d < bd) { bd = d; b = i; } }
    const dx = x - this.x[b], dz = z - this.z[b], tx = this.tx[b], tz = this.tz[b];
    out.i = b; out.s = (b * this.step + dx * tx + dz * tz + this.length) % this.length; out.tx = tx; out.tz = tz;
    // from metres on the ground back to the road as laid out (ROAD wide): inside the kerbs scaled, beyond them shifted
    const w = -dx * tz + dz * tx, hw = this.halfAt(out.s), H = ROAD / 2, a = Math.abs(w); out.d = a <= hw ? (w * H) / hw : Math.sign(w) * (a - hw + H); return out;
  }
  at(s: number, d: number, out: { x: number; z: number; h: number } = { x: 0, z: 0, h: 0 }): { x: number; z: number; h: number } {
    const f = (((s % this.length) + this.length) % this.length) / this.step, i = Math.floor(f) % this.n, j = (i + 1) % this.n, t = f - Math.floor(f);
    const tx = this.tx[i] + (this.tx[j] - this.tx[i]) * t, tz = this.tz[i] + (this.tz[j] - this.tz[i]) * t;
    const hw = this.half[i] + (this.half[j] - this.half[i]) * t, H = ROAD / 2, a = Math.abs(d), w = a <= H ? (d * hw) / H : Math.sign(d) * (a - H + hw);
    out.x = this.x[i] + (this.x[j] - this.x[i]) * t - tz * w; out.z = this.z[i] + (this.z[j] - this.z[i]) * t + tx * w; out.h = Math.atan2(-tx, -tz); return out;
  }
}

export interface Input { steer: number; throttle: number; brake: number; nitro: boolean; /** manual gearbox: a gear up or down asked for this frame */ gearUp?: boolean; gearDown?: boolean; /** the two player gestures (modes.ts Taps): nitro pressed twice, brake tapped twice */ burst?: boolean; turn?: boolean; /** a person is there though nothing is pressed: their own throttle, or a phone held for tilt. Only the police ask; it moves nothing. */ hand?: boolean; } // steer +1 = right
/** engine: peak m/s². top: m/s. grip: cornering m/s². Optional: mass kg, drift angle and agility (1 = normal), aero drag (1 = normal), brake m/s². */
export interface Spec { engine: number; top: number; grip: number; mass?: number; drift?: number; aero?: number; brake?: number; /** on a flooded road */ wet?: boolean; }
export const KAGERO: Spec = { engine: 9.6, top: 74, grip: 16.5, mass: 1450, drift: 1, aero: 1, brake: 14 };
const GEARS = 6, GEAR_TOP = [0, 0.24, 0.36, 0.49, 0.64, 0.81, 1.12]; // share of top speed where each gear hands over
const KNEE = 31;          // m/s: below it the tyres limit the pull, above it engine power does
const ASSIST = 0.5;            // share of the road's own curve the car follows by itself: never enough to take a bend flat out
/** ...and less of it in a tight lane or a hairpin (radius under 60 m, down to a fifth by 20 m): there the driver has to turn the wheel, and a car left to the walls loses out. */
export const tight = (k: number): number => clamp(1 - (Math.abs(k) - 1 / 60) * 30, 0.2, 1);
const BITE = 0.72;             // share of a spec's brake figure the tyres deliver: 100-0 in about 32 m
/** What rain leaves of the tyres: braking and cornering. Longer stops and longer slides, never ice. */
const WET_BITE = 0.8, WET_GRIP = 0.93;
/** m/s², the rad/s of nose the wheel can trim in the air, and the speed the air takes, m/s² */
const GRAVITY = 9.81, TRIM = 0.15, AIR_DRAG = 0.8;
const CIRCLE = 0.98, AXLE = 1.25; // a car is three circles, front, middle and rear: two alone left a waist another car could slot into
const EDGE: [number, number, number] = [0, 0, 0];
/** What a barrier takes: speed lost per m/s of the blow above `from`, and the share of the speed the first touch costs (at most `first`, reached at 45 m/s). Strong enough that a car left to bounce round tight lanes is well behind one driven round them (tests/walls.test.ts). */
export const WALL = { from: 2, blow: 1.0, first: 0.18, stun: 0.8 }; // stun: share of the throttle a hard knock takes away while it fades (a third of a second)
/** Seconds a full bar lasts when let go all at once, and its pull, m/s². */
const BURST = 2.2, BURST_PULL = 9.0; // worth what holding the bar down is worth, so times before and after it compare (tests/sim.test.ts)
/** The full turn on the ground: seconds it takes, the nitro it costs and the wait before another. */
export const TURN = { time: 0.9, cost: 0.15, wait: 6 };
const SPINE = [-AXLE, 0, AXLE];
/** Fastest turn the car will take on at this speed, rad/s. */
export const turnLimit = (v: number, spec: Spec): number => Math.min(Math.abs(v) * 0.11, (spec.grip * (spec.wet ? WET_GRIP : 1) * (1 + 0.1 * (v / spec.top) ** 2)) / Math.max(Math.abs(v), 6));

/** Seconds of full-angle slide that earn each level of exit pull, and how long that pull lasts. */
const LEVELS = [0.7, 1.6, 2.8], PULL = [0.3, 0.55, 0.85];
export class CarSim {
  x = 0; z = 0; h = 0; vx = 0; vz = 0; yaw = 0; steer = 0; roll = 0; drift = 0; nitro = 0.5; boosting = false; gear = 1; rev = 0; throttle = 0; hit = 0; braking = false;
  /** For camera, sound and effects: rear tyre slip 0-1, accelerations in g (latG + = turning right), seconds since a gear change, slipstream 0-1, wall rubbing 0-1, side last touched (-1 left, 1 right). */
  slip = 0; latG = 0; longG = 0; shift = 9; draft = 0; scrape = 0; hitSide = 1;
  /** Steering help: the share of the bend the car follows by itself, and how hard it keeps off the walls when the thumbs leave it alone (strong help, the player's choice; 0 for every other car and every target run). */
  assist = ASSIST; guard = 0;
  /** Manual gearbox (the player's choice): gears change only when asked; the engine runs out of pull at the top of a gear and pulls weakly when it is too high. */
  manual = false; private ask = 0;
  idx = -1; s = 0; d = 0; lap = 0; done = 0; private last = -1;
  /** seconds of extra pull earned by a skill; knockout: which car out this was (0 still in); gone: cleared off the road */
  sling = 0; out = 0; gone = false;
  /** For camera, sound and effects: seconds the slide in progress has run (linked bends count as one), the pull it has earned so far (0-3), pulls paid since the start (watch it change) and the level of the last one */
  driftTime = 0; driftLevel = 0; driftBoosts = 0; boostLevel = 0; private charge = 0;
  /** seconds left spinning after a knock from the player, which way, and how long before it can happen again; seconds since traffic cost speed */
  spin = 0; spinDir = 1; spun = 0; bumped = 0;
  /** seconds since a hand was last on the wheel, brake or nitro: the gas is automatic and the road steers a little, so a car left alone still goes */
  untouched = 0;
  private turn = 0; private pedal = 0; private sliding = 0; private full = 0; private stab = 0; private off = 0; private counter = 0; private self = 0; private recover = 0; /** spin knocked into the car by contact, rad/s */ kick = 0;
  /** metres of the wheels above the road, climb rate, seconds in the air so far, the ramp whose deck it is on (-1: none) */
  y = 0; vy = 0; air = 0; deck = -1;
  /** jumps landed, how long the last one lasted and how long the one in progress will, and off what kind of ramp */
  landings = 0; lastAir = 0; hang = 0; jumped: RampKind = 'low';
  /** nitro bursts let go and seconds left of the one running; full turns begun, seconds left of the one running and the angle it has come round (the view adds it to h) */
  bursts = 0; burst = 0; turns = 0; turning = 0; whirl = 0; private brim = 0; turnWay = 1; private turnWait = 0; private readonly hold: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };
  /** a roadblock ahead: where it stands and which way round, for scripted drivers */
  detour?: { s: number; d: number };
  constructor(readonly spec: Spec) {}
  get speed(): number { return Math.hypot(this.vx, this.vz); }
  get turnRate(): number { return this.turn; } // rad/s, + right
  get mass(): number { return this.spec.mass ?? 1450; }
  place(t: Track, s: number, d: number): void { const p = t.at(s, d); Object.assign(this, { x: p.x, z: p.z, h: p.h, vx: 0, vz: 0, yaw: 0, turn: 0, idx: -1, lap: 0, y: 0, vy: 0, air: 0, deck: -1, burst: 0, turning: 0, whirl: 0 }); this.locate(t); this.last = this.s; }
  /** Metres since the start line of lap one; negative on the grid. */
  progress(t: Track): number { return this.lap * t.length + this.s; }
  private readonly found: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 };
  private locate(t: Track): Near { const n = t.near(this.x, this.z, this.idx, this.found); this.idx = n.i; this.s = n.s; this.d = n.d; return n; }

  step(dt: number, t: Track, inp: Input): void {
    this.untouched = inp.steer || inp.brake || inp.nitro || inp.hand ? 0 : this.untouched + dt;
    this.spun = Math.max(0, this.spun - dt); this.bumped = Math.max(0, this.bumped - dt);
    this.brim = this.nitro >= 0.995 ? 0.45 : this.brim - dt; // the second tap comes a moment after the first has begun to drain the bar
    this.turnWait = Math.max(0, this.turnWait - dt); if (this.burst > 0) this.burst = Math.max(0, this.burst - dt);
    if (this.y > 0 && this.deck < 0) return this.fly(dt, t, inp);
    if (this.spin > 0) { this.turning = this.whirl = this.burst = 0; this.spinOut(dt, t); return this.ramp(dt, t); }
    if (inp.burst && this.brim > 0 && this.burst <= 0 && this.speed > 15) { this.burst = BURST; this.nitro = this.brim = 0; this.bursts++; }
    if (inp.turn && this.turning <= 0 && this.canTurn(t, inp)) { this.turning = TURN.time; this.turnWait = TURN.wait; this.turnWay = Math.sign(inp.steer) || 1; this.nitro -= TURN.cost; this.turns++; }
    if (this.turning > 0) { // the car goes on as it was going while the body comes round
      this.comeRound(dt);
      this.hold.throttle = inp.throttle; inp = this.hold; const k = Math.exp(-dt * 0.1); this.vx *= k; this.vz *= k;
    }
    const sp = this.spec, fx = -Math.sin(this.h), fz = -Math.cos(this.h), u = this.vx * fx + this.vz * fz, w = this.vz * fx - this.vx * fz, h0 = this.h; // w: sideways, + right
    let v = Math.hypot(u, w); const fwd = u > 6 && u > v * 0.3;
    // Pedals and wheel take a moment: the pads press in, the wheel winds on slower than it comes back.
    this.braking = inp.brake > 0.1; this.pedal += clamp(inp.brake - this.pedal, -dt * 12, dt * 9);
    const back = Math.abs(inp.steer) < Math.abs(this.steer) || inp.steer * this.steer < 0;
    this.steer += clamp(inp.steer - this.steer, -dt * (back ? 9 : 8), dt * (back ? 9 : 8));
    this.boosting = ((inp.nitro && this.nitro > 0) || this.burst > 0) && u > 5;
    if (this.boosting && this.burst <= 0) this.nitro = Math.max(0, this.nitro - dt * 0.28);

    // Drift: brake with the wheel fully over (a stab, or held down) lets the tail go; countersteer, or letting go of the wheel, catches it.
    // Deliberate only: the wheel is already hard over, then the brake is stabbed. Braking first and turning after just brakes.
    this.full = Math.abs(inp.steer) > 0.95 && inp.steer * this.full >= 0 ? this.full + Math.sign(inp.steer) * dt : 0; this.stab = inp.brake > 0.9 ? this.stab + dt : 0;
    let beta = fwd ? wrap(Math.atan2(-this.vx, -this.vz) - this.h) : 0; // nose right of where the car is going: +
    if (!this.sliding && u > 17 && this.stab > 0.08 && this.stab < (this.spec.wet ? 0.45 : 0.3) && Math.abs(this.full) - this.stab > 0.04 && Math.abs(this.steer) > 0.75) { this.sliding = Math.sign(this.steer); this.off = this.counter = 0; }
    // The easy way in: the wheel was already hard over, and the brake is then held down. Braking before turning never does it, so braking for a bend is left alone.
    if (!this.sliding && u > 25 && this.stab >= 0.4 && this.stab - dt < 0.4 && Math.abs(this.full) - this.stab > 0.35 && Math.abs(this.steer) > 0.75) { this.sliding = Math.sign(this.steer); this.off = this.counter = 0; }
    if (this.sliding) {
      this.off = Math.abs(inp.steer) < 0.5 ? this.off + dt : 0; this.counter = inp.steer * this.sliding < -0.5 ? this.counter + dt : 0;
      const k = t.k[(this.idx + Math.round(v * 0.15)) % t.k.length], open = Math.abs(k) < 0.004; // the bend is over: catch it sooner
      const long = this.spec.wet ? 1.45 : 1; // water lets the slide run on
      // The other button into a bend the other way flicks the tail across: one long slide, not two short ones.
      if (this.counter > 0.12 && t.k[(this.idx + Math.round(v * 0.25)) % t.k.length] * this.sliding < -0.006) { this.sliding = -this.sliding; this.off = this.counter = 0; }
      // A thumb shaping the line taps, so letting go has to last to mean it.
      if (this.off > (open ? 0.28 : 0.45) * long || this.counter > (open ? 0.18 : 0.4) * long || u < 14 || !fwd) {
        if (u >= 14 && fwd && this.driftLevel) { this.boostLevel = this.driftLevel; this.driftBoosts++; this.sling = Math.max(this.sling, PULL[this.driftLevel - 1]); } // a short pull out of a well held one
        this.sliding = 0; this.self = this.turn + this.yaw; // carry the swing over: no snap
      } else {
        this.driftTime += dt; if (this.hit > 0.25) this.charge = 0; else this.charge += dt * Math.min(1, Math.abs(beta) / 0.4);
        this.driftLevel = this.charge >= LEVELS[2] ? 3 : this.charge >= LEVELS[1] ? 2 : this.charge >= LEVELS[0] ? 1 : 0;
      }
    }
    if (!this.sliding) this.driftTime = this.driftLevel = this.charge = 0;
    // Along the road: tyre-limited off the line, then engine power against air drag; a short torque cut on each change.
    const e = sp.engine, aero = sp.aero ?? 1, roll = 0.35, spin = v < 14 && inp.throttle > 0.5 ? 1 - v / 14 : 0;
    if (this.manual) { if (inp.gearUp) this.ask = 1; else if (inp.gearDown) this.ask = -1; }
    let a = inp.throttle * (1 - WALL.stun * this.hit) * Math.min(e * (1 - 0.1 * spin), (e * KNEE) / Math.max(v, 1)) * (this.shift < 0.13 && this.gear > 1 ? 0.2 : 1) * (this.manual ? this.pull(v) : 1);
    if (this.sliding) a *= Math.max(0.3, 1 - 1.05 * Math.abs(beta));
    else if (sp.wet && v < 45) a *= 1 - 0.13 * Math.abs(this.steer); // rear tyres spin a little out of a corner
    a += this.draft * 1.4 * inp.throttle;
    if (this.sling > 0) { this.sling -= dt; a += 4.5 * inp.throttle; }
    if (this.recover > 0) { this.recover -= dt; a *= 1.2; } // gathering it up after a big hit
    if (this.boosting) a += (this.burst > 0 ? BURST_PULL : 6.5) * clamp((sp.top * (this.burst > 0 ? 1.22 : 1.14) - v) / (sp.top * 0.18), 0, 1);
    let resist = ((e * KNEE) / sp.top - roll) * aero * (v / sp.top) ** 2 * (1 - 0.55 * this.draft) + roll;
    if (inp.throttle < 0.05) resist += 1.2 + 0.25 * (GEARS - this.gear); // engine braking
    const stop = this.pedal * (sp.brake ?? 14) * BITE * (sp.wet ? WET_BITE : 1) * (this.sliding ? 0.45 : 1);
    if (this.sliding) resist += 7 * Math.sin(beta) ** 2 + 1.2;

    let ax = 0; // lateral acceleration, + right
    if (!fwd) { // parking speeds and reverse: the car goes where it points
      let q = u + (a - (u > 0.3 ? resist + stop : 0)) * dt; if (u <= 1 && inp.brake > 0) q = u - inp.brake * 5 * dt;
      q = Math.max(-8, q); if (inp.throttle < 0.05 && inp.brake < 0.05 && Math.abs(q) < 0.4) q = 0;
      this.turn = this.steer * turnLimit(q, sp) * Math.sign(q || 1); this.h -= this.turn * dt;
      const lat = w * Math.exp(-dt * 10), gx = -Math.sin(this.h), gz = -Math.cos(this.h); this.vx = gx * q - gz * lat; this.vz = gz * q + gx * lat; ax = this.turn * q; v = Math.abs(q);
    } else {
      let dir = this.h + beta; // heading of travel
      const limit = turnLimit(v, sp), grip = sp.grip * (sp.wet ? WET_GRIP : 1) * (1 + 0.1 * (v / sp.top) ** 2);
      v = Math.max(0, v + (a - resist - stop) * dt);
      if (this.sliding) {
        // The wheel sets both the angle and the line: into the slide is deeper and tighter, away from it is shallower and wider.
        const sd = this.sliding, into = this.steer * sd, want = sd * clamp(0.36 + 0.2 * into + 0.08 * this.pedal, 0.14, 0.62) * (sp.drift ?? 1) * (sp.wet ? 1.12 : 1);
        // Left alone the slide follows the bend it is in; the wheel tightens or opens that line.
        const bend = Math.max(0, t.k[(this.idx + Math.round(v * 0.1)) % t.k.length] * sd) * v, max = grip / Math.max(v, 14), rate = clamp(bend + max * (0.1 + (into > 0 ? 0.65 : 0.55) * into), -0.3, max * 1.05);
        const nx = this.idx % t.n, out = this.d + (this.vz * t.tx[nx] - this.vx * t.tz[nx]) * 0.4, ease = t.bypass.length && t.way(this.s) ? 0 : Math.sign(out) * clamp((Math.abs(out) - 3.5) * 0.05, 0, 0.3); // carried towards a wall, the line eases back in
        this.turn += (sd * rate - ease - this.turn) * Math.min(1, dt * 9); beta += (want - beta) * Math.min(1, dt * (sp.wet ? 4.6 : 5.6) * (sp.drift ?? 1));
        dir -= this.turn * dt; this.h = dir - beta; ax = this.turn * v;
        this.nitro = Math.min(1, this.nitro + dt * 0.3 * (Math.abs(beta) / 0.5) * Math.min(1.4, v / 45));
      } else {
        // Turning in: the car takes a moment to take up its weight; a loaded nose (braking) answers quicker and turns harder.
        const load = clamp(-this.longG, 0, 1.2);
        const top = Math.min(limit * (1 + 0.14 * load), Math.abs(v) * 0.11);
        // Two buttons are all or nothing, so the car takes a share of the bend itself; the thumbs choose the line.
        const n = t.k.length, kk = t.k[(this.idx + Math.round(v * 0.1)) % n], bend = kk * v * this.assist * tight(kk);
        // Strong help eases the car back from the edge of the road while the thumbs are off (never in a side lane, where the edge is not a wall)
        const edge = this.guard && Math.abs(this.steer) < 0.3 && !t.way(this.s) ? clamp((Math.abs(this.d) - (ROAD / 2 - 3.4)) / 2.4, 0, 1) * -Math.sign(this.d) * this.guard * 0.45 * top : 0;
        let cmd = clamp(this.steer * top + bend * (1 - 0.5 * Math.abs(this.steer)) + edge, -top, top);
        if (cmd * beta < 0) cmd = Math.sign(cmd) * Math.max(0, Math.abs(cmd) - Math.abs(this.self)); // the straightening nose counts towards what the wheel asks: no whip, and no dead wheel
        const tau = (0.07 + 0.07 * Math.min(1, v / sp.top)) * (1 - 0.25 * load);
        this.turn += (cmd - this.turn) * Math.min(1, dt / tau);
        // The nose swings, the tyres pull the line of travel after it, and a big angle straightens itself.
        this.self += ((Math.abs(beta) > 0.1 ? (Math.abs(beta) - 0.1) * Math.sign(beta) * 4 : 0) - this.self) * Math.min(1, dt * 9);
        this.h -= (this.turn - this.self) * dt;
        const lean = (this.turn / Math.max(limit, 0.1)) * 0.022 * (1 + 1.6 * load), pull = clamp(wrap(this.h + lean - dir) * 11, -(grip * 1.15) / Math.max(v, 6), (grip * 1.15) / Math.max(v, 6));
        dir += pull * dt; ax = -pull * v; v = Math.max(0, v - Math.abs(ax) * 0.045 * dt);
        // Hands off on a straight: the car settles along the road, so a tap is a nudge and not a new heading.
        if (inp.steer === 0 && Math.abs(beta) < 0.1) {
          const i = this.idx, err = wrap(Math.atan2(-t.tx[i % t.n], -t.tz[i % t.n]) - this.h), calm = Math.max(0, 1 - Math.abs(t.k[i % t.n]) * 500);
          if (Math.abs(err) < 0.14) { const c = err * calm * dt * 0.9; this.h += c; dir += c; }
        }
      }
      this.vx = -Math.sin(dir) * v; this.vz = -Math.cos(dir) * v;
    }
    // Facing the wrong way with the wheel let go: the car brings itself round.
    if (inp.steer === 0 && !this.sliding && v < 25) { const i = this.idx % t.n, back = wrap(Math.atan2(-t.tx[i], -t.tz[i]) - this.h); if (Math.abs(back) > 2) this.h += clamp(back, -dt * 1.8, dt * 1.8); }
    if (this.recover > 0 && !inp.brake) { const i = this.idx % t.n, err = wrap(Math.atan2(-t.tx[i], -t.tz[i]) - this.h); this.h += clamp(err, -dt * 3.2, dt * 3.2); this.turn = 0; }
    if (this.kick) { this.h += this.kick * dt; this.kick *= Math.exp(-dt * 5); if (Math.abs(this.kick) < 0.01) this.kick = 0; }
    this.yaw = wrap(this.h - h0) / dt;
    this.x += this.vx * dt; this.z += this.vz * dt; this.roll += ((this.vx * -Math.sin(this.h) + this.vz * -Math.cos(this.h)) * dt) / 0.372;

    const k = Math.min(1, dt * 9), angle = fwd ? Math.abs(beta) : 0;
    this.latG += (ax / 9.81 - this.latG) * k; this.longG += ((v - Math.hypot(u, w)) / dt / 9.81 - this.longG) * k;
    this.drift = clamp((angle - 0.07) / 0.3, 0, 1);
    this.slip += (clamp(Math.max((angle - 0.05) / 0.45, spin * 0.8, this.turning > 0 ? 1 : 0, this.pedal > 0.8 && v > 10 ? 0.25 : 0), 0, 1) - this.slip) * k;
    this.nitro = Math.min(1, this.nitro + (this.boosting ? 0 : dt * 0.022));
    this.box(dt, v, inp.throttle, spin); this.hit = Math.max(0, this.hit - dt * 3); this.scrape = Math.max(0, this.scrape - dt * 6); this.walls(t, dt); this.count(t); this.ramp(dt, t);
  }
  /** Deliberate and safe only: at speed, on a straight, the wheel near the middle and not sliding, with the nitro to pay for it. */
  private canTurn(t: Track, inp: Input): boolean {
    if (this.turnWait > 0 || this.nitro < TURN.cost || this.speed < 28 || this.y > 0 || this.sliding || this.drift > 0.1 || Math.abs(inp.steer) > 0.5) return false;
    for (let m = 0; m < this.speed * 2.2; m += 4) if (Math.abs(t.k[Math.floor((this.s + m) / t.step) % t.n]) > 0.005) return false; // a bend ahead: that brake is for the bend
    return true;
  }
  /** Off a ramp: a ballistic arc. The tyres have nothing to push on; the wheel only trims the nose a little. */
  private fly(dt: number, t: Track, inp: Input): void {
    this.air += dt; this.vy -= GRAVITY * dt; this.y += this.vy * dt;
    const v = this.speed, k = v > 1 ? Math.max(0, v - AIR_DRAG * dt) / v : 1; this.vx *= k; this.vz *= k; // never gaining on a car that stayed down with its foot in
    if (this.jumped !== 'low' && v > 1) { // a long flight is brought gently along the road, so a slightly crooked run up does not end in a wall
      const i = this.idx % t.n, to = Math.atan2(-t.tx[i], -t.tz[i]) + clamp(this.d * 0.008, -0.05, 0.05), a = clamp(wrap(to - Math.atan2(-this.vx, -this.vz)), -dt * 0.3, dt * 0.3), c = Math.cos(a), n = Math.sin(a), vx = this.vx;
      this.vx = vx * c + this.vz * n; this.vz = this.vz * c - vx * n; this.h += a;
    }
    this.steer += clamp(inp.steer - this.steer, -dt * 8, dt * 8); this.h -= this.steer * TRIM * dt;
    this.x += this.vx * dt; this.z += this.vz * dt; this.roll += (v * dt) / 0.372;
    this.turn = this.self = this.kick = this.yaw = this.sliding = this.driftTime = this.driftLevel = this.charge = this.pedal = this.drift = this.slip = this.latG = this.longG = 0; if (this.turning > 0) this.comeRound(dt); /* a turn begun before the lip is finished in the air */ this.boosting = this.burst > 0; this.braking = inp.brake > 0.1;
    this.nitro = Math.min(1, this.nitro + dt * 0.022);
    this.box(dt, v, inp.throttle, 0); this.hit = Math.max(0, this.hit - dt * 3); this.scrape = Math.max(0, this.scrape - dt * 6); this.walls(t, dt); this.count(t);
    if (this.y > 0) return;
    // Down on the springs; only a crooked landing costs speed
    const off = Math.abs(wrap(Math.atan2(-this.vx, -this.vz) - this.h)), over = Math.max(0, off - 0.1), keep = 1 - Math.min(0.1, over * 0.35); this.vx *= keep; this.vz *= keep;
    this.y = this.vy = 0; this.lastAir = this.air; this.air = 0; this.landings++; this.hit = Math.max(this.hit, Math.min(0.5, 0.22 + over));
  }
  /** Climbing a deck from its foot, leaving the lip, or meeting its side or back, which deflect and never trap. */
  private ramp(dt: number, t: Track): void {
    if (!t.ramps?.length) return;
    const tx = t.tx[this.idx % t.n], tz = t.tz[this.idx % t.n], along = this.vx * tx + this.vz * tz, L = t.length;
    if (this.deck >= 0) {
      const r = t.ramps[this.deck], u = ((this.s - r.s + L * 1.5) % L) - L / 2;
      if (Math.abs(this.d - r.d) > r.half + 0.3) { this.deck = -1; this.vy = 0; this.air = dt; this.hang = 0; this.jumped = 'low'; return; } // off the side: it drops
      if (u < 0) { this.deck = -1; this.y = 0; return; } // rolled back off the foot
      if (u < r.len) { this.y = Math.max(0.001, (r.high * u) / r.len); return; }
      const up = launch(r.kind, r.high, this.speed, this.boosting); this.deck = -1; this.y = r.high; this.air = dt; this.vy = up.vy; this.hang = up.hang;
      return;
    }
    for (let i = 0; i < t.ramps.length; i++) {
      const r = t.ramps[i], u = ((this.s - r.s + L * 1.5) % L) - L / 2; if (u < -0.3 || u > r.len) continue;
      const dd = this.d - r.d, wide = r.half + 0.8 - Math.abs(dd); if (wide <= 0) continue;
      if (along > 0 && u - along * dt < 0.5 && Math.abs(dd) < r.half + 0.25) { this.deck = i; this.jumped = r.kind; this.y = Math.max(0.001, (r.high * u) / r.len); return; }
      const side = Math.sign(dd) || 1, move = Math.min(wide, 14 * dt) * side; this.x -= tz * move; this.z += tx * move; this.d += move;
      const across = this.vz * tx - this.vx * tz; if (across * side < 0) { this.vx += tz * across; this.vz -= tx * across; }
    }
  }
  /** Knocked round: one turn while the speed bleeds off, then pointed down the road again. */
  /** The body on its way round in a full turn; also for another player's car, which is placed and not simulated. */
  comeRound(dt: number): void { this.turning = Math.max(0, this.turning - dt); const p = 1 - this.turning / TURN.time; this.whirl = this.turning ? this.turnWay * Math.PI * 2 * p * p * (3 - 2 * p) : 0; }
  private spinOut(dt: number, t: Track): void {
    this.spin -= dt; this.h += this.spinDir * dt * Math.PI; const k = Math.exp(-dt * 0.6); this.vx *= k; this.vz *= k;
    this.x += this.vx * dt; this.z += this.vz * dt; this.slip = 1; this.boosting = false; this.sliding = this.driftTime = this.driftLevel = 0;
    this.box(dt, this.speed, 0, 0); this.hit = Math.max(0, this.hit - dt * 3); this.walls(t, dt); this.count(t);
    if (this.spin <= 0) { const i = this.idx % t.n; this.h = Math.atan2(-t.tx[i], -t.tz[i]); this.turn = this.self = this.kick = 0; const v = Math.max(8, this.speed); this.vx = t.tx[i] * v; this.vz = t.tz[i] * v; }
  }
  /** Manual gearbox: the share of the pull left in this gear at this speed: none past the top of the gear (the limiter), less below its range. */
  private pull(v: number): number { const cut = (g: number): number => GEAR_TOP[g] * this.spec.top, lo = this.gear === 1 ? 0 : cut(this.gear - 1) * 0.62; return v > cut(this.gear) * 1.03 ? 0 : v < lo ? 0.45 + 0.55 * (v / Math.max(lo, 1)) : 1; }
  /** Gear 1 to 6 and rev 0 to 1 from speed; a change also cuts the pull for a moment. */
  private box(dt: number, v: number, throttle: number, spin: number): void {
    this.throttle = throttle; this.shift += dt; const cut = (g: number): number => GEAR_TOP[g] * this.spec.top;
    if (this.manual) { if (this.ask && this.shift > 0.12) { const g = Math.min(GEARS, Math.max(1, this.gear + this.ask)); if (g !== this.gear) { this.gear = g; this.shift = 0; } } this.ask = 0; }
    else if (this.gear < GEARS && v > cut(this.gear) && this.shift > 0.25) { this.gear++; this.shift = 0; } else if (this.gear > 1 && v < cut(this.gear - 1) * 0.86 && this.shift > 0.25) { this.gear--; this.shift = 0; }
    const lo = this.gear === 1 ? 0 : cut(this.gear - 1) * 0.62; this.rev = clamp(0.12 + (0.88 * (v - lo)) / (cut(this.gear) - lo) + spin * throttle * 0.45, 0, 1);
  }
  /** Both ends of the car against the barriers: it slides along them and pays for the angle it arrived at. */
  walls(t: Track, dt = 0): void {
    const n = this.locate(t), fx = -Math.sin(this.h), fz = -Math.cos(this.h), across = fz * n.tx - fx * n.tz; // metres of d per metre of nose
    const way = t.bypass.length ? t.way(n.s) : undefined;
    let over = -0.08, sg = 0, lean = 0; // within a few centimetres still counts: the nose keeps turning away
    if (way) { // the road, the island and the lane behind it: the car is held between the two edges it is between
      const sd = way.side, [lo, hi, lane] = between(way, n.s, n.d * sd, EDGE), isle = island(way, n.s), split = isle > 0, nose = Math.min(1, isle / 1.05); // at its tip the island pushes a car aside bit by bit
      for (const p of SPINE) { const e = (n.d + p * across) * sd, m = p ? 0.9 : 1.05, a = e - hi + (split && !lane ? m * nose : m), b = lo + (lane ? m * nose : m) - e; if (a > over) { over = a; sg = sd; } if (b > over) { over = b; sg = -sd; } }
      if (sg === sd) lean = split && !lane ? island(way, n.s) - island(way, n.s + 1) : outer(way, n.s + 1) - outer(way, n.s); else if (sg && lane) lean = island(way, n.s + 1) - island(way, n.s);
      lean *= sd; // how far that edge moves to the right for each metre of road
    } else { const hw = typeof t.halfAt === 'function' ? t.halfAt(n.s) : ROAD / 2 /* a test's bare straight */, k = hw / (ROAD / 2); for (const p of SPINE) { const d = n.d * k + p * across, o = Math.abs(d) - (hw - (p ? 0.9 : 1.05)); if (o > over) { over = o; sg = Math.sign(d); } } } // in metres on the ground, where the kerb stands at this width
    if (!sg) return;
    const unit = 1 / Math.hypot(1, lean), wx = (n.tx - n.tz * lean) * unit, wz = (n.tz + n.tx * lean) * unit; // the way the barrier runs
    const nx = -wz * sg, nz = wx * sg, deep = Math.max(0, over); this.x -= nx * deep; this.z -= nz * deep; this.d -= deep * sg;
    const out = this.vx * nx + this.vz * nz; let ax = this.vx - nx * out, az = this.vz - nz * out; const along = Math.hypot(ax, az);
    // Friction: a share of the blow plus a steady rub; a square hit costs much more than a glance.
    const blow = out > 1.5 ? out : 0, lost = Math.min(along * 0.82, Math.max(0, blow - WALL.from) * WALL.blow + Math.max(0, blow - 10) * 0.3 + (this.scrape < 0.1 && blow ? along * Math.min(WALL.first, along * 0.004) : 0) + (1.5 + Math.min(14, along * 0.4)) * dt), keep = along > 0.01 ? (along - lost) / along : 0; ax *= keep; az *= keep;
    const rest = out > 0 ? -out * 0.12 : out; this.vx = ax + nx * rest; this.vz = az + nz * rest;
    // The barrier turns the nose along the road, so a car can never stay pinned to it.
    const dh = wrap(Math.atan2(-wx, -wz) - this.h);
    if (fx * nx + fz * nz > 0.01 || Math.abs(dh) > 1.6) { this.h += clamp(dh, -1, 1) * Math.min(0.3, Math.max(0, out) * 0.016) + clamp(dh, -dt * 1.8, dt * 1.8); this.turn *= 1 - Math.min(0.6, Math.max(0, out) * 0.05); }
    if (out > 8) this.sliding = 0;
    if (out > 14) { // a real crash: the car rolls on a little and is brought round to the road before the pull comes back
      this.recover = 2.5; const go = Math.max(along - lost, 7); this.vx = wx * go + nx * rest; this.vz = wz * go + nz * rest;
    }
    this.scrape = Math.max(this.scrape, Math.min(1, 0.25 + along / 40)); this.hit = Math.max(this.hit, clamp(out / 12, 0, 1)); this.hitSide = Math.sign(nz * fx - nx * fz) || 1;
  }
  private count(t: Track): void { const j = this.s - this.last; if (j < -t.length / 2) this.lap++; else if (j > t.length / 2) this.lap--; this.last = this.s; }
}

const lines = new WeakMap<Track, Map<number, Float32Array>>();
/** Racing line as metres right of centre: each point is pulled towards the chord of its neighbours, inside the kerb margin. */
/** The road's half width at point i against the usual (ROAD / 2): 1 on a test's bare straight. */
const wide = (t: Track, i: number): number => (t.half ? t.half[i % t.n] / (ROAD / 2) : 1);
const racingLine = (t: Track, margin: number): Float32Array => {
  let m = lines.get(t); if (!m) lines.set(t, (m = new Map())); let off = m.get(margin); if (off) return off;
  // Worked out in metres on the ground, where the bends are, and kept the same share of the road's half from the middle whatever its width;
  // handed back in the across-the-road measure the drivers steer by (Track.near: the kerb always at ROAD / 2)
  const n = t.n, r = new Float32Array(n), k = (i: number): number => wide(t, i);
  for (const span of [24, 16, 10, 6]) for (let it = 0; it < 120; it++) for (let i = 0; i < n; i++) {
    const a = (i + n - span) % n, b = (i + span) % n;
    const mx = (t.x[a] - t.tz[a] * r[a] + t.x[b] - t.tz[b] * r[b]) / 2 - t.x[i], mz = (t.z[a] + t.tx[a] * r[a] + t.z[b] + t.tx[b] * r[b]) / 2 - t.z[i];
    const most = Math.min(margin * k(i), (ROAD / 2) * k(i) - 2.2 - 25 * Math.abs(t.k[i]) * clamp((5.7 - (ROAD / 2) * k(i)) / 0.5, 0, 1)); // and never closer than 2.2 m to the kerb, however narrow the street, and on the narrowest lanes more in a tight bend, where the car's nose and tail swing out over its line
    r[i] = clamp(r[i] + 0.5 * (-mx * t.tz[i] + mz * t.tx[i] - r[i]), -most, most);
  }
  off = r.map((v, i) => v / k(i)); m.set(margin, off); return off;
};
/** Speed for each point of a line: what the corner allows, then backwards so there is room to brake. */
const speeds = (t: Track, off: Float32Array, corner: number, brake: number): Float32Array => {
  // the line is given across the road as the drivers steer (the kerb at ROAD / 2); the bend it makes is measured on the ground: on a narrow street the same line is tighter
  const n = t.n, H = ROAD / 2, g = (i: number): number => { const d = off[i], a = Math.abs(d); return a <= H ? d * wide(t, i) : Math.sign(d) * (a - H + H * wide(t, i)); };
  const px = (i: number): number => t.x[i] - t.tz[i] * g(i), pz = (i: number): number => t.z[i] + t.tx[i] * g(i), v = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const a = (i + n - 6) % n, b = (i + 6) % n, ux = px(i) - px(a), uz = pz(i) - pz(a), wx = px(b) - px(i), wz = pz(b) - pz(i);
    const k = Math.abs(Math.atan2(ux * wz - uz * wx, ux * wx + uz * wz)) / ((Math.hypot(ux, uz) + Math.hypot(wx, wz)) / 2);
    v[i] = Math.min(95, Math.sqrt(corner / Math.max(k, 1e-4)));
  }
  for (let r = 0; r < 2; r++) for (let i = n - 1; i >= 0; i--) v[i] = Math.min(v[i], Math.sqrt(v[(i + 1) % n] ** 2 + 2 * brake * t.step));
  return v;
};

/** Metres along the road from one car to another, the short way round. */
const gap = (t: Track, c: CarSim, o: CarSim): number => ((o.s - c.s + t.length * 1.5) % t.length) - t.length / 2;
/** Where a car will be across the road in a moment. */
const across = (t: Track, o: CarSim): number => o.d + (o.vz * t.tx[o.idx % t.n] - o.vx * t.tz[o.idx % t.n]) * 0.35;
/** Is a third car already where a pass would go? */
const taken = (t: Track, c: CarSim, all: CarSim[], lane: number, past: CarSim): boolean => { for (const p of all) { if (p === c || p === past) continue; const g = gap(t, c, p); if (g > -7 && g < 20 && Math.abs(across(t, p) - lane) < 2.3) return true; } return false; };

/** How a driver races: the aggressive one leans on you, the clean one leaves room, the drifter hangs the tail out in bends. */
export type Style = 'aggressive' | 'clean' | 'drifter';
export const STYLES: readonly Style[] = ['aggressive', 'clean', 'drifter'];
/** Curvature m metres ahead of a car: a plain function, so the drifter allocates nothing at 120 Hz. */
const ahead = (t: Track, c: CarSim, m: number): number => t.k[Math.floor((c.s + m) / t.step) % t.n];
export class Rival {
  // refilled every step, so three drivers at 120 Hz leave no garbage
  private readonly out: Input = { steer: 0, throttle: 0, brake: 0, nitro: false }; private readonly aim = { x: 0, z: 0, h: 0 };
  private line?: Float32Array; private pace?: Float32Array; /** the same with every bypass taken */ private lineB?: Float32Array; private paceB?: Float32Array; /** the bypass decided on, or passed by */ private via?: Bypass; private seen?: Bypass; /** 1: takes every bypass, 0: none; otherwise by temper */ keen = -1; private shift = 0; private pass = 0; private passUntil = 0; private slipUntil = 0; private slipKind = 0; private nextSlip = 0; private rnd: number; private flick = 0; private since = 0; private band = 0; private catch = 0; private skip = false; private settle = 0; private side = 0; private calm = 0; private clock = 0;
  /** skill about 0.85 to 1.05. lane: which side of the line this driver likes. seed 0: never makes mistakes. */
  constructor(readonly car: CarSim, readonly skill: number, private readonly lane: number, private readonly seed = 0, readonly style: Style = 'clean') { this.rnd = seed | 0; this.nextSlip = seed ? 6 + this.random() * 20 : 1e9; }
  private random(): number { this.rnd = (this.rnd + 0x6d2b79f5) | 0; let t = Math.imul(this.rnd ^ (this.rnd >>> 15), 1 | this.rnd); t ^= t + Math.imul(t ^ (t >>> 7), 61 | t); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }
  /** Some way before the kerb opens a driver makes up its mind: the bold one goes for the short way more often. */
  /** Is somebody where a car would cross to get into the lane? */
  private blocked(t: Track, w: Bypass, all: CarSim[], traffic: Vehicle[]): boolean {
    const c = this.car, e = c.d * w.side; for (const o of all) { if (o === c || o.d * w.side < e - 0.5) continue; const g = gap(t, c, o); if (g > -11 && g < 9 + Math.max(0, c.speed - o.speed) * 1.5) return true; }
    for (const o of traffic) { if (o.d * w.side < 1) continue; const g = ((o.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (g > -8 && g < 14 + Math.max(0, c.speed - o.dir * o.v) * 2.2) return true; }
    return false;
  }
  private choose(t: Track, all: CarSim[], traffic: Vehicle[]): void {
    const c = this.car; if (this.via && ((c.s - this.via.b + t.length * 1.5) % t.length) - t.length / 2 > 0) this.via = undefined;
    const w = t.way(c.s); if (w && island(w, c.s) > 0) { this.via = c.d * w.side > (ROAD / 2 + w.near) / 2 ? w : undefined; if (this.via) this.plan(t); } // beside the island the side the car is on decides, chosen or shoved
    else if (this.via) { const u = c.s - this.via.a; if ((u > 44 && u < 60 && c.d * this.via.side < 7.5) || (u > -25 && u < 12 && this.seed && this.keen < 1 && this.blocked(t, this.via, all, traffic))) this.via = undefined; } // held out by others: too late, stay on the road
    for (const b of t.bypass) {
      const g = b.a - c.s; if (g < 0 || g > 60) { if (this.seen === b && g < -60) this.seen = undefined; continue; } if (this.seen === b) continue;
      this.seen = b; if (!(this.keen < 0 ? !!this.seed && this.random() < (this.style === 'aggressive' ? 0.55 : 0.3) : this.keen)) continue;
      this.plan(t); this.via = b;
    }
  }
  private open = 0;
  /** Traffic keeps its lane, so each vehicle soon to be met closes a strip of road. Leaves in `open` the free spot nearest to where
   *  the driver wanted to be and is, and answers the seconds to the first vehicle that made it move (9: the way wanted is clear). */
  private around(t: Track, all: CarSim[], traffic: Vehicle[], want: number, mine: number): number {
    const c = this.car, v = c.speed, L = t.length, CLEAR = 2.9, SOON = 2.6;
    const till = (o: Vehicle): number => { const g = ((o.s - c.s + L * 1.5) % L) - L / 2; return g < -5.5 || g > 170 ? 9 : Math.max(0, g - 5) / Math.max(5, v - o.dir * o.v); };
    let first = 9; for (const o of traffic) if (Math.abs(o.d - want) < CLEAR || Math.abs(o.d - mine) < 2.2) { const s = till(o); if (s < SOON) first = Math.min(first, s); }
    if (first >= 9) return 9;
    let best = Infinity;
    for (let i = -1; i < traffic.length * 2; i++) {
      let x = want; if (i >= 0) { const o = traffic[i >> 1]; if (till(o) >= SOON) continue; x = o.d + (i & 1 ? CLEAR : -CLEAR); }
      if (Math.abs(x) > 6.2) continue;
      let cost = Math.abs(x - want) * 0.5 + Math.abs(x - mine);
      for (const o of traffic) {
        const s = till(o); if (s >= SOON) continue;
        if (Math.abs(o.d - x) < CLEAR - 0.05) cost += 40 / (s + 0.3);
        else if (s < 0.9 && (o.d - mine) * (o.d - x) < 0) cost += 60; // getting there would mean crossing its nose
      }
      for (const o of all) if (o !== c && Math.abs(gap(t, c, o)) < 7 && Math.abs(across(t, o) - x) < 2.2) cost += 9;
      if (cost < best) { best = cost; this.open = x; }
    }
    return first;
  }
  /** The line and the speeds with every bypass taken, worked out once. */
  private plan(t: Track): void {
    if (this.lineB) return; const c = this.car, n = (this.lineB = this.line!.slice()); for (let i = 0; i < t.n; i++) { const w = t.way(i * t.step); if (w) n[i] = through(w, i * t.step, n[i]); }
    this.paceB = speeds(t, n, c.spec.grip * (c.spec.wet ? WET_GRIP : 1) * 0.74 * this.skill ** 2, (c.spec.brake ?? 14) * BITE * (c.spec.wet ? WET_BITE : 1) * 0.77 * this.skill);
  }
  drive(t: Track, all: CarSim[], player: CarSim, time: number, traffic: Vehicle[] = []): Input {
    // two metres of real road kept to the kerb: on a narrow street that is more of the across-the-road measure the drivers steer by
    const c = this.car, v = c.speed, kerb = ROAD / 2 - 2 * Math.max(1, ROAD / 2 / (t.halfAt ? t.halfAt(c.s) : ROAD / 2));
    if (c.air) { const o = this.out; o.steer = 0; o.throttle = 1; o.brake = 0; o.nitro = false; return o; } // hands off until it is down
    this.line ??= racingLine(t, clamp(4.4 + this.lane * 0.3, 3.8, 5));
    this.pace ??= speeds(t, this.line, c.spec.grip * (c.spec.wet ? WET_GRIP : 1) * 0.74 * this.skill ** 2, (c.spec.brake ?? 14) * BITE * (c.spec.wet ? WET_BITE : 1) * 0.77 * this.skill);
    const dt = clamp(time - this.clock, 0, 0.1); this.clock = time;
    if (t.bypass.length) this.choose(t, all, traffic);
    const lines = this.via ? this.lineB! : this.line, paces = this.via ? this.paceB! : this.pace, within = this.via && c.s > this.via.a + 6 && c.s < this.via.b - 6;
    if (time > this.nextSlip) { this.slipKind = this.random() < 0.5 ? 1 : -1; this.slipUntil = time + 1.1; this.nextSlip = time + 14 + this.random() * 22; }
    const slip = this.seed && !within && time < this.slipUntil ? this.slipKind : 0;
    // Aiming far across a tight bend cuts its inside, into the corner house on a narrow street: the point aimed at is kept close enough
    // that the straight line to it passes no more than 1.2 m inside the bend
    let tightest = 0; for (let o = 0; o <= 9 + v * 0.55; o += 3) tightest = Math.max(tightest, Math.abs(t.k[Math.floor((c.s + o) / t.step) % t.n]));
    const look = Math.max(6, Math.min(9 + v * 0.55, Math.sqrt(9.6 / Math.max(tightest, 1e-4)))), ai = Math.floor((c.s + look) / t.step) % t.n;
    // In a field the side a driver likes stays half a metre inside the kerb: the wide-line rival otherwise ran its exits along the barrier (Beyoglu, Balat).
    // Alone (the scripted runs that set the time and drift targets) the line is left as it was.
    const edge = all.length > 1 ? 0.5 : 0; let d = clamp(lines[ai] + this.lane * 0.3, edge - kerb, kerb - edge), hold = 99, push = 0; // hold: speed cap behind a car; push: wheel away from one alongside
    const bend = t.k[Math.floor((c.s + 30 + v) / t.step) % t.n], straight = Math.abs(bend) < 0.004 && Math.abs(t.k[c.idx]) < 0.004, mine = across(t, c);
    for (const o of all) {
      if (o === c) continue; const g = gap(t, c, o), closing = v - o.speed, od = across(t, o);
      if (g > 4.5 && g < 11 + v * 0.14 + Math.max(0, closing) * 1.8 && Math.abs(od - d) < 2.9 && closing > -2) {
        // Go round on a side that has room and is free; inside of the coming bend if both are.
        if (time > this.passUntil) {
          this.pass = 0;
          for (let n = 0, side = Math.sign(bend) || Math.sign(c.d - od) || 1; n < 2 && !this.pass; n++, side = -side) if (kerb - side * od > 2.4 && !taken(t, c, all, od + side * 3.2, o)) this.pass = side;
        }
        this.passUntil = time + 0.8;
        if (g < 10 + Math.max(0, closing) * 1.5 && (Math.abs(od - mine) < 2.4 || !this.pass)) hold = Math.min(hold, o.speed + (g - 6.4) * 0.9); // not clear yet: stay behind
      }
      const beside = Math.abs(g) <= 10;
      if (beside || (time < this.passUntil && this.pass && g > 0 && g < 30)) { // alongside, or going round: leave the other car its width
        const side = beside ? Math.sign(mine - od) || Math.sign(this.lane) : this.pass;
        const room = this.style === 'aggressive' && o === player ? 2.3 : 3.2; // the aggressive one does not give you your width
        if (side * (d - od) < room) d = od + side * room;
        if (beside) push += side * Math.max(0, room - 0.1 - side * (mine - od));
        if (beside && Math.abs(d) > kerb && g > 1) hold = Math.min(hold, o.speed - 1); // no room: the car behind gives way
      }
    }
    const dodge = traffic.length ? this.around(t, all, traffic, d, mine) : 9;
    if (dodge < 9) { // seconds to the nearest vehicle in the way: the closer, the harder the wheel goes, and a shove towards it is dropped
      const to = this.open; if (push * (to - d) < 0) push = 0; d = to; if (dodge < 2) { const soon = c.d + (mine - c.d) * 1.6; /* where the sideways speed is taking it: without this it swings past the gap */ push += clamp((to - soon) * 0.9, -2.2, 2.2) * Math.min(1, 35 / Math.max(v, 1)); }
      for (const o of traffic) { const g = ((o.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (g > 4 && g < 8 + v * 0.8 && Math.abs(o.d - mine) < 2.15) hold = Math.min(hold, o.dir > 0 ? Math.max(12, Math.sqrt(o.v ** 2 + 12 * Math.max(0, g - 7))) : Math.max(18, 14 + g * 0.45)); } // not clear of it yet: brake while moving over
    }
    // A roadblock: line up with the open side in good time
    const way = c.detour; if (way) { const g = ((way.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (g > -6 && g < 40 + v * 2) { d = way.d; if (g < 20 + v && Math.abs(way.d - mine) > 1.5) hold = Math.min(hold, 22); this.shift += clamp(d - lines[ai] - this.shift, -0.1, 0.1); } }
    // A ramp ahead: take it square down the middle, or give it a clear berth; never clip its edge. With someone alongside, go round.
    let jump = false;
    for (const r of t.ramps ?? []) {
      const g = ((r.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (g < -r.len || g > 30 + v * 1.3) continue;
      jump = true; const off = d - r.d; if (Math.abs(off) >= r.half + 1.8) continue;
      let beside = false; for (const o of all) if (o !== c && Math.abs(gap(t, c, o)) < 9 && Math.abs(across(t, o) - r.d) < r.half + 1) beside = true;
      d = !beside && Math.abs(off) < r.half + 1.8 ? r.d : r.d + (Math.sign(beside ? mine - r.d : off) || 1) * (r.half + 1.5);
      push = beside ? push : 0;
    }
    if (within) { d = lines[ai]; push = 0; jump = true; } // one car wide: no going round in there
    if (push * c.d > 0 && Math.abs(c.d) > kerb - 0.8) push = 0; // never shove itself into the barrier
    if (slip === -1 && dodge >= 9) d += bend > 0 ? -1.6 : 1.6; // runs a touch wide
    if (!within) d = clamp(d, edge - kerb, kerb - edge); const slew = dodge < 9 ? 0.25 : 0.05; this.shift += clamp(d - lines[ai] - this.shift, -slew, slew); // giving room or going round keeps the same half metre off the kerb
    const aimD = this.via ? lines[ai] + this.shift : clamp(lines[ai] + this.shift, -kerb, kerb);
    const room = this.via && edge ? outer(this.via, c.s + look + 16) - 2.4 : 99; // in a field: ahead of the lane's mouth closing
    const p = t.at(c.s + (dodge < 2 ? (9 + v * 0.55) * 0.85 : dodge < 9 ? 9 + v * 0.55 : look), /* going round something the far point is kept */ this.via && aimD * this.via.side > room ? room * this.via.side : aimD, this.aim), want = Math.atan2(-(p.x - c.x), -(p.z - c.z)), going = v > 5 ? Math.atan2(-c.vx, -c.vz) : c.h;
    // Aim at a point ahead, lean on the bend already there, and damp the swing so the wheel does not hunt.
    const turn = (-2 * Math.max(v, 8) * Math.sin(wrap(want - going))) / Math.hypot(p.x - c.x, p.z - c.z) * 1.25 - 0.25 * (c.turnRate - v * t.k[(c.idx + 4) % t.n]);
    const lead = c.progress(t) - player.progress(t), help = clamp(-lead / 3000, -0.015, 0.02); // small and only in the target speed
    // Looking half a second on: if that ends up at the barrier, turn away from it and ease off.
    const nt = c.idx % t.n, drifting = c.d + (-c.vx * t.tz[nt] + c.vz * t.tx[nt]) * 0.55, over = within ? 0 : Math.max(0, Math.abs(drifting) - kerb);
    let vmax = paces[Math.floor((c.s + v * 0.14) / t.step) % t.n] * (1 + help) * (slip === 1 ? 1.09 : 1);
    if (over > 0) vmax *= 1 - Math.min(0.12, over * 0.05);
    vmax = Math.max(8, Math.min(vmax, hold));
    // Never full lock: that with the brake is the player's drift button.
    const max = Math.max(0.05, turnLimit(v, c.spec)), kk = t.k[(c.idx + Math.round(v * 0.1)) % t.n], free = v * kk * ASSIST * tight(kk), raw = (turn - free) / max; // the car already takes a share of the bend
    const o = this.out; o.steer = clamp((turn - free * (1 - 0.5 * Math.min(1, Math.abs(raw)))) / max - Math.sign(drifting) * over * 0.22 + push * 0.35, -0.93, 0.93); o.throttle = v < vmax ? 1 : 0.2; o.brake = v > vmax + 0.8 ? Math.min(1, (v - vmax) / 5) : 0; o.nitro = straight && c.nitro > (c.boosting ? 0.1 : 0.55) && v > 30 && v < vmax - 4 && lead < 40;
    // The drifter sets up wide, flicks in and dabs the brake at a bend with room on the way out, then holds the slide on its line: tail out, seen from behind
    if (this.style === 'drifter') {
      this.calm -= dt;
      if (!this.flick && !jump && this.calm <= 0 && v > 17 && v < 33 && over === 0 && !push && Math.abs(c.d) < 3.5 && Math.abs(drifting) < kerb - 2 && v < vmax + 1) {
        // One way all through the slide and a little after (no chicane), and not already on the inside
        const k = ahead(t, c, 8 + v * 0.5), sk = Math.sign(k); let fits = Math.abs(k) > 0.007 && c.d * sk < 1 && ahead(t, c, 3) * sk > 0.0045; // already in the bend: a flick on the straight before it slides straight across the road
        for (let m = 4; fits && m < 10 + v * 1.6; m += 4) if (ahead(t, c, m) * sk < (m > 8 && m < 8 + v * 0.8 ? 0.004 : -0.002)) fits = false; // and long enough to hold a slide in
        if (fits && this.skip) { this.skip = false; this.calm = 4; } // every other bend that suits it, not each one
        else if (fits) { this.flick = sk; this.since = this.band = this.catch = 0; this.skip = true; }
      }
      // Out of the slide the car still carries some of it towards the inside: the apex is taken a metre and a half off the kerb, not on it
      if (this.settle > 0 && !this.flick) { this.settle -= dt; const lean = drifting * this.side - (kerb - 1.5); if (lean > 0) { o.steer = clamp(o.steer - this.side * lean * 0.45, -0.93, 0.93); o.nitro = false; } }
      if (this.flick) {
        this.since += dt; const sd = this.flick, s = this.since, pos = drifting * sd, angle = wrap(Math.atan2(-c.vx, -c.vz) - c.h) * sd;
        o.nitro = false; o.throttle = 1; o.brake = 0;
        if (s < 0.24) { o.steer = sd; o.brake = s >= 0.12 ? 1 : 0; } // full lock, then a stab of the brake: the tail goes
        else if (this.catch > 0) { // caught with opposite lock as long as the tail is out, not let go of
          this.catch -= dt; o.steer = -sd * clamp(angle * 2.2, 0.55, 1); if (angle < 0.1 || this.catch <= 0) { this.flick = 0; this.since = 0; this.calm = 12; this.settle = 2; this.side = sd; }
        } else {
          // Held on its line: more wheel into the slide tightens it, a touch of opposite lock opens it. Never long in between, or the car gathers it up by itself.
          const aim = clamp((lines[ai] + this.shift) * sd, 1.5 - kerb, kerb - 2.5); let into = clamp(0.15 + 0.45 * (aim - pos), -0.5, 1);
          if (Math.abs(into) < 0.5) { this.band += dt; if (this.band > 0.18) { into = into < 0 ? -0.5 : 0.5; this.band = 0; } } else this.band = 0;
          o.steer = sd * into; if (pos < aim - 1.5) o.throttle = 0.5; // off the gas a little: a tighter arc
          const open = Math.abs(ahead(t, c, v * 0.4)) < 0.004, lost = s > 0.45 && angle < 0.1, edge = pos > kerb + 0.5 || c.d * sd > kerb - 1;
          if (s > (c.spec.wet ? 0.38 : 0.55) || open || lost || edge) { this.catch = 0.45; } // in the wet the tail comes round more easily: held as long, it slid for two seconds a lap
        }
      }
    }
    return o;
  }
}

/** Pace of the three rivals, quickest first. */
const NONE: CarSim[] = [];
/** The rivals' names, winds all of them. */
export const WINDS = ['Poyraz', 'Lodos', 'Karayel', 'Meltem', 'İmbat', 'Yıldız', 'Samyeli'];
export const SKILLS = [0.945, 0.92, 0.89];
export type Phase = 'grid' | 'race' | 'finish';
export interface RaceOptions { mode?: Mode; /** driven the other way round */ reverse?: boolean; /** everyday vehicles on the road */ traffic?: boolean; /** chase: police cars */ police?: number; /** time and drift: gold, silver, bronze */ targets?: number[]; ghost?: Ghost; /** rivals, in car order */ names?: string[]; /** how each rival drives */ styles?: Style[]; /** car names, in car order with the player last, for the result table */ models?: string[]; }
/** The drag strip: metres from the line to the end, on the start straight. */
export const DRAG = 402;
export class Race {
  readonly mode: Mode; readonly targets: number[]; readonly ghost?: Ghost; readonly names: string[]; readonly models: string[];
  readonly traffic?: Traffic; readonly police?: Police; /** cones and crates; none where a target is measured */ readonly smash?: Smash; readonly drift = new DriftScore(); readonly skills = new Skills();
  /** cars still racing (knockout drops them), the ones dropped in order, when the player's race ended and the run being recorded */
  live: CarSim[]; readonly fallen: CarSim[] = []; endAt = 0; readonly record: Ghost = { t: 0, p: [], d: [] };
  readonly track: Track; readonly cars: CarSim[] = []; readonly rivals: Rival[] = []; readonly player: CarSim;
  phase: Phase = 'grid'; clock = -3.6; order: CarSim[] = []; result = 0;
  /** specs: the rivals, then the player. seed: the rivals' form and mistakes on the day. skills: the rivals, quickest first. */
  constructor(specs: Spec[] = [KAGERO, KAGERO, KAGERO, KAGERO], seed = 1, skills: readonly number[] = SKILLS, readonly laps = LAPS, place: PlaceId = 'coast', o: RaceOptions = {}) {
    this.mode = o.mode ?? 'circuit'; this.targets = o.targets ?? []; this.ghost = o.ghost; this.names = o.names ?? WINDS; this.models = o.models ?? [];
    this.track = new Track(place, !!o.reverse);
    if (this.mode !== 'time' && this.mode !== 'drift' && this.mode !== 'chase' && this.mode !== 'drag' && !o.reverse /* the jumps were placed for the forward run */) this.track.ramps.push(...rampSpots(this.track)); // targets are measured flat, and a roadblock needs clear road
    if (this.mode === 'chase') this.track.bypass.length = Math.min(1, this.track.bypass.length); // one way out is a trick, four are an escape
    const slots = [[-10, -3.2], [-17, 3.2], [-24, -3.2], [-31, 3.2], [-38, -3.2], [-45, 3.2], [-52, -3.2], [-59, 3.2]], n = specs.length - 1;
    specs.forEach((sp, i) => {
      const [s, d] = this.mode === 'drag' ? [-10, i === n ? 2.8 : -2.8] /* side by side on the line */ : slots[i === n ? Math.min(n, 5) : i < 5 ? i : i + 1] /* the player starts sixth at the furthest: in a full field two line up behind */, c = new CarSim(sp); c.place(this.track, s, n ? d : 0); c.lap = -1; this.cars.push(c);
      if (i < n) this.rivals.push(new Rival(c, (skills[i] ?? skills[2] - 0.025 * Math.min(2, i - 2)) /* from the fourth on they follow a little slower than the third */ + 0.008 * Math.sin(seed * 12.9 + i * 4.1), d, seed * 31 + i + 1, o.styles?.[i] ?? STYLES[i % STYLES.length]));
    });
    if (this.mode !== 'time' && this.mode !== 'drift' && this.mode !== 'drag') this.smash = new Smash(this.track);
    if (o.traffic) this.traffic = new Traffic(this.track, seed);
    this.player = this.cars[n]; if (this.mode === 'chase') this.police = new Police(this.track, specs[n], o.police ?? 2); this.live = [...this.cars]; this.order = [...this.cars]; this.rank();
  }
  private rank(): void { this.order.sort(this.ahead); } // in place: this runs 120 times a second
  private readonly ahead = (a: CarSim, b: CarSim): number => (a.out || b.out ? (a.out && b.out ? b.out - a.out : a.out ? 1 : -1) : a.done && b.done ? a.done - b.done : a.done ? -1 : b.done ? 1 : b.progress(this.track) - a.progress(this.track));
  position(): number { return this.order.indexOf(this.player) + 1; }
  step(dt: number, inp: Input): void {
    this.clock += dt; this.skills.step(this, inp, dt); if (this.phase === 'grid') { if (this.clock < 0) return; this.phase = 'race'; }
    this.slipstream(dt);
    for (const r of this.rivals) if (r.car.out) this.retire(r.car, dt); else r.car.step(dt, this.track, r.drive(this.track, this.live, this.player, this.clock, this.traffic?.cars));
    this.player.step(dt, this.track, this.phase === 'finish' ? { steer: this.cruise(), throttle: this.player.speed < 22 ? 0.4 : 0, brake: this.player.speed > 24 ? 0.4 : 0, nitro: false } : inp);
    // Cars, then walls, then cars again: a car squeezed against the barrier ends up in neither.
    this.police?.step(dt, this.track, this.player, this.traffic?.cars ?? [], this.clock);
    if (this.traffic) { const all = this.police ? [...this.live, ...this.police.cars] : this.live; this.traffic.step(dt, this.police ? [...all, ...this.police.block] : all); for (const c of all) this.traffic.contact(dt, c); }
    this.contacts(); for (const c of this.live) c.walls(this.track); this.contacts();
    this.ring(); this.whirled();
    this.smash?.step(dt, this.track, this.cars, this.player);
    for (const c of this.live) if (!c.done && (this.mode === 'drag' ? c.progress(this.track) >= DRAG : c.lap >= this.laps)) c.done = this.clock;
    if (this.phase === 'race') {
      this.drift.step(this.player, dt);
      if (this.mode === 'time' && this.clock >= this.record.p.length * GHOST_DT && this.record.p.length < 1200) { this.record.p.push(Math.round(this.player.progress(this.track))); this.record.d.push(Math.round(this.player.d * 10)); }
    }
    this.rank(); if (this.mode === 'knockout') this.knock();
    if (this.phase === 'race' && (this.player.done || this.player.out || (this.police && (this.police.meter >= 1 || this.clock >= CHASE_TIME)))) this.end();
  }
  /** Each time the leader completes a lap the car in last place is out. */
  private knock(): void {
    while (this.fallen.length < this.laps && this.live.length > 1 && !this.player.out && this.order[0].lap > this.fallen.length) {
      const c = this.order[this.live.length - 1]; if (c.done) break;
      this.fallen.push(c); c.out = this.fallen.length; if (c !== this.player) this.live = this.live.filter(o => o !== c); this.rank();
    }
  }
  /** Free driving ends when the player says so. */
  stop(): void { if (this.phase === 'race') this.end(); }
  private end(): void {
    const me = this.player; this.phase = 'finish'; this.endAt = this.clock; this.drift.finish();
    this.record.t = me.done;
    this.result = this.police ? chasePlace(this.police.peak) : this.mode === 'time' ? targetPlace(me.done, this.targets, false) : this.mode === 'drift' ? targetPlace(this.drift.score, this.targets, true) : (this.mode === 'duel' || this.mode === 'drag') && this.position() > 1 ? 4 : this.position();
    if (((this.mode === 'time' || this.mode === 'drift') && !this.targets.length) || this.mode === 'free') this.result = 1;
  }
  /** A car that is out pulls to the kerb, and leaves the road once nobody can see it go. */
  private retire(c: CarSim, dt: number): void {
    if (c.gone) return; const t = this.track, g = gap(t, this.player, c);
    if (g < -14 || Math.abs(g) > 110) { Object.assign(c, { gone: true, x: 1e5, z: 1e5, vx: 0, vz: 0, slip: 0, drift: 0, scrape: 0, braking: false, boosting: false }); return; }
    const p = t.at(c.s + 14, this.inLane(c) ?? (Math.sign(c.d) || 1) * 5.6), w = Math.atan2(-(p.x - c.x), -(p.z - c.z));
    c.step(dt, t, { steer: clamp(-wrap(w - c.h) * 3, -0.9, 0.9), throttle: c.speed < 9 ? 0.3 : 0, brake: c.speed > 12 ? 0.6 : 0, nitro: false });
  }
  /** The middle of the side lane for a car inside it, undefined on the road. */
  private inLane(c: CarSim): number | undefined { const w = this.track.way(c.s); return w && island(w, c.s) > 0 && c.d * w.side > (ROAD / 2 + w.near) / 2 ? (w.side * (w.near + w.far)) / 2 : undefined; }
  private cruise(): number { const c = this.player, L = this.track.length, ramp = this.track.ramps.find(r => (r.s + r.len - c.s + L) % L < 95), /* past the flag nobody means to jump: round the ramp, on the side the car is on */ p = this.track.at(c.s + 16, this.inLane(c) ?? (ramp ? ramp.d + (c.d < ramp.d ? -4.1 : 4.1) : c.d * 0.8)), w = Math.atan2(-(p.x - c.x), -(p.z - c.z)); return clamp(-wrap(w - c.h) * 3, -0.9, 0.9); }
  /** Tucked in behind a moving car there is less air to push. */
  private slipstream(dt: number): void {
    for (const c of this.live) {
      const fx = -Math.sin(c.h), fz = -Math.cos(c.h); let best = 0;
      for (const o of this.live) { if (Math.abs(o.y - c.y) > 0.9) continue; const dx = o.x - c.x, dz = o.z - c.z, l = dx * fx + dz * fz, side = Math.abs(dz * fx - dx * fz); if (o !== c && l > 3.5 && l < 30 && side < 2.4 && o.speed > 20) best = Math.max(best, Math.min(1, (30 - l) / 20) * (1 - side / 4)); }
      c.draft += (best - c.draft) * Math.min(1, dt * 3);
    }
  }
  /** A hard blow into the side, or a ram on nitro, spins the other car out. Only ever the player's doing. nx, nz: from the player to it. */
  /** The last car the player took down, for the camera. */
  downed?: CarSim;
  private wreck(o: CarSim, nx: number, nz: number, rel: number): void {
    const me = this.player; if (o.spin > 0 || o.spun > 0 || this.phase !== 'race' || this.clock < 6 || me.untouched > 2) return; // a car left alone takes nobody out
    const side = nx * Math.cos(o.h) - nz * Math.sin(o.h), mine = (me.vx * Math.cos(o.h) - me.vz * Math.sin(o.h)) * Math.sign(side); // how much of the sideways blow is the player's own
    if (this.police?.block.includes(o) || !((Math.abs(side) > 0.7 && rel > 3.8 && mine > rel * 0.55) || (me.boosting && rel > 4.8))) return;
    o.spin = 2; o.spun = 10; o.spinDir = Math.sign(side) || 1; me.nitro = Math.min(1, me.nitro + 0.15); this.downed = o; this.skills.give('wreck');
  }
  private readonly blown: number[] = [];
  /** A burst lets go: whoever is beside or just behind is eased aside, never wrecked and never stopped. */
  private ring(): void {
    for (const c of this.live) {
      const i = this.cars.indexOf(c); if (c.bursts === (this.blown[i] ?? 0)) continue; this.blown[i] = c.bursts;
      this.blow(c, this.police ? [...this.live, ...this.police.cars] : this.live);
    }
  }
  /** One car's burst eases these aside. Online the host lets another player's burst push the computer's cars this way. */
  blow(c: CarSim, onto: CarSim[]): void {
    const fx = -Math.sin(c.h), fz = -Math.cos(c.h);
    for (const o of onto) {
      const dx = o.x - c.x, dz = o.z - c.z, along = dx * fx + dz * fz, side = dx * -fz + dz * fx; if (o === c || Math.abs(o.y - c.y) > 0.9 || along > 3 || along < -9 || Math.abs(side) > 5.5) continue;
      const push = (Math.sign(side) || 1) * 3.5 * (1 - Math.hypot(along, side) / 12); o.vx += -fz * push; o.vz += fx * push;
    }
  }
  /** A car in a full turn knocks out any rival it touches. */
  private whirled(): void {
    for (const o of this.whirl(this.player, this.live)) { this.downed = o; this.skills.give('wreck'); }
  }
  /** A car in a full turn spins these round where it touches them, and which it caught. */
  whirl(me: CarSim, onto: CarSim[]): CarSim[] {
    if (me.turning <= 0 || this.phase !== 'race' || this.clock < 6) return NONE;
    const caught: CarSim[] = [];
    for (const o of onto) {
      if (o === me || o.spin > 0 || o.spun > 0 || Math.abs(o.y - me.y) > 0.9 || (o.x - me.x) ** 2 + (o.z - me.z) ** 2 > 3.8 ** 2) continue;
      o.spin = 2; o.spun = 10; o.spinDir = Math.sign(me.whirl) || 1; caught.push(o);
    }
    return caught;
  }
  private contacts(): void {
    const all = this.police ? [...this.live, ...this.police.cars, ...this.police.block] : this.live;
    for (let i = 0; i < all.length; i++) for (let j = i + 1; j < all.length; j++) {
      const a = all[i], b = all[j]; if (Math.abs(a.x - b.x) + Math.abs(a.z - b.z) > 9 || Math.abs(a.y - b.y) > 0.9) continue; // one goes over the other
      const wa = b.mass / (a.mass + b.mass), wb = 1 - wa; // the lighter car gives more ground
      for (const p of SPINE) for (const q of SPINE) {
        const dx = b.x - Math.sin(b.h) * q - a.x + Math.sin(a.h) * p, dz = b.z - Math.cos(b.h) * q - a.z + Math.cos(a.h) * p, d = Math.hypot(dx, dz) || 1e-3; if (d >= 2 * CIRCLE) continue;
        const nx = dx / d, nz = dz / d, push = a.air || b.air ? Math.min(0.1, 2 * CIRCLE - d) : 2 * CIRCLE - d; a.x -= nx * push * wa; a.z -= nz * push * wa; b.x += nx * push * wb; b.z += nz * push * wb; // one coming down on another is eased aside, no snap
        const rel = (a.vx - b.vx) * nx + (a.vz - b.vz) * nz; if (rel <= 0) continue;
        if (a === this.player) this.wreck(b, nx, nz, rel); else if (b === this.player) this.wreck(a, -nx, -nz, rel);
        const k = rel * 1.2; a.vx -= nx * k * wa; a.vz -= nz * k * wa; b.vx += nx * k * wb; b.vz += nz * k * wb;
        // A blow away from the middle of a car turns it a little.
        a.kick = clamp(a.kick + p * (nz * Math.sin(a.h) - nx * Math.cos(a.h)) * k * wa * 0.06, -0.8, 0.8); b.kick = clamp(b.kick - q * (nz * Math.sin(b.h) - nx * Math.cos(b.h)) * k * wb * 0.06, -0.8, 0.8);
        const f = Math.min(1, rel / 9); a.hit = Math.max(a.hit, f); b.hit = Math.max(b.hit, f);
        a.hitSide = Math.sign(nz * -Math.sin(a.h) - nx * -Math.cos(a.h)) || 1; b.hitSide = Math.sign(nx * -Math.cos(b.h) - nz * -Math.sin(b.h)) || 1;
      }
    }
  }
}
