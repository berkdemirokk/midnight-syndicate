/** The few moments worth slowing down for: a long jump, a takedown, a near miss at speed, the last roadblock, a photo finish. No DOM. Only the frame loop's time is scaled, never the simulation's step. */
import type { Race } from './sim';

/** At most one in this many seconds. */
const REST = 8, LONG = 0.8;
export class Drama {
  private left = 0; private rest = 0; private seen = 0; private block = false; private photo = false; private flown = -1;
  /** true on the frame a moment begins */
  began = false;
  /** and whether it is a car the player has just taken down */
  wreck = false;
  /** How fast the race should run this frame, 1 = as usual. wall: real seconds. */
  step(R: Race, wall: number): number {
    const me = R.player; let why = false; this.began = this.wreck = false; this.rest -= wall;
    if (R.skills.count !== this.seen) { this.seen = R.skills.count; this.wreck = R.skills.last === 'wreck'; why = this.wreck || (R.skills.last === 'near' && me.speed > 45); }
    if (me.air > 0.35 && me.jumped !== 'low' && me.hang > 1.2 && this.flown !== me.landings) { this.flown = me.landings; why = true; this.rest = 0; } // a long jump, whatever came just before
    const L = R.track.length, p = R.police;
    if (p && !this.block && p.blocks === 2 && p.block.length) { const to = (p.blockAt - me.s + L) % L; if (to < 14 && me.speed > 20) why = this.block = true; }
    if (!this.photo && R.rivals.length && !me.done && me.lap === R.laps - 1 && L - me.s < 24 && R.live.some(o => o !== me && Math.abs(o.progress(R.track) - me.progress(R.track)) < 5)) why = this.photo = true;
    if (why && this.rest <= 0 && R.phase === 'race') { this.left = LONG; this.rest = REST; this.began = true; }
    if (this.left <= 0) return 1;
    this.left -= wall; return 0.35 + 0.65 * Math.max(0, 1 - this.left / 0.3); // eases back over the last third
  }
}
