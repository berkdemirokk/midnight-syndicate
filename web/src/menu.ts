/** The main menu over the garage's hall and the quick race setup; the waiting room and the ranking are screens/. Rules are career.ts and net.ts. */
import { EVENTS, WEEKLY_PRIZE, daily, dayKey, weekKey, weekly, weeklyBonus, weekStreak, dailyDone, dailyPrize, nextStreak, rating, rivalSpec, spec, LAPS_BY_MODE, DRAG_ROADS, type Mode, type RaceEvent } from './career';
import { $ } from './ctx';
import { say } from './lang';
import type { Garage } from './garage';
import { SKIES, gc, listen, nativeReady, onlineEvent, ranked, type Sky } from './net';
import { PLACES, type PlaceId } from './race/place';
import { Lobby } from './screens/lobby';
import { show } from './screens/motion';
import { placePicker } from './screens/places';
import { Ranking, myRank } from './screens/ranking';
import { settings } from './screens/settings';
import type { Screens } from './screens/screens';
import { T, clock, lira } from './screens/text';

const set = (id: string, title: string, sub = ''): void => { $(`${id} b`).textContent = title; const s = document.querySelector(`${id} span`); if (s) s.textContent = sub; };
const MODE: Mode[] = ['circuit', 'knockout', 'duel', 'drag', 'time', 'drift', 'chase', 'free'];
/** How an event's weather reads. */
export const weather = (e: RaceEvent): string => (e.snow ? T.snow : e.rain ? T.rain : T[e.time]);
/** One labelled row of choices. Built once: a new choice only moves the pressed mark, so focus stays where it was. */
const row = <V>(label: string, values: readonly V[], name: (v: V) => string, pick: (v: V) => void) => {
  const el = document.createElement('div'), l = document.createElement('span'), seg = document.createElement('div'); el.className = 'qr'; l.textContent = label; seg.className = 'seg'; seg.role = 'group'; seg.ariaLabel = label; el.append(l, seg);
  const all = values.map(v => { const b = document.createElement('button'); b.textContent = name(v); b.onclick = () => pick(v); seg.append(b); return [v, b] as const; });
  return { el, paint: (now: V, only?: V): void => { for (const [v, b] of all) { b.ariaPressed = String(v === now); b.hidden = only !== undefined && v !== only; } } };
};

export class Menu {
  private pick: { place: PlaceId; sky: Sky; mode: Mode; laps: number } = { place: 'coast', sky: 'night', mode: 'circuit', laps: 2 };
  readonly lobby: Lobby; private readonly ranking: Ranking; private roads!: ReturnType<typeof placePicker>; private readonly paintQuick: () => void;
  constructor(private readonly ui: Screens, garage: Garage) {
    this.ranking = new Ranking(() => ui.save, place => { this.pick.place = place; this.quick(); }, () => { const s = ui.save, own = s.cars[s.car]!; return garage.portrait(s.car, own.paint, own.look); });
    // How many are looking for a race right now, as far as Game Center says
    listen(e => { if (e.type === 'activity' && Number.isInteger(e.n) && (e.n as number) > 0 && (e.n as number) < 1e7) $('#m-online span').textContent = T.seeking(e.n as number); });
    this.lobby = new Lobby(ui, garage, () => this.quick(), () => this.ranking.open());
    const click = (id: string, f: () => void): void => { $(id).onclick = f; };
    click('#m-career', () => void ui.begin(ui.nextEvent())); click('#m-daily', () => void ui.begin(daily(dayKey()))); click('#m-week', () => void ui.begin(weekly(weekKey())));
    click('#m-quick', () => { if (this.pick.mode === 'free') this.pick.mode = 'circuit'; this.quick(); }); click('#m-free', () => { this.pick.mode = 'free'; this.quick(); }); click('#m-online', () => this.lobby.open()); click('#m-rank', () => this.ranking.open());
    click('#m-garage', () => ui.open('home')); click('#m-races', () => ui.open('races'));
    this.paintQuick = this.quickSheet();
    const q = $<HTMLDialogElement>('#d-quick'); $('#q-go').textContent = T.go; $('#q-close').textContent = T.close;
    click('#q-go', () => { q.close(); void ui.begin(this.quickEvent()); }); click('#q-close', () => q.close());
  }
  render(): void {
    const s = this.ui.save, next = this.ui.nextEvent(), day = dayKey(), today = new Date();
    // Seven marks for the week of the streak; a missed day empties them
    const streak = s.daily && s.daily.day >= dayKey(new Date(today.getFullYear(), today.getMonth(), today.getDate() - 1)) ? s.daily.streak : 0, marks = streak ? ((streak - 1) % 7) + 1 : 0;
    Array.from($('#m-marks').children).forEach((m, i) => m.classList.toggle('on', i < marks)); $('#m-marks').ariaLabel = T.streak(streak);
    set('#m-career', say(next.name), `${say(PLACES[next.place].name)} · ${weather(next)} · ${T.mode[next.mode]}`); $('#m-career em').textContent = T.goRace; $('#m-career').classList.toggle('first', !s.races); /* before the first race the way in breathes */ $('#m-career').style.setProperty('--art', `url("${new URL(`places/${next.place}.webp`, document.baseURI)}")`);
    const wk = weekKey(), tier = s.weekly?.week === wk ? s.weekly.tier : 0; // what the next tier of this week's trial pays, or done
    set('#m-week', T.weekly, tier >= 3 ? `✓ ${T.dailyDoneShort}` : !s.races ? '' : lira(Math.round(((WEEKLY_PRIZE[tier + 1] - WEEKLY_PRIZE[tier]) * weeklyBonus(weekStreak(s, wk))) / 10) * 10));
    set('#m-daily', T.daily, dailyDone(s, day) ? `✓ ${T.dailyDoneShort}` : s.races ? lira(dailyPrize(nextStreak(s, day))) : ''); // before the first race nothing outbids it
    set('#m-quick', T.quick); set('#m-free', T.freeRide); set('#m-online', T.online, T.onlineSub); set('#m-rank', T.rank); set('#m-garage', T.garage); set('#m-races', T.races);
    // Only what is known: the place last seen on a board, else the best time kept on this phone
    const rank = myRank(), times = EVENTS.filter(e => ranked(e, true) && s.best[e.id]).map(e => s.best[e.id]);
    $('#m-online em').textContent = rank ? T.yourRank(rank.rank, say(PLACES[rank.place].name)) : times.length ? T.yourBest(clock(Math.min(...times))) : T.noTimeYet;
    if (settings.online && nativeReady()) gc({ cmd: 'activity' });
    this.lobby.invited();
  }
  private quick(): void { this.roads.show(this.pick.place); this.paintQuick(); show($<HTMLDialogElement>('#d-quick')); }
  /** The quick race sheet: a sensible race is already chosen, so one button starts it. */
  private quickSheet(): () => void {
    const p = this.pick, paint = (): void => {
      $('#d-quick h2').textContent = p.mode === 'free' ? T.freeRide : T.quick;
      this.roads.paint(p.place); sky.paint(p.sky); mode.paint(p.mode); laps.paint(p.laps, p.mode === 'knockout' ? 3 : undefined); laps.el.hidden = p.mode === 'chase' || p.mode === 'free' || p.mode === 'drag'; // a chase is run against the clock, a drag over 402 m, not laps
    };
    this.roads = placePicker(v => { p.place = v; if (p.mode === 'drag' && !DRAG_ROADS.includes(v)) p.mode = 'circuit'; paint(); });
    const sky = row(T.weather, SKIES, v => T.skies[v], v => { p.sky = v; paint(); }), mode = row(T.modeL, MODE, v => T.mode[v], v => { p.mode = v; if (v === 'knockout') p.laps = 3; if (v === 'drag' && !DRAG_ROADS.includes(p.place)) { p.place = 'coast'; this.roads.show(p.place); } paint(); }) /* a drag needs a long start straight */, laps = row(T.lapsL, [1, 2, 3, 5], String, v => { p.laps = v; paint(); });
    const where = document.createElement('div'), label = document.createElement('span'), two = document.createElement('div'); where.className = 'qr'; label.textContent = T.place_; where.append(label, this.roads.tabs); two.className = 'two'; two.append(sky.el, laps.el);
    $('#q-rows').append(where, this.roads.tiles, two, mode.el);
    return paint;
  }
  /** Rivals as strong as the car in hand, whatever it is. */
  private quickEvent(): RaceEvent {
    const { place, sky, mode, laps } = this.pick, w = onlineEvent(place, sky), e: RaceEvent = { mode, traffic: mode === 'chase' || mode === 'free', police: mode === 'chase' ? 2 : undefined, id: 'quick', chapter: 0, name: { tr: 'Hızlı Yarış', en: 'Quick Race' }, laps: mode === 'chase' || mode === 'free' || mode === 'drag' ? LAPS_BY_MODE[mode] : laps, place, time: w.time, rain: w.rain, skills: [0.925, 0.9, 0.875], power: 1, purse: [0, 0, 0, 0], stars: 0, clean: 2 };
    e.power = rating(spec(this.ui.save)) / rating(rivalSpec('kagero', e)); return e;
  }
}
