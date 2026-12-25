/** The main menu over the garage's hall, the quick race setup and the online lobby. Rules are career.ts and net.ts. */
import { FLEET, type CarId } from './car/fleet';
import { LAPS_BY_MODE, daily, dayKey, dailyDone, rating, rivalSpec, spec, type Mode, type RaceEvent } from './career';
import { $, TR, q } from './ctx';
import { BroadcastTransport, NativeTransport, Session, nativeReady, onlineEvent, type Setup } from './net';
import { PLACES, type PlaceId, type Time } from './race/place';
import type { Screens } from './screens/screens';
import { T } from './screens/text';

const say = (t: { tr: string; en: string }): string => (TR ? t.tr : t.en);
const set = (id: string, title: string, sub = ''): void => { $(`${id} b`).textContent = title; const s = document.querySelector(`${id} span`); if (s) s.textContent = sub; };
const PLACE = Object.keys(PLACES) as PlaceId[], TIME: Time[] = ['day', 'sunset', 'night'], MODE: Mode[] = ['circuit', 'knockout', 'duel', 'time', 'drift'];
/** One labelled row of choices. */
const row = <V>(label: string, values: readonly V[], now: V, name: (v: V) => string, pick: (v: V) => void): HTMLElement => {
  const d = document.createElement('div'), l = document.createElement('span'); l.textContent = label; d.append(l);
  for (const v of values) { const b = document.createElement('button'); b.className = 'line'; b.textContent = name(v); b.ariaPressed = String(v === now); b.onclick = () => pick(v); d.append(b); }
  return d;
};

export class Menu {
  private pick: { place: PlaceId; time: Time; mode: Mode; laps: number } = { place: 'coast', time: 'night', mode: 'circuit', laps: 2 };
  private session?: Session;
  constructor(private readonly ui: Screens) {
    const click = (id: string, f: () => void): void => { $(id).onclick = f; };
    click('#m-career', () => void ui.begin(ui.nextEvent())); click('#m-daily', () => void ui.begin(daily(dayKey())));
    click('#m-quick', () => this.quick()); click('#m-online', () => this.online());
    click('#m-garage', () => ui.open('home')); click('#m-races', () => ui.open('races')); click('#m-settings', () => ui.settingsDialog());
    $('#d-quick h2').textContent = T.quick; click('#q-go', () => { this.close('#d-quick'); void ui.begin(this.quickEvent()); }); $('#q-go').textContent = T.go; $('#q-close').textContent = T.close; click('#q-close', () => this.close('#d-quick'));
    $('#d-online h2').textContent = T.online; $('#o-close').textContent = T.close; click('#o-close', () => this.close('#d-online'));
    // However the lobby is closed, we are out of it; a race that has begun keeps its session
    $('#d-online').addEventListener('close', () => { if (this.session && !this.session.setup) this.session.leave(); this.session = undefined; });
  }
  render(): void {
    const s = this.ui.save, next = this.ui.nextEvent(), day = dayKey(), streak = s.daily?.streak;
    set('#m-career', T.career, T.go_on(say(next.name)));
    set('#m-daily', T.dailyRace, dailyDone(s, day) ? `✓ ${T.streak(streak ?? 0)}` : streak ? T.streak(streak) : T.noStreak);
    set('#m-quick', T.quick, T.quickSub); set('#m-online', T.online, T.onlineSub); set('#m-garage', T.garage, FLEET[s.car].name); set('#m-races', T.allRaces); set('#m-settings', T.settings);
  }
  private close(id: string): void { $<HTMLDialogElement>(id).close(); }

  private quick(): void {
    const p = this.pick, paint = (): void => {
      $('#q-rows').replaceChildren(
        row(T.place_, PLACE, p.place, v => say(PLACES[v].name), v => { p.place = v; paint(); }), row(T.hour, TIME, p.time, v => T[v], v => { p.time = v; paint(); }),
        row(T.modeL, MODE, p.mode, v => T.mode[v], v => { p.mode = v; if (v === 'knockout') p.laps = 3; paint(); }),
        row(T.lapsL, p.mode === 'knockout' ? [3] : [1, 2, 3, 5], p.laps, String, v => { p.laps = v; paint(); }));
    };
    paint(); $<HTMLDialogElement>('#d-quick').showModal();
  }
  /** Rivals as strong as the car in hand, whatever it is. */
  private quickEvent(): RaceEvent {
    const { place, time, mode, laps } = this.pick, e: RaceEvent = { mode, id: 'quick', chapter: 0, name: { tr: 'Hızlı Yarış', en: 'Quick Race' }, laps: laps || LAPS_BY_MODE[mode], place, time, skills: [0.925, 0.9, 0.875], power: 1, purse: [0, 0, 0, 0], stars: 0, clean: 2 };
    e.power = rating(spec(this.ui.save)) / rating(rivalSpec('kagero', e)); return e;
  }

  private online(): void {
    const s = this.ui.save, car: CarId = s.car, own = s.cars[car]!, go = $('#o-go'), list = $('#o-peers'), rows = $('#o-rows'), status = $('#o-status'), d = $<HTMLDialogElement>('#d-online');
    const none = (): void => { status.textContent = T.offline; list.replaceChildren(); rows.replaceChildren(); go.textContent = T.offlineGo; go.hidden = false; go.onclick = () => { this.close('#d-online'); this.quick(); }; };
    // ?online=local: two pages of one browser, for testing
    const tr = nativeReady() ? new NativeTransport() : q.get('online') === 'local' && typeof BroadcastChannel !== 'undefined' ? new BroadcastTransport(q.get('name') ?? T.you_) : undefined;
    d.showModal(); if (!tr) return none();
    const session = (this.session = new Session(tr, { car, paint: own.paint, look: own.look }));
    let place: PlaceId = 'coast', time: Time = 'night';
    const paint = (): void => {
      if (session.setup) return;
      const n = session.peers.size; status.textContent = !n ? T.searching : session.host ? T.joinedN(n + 1) : T.hostWait;
      list.replaceChildren(...[...session.peers.values()].map(p => { const li = document.createElement('li'); li.textContent = `${p.name} · ${p.car ? FLEET[p.car].name : '…'}`; return li; }));
      rows.replaceChildren(...(session.host && n ? [row(T.place_, PLACE, place, v => say(PLACES[v].name), v => { place = v; paint(); }), row(T.hour, TIME, time, v => T[v], v => { time = v; paint(); })] : []));
      go.textContent = T.startN; go.hidden = !session.host || !session.ready; go.onclick = () => session.start(place, time);
    };
    session.onchange = paint;
    session.onfail = why => { if (why === 'cancel') this.close('#d-online'); else { session.leave(); this.session = undefined; none(); } };
    session.onstart = (setup: Setup) => { this.close('#d-online'); void this.ui.begin(onlineEvent(setup.place, setup.time), session); };
    paint();
  }
}
