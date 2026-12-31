/** Career, money, tuning and the save. No DOM and no rendering, so it runs in tests. Money is whole lira. */
import { readTasks, type Tasks } from './tasks';
import { FLEET, READY, type CarId } from './car/fleet';
import { FIELD, soloRun } from './race/modes';
import { TARGETS } from './race/targets';
import { MAP_REV, type PlaceId, type Time } from './race/place';
import { WINDS, type Spec } from './race/sim';

type Text = { tr: string; en: string };
export const PARTS = ['engine', 'tyres', 'brakes', 'aero'] as const;
export type Part = (typeof PARTS)[number];
export type Tune = Record<Part, number>;
export const MAX_LEVEL = 5;
export const PART_NAME: Record<Part, Text> = {
  engine: { tr: 'Motor', en: 'Engine' }, tyres: { tr: 'Lastik', en: 'Tyres' }, brakes: { tr: 'Fren', en: 'Brakes' }, aero: { tr: 'Aerodinamik', en: 'Aero' },
};
/** Lira. The starter costs nothing. */
export const PRICE: Record<CarId, number> = { funke: 0, kagero: 60_000, lumessa: 95_000, kante: 130_000, halcyon: 150_000, sperber: 165_000, falke: 185_000, meridian: 220_000, aurelion: 260_000, corsaro: 300_000, vesper: 240_000, solara: 460_000, yakamoz: 25_000, furore: 340_000, vantaro: 420_000 };

/** Each level is a small, honest gain: a fully tuned car is about one class better, never two. */
export const tuned = (spec: Spec, t: Tune): Spec => ({
  ...spec,
  engine: spec.engine * (1 + 0.022 * t.engine), top: spec.top * (1 + 0.012 * t.engine + 0.006 * t.aero),
  grip: spec.grip * (1 + 0.016 * t.tyres + 0.005 * t.aero), brake: (spec.brake ?? 14) * (1 + 0.03 * t.brakes + 0.008 * t.tyres),
  aero: (spec.aero ?? 1) * (1 - 0.01 * t.aero),
});
/** One number for the shop and the event list. */
export const rating = (s: Spec): number => Math.round(18 * s.engine + 1.6 * s.top + 13 * s.grip + 4 * (s.brake ?? 14));
export const partPrice = (car: CarId, level: number): number => Math.round((2_500 + Math.max(PRICE[car], 40_000) * 0.045) * (level + 1) / 100) * 100;

/** chase: get away from the police before the clock or the meter runs out. circuit: first over the line. knockout: the last car of each lap is out. duel: one strong rival. time: alone against three target times. drift: points for sliding against three target scores. free: no rivals, no clock, no end: drive until you have had enough. drag: two cars side by side, 402 m from the line on the start straight, first to the end wins. */
export type Mode = 'circuit' | 'knockout' | 'duel' | 'time' | 'drift' | 'chase' | 'free' | 'drag';
/** Roads whose start straight runs on for the whole drag strip (no bend tighter than 350 m in radius from the grid to the end). */
export const DRAG_ROADS: readonly PlaceId[] = ['coast', 'beyoglu', 'galata', 'bagdat', 'izmir']; // Osaka, Kyoto and Ankara bend off the grid since Dec 31 // Balat's quay is too short since the lanes begin at once (Dec 30)
/** How a car is dressed. Never changes how it drives. Missing: as it left the factory. */
export interface Look { rim?: number; rimColor?: string; wing?: number; /** body kit: 1 lip, 2 lip and skirts, 3 the full kit */ kit?: number; stripe?: number; stripeColor?: string; tint?: number; plate?: string; /** light under the car: one of NEON_COLORS */ neon?: number; }
export interface RaceEvent {
  mode: Mode;
  /** everyday vehicles on the road, and police cars in a chase */
  traffic?: boolean; police?: number;
  /** the car lent for the day; missing: you bring your own */
  car?: CarId;
  id: string; chapter: number; name: Text; laps: number; place: PlaceId; time: Time; /** falling rain and a flooded road */ rain?: boolean; /** falling snow at night, a slushy road: driven and timed as wet */ snow?: boolean;
  /** Rivals: how well they drive, quickest first, and how strong their cars are (1 = a stock starter). */
  skills: [number, number, number]; power: number;
  purse: [number, number, number, number]; stars: number; // stars: needed to enter
  clean: number; // most wall hits for the clean star
  /** class limit: no car in the race, yours included, drives above this power */ cap?: number;
  /** driven the other way round the same road */ reverse?: boolean;
}
export const CHAPTERS: Text[] = [{ tr: 'Sahil Yolu', en: 'Coast Road' }, { tr: 'Çarşı Geceleri', en: 'Market Nights' }, { tr: 'Köprü Altı', en: 'Under the Bridge' }, { tr: 'Boğaz Efsaneleri', en: 'Legends of the Strait' },
  { tr: 'Yağmurlu Sahil', en: 'Rain Coast' }, { tr: 'Arka Sokaklar', en: 'Back Streets' }, { tr: 'Tepe Yolları', en: 'Hill Roads' }, { tr: 'Büyük Final', en: 'Grand Final' },
  { tr: 'Kule Dibi', en: 'Under the Tower' }, { tr: 'Cadde', en: 'The Avenue' }, { tr: 'Dar Zaman', en: 'Tight Hours' }, { tr: 'İki Yakanın Kralı', en: 'King of Both Shores' },
  { tr: 'Cami Meydanı', en: 'Mosque Square' }, { tr: 'Teller Altında', en: 'Under the Wires' }, { tr: 'Arnavut Kaldırımı', en: 'Cobbled Lanes' }, { tr: 'Tokyo', en: 'Tokyo' },
  { tr: 'Napoli', en: 'Naples' }, { tr: 'Como Gölü', en: 'Lake Como' }, { tr: 'Roma', en: 'Rome' }, { tr: 'Osaka', en: 'Osaka' },
  { tr: 'Kyoto', en: 'Kyoto' }, { tr: 'İzmir', en: 'Izmir' }, { tr: 'Ankara', en: 'Ankara' }];
/** Seasons of up to four chapters; each opens after the finale of the one before. The third brings Galata and Bagdat Avenue, the fourth Yildirim, Balat and Tokyo, the fifth tours Italy and Japan, the sixth ends at home by way of Kyoto. */
export const SEASONS: Text[] = [{ tr: 'Kariyer', en: 'Career' }, { tr: 'Gece Ligi', en: 'Night League' }, { tr: 'İki Yaka Kupası', en: 'Two Shores Cup' }, { tr: 'Mahalle Kupası', en: 'Quarter Cup' }, { tr: 'Dünya Turu', en: 'World Tour' }, { tr: 'Eve Dönüş', en: 'The Road Home' }];
export const seasonOf = (e: RaceEvent): number => Math.floor(e.chapter / 4);
const NAMES: Text[][] = [
  [{ tr: 'İlk Işık', en: 'First Light' }, { tr: 'Çay Molası', en: 'Tea Break' }, { tr: 'Vapur Saati', en: 'Ferry Time' }, { tr: 'Rıhtım', en: 'The Quay' }, { tr: 'Sahilin Hızlısı', en: 'Fastest on the Coast' }],
  [{ tr: 'Kepenkler İnerken', en: 'Shutters Down' }, { tr: 'Islak Taş', en: 'Wet Stone' }, { tr: 'Fener', en: 'The Lantern' }, { tr: 'Dar Geçit', en: 'Narrow Way' }, { tr: 'Çarşının Ustası', en: 'Master of the Market' }],
  [{ tr: 'Kırmızı Halat', en: 'Red Cable' }, { tr: 'Lodos', en: 'South Wind' }, { tr: 'İki Yaka', en: 'Two Shores' }, { tr: 'Gece Vardiyası', en: 'Night Shift' }, { tr: 'Köprünün Sahibi', en: 'Owner of the Bridge' }],
  [{ tr: 'Son Vapur', en: 'Last Ferry' }, { tr: 'Yakamoz', en: 'Sea Sparkle' }, { tr: 'Yedi Tepe', en: 'Seven Hills' }, { tr: 'Şafak', en: 'Dawn' }, { tr: 'Boğazın Efsanesi', en: 'Legend of the Strait' }],
  [{ tr: 'Fırtına Öncesi', en: 'Before the Storm' }, { tr: 'Boş Rıhtım', en: 'Empty Quay' }, { tr: 'Gümrük Kapısı', en: 'Customs Gate' }, { tr: 'Uzun Gece', en: 'The Long Night' }, { tr: 'Samyeli Rövanşı', en: 'Samyeli Rematch' }],
  [{ tr: 'Mavi Işıklar', en: 'Blue Lights' }, { tr: 'Tramvay Yolu', en: 'Tram Line' }, { tr: 'Pera Sağanağı', en: 'Pera Downpour' }, { tr: 'Son Tramvay', en: 'Last Tram' }, { tr: 'Keşişleme Rövanşı', en: 'Keşişleme Rematch' }],
  [{ tr: 'Islak Vitrinler', en: 'Wet Windows' }, { tr: 'Dört Tur', en: 'Four Laps' }, { tr: 'Sirenler', en: 'Sirens' }, { tr: 'Ayaz', en: 'Hard Frost' }, { tr: 'Kıble Rövanşı', en: 'Kıble Rematch' }],
  [{ tr: 'Büyük Eleme', en: 'The Great Cull' }, { tr: 'Saat Kulesi', en: 'Clock Tower' }, { tr: 'Kırmızı Alarm', en: 'Red Alert' }, { tr: 'Beş Tur', en: 'Five Laps' }, { tr: 'Gecenin Efendisi', en: 'Master of the Night' }],
  [{ tr: 'Yokuş Başı', en: 'Top of the Hill' }, { tr: 'Kule Işıkları', en: 'Tower Lights' }, { tr: 'Dokuz Viraj', en: 'Nine Bends' }, { tr: 'Taş Merdiven', en: 'Stone Steps' }, { tr: 'Samyeli Galata’da', en: 'Samyeli in Galata' }],
  [{ tr: 'Vitrin Turu', en: 'Window Shopping' }, { tr: 'Çınar Altı', en: 'Under the Planes' }, { tr: 'Tam Gaz', en: 'Flat Out' }, { tr: 'Son Işık', en: 'Last Light' }, { tr: 'Keşişleme Cadde’de', en: 'Keşişleme on the Avenue' }],
  [{ tr: 'Karşı Yaka', en: 'The Other Shore' }, { tr: 'Mavi Gece', en: 'Blue Night' }, { tr: 'Sel Suyu', en: 'High Water' }, { tr: 'Çember', en: 'The Ring' }, { tr: 'Kıble’nin Sözü', en: 'Kıble’s Word' }],
  [{ tr: 'Üç Semt', en: 'Three Quarters' }, { tr: 'Kaçış Yolu', en: 'Way Out' }, { tr: 'Usta İşi', en: 'Master Class' }, { tr: 'Son Eleme', en: 'The Last Cull' }, { tr: 'İki Yakanın Kralı', en: 'King of Both Shores' }],
  [{ tr: 'Meydan Turu', en: 'Round the Square' }, { tr: 'Sokak Lambası', en: 'Streetlight' }, { tr: 'Dar Sokaklar', en: 'Narrow Streets' }, { tr: 'Doksan Derece', en: 'Ninety Degrees' }, { tr: 'Samyeli Mahallede', en: 'Samyeli in the Quarter' }],
  [{ tr: 'Bakkal Kapanmadan', en: 'Before the Grocer Shuts' }, { tr: 'Park Yeri Yok', en: 'Nowhere to Park' }, { tr: 'Gece Yarısı', en: 'Midnight' }, { tr: 'Yokuş Aşağı', en: 'Downhill' }, { tr: 'Mahallenin Hası', en: 'Pride of the Quarter' }],
  [{ tr: 'Cumbalı Sokak', en: 'Bay Window Lane' }, { tr: 'Islak Taş', en: 'Wet Stones' }, { tr: 'Çamaşır İpleri', en: 'Washing Lines' }, { tr: 'Haliç Kıyısı', en: 'Golden Horn Shore' }, { tr: 'Kıble Balat’ta', en: 'Kıble in Balat' }],
  [{ tr: 'Neon Gecesi', en: 'Neon Night' }, { tr: 'Islak Neon', en: 'Wet Neon' }, { tr: 'Yan Sokaklar', en: 'Side Streets' }, { tr: 'Büyük Kavşak', en: 'The Big Crossing' }, { tr: 'Boran Tokyo’da', en: 'Boran in Tokyo' }],
  [{ tr: 'Körfez Işıkları', en: 'Lights of the Bay' }, { tr: 'Yanardağ Gölgesi', en: 'Volcano Shadow' }, { tr: 'Dar Merdivenler', en: 'Narrow Stairs' }, { tr: 'Kale Önü', en: 'Before the Castle' }, { tr: 'Samyeli Napoli’de', en: 'Samyeli in Naples' }],
  [{ tr: 'Göl Kıyısı', en: 'Lakeside' }, { tr: 'Dağ Yağmuru', en: 'Mountain Rain' }, { tr: 'Katedral Meydanı', en: 'Cathedral Square' }, { tr: 'Son Füniküler', en: 'Last Funicular' }, { tr: 'Keşişleme Como’da', en: 'Keşişleme at Como' }],
  [{ tr: 'Arena Işıkları', en: 'Arena Lights' }, { tr: 'Çeşme Başı', en: 'By the Fountain' }, { tr: 'Taş Kaldırım', en: 'Old Paving' }, { tr: 'Son Espresso', en: 'Last Espresso' }, { tr: 'Kıble Roma’da', en: 'Kıble in Rome' }],
  [{ tr: 'Kanal Boyu', en: 'Along the Canal' }, { tr: 'Dev Tabelalar', en: 'Giant Signs' }, { tr: 'Gece Mutfağı', en: 'Night Kitchen' }, { tr: 'Son Metro', en: 'Last Train' }, { tr: 'Boran Osaka’da', en: 'Boran in Osaka' }],
  [{ tr: 'Kâğıt Fenerler', en: 'Paper Lanterns' }, { tr: 'Kırmızı Kapılar', en: 'Red Gates' }, { tr: 'Sessiz Yağmur', en: 'Quiet Rain' }, { tr: 'Beş Katlı Kule', en: 'Five Storey Tower' }, { tr: 'Samyeli Kyoto’da', en: 'Samyeli in Kyoto' }],
  [{ tr: 'Kordon', en: 'The Long Quay' }, { tr: 'İmbat', en: 'Sea Breeze' }, { tr: 'Çarşı Arası', en: 'Through the Bazaar' }, { tr: 'Saat Beşte', en: 'Five on the Clock' }, { tr: 'Keşişleme İzmir’de', en: 'Keşişleme in Izmir' }],
  [{ tr: 'Bozkır Ayazı', en: 'Frost off the Plain' }, { tr: 'Bulvar', en: 'The Boulevard' }, { tr: 'Kale Yolu', en: 'Citadel Road' }, { tr: 'Gece Mesaisi', en: 'Late Shift' }, { tr: 'Son Düello', en: 'The Last Duel' }],
];
/** Where each chapter's five races are run. */
/** Where an event raced before the Dec 30 rebuild, if it moved. */
const MOVED: Record<string, PlaceId> = { c1e4: 'coast', c2e3: 'coast', c7e4: 'coast', c4e4: 'beyoglu', c6e1: 'beyoglu', c11e3: 'bagdat' };
const WHERE: PlaceId[][] = [
  ['coast', 'coast', 'coast', 'galata', 'coast'], ['beyoglu', 'beyoglu', 'beyoglu', 'beyoglu', 'beyoglu'], // the drifts leave the rebuilt Bosphorus: its bends are too wide to hold a slide
  ['coast', 'nisantasi', 'coast', 'nisantasi', 'coast'], ['nisantasi', 'beyoglu', 'nisantasi', 'bagdat', 'coast'], // the chapter's chase with three police cars runs on Bagdat Avenue: rebuilt Dec 31, Beyoglu is a street too narrow to slip them
];
/** s: sunset, n: night, r: night in the rain. By day: the races in DAY below. */
const WHEN = ['nnnrn', 'nrnsr', 'rnrnn', 'rnnsr'];
/** The first two are plain circuits to learn on; each chapter mixes at least three kinds and ends in a duel with its boss. */
const MODES: Mode[][] = [
  ['circuit', 'circuit', 'time', 'drift', 'duel'], ['knockout', 'chase', 'drift', 'time', 'duel'],
  ['time', 'knockout', 'circuit', 'drift', 'duel'], ['drift', 'knockout', 'time', 'chase', 'duel'],
];
export const LAPS_BY_MODE: Record<Mode, number> = { circuit: 2, knockout: 3, duel: 3, time: 2, drift: 2, chase: 99, free: 999, drag: 1 };
/** Time and drift are one car against three targets: a star for each, and the third also asks for few wall hits. */
export const isSolo = (m: Mode): boolean => m === 'time' || m === 'drift';
/** The league's twenty: kind, laps, road, night or rain, and a class limit on some. */
type Leg = [Mode, number, PlaceId, 'n' | 'r' | 's', number?];
const LEAGUE: Leg[] = [
  ['circuit', 3, 'coast', 'r'], ['knockout', 3, 'beyoglu', 'n'], ['time', 3, 'coast', 'r', 600], ['circuit', 4, 'nisantasi', 'n'], ['duel', 4, 'coast', 'r'],
  ['chase', 99, 'nisantasi', 'r'], ['drift', 3, 'nisantasi', 'n'], ['circuit', 3, 'beyoglu', 'r', 620], ['knockout', 3, 'coast', 'r'], ['duel', 4, 'beyoglu', 'n'],
  ['time', 3, 'nisantasi', 'r'], ['circuit', 4, 'coast', 'n', 640], ['chase', 99, 'nisantasi', 'n'], ['drift', 3, 'beyoglu', 'r'], ['duel', 4, 'nisantasi', 'r'],
  ['knockout', 3, 'nisantasi', 'r'], ['time', 3, 'beyoglu', 'n', 660], ['chase', 99, 'coast', 'r'], ['circuit', 5, 'coast', 'r'], ['duel', 5, 'coast', 'r'],
];
/** The cup's twenty, mostly on the two newest roads. */
const CUP: Leg[] = [
  ['circuit', 2, 'galata', 's'], ['drift', 2, 'galata', 'n'], ['time', 2, 'galata', 'n'], ['knockout', 3, 'galata', 'r'], ['duel', 3, 'galata', 's'],
  ['circuit', 2, 'bagdat', 's'], ['knockout', 3, 'bagdat', 'n'], ['time', 2, 'bagdat', 'n'], ['chase', 99, 'bagdat', 's'], ['duel', 3, 'bagdat', 'n'],
  ['circuit', 3, 'bagdat', 'r', 640], ['chase', 99, 'galata', 'n'], ['drift', 3, 'nisantasi', 'r'], ['circuit', 4, 'galata', 'n', 660], ['duel', 3, 'galata', 'r'],
  ['knockout', 3, 'nisantasi', 's'], ['chase', 99, 'bagdat', 'r'], ['time', 3, 'galata', 'r', 680], ['knockout', 3, 'bagdat', 'r'], ['duel', 4, 'bagdat', 's'],
];
/** The quarter's twenty: Yildirim's square corners in the night and the rain, one trip back to Galata; then Balat's cobbled lanes, mostly wet; then Tokyo's neon, at night and in the rain. */
const QUARTER: Leg[] = [
  ['circuit', 2, 'yildirim', 'n'], ['time', 2, 'yildirim', 'r'], ['knockout', 3, 'yildirim', 'n'], ['drift', 2, 'yildirim', 'r'], ['duel', 3, 'yildirim', 'n'],
  ['chase', 99, 'yildirim', 'r'], ['circuit', 3, 'yildirim', 'r', 700], ['time', 3, 'yildirim', 'n'], ['knockout', 3, 'galata', 'r'], ['duel', 4, 'yildirim', 'r'],
  ['circuit', 2, 'balat', 'n'], ['time', 2, 'balat', 'r'], ['drift', 2, 'balat', 'n'], ['knockout', 3, 'balat', 'r'], ['duel', 3, 'balat', 'r'],
  ['circuit', 2, 'tokyo', 'n'], ['time', 2, 'tokyo', 'r'], ['drift', 2, 'tokyo', 'n'], ['knockout', 3, 'tokyo', 'r'], ['duel', 3, 'tokyo', 'r'],
];
/** Abroad: Naples by its bay, then the lake at Como. New cities join at the end. */
const WORLD: Leg[] = [
  ['circuit', 2, 'napoli', 's'], ['drift', 2, 'napoli', 'n'], ['time', 2, 'napoli', 'r'], ['knockout', 3, 'napoli', 'n'], ['duel', 3, 'napoli', 'r'],
  ['circuit', 2, 'como', 's'], ['time', 2, 'como', 'r'], ['chase', 99, 'como', 'n'], ['knockout', 3, 'como', 'r'], ['duel', 3, 'como', 'n'],
  ['circuit', 2, 'roma', 's'], ['time', 2, 'roma', 'n'], ['drift', 2, 'roma', 'r'], ['knockout', 3, 'roma', 'n'], ['duel', 3, 'roma', 'n'],
  ['circuit', 2, 'osaka', 'n'], ['chase', 99, 'osaka', 'r'], ['drift', 2, 'osaka', 'n'], ['time', 2, 'osaka', 'r'], ['duel', 3, 'osaka', 'n'],
];
/** The way home (from Rome on, `far` below, no faster car is left to buy, so the rivals level off): Kyoto, Izmir, and the last duel in the capital. */
const HOME: Leg[] = [
  ['circuit', 2, 'kyoto', 's'], ['drift', 2, 'kyoto', 'n'], ['time', 2, 'kyoto', 'r'], ['knockout', 3, 'kyoto', 'n'], ['duel', 3, 'kyoto', 'r'],
  ['circuit', 2, 'izmir', 's'], ['time', 2, 'izmir', 'n'], ['knockout', 3, 'izmir', 'r'], ['chase', 99, 'izmir', 'n'], ['duel', 3, 'izmir', 's'],
  ['circuit', 3, 'ankara', 'n'], ['time', 2, 'ankara', 's'], ['drift', 2, 'ankara', 'r'], ['knockout', 3, 'ankara', 'r'], ['duel', 4, 'ankara', 'n'],
];
/** A boss is met alone, without a field to hide in or slipstream off, so drives this much under the chapter's quickest rival. Set with tools/career_curve.ts. */
const DUEL_EASE = 0.045;
/** Chapter bosses carry winds too: nobody's name. */
const BOSSES = ['Samyeli', 'Keşişleme', 'Kıble', 'Boran'];
export const rivalNames = (e: RaceEvent): string[] => (e.mode === 'duel' ? [BOSSES[e.chapter % 4]] : WINDS);
/** Races by daylight, about one a chapter, where the name fits the sun (never a wet one, never Tokyo's or Osaka's neon): the city reads differently by day. */
const DAY = new Set(['c1e2', 'c3e2', 'c4e3', 'c5e2', 'c6e2', 'c7e2', 'c8e2', 'c9e3', 'c10e3', 'c11e4', 'c13e3', 'c15e3', 'c17e4', 'c18e3', 'c19e2', 'c21e4', 'c22e4', 'c23e1']);
/** Knockouts on a road with a long enough start straight that are now drag races: one in a chapter here and there, from the second season on. */
const DRAG = new Set(['c5e2', 'c6e4', 'c10e2', 'c22e3']); // c15e4 on Balat is a knockout again: its quay no longer runs 402 m
/** Longer circuit races (never the two-lap ones the boards rank) driven the other way round: the bends you know come at you backwards. */
const REVERSE = new Set(['c5e4', 'c6e3', 'c8e4', 'c11e1', 'c14e2', 'c23e1']);
export const EVENTS: RaceEvent[] = NAMES.slice(0, 4).flatMap((row, c) => row.map((name, i): RaceEvent => {
  const n = c * 5 + i, boss = i === 4, best = (n < 3 ? 0.86 : n < 5 ? 0.89 : 0.891 + n * 0.0022) + (boss ? 0.005 : 0), tail = 0.715 + n * 0.0012, win = Math.round((9_000 + n * 2_600 + n * n * 190) * (boss ? 1.8 : 1) / 500) * 500;
  const mode = MODES[c][i];
  return { mode, traffic: n > 1 && mode !== 'time' && mode !== 'drift', police: mode === 'chase' ? (c < 2 ? 2 : 3) : undefined, id: `c${c + 1}e${i + 1}`, chapter: c, name, laps: n ? LAPS_BY_MODE[mode] : 1, place: WHERE[c][i], time: WHEN[c][i] === 's' ? 'sunset' : 'night', rain: WHEN[c][i] === 'r', skills: mode === 'duel' ? [best - DUEL_EASE, best - 0.04, best - 0.06] : [best, best - 0.05, tail], power: 1 + n * 0.0065,
    purse: [win, Math.round(win * 0.6), Math.round(win * 0.4), Math.round(win * 0.2)], stars: n, clean: 2 } satisfies RaceEvent;
})).concat([LEAGUE, CUP, QUARTER, WORLD, HOME].flatMap((legs, up) => legs.map(([mode, laps, place, w, cap], k): RaceEvent => {
  const c = 4 + up * 4 + Math.floor(k / 5), boss = k % 5 === 4, far = up * 20 + k - 70, best = far < 0 ? 0.924 + up * 0.008 + k * 0.001 : 0.946 + far * 0.0004, win = Math.round((50_000 + k * 3_000 + k * k * 190) * (boss ? 1.8 : 1) / 500) * 500;
  return { mode, traffic: !isSolo(mode), police: mode === 'chase' ? 3 : undefined, id: `c${c + 1}e${(k % 5) + 1}`, chapter: c, name: NAMES[c][k % 5], laps, place, time: w === 's' ? 'sunset' : 'night', rain: w === 'r', cap,
    skills: [best - (mode === 'duel' ? DUEL_EASE : 0), best - 0.06, 0.735 + k * 0.001], power: far < 0 ? 1.12 + up * 0.03 + k * 0.004 : 1.215 + far * 0.001, purse: [win, Math.round(win * 0.6), Math.round(win * 0.4), Math.round(win * 0.2)], stars: k, clean: 2 };
}))).map(e => (DAY.has(e.id) ? { ...e, time: 'day' as Time } : e)).map(e => (DRAG.has(e.id) ? { ...e, mode: 'drag' as Mode, laps: 1, traffic: false } : e)).map(e => (REVERSE.has(e.id) ? { ...e, reverse: true } : e));
/** A chase lost twice sends one police car fewer (and so no roadblocks).
 *  A boss eases with every race lost to it, four steps at most: the duel is the one gate with no third place. Only between races, never during one. */
export const eased = (e: RaceEvent, missed = 0): RaceEvent => ((e.mode === 'circuit' || e.mode === 'knockout') && missed >= 2 ? { ...e, skills: [e.skills[0], e.skills[1], e.skills[2] - 0.025 * Math.min(4, missed - 1)], power: e.power * (1 - 0.035 * Math.min(4, missed - 1)) } /* lost twice running: the field eases a little each time, the back of it most, so third place is there for a steady driver (narrow streets since Dec 31) */ : e.mode === 'chase' && missed >= 2 ? { ...e, police: Math.min(e.police!, missed >= 4 ? 1 : 2) } : (e.mode === 'duel' || e.mode === 'drag') && missed >= 1 ? { ...e, skills: e.skills.map(k => k - 0.06 * Math.min(4, missed)) as RaceEvent['skills'] } : e);
/** Rival cars differ in character but are brought to the strength of the event, so the driver decides. */
export const rivalSpec = (car: CarId, e: RaceEvent): Spec => {
  const s = FLEET[car].spec, base = FLEET.funke.spec, mix = (own: number, ref: number): number => (ref * 0.7 + own * 0.3 * (ref / (own || 1)) ** 0.7) * e.power;
  return { ...s, engine: mix(s.engine, base.engine), top: mix(s.top, base.top), grip: mix(s.grip, base.grip), brake: mix(s.brake ?? 14, base.brake ?? 14) };
};

/** Grid for an event: the rivals the mode needs, then the player. A lent car is everyone's car. */
export const eventSpecs = (e: RaceEvent, mine: Spec, rivals: CarId[]): Spec[] => [...rivals.slice(0, FIELD[e.mode]).map(c => (e.car ? FLEET[e.car].spec : rivalSpec(c, e))), e.car ? FLEET[e.car].spec : mine].map(s => onRoad(s, e));
/** The car as it is on the event's road: a flooded one is part of how it drives. */
export const onRoad = (s: Spec, e: RaceEvent): Spec => {
  const k = e.cap ? Math.min(1, e.cap / rating(s)) : 1; // rating is linear in the four, so one factor brings a car down to the class
  const o = k < 1 ? { ...s, engine: s.engine * k, top: s.top * k, grip: s.grip * k, brake: (s.brake ?? 14) * k } : s;
  return e.rain || e.snow ? { ...o, wet: true } : o;
};
/** The measuring itself, for tools/targets.ts and its test: the game reads the table that was baked from it. */
export const measureTargets = (e: RaceEvent): number[] => {
  const s = onRoad(e.car ? FLEET[e.car].spec : rivalSpec('kagero', e), e);
  if (e.mode === 'time') return e.skills.map((k, i) => soloRun('time', e.place, e.laps, s, k, !i)); // gold is driven through the side lanes, the others without
  // Drift: silver is the middle run of ordinary drivers and cars and gold twice that. Bronze is the gate, so it sits under a slow drifter (0.75) in the worst car, stock or fully tuned
  const cars = e.car ? [s] : [s, ...READY().map(c => onRoad(c.spec, e))];
  const tries = e.car ? Array.from({ length: 13 }, (_, i) => 0.86 + i / 150) : [0.86, 0.88, 0.9, 0.92, 0.94]; // one car alone: a slide more or less swings a run, so more of them
  const all = cars.flatMap(c => tries.map(k => soloRun('drift', e.place, e.laps, c, k))).sort((a, b) => a - b), mid = all[all.length >> 1];
  const full: Tune = { engine: MAX_LEVEL, tyres: MAX_LEVEL, brakes: MAX_LEVEL, aero: MAX_LEVEL };
  const slow = (e.car ? [s] : [s, ...READY().flatMap(c => [c.spec, tuned(c.spec, full)].map(x => onRoad(x, e)))]).map(c => soloRun('drift', e.place, e.laps, c, 0.75));
  return [mid * 2, mid, Math.min(all[e.car ? 1 : 0] * 0.75, ...slow.map(v => v * 0.95))].map(v => Math.round(v / 100) * 100);
};
/** Gold, silver and bronze of a time or drift event, others have none. After three misses in a row bronze gives a little, twice at most. */
export const targetsOf = (e: RaceEvent, missed = 0): number[] => {
  const row = TARGETS[e.car ? `${e.mode}|${e.place}|${e.car}${e.rain || e.snow ? '|wet' : ''}` : e.id]; if (!row) return [];
  const ease = Math.min(2, Math.floor(missed / 3));
  return [row[0], row[1], e.mode === 'drift' ? Math.round((row[2] * (1 - 0.15 * ease)) / 100) * 100 : Math.round(row[2] * (1 + 0.02 * ease) * 100) / 100];
};

export interface Owned { tune: Tune; paint: string; look?: Look; }
export interface Save { v: 1; money: number; car: CarId; cars: Partial<Record<CarId, Owned>>; stars: Record<string, number>; best: Record<string, number>; races: number; wins: number; place: Record<string, number>; /** drift events: best score */ score: Record<string, number>; /** time and drift: targets missed in a row */ miss: Record<string, number>; daily?: { day: string; streak: number }; /** the weekly time trial: the week last raced, the prize tier reached in it (1 bronze to 3 gold), its best time, weeks in a row before it, and the latest week seen */ weekly?: Weekly; /** free driving: what the day has paid so far */ free?: { day: string; paid: number }; /** online races paid today */ online?: { day: string; paid: number }; /** achievements earned */ ach: string[]; /** today's three tasks (src/tasks.ts) */ tasks?: Tasks; /** the lap revision of each rebuilt road the bests were set on (place.ts MAP_REV) */ maps?: Partial<Record<PlaceId, number>>; }
export const newTune = (): Tune => ({ engine: 0, tyres: 0, brakes: 0, aero: 0 });
export const newSave = (starter: CarId = 'funke'): Save => ({ v: 1, money: 6_000, car: starter, cars: { [starter]: { tune: newTune(), paint: FLEET[starter].paint } }, stars: {}, best: {}, races: 0, wins: 0, place: {}, score: {}, miss: {}, ach: [], maps: { ...MAP_REV } });

const whole = (x: unknown, max: number): number => (typeof x === 'number' && Number.isFinite(x) ? Math.min(max, Math.max(0, Math.floor(x))) : 0);
const table = (x: unknown): Record<string, unknown> => (x && typeof x === 'object' && !Array.isArray(x) ? (x as Record<string, unknown>) : {});
/** Reads a stored save. Anything damaged falls back to a safe value; what is readable is kept. */
export const readSave = (text: string | null, starter: CarId = 'funke'): Save => {
  const s = newSave(starter); if (!text) return s;
  let raw: Record<string, unknown>; try { raw = table(JSON.parse(text)); } catch { return s; }
  if (raw.v !== 1) return s;
  s.money = whole(raw.money, 1e9); s.races = whole(raw.races, 1e9); s.wins = Math.min(s.races, whole(raw.wins, 1e9));
  for (const [id, o] of Object.entries(table(raw.cars))) {
    if (!Object.hasOwn(FLEET, id)) continue; const own = table(o), t = table(own.tune), tune = newTune(); for (const p of PARTS) tune[p] = whole(t[p], MAX_LEVEL);
    s.cars[id as CarId] = { tune, paint: typeof own.paint === 'string' && /^#[0-9a-f]{6}$/i.test(own.paint) ? own.paint : FLEET[id as CarId].paint, ...readLook(own.look) };
  }
  const stars = table(raw.stars), best = table(raw.best), place = table(raw.place), maps = table(raw.maps);
  // a best set on a road's old lap is no best on its rebuilt one: dropped once, the stars and places stay
  const old = (p: PlaceId): boolean => !!MAP_REV[p] && whole(maps[p], 99) < MAP_REV[p]!;
  /** Events that moved off a rebuilt road: what they kept from it is dropped the same way. */
  const was = (e: RaceEvent): boolean => old(e.place) || old(MOVED[e.id] ?? e.place);
  for (const e of EVENTS) { const n = whole(stars[e.id], 3); if (n) s.stars[e.id] = n; const b = best[e.id]; if (typeof b === 'number' && Number.isFinite(b) && b > 0 && !was(e)) s.best[e.id] = b; const p = whole(place[e.id], 4); if (p) s.place[e.id] = p; }
  const score = table(raw.score), day = table(raw.daily);
  for (const e of EVENTS) { const n = whole(score[e.id], 1e9); if (n && !was(e)) s.score[e.id] = n; const m = whole(table(raw.miss)[e.id], 99); if (m) s.miss[e.id] = m; }
  if (typeof day.day === 'string' && /^\d{4}-\d\d-\d\d$/.test(day.day)) s.daily = { day: day.day, streak: whole(day.streak, 1e6) };
  const wk = table(raw.weekly); if (typeof wk.week === 'string' && WEEK_RE.test(wk.week)) s.weekly = { week: wk.week, tier: whole(wk.tier, 3), best: typeof wk.best === 'number' && Number.isFinite(wk.best) && wk.best > 0 ? wk.best : 0, before: whole(wk.before, 1e4), seen: typeof wk.seen === 'string' && WEEK_RE.test(wk.seen) && wk.seen >= wk.week ? wk.seen : wk.week };
  const roam = table(raw.free); if (typeof roam.day === 'string' && /^\d{4}-\d\d-\d\d$/.test(roam.day)) s.free = { day: roam.day, paid: whole(roam.paid, FREE_DAY) };
  const net = table(raw.online); if (typeof net.day === 'string' && /^\d{4}-\d\d-\d\d$/.test(net.day)) s.online = { day: net.day, paid: whole(net.paid, ONLINE_DAY) };
  s.ach = ACHIEVEMENTS.map(a => a.id).filter(id => Array.isArray(raw.ach) && raw.ach.includes(id));
  const tasks = readTasks(raw.tasks); if (tasks) s.tasks = tasks;
  if (typeof raw.car === 'string' && Object.hasOwn(s.cars, raw.car) && FLEET[raw.car as CarId].ready) s.car = raw.car as CarId;
  return s;
};

/** Funke S is the starter; while it is not ready a new player gets the Kagero. */
export const starter = (): CarId => (FLEET.funke.ready ? 'funke' : 'kagero');
export const SAVE_KEY = 'se.save';
export interface Store { getItem(k: string): string | null; setItem(k: string, v: string): void; }
/** The stored game. Text this build cannot read is copied aside before anything can be written over it. */
export const loadSave = (store: Store, first = starter()): Save => {
  const text = store.getItem(SAVE_KEY); let ok = false; try { ok = !text || table(JSON.parse(text)).v === 1; } catch { /* damaged */ }
  if (!ok && !store.getItem(`${SAVE_KEY}.bad`)) store.setItem(`${SAVE_KEY}.bad`, text!);
  const s = readSave(text, first), paint = store.getItem('se.paint'); // the paint picked before there was a career
  if (!text && paint && /^#[0-9a-f]{6}$/i.test(paint)) s.cars[s.car]!.paint = paint;
  return s;
};
/** Why an event is shut: the event to finish on the podium first, and the stars still missing. */
export const lockReason = (s: Save, e: RaceEvent): { after?: RaceEvent; stars: number } | null => {
  if (isOpen(s, e)) return null; const before = EVENTS[EVENTS.indexOf(e) - 1];
  return { after: s.stars[before.id] ? undefined : before, stars: Math.max(0, e.stars - starCount(s, seasonOf(e))) };
};
/** How hard an event is for the car in hand, 0 (easy) to 3: the rivals' car strength against yours, plus how well they drive. */
export const difficulty = (s: Save, e: RaceEvent): number => { const d = rating(rivalSpec('kagero', e)) - rating(onRoad(spec(s), e)) + (e.skills[0] + (e.mode === 'duel' ? DUEL_EASE : 0) - 0.9) * 900; return d < -15 ? 0 : d < 15 ? 1 : d < 55 ? 2 : 3; };
/** Counts separate blows against the wall for the clean star: rubbing along it is one. Feed it every physics step. */
export const wallCounter = (): { hits: number; step(dt: number, scrape: number): void } => {
  let calm = 1; return { hits: 0, step(dt, scrape) { if (scrape > 0) { if (calm > 0.5) this.hits++; calm = 0; } else calm += dt; } };
};

/** All stars, or one season's. */
export const starCount = (s: Save, season?: number): number => EVENTS.reduce((a, e) => a + (season === undefined || seasonOf(e) === season ? s.stars[e.id] ?? 0 : 0), 0);
/** Open when the event before it was finished on the podium and there are enough stars. */
export const isOpen = (s: Save, e: RaceEvent): boolean => { const i = EVENTS.indexOf(e); return i === 0 || (!!s.stars[EVENTS[i - 1].id] && starCount(s, seasonOf(e)) >= e.stars); };
export const spec = (s: Save, car: CarId = s.car): Spec => tuned(FLEET[car].spec, s.cars[car]?.tune ?? newTune());

export type Refusal = 'owned' | 'missing' | 'full' | 'money';
export const buyCar = (s: Save, car: CarId): Refusal | null => {
  if (s.cars[car]) return 'owned'; if (s.money < PRICE[car]) return 'money';
  s.money -= PRICE[car]; s.cars[car] = { tune: newTune(), paint: FLEET[car].paint }; s.car = car; return null;
};
export const buyPart = (s: Save, part: Part, car: CarId = s.car): Refusal | null => {
  const o = s.cars[car]; if (!o) return 'missing'; if (o.tune[part] >= MAX_LEVEL) return 'full';
  const cost = partPrice(car, o.tune[part]); if (s.money < cost) return 'money'; s.money -= cost; o.tune[part]++; return null;
};

export interface Outcome { money: number; stars: number; newStars: number; record: boolean; }
/** Solo: the stars are the targets shown (place 1 = gold). Races: podium, win, clean win. */
export const earned = (e: RaceEvent, place: number, wallHits: number): number =>
  place > 3 ? 0 : isSolo(e.mode) ? (place > 1 ? 4 - place : wallHits <= e.clean ? 3 : 2) : place > 1 ? 1 : wallHits <= e.clean ? 3 : 2;
/** A repeat pays a third, so an old race is never the best way to earn. */
export const settle = (s: Save, e: RaceEvent, place: number, time: number, wallHits: number, score = 0): Outcome => {
  const had = s.stars[e.id] ?? 0, stars = earned(e, place, wallHits), full = e.purse[Math.min(4, Math.max(1, place)) - 1];
  const money = had >= 2 || (had === 1 && place > 1) ? Math.round(full / 300) * 100 : full, drift = e.mode === 'drift', record = drift ? score > (s.score[e.id] ?? 0) : time > 0 && (!s.best[e.id] || time < s.best[e.id]); // no time when knocked out
  if (e.mode === 'time' || e.mode === 'drift' || e.mode === 'duel' || e.mode === 'drag' || e.mode === 'chase' || e.mode === 'circuit' || e.mode === 'knockout') { if (place > 3) s.miss[e.id] = Math.min(99, (s.miss[e.id] ?? 0) + 1); else delete s.miss[e.id]; }
  s.money += money; s.races++; s.place[e.id] = Math.min(place, s.place[e.id] ?? 4); if (place === 1) s.wins++; if (stars > had) s.stars[e.id] = stars; if (record) { if (drift) s.score[e.id] = score; else s.best[e.id] = time; }
  return { money, stars, newStars: Math.max(0, stars - had), record };
};

/** The seven Istanbul quarters (also the "Round the City" achievement). Until the pool date below, the daily and weekly races draw from these and the first eleven cars. */
/** Cars lent for the day and the week before the pool date: fixed, so a phone with an older version draws the same race. */
const LENT: CarId[] = ['kagero', 'aurelion', 'lumessa', 'falke', 'furore', 'vantaro', 'funke', 'halcyon', 'kante', 'meridian', 'sperber'];
const ISTANBUL: PlaceId[] = ['coast', 'beyoglu', 'nisantasi', 'galata', 'bagdat', 'yildirim', 'balat'];
/** From this day (a Monday, ISO week 2027-W02) the daily and weekly races draw from every road and every finished car of this list.
 *  Fixed lists, never read off the fleet: a later version with more cars must still draw the same race as this one. A phone on 1.3.1
 *  keeps the old pool after the date, so its weekly time goes to the old board and this one's to se.weekly2. */
export const POOL_DAY = '2027-01-11', POOL_WEEK = '2027-W02';
const ROADS_ALL: PlaceId[] = [...ISTANBUL, 'izmir', 'ankara', 'tokyo', 'osaka', 'kyoto', 'napoli', 'roma', 'como', 'uludag']; // uludag joined before any version with this pool went out
const LENT_ALL: CarId[] = [...LENT, 'corsaro', 'vesper', 'solara'];
const pool = (fresh: boolean): { roads: PlaceId[]; cars: CarId[] } => (fresh ? { roads: ROADS_ALL, cars: LENT_ALL } : { roads: ISTANBUL, cars: LENT });
// ---------- the daily race: built from the date alone, so it is the same everywhere and needs no network
export const dayKey = (d = new Date()): string => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
const DAILY_PURSE: RaceEvent['purse'] = [12_000, 8_000, 5_000, 0];
export const daily = (day: string): RaceEvent => {
  let h = 2166136261; for (const ch of day) h = Math.imul(h ^ ch.charCodeAt(0), 16777619);
  const pick = <V>(a: readonly V[]): V => { h = Math.imul(h ^ (h >>> 15), 2246822519) ^ (h >>> 13); return a[(h >>> 0) % a.length]; };
  const mode = pick<Mode>(['circuit', 'knockout', 'duel', 'time', 'drift', 'chase']), { roads, cars } = pool(day >= POOL_DAY), place = pick(roads), time = pick<Time>(['sunset', 'night', 'night']), car = pick(cars), rain = pick([false, false, true]) && time === 'night';
  return { mode, car, traffic: mode !== 'time' && mode !== 'drift', police: mode === 'chase' ? 2 : undefined, id: `daily-${day}`, chapter: pick([0, 1, 2, 3]), name: { tr: 'Günün Yarışı', en: 'Daily Race' }, laps: LAPS_BY_MODE[mode] - (mode === 'duel' ? 1 : 0), place, time, rain, skills: [0.915, 0.895, 0.87], power: 1, purse: DAILY_PURSE, stars: 0, clean: 2 };
};
/** Paid already, or the clock has gone back past a paid day: either way nothing more for this date. */
export const dailyDone = (s: Save, day: string): boolean => !!s.daily && day <= s.daily.day;
/** The first podium of the day pays in full and counts towards the streak; nothing is taken for a day missed. */
export const settleDaily = (s: Save, day: string, place: number): { money: number; streak: number } => {
  if (dailyDone(s, day) || place > 3) return { money: 0, streak: s.daily?.streak ?? 0 };
  const streak = nextStreak(s, day), money = dailyPrize(streak, place);
  s.money += money; s.daily = { day, streak }; return { money, streak };
};
/** The streak this day would make. */
export const nextStreak = (s: Save, day: string): number => { const [y, m, d] = day.split('-').map(Number); return s.daily?.day === dayKey(new Date(y, m - 1, d - 1)) ? s.daily.streak + 1 : 1; };
/** Each day in a row pays a quarter of the first day more, up to the seventh. */
export const dailyPrize = (streak: number, place = 1): number => DAILY_PURSE[place - 1] * (1 + 0.25 * (Math.min(7, streak) - 1));

// ---------- the weekly time trial: one road, one lent car and three prize times for the whole week, the same for everyone.
// The week runs Monday 00:00 to Monday 00:00 UTC, so a world board on Game Center (a recurring leaderboard that resets then)
// matches it; in Istanbul that is Monday 03:00. Built from the week alone, so it needs no network.
/** before: weeks in a row with a prize up to the week before this one */
export interface Weekly { week: string; tier: number; best: number; before: number; seen: string }
const WEEK_RE = /^\d{4}-W\d\d$/;
/** ISO week of the UTC date, e.g. 2026-W53. */
export const weekKey = (d = new Date()): string => {
  const t = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate())), wd = t.getUTCDay() || 7; t.setUTCDate(t.getUTCDate() + 4 - wd);
  const y = t.getUTCFullYear(), w = Math.ceil(((t.getTime() - Date.UTC(y, 0, 1)) / 864e5 + 1) / 7); return `${y}-W${String(w).padStart(2, '0')}`;
};
/** When this week's trial ends: the next Monday 00:00 UTC. */
export const weekEnds = (d = new Date()): Date => { const t = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate())); t.setUTCDate(t.getUTCDate() + (8 - (t.getUTCDay() || 7))); return t; };
/** The week before, as a key (for the run of weeks in a row). */
export const weekBefore = (week: string): string => { const [y, w] = week.split('-W').map(Number), jan4 = new Date(Date.UTC(y, 0, 4)), mon = new Date(jan4.getTime() - ((jan4.getUTCDay() || 7) - 1) * 864e5 + (w - 1) * 7 * 864e5); return weekKey(new Date(mon.getTime() - 3 * 864e5)); };
/** Prize for reaching each tier, bronze to gold; a better tier later in the week pays only the difference. */
export const WEEKLY_PRIZE = [0, 10_000, 20_000, 35_000] as const;
export const isWeekly = (e: RaceEvent): boolean => e.id.startsWith('week-');
const WINTER = [12, 1, 2];
/** The month (1-12) of the Monday that starts an ISO week such as 2027-W03. */
export const weekMonth = (week: string): number => {
  const [y, w] = week.split('-W').map(Number), jan4 = new Date(Date.UTC(y, 0, 4)), monday = jan4.getTime() - ((jan4.getUTCDay() + 6) % 7) * 864e5 + (w - 1) * 7 * 864e5;
  return new Date(monday).getUTCMonth() + 1;
};
export const weekly = (week: string): RaceEvent => {
  let h = 2166136261; for (const ch of `weekly:${week}`) h = Math.imul(h ^ ch.charCodeAt(0), 16777619);
  const pick = <V>(a: readonly V[]): V => { h = Math.imul(h ^ (h >>> 15), 2246822519) ^ (h >>> 13); return a[(h >>> 0) % a.length]; };
  const fresh = week >= POOL_WEEK, { roads, cars } = pool(fresh), place = pick(roads), time = pick<Time>(['sunset', 'night', 'night', 'day']), car = pick(cars), wet = pick([false, false, true]) && time === 'night';
  // Winter weeks (December to February, from the new pool on): a night trial is a snowy one every other week or so
  const winter = fresh && time === 'night' && WINTER.includes(weekMonth(week)) && pick([true, true, false]), rain = wet && !winter;
  return { mode: 'time', car, traffic: false, id: `week-${week}`, chapter: 0, name: winter ? { tr: 'Kış Turu', en: 'Winter Trial' } : { tr: 'Haftanın Turu', en: 'Weekly Trial' }, laps: LAPS_BY_MODE.time, place, time, rain, ...(winter ? { snow: true } : {}), skills: [0.915, 0.895, 0.87], power: 1, purse: [0, 0, 0, 0], stars: 0, clean: 3 };
};
/** Weeks in a row with a prize so far (shown on the menu): this week's counts once it has a prize. */
export const weeksInRow = (s: Save, week: string): number => { const w = s.weekly; if (!w) return 0; if (w.week === week) return w.before + (w.tier > 0 ? 1 : 0); return w.tier > 0 && w.week === weekBefore(week) ? w.before + 1 : 0; };
/** The run a prize this week would make. */
export const weekStreak = (s: Save, week: string): number => { const w = s.weekly; if (w?.week === week) return w.before + 1; return w && w.tier > 0 && w.week === weekBefore(week) ? w.before + 2 : 1; };
/** A tenth more for each week in a row, up to the fourth. */
export const weeklyBonus = (streak: number): number => 1 + 0.1 * (Math.min(4, streak) - 1);
/** What a run pays: a new tier pays its prize less what this week already paid, once.
 *  The race keeps the week it started in, so a run across Monday midnight still counts for that week. A week earlier than the
 *  latest one seen (the phone's clock set back) pays nothing and changes nothing; skipped weeks only end the run of weeks. */
export const settleWeekly = (s: Save, week: string, tier: number, time: number): { money: number; tier: number; best: boolean; streak: number; stale: boolean } => {
  const w = s.weekly;
  if (w && week < w.seen) return { money: 0, tier: 0, best: false, streak: weeksInRow(s, w.seen), stale: true };
  const same = w?.week === week, had = same ? w!.tier : 0, got = tier >= 1 && tier <= 3 ? tier : 0, before = same ? w!.before : w && w.tier > 0 && w.week === weekBefore(week) ? w.before + 1 : 0;
  const money = got > had ? Math.round(((WEEKLY_PRIZE[got] - WEEKLY_PRIZE[had]) * weeklyBonus(before + 1)) / 10) * 10 : 0, best0 = same ? w!.best : 0, best = time > 0 && (!best0 || time < best0);
  s.money += money; s.weekly = { week, tier: Math.max(had, got), best: best ? time : best0, before, seen: w && w.seen > week ? w.seen : week };
  return { money, tier: s.weekly.tier, best, streak: weeksInRow(s, week), stale: false };
};
/** Remembers the latest week the game has shown, so a clock set back later cannot pay that week again. */
export const seeWeek = (s: Save, week: string): void => { if (s.weekly && week > s.weekly.seen) s.weekly.seen = week; };

// ---------- free driving: no race to win, but good driving still earns a little, up to a limit for the day
export const FREE_DAY = 20_000;
/** Online against other people: a small prize by place, paid for the first few races of a day, so racing friends is worth a little but never the way to earn. */
export const ONLINE_PURSE = [3_000, 2_000, 1_200, 600] as const, ONLINE_DAY = 5;
export const settleOnline = (s: Save, day: string, place: number, humans: number): { money: number; left: number } => {
  const had = s.online?.day === day ? s.online.paid : 0;
  if (humans < 2 || place < 1 || had >= ONLINE_DAY) return { money: 0, left: Math.max(0, ONLINE_DAY - had) };
  const money = ONLINE_PURSE[Math.min(4, place) - 1]; s.money += money; s.online = { day, paid: had + 1 }; return { money, left: ONLINE_DAY - had - 1 };
};
/** Lira for a drive: sliding, close passes and kilometres. Less than a race pays for the same minutes. */
export const freePay = (score: number, near: number, metres: number): number => Math.max(0, Math.floor((score * 0.12 + near * 60 + (metres / 1000) * 120) / 10) * 10);
export const settleFree = (s: Save, day: string, pay: number): number => {
  const had = s.free?.day === day ? s.free.paid : 0, money = Math.max(0, Math.min(pay, FREE_DAY - had)); s.money += money; s.free = { day, paid: had + money }; return money;
};

// ---------- achievements: each is read off a finished career or daily race and the save, and is kept for good
export interface Feat { place: number; mode: Mode; wallHits: number; cleanLap: boolean; near: number; wreck: number; launch: boolean; score: number; peak: number; }
const stars3 = (s: Save, c: number): boolean => EVENTS.filter(e => e.chapter === c).every(e => s.stars[e.id] === 3);
export const ACHIEVEMENTS: { id: string; name: Text; how: Text; has: (s: Save, f: Feat) => boolean }[] = [
  { id: 'win', name: { tr: 'İlk Zafer', en: 'First Win' }, how: { tr: 'Bir yarış kazan', en: 'Win a race' }, has: (_, f) => f.place === 1 },
  { id: 'lap', name: { tr: 'Temiz Tur', en: 'Clean Lap' }, how: { tr: 'Bir turu duvara değmeden tamamla', en: 'Drive a lap without touching the wall' }, has: (_, f) => f.cleanLap },
  { id: 'spotless', name: { tr: 'Çiziksiz', en: 'Not a Scratch' }, how: { tr: 'Duvara hiç değmeden ilk üçe gir', en: 'Finish top three without touching the wall' }, has: (_, f) => f.place <= 3 && !f.wallHits },
  { id: 'near', name: { tr: 'Kıl Payı', en: 'Hair’s Breadth' }, how: { tr: 'Bir yarışta 10 kez kıl payı geç', en: 'Ten near misses in one race' }, has: (_, f) => f.near >= 10 },
  { id: 'wreck', name: { tr: 'Yoldan Çıkar', en: 'Takedown' }, how: { tr: 'Bir rakibi savur', en: 'Spin a rival out' }, has: (_, f) => f.wreck > 0 },
  { id: 'launch', name: { tr: 'Fırlayış', en: 'Launch' }, how: { tr: 'Start işaretinde nitroya bas', en: 'Hit nitro on the start signal' }, has: (_, f) => f.launch },
  { id: 'drift', name: { tr: 'Yan Yan', en: 'Sideways' }, how: { tr: 'Bir drift yarışında 10.000 puan', en: '10,000 points in one drift race' }, has: (_, f) => f.mode === 'drift' && f.score >= 10_000 },
  { id: 'ghost', name: { tr: 'Hayalet', en: 'Ghost' }, how: { tr: 'Yakalanma çubuğu yarıyı geçmeden polisten kaç', en: 'Escape a chase with the meter never past half' }, has: (_, f) => f.mode === 'chase' && f.place <= 3 && f.peak <= 0.5 },
  { id: 'chapter', name: { tr: 'Kusursuz Bölüm', en: 'Perfect Chapter' }, how: { tr: 'Bir bölümün bütün yıldızlarını al', en: 'Take every star of a chapter' }, has: s => CHAPTERS.some((_, c) => stars3(s, c)) },
  { id: 'finale', name: { tr: 'Boğazın Efsanesi', en: 'Legend of the Strait' }, how: { tr: 'Kariyer finalini kazan', en: 'Win the career finale' }, has: s => !!s.stars[EVENTS[19].id] },
  { id: 'league', name: { tr: 'Gecenin Efendisi', en: 'Master of the Night' }, how: { tr: 'Gece Ligi finalini kazan', en: 'Win the Night League finale' }, has: s => !!s.stars[EVENTS[39].id] },
  { id: 'cup', name: { tr: 'İki Yakanın Kralı', en: 'King of Both Shores' }, how: { tr: 'İki Yaka Kupası finalini kazan', en: 'Win the Two Shores Cup finale' }, has: s => !!s.stars[EVENTS[59].id] },
  { id: 'quarter', name: { tr: 'Mahallenin Hası', en: 'Pride of the Quarter' }, how: { tr: 'Mahalle Kupası finalini kazan', en: 'Win the Quarter Cup finale' }, has: s => !!s.stars[EVENTS[74].id] }, // Balat's finale ends the quarter cup; Tokyo comes after it
  { id: 'city', name: { tr: 'Semt Semt', en: 'Round the City' }, how: { tr: 'Yedi semtin hepsinde yıldız al', en: 'Earn a star in all seven quarters' }, has: s => ISTANBUL.every(p => EVENTS.some(e => e.place === p && s.stars[e.id])) },
  { id: 'three', name: { tr: 'Koleksiyoncu', en: 'Collector' }, how: { tr: 'Üç araca sahip ol', en: 'Own three cars' }, has: s => Object.keys(s.cars).length >= 3 },
  { id: 'maxed', name: { tr: 'Son Vida', en: 'Last Bolt' }, how: { tr: 'Bir aracı tam modifiye et', en: 'Fully tune a car' }, has: s => Object.values(s.cars).some(o => PARTS.every(p => o.tune[p] >= MAX_LEVEL)) },
  { id: 'week', name: { tr: 'Müdavim', en: 'Regular' }, how: { tr: 'Günün yarışında 7 günlük seri', en: 'A seven day daily streak' }, has: s => (s.daily?.streak ?? 0) >= 7 },
  { id: 'fifty', name: { tr: 'Yol Arkadaşı', en: 'Road Regular' }, how: { tr: '50 yarış bitir', en: 'Finish 50 races' }, has: s => s.races >= 50 },
  { id: 'tokyo', name: { tr: 'Neon Işıkları', en: 'Neon Lights' }, how: { tr: 'Tokyo finalini kazan', en: 'Win the Tokyo finale' }, has: s => !!s.stars[EVENTS[79].id] },
  { id: 'home', name: { tr: 'Üç Ülke', en: 'Three Countries' }, how: { tr: 'Ankara’daki son düelloyu kazan', en: 'Win the last duel in Ankara' }, has: s => !!s.stars[EVENTS[114].id] },
];
/** Adds what has just been earned to the save and hands it back. */
export const award = (s: Save, f: Feat): typeof ACHIEVEMENTS => {
  const got = ACHIEVEMENTS.filter(a => !s.ach.includes(a.id) && a.has(s, f)); s.ach.push(...got.map(a => a.id)); return got;
};

// ---------- looks: how a car is dressed. spec() and the race never read them.
export interface Look { finish?: number; /** bought for this car, as "key:value" */ had?: string[]; }
export type LookKey = Exclude<keyof Look, 'had'>;
export const RIM_COLORS = ['#c9ccd1', '#55595f', '#0c0d0f', '#8c6a3f', '#c49a45', '#e8e8e4'];
export const STRIPE_COLORS = ['#e9e9e4', '#0b0c0e', '#c41420', '#e2b62c', '#1d4fc4', '#17a06a', '#e8660f', '#8f949a'];
/** How many choices besides the factory one (0). */
export const LOOK_MAX = { finish: 3, rim: 4, wing: 3, kit: 3, stripe: 7, tint: 3, neon: 6 } as const;
/** The light under the car (neon 1 to 5). */
export const NEON_COLORS = ['#2f7bff', '#e0249a', '#18d17a', '#ff8a1a', '#e9e9e4', '#19d3d0'] as const;
/** The Bosphorus night pack (iap.ts THEME): owned, every neon, the stickers and pearl cost nothing on every car, and the sixth neon colour is its own. Set by the shop from what the App Store says is owned. */
export const theme = { owned: false };
const THEMED = (key: LookKey, value: number | string | undefined): boolean => (key === 'neon' && typeof value === 'number') || (key === 'stripe' && typeof value === 'number' && value >= 5) || (key === 'finish' && value === 3);
/** The pack's own neon colour: not for sale on its own. */
export const packOnly = (key: LookKey, value: number | string | undefined): boolean => key === 'neon' && value === 6 && !theme.owned;
export const LOOK_PRICE: Record<LookKey, number> = { finish: 3_000, rim: 6_000, rimColor: 2_000, wing: 5_000, kit: 7_000, stripe: 3_500, stripeColor: 0, tint: 1_500, plate: 1_500, neon: 4_000 };
/** An Istanbul plate: 34, one to three letters, one to four digits. Anything else is refused. */
export const plateText = (x: unknown): string | undefined => (typeof x === 'string' && /^34 [A-Z]{1,3} \d{1,4}$/.test(x) ? x : undefined);
const lookValue = (key: LookKey, v: unknown): number | string | undefined =>
  key === 'plate' ? plateText(v) : key === 'rimColor' ? RIM_COLORS.find(c => c === v) : key === 'stripeColor' ? STRIPE_COLORS.find(c => c === v) : typeof v === 'number' && Number.isInteger(v) && v > 0 && v <= LOOK_MAX[key] ? v : undefined;
/** A stored look, cleaned: whatever is not on the lists is factory again. */
export const readLook = (x: unknown): { look?: Look } => {
  const raw = table(x), look: Record<string, unknown> = {};
  for (const key of Object.keys(LOOK_PRICE) as LookKey[]) { const v = lookValue(key, raw[key]); if (v !== undefined) look[key] = v; }
  const had = (Array.isArray(raw.had) ? raw.had : []).filter((h): h is string => typeof h === 'string' && /^(finish|rim|rimColor|wing|kit|stripe|tint|plate|neon):[#A-Za-z0-9 ]{1,12}$/.test(h)).slice(0, 80);
  if (had.length) look.had = had;
  return Object.keys(look).length ? { look: look as Look } : {};
};
/** The look with one thing changed; an undefined or unknown value is the factory one. */
export const withLook = (look: Look | undefined, key: LookKey, value: number | string | undefined): Look => {
  const next: Record<string, unknown> = { ...look }, v = lookValue(key, value); if (v === undefined) delete next[key]; else next[key] = v; return next as Look;
};
export const lookCost = (look: Look | undefined, key: LookKey, value: number | string | undefined): number =>
  lookValue(key, value) === undefined || look?.had?.includes(`${key}:${value}`) || (theme.owned && THEMED(key, value)) ? 0 : LOOK_PRICE[key];
/** Buys (or, if owned or factory, just puts on) one change, and keeps it. */
export const buyLook = (s: Save, key: LookKey, value: number | string | undefined, car: CarId = s.car): Refusal | null => {
  const o = s.cars[car]; if (!o || packOnly(key, value)) return 'missing'; const cost = lookCost(o.look, key, value); if (s.money < cost) return 'money';
  s.money -= cost; const next = withLook(o.look, key, value); if (cost) next.had = [...(next.had ?? []), `${key}:${value}`]; o.look = next; return null;
};
