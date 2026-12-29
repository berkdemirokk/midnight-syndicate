/** Speed and distance in the player's unit: km/h and km, or mph and miles (Settings). Imports only the settings, so tests can load it. */
import { settings } from './screens/settings';

export type Units = 'km' | 'mi';
const MILE = 1609.344;
/** Speed in m/s, shown as a whole number in the chosen unit. */
export const speed = (ms: number, u: Units = settings.units): number => Math.round(ms * (u === 'mi' ? 3600 / MILE : 3.6));
export const speedUnit = (u: Units = settings.units): string => (u === 'mi' ? 'mph' : 'km/h');
/** km/h as the garage tables hold them, in the chosen unit. */
export const kmh = (v: number, u: Units = settings.units): number => (u === 'mi' ? (v * 1000) / MILE : v);
/** Metres as a distance with its unit, one decimal, in the given number format. */
export const distance = (m: number, fmt: (v: number, d: number) => string, u: Units = settings.units): string => `${fmt(m / (u === 'mi' ? MILE : 1000), 1)} ${u === 'mi' ? 'mi' : 'km'}`;
/** The first guess before the player picks: miles where the language says the US or the UK. */
export const unitsFor = (locale: string | undefined): Units => (/^en-(US|GB)$/i.test(locale ?? '') ? 'mi' : 'km');
