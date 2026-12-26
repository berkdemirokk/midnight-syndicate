/** QA: drift score arithmetic (the real drift() text from hud.ts, run with a stand-in page) and the wrong-way rule on the real sim. `npx tsx tools/qa_hudmath.ts` */
import { readFileSync, writeFileSync, unlinkSync } from 'node:fs';
import { FLEET } from '../src/car/fleet';
import { EVENTS, rivalSpec } from '../src/career';
import { Race, Rival, type CarSim } from '../src/race/sim';

const src = readFileSync('src/race/hud.ts', 'utf8'), body = src.slice(src.indexOf('const drift = '), src.indexOf('let fitted'));
const rule = /against = (race\.phase[^;]+);/.exec(src)![1];
writeFileSync('tools/_qa_drift.ts', `export const make = (S: any, shown: Record<string,string>, el: any) => { const $ = (_: string) => el, put = (k: string, v: string) => { shown[k] = v; }, play = () => {}, T = { drift: 'Drift', lost: 'lost', nitro: 'Nitro' }; ${body} return drift; };`);
let bad = 0; const ok = (x: boolean, m: string): void => { if (!x) { bad++; console.log('FAIL', m); } };
try {
  const { make } = await import('./_qa_drift.ts' as string);
  const el = () => ({ className: '', classList: { contains: (c: string) => false } });
  const run = (speed: number, angle: number, secs: number, after: { hit?: number } = {}) => {
    const S = { drift: 0, grace: 0, time: 0, gain: 0, nitro: 0.2, bank: 0 }, shown: Record<string, string> = {}, e = el(), f = make(S, shown, e), c = { drift: angle, speed, nitro: 0.2, boosting: false, hit: 0 }, dt = 1 / 60;
    for (let i = 0; i < Math.round(secs / dt); i++) { c.nitro += 0.05 * dt; f(c, dt); }
    const built = S.drift; c.drift = 0; c.hit = after.hit ?? 0; for (let i = 0; i < 40; i++) f(c, dt);
    return { built, shown, cls: e.className, S };
  };
  const want = (speed: number, angle: number, secs: number): number => { let t = 0, sum = 0; for (let i = 0; i < Math.round(secs * 60); i++) { t += 1 / 60; sum += speed * angle * 14 * Math.min(4, 1 + Math.floor(t / 1.2)) / 60; } return sum; };
  for (const [v, a, s] of [[30, 0.5, 1], [30, 0.5, 3], [45, 0.3, 6]]) { const r = run(v, a, s); console.log(`drift ${v} m/s ${a} ${s}s: built ${r.built.toFixed(0)} expected ${want(v, a, s).toFixed(0)} shown ${r.shown['#dscore']} ${r.shown['#dmult']} ${r.shown['#dgain']} -> ${r.cls}`); ok(Math.abs(r.built - want(v, a, s)) < 1, 'points'); ok(Number(r.shown['#dscore']) === Math.round(r.built / 10) * 10, 'shown score'); ok(r.cls === 'banked', 'banked'); ok(r.shown['#dgain'] === `+${Math.round(0.05 * s * 100)}% Nitro`, `nitro reported ${r.shown['#dgain']}`); }
  const hit = run(30, 0.5, 2, { hit: 0.6 }); ok(hit.cls === 'lost' && hit.S.drift === 0, 'a knock loses it'); console.log('knock ->', hit.cls);
  const slow = run(11, 0.9, 3); ok(slow.built === 0, 'nothing under 12 m/s');
} finally { unlinkSync('tools/_qa_drift.ts'); }

const against = new Function('race', 'c', 'tx', 'tz', `return ${rule};`) as (r: Race, c: CarSim, tx: number, tz: number) => boolean;
const at = (r: Race): boolean => { const c = r.player, i = c.idx % r.track.n; return against(r, c, r.track.tx[i], r.track.tz[i]); };
for (const e of [EVENTS[0], EVENTS[2], EVENTS[4], EVENTS[5], EVENTS[9]]) {
  const r = new Race([...(['kagero', 'falke', 'lumessa'] as const).map(c => rivalSpec(c, e)), FLEET.funke.spec], 3, e.skills, e.laps, e.place), me = new Rival(r.player, 0.93, 3.2, 5);
  let held = 0, shown = 0; while (r.phase !== 'finish' && r.clock < 400) { r.step(1 / 60, me.drive(r.track, r.cars, r.player, r.clock)); held = at(r) ? held + 1 / 60 : 0; if (held > 0.8) shown++; }
  // turned round on the road and driven off: how long until the banner
  const w = new Race([...(['kagero', 'falke', 'lumessa'] as const).map(c => rivalSpec(c, e)), FLEET.funke.spec], 3, e.skills, e.laps, e.place);
  while (w.clock < 3) w.step(1 / 60, { steer: 0, throttle: 0, brake: 1, nitro: false });
  w.player.h += Math.PI; let t = 0, run = 0; // driven backwards by force: by hand the car brings itself round (sim.ts:151)
  while (t < 6 && run <= 0.8) { w.step(1 / 60, { steer: 0, throttle: 0, brake: 0, nitro: false }); const c = w.player, i = c.idx % w.track.n; c.h = Math.atan2(w.track.tx[i], w.track.tz[i]); c.vx = -10 * w.track.tx[i]; c.vz = -10 * w.track.tz[i]; t += 1 / 60; run = at(w) ? run + 1 / 60 : 0; }
  console.log(`${e.id} ${e.place}: banner frames in a normal race ${shown}; driving backwards banner at ${run > 0.8 ? t.toFixed(1) + ' s' : 'never'}`); ok(shown === 0, 'false wrong way'); ok(run > 0.8, 'wrong way not shown');
}
console.log(bad ? `FAILED ${bad}` : 'PASS');
