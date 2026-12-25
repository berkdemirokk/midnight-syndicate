/** The main menu over the garage's hall and the quick race setup; the waiting room and the ranking are screens/. Rules are career.ts and net.ts. */
import { daily, dayKey, dailyDone, dailyPrize, nextStreak, rating, rivalSpec, spec, LAPS_BY_MODE, type Mode, type RaceEvent } from './career';
import { FLEET } from './car/fleet';
import { $, TR } from './ctx';
import type { Garage } from './garage';
import { SKIES, onlineEvent, type Sky } from './net';
import { PLACES, type PlaceId } from './race/place';
import { Lobby } from './screens/lobby';
import { show } from './screens/motion';
import { Ranking } from './screens/ranking';
import type { Screens } from './screens/screens';
import { T, lira } from './screens/text';

const say = (t: { tr: string; en: string }): string => (TR ? t.tr : t.en);
const set = (id: string, title: string, sub = ''): void => { $(`${id} b`).textContent = title; const s = document.querySelector(`${id} span`); if (s) s.textContent = sub; };
const PLACE = Object.keys(PLACES) as PlaceId[], MODE: Mode[] = ['circuit', 'knockout', 'duel', 'time', 'drift', 'chase'];
/** How an event's weather reads. */
export const weather = (e: RaceEvent): string => (e.rain ? T.rain : T[e.time]);
/** One labelled row of choices. */
const row = <V>(label: string, values: readonly V[], now: V, name: (v: V) => string, pick: (v: V) => void): HTMLElement => {
  const d = document.createElement('div'), l = document.createElement('span'), seg = document.createElement('div'); l.textContent = label; seg.className = 'seg'; seg.role = 'group'; seg.ariaLabel = label; d.append(l, seg);
  for (const v of values) { const b = document.createElement('button'); b.textContent = name(v); b.ariaPressed = String(v === now); b.onclick = () => pick(v); seg.append(b); }
  return d;
};

export class Menu {
  private pick: { place: PlaceId; sky: Sky; mode: Mode; laps: number } = { place: 'coast', sky: 'night', mode: 'circuit', laps: 2 };
  readonly lobby: Lobby; private readonly ranking: Ranking;
  constructor(private readonly ui: Screens, garage: Garage) {
    this.ranking = new Ranking(() => ui.save, place => { this.pick.place = place; this.quick(); });
    this.lobby = new Lobby(ui, garage, () => this.quick(), () => this.ranking.open());
    const click = (id: string, f: () => void): void => { $(id).onclick = f; };
    click('#m-career', () => void ui.begin(ui.nextEvent())); click('#m-daily', () => void ui.begin(daily(dayKey())));
    click('#m-quick', () => this.quick()); click('#m-online', () => this.lobby.open()); click('#m-rank', () => this.ranking.open());
    click('#m-garage', () => ui.open('home')); click('#m-races', () => ui.open('races'));
    const q = $<HTMLDialogElement>('#d-quick'); $('#d-quick h2').textContent = T.quick; $('#q-go').textContent = T.go; $('#q-close').textContent = T.close;
    click('#q-go', () => { q.close(); void ui.begin(this.quickEvent()); }); click('#q-close', () => q.close());
  }
  render(): void {
    const s = this.ui.save, next = this.ui.nextEvent(), day = dayKey(), today = new Date();
    // Seven marks for the week of the streak; a missed day empties them
    const streak = s.daily && s.daily.day >= dayKey(new Date(today.getFullYear(), today.getMonth(), today.getDate() - 1)) ? s.daily.streak : 0, marks = streak ? ((streak - 1) % 7) + 1 : 0;
    Array.from($('#m-marks').children).forEach((m, i) => m.classList.toggle('on', i < marks)); $('#m-marks').ariaLabel = T.streak(streak);
    $('#m-career small').textContent = T.cont; set('#m-career', say(next.name), `${say(PLACES[next.place].name)} · ${weather(next)} · ${T.mode[next.mode]}`);
    set('#m-daily', T.daily, dailyDone(s, day) ? `✓ ${T.dailyDoneShort}` : lira(dailyPrize(nextStreak(s, day))));
    set('#m-quick', T.quick, T.quickSub); set('#m-online', T.online, T.onlineSub); set('#m-rank', T.rank, T.rankTitle); set('#m-garage', T.garage, FLEET[s.car].name); $('#m-races').textContent = `${T.allRaces} ›`; this.lobby.invited();
  }
  private quick(): void {
    const p = this.pick, paint = (): void => {
      $('#q-rows').replaceChildren(...[
        row(T.place_, PLACE, p.place, v => say(PLACES[v].name), v => { p.place = v; paint(); }), row(T.weather, SKIES, p.sky, v => T.skies[v], v => { p.sky = v; paint(); }),
        row(T.modeL, MODE, p.mode, v => T.mode[v], v => { p.mode = v; if (v === 'knockout') p.laps = 3; paint(); }),
        p.mode === 'chase' ? '' : row(T.lapsL, p.mode === 'knockout' ? [3] : [1, 2, 3, 5], p.laps, String, v => { p.laps = v; paint(); })]); // a chase is run against the clock, not laps
    };
    paint(); show($<HTMLDialogElement>('#d-quick'));
  }
  /** Rivals as strong as the car in hand, whatever it is. */
  private quickEvent(): RaceEvent {
    const { place, sky, mode, laps } = this.pick, w = onlineEvent(place, sky), e: RaceEvent = { mode, traffic: mode === 'chase', police: mode === 'chase' ? 2 : undefined, id: 'quick', chapter: 0, name: { tr: 'Hızlı Yarış', en: 'Quick Race' }, laps: mode === 'chase' ? LAPS_BY_MODE.chase : laps, place, time: w.time, rain: w.rain, skills: [0.925, 0.9, 0.875], power: 1, purse: [0, 0, 0, 0], stars: 0, clean: 2 };
    e.power = rating(spec(this.ui.save)) / rating(rivalSpec('kagero', e)); return e;
  }
}
