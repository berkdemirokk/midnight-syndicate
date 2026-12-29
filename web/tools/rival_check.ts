/** Rivals through every career race with a field: how far the winner is ahead, and whether any rival does something silly (rubs the walls lap after lap, stops, sits still).
 *  `npx tsx tools/rival_check.ts [skill] [seeds]`. The player drives the funke brought to the event's strength, so the margin is the driver against the field, not the garage. */
import { EVENTS, eventSpecs, rivalNames, rivalSpec } from '../src/career';
import { FIELD } from '../src/race/modes';
import { Race, Rival } from '../src/race/sim';
import { standings } from '../src/race/standings';

const skill = Number(process.argv[2] ?? 0.93), seeds = Number(process.argv[3] ?? 4), DT = 1 / 60;
const med = (a: number[]): number => [...a].sort((x, y) => x - y)[a.length >> 1];
let worst = { wall: 0, stuck: 0, id: '' }; const sum = { races: 0, slide: 0, drifter: 0, worstDrifter: 0, all: 0 };
for (const e of EVENTS) {
  if (!FIELD[e.mode] || e.car) continue;
  const byStyle: Record<string, number> = {}, slides: number[] = []; const margins: number[] = [], walls: number[] = [], stuck: number[] = [], places: number[] = [], spread: number[] = [];
  for (let seed = 1; seed <= seeds; seed++) {
    const r = new Race(eventSpecs(e, rivalSpec('funke', e), ['kagero', 'falke', 'lumessa', 'halcyon', 'kante', 'meridian', 'sperber']), seed, e.skills, e.laps, e.place, { mode: e.mode, traffic: e.traffic, names: rivalNames(e) });
    const me = new Rival(r.player, skill, 3.2, seed + 99), rub = r.rivals.map(() => 0), touches = r.rivals.map(() => 0), still = r.rivals.map(() => 0);
    let margin = NaN, slide = 0;
    while ((r.phase !== 'finish' || r.live.some(c => !c.done && !c.out)) && r.clock < 600) {
      r.step(DT, me.drive(r.track, r.live, r.player, r.clock, r.traffic?.cars));
      r.rivals.forEach((q, i) => {
        const c = q.car; if (c.out || c.done) return;
        if (c.scrape > 0 && rub[i] === 0) touches[i]++; rub[i] = c.scrape;
        if (r.clock > 6 && c.speed < 4 && c.spin <= 0) still[i] += DT;
        if (q.style === 'drifter' && c.drift > 0.05) slide += DT;
      });
      // the moment the player is in: + seconds ahead of the next car (its guess), - seconds behind the winner
      if (Number.isNaN(margin) && r.phase === 'finish') { const s = standings(r), mine = s.find(x => x.me)!; margin = e.mode === 'knockout' ? (mine.place === 1 ? 1 : -1) * mine.place : mine.place === 1 ? s[1]?.guess || s[1]?.gap || 0 : -mine.gap; }
    }
    const done = r.cars.filter(c => c.done).map(c => c.done).sort((a, b) => a - b);
    margins.push(margin); places.push(r.result); walls.push(Math.max(...touches) / r.laps); r.rivals.forEach((q, i) => { byStyle[q.style] = Math.max(byStyle[q.style] ?? 0, touches[i] / r.laps); }); stuck.push(Math.max(...still)); if (done.length > 1) spread.push(done[done.length - 1] - done[0]); slides.push(slide / r.laps);
  }
  if (byStyle.drifter !== undefined) { sum.races++; sum.slide += slides.reduce((a, b) => a + b, 0) / slides.length; sum.drifter += byStyle.drifter; sum.worstDrifter = Math.max(sum.worstDrifter, byStyle.drifter); }
  sum.all += walls.reduce((a, b) => a + b, 0) / walls.length;
  const w = Math.max(...walls), st = Math.max(...stuck); if (w > worst.wall) worst = { ...worst, wall: w, id: e.id }; worst.stuck = Math.max(worst.stuck, st);
  console.log(e.id.padEnd(6), e.mode.padEnd(8), e.place.padEnd(9), e.rain ? 'wet' : 'dry', 'places', places.join(''), 'margin s', e.mode === 'knockout' ? '-' : med(margins).toFixed(1).padStart(5),
    'field spread s', spread.length ? med(spread).toFixed(1).padStart(5) : '    -', 'worst rival wall touches/lap', w.toFixed(1), 'longest stop s', st.toFixed(1), 'drifter slide s/lap', med(slides).toFixed(1), Object.entries(byStyle).map(([k, v]) => k[0] + v.toFixed(1)).join(' '));
}
console.log('most wall touches/lap by one rival', worst.wall.toFixed(1), 'at', worst.id, '· longest stop s', worst.stuck.toFixed(1));
console.log('drifter races', sum.races, '· mean slide s/lap', (sum.slide / sum.races).toFixed(2), '· drifter wall touches/lap summed', sum.drifter.toFixed(1), 'worst', sum.worstDrifter.toFixed(1), '· worst-rival touches/lap summed over races', sum.all.toFixed(1));
