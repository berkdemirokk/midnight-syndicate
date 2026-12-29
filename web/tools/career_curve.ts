/** Win and podium rate and money through both seasons for a scripted driver who spends as it goes: `npx tsx tools/career_curve.ts [skill]`. RAM=1 drives into rivals on purpose, to see that knocking them out is no cheap win. */
import { FLEET, type CarId } from '../src/car/fleet';
import { CHAPTERS, EVENTS, PARTS, PRICE, buyCar, buyPart, eased, eventSpecs, newSave, partPrice, rating, settle, spec, targetsOf } from '../src/career';
import { Drifter, FIELD } from '../src/race/modes';
import { Race, Rival } from '../src/race/sim';
const skill = Number(process.argv[2] ?? 0.93), s = newSave(), rows: { chapter: number; win: number; podium: number; tries: number }[] = [];
for (const [n, base] of EVENTS.entries()) {
  let places: number[] = [], tries = 0, mid = 4, score = 0;
  // a driver off the podium goes again, as a player does: how many goes it takes is part of the curve
  for (; tries < 8 && mid > 3; tries++) {
    const e = eased(base, s.miss[base.id]), lent = e.car ? FLEET[e.car].spec : spec(s), targets = targetsOf(e, s.miss[e.id]), scores: number[] = [];
    // Each mode is driven the way it asks: drift events by the script that throws the tail out. A solo event has no luck in it, so seeds are skills around yours
    const got = [1, 2, 3, 4, 5, 6].map(seed => {
      const r = new Race(eventSpecs(e, lent, ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), seed + tries * 6, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, police: e.police, targets }), k = skill + (FIELD[e.mode] ? 0 : (seed - 3.5) * 0.006);
      const me = e.mode === 'drift' ? new Drifter(r.player, k) : new Rival(r.player, k, 3.2, FIELD[e.mode] ? seed + 99 + tries * 6 : 0);
      while (r.phase !== 'finish' && r.clock < 600) {
        const inp = me.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars);
        // the bully: a rival alongside or just ahead is turned into, on nitro
        if (process.env.RAM) for (const o of r.rivals) { const c = o.car, p = r.player, g = c.progress(r.track) - p.progress(r.track); if (!c.out && c.spun <= 0 && g > -2 && g < 9 && Math.abs(c.d - p.d) < 4) { inp.steer = Math.max(-0.93, Math.min(0.93, (c.d - p.d) * 0.5)); inp.nitro = true; } }
        r.step(1 / 60, inp);
      }
      scores.push(r.drift.score); return r.result || 4;
    });
    if (!tries) places = got; mid = [...got].sort()[2]; score = scores[2]; settle(s, e, mid, 90, 3, score);
  }
  rows.push({ chapter: base.chapter, win: places.filter(p => p === 1).length / 6, podium: places.filter(p => p <= 3).length / 6, tries: mid > 3 ? 99 : tries });
  console.log(n + 1, base.id, base.mode.padEnd(8), 'places', places.join(''), mid > 3 ? 'STUCK' : tries > 1 ? `goes ${tries}` : '', 'car', s.car, rating(spec(s)), 'money', s.money);
  const next = (Object.keys(PRICE) as CarId[]).filter(c => !s.cars[c] && PRICE[c] * 1.15 < s.money).sort((a, b) => rating(FLEET[b].spec) - rating(FLEET[a].spec))[0]; if (next && rating(FLEET[next].spec) > rating(spec(s)) - 25) buyCar(s, next);
  for (let i = 0; i < 4; i++) { const p = [...PARTS].sort((a, b) => s.cars[s.car]!.tune[a] - s.cars[s.car]!.tune[b])[0]; if (partPrice(s.car, s.cars[s.car]!.tune[p]) < s.money * 0.4) buyPart(s, p); }
}
const pc = (a: number[]): string => `${Math.round((100 * a.reduce((x, y) => x + y, 0)) / Math.max(1, a.length))}%`;
for (let c = 0; c < CHAPTERS.length; c++) { const r = rows.filter(x => x.chapter === c); console.log(`chapter ${c + 1}: win ${pc(r.map(x => x.win))} podium ${pc(r.map(x => x.podium))} stuck ${r.filter(x => x.tries > 8).length}`); }
console.log(`all: win ${pc(rows.map(x => x.win))} podium ${pc(rows.map(x => x.podium))}`);
