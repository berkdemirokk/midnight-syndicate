/** Cloud save: the save also lives in iCloud, so a new phone or a reinstall gets the career back.
 *
 *  The rule: of the save on the phone and the one in iCloud, the one further on is kept and played; the other is never
 *  deleted but put aside under `se.save.other`. Further on = more stars, then more races run, then more money; a tie keeps
 *  the phone's. A save that cannot be read is never chosen.
 *
 *  The iOS side (an NSUbiquitousKeyValueStore bridge named "cloud") is not in this build: it needs the iCloud capability
 *  switched on for the app first. Without it every call here does nothing. */
import { SAVE_KEY, readSave, starCount, type Save } from './career';
import { store } from './screens/settings';

export const OTHER = `${SAVE_KEY}.other`;
const readable = (text: string | null): boolean => { try { const o = JSON.parse(text ?? ''); return !!o && o.v === 1; } catch { return false; } };
/** How far a save has got, as numbers to compare in order. */
export const progress = (s: Save): [number, number, number] => [starCount(s), s.races, s.money];
const ahead = (a: [number, number, number], b: [number, number, number]): number => a[0] - b[0] || a[1] - b[1] || a[2] - b[2];
/** Which of two stored texts to play: 'phone', 'cloud', or 'same' when they hold the same game. */
export const pick = (phone: string | null, cloud: string | null): 'phone' | 'cloud' | 'same' => {
  if (!readable(cloud)) return 'phone';
  if (!readable(phone)) return 'cloud';
  if (phone === cloud) return 'same';
  return ahead(progress(readSave(cloud)), progress(readSave(phone))) > 0 ? 'cloud' : 'phone';
};

type Shell = { postMessage(m: { cmd: 'get' } | { cmd: 'put'; save: string }): void };
const shell = (): Shell | undefined => (globalThis as { webkit?: { messageHandlers?: { cloud?: Shell } } }).webkit?.messageHandlers?.cloud;
export const cloudReady = (): boolean => !!shell();

/** The answer to 'get': decides, and returns true when the phone now holds the cloud's save (the game then starts again on it). */
export const arrived = (cloud: string | null): boolean => {
  const phone = store.getItem(SAVE_KEY), which = pick(phone, cloud);
  if (which === 'cloud') { if (phone) store.setItem(OTHER, phone); store.setItem(SAVE_KEY, cloud!); return true; }
  if (which === 'phone' && phone && readable(cloud) && cloud !== phone) store.setItem(OTHER, cloud!); // the cloud's older game is kept aside too
  if (which === 'phone' && phone) shell()?.postMessage({ cmd: 'put', save: phone });
  return false;
};
let last = '';
/** After each save on the phone: the same text goes to iCloud, once per change. */
export const sendSave = (text: string): void => { if (text !== last) { last = text; shell()?.postMessage({ cmd: 'put', save: text }); } };
/** At start: ask iOS for the cloud's copy; its answer comes to window.seCloud. */
export const startCloud = (reload: () => void): void => {
  if (!cloudReady()) return;
  (globalThis as { seCloud?: (t: string | null) => void }).seCloud = t => { if (arrived(typeof t === 'string' ? t : null)) reload(); };
  shell()!.postMessage({ cmd: 'get' });
};
