/** The shop's rules: one-time purchases. The first five are the products version 1.1.0 sold, so what was bought then comes back by itself;
 *  the two after them (1.3.0) are looks only, as the economy plan has it: real money never buys Cash or upgrades (a pack's car comes untuned, and can be bought with race money too).
 *  Cars in a pack can all be earned by racing too; paints are looks only. The app's side is ios/Store.swift. No DOM: runs in tests. */
import { FLEET, type CarId } from './car/fleet';
import { newTune, type Save } from './career';

export type Sku = 'starter_pack' | 'premium_car_collection' | 'legendary_collection' | 'exclusive_paint_pack' | 'vip_collection' | 'rainy_night_pack' | 'supporter_pack' | 'bosphorus_night_pack';
export type Paint = [hex: string, tr: string, en: string];
export interface Pack { sku: Sku; name: { tr: string; en: string }; cars: CarId[]; paints: Paint[]; /** neon, stickers and pearl free on every car, and a neon colour of its own (career.ts theme) */ looks?: true; }
export const PACKS: Pack[] = [
  { sku: 'starter_pack', name: { tr: 'Başlangıç paketi', en: 'Starter pack' }, cars: ['kagero'], paints: [['#00a3e0', 'Buz mavisi', 'Ice blue'], ['#b7ce0a', 'Asit sarısı', 'Acid yellow']] },
  { sku: 'premium_car_collection', name: { tr: 'Seçkin araçlar', en: 'Premium cars' }, cars: ['halcyon', 'falke'], paints: [] },
  { sku: 'legendary_collection', name: { tr: 'Efsane', en: 'The legend' }, cars: ['vantaro'], paints: [['#ff2400', 'Alev kırmızısı', 'Flame red'], ['#e3d2a6', 'Şampanya', 'Champagne'], ['#6e7276', 'Titanyum', 'Titanium']] },
  { sku: 'exclusive_paint_pack', name: { tr: 'Özel renkler', en: 'Exclusive paints' }, cars: [], paints: [['#f2f0e6', 'Fildişi', 'Ivory'], ['#14b8a6', 'Nane', 'Mint'], ['#d6336c', 'Fuşya', 'Fuchsia'], ['#e8a317', 'Safran', 'Saffron'], ['#5b6cff', 'Elektrik mavisi', 'Electric blue'], ['#2e2a3b', 'Gece moru', 'Midnight plum'], ['#9fe870', 'Fıstık yeşili', 'Pistachio'], ['#b87333', 'Bakır', 'Copper']] },
  { sku: 'vip_collection', name: { tr: 'VIP renkler', en: 'VIP paints' }, cars: [], paints: [['#d4af37', 'Altın', 'Gold'], ['#c0c7d1', 'Platin', 'Platinum'], ['#7a0019', 'Yakut', 'Ruby'], ['#0b3d2e', 'Zümrüt', 'Emerald']] },
  // 1.3.0, looks only: a themed set from the rain at night, and a thank-you for players who want to back the game
  { sku: 'rainy_night_pack', name: { tr: 'Yağmurlu gece', en: 'Rainy night' }, cars: [], paints: [['#16324a', 'Islak asfalt mavisi', 'Wet asphalt blue'], ['#7fd4ff', 'Neon buz', 'Neon ice'], ['#ff5fa2', 'Tabela pembesi', 'Sign pink'], ['#2b2f36', 'Yağmur grisi', 'Rain grey'], ['#ffb347', 'Sokak lambası', 'Street lamp'], ['#0e5e5a', 'Gece yeşili', 'Night green']] },
  { sku: 'supporter_pack', name: { tr: 'Destekçi paketi', en: 'Supporter pack' }, cars: [], paints: [['#8e6bff', 'Destekçi moru', 'Supporter violet'], ['#f5e6c8', 'Krem altın', 'Cream gold'], ['#101018', 'Gece siyahı', 'Night black']] },
  // 1.4.0, looks only: a theme. Neon, stickers and pearl stay for game cash too; the pack makes them free on every car and adds its own teal neon and three paints
  { sku: 'bosphorus_night_pack', name: { tr: 'Boğaz gecesi', en: 'Bosphorus night' }, cars: [], looks: true, paints: [['#0f2a44', 'Boğaz laciverti', 'Bosphorus navy'], ['#19d3d0', 'Vapur turkuazı', 'Ferry teal'], ['#c9a227', 'Köprü altını', 'Bridge gold']] },
];
export const THEME: Sku = 'bosphorus_night_pack';
/** The starter pack is offered once in the game's life: after a win, while the App Store has named its price, and only if nothing in it is owned yet.
 *  It is never offered again once seen, whatever the player did with it, and never as a screen of its own: it is a card on the result. */
export const starterDue = (won: boolean, price: string | undefined, owned: readonly Sku[], seen: boolean, s: Save): boolean =>
  won && !!price && !seen && !owned.includes('starter_pack') && !nothingNew(s, PACKS[0]);
export const isSku = (x: unknown): x is Sku => PACKS.some(p => p.sku === x);
/** Puts what was paid for into the garage. Safe to repeat at every start; never takes anything away. True when something was new. */
export const grant = (s: Save, owned: readonly Sku[]): boolean => {
  let fresh = false;
  for (const p of PACKS) if (owned.includes(p.sku)) for (const id of p.cars) if (!s.cars[id]) { s.cars[id] = { tune: newTune(), paint: FLEET[id].paint }; fresh = true; }
  return fresh;
};
/** Everything in a pack is already there, won by racing: it must not be sold. Paints cannot be won. */
export const nothingNew = (s: Save, p: Pack): boolean => !p.paints.length && p.cars.every(c => !!s.cars[c]);
export const paintsOf = (owned: readonly Sku[]): Paint[] => PACKS.filter(p => owned.includes(p.sku)).flatMap(p => p.paints);

/** What the app says. Every field is checked; a price is only ever shown as text and always comes from the App Store. */
export type Word = { type: 'products'; prices: Partial<Record<Sku, string>> } | { type: 'owned'; skus: Sku[] } | { type: 'done'; sku: Sku } | { type: 'end'; why: 'cancelled' | 'pending' | 'failed' | 'restored' };
export const readWord = (x: unknown): Word | undefined => {
  if (!x || typeof x !== 'object') return undefined; const e = x as Record<string, unknown>;
  if (e.type === 'products' && Array.isArray(e.items)) { const prices: Partial<Record<Sku, string>> = {}; for (const i of e.items as Record<string, unknown>[]) if (i && isSku(i.sku) && typeof i.price === 'string' && i.price && i.price.length <= 24) prices[i.sku] = i.price; return { type: 'products', prices }; }
  if (e.type === 'owned' && Array.isArray(e.skus)) return { type: 'owned', skus: e.skus.filter(isSku) };
  if (e.type === 'done' && isSku(e.sku)) return { type: 'done', sku: e.sku };
  if (e.type === 'end' && (e.why === 'cancelled' || e.why === 'pending' || e.why === 'failed' || e.why === 'restored')) return { type: 'end', why: e.why };
  return undefined;
};
type Bridge = { postMessage(m: { cmd: string; sku?: Sku }): void };
const bridge = (): Bridge | undefined => (globalThis as { webkit?: { messageHandlers?: { iap?: Bridge } } }).webkit?.messageHandlers?.iap;
export const shopReady = (): boolean => !!bridge();
export const iap = (cmd: 'load' | 'buy' | 'restore', sku?: Sku): void => bridge()?.postMessage(sku ? { cmd, sku } : { cmd });
export const onWord = (f: (w: Word) => void): void => { (globalThis as { __iap?: (x: unknown) => void }).__iap = x => { const w = readWord(x); if (w) f(w); }; };
