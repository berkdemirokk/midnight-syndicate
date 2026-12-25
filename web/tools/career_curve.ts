/** Win rate and money through the career for scripted drivers who spend as they go: `npx tsx tools/career_curve.ts [skill]`. RAM=1 drives into rivals on purpose, to see that knocking them out is no cheap win. */
import { FLEET, type CarId } from '../src/car/fleet';
import { EVENTS, PARTS, PRICE, buyCar, buyPart, eventSpecs, isOpen, newSave, partPrice, rating, settle, spec, targetsOf } from '../src/career';
import { Drifter, FIELD } from '../src/race/modes';
import { Race, Rival } from '../src/race/sim';
const skill = Number(process.argv[2] ?? 0.93), s = newSave();
for (const e of EVENTS) {
  const lent = e.car ? FLEET[e.car].spec : spec(s), targets = targetsOf(e);
  // Each mode is driven the way it asks: drift events by the script that throws the tail out. A solo event has no luck in it, so seeds are skills around yours
  let wrecks = 0; const scores: number[] = [], places = [1, 2, 3, 4, 5, 6].map(seed => {
    const r = new Race(eventSpecs(e, lent, ['kagero', 'falke', 'lumessa']), seed, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police, targets }), k = skill + (FIELD[e.mode] ? 0 : (seed - 3.5) * 0.006);
    const me = e.mode === 'drift' ? new Drifter(r.player, k) : new Rival(r.player, k, 3.2, FIELD[e.mode] ? seed + 99 : 0);
    while (r.phase !== 'finish' && r.clock < 400) {
      const inp = me.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars);
      // the bully: a rival alongside or just ahead is turned into, on nitro
      if (process.env.RAM) for (const o of r.rivals) { const c = o.car, p = r.player, g = c.progress(r.track) - p.progress(r.track); if (!c.out && c.spun <= 0 && g > -2 && g < 9 && Math.abs(c.d - p.d) < 4) { inp.steer = Math.max(-0.93, Math.min(0.93, (c.d - p.d) * 0.5)); inp.nitro = true; } }
      r.step(1 / 60, inp);
    }
    wrecks += r.rivals.filter(q => q.car.spun > 0).length; scores.push(r.drift.score); return r.result || 4;
  });
  const mid = [...places].sort()[2], open = isOpen(s, e); console.log(e.id, e.mode.padEnd(8), process.env.RAM ? `spun ${wrecks}` : '', open ? '' : 'LOCKED', 'places', places.join(''), 'car', s.car, rating(spec(s)), 'money', s.money);
  settle(s, e, mid, 90, 3, scores[2]);
  const next = (Object.keys(PRICE) as CarId[]).filter(c => !s.cars[c] && PRICE[c] * 1.15 < s.money).sort((a, b) => rating(FLEET[b].spec) - rating(FLEET[a].spec))[0]; if (next && rating(FLEET[next].spec) > rating(spec(s)) - 25) buyCar(s, next);
  for (let i = 0; i < 2; i++) { const p = [...PARTS].sort((a, b) => s.cars[s.car]!.tune[a] - s.cars[s.car]!.tune[b])[0]; if (partPrice(s.car, s.cars[s.car]!.tune[p]) < s.money * 0.4) buyPart(s, p); }
}
