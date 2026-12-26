/** The iOS shell's side of the game: haptics out, heat in, and the pacing that answers it. Without the shell every call does nothing. */
import { settings } from './screens/settings';
import type { Race } from './race/sim';

export type Haptic = 'shift' | 'hit' | 'nitro' | 'drift' | 'count' | 'win' | 'tap' | 'ready';
/** Least time between two of a kind, ms: a car grinding along a wall must not turn into a buzz. */
const GAP: Record<Haptic, number> = { shift: 150, hit: 140, nitro: 400, drift: 600, count: 300, win: 1000, tap: 60, ready: 0 };
const last: Partial<Record<Haptic, number>> = {};
type Shell = { postMessage(m: { n: Haptic; k: number }): void };
const shell = (): Shell | undefined => (globalThis as { webkit?: { messageHandlers?: { se?: Shell } } }).webkit?.messageHandlers?.se;
export const haptic = (n: Haptic, k = 1, now = performance.now()): void => {
  if ((n !== 'ready' && !settings.haptics) || now - (last[n] ?? -1e9) < GAP[n]) return;
  last[n] = now; shell()?.postMessage({ n, k });
};

let gear = 1, hit = 0, boost = false, drift = false, beat = 4, phase = 'grid';
/** What the player's car is doing this frame, as taps under the thumbs. */
export const feel = (R: Race): void => {
  const c = R.player, count = Math.max(0, Math.ceil(-R.clock));
  if (R.phase === 'grid' && count > 3) { gear = c.gear; beat = 4; phase = 'grid'; }
  if (count < beat && count <= 3) haptic('count', count ? 0.6 : 1); beat = count;
  if (c.gear > gear) haptic('shift'); gear = c.gear;
  if (c.hit > hit + 0.12) haptic('hit', Math.min(1, c.hit)); hit = c.hit;
  if (c.boosting && !boost) haptic('nitro'); boost = c.boosting;
  const slide = c.drift > 0.15 && c.speed > 12; if (slide && !drift) haptic('drift'); drift = slide;
  if (R.phase === 'finish' && phase !== 'finish' && R.result === 1) haptic('win'); phase = R.phase;
};

/** Steps of saving, from cool to very hot: share of the resolution, of the particles and of the mirror, how many pictures share one mirror, and frames a second.
 *  The first warning already takes a third of the pixels away: a phone that is let go to "serious" is dimmed by iOS and takes minutes to come back. */
export const STEPS = [{ scale: 1, rate: 1, mirror: 1, every: 2, fps: 60 }, { scale: 0.8, rate: 0.7, mirror: 0.6, every: 3, fps: 60 }, { scale: 0.7, rate: 0.5, mirror: 0.5, every: 2, fps: 30 }, { scale: 0.6, rate: 0.35, mirror: 0.4, every: 3, fps: 30 }];
/** The menu and the garage hardly move by themselves: full rate only while they are touched and for this long after, seconds. */
export const LIVELY = 2.5;
export const idleFps = (since: number, fps: number): number => (since < LIVELY ? fps : Math.min(fps, 30));
/** iOS thermalState 0 to 3 and Low Power Mode to a step. */
export const heatLevel = (thermal: number, low: boolean): number => Math.max(low ? 2 : 0, thermal >= 1 && thermal <= 3 ? Math.floor(thermal) : 0);
/** How long it has to stay cooler before one step is given back, seconds: the picture must not flicker between two. */
export const COOL = 75;
export const heat = { level: 0, want: 0, cool: 0 };
export const warm = (dt: number): number => {
  if (heat.want >= heat.level) { heat.level = heat.want; heat.cool = 0; } else if ((heat.cool += dt) >= COOL) { heat.level--; heat.cool = 0; }
  return heat.level;
};

/** The safety net of the "auto" picture: shares of the resolution, stepped by frame time against the chosen rate. */
export const SHARE = [1, 0.9, 0.81, 0.73, 0.66, 0.6];
/** Down a small step after two seconds too slow; up again after a good spell, which doubles each time a climb did not last. */
export const governor = (): ((dt: number, fps: number) => number) => {
  let step = 0, mean = 0, good = 0, since = 0, hold = 8, climbed = false;
  return (dt, fps) => {
    if (dt <= 0 || dt > 0.09) return SHARE[step]; // a stall or a hidden tab says nothing about the picture's cost
    const want = 1 / fps; since += dt; mean = mean ? mean + (dt - mean) * Math.min(1, dt * 2) : dt;
    if (mean > want * 1.15) { good = 0; if (since >= 2 && step < SHARE.length - 1) { step++; if (climbed) hold = Math.min(240, hold * 2); climbed = false; since = 0; mean = want; } }
    else if (mean < want * 1.06 && step && (good += dt) >= hold && since >= 2) { step--; climbed = true; since = good = 0; }
    return SHARE[step];
  };
};

/** Even pacing on any screen rate: true when the next picture is due. A long stall starts the beat again instead of catching up. */
export const pacer = (): ((now: number, fps: number) => boolean) => {
  let due = 0;
  return (now, fps) => { const step = 1000 / fps; if (now < due - 4) return false; due = now - due > step ? now + step : due + step; return true; };
};

if (typeof document !== 'undefined') {
  Object.assign(globalThis, { seHeat: (thermal: number, low: boolean) => { heat.want = heatLevel(Number(thermal) || 0, low === true); } });
  // Menu buttons answer with the lightest tap; the driving pads stay quiet
  addEventListener('click', e => { if ((e.target as Element).closest?.('button:not(.pad),summary')) haptic('tap'); }, true);
  haptic('ready'); // the shell answers with the heat as it is now
}
