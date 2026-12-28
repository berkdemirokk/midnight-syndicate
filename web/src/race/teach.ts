/** Teaching on the road: one short prompt at the moment it helps, gone once the player has done the thing, never shown again. No DOM. */
import { store } from '../screens/settings';
import type { Race } from './sim';

export type Lesson = 'pads' | 'launch' | 'steer' | 'brake' | 'drift' | 'nitro' | 'mark' | 'draft' | 'wall' | 'burst' | 'turn';
const KEY = 'se.taught', MISSED = 'se.taught.launch';
const load = (): Lesson[] => { try { const a = JSON.parse(store.getItem(KEY) ?? '[]'); return Array.isArray(a) ? a : []; } catch { return []; } };
export const forget = (): void => { store.removeItem(KEY); store.removeItem(MISSED); };

export class Teacher {
  readonly done = new Set<Lesson>(load());
  constructor() { if (this.done.has('steer')) this.done.add('pads'); } // someone who has driven before knows the buttons
  now?: Lesson;
  private shown = 0; private rest = 1; private held = 0; private rub = 0; private perfects = -1;
  private learn(l: Lesson): void { if (this.done.has(l)) return; this.done.add(l); store.setItem(KEY, JSON.stringify([...this.done])); if (this.now === l) { this.now = undefined; this.rest = 1.5; } }
  step(race: Race, dt: number): Lesson | undefined {
    // The timed start, on the grid: shown until it has been done once, or missed on three starts
    if (race.skills.tally.launch) this.learn('launch');
    // The first grid: which button is which while the lamps come on, then the timed start
    if (race.phase === 'grid' && this.now === 'pads' && race.clock > -1.3) this.learn('pads');
    if (race.phase === 'grid') return (this.now = !this.done.has('pads') ? 'pads' : !this.done.has('launch') && race.clock > -3 ? 'launch' : undefined);
    if (this.now === 'pads') this.learn('pads'); // a race picked up after its start
    if (this.now === 'launch') { if (race.clock < 0.35) return this.now; const missed = Number(store.getItem(MISSED) ?? 0) + 1; store.setItem(MISSED, String(missed)); if (missed >= 3) this.learn('launch'); this.now = undefined; this.rest = 0.6; }
    if (race.phase !== 'race') return (this.now = undefined);
    const c = race.player, t = race.track, v = c.speed, k = (ahead: number): number => Math.abs(t.k[Math.floor((c.s + ahead) / t.step) % t.n]);
    // what the player has just done, prompted or not
    this.held = Math.abs(c.steer) > 0.6 && c.untouched === 0 ? this.held + dt : 0;
    // Pressed along the barrier: said while it lasts, learnt by coming off it
    if (c.scrape > 0.2) this.rub += dt; else { if (this.now === 'wall' && this.shown > 1) this.learn('wall'); this.rub = 0; }
    if (this.held > 0.35) this.learn('steer'); if (c.braking && v > 15) this.learn('brake'); if (c.drift > 0.35) this.learn('drift'); if (c.boosting) this.learn('nitro'); if (c.draft > 0.5) this.learn('draft'); if (c.bursts) this.learn('burst'); if (c.turns) this.learn('turn');
    if (race.skills.count !== this.perfects) { if (this.perfects >= 0 && race.skills.last === 'perfect') this.learn('mark'); this.perfects = race.skills.count; }
    const bend = v > 24 && Math.max(k(v * 1.1), k(v * 1.8)) > 0.008;
    const when: Record<Lesson, boolean> = {
      pads: false, launch: false, wall: this.rub > 0.8,
      steer: race.clock > 0.4, brake: bend, drift: this.done.has('brake') && bend, mark: this.done.has('nitro') && c.boosting,
      nitro: c.nitro > 0.3 && v > 20 && k(20) < 0.004 && k(60) < 0.004,
      draft: v > 25 && race.live.some(o => { const g = o.progress(t) - c.progress(t); return o !== c && g > 8 && g < 30; }),
      burst: c.nitro >= 0.995 && v > 20 && k(20) < 0.004 && k(60) < 0.004,
      turn: this.done.has('nitro') && v > 30 && c.nitro > 0.2 && k(20) < 0.004 && k(60) < 0.004 && race.live.some(o => o !== c && Math.abs(o.progress(t) - c.progress(t)) < 7),
    };
    if (this.now) { this.shown += dt; if (this.shown > 3.5 && !when[this.now]) { this.now = undefined; this.rest = 1.5; } else if (this.shown > 7) { this.now = undefined; this.rest = 8; } return this.now; }
    if ((this.rest -= dt) > 0) return undefined;
    this.now = (['wall', 'brake', 'drift', 'burst', 'mark', 'nitro', 'turn', 'draft', 'steer'] as const).find(l => !this.done.has(l) && when[l]); this.shown = 0; return this.now;
  }
}
