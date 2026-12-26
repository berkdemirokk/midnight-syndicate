/** QA: race rules over seeds, places and career events. `npx tsx tools/qa_rules.ts` */
import { EVENTS, rivalSpec, newSave, spec, settle, wallCounter, lockReason, starCount, isOpen } from '../src/career';
import { Race, Rival } from '../src/race/sim';
import { PLACES, type PlaceId } from '../src/race/place';
const DT = 1 / 120;
let bad = 0; const fail = (m: string) => { bad++; console.log('FAIL', m); };
for (const place of Object.keys(PLACES) as PlaceId[]) for (const laps of [2, 3]) {
  let stuck = 0, worstSlow = 0, unfinished = 0, n = 0;
  for (let seed = 1; seed <= 8; seed++) {
    const r = new Race(undefined, seed * 7919, [0.95, 0.92, 0.89], laps, place), me = new Rival(r.player, 0.97, 3.2, 0), slow = [0, 0, 0];
    while (r.phase !== 'finish' && r.clock < 400) { r.step(DT, me.drive(r.track, r.cars, r.player, r.clock)); if (r.clock > 6) r.rivals.forEach((q, i) => { if (q.car.speed < 4) slow[i] += DT; }); if (r.position() < 1 || r.position() > 4) fail('position'); }
    const pTime = r.player.done; const pPos = r.result;
    // let rivals finish after the player
    while (r.clock < pTime + 60 && r.cars.some(c => !c.done)) r.step(DT, { steer: 0, throttle: 0, brake: 0, nitro: false });
    n++; if (!pTime) fail(`${place} ${laps} seed ${seed} player never finished`);
    if (r.rivals.some(q => !q.car.done)) unfinished++;
    const sorted = [...r.cars].sort((a, b) => (a.done || 1e9) - (b.done || 1e9)); if (r.cars.every(c => c.done) && sorted.indexOf(r.player) + 1 !== pPos) fail(`${place} ${laps} seed ${seed}: result ${pPos} but finish order ${sorted.indexOf(r.player) + 1}`);
    if (r.cars.some(c => c.done && c.lap < laps)) fail('done before laps');
    worstSlow = Math.max(worstSlow, ...slow); if (Math.max(...slow) > 3) stuck++;
    if (r.order.indexOf(r.player) + 1 !== r.position()) fail('order');
  }
  console.log(place, laps, 'laps: seeds', n, 'rivals slow>3s in', stuck, 'worst slow s', worstSlow.toFixed(1), 'rivals unfinished +60s', unfinished);
}
// idle player: comes last; rivals still finish; result screen data
for (const place of Object.keys(PLACES) as PlaceId[]) {
  const r = new Race(undefined, 5, undefined, 2, place); while (r.clock < 250) r.step(DT, { steer: 0, throttle: 0, brake: 0, nitro: false });
  console.log('idle', place, 'phase', r.phase, 'pos', r.position(), 'rivals done', r.rivals.map(q => q.car.done.toFixed(0)).join(' '));
}
// drive backwards over the line must not give laps
{ const r = new Race(); r.clock = 0; let max = -9; for (let i = 0; i < 120 * 40; i++) { r.step(DT, { steer: 0, throttle: 0, brake: 1, nitro: false }); max = Math.max(max, r.player.lap); } console.log('reverse 40s: lap', r.player.lap, 'max', max, 's', r.player.s.toFixed(0)); }
// clean-star counter
{ const w = wallCounter(); for (let i = 0; i < 600; i++) w.step(DT, 0.5); if (w.hits !== 1) fail('rub counts ' + w.hits); }
// stars when a player only ever finishes 2nd or 3rd (no wins): how far does the career go?
{ const s = newSave(); let last = ''; for (const e of EVENTS) { if (!isOpen(s, e)) { console.log('always 2nd, never wins: locked at', e.id, 'need', e.stars, 'have', starCount(s), JSON.stringify(lockReason(s, e)?.stars), 'last open', last); break; } last = e.id; settle(s, e, 2, 100, 0); } }
// money over one run of wins
{ const s = newSave(); let m = s.money; for (const e of EVENTS) { const o = settle(s, e, 1, 100, 0); if (s.money !== m + o.money) fail('money'); m = s.money; } console.log('all wins total', m, 'stars', starCount(s)); const o = settle(s, EVENTS[0], 4, 100, 0); console.log('repeat last place pays', o.money, 'first event purse', EVENTS[0].purse); }
console.log(bad ? 'FAIL ' + bad : 'PASS');
// every career event with its own rivals: anyone stuck, anyone not finishing
for (const e of EVENTS) { let worst = 0, late = 0; for (let seed = 1; seed <= 3; seed++) { const r = new Race([rivalSpec('kagero', e), rivalSpec('falke', e), rivalSpec('lumessa', e), spec(newSave())], seed * 131, e.skills, e.laps, e.place), slow = [0, 0, 0]; while (r.clock < 300 && r.cars.slice(0, 3).some(c => !c.done)) { r.step(DT, { steer: 0, throttle: 0, brake: 0, nitro: false }); if (r.clock > 6) r.rivals.forEach((q, i) => { if (!q.car.done && q.car.speed < 4) slow[i] += DT; }); } worst = Math.max(worst, ...slow); late += r.cars.slice(0, 3).filter(c => !c.done).length; } if (worst > 3 || late) console.log(e.id, e.place, 'rival stuck', worst.toFixed(1), 's, unfinished', late); }
console.log('event sweep done');
