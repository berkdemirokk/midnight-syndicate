/** Where players stop and what breaks: a small log kept on the phone.
 *
 *  Nothing leaves the phone until `COLLECT` holds a collector's https address (the owner's choice of service) and the
 *  player has left "Share anonymous data" on. There is no player or device id: each line carries how far the career
 *  has got (races run, best chapter, days since the first start), which is enough to see where people stop, and no
 *  name, plate text, Game Center id or IP-derived value is put in it. Errors keep their message and the file and line,
 *  cut short, without the page address.
 *
 *  Imports nothing from the game, so main.ts can start it before anything else can fail. */
import { store } from './screens/settings';

/** The collector's address. Empty: the log stays on the phone. The owner sets it once a service is chosen (HANDOFF.md).
 *  For PostHog (the suggested service): 'https://eu.i.posthog.com/batch/' with FORMAT 'posthog' and KEY the project token (phc_..., public by design). */
export const COLLECT = '';
export const FORMAT: 'plain' | 'posthog' = 'plain';
export const KEY = '';
/** Same format a collector receives; kept on the phone either way, newest last. */
export interface Line { t: number; k: string; d?: Record<string, string | number | boolean>; p: Progress }
export interface Progress { races: number; chapter: number; day: number }

const STORE = 'se.measure', CAP = 200, ERRORS_PER_START = 5;
interface Kept { first: number; lines: Line[]; sent: number; off?: boolean }
const read = (): Kept => {
  try { const k = JSON.parse(store.getItem(STORE) ?? 'null'); if (k && typeof k.first === 'number' && Array.isArray(k.lines)) return { first: k.first, lines: k.lines.slice(-CAP), sent: Math.min(k.sent | 0, k.lines.length), off: k.off === true }; } catch { /* damaged: start again */ }
  return { first: Date.now(), lines: [], sent: 0 };
};
let fmt: 'plain' | 'posthog' = FORMAT, key = KEY;
let kept = read(), progress: () => Omit<Progress, 'day'> = () => ({ races: 0, chapter: 0 }), errors = 0, url = COLLECT;
const save = (): void => store.setItem(STORE, JSON.stringify(kept));

/** Cuts a value to something short and plain: no page address, no long text. */
export const plain = (v: unknown, max = 120): string => String(v ?? '').replace(/(?:https?|app|file|capacitor):\/\/[^\s)]*\//g, '').replace(/\s+/g, ' ').slice(0, max);

/** How far the player is, asked on every line (career.ts answers once the save is read). */
export const progressFrom = (f: () => Omit<Progress, 'day'>): void => { progress = f; };

/** One line in the log. */
export const mark = (k: string, d?: Line['d']): void => {
  let p: Progress; try { p = { ...progress(), day: Math.floor((Date.now() - kept.first) / 864e5) }; } catch { p = { races: 0, chapter: 0, day: 0 }; }
  kept.lines.push({ t: Math.round(Date.now() / 1000), k: plain(k, 24), ...(d ? { d: Object.fromEntries(Object.entries(d).slice(0, 8).map(([a, b]) => [plain(a, 16), typeof b === 'string' ? plain(b, 60) : b])) } : {}), p });
  if (kept.off) kept.sent = kept.lines.length; // kept on the phone, never sent later
  if (kept.lines.length > CAP) { const cut = kept.lines.length - CAP; kept.lines.splice(0, cut); kept.sent = Math.max(0, kept.sent - cut); }
  save();
};

/** The player's switch in Settings; shown only when there is somewhere to send to. */
export const sharing = (): boolean => !kept.off;
export const share = (on: boolean): void => { kept.off = !on; if (!on) kept.sent = kept.lines.length; /* what was held back stays unsent */ save(); };
export const canSend = (): boolean => /^https:\/\/[^/\s]+\//.test(url) && (fmt !== 'posthog' || /^phc_\w+$/.test(key));

/** A random id for this start only, never stored: PostHog needs one per event; it does not follow the player from start to start. */
const visit = Math.random().toString(36).slice(2, 12) + Date.now().toString(36);
/** What goes over the wire for the chosen format. */
export const body = (lines: Line[], format: 'plain' | 'posthog' = FORMAT, key = KEY): string => format === 'posthog'
  ? JSON.stringify({ api_key: key, batch: lines.map(l => ({ event: `se_${l.k}`, distinct_id: visit, timestamp: new Date(l.t * 1000).toISOString(), properties: { ...l.d, ...l.p, $process_person_profile: false } })) })
  : JSON.stringify({ app: 'street-empire', v: 1, lines });
/** Sends what is new, once, when the game goes to the background (as text/plain, which needs no CORS preflight from app://). Returns how many lines went (0 when nothing may leave). */
export const flush = (send: (u: string, body: string) => boolean = (u, b) => (typeof navigator !== 'undefined' && navigator.sendBeacon ? navigator.sendBeacon(u, new Blob([b], { type: 'text/plain' })) : false)): number => {
  if (!canSend() || kept.off) return 0;
  const fresh = kept.lines.slice(kept.sent); if (!fresh.length) return 0;
  let ok = false; try { ok = send(url, body(fresh, fmt, key)); } catch { ok = false; }
  if (ok) { kept.sent = kept.lines.length; save(); return fresh.length; }
  return 0;
};

/** Errors that reach the window: message, file and line, a few per start so a loop cannot fill the log. */
const caught = (msg: unknown, where?: string): void => { if (++errors > ERRORS_PER_START) return; mark('error', { m: plain(msg), ...(where ? { at: plain(where, 60) } : {}) }); };

/** Starts the log: the opening line, error capture, and a send when the game is hidden. */
/** Did the last run end without the game going to the background first? iOS ending the web view (memory) or a freeze that
 *  was swiped away both leave the mark set; going to the background clears it. Returns what was running then, or undefined. */
const ALIVE = 'se.alive';
export const lastEnd = (was: string | null): string | undefined => (was && was !== '0' ? was.slice(0, 16) : undefined);
export const alive = (where: string | false): void => store.setItem(ALIVE, where === false ? '0' : where.slice(0, 16) || '1');

export const startMeasure = (): void => {
  if (typeof window === 'undefined') return;
  const crashed = lastEnd(store.getItem(ALIVE)); if (crashed) mark('crash', { was: crashed }); alive('start');
  document.addEventListener('visibilitychange', () => alive(document.visibilityState === 'hidden' ? false : document.body?.dataset.mode ?? '1'));
  addEventListener('pagehide', () => alive(false));
  addEventListener('error', e => caught(e.message || (e.error as Error | undefined)?.message, e.filename ? `${e.filename}:${e.lineno}` : undefined));
  addEventListener('unhandledrejection', e => { const r = e.reason as { message?: unknown; stack?: unknown } | undefined; caught(r?.message ?? r, typeof r?.stack === 'string' ? r.stack.split('\n')[1] : undefined); });
  addEventListener('pagehide', () => flush());
  document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') flush(); });
  mark('open', { first: kept.lines.length === 0 });
};

/** For tests and the QA tools only. */
export const _measure = { lines: (): Line[] => kept.lines, sent: (): number => kept.sent, reset: (): void => { kept = { first: Date.now(), lines: [], sent: 0 }; errors = 0; url = COLLECT; fmt = FORMAT; key = KEY; save(); }, to: (u: string, f: 'plain' | 'posthog' = 'plain', k = ''): void => { url = u; fmt = f; key = k; }, caught };
