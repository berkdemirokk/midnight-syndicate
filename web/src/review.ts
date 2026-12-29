/** When to ask for a rating: after a win the player earned, never early, and never twice in 120 days.
 *  The iOS shell adds the rest: once a version (ios/App.swift), and iOS itself shows the box at most three times a year and may show nothing. */
import { store } from './screens/settings';

const KEY = 'se.review';
export const MIN_RACES = 8, GAP_DAYS = 120;
export const lastAsked = (raw: string | null): number | undefined => { const n = Number(raw); return raw && Number.isFinite(n) && n > 0 ? n : undefined; };
/** won: first place in a career, daily or weekly race (not online, not a quick race); races: races finished in the career save. */
export const wouldAsk = (last: number | undefined, won: boolean, races: number, now: number): boolean =>
  won && races >= MIN_RACES && (last === undefined || now - last >= GAP_DAYS * 864e5);
/** Asks the iOS shell for the rating box if the rule allows it, and remembers when. Off the phone it does nothing. */
export const maybeAsk = (won: boolean, races: number, now = Date.now()): boolean => {
  const shell = (globalThis as { webkit?: { messageHandlers?: { se?: { postMessage(m: { n: string; k: number }): void } } } }).webkit?.messageHandlers?.se;
  if (!shell) return false;
  const last = lastAsked(store.getItem(KEY)); if (last !== undefined && now < last) store.setItem(KEY, String(now)); // a clock set back starts the wait again
  if (!wouldAsk(lastAsked(store.getItem(KEY)), won, races, now)) return false;
  store.setItem(KEY, String(now)); shell.postMessage({ n: 'review', k: 1 }); return true;
};
