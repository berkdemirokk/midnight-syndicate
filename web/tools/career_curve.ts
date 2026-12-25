/** Win rate and money through the career for scripted drivers who spend as they go: `npx tsx tools/career_curve.ts [skill]`. */
import { FLEET, type CarId } from '../src/car/fleet';
import { EVENTS, PARTS, PRICE, buyCar, buyPart, isOpen, newSave, partPrice, rating, rivalSpec, settle, spec } from '../src/career';
import { Race, Rival } from '../src/race/sim';
const skill = Number(process.argv[2] ?? 0.93), s = newSave();
for (const e of EVENTS) {
  const places = [1, 2, 3, 4, 5, 6].map(seed => {
    const r = new Race([...(['kagero', 'falke', 'lumessa'] as CarId[]).map(c => rivalSpec(c, e)), spec(s)], seed, e.skills, e.laps, e.place), me = new Rival(r.player, skill, 3.2, seed + 99);
    while (r.phase !== 'finish' && r.clock < 400) r.step(1 / 60, me.drive(r.track, r.cars, r.player, r.clock)); return r.result || 4;
  });
  const mid = [...places].sort()[2], open = isOpen(s, e); console.log(e.id, open ? '' : 'LOCKED', 'places', places.join(''), 'car', s.car, rating(spec(s)), 'money', s.money);
  settle(s, e, mid, 90, 3);
  const next = (Object.keys(PRICE) as CarId[]).filter(c => !s.cars[c] && PRICE[c] * 1.15 < s.money).sort((a, b) => rating(FLEET[b].spec) - rating(FLEET[a].spec))[0]; if (next && rating(FLEET[next].spec) > rating(spec(s)) - 25) buyCar(s, next);
  for (let i = 0; i < 2; i++) { const p = [...PARTS].sort((a, b) => s.cars[s.car]!.tune[a] - s.cars[s.car]!.tune[b])[0]; if (partPrice(s.car, s.cars[s.car]!.tune[p]) < s.money * 0.4) buyPart(s, p); }
}
