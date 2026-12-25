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

/** Steps of saving, from cool to very hot: share of the resolution, of the particles and of the mirror, and frames a second. */
export const STEPS = [{ scale: 1, rate: 1, mirror: 1, fps: 60 }, { scale: 0.9, rate: 0.8, mirror: 0.75, fps: 60 }, { scale: 0.75, rate: 0.55, mirror: 0.5, fps: 30 }, { scale: 0.65, rate: 0.4, mirror: 0.4, fps: 30 }];
/** iOS thermalState 0 to 3 and Low Power Mode to a step. */
export const heatLevel = (thermal: number, low: boolean): number => Math.max(low ? 2 : 0, thermal >= 1 && thermal <= 3 ? Math.floor(thermal) : 0);
/** How long it has to stay cooler before one step is given back, seconds: the picture must not flicker between two. */
export const COOL = 30;
export const heat = { level: 0, want: 0, cool: 0 };
export const warm = (dt: number): number => {
  if (heat.want >= heat.level) { heat.level = heat.want; heat.cool = 0; } else if ((heat.cool += dt) >= COOL) { heat.level--; heat.cool = 0; }
  return heat.level;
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
