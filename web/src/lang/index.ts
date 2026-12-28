/** The language in use and its texts. No DOM here, so node tests can load whatever reads it. */
import type { HudText, Lines } from '../race/hud';
import type { PadText } from '../input';
import type { UI } from '../screens/text';
import { settings } from '../screens/settings';
import { LOCALES, pickLang, type Lang } from './pick';
import * as de from './de';
import * as es from './es';
import * as fr from './fr';
import * as it from './it';

/** What one added language brings; Turkish and English stand next to the code that shows them. */
export interface Pack { ui: UI; hud: HudText; lines: Lines; pads: PadText; words: Record<string, string> }
export const PACK: Record<Exclude<Lang, 'tr' | 'en'>, Pack> = { it, de, fr, es };
export const LANG: Lang = pickLang(settings.lang, globalThis.navigator?.language);
export const TR = LANG === 'tr', LOCALE = LOCALES[LANG];
/** A two-language text in the language in use; the others are looked up by the English. */
export const say = (t: { tr: string; en: string }): string => (LANG === 'tr' ? t.tr : LANG === 'en' ? t.en : PACK[LANG].words[t.en] ?? t.en);
/** A whole table of texts in the language in use. */
export const table = <K extends keyof Pack>(key: K, tr: Pack[K], en: Pack[K]): Pack[K] => (LANG === 'tr' ? tr : LANG === 'en' ? en : PACK[LANG][key]);
