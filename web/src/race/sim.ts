/** Race rules, driving model and rivals. No rendering and no DOM, so it runs in tests. Units: metres, seconds, radians. */
export const ROAD = 15;
export const LAPS = 2;
/** Closed loop: coast road (sea on the left), inland turn, shop street back. Forward at heading 0 is -Z. */
const PTS: [number, number][] = [[0, 300], [0, 100], [-12, -100], [6, -300], [0, -470], [38, -575], [128, -598], [192, -530], [182, -400], [122, -300], [130, -180], [200, -80], [212, 60], [162, 170], [172, 290], [130, 388], [52, 402], [6, 365]];

export interface Near { i: number; s: number; d: number; tx: number; tz: number; } // d: metres right of the centre line

export class Track {
  readonly n: number; readonly length: number; readonly step: number;
  readonly x: Float32Array; readonly z: Float32Array; readonly tx: Float32Array; readonly tz: Float32Array; readonly k: Float32Array; readonly v: Float32Array;
  constructor() {
    const raw: [number, number][] = [], m = PTS.length;
    for (let i = 0; i < m; i++) for (let j = 0; j < 60; j++) {
      const [a, b, c, d] = [PTS[(i + m - 1) % m], PTS[i], PTS[(i + 1) % m], PTS[(i + 2) % m]], t = j / 60;
      const h = (q: 0 | 1): number => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3);
      raw.push([h(0), h(1)]);
    }
    const acc = [0]; for (let i = 1; i <= raw.length; i++) { const a = raw[i - 1], b = raw[i % raw.length]; acc.push(acc[i - 1] + Math.hypot(b[0] - a[0], b[1] - a[1])); }
    this.length = acc[raw.length]; const n = (this.n = Math.round(this.length / 2)); this.step = this.length / n;
    const F = () => new Float32Array(n); this.x = F(); this.z = F(); this.tx = F(); this.tz = F(); this.k = F(); this.v = F();
    for (let i = 0, j = 0; i < n; i++) {
      const s = i * this.step; while (acc[j + 1] < s) j++;
      const f = (s - acc[j]) / (acc[j + 1] - acc[j]), a = raw[j], b = raw[(j + 1) % raw.length]; this.x[i] = a[0] + (b[0] - a[0]) * f; this.z[i] = a[1] + (b[1] - a[1]) * f;
    }
    for (let i = 0; i < n; i++) { const a = (i + n - 1) % n, b = (i + 1) % n, dx = this.x[b] - this.x[a], dz = this.z[b] - this.z[a], l = Math.hypot(dx, dz); this.tx[i] = dx / l; this.tz[i] = dz / l; }
    for (let i = 0; i < n; i++) { const a = (i + n - 4) % n, b = (i + 4) % n; this.k[i] = Math.asin(Math.max(-1, Math.min(1, this.tx[a] * this.tz[b] - this.tz[a] * this.tx[b]))) / (8 * this.step); }
    // Speed the tyres allow, then a backward pass so rivals brake before the bend.
    for (let i = 0; i < n; i++) this.v[i] = Math.min(78, Math.sqrt(13.5 / Math.max(Math.abs(this.k[i]), 1e-4)));
    for (let r = 0; r < 2; r++) for (let i = n - 1; i >= 0; i--) this.v[i] = Math.min(this.v[i], Math.sqrt(this.v[(i + 1) % n] ** 2 + 2 * 10 * this.step));
  }
  near(x: number, z: number, hint: number): Near {
    let b = 0, bd = Infinity; const n = this.n, all = hint < 0, r = all ? Math.ceil(n / 2) : 14;
    for (let o = -r; o < r; o++) { const i = ((Math.round(hint < 0 ? 0 : hint) + o) % n + n) % n, d = (this.x[i] - x) ** 2 + (this.z[i] - z) ** 2; if (d < bd) { bd = d; b = i; } }
    const dx = x - this.x[b], dz = z - this.z[b], tx = this.tx[b], tz = this.tz[b];
    return { i: b, s: (b * this.step + dx * tx + dz * tz + this.length) % this.length, d: -dx * tz + dz * tx, tx, tz };
  }
  at(s: number, d: number): { x: number; z: number; h: number } {
    const f = (((s % this.length) + this.length) % this.length) / this.step, i = Math.floor(f) % this.n, j = (i + 1) % this.n, t = f - Math.floor(f);
    const tx = this.tx[i] + (this.tx[j] - this.tx[i]) * t, tz = this.tz[i] + (this.tz[j] - this.tz[i]) * t;
    return { x: this.x[i] + (this.x[j] - this.x[i]) * t - tz * d, z: this.z[i] + (this.z[j] - this.z[i]) * t + tx * d, h: Math.atan2(-tx, -tz) };
  }
}

export interface Input { steer: number; throttle: number; brake: number; nitro: boolean; } // steer +1 = right
export interface Spec { engine: number; top: number; grip: number; }
export const KAGERO: Spec = { engine: 9.6, top: 74, grip: 16.5 };
const GEARS = 6;

export class CarSim {
  x = 0; z = 0; h = 0; vx = 0; vz = 0; yaw = 0; steer = 0; roll = 0; drift = 0; nitro = 0.5; boosting = false; gear = 1; rev = 0; throttle = 0; hit = 0; braking = false;
  idx = -1; s = 0; d = 0; lap = 0; done = 0; private last = -1;
  constructor(readonly spec: Spec) {}
  get speed(): number { return Math.hypot(this.vx, this.vz); }
  place(t: Track, s: number, d: number): void { const p = t.at(s, d); Object.assign(this, { x: p.x, z: p.z, h: p.h, vx: 0, vz: 0, yaw: 0, idx: -1, lap: 0 }); this.locate(t); this.last = this.s; }
  /** Metres since the start line of lap one; negative on the grid. */
  progress(t: Track): number { return this.lap * t.length + this.s; }
  private locate(t: Track): Near { const n = t.near(this.x, this.z, this.idx); this.idx = n.i; this.s = n.s; this.d = n.d; return n; }

  step(dt: number, t: Track, inp: Input): void {
    const fx = -Math.sin(this.h), fz = -Math.cos(this.h), rx = -fz, rz = fx;
    let v = this.vx * fx + this.vz * fz, lat = this.vx * rx + this.vz * rz;
    this.braking = inp.brake > 0.1; this.boosting = inp.nitro && this.nitro > 0 && v > 5;
    if (this.boosting) this.nitro = Math.max(0, this.nitro - dt * 0.28); else this.nitro = Math.min(1, this.nitro + dt * (0.022 + this.drift * 0.16));
    const top = this.spec.top, e = this.spec.engine;
    let a = inp.throttle * Math.min(e, (e * 34) / Math.max(v, 1)); // full pull to 34 m/s, constant power after
    a -= ((e * 34) / top) * Math.pow(Math.max(v, 0) / top, 2) + (inp.throttle < 0.05 ? 1.6 : 0);
    if (this.boosting) a += 6.5;
    if (inp.brake > 0) a -= v > 1 ? inp.brake * 15 : inp.brake * 5;
    v = Math.max(-8, v + a * dt); if (inp.throttle < 0.05 && inp.brake < 0.05 && Math.abs(v) < 0.4) v = 0;
    // Steering eases in, reaches less at speed, and never asks for more than the tyres have.
    this.steer += (inp.steer - this.steer) * Math.min(1, dt * 9);
    const wantDrift = v > 20 && Math.abs(inp.steer) > 0.55 && inp.brake > 0.3;
    if (wantDrift) this.drift = Math.min(1, this.drift + dt * 5); else if (Math.abs(inp.steer) < 0.25 || v < 14) this.drift = Math.max(0, this.drift - dt * 2.6); else this.drift = Math.max(0, this.drift - dt * 0.55);
    const limit = Math.min(Math.abs(v) * 0.17, this.spec.grip / Math.max(Math.abs(v), 6)) * (1 + this.drift * 0.45);
    this.yaw += (-this.steer * limit * Math.sign(v || 1) - this.yaw) * Math.min(1, dt * (8 - 3 * this.drift));
    this.h += this.yaw * dt;
    lat *= Math.exp(-dt * (9 - 6.6 * this.drift)); v -= Math.sign(v) * Math.abs(lat) * 0.35 * dt;
    const gx = -Math.sin(this.h), gz = -Math.cos(this.h), qx = -gz, qz = gx;
    const ox = fx * v + rx * lat, oz = fz * v + rz * lat;
    const nv = ox * gx + oz * gz, nl = ox * qx + oz * qz;
    this.vx = gx * nv + qx * nl; this.vz = gz * nv + qz * nl; this.x += this.vx * dt; this.z += this.vz * dt; this.roll += (nv * dt) / 0.372;
    this.box(this.speed, inp.throttle); this.hit = Math.max(0, this.hit - dt * 3); this.walls(t); this.count(t);
  }
  /** Shown and heard only: gear 1 to 6 and rev 0 to 1, from speed. */
  private box(v: number, throttle: number): void {
    this.throttle = throttle; const cut = [0, 0.2, 0.34, 0.49, 0.65, 0.81, 1.14].map(k => k * this.spec.top);
    if (this.gear < GEARS && v > cut[this.gear]) this.gear++; else if (this.gear > 1 && v < cut[this.gear - 1] * 0.88) this.gear--;
    const lo = this.gear === 1 ? 0 : cut[this.gear - 1] * 0.62; this.rev = Math.max(0, Math.min(1, 0.12 + (0.88 * (v - lo)) / (cut[this.gear] - lo)));
  }
  walls(t: Track): void {
    const n = this.locate(t), lim = ROAD / 2 - 1.05, over = Math.abs(n.d) - lim; if (over <= 0) return;
    const sg = Math.sign(n.d), nx = -n.tz * sg, nz = n.tx * sg; this.x -= nx * over; this.z -= nz * over; this.d = lim * sg;
    const out = this.vx * nx + this.vz * nz; if (out <= 0) return;
    const loss = 1 - Math.min(0.45, out * 0.022); this.vx = (this.vx - nx * out * 1.25) * loss; this.vz = (this.vz - nz * out * 1.25) * loss;
    const along = Math.atan2(-n.tx, -n.tz), dh = Math.atan2(Math.sin(along - this.h), Math.cos(along - this.h)); this.h += dh * Math.min(0.5, 0.06 + out * 0.02); this.yaw *= 0.4; this.hit = Math.max(this.hit, Math.min(1, out / 12));
  }
  private count(t: Track): void { const j = this.s - this.last; if (j < -t.length / 2) this.lap++; else if (j > t.length / 2) this.lap--; this.last = this.s; }
}

export class Rival {
  private lane: number; private nextLane = 0;
  constructor(readonly car: CarSim, readonly skill: number, lane: number) { this.lane = lane; }
  drive(t: Track, all: CarSim[], player: CarSim, time: number): Input {
    const c = this.car, v = c.speed, ahead = 9 + v * 0.42;
    if (time > this.nextLane) { // pull out when someone slower is just in front
      this.nextLane = time + 0.5;
      for (const o of all) { if (o === c) continue; const g = ((o.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (g > 0 && g < 10 + v * 0.35 && Math.abs(o.d - this.lane) < 2.3 && o.speed < v + 1) { this.lane = o.d > 0 ? o.d - 3.4 : o.d + 3.4; this.nextLane = time + 1.6; } }
      this.lane = Math.max(-5.2, Math.min(5.2, this.lane));
    }
    const p = t.at(c.s + ahead, this.lane + Math.max(-1.5, Math.min(1.5, t.k[(c.idx + 15) % t.n] * 60))), want = Math.atan2(-(p.x - c.x), -(p.z - c.z)), err = Math.atan2(Math.sin(want - c.h), Math.cos(want - c.h));
    const gap = c.progress(t) - player.progress(t), help = Math.max(-0.07, Math.min(0.06, -gap / 1500));
    const vmax = t.v[(c.idx + Math.round(v * 0.12)) % t.n] * (this.skill + help);
    // Pure pursuit: the yaw rate that reaches the aim point, as a share of what the tyres allow. A plain gain ran wide into the outer wall.
    const turn = (-2 * v * err) / ahead / Math.max(0.05, Math.min(v * 0.17, c.spec.grip / Math.max(v, 6)));
    return { steer: Math.max(-1, Math.min(1, turn)), throttle: v < vmax ? 1 : 0.15, brake: v > vmax + 2.5 ? Math.min(1, (v - vmax) / 9) : 0, nitro: c.nitro > 0.7 && v > 35 && Math.abs(t.k[c.idx]) < 0.002 && gap < 20 };
  }
}

export type Phase = 'grid' | 'race' | 'finish';
export class Race {
  readonly track = new Track(); readonly cars: CarSim[] = []; readonly rivals: Rival[] = []; readonly player: CarSim;
  phase: Phase = 'grid'; clock = -3.6; order: CarSim[] = []; result = 0;
  /** specs: three rivals, then the player. */
  constructor(specs: Spec[] = [KAGERO, KAGERO, KAGERO, KAGERO]) {
    const slots = [[-10, -3.2], [-17, 3.2], [-24, -3.2], [-31, 3.2]];
    const skills = [0.93, 0.9, 0.87];
    slots.forEach(([s, d], i) => {
      const c = new CarSim(specs[i]); c.place(this.track, s, d); c.lap = -1; this.cars.push(c);
      if (i < 3) this.rivals.push(new Rival(c, skills[i], d));
    });
    this.player = this.cars[3]; this.rank();
  }
  private rank(): void { this.order = [...this.cars].sort((a, b) => (a.done && b.done ? a.done - b.done : a.done ? -1 : b.done ? 1 : b.progress(this.track) - a.progress(this.track))); }
  position(): number { return this.order.indexOf(this.player) + 1; }
  step(dt: number, inp: Input): void {
    this.clock += dt; if (this.phase === 'grid') { if (this.clock < 0) return; this.phase = 'race'; }
    for (const r of this.rivals) r.car.step(dt, this.track, r.drive(this.track, this.cars, this.player, this.clock));
    this.player.step(dt, this.track, this.phase === 'finish' ? { steer: this.cruise(), throttle: this.player.speed < 22 ? 0.4 : 0, brake: this.player.speed > 24 ? 0.4 : 0, nitro: false } : inp);
    this.contacts();
    for (const c of this.cars) if (!c.done && c.lap >= LAPS) c.done = this.clock;
    this.rank(); if (this.player.done && this.phase === 'race') { this.phase = 'finish'; this.result = this.position(); }
  }
  private cruise(): number { const c = this.player, p = this.track.at(c.s + 16, c.d * 0.8), w = Math.atan2(-(p.x - c.x), -(p.z - c.z)); return Math.max(-1, Math.min(1, -Math.atan2(Math.sin(w - c.h), Math.cos(w - c.h)) * 3)); }
  private contacts(): void {
    // Each car is two circles (front and rear axle): long shape, cheap test.
    const R = 0.98, off = 1.25;
    for (let i = 0; i < 4; i++) for (let j = i + 1; j < 4; j++) {
      const a = this.cars[i], b = this.cars[j]; if (Math.abs(a.x - b.x) + Math.abs(a.z - b.z) > 9) continue;
      for (const p of [-off, off]) for (const q of [-off, off]) {
        const dx = b.x - Math.sin(b.h) * q - a.x + Math.sin(a.h) * p, dz = b.z - Math.cos(b.h) * q - a.z + Math.cos(a.h) * p, d = Math.hypot(dx, dz) || 1e-3; if (d >= 2 * R) continue;
        const nx = dx / d, nz = dz / d, push = (2 * R - d) / 2; a.x -= nx * push; a.z -= nz * push; b.x += nx * push; b.z += nz * push;
        const rel = (a.vx - b.vx) * nx + (a.vz - b.vz) * nz; if (rel > 0) { const k = rel * 0.6; a.vx -= nx * k; a.vz -= nz * k; b.vx += nx * k; b.vz += nz * k; const f = Math.min(1, rel / 10); a.hit = Math.max(a.hit, f); b.hit = Math.max(b.hit, f); }
      }
    }
  }
}
