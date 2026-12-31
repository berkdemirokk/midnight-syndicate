/** The race on tape: every car, the police, the traffic and every knocked cone, ten times a second, played back between the samples
 *  (cars along their own speed, so a bend is a curve, not a string of straight lines), and a director who picks the shots.
 *  The simulation is not run again: the tape writes the cars' fields and the view draws them as it would a race. */
import { CarSim, type Near, type Race } from './sim';

export const TAPE_HZ = 10;
/** ten minutes at most; a longer free drive keeps its last ten */
const MOST = 6000;
const PHASES = ['grid', 'race', 'finish'] as const;
/** fields that run smoothly between two samples; the rest (counters, gears, flags) take the earlier sample */
const SMOOTH = new Set(['vx', 'vz', 'vy', 'yaw', 'steer', 'roll', 'drift', 'nitro', 'rev', 'throttle', 'hit', 'slip', 'latG', 'longG', 'draft', 'scrape', 'd', 'whirl', 'air', 'driftTime', 'spin', 'sling']);
const VEHICLE = ['s', 'd', 'v', 'x', 'z', 'h'] as const;
type Bag = Record<string, unknown>;
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
/** the cubic between two samples that leaves and arrives at the recorded speeds */
const hermite = (a: number, va: number, b: number, vb: number, u: number, span: number): number => {
  const u2 = u * u, u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * a + (u3 - 2 * u2 + u) * span * va + (-2 * u3 + 3 * u2) * b + (u3 - u2) * span * vb;
};

export class Tape {
  /** number and true/false fields of a car, the same for every CarSim */
  private readonly keys: string[]; private readonly flags: boolean[]; private readonly K: number;
  private readonly cars: CarSim[]; private readonly nTraffic: number; private readonly F: number;
  private readonly data: Float32Array; private head = 0; count = 0; private next = -1e9;
  /** cones and crates: where each stood when the tape began, and per sample the ones that moved since the one before */
  private readonly base?: Float32Array[]; private readonly last?: Float32Array[]; private readonly moves: (Float32Array | undefined)[] = [];
  /** the police roadblock: two stand-ins drawn while the tape plays one */
  private readonly stand: CarSim[] = []; private kept?: { clock: number; block: CarSim[]; frame: Float64Array; smash?: Float32Array[]; flying: number };
  private at = -1;
  constructor(private readonly race: Race) {
    const probe = race.cars[0] as unknown as Bag;
    this.keys = Object.keys(probe).filter(k => typeof probe[k] === 'number' || typeof probe[k] === 'boolean'); this.flags = this.keys.map(k => typeof probe[k] === 'boolean'); this.K = this.keys.length;
    this.cars = [...race.cars, ...(race.police?.cars ?? [])]; this.nTraffic = race.traffic?.cars.length ?? 0;
    // clock, phase, police meter, roadblock cars; then each car, two roadblock slots, the traffic
    this.F = 4 + this.K * (this.cars.length + 2) + VEHICLE.length * this.nTraffic;
    const frames = Math.min(MOST, Math.ceil(((race.mode === 'free' ? 600 : 240) + 6) * TAPE_HZ)); // the room a race needs, grown when it runs long
    this.data = new Float32Array(this.F * frames);
    const S = race.smash; if (S) { this.base = [S.x, S.y, S.z, S.h, S.tip, Float32Array.from(S.state)].map(a => Float32Array.from(a)); this.last = this.base.map(a => Float32Array.from(a)); }
  }
  /** seconds of race the tape holds */
  get start(): number { return this.count ? this.data[this.slot(0) * this.F] : 0; }
  get end(): number { return this.count ? this.data[this.slot(this.count - 1) * this.F] : 0; }
  private slot(i: number): number { return (this.head + i) % (this.data.length / this.F); }
  /** After each step of the race: a sample every tenth of a second. */
  tick(): void {
    const R = this.race; if (R.clock < this.next) return; this.next = R.clock + 1 / TAPE_HZ - 1e-6;
    const room = this.data.length / this.F;
    if (this.count === room) {
      // full: the oldest sample goes, and the cones it moved go into the starting picture
      const gone = this.moves[this.head]; if (gone && this.base) this.fold(gone, this.base); this.moves[this.head] = undefined; this.head = (this.head + 1) % room; this.count--;
    }
    const s = this.slot(this.count); this.write(this.data.subarray(s * this.F, (s + 1) * this.F)); this.moves[s] = this.diff(); this.count++;
  }
  private write(o: Float32Array | Float64Array): void {
    const R = this.race, P = R.police; o[0] = R.clock; o[1] = PHASES.indexOf(R.phase); o[2] = P?.meter ?? 0; o[3] = P?.block.length ?? 0;
    let j = 4; for (const c of this.cars) j = this.put(c, o, j);
    for (let b = 0; b < 2; b++) { const c = P?.block[b]; if (c) j = this.put(c, o, j); else j += this.K; }
    for (const v of R.traffic?.cars ?? []) for (const k of VEHICLE) o[j++] = v[k];
  }
  private put(c: CarSim, o: Float32Array | Float64Array, j: number): number { const b = c as unknown as Bag; for (const k of this.keys) { const v = b[k]; o[j++] = typeof v === 'boolean' ? (v ? 1 : 0) : (v as number); } return j; }
  /** the cones and crates that moved since the last sample: index and six values each */
  private diff(): Float32Array | undefined {
    const S = this.race.smash, L = this.last; if (!S || !L) return undefined; const now = [S.x, S.y, S.z, S.h, S.tip, S.state], out: number[] = [];
    for (let i = 0; i < S.n; i++) { let moved = false; for (let a = 0; a < 6; a++) if (now[a][i] !== L[a][i]) { moved = true; break; } if (moved) { out.push(i); for (let a = 0; a < 6; a++) { out.push(now[a][i]); L[a][i] = now[a][i]; } } }
    return out.length ? Float32Array.from(out) : undefined;
  }
  private fold(m: Float32Array, into: Float32Array[] | Pick<NonNullable<Race['smash']>, 'x' | 'y' | 'z' | 'h' | 'tip' | 'state'>): void {
    const a = Array.isArray(into) ? into : [into.x, into.y, into.z, into.h, into.tip, into.state];
    for (let j = 0; j < m.length; j += 7) for (let k = 0; k < 6; k++) a[k][m[j]] = m[j + 1 + k];
  }

  /** Before the first picture of the replay: what the race looks like now, to put back afterwards. */
  begin(): void {
    const R = this.race, frame = new Float64Array(this.F); this.write(frame); // exact, so the race behind the result goes on as it would have
    const S = R.smash; this.kept = { clock: R.clock, block: [...(R.police?.block ?? [])], frame, smash: S && [S.x, S.y, S.z, S.h, S.tip, S.state].map(a => Float32Array.from(a)), flying: S?.flying ?? 0 };
    const spec = R.police?.cars[0]?.spec; if (spec && !this.stand.length) for (let i = 0; i < 2; i++) this.stand.push(new CarSim(spec));
    this.at = -1;
  }
  /** After the last: the race as it was, so the result screen sees what it saw before. */
  finish(): void {
    const k = this.kept; if (!k) return; const R = this.race; this.read(k.frame, k.frame, 0, 0); R.clock = k.clock;
    const P = R.police; if (P) P.block.splice(0, P.block.length, ...k.block);
    const S = R.smash; if (S && k.smash) { [S.x, S.y, S.z, S.h, S.tip, S.state].forEach((a, i) => a.set(k.smash![i])); S.flying = k.flying; }
    this.kept = undefined;
  }
  /** The race as it was at this second of the tape. */
  show(t: number): void {
    if (!this.count) return; const F = this.F, n = this.count; t = Math.max(this.start, Math.min(this.end, t));
    // the sample at or before t: from the last one shown when going on, from the start when going back
    // (a sample's time is kept in single precision, a hair off the clock it was taken at: asked for that very moment, it still counts as reached)
    let i = this.at >= 0 && this.data[this.slot(this.at) * F] <= t + 1e-4 ? this.at : 0; while (i + 1 < n && this.data[this.slot(i + 1) * F] <= t + 1e-4) i++;
    const S = this.race.smash;
    if (S && this.base) {
      let moved = false;
      if (i < this.at || this.at < 0) { [S.x, S.y, S.z, S.h, S.tip, S.state].forEach((a, k) => a.set(this.base![k])); for (let j = 0; j <= i; j++) { const m = this.moves[this.slot(j)]; if (m) { this.fold(m, S); moved = true; } } moved = true; }
      else for (let j = this.at + 1; j <= i; j++) { const m = this.moves[this.slot(j)]; if (m) { this.fold(m, S); moved = true; } }
      S.flying = moved ? 1 : 0;
    }
    this.at = i;
    const a = this.data.subarray(this.slot(i) * F, this.slot(i) * F + F), j = Math.min(n - 1, i + 1), b = this.data.subarray(this.slot(j) * F, this.slot(j) * F + F), span = b[0] - a[0];
    this.read(a, b, span > 0 ? (t - a[0]) / span : 0, span);
    this.race.clock = t;
  }
  private read(a: Float32Array | Float64Array, b: Float32Array | Float64Array, u: number, span: number): void {
    const R = this.race, P = R.police; R.phase = PHASES[a[1]] ?? 'race'; if (P) P.meter = a[2] + (b[2] - a[2]) * u;
    let j = 4; for (const c of this.cars) { this.take(c, a, b, j, u, span); j += this.K; }
    if (P) { const want = a[3]; P.block.length = 0; for (let s = 0; s < 2; s++) { if (s < want && this.stand[s]) { this.take(this.stand[s], a, a, j, 0, 0); P.block.push(this.stand[s]); } j += this.K; } } else j += 2 * this.K;
    const L = R.track.length;
    for (const v of R.traffic?.cars ?? []) {
      const s0 = a[j], s1 = b[j], ds = ((s1 - s0 + L * 1.5) % L) - L / 2; v.s = (s0 + ds * u + L) % L; v.d = a[j + 1] + (b[j + 1] - a[j + 1]) * u; v.v = a[j + 2] + (b[j + 2] - a[j + 2]) * u;
      v.x = a[j + 3] + (b[j + 3] - a[j + 3]) * u; v.z = a[j + 4] + (b[j + 4] - a[j + 4]) * u; v.h = a[j + 5] + wrap(b[j + 5] - a[j + 5]) * u; j += VEHICLE.length;
    }
  }
  private take(c: CarSim, a: Float32Array | Float64Array, b: Float32Array | Float64Array, j: number, u: number, span: number): void {
    const o = c as unknown as Bag, K = this.keys, L = this.race.track.length; let x = 0, z = 0, y = 0, vx = 0, vz = 0, vy = 0;
    for (let k = 0; k < K.length; k++) {
      const key = K[k], p = a[j + k], q = b[j + k];
      if (this.flags[k]) { o[key] = p > 0.5; continue; }
      if (key === 'h') o[key] = p + wrap(q - p) * u;
      else if (key === 's') { const ds = ((q - p + L * 1.5) % L) - L / 2; o[key] = Math.abs(ds) < 60 ? (p + ds * u + L) % L : p; }
      else if (SMOOTH.has(key)) o[key] = p + (q - p) * u;
      else o[key] = p;
      if (key === 'x') x = k; else if (key === 'z') z = k; else if (key === 'y') y = k; else if (key === 'vx') vx = k; else if (key === 'vz') vz = k; else if (key === 'vy') vy = k;
    }
    // position along the recorded speeds; a jump between samples (a reset onto the road) is not smoothed across
    const far = Math.hypot(b[j + x] - a[j + x], b[j + z] - a[j + z]) > Math.max(12, span * 120);
    if (far || span <= 0) return;
    o.x = hermite(a[j + x], a[j + vx], b[j + x], b[j + vx], u, span); o.z = hermite(a[j + z], a[j + vz], b[j + z], b[j + vz], u, span);
    if (a[j + y] > 0 || b[j + y] > 0) o.y = Math.max(0, hermite(a[j + y], a[j + vy], b[j + y], b[j + vy], u, span));
  }
}

export type Shot = 'auto' | 'chase' | 'side' | 'high' | 'wheel' | 'orbit';
export const SHOTS: Shot[] = ['auto', 'chase', 'side', 'high', 'wheel', 'orbit'];
/** the order the director cuts in, and how long each runs (a roadside shot runs until the car has passed it) */
const CUTS: [Shot, number][] = [['side', 9], ['chase', 6], ['wheel', 4], ['side', 9], ['high', 5], ['chase', 5], ['orbit', 5]];
export interface Frame { px: number; py: number; pz: number; ax: number; ay: number; az: number; fov: number; cut: boolean }

/** Picks the camera for each moment of the replay. 'chase' hands the picture back to the race camera. */
export class Director {
  shot: Shot = 'auto'; private now: Shot = 'chase'; private left = 3.4; private cut = 0; private stand?: { x: number; y: number; z: number; s: number };
  private orbit = 0; private readonly out: Frame = { px: 0, py: 0, pz: 0, ax: 0, ay: 0, az: 0, fov: 50, cut: false };
  /** On a new start or a jump in the tape: the grid shot first, then the cuts from the top. */
  reset(): void { this.now = 'chase'; this.left = 3.4; this.cut = 0; this.stand = undefined; }
  /** The camera for this picture, or undefined for the race's own. limit: how far from the middle of the road the lens may stand. */
  frame(R: Race, dt: number, limit: number, inTunnel: (s: number) => number): Frame | undefined {
    const me = R.player, T = R.track, L = T.length, f = this.out; f.cut = false;
    let want = this.shot === 'auto' ? this.now : this.shot;
    if (this.shot === 'auto') {
      this.left -= dt;
      const passed = this.now === 'side' && this.stand && (((me.s - this.stand.s + L * 1.5) % L) - L / 2 > 14 || Math.hypot(me.x - this.stand.x, me.z - this.stand.z) > 110);
      if (this.left <= 0 || passed) { this.cut = (this.cut + 1) % CUTS.length; [this.now, this.left] = CUTS[this.cut]; this.stand = undefined; f.cut = true; want = this.now; }
    }
    // overhead and roadside shots make no sense under a roof: the race camera holds them
    if ((want === 'high' || want === 'side') && inTunnel(me.s) > 0.3) want = 'chase';
    if (want === 'chase') return undefined;
    const fx = -Math.sin(me.h), fz = -Math.cos(me.h), sx = Math.cos(me.h), sz = -Math.sin(me.h), v = me.speed;
    if (want === 'side') {
      if (!this.stand || ((me.s - this.stand.s + L * 1.5) % L) - L / 2 > 14) { this.stand = this.place(R, limit); f.cut = true; }
      const c = this.stand, dist = Math.hypot(me.x - c.x, me.z - c.z);
      f.px = c.x; f.py = c.y; f.pz = c.z; f.ax = me.x; f.ay = 0.55 + me.y; f.az = me.z;
      f.fov = Math.min(50, Math.max(9, (2 * Math.atan(2.6 / Math.max(1, dist)) * 180) / Math.PI));
      return f;
    }
    if (want === 'high') {
      const back = 15 + v * 0.06; f.px = me.x - fx * back; f.pz = me.z - fz * back; f.py = 8 + me.y; f.ax = me.x + fx * 7; f.az = me.z + fz * 7; f.ay = me.y; f.fov = 42; return f;
    }
    if (want === 'wheel') {
      // low on the flank, a little ahead of the front wheel, looking back along the car
      f.px = me.x + sx * 1.75 + fx * 2.6; f.pz = me.z + sz * 1.75 + fz * 2.6; f.py = 0.42 + me.y; f.ax = me.x - fx * 1.2; f.az = me.z - fz * 1.2; f.ay = 0.55 + me.y; f.fov = 56; return f;
    }
    this.orbit += dt * 0.32; const yaw = me.h + 0.9 + this.orbit;
    f.px = me.x + Math.sin(yaw) * 7.5; f.pz = me.z + Math.cos(yaw) * 7.5; f.py = 1.5 + me.y; f.ax = me.x; f.ay = 0.6 + me.y; f.az = me.z; f.fov = 40; return f;
  }
  /** A spot at the edge of the road ahead from which the car can be seen all the way in: the line from it to the car's path stays on the road. */
  private place(R: Race, limit: number): { x: number; y: number; z: number; s: number } {
    const me = R.player, T = R.track, L = T.length, v = Math.max(15, me.speed), near: Near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 };
    const sides = me.d > 0 ? [-1, 1] : [1, -1];
    for (const lead of [Math.min(60, 22 + v * 0.7), 34, 22]) for (const side of sides) {
      const s = (me.s + lead) % L, d = side * (limit - 0.6), p = T.at(s, d); let clear = true;
      // the car's path between here and there, each point joined to the lens: halfway along, the line must still be over the road
      for (let k = 0; k < 5 && clear; k++) {
        const q = T.at((me.s + (lead * k) / 5) % L, me.d * (1 - k / 5)), mx = (p.x + q.x) / 2, mz = (p.z + q.z) / 2, n = T.near(mx, mz, me.idx, near);
        if (Math.abs(n.d) > limit + 0.5) clear = false;
      }
      if (clear) return { x: p.x, y: 1.05 + (lead > 40 ? 0.5 : 0), z: p.z, s };
    }
    const s = (me.s + 20) % L, p = T.at(s, sides[0] * (limit - 0.6)); return { x: p.x, y: 1.1, z: p.z, s };
  }
}
