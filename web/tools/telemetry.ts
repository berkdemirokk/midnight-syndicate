/** Scripted driving measurements, no rendering: `npx tsx tools/telemetry.ts [--json=out.json] [--seeds=20]`. Also the home of the human-like test driver. */
import { readFileSync, writeFileSync } from 'node:fs';
import { CarSim, KAGERO, LAPS, Race, ROAD, Rival, Track, turnLimit, type Input, type Spec } from '../src/race/sim';
import type { PlaceId } from '../src/race/place';
export const DT = 1 / 120;
const go: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));

/** Endless straight along -Z: an open pad, or with walls at the road's edges. */
export const pad = (walls = false): Track => ({ length: 1e9, n: 1, step: 2, bypass: [], k: new Float32Array(1), v: Float32Array.of(78), x: new Float32Array(1), z: new Float32Array(1), tx: new Float32Array(1), tz: Float32Array.of(-1),
  near: (x: number, z: number) => ({ i: 0, s: -z, d: walls ? x : 0, tx: 0, tz: -1 }), at: (s: number, d: number) => ({ x: d, z: -s, h: 0 }) }) as unknown as Track;

/** A car already rolling at v, on a pad. */
export const rolling = (v: number, spec: Spec = KAGERO, t = pad()): CarSim => { const c = new CarSim(spec); c.place(t, 0, 0); c.vz = -v; for (let g = 0; g < 8; g++) c.step(1e-6, t, go); return c; };
const run = (c: CarSim, t: Track, secs: number, inp: Input | ((time: number) => Input), each?: (time: number) => void): void => { for (let i = 0, n = Math.round(secs / DT); i < n; i++) { c.step(DT, t, typeof inp === 'function' ? inp(i * DT) : inp); each?.((i + 1) * DT); } };
/** Angle between where the nose points and where the car goes. */
export const slipAngle = (c: CarSim): number => (c.speed > 2 ? wrap(c.h - Math.atan2(-c.vx, -c.vz)) : 0);

export function sprint(spec: Spec = KAGERO): { to100: number; to200: number; top: number; shifts: number[] } {
  const t = pad(), c = new CarSim(spec); c.place(t, 0, 0); let to100 = 0, to200 = 0, gear = 1; const shifts: number[] = [];
  run(c, t, 60, go, s => { if (!to100 && c.speed >= 27.78) to100 = s; if (!to200 && c.speed >= 55.56) to200 = s; if (c.gear !== gear) { gear = c.gear; shifts.push(+s.toFixed(2)); } });
  return { to100, to200, top: c.speed * 3.6, shifts };
}
export function braking(v = 27.78, spec: Spec = KAGERO): { dist: number; drift: number } {
  const t = pad(), c = rolling(v, spec, t), z0 = c.z, x0 = c.x; while (c.speed > 0.5 && c.z > z0 - 500) c.step(DT, t, { ...go, throttle: 0, brake: 1 }); return { dist: z0 - c.z, drift: Math.abs(c.x - x0) };
}
/** Metres off line 1.5 s after a 0.1 s press. */
export function tap(kmh: number, spec: Spec = KAGERO): number { const t = pad(), c = rolling(kmh / 3.6, spec, t), x0 = c.x; run(c, t, 1.5, s => ({ ...go, steer: s < 0.1 ? 1 : 0 })); return c.x - x0; }
/** Full press, lift, full press back: seconds until the car has moved 3.5 m over. */
export function laneChange(kmh: number, spec: Spec = KAGERO): number { const t = pad(), c = rolling(kmh / 3.6, spec, t); let at = 0; run(c, t, 4, { ...go, steer: 1 }, s => { if (!at && c.x >= 3.5) at = s; }); return at; }
export function cornering(kmh: number, spec: Spec = KAGERO): { g: number; delay: number } {
  const t = pad(), c = rolling(kmh / 3.6, spec, t), y: number[] = []; let g = 0;
  run(c, t, 1.6, { ...go, steer: 1 }, () => { y.push(Math.abs(c.yaw)); });
  const end = y[y.length - 1], delay = (y.findIndex(v => v >= end * 0.63) + 1) * DT; g = (end * c.speed) / 9.81; return { g, delay };
}
/** Tap brake with the wheel over, hold, then press the other way. */
export function drift(spec: Spec = KAGERO): { entry: number; angle: number; inner: number; loss: number; exit: number; over: number; maxJerk: number; nitro: number } {
  const t = pad(), c = rolling(45, spec, t), n0 = (c.nitro = 0.2); let entry = 0, angle = 0, inner = 0, k = 0;
  run(c, t, 2.5, s => ({ ...go, steer: 1, brake: s > 0.3 && s < 0.65 ? 1 : 0, throttle: s > 0.3 && s < 0.65 ? 0 : 1 }), s => { const a = Math.abs(slipAngle(c)); if (!entry && a > 0.26) entry = s - 0.3; if (s > 1.2) { angle += a; k++; } });
  angle /= k; const held = c.speed, nitro = c.nitro - n0, c2 = c; run(c2, t, 0.8, go, () => { inner = Math.abs(slipAngle(c2)); }); // lift off the button
  run(c, t, 2.5, s => ({ ...go, steer: 1, brake: s > 0.3 && s < 0.65 ? 1 : 0 }));
  let exit = 0, over = 0, jerk = 0, prev = c.yaw; const sg = Math.sign(slipAngle(c)) || 1;
  run(c, t, 1.5, s => ({ ...go, steer: s < 0.45 ? -1 : 0 }), s => { const a = slipAngle(c) * sg; if (!exit && a < 0.07) exit = s; over = Math.max(over, -a); jerk = Math.max(jerk, Math.abs(c.yaw - prev) / DT); prev = c.yaw; });
  return { entry, angle: (angle * 180) / Math.PI, inner: (inner * 180) / Math.PI, loss: (45 - held) * 3.6, exit, over: (over * 180) / Math.PI, maxJerk: jerk, nitro };
}
/** Speed lost in the second after meeting a wall at the given angle, 144 km/h. */
export function wall(deg: number, spec: Spec = KAGERO): { loss: number; after: number } {
  const t = pad(true), c = new CarSim(spec), a = (deg * Math.PI) / 180; c.place(t, 0, 0); c.x = ROAD / 2 - 3; c.h = -a; c.vx = 40 * Math.sin(a); c.vz = -40 * Math.cos(a);
  let touched = -1, v0 = 0, v1 = 0; for (let i = 0; i < 600; i++) { const v = c.speed; c.step(DT, t, go); if (touched < 0 && c.hit > 0.05) { touched = i; v0 = v; } if (touched >= 0 && i === touched + 120) { v1 = c.speed; break; } }
  const before = c.speed; run(c, t, 3, go); return { loss: (v0 - v1) * 3.6, after: Math.max(before, c.speed) * 3.6 };
}

/** Seconds from a near head-on hit until the car is doing 80 again, pointing along the road (99: not within 10 s). */
export function recovery(deg = 75, spec: Spec = KAGERO): number {
  const t = pad(true), c = new CarSim(spec), a = (deg * Math.PI) / 180; c.place(t, 0, 0); c.x = ROAD / 2 - 3; c.h = -a; c.vx = 40 * Math.sin(a); c.vz = -40 * Math.cos(a); let at = -1;
  for (let i = 0; i < 1200; i++) { c.step(DT, t, go); if (at < 0 && c.hit > 0.3) at = i; if (at >= 0 && c.speed > 22.2 && Math.abs(wrap(c.h)) < 0.2) return (i - at) * DT; } return 99;
}
/** A person with two buttons: sees 0.2 s late, steers all or nothing, wanders off the ideal line, brakes by eye. */
export type Kind = 'throttle' | 'ordinary' | 'good';
const rng = (seed: number) => (): number => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t ^= t + Math.imul(t ^ (t >>> 7), 61 | t); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
export const GOOD = [13, 9.2, 0.6, 1, 0.8, 0.6], ORDINARY = [11.5, 8.5, 1.6, 0, 0.6, 0.3];
export function human(kind: Kind, seed: number): (r: Race) => Input {
  const R = rng(seed * 977 + 13), good = kind === 'good', queue: Input[] = [], p1 = R() * 7, p2 = R() * 7, w1 = 0.011 + R() * 0.006;
  const [a0, B, wander, drifts, ahead, damp] = good ? GOOD : ORDINARY, A = a0 + R();
  let steer = 0, tapLeft = 0, lock = 0, rest = 0, beat = 0;
  return r => {
    if (kind === 'throttle') return go;
    const t = r.track, c = r.player, v = c.speed, k = (s: number): number => t.k[((Math.floor((s / t.step) % t.n) + t.n) % t.n)];
    // line: a little towards the inside of what is coming, with wander
    let line = Math.max(-4, Math.min(4, k(c.s + 25 + v * 0.3) * (good ? 260 : 180))) + wander * Math.sin(c.s * w1 + p1) + 0.4 * Math.sin(c.s * 0.037 + p2);
    // drives round a car that is in the way, like anyone would
    for (const o of r.cars) { const g = ((o.s - c.s + t.length * 1.5) % t.length) - t.length / 2; if (o !== c && g > -3 && g < 8 + Math.max(0, v - o.speed) * 1.5 && Math.abs(o.d - line) < 3) line = Math.max(-5, Math.min(5, o.d + (o.d > 0 ? -3.2 : 3.2))); }
    const p = t.at(c.s + 9 + v * ahead, line), want = Math.atan2(-(p.x - c.x), -(p.z - c.z)), dir = v > 4 ? Math.atan2(-c.vx, -c.vz) : c.h;
    // How hard the bend ahead wants turning, as a share of full wheel; a thumb feeds that in by tapping four times a second.
    const need = (-2 * Math.max(v, 8) * Math.sin(wrap(want - (dir + wrap(c.h - dir) * 0.3)))) / Math.hypot(p.x - c.x, p.z - c.z), max = turnLimit(v, c.spec), mine = v * k(c.s + v * 0.2) * 0.4;
    const u = (need - mine) / max - (-c.yaw - need) * damp / max; beat = (beat + DT * 4) % 1;
    steer = Math.abs(u) > 0.12 && beat < Math.abs(u) * 1.2 ? Math.sign(u) : 0;
    // sliding, the wheel means something else (the bend is followed, the thumb tightens or widens), and a driver knows it
    if (c.drift > 0.3) { const sd = Math.sign(wrap(dir - c.h)) || 1, x = Math.max(-1, Math.min(1, ((need - v * k(c.s + v * 0.1)) * sd / max - 0.1) / 0.6)); steer = Math.abs(x) > 0.15 && beat < Math.abs(x) ? Math.sign(x) * sd : 0; }
    let brake = 0; for (let d = 0; d < 170; d += 6) { const kk = Math.abs(k(c.s + d)); if (kk > 1e-3 && v * v > A / kk + 2 * B * d) { brake = 1; break; } }
    rest -= DT; if (drifts && tapLeft <= 0 && rest <= 0 && v > 26 && v < 62 && steer !== 0 && Math.abs(k(c.s + v * 0.35)) > 1 / 110 && Math.sign(k(c.s + v * 0.35)) === steer && k(c.s + v * 1.1) * steer > 1 / 220) { tapLeft = 0.45; lock = steer; rest = 6; }
    // turn first, then stab the brake: that is how a drift is asked for
    if (tapLeft > 0) { tapLeft -= DT; steer = lock; brake = tapLeft < 0.17 ? 1 : 0; }
    const straight = Math.abs(k(c.s + 30)) < (good ? 0.006 : 0.003) && Math.abs(k(c.s + 110)) < (good ? 0.008 : 0.004);
    const nitro = straight && !brake && (good ? c.nitro > 0.08 : c.nitro > 0.4);
    queue.push({ steer, throttle: brake ? 0 : 1, brake, nitro });
    return queue.length > 24 ? queue.shift()! : { ...go };
  };
}

export interface Result { place: number; time: number; margin: number; gaps: number[]; wallHits: number; carHits: number; rivalWall: number; rivalCar: number; overlap: number; stuck: number; }
export function race(kind: Kind, seed: number, spec: Spec = KAGERO, place: PlaceId = 'coast'): Result {
  const r = new Race([spec, spec, spec, spec], seed, undefined, undefined, place), drive = human(kind, seed), prev = [0, 0, 0, 0], cool = [0, 0, 0, 0], rub = [0, 0, 0, 0], landed = [0, 0, 0, 0];
  const out: Result = { place: 0, time: 0, margin: 0, gaps: [], wallHits: 0, carHits: 0, rivalWall: 0, rivalCar: 0, overlap: 0, stuck: 0 };
  while (r.cars.some(c => !c.done) && r.clock < 200) {
    r.step(DT, drive(r));
    r.cars.forEach((c, i) => {
      cool[i] -= DT;
      // a wall touch is any rubbing of the barrier; a car hit is a felt knock away from it
      if (c.scrape > 0 && rub[i] === 0 && cool[i] <= 0) { i === 3 ? out.wallHits++ : out.rivalWall++; cool[i] = 0.6; }
      else if (c.landings === landed[i] && c.hit > prev[i] + 0.04 && Math.abs(c.d) < ROAD / 2 - 1.6 && cool[i] <= 0) { i === 3 ? out.carHits++ : out.rivalCar++; cool[i] = 0.6; }
      prev[i] = c.hit; rub[i] = c.scrape; landed[i] = c.landings; // the thump of a landing is no knock if (r.clock > 6 && !c.done && c.speed < 4) out.stuck += DT;
      for (let j = i + 1; j < 4; j++) { const b = r.cars[j]; for (const p of [-1.25, 1.25]) for (const q of [-1.25, 1.25]) { const d = b.air || c.air ? 9 : Math.hypot(b.x - Math.sin(b.h) * q - c.x + Math.sin(c.h) * p, b.z - Math.cos(b.h) * q - c.z + Math.cos(c.h) * p); out.overlap = Math.max(out.overlap, 1.96 - d); } }
    });
  }
  const me = r.player.done || 200, riv = r.rivals.map(q => q.car.done || 200).sort((a, b) => a - b);
  out.time = me; out.place = 1 + riv.filter(x => x < me).length; out.margin = riv[0] - me; out.gaps = [riv[1] - riv[0], riv[2] - riv[1]]; return out;
}

/** Which ways of asking for a slide get one: the wheel goes over `lead` seconds before the brake, which is held `hold` seconds. Share that start. */
export function entries(spec: Spec = KAGERO): { share: number; quickest: number } {
  let n = 0, ok = 0, quickest = 9;
  for (const kmh of [65, 90, 130, 180]) for (const lead of [0.05, 0.1, 0.15, 0.25, 0.4, 0.8]) for (const hold of [0.1, 0.2, 0.35, 0.6]) {
    const t = pad(), c = rolling(kmh / 3.6, spec, t); let at = 0;
    run(c, t, lead + hold + 0.6, s => ({ ...go, steer: 1, brake: s >= lead && s < lead + hold ? 1 : 0 }), s => { if (!at && Math.abs(slipAngle(c)) > 0.26) at = s - lead; });
    n++; if (at) { ok++; quickest = Math.min(quickest, at); }
  }
  return { share: ok / n, quickest };
}
/** A held slide on the pad: seconds from the stab to nine tenths of the angle, then what each second of it costs and pays, wheel into the slide and wheel centred. */
export function held(spec: Spec = KAGERO): { full: number; angle: number; lossPerS: number; nitroPerS: number; kmhAfter8: number; exitLift: number; exitCounter: number } {
  const t = pad(), c = rolling(45, spec, t), angles: number[] = []; c.nitro = 0;
  run(c, t, 2.3, s => ({ ...go, steer: 1, brake: s > 0.3 && s < 0.45 ? 1 : 0 }), () => { angles.push(Math.abs(slipAngle(c))); });
  const angle = angles[angles.length - 1], full = (angles.findIndex(a => a >= angle * 0.9) + 1) * DT - 0.3, v0 = c.speed, n0 = c.nitro;
  run(c, t, 2, { ...go, steer: 1 }); const lossPerS = ((v0 - c.speed) * 3.6) / 2, nitroPerS = (c.nitro - n0) / 2;
  run(c, t, 4, { ...go, steer: 1 }); const kmhAfter8 = c.speed * 3.6;
  const out = (steer: number): number => { const d = new CarSim(spec); Object.assign(d, c); let at = 0; run(d, t, 2, s => ({ ...go, steer: s < 0.4 ? steer : 0 }), s => { if (!at && Math.abs(slipAngle(d)) < 0.07) at = s; }); return at; };
  return { full, angle: (angle * 180) / Math.PI, lossPerS, nitroPerS, kmhAfter8, exitLift: out(0), exitCounter: out(-1) };
}
/** One car alone on a real road with a two-button driver who asks for a slide at every real bend and holds it as long as the road keeps bending. */
export function slides(place: PlaceId, grip = false, spec: Spec = KAGERO, laps = 2): { time: number; count: number; longest: number; mean: number; chained: number; wall: number; score: number; nitro: number } {
  const r = new Race([spec], 0, [], laps, place, { mode: 'drift' }), c = r.player, t = r.track, line = new Rival(c, grip ? 0.98 : 0.9, 3.2); // grip: the clean line to beat
  const k = (s: number): number => t.k[((Math.floor((s / t.step) % t.n) + t.n) % t.n)];
  let beat = 0, ask = 0, sd = 0, on = 0, len = 0, rubbing = false, wall = 0, dir = 0, since = 0, count = 0, longest = 0, sum = 0, chained = 0, swaps = 0, nitro = 0, was = c.nitro;
  while (!c.done && r.clock < 500) {
    let inp: Input = line.drive(t, r.cars, c, r.clock); const v = c.speed;
    if (!grip && r.phase === 'race') {
      const p = t.at(c.s + 9 + v * 0.6, Math.max(-4, Math.min(4, k(c.s + 25 + v * 0.3) * 260))), want = Math.atan2(-(p.x - c.x), -(p.z - c.z)), way = v > 4 ? Math.atan2(-c.vx, -c.vz) : c.h;
      const need = (-2 * Math.max(v, 8) * Math.sin(wrap(want - (way + wrap(c.h - way) * 0.3)))) / Math.hypot(p.x - c.x, p.z - c.z), max = turnLimit(v, c.spec);
      beat = (beat + DT * 4) % 1;
      since = c.drift > 0.3 ? since + DT : 0;
      if (c.drift > 0.3) {
        const s = Math.sign(wrap(way - c.h)) || 1, x = Math.max(-1, Math.min(1, ((need - v * k(c.s + v * 0.1)) * s / max - 0.1) / 0.6)), next = k(c.s + v * 0.45);
        // the road turns the other way: flick across; the road goes on bending: keep the thumb on; straight: let go
        const steer = next * s < -0.007 ? -s : Math.abs(x) > 0.15 && beat < Math.abs(x) ? Math.sign(x) * s : Math.abs(next) > 0.004 && x > -0.5 ? (beat < 0.6 ? s : 0) : 0;
        inp = { steer: since < 0.5 && steer * s < 0 ? 0 : steer, throttle: 1, brake: inp.brake > 0.5 ? 1 : 0, nitro: false }; // nobody catches a slide he has only just asked for
      } else if (ask > 0) { ask -= DT; inp = { steer: dir, throttle: 1, brake: ask < 0.12 ? 1 : 0, nitro: false }; }
      else if (v > 20 && v < 60 && Math.abs(k(c.s + v * 0.35)) > 1 / 140 && Math.abs(c.d) < 5) { dir = Math.sign(k(c.s + v * 0.35)); ask = 0.34; }
    }
    r.step(DT, inp);
    const s = c.drift > 0.15 ? Math.sign(wrap(Math.atan2(-c.vx, -c.vz) - c.h)) : 0;
    if (s) { if (!on) { len = 0; swaps = 0; count++; } else if (s !== sd) swaps++; sd = s; on = 0.4; len += DT; } else if (on > 0 && (on -= DT) <= 0) { on = 0; longest = Math.max(longest, len); sum += len; if (swaps) chained++; }
    if (c.scrape > 0 && !rubbing) wall++; rubbing = c.scrape > 0;
    if (!c.boosting) nitro += Math.max(0, c.nitro - was); was = c.nitro;
  }
  return { time: c.done || 500, count, longest: Math.max(longest, len * +(on > 0)), mean: count ? sum / count : 0, chained, wall, score: r.drift.score, nitro };
}
export const BENDS: PlaceId[] = ['coast', 'beyoglu', 'tokyo', 'como', 'roma'];
/** `npx tsx tools/telemetry.ts --drift` */
export function driftReport(): void {
  const e = entries(), h = held(), f = (v: number, p = 2): string => v.toFixed(p);
  console.log(`entry: ${f(e.share * 100, 0)}% of ways start, quickest ${f(e.quickest)} s; full angle ${f(h.full)} s, ${f(h.angle, 1)} deg; held: ${f(h.lossPerS, 1)} km/h lost per s, nitro ${f(h.nitroPerS)} per s, ${f(h.kmhAfter8, 0)} km/h after 8 s; exit lift ${f(h.exitLift)} s, counter ${f(h.exitCounter)} s`);
  for (const p of BENDS) { const s = slides(p), g = slides(p, true); console.log(`${p}: slides ${s.count}, mean ${f(s.mean)} s, longest ${f(s.longest)} s, chained ${s.chained}, wall ${s.wall}, score ${s.score}, nitro ${f(s.nitro)} | time ${f(s.time, 1)} vs grip ${f(g.time, 1)} (grip nitro ${f(g.nitro)}, wall ${g.wall})`); }
}

const mean = (a: number[]): number => a.reduce((s, x) => s + x, 0) / a.length;
export function report(seeds: number): Record<string, number | string> {
  const s = sprint(), d = drift(), o: Record<string, number | string> = {}, f = (k: string, v: number, p = 2): void => { o[k] = +v.toFixed(p); };
  f('0-100 s', s.to100); f('0-200 s', s.to200); f('top km/h', s.top, 0); o['shift times s'] = s.shifts.join(' ');
  f('100-0 m', braking().dist, 1); f('200-0 m', braking(55.56).dist, 1);
  for (const k of [80, 200]) f(`tap ${k} m`, tap(k)); for (const k of [80, 160]) { f(`lane change ${k} s`, laneChange(k)); const c = cornering(k); f(`lat g ${k}`, c.g); f(`yaw 63% ${k} s`, c.delay, 3); }
  f('drift entry s', d.entry); f('drift angle deg', d.angle, 1); f('drift loss km/h (2.5s)', d.loss, 1); f('drift nitro gain', d.nitro); f('angle 0.8s after lift', d.inner, 1); f('countersteer exit s', d.exit); f('exit overshoot deg', d.over, 1); f('exit yaw jerk rad/s2', d.maxJerk, 1);
  f('head-on to 80 km/h s', recovery(), 2);
  for (const a of [10, 70]) { const w = wall(a); f(`wall ${a}deg loss km/h`, w.loss, 1); f(`wall ${a}deg 3s later km/h`, w.after, 0); }
  for (const kind of ['throttle', 'ordinary', 'good'] as const) {
    const rs = Array.from({ length: seeds }, (_, i) => race(kind, i + 1));
    o[`${kind} places`] = [1, 2, 3, 4].map(p => rs.filter(x => x.place === p).length).join('/'); f(`${kind} time s`, mean(rs.map(x => x.time)), 1); f(`${kind} margin to best rival s`, mean(rs.map(x => x.margin)), 1);
    f(`${kind} wall hits/lap`, mean(rs.map(x => x.wallHits)) / LAPS, 1); f(`${kind} car hits/lap`, mean(rs.map(x => x.carHits)) / LAPS, 1); f(`${kind}: rival wall hits/lap`, mean(rs.map(x => x.rivalWall)) / LAPS / 3); f(`${kind}: rival car hits/lap`, mean(rs.map(x => x.rivalCar)) / LAPS / 3);
    if (kind !== 'throttle') { o[`${kind} seeds with gaps 0.5-4 s`] = rs.filter(x => x.gaps.every(g => g >= 0.5 && g <= 4)).length; if (kind === 'good') o['good seeds won by 1-5 s'] = rs.filter(x => x.margin >= 1 && x.margin <= 5).length; }
    o[`${kind}: rival gaps s`] = `${Math.min(...rs.flatMap(x => x.gaps)).toFixed(1)}..${Math.max(...rs.flatMap(x => x.gaps)).toFixed(1)} mean ${mean(rs.flatMap(x => x.gaps)).toFixed(1)}`;
    f(`${kind} max overlap m`, Math.max(...rs.map(x => x.overlap))); f(`${kind} stuck s`, mean(rs.map(x => x.stuck)), 1);
  }
  return o;
}

if (process.argv[1]?.endsWith('telemetry.ts') && process.argv.includes('--drift')) driftReport();
else if (process.argv[1]?.endsWith('telemetry.ts')) {
  const arg = (k: string): string | undefined => process.argv.find(a => a.startsWith(`--${k}=`))?.split('=')[1];
  const now = report(Number(arg('seeds') ?? 20)), base = arg('base'), was = base ? (JSON.parse(readFileSync(base, 'utf8')) as Record<string, number | string>) : undefined;
  for (const [k, v] of Object.entries(now)) console.log(`| ${k.padEnd(34)} |${was ? ` ${String(was[k] ?? '-').padStart(18)} |` : ''} ${String(v).padStart(18)} |`);
  const out = arg('json'); if (out) writeFileSync(out, JSON.stringify(now, null, 1));
}
