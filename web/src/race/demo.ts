/**
 * DEV ONLY, for reviewing effects: ?auto&fxdemo=drift|nitro|scrape|crash|land|smash|down|pack|bump|wrong|finish|curve|damage|lane|jump|roll|burst|turn|tunnel (?at=seconds) puts the player in that situation and holds it.
 * Only view.ts calls this, and only in autopilot (?auto) runs; a player's race never reaches it. It is the one place that writes the simulation.
 */
import type { Damage } from '../car/damage';
import { cam, q } from '../ctx';
import { Fx } from './fx';
import { TUNNEL } from './place';
import { Rival, ROAD, type Input, type Race } from './sim';

export const demo = (name: string, race: Race, frame: (dt: number) => void, damage: (c: Race['player']) => Damage): void => {
  const T = race.track, me = race.player, N: Input = { steer: 0, throttle: 1, brake: 0, nitro: false };
  const put = (c: typeof me, s: number, d: number, v: number): void => { c.place(T, s, d); c.lap = 0; c.vx = -Math.sin(c.h) * v; c.vz = -Math.cos(c.h) * v; };
  // curve: the autopilot's first 45 s from the grid, camera values collected on window.__curve (30 per second, nothing drawn)
  if (name === 'curve') {
    const auto = new Rival(me, 0.98, 3.2), out: unknown[] = [], w = window as unknown as { __cam: unknown; __curve: unknown[] };
    for (let i = 1; race.clock < 45; i++) { race.step(1 / 120, auto.drive(T, race.cars, me, race.clock)); if (i % 4 === 0) { frame(1 / 30); out.push(w.__cam); } }
    w.__curve = out; return;
  }
  // Rivals out of the way unless the scene wants them
  race.cars.forEach((c, i) => { if (c !== me) put(c, 900 + i * 12, 0, 20); }); race.phase = 'race'; race.clock = 20;
  let age = 0, script: () => Input = () => N, run = 1.2;
  const w = window as unknown as { __fxCover?: () => unknown };
  w.__fxCover = () => ({ smokeScreens: +Fx.last!.cover(cam).toFixed(2) });
  let after: (() => void) | undefined;
  if (name === 'drift') {
    let at = 0; while (at < T.n - 1 && !(at * T.step > 320 && Math.abs(T.k[at]) > 0.012)) at++; const sg = Math.sign(T.k[at]);
    put(me, at * T.step - 48, -sg * 3, 37); script = () => ({ steer: sg * (age < 0.62 ? 1 : 0.7), throttle: 1, brake: age > 0.36 && age < 0.55 ? 1 : 0, nitro: false }); run = 1.5; // turn in, then stab the brake
  } else if (name === 'nitro') { put(me, 40, 2, 56); me.nitro = 1; script = () => ({ ...N, nitro: true }); run = 0.8; }
  else if (name === 'scrape') { put(me, 60, ROAD / 2 - 1.1, 42); script = () => ({ ...N, steer: 0.25 }); run = 0.45; }
  else if (name === 'crash') { put(me, 60, ROAD / 2 - 3, 45); me.h -= 0.45; me.vx = -Math.sin(me.h) * 45; me.vz = -Math.cos(me.h) * 45; run = 0.14; }
  // land and smash call the effects as the race would; the picture is taken a few frames later
  else if (name === 'land') { put(me, 80, 0, 42); run = 0.5; after = () => Fx.last!.land(me.x, me.z, 1); }
  else if (name === 'smash') { put(me, 80, 0, 30); run = 0.5; after = () => Fx.last!.smashed(me.x - Math.sin(me.h) * 2.4 + Math.cos(me.h) * 1.3, me.z - Math.cos(me.h) * 2.4 - Math.sin(me.h) * 1.3, 0xe8641c); }
  // a rival beside the player spins out; the slow motion and the lens follow as in a race
  else if (name === 'down') { put(me, 80, 1.6, 50); put(race.cars[0], 82.5, -1.2, 47); run = 0.2; after = () => { race.downed = race.cars[0]; race.cars[0].spin = 2; race.cars[0].spinDir = 1; race.skills.give('wreck'); }; }
  else if (name === 'pack') { const at = +(q.get('kmh') ?? 166) / 3.6; put(me, 80, 2.5, at); [[9, -2.6, -1], [17, 2, -2], [28, -1, -3]].forEach(([ds, d, v], i) => put(race.cars[i], 80 + ds, d, at + v)); run = 0.9; script = () => ({ ...N, throttle: 0.2 }); }
  // the long ramps (their road must have one: coast and izmir for jump, galata and izmir for roll), the burst and the full turn
  else if (name === 'jump' || name === 'roll') { const r = T.ramps.find(o => o.kind === (name === 'jump' ? 'big' : 'twist')) ?? T.ramps[0]; put(me, r.s - 30, r.d, 62); run = +(q.get('at') ?? 1.5); }
  else if (name === 'burst') { put(me, 80, 1.5, 50); put(race.cars[0], 79, -1.6, 49); me.nitro = 1; let go = true; script = () => { const burst = go; go = false; return { ...N, burst }; }; run = +(q.get('at') ?? 0.15); }
  else if (name === 'turn') { put(me, 80, 1.6, 44); put(race.cars[0], 81, -1.4, 43); let go = true; script = () => { const turn = go; go = false; return { ...N, turn }; }; run = +(q.get('at') ?? 0.4); }
  else if (name === 'bump') { put(me, 80, 0.4, 48); put(race.cars[0], 86, -0.6, 36); run = 0.3; }
  else if (name === 'wrong') { put(me, 80, 0, 14); me.h += Math.PI; me.vx *= -1; me.vz *= -1; run = 0.9; script = () => ({ ...N, steer: 0.01 }); } // hands on the wheel, or the car turns itself round
  // the side lane: coming up to it, in its mouth and inside, one rival ahead
  else if (name === 'lane') { const b = T.bypass[+(q.get('lane') ?? 0)] ?? T.bypass[0], auto = new Rival(me, 0.95, 0); auto.keen = 1; put(me, b.a - 90, 0, 34); put(race.cars[0], b.a - 60, 0, 34); race.rivals[0].keen = 1; script = () => auto.drive(T, [me], me, race.clock); run = +(q.get('at') ?? 3); }
  // ?from= metres before the mouth
  else if (name === 'tunnel') { const a = TUNNEL[T.place][0] - +(q.get('from') ?? 45), auto = new Rival(me, 0.95, 0); put(me, a, 1.5, 48); put(race.cars[0], a + 16, -2.2, 48); put(race.cars[1], a + 34, 2, 49); script = () => auto.drive(T, race.cars, me, race.clock); run = +(q.get('at') ?? 1); after = () => { race.step = () => {}; }; }
  else if (name === 'finish') { put(me, T.length - 40, 1, 40); me.lap = race.laps - 1; run = 4.4; } // the last metres, then the turn round the car's nose
  // damage: nothing moves; ?dmg=light|heavy marks the player and a rival turned towards the lens (?dmg=none leaves both clean), ?side= turns the player's car
  else if (name === 'damage') {
    const level = q.get('dmg') ?? 'heavy', turn = +(q.get('side') ?? 0.9), rival = race.cars[0];
    put(me, 80, 1.8, 20); me.h += turn; put(rival, 86.5, -2.2, 0); rival.h += +(q.get('rh') ?? 2.5);
    race.step = () => {}; for (let i = 0; i < 45; i++) frame(1 / 30);
    for (const [c, sg] of [[me, turn > 0 ? -1 : 1], [rival, -1]] as const) { // the flank the lens sees
      const d = damage(c);
      if (level === 'light') { d.rub(sg * 0.95, 0.52, 0.7, 0.5); d.knock(sg * 0.85, 0.55, -1.6, 0.25); }
      if (level === 'heavy') { for (const z of [-0.9, 0.7]) d.rub(sg * 0.95, 0.52, z, 2); d.knock(sg * 0.6, 0.5, -2.1, 1); d.knock(sg * 0.7, 0.6, 2.1, 0.95); d.knock(sg * 0.95, 0.55, 0, 0.7); d.knock(-sg * 0.6, 0.55, 2.1, 0.6); }
    }
    for (let i = 0; i < 30; i++) frame(1 / 30); return;
  }
  else return;
  const step = race.step.bind(race), DT = 1 / 120;
  race.step = dt => { age += dt; step(dt, script()); };
  for (let i = 1; i <= run * 120; i++) { race.step(DT, N); if (i % 4 === 0) frame(4 * DT); }
  after?.();
};
