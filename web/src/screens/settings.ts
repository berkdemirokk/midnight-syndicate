/** Sound, music, language and whether the controls were explained. Imported before ctx.ts, so it must import nothing. */
export interface Settings { sound: boolean; music: boolean; lang?: 'tr' | 'en'; seen: boolean; }
const KEY = 'se.settings';
/** localStorage that stays quiet when the browser blocks it. */
export const store = {
  getItem: (k: string): string | null => { try { return localStorage.getItem(k); } catch { return null; } },
  setItem: (k: string, v: string): void => { try { localStorage.setItem(k, v); } catch { /* storage blocked */ } },
  removeItem: (k: string): void => { try { localStorage.removeItem(k); } catch { /* storage blocked */ } },
};
const read = (): Partial<Settings> => { try { return JSON.parse(store.getItem(KEY) ?? '{}') ?? {}; } catch { return {}; } };
const was = read();
export const settings: Settings = { sound: was.sound !== false, music: was.music !== false, lang: was.lang === 'tr' || was.lang === 'en' ? was.lang : undefined, seen: was.seen === true };
export const keep = (): void => store.setItem(KEY, JSON.stringify(settings));
// ctx.ts and the HUD take the language from the browser; a chosen language stands in for it.
if (settings.lang && typeof navigator !== 'undefined') Object.defineProperty(navigator, 'language', { value: settings.lang, configurable: true });
