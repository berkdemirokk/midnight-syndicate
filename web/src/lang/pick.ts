/** The languages and how one is chosen. Imports nothing: settings.ts and the tests read it. */
export const LANGS = { tr: 'Türkçe', en: 'English', it: 'Italiano', de: 'Deutsch', fr: 'Français', es: 'Español' } as const;
export type Lang = keyof typeof LANGS;
export const LOCALES: Record<Lang, string> = { tr: 'tr-TR', en: 'en-GB', it: 'it-IT', de: 'de-DE', fr: 'fr-FR', es: 'es-ES' };
export const isLang = (v: unknown): v is Lang => typeof v === 'string' && Object.hasOwn(LANGS, v);
/** The saved choice, else the phone's language, else English. */
export const pickLang = (saved: unknown, phone = ''): Lang => { const l = phone.slice(0, 2).toLowerCase(); return isLang(saved) ? saved : isLang(l) ? l : 'en'; };
