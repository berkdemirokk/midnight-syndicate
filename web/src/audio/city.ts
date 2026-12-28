/** Istanbul at night, made here and placed on the map: the quay, gulls, a ferry, cafés, a street player, a tram, a
 *  scooter and the plane trees. All original synthesis; no prayer call or other religious sound. */
import { PLACES, type PlaceId } from '../race/place';
import { ROAD, type Track } from '../race/sim';
import { clamp, hear, ramp, type Body } from './model';
import { SR, filter, level, noise, peak, random, rms } from './synth';
import type { Loop, Voices } from './voices';

export type CitySound = 'cart' | 'cafe' | 'leaves' | 'player' | 'tram' | 'scooter' | 'horn' | 'gull1' | 'gull2' | 'bell' | 'farbell';
export const CITY: CitySound[] = ['cart', 'cafe', 'leaves', 'player', 'tram', 'scooter', 'horn', 'gull1', 'gull2', 'bell', 'farbell'];
export const LOOPED: CitySound[] = ['cart', 'cafe', 'leaves', 'player', 'tram', 'scooter'];
export const citySound = (kind: CitySound): Float32Array => {
  const rnd = random(kind.length * 613 + kind.charCodeAt(0) * 7 + kind.charCodeAt(kind.length - 1));
  const sine = (f: number, t: number): number => Math.sin(2 * Math.PI * f * t);
  /** Add something starting at `at` seconds, wrapping round the end so loops stay whole. */
  const put = (x: Float32Array, at: number, s: number, f: (t: number) => number): void => { const i0 = Math.round(at * SR); for (let i = 0; i < s * SR; i++) x[(i0 + i) % x.length] += f(i / SR); };
  if (kind === 'cart') { // the simit and tea cart: steam from the urn, glasses set down, a spoon stirring
    const x = filter(noise(5 * SR, rnd), 'highpass', 3000); level(x, 0.025);
    const chink = (at: number, f: number, a: number): void => put(x, at, 0.2, t => a * Math.exp(-t / 0.045) * Math.min(1, t * 900) * (sine(f, t) + 0.5 * sine(f * 2.32, t)));
    for (let i = 0; i < 7; i++) chink(0.4 + i * 0.13 + rnd() * 0.02, 2900 + (i % 2) * 130, 0.14); // stirring
    for (const at of [2.1, 2.25, 3.8]) chink(at, 1900 + rnd() * 700, 0.4);
    return x;
  }
  if (kind === 'cafe') { // table talk: many short vowels in a few voices, then glasses and spoons
    const x = new Float32Array(8 * SR);
    for (let who = 0; who < 6; who++) {
      const pitch = 100 + rnd() * 130;
      for (let at = rnd(); at < 8;) {
        for (let k = 0, m = 3 + Math.floor(rnd() * 9); k < m; k++) {
          const s = 0.08 + rnd() * 0.14, f1 = 350 + rnd() * 500, f2 = 900 + rnd() * 1300, p = pitch * (0.85 + rnd() * 0.35), loud = 0.3 + rnd() * 0.7;
          // The vowel: harmonics of the voice weighted by two formants, worked out once.
          const vowel = Array.from({ length: 14 }, (_, i) => { const f = p * (i + 1); return [f, Math.exp(-(((f - f1) / 160) ** 2)) + 0.5 * Math.exp(-(((f - f2) / 240) ** 2)) + 0.04 / (i + 1)]; }).filter(h => h[1] > 0.03);
          put(x, at, s, t => { let v = 0; for (const [f, w] of vowel) v += sine(f, t) * w; return v * loud * Math.sin((Math.PI * t) / s) ** 2; });
          at += s * 0.9;
        }
        at += 0.3 + rnd() * 1.6;
      }
    }
    filter(x, 'lowpass', 2600); const hum = filter(noise(x.length, rnd), 'bandpass', 500, 0.6); const kx = 1 / (rms(x) || 1), kh = 0.5 / (rms(hum) || 1); for (let i = 0; i < x.length; i++) x[i] = x[i] * kx + hum[i] * kh;
    level(x, 0.13);
    for (let c = 0; c < 9; c++) { const f = 2300 + rnd() * 2600, a = 0.12 + rnd() * 0.3; put(x, rnd() * 8, 0.3, t => a * Math.exp(-t / 0.06) * Math.min(1, t * 900) * (sine(f, t) + 0.6 * sine(f * 1.51, t))); }
    return level(x, 0.14);
  }
  if (kind === 'leaves') { // wind in the plane trees: dry leaves ticking against each other, in gusts
    const x = new Float32Array(6 * SR), gust = (t: number): number => 0.35 + 0.65 * (0.5 + 0.5 * sine(2 / 6, t)) * (0.6 + 0.4 * sine(5 / 6, t + 1));
    for (let g = 0; g < 2600; g++) { const at = rnd() * 6, a = gust(at) * (0.2 + rnd()); put(x, at, 0.012, t => a * (rnd() - 0.5) * Math.exp(-t / 0.003)); }
    filter(x, 'highpass', 1800); const air = filter(noise(x.length, rnd), 'bandpass', 2800, 0.6); for (let i = 0; i < x.length; i++) x[i] += air[i] * 0.02 * gust(i / SR);
    return level(x, 0.16);
  }
  if (kind === 'player') { // a plucked string and a hand drum in a lopsided nine: 2+2+2+3
    const beat = 0.19, x = new Float32Array(Math.round(36 * beat * SR)), D = 146.8, scale = [0, 2, 3, 6, 7, 9, 10, 12, 14, 15];
    const tune = [4, 4, 5, 4, 3, 2, 3, -1, 4, 6, 7, 6, 5, 4, 5, -1, 4, 5, 4, 3, 2, 3, 2, -1, 1, 2, 3, 2, 1, 0, 0, 0, -1, 0, 4, 0];
    const pluck = (at: number, f: number, a: number): void => { const d = Math.round(SR / f), line = Float32Array.from({ length: d }, () => rnd() * 2 - 1); let i = 0, last = 0; put(x, at, 0.9, t => { const k = i++ % d, y = line[k]; line[k] = 0.4975 * (y + last); last = y; return a * y * Math.min(1, (0.9 - t) * 8); }); };
    tune.forEach((n, i) => { if (n >= 0) { const f = D * 2 * 2 ** (scale[n] / 12); pluck(i * beat, f, 0.5); pluck(i * beat + 0.012, f * 1.004, 0.3); } });
    for (let bar = 0; bar < 4; bar++) {
      pluck(bar * 9 * beat, D, 0.35);
      for (const [step, low] of [[0, 1], [2, 0], [4, 1], [6, 0], [7, 0], [8, 1]]) put(x, (bar * 9 + step) * beat, 0.16, low ? t => 0.6 * sine(95 - 120 * t, t) * Math.exp(-t / 0.06) : t => 0.25 * (rnd() - 0.5) * Math.exp(-t / 0.018));
    }
    return level(filter(x, 'highpass', 110), 0.14);
  }
  if (kind === 'tram') { // motors whining over rail rumble, two wheel clacks a length
    const x = filter(filter(noise(4 * SR, rnd), 'lowpass', 240), 'highpass', 40); level(x, 0.12);
    for (let i = 0; i < x.length; i++) { const t = i / SR; x[i] += 0.05 * sine(410, t) + 0.035 * sine(822, t) * (1 + sine(2.5, t)) + 0.02 * sine(1233, t); }
    for (const at of [0.2, 0.34, 2.2, 2.34]) put(x, at, 0.08, t => 0.5 * Math.exp(-t / 0.012) * (sine(230, t) + (rnd() - 0.5)));
    return level(x, 0.14);
  }
  if (kind === 'scooter') { // a small single: one soft bang every other turn, buzzing through a tin can
    const x = new Float32Array(2 * SR); for (let at = 0; at < 1.999; at += 1 / 46) put(x, at + rnd() * 0.0007, 0.012, t => Math.exp(-t / 0.0022) * (0.8 + rnd() * 0.4));
    filter(x, 'bandpass', 620, 0.8); const rasp = filter(noise(x.length, rnd), 'bandpass', 2100, 1.2); for (let i = 0; i < x.length; i++) x[i] += rasp[i] * 0.02 * Math.abs(x[i]) * 20;
    return level(x, 0.15);
  }
  const one = (s: number, f: (t: number, i: number) => number): Float32Array => Float32Array.from({ length: Math.round(s * SR) }, (_, i) => f(i / SR, i));
  let x: Float32Array;
  if (kind === 'horn') { // two low reeds far across the water, answered faintly by the other shore
    const s = 2.2, env = (t: number): number => (t < 0 || t > s ? 0 : Math.min(1, t / 0.18) * Math.min(1, (s - t) / 0.35)), reed = (t: number): number => { let v = 0; for (let h = 1; h <= 9; h++) v += (sine(116 * h, t) + sine(146 * h, t)) / h ** 1.3; return v; };
    x = one(3.6, t => reed(t) * env(t) + 0.22 * reed(t - 0.9) * env(t - 0.9)); filter(x, 'lowpass', 850, 0.7, false);
  } else if (kind === 'bell' || kind === 'farbell') {
    const ding = (t: number): number => [0, 0.32].reduce((v, at) => v + (t < at ? 0 : Math.exp(-(t - at) / 0.28) * Math.min(1, (t - at) * 700) * (sine(1180, t) + 0.6 * sine(2710, t) + 0.3 * sine(3900, t))), 0);
    if (kind === 'bell') x = one(1.4, ding); // far off, streets away: duller, and thrown back twice by the houses in between
    else { x = one(2.4, t => ding(t) + 0.45 * ding(t - 0.21) + 0.25 * ding(t - 0.47)); filter(x, 'lowpass', 1900, 0.7, false); }
  } else { // a gull: falling, rasping cries
    const calls = kind === 'gull1' ? [[0, 0.34, 1], [0.45, 0.22, 0.8], [0.72, 0.2, 0.7], [0.97, 0.18, 0.55]] : [[0, 0.6, 1], [0.8, 0.42, 0.6]];
    x = new Float32Array(Math.round(1.5 * SR)); const base = kind === 'gull1' ? 1150 : 940;
    for (const [at, s, a] of calls) { let ph = 0; put(x, at, s, t => { ph += (2 * Math.PI * base * (1 + 0.35 * Math.sin(Math.PI * Math.min(1, (t / s) * 1.6)) - 0.25 * (t / s))) / SR; return a * Math.sin((Math.PI * t) / s) ** 0.6 * (Math.sin(ph) + 0.7 * Math.sin(2 * ph) + 0.35 * Math.sin(3 * ph)) * (1 + 0.35 * sine(72, t)); }); }
    filter(x, 'highpass', 600, 0.7, false);
  }
  const p = peak(x) || 1, fade = 0.02 * SR; for (let i = 0; i < x.length; i++) x[i] *= (0.6 / p) * Math.min(1, i / 32, (x.length - 1 - i) / fade);
  return x;
};

/** Where things stand: [metres along the lap, metres right of the centre line]. The sea is to the left until SEA_TO.
 *  These follow what race/world draws: carts, gulls and ferries exactly, tables and trees where they are thickest. */
export const SEA_TO = 760;
const QUAY = -(ROAD / 2 + 5.5), TABLES = ROAD / 2 + 5.5 - 1.55;
export const CARTS = [[52, -1], [205, -1], [398, -1], [612, -1], [905, 1], [1305, -1], [1590, 1], [1925, 1]].map(([s, side]) => [s, side * (ROAD / 2 + 2.9)]);
// Cafe tables stand before two fronts in five: everywhere in the shop street, on the land side along the coast.
const CAFES = [...[120, 300, 480, 660].map(s => [s, TABLES]), ...Array.from({ length: 23 }, (_, i) => [800 + i * 62, (i % 2 ? -1 : 1) * TABLES])];
const INLAND_CAFES = Array.from({ length: 34 }, (_, i) => [60 + i * 62, (i % 2 ? -1 : 1) * TABLES]);
const TREES = [...Array.from({ length: 14 }, (_, i) => [40 + i * 52, -(ROAD / 2 + 1.25)]), ...[1190, 1480, 1750, 2010].map(s => [s, ROAD / 2 + 1.25])];
const PLAYER = [1096, -12];
/** The two ferries: where they ply about, their heading and how far they go (race/world/landmarks.ts). */
export const ferryAt = (i: number, time: number): { x: number; z: number } => {
  const [x, z, r, reach] = [[-120, 40, 0.4, 130], [-260, -240, 2.2, 210]][i], k = reach * Math.sin(time * 0.03);
  return { x: x + Math.sin(r) * k, z: z + Math.cos(r) * k };
};

/** What tells one road from another. wall: centre line to the fronts, ring: how long the echo hangs (audio/space.ts),
 *  talk: how far café voices carry, gulls: heard on the roofs inland, bell: a tram some streets away, square: a crowd at [s, d]. */
export interface Air { wall: number; ring: number; talk: number; gulls?: boolean; bell?: boolean; square?: [number, number]; }
const TOWN: Air = { wall: 13, ring: 1, talk: 14 };
export const AIR: Record<PlaceId, Air> = {
  coast: TOWN,
  beyoglu: { wall: 11, ring: 1.3, talk: 20 }, // tall old fronts close to the tram street, a crowd that carries; its own tram runs on the street itself
  nisantasi: { wall: 13.5, ring: 0.85, talk: 15 }, // shop fronts behind trees and awnings: softer than bare stone, a little wider
  galata: { wall: 9.5, ring: 1.5, talk: 24, gulls: true, bell: true, square: [492, ROAD / 2 + 16] }, // close stone, people round the tower
  bagdat: { wall: 20, ring: 0.3, talk: 14 }, // wide and open under the trees: little comes back
  yildirim: { wall: 10.5, ring: 1.25, talk: 11, gulls: true }, // flats close on both sides, bare concrete that rings a little; gulls on the roofs
  balat: { wall: 8.5, ring: 1.6, talk: 17, gulls: true, bell: true }, // the narrowest lanes, stone and old brick close on both sides; gulls off the Golden Horn, the shore tram ringing streets away
  tokyo: { wall: 10, ring: 1.35, talk: 22, square: [359, ROAD / 2 + 12] }, // narrow glass and tile: hard walls ring, a big crowd at the crossing; no gulls, no bell
  napoli: { wall: 9.5, ring: 1.55, talk: 23, gulls: true, bell: true }, // tall stone close on both sides, voices from balcony to balcony, gulls off the bay
  como: { wall: 11, ring: 1.15, talk: 13, gulls: true, bell: true }, // a quieter lake town, softer render, the open water on one side
  roma: { wall: 11.5, ring: 1.45, talk: 22, bell: true }, // high stone palaces, scooters and restaurant tables, church bells over the roofs
  osaka: { wall: 10, ring: 1.25, talk: 26 }, // the loudest crowd of all along the canal, hard fronts opposite open water
  kyoto: { wall: 8.5, ring: 0.7, talk: 9 }, // low timber houses swallow the echo; few voices
  izmir: { wall: 14, ring: 0.95, talk: 19, gulls: true }, // the wide quay, tables on the grass, gulls off the gulf
  ankara: { wall: 15, ring: 1.1, talk: 13 }, // a broad inland boulevard, stone offices set well back
};

/** What the listener is standing in. */
export interface Place { left: number; right: number; sea: number; } // 0..1: a facade on each side, open water
export const placeAt = (s: number, length: number, sea = SEA_TO): Place => {
  const inland = !sea ? 1 : ramp(s, sea - 20, sea + 40) * (1 - ramp(s, length - 70, length - 20));
  return { left: inland, right: 1, sea: 1 - inland };
};

export class City {
  private bufs = {} as Record<CitySound, AudioBuffer>;
  private loops: Record<'quay' | 'street' | 'cart' | 'cafe' | 'leaves' | 'player' | 'tram' | 'scooter', Loop>;
  private nextGull = 0; private nextHorn = 0; private nextBell = 0; private side = 1;
  private clock = 0; private last = 0; // runs with the drawn world's clock, which carries over between races
  constructor(private V: Voices, private to: AudioNode, private water: AudioBuffer, private bed: AudioBuffer) {
    const l = (panned = true): Loop => V.loop(to, panned, true);
    this.loops = { quay: l(), street: l(false), cart: l(), cafe: l(), leaves: l(), player: l(), tram: l(), scooter: l() };
  }
  add(kind: CitySound, buf: AudioBuffer): void { this.bufs[kind] = buf; }
  /** A new race: the horn and the birds start their round again. */
  reset(): void { const t = this.V.c.currentTime; this.nextGull = t + 1.5; this.nextHorn = t + 7; this.nextBell = t + 2; }
  stop(): void { for (const l of Object.values(this.loops)) l.set(undefined, 0); }
  /** me: the car the camera follows; s: metres round the lap; time: race clock, which moves the tram and the scooter. */
  update(t: Track, me: Body, s: number, time: number): void {
    const now = this.V.c.currentTime; this.clock += clamp(now - this.last, 0, 0.1); this.last = now;
    const { sea, tram, street } = PLACES[t.place], air = AIR[t.place], here = placeAt(s, t.length, sea), under = 1 - 0.5 * clamp(me.speed / 74); // speed drowns the town
    /** Gain and pan of a thing at (s, d) that carries `reach` metres. */
    const at = (from: number, d: number, reach: number, speed = 0, h = 0): [number, number, number] => {
      const p = t.at(from, d), e = hear(me, { x: p.x, z: p.z, h, speed }), g = (reach / (reach + e.dist)) ** 1.6 * (1 - ramp(e.dist, reach * 5, reach * 7)) * under;
      return [g, e.pan, e.doppler];
    };
    const put = (name: keyof City['loops'], buf: AudioBuffer, gain: number, pan = 0, rate = 1): void => this.loops[name].set(buf, gain > 0.012 ? gain : 0, rate, pan); // what cannot be heard takes no voice
    const nearest = (list: number[][]): number[] => list.reduce((a, b) => (Math.abs(b[0] - s) < Math.abs(a[0] - s) ? b : a));
    // Water slaps the quay just across the pavement, on whichever side the sea is now.
    const [wg, wp] = at(s, QUAY, 16); if (!air.square) put('quay', this.water, 0.55 * wg * here.sea, wp);
    if (air.square) { const [g, p] = at(air.square[0], air.square[1], 30); this.loops.quay.set(this.bufs.cafe, g > 0.012 ? g : 0, 1.07, p); } // the water's voice is free inland
    put('street', this.bed, 0.2 * here.left * under);
    const cart = nearest(CARTS), [kg, kp] = at(cart[0], cart[1], 11); put('cart', this.bufs.cart, 0.9 * kg, kp);
    const cafe = nearest(sea ? CAFES : INLAND_CAFES), [cg, cp] = at(cafe[0], cafe[1], air.talk); put('cafe', this.bufs.cafe, 0.8 * cg, cp);
    // Plane trees: a whole avenue of them (a crown every 26 m, side by side about), the coast road's few, or none.
    const lined = street.trees >= 1, crown = Math.round(s / 26), tree = lined ? [crown * 26, (crown % 2 ? 1 : -1) * (ROAD / 2 + 1.25)] : nearest(TREES), [lg, lp] = at(tree[0], tree[1], lined ? 22 : 12);
    put('leaves', this.bufs.leaves, street.trees < 0.5 ? 0 : (lined ? 0.95 : 0.6) * lg, lp);
    const [mg, mp] = at(PLAYER[0], PLAYER[1], 18); put('player', this.bufs.player, sea ? 0.75 * mg : 0, mp);
    // A tram runs up and down behind the shop fronts; a scooter potters along the far pavement.
    const rails = !!(sea || tram), tramS = (tram ? 60 : 900) + Math.abs(((time * 8 + 500) % 1200) - 600), [tg, tp, td] = at(tramS, 40, 34); put('tram', this.bufs.tram, rails ? 0.7 * tg : 0, tp, td);
    // Unseen, a block back from the front, so no sound is missing its picture.
    const scootS = (s + 140 - ((time * 9 + 40) % 320) + t.length) % t.length, q = t.at(scootS, 30), [sg, sp, sd] = at(scootS, 30, 22, 9, q.h + Math.PI);
    put('scooter', this.bufs.scooter, scootS > sea ? 0.6 * sg : 0, sp, sd);
    if (rails && now > this.nextBell) { this.nextBell = now + 9 + Math.random() * 7; const [g, p] = at(tramS, 40, 44); this.V.shot(this.bufs.bell, this.to, 0.3 * g, 1, p); }
    // Gulls circle over the quay between 60 and 684 m; the odd cry carries inland.
    if (sea && now > this.nextGull) {
      this.nextGull = now + 2.5 + Math.random() * 4; this.side = -this.side; const [g, p] = at(60 + 48 * clamp(Math.round((s - 60) / 48 + this.side * 2), 0, 13), -50, 70);
      this.V.shot(this.bufs[Math.random() < 0.5 ? 'gull1' : 'gull2'], this.to, Math.max(0.5 * g, 0.07 * under), 0.85 + Math.random() * 0.3, p || this.side * 0.6);
    }
    if (air.gulls && now > this.nextGull) { // they roost on the old roofs: no sea in sight, the cries come from above
      this.nextGull = now + 3 + Math.random() * 5; this.side = -this.side; this.V.shot(this.bufs[Math.random() < 0.6 ? 'gull2' : 'gull1'], this.to, 0.24 * under, 0.8 + Math.random() * 0.3, this.side * (0.3 + Math.random() * 0.5));
    }
    if (air.bell && now > this.nextBell) { this.nextBell = now + 10 + Math.random() * 8; this.V.shot(this.bufs.farbell, this.to, 0.3 * under, 0.93, -0.45); }
    // One of the ferries out on the strait sounds its horn now and then, from where it is.
    if (sea && now > this.nextHorn) { this.nextHorn = now + 24 + Math.random() * 18; const f = ferryAt(Math.random() < 0.5 ? 0 : 1, this.clock), e = hear(me, { ...f, h: 0, speed: 0 }); this.V.shot(this.bufs.horn, this.to, (0.25 + 0.3 * here.sea) * (300 / (300 + e.dist * 0.5)), 1, e.pan * 0.8); }
  }
}
