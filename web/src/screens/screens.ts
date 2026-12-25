/** Everything around the car: home panel, buying, tuning, race selection, results, settings. Rules live in career.ts. */
import './screens.css';
import type { Sound } from '../audio';
import { FLEET, READY, type CarId } from '../car/fleet';
import { CHAPTERS, EVENTS, MAX_LEVEL, PARTS, PART_NAME, PRICE, SAVE_KEY, buyCar, buyPart, daily, dailyDone, dayKey, difficulty, isOpen, loadSave, lockReason, newTune, partPrice, rating, rivalNames, rivalSpec, settle, settleDaily, spec, starCount, targetsOf, tuned, type Part, type RaceEvent } from '../career';
import { $, TR, touch } from '../ctx';
import type { Garage } from '../garage';
import { stats, type Stats } from '../garage/stats';
import { PLACES } from '../race/place';
import { CHASE_TIME } from '../race/police';
import { writeGhost } from '../race/modes';
import type { Race, Spec } from '../race/sim';
import { keep, settings, store } from './settings';
import { T, clock, lira, num, ordinal } from './text';

const PAINTS: [hex: string, tr: string, en: string][] = [['#8e0f1e', 'Kırmızı', 'Red'], ['#1f3560', 'Lacivert', 'Navy'], ['#c4c6c8', 'Gümüş', 'Silver'], ['#0c0d0f', 'Siyah', 'Black'], ['#0f4a45', 'Petrol', 'Petrol green'], ['#c8780c', 'Amber', 'Amber']];
const say = (t: { tr: string; en: string }): string => (TR ? t.tr : t.en);
const put = (id: string, text: string): void => { $(id).textContent = text; };
const stars = (n: number): string => '★'.repeat(n) + '☆'.repeat(3 - n);
const el = <K extends keyof HTMLElementTagNameMap>(tag: K, html = '', cls = ''): HTMLElementTagNameMap[K] => { const e = document.createElement(tag); e.innerHTML = html; e.className = cls; return e; };
type Row = [name: string, value: (s: Stats) => number, digits: number, unit: string, lowIsGood: boolean];
const ROWS: Row[] = [[T.top, s => s.top, 0, 'km/h', false], [T.sprint, s => s.sprint, 1, T.s, true], [T.grip, s => s.grip, 2, 'g', false], [T.brake, s => s.brake, 0, 'm', true]];

export class Screens {
  readonly save = loadSave(store);
  private screen: 'home' | 'tune' | 'races' = 'home'; private part: Part = 'engine'; private chapter = 0; private raced?: RaceEvent; private unlockTimer = 0;
  constructor(private readonly garage: Garage, private readonly sound: Sound, private readonly go: (e: RaceEvent) => void, toGarage: () => void) {
    document.documentElement.lang = TR ? 'tr' : 'en';
    garage.car = this.save.car; garage.paint = this.save.cars[this.save.car]!.paint; garage.onpick = id => this.pick(id);
    for (const [id, text] of Object.entries({ '#g-place': T.place, '#g-fleet b': T.fleet, '#g-fleet span': T.n(READY().length), '#start': T.race, '#g-tune': T.tune, '#g-back': `‹ ${T.back}`, '#r-back': `‹ ${T.back}`, '#s-races h2': T.races, '#f-back': T.back, '#f-retry': T.retry, '#f-next': T.next, '#d-settings h2': T.settings, '#credits summary': T.credits, '#set-reset': T.reset, '#set-close': T.close, '#ask-no': T.no, '#d-how h2': T.howTitle, '#how-drive': touch ? T.howTouch : T.howKeys, '#how-drift': T.howDrift, '#how-go': T.start, '#u-text': T.joined, '#d-pause h2': T.paused, '#p-go': T.resume, '#p-again': T.restart, '#p-quit': T.quit, '#u-tap': T.tap })) put(id, text);
    $('#g-gear').ariaLabel = T.settings; $('#pause').ariaLabel = T.paused; $('#mute').ariaLabel = T.sound; for (const [id, name] of [['#left', T.padL], ['#right', T.padR], ['#brake', T.padB]]) $(id).ariaLabel = name; $('#w-money').title = T.money; $('#w-stars').title = T.stars;
    this.paints();
    $('#start').onclick = () => this.open('races'); $('#g-tune').onclick = () => this.open('tune'); $('#g-back').onclick = $('#r-back').onclick = () => this.open('home'); $('#g-buy').onclick = () => void (this.screen === 'tune' ? this.upgrade() : this.buy());
    $('#f-back').onclick = () => toGarage(); $('#f-retry').onclick = () => this.go(this.raced!.car ? daily(dayKey()) : this.raced!); $('#f-next').onclick = () => this.go(EVENTS[EVENTS.indexOf(this.raced!) + 1]);
    // Retrying yesterday's daily after midnight races today's
    $('#g-gear').onclick = () => { this.options(); $<HTMLDialogElement>('#d-settings').showModal(); }; $('#set-close').onclick = () => $<HTMLDialogElement>('#d-settings').close();
    $('#set-reset').onclick = () => void this.ask(T.reset, T.resetAsk, T.resetYes).then(yes => { if (!yes) return; for (const k of [SAVE_KEY, 'se.car', 'se.paint', ...EVENTS.map(e => `se.ghost.${e.id}`)]) store.removeItem(k); location.reload(); });
    $('#unlock').onclick = () => this.closeUnlock();
    this.applySound(); this.open('home');
  }

  private commit(): void { store.setItem(SAVE_KEY, JSON.stringify(this.save)); }
  private owned(): boolean { return !!this.save.cars[this.garage.car]; }

  /** Back to the home screen (or another one). The car on show goes back to the one you drive when you tune or leave. */
  open(screen: 'home' | 'tune' | 'races' = 'home'): void {
    this.screen = screen; $('#garage').dataset.screen = screen;
    if (screen !== 'home' && !this.owned()) this.pick(this.save.car);
    if (screen === 'races') { this.chapter = this.nextEvent().chapter; this.races(); } else this.panel();
    this.frameCar(); requestAnimationFrame(() => { this.garage.measure(); this.garage.reveal(false); });
  }
  /** On a wide screen the race list stands on the right, so the car moves left to stay in view. */
  frameCar(): void { this.garage.shift(this.screen === 'races' && innerWidth > innerHeight ? $('#s-races').offsetWidth / 2 : 0); }

  private pick(id: CarId): void {
    const own = this.save.cars[id]; if (own) { this.save.car = id; this.commit(); }
    this.garage.setPaint(own?.paint ?? FLEET[id].paint); void this.garage.select(id).then(() => this.panel()); this.panel();
  }

  private paints(): void {
    const sw = $('#paints'); sw.setAttribute('aria-label', T.paint);
    for (const [c, tr, en] of PAINTS) { const b = el('button'); b.style.setProperty('--c', c); b.dataset.c = c; b.ariaLabel = TR ? tr : en; b.onclick = () => { const own = this.save.cars[this.garage.car]; this.garage.setPaint(c); if (own) { own.paint = c; this.commit(); } this.panel(); }; sw.append(b); }
  }

  // ---------- the car panel (home and tuning)
  private bars(now: Spec, next?: Spec): void {
    const a = stats(now), b = next && stats(next), fleet = Object.values(FLEET).map(c => stats(c.spec)), rows = this.screen === 'tune' ? ROWS : ROWS.slice(0, 3);
    // A bar is the figure against the best stock car; differences are stretched so that they can be seen.
    const width = (v: number, [, f, , , low]: Row): number => { const best = (low ? Math.min : Math.max)(...fleet.map(f)); return Math.min(1, Math.max(0.04, 1 - (1 - (low ? best / v : v / best)) * 3)); };
    $('#g-stats').innerHTML = rows.map(row => { const [name, f, d, unit] = row, digits = b && d === 1 ? 2 : d, was = num(f(a), digits), will = b ? num(f(b), digits) : was;
      return `<div><dt>${name}</dt><dd>${was}${will !== was ? ` → <b>${will}</b>` : ''} ${unit}</dd><i style="--k:${width(f(a), row).toFixed(3)};--n:${b ? width(f(b), row).toFixed(3) : 0}"></i></div>`; }).join('');
  }
  private panel(): void {
    if (this.screen === 'races') return;
    const id = this.garage.car, e = FLEET[id], own = this.save.cars[id], tune = this.screen === 'tune', now = own ? spec(this.save, id) : e.spec, price = PRICE[id];
    put('#w-money', lira(this.save.money)); put('#w-stars', `${starCount(this.save)}/${EVENTS.length * 3}`);
    put('#g-maker', e.maker); put('#garage h1', e.name); put('#g-kind', `${say(e.kind)} · ${T.power} ${rating(now)}`);
    for (const b of $('#paints').children as HTMLCollectionOf<HTMLElement>) b.ariaPressed = String(b.dataset.c === this.garage.paint);
    for (const b of $('#strip').querySelectorAll<HTMLElement>('button')) b.querySelector('u')!.textContent = this.save.cars[b.dataset.id as CarId] ? '' : lira(PRICE[b.dataset.id as CarId]);
    const show = (sel: string, on: boolean): void => { $(sel).hidden = !on; };
    show('#g-buy', tune || !own); show('#start', !tune && !!own); show('#g-tune', !tune && !!own); show('#g-back', tune || !own); $('#paints').hidden = !own;
    put('#g-back', own ? `‹ ${T.back}` : `‹ ${FLEET[this.save.car].name}`); $('#g-back').onclick = () => (own ? this.open('home') : this.pick(this.save.car));
    const buy = $('#g-buy');
    if (tune) {
      const level = own!.tune[this.part], cost = partPrice(id, level), full = level >= MAX_LEVEL;
      this.bars(now, full ? undefined : tuned(e.spec, { ...own!.tune, [this.part]: level + 1 }));
      put('#g-note', `${say(PART_NAME[this.part])} · ${T.level(level)}${!full && cost > this.save.money ? ` · ${T.short(lira(cost - this.save.money))}` : ''}`);
      buy.textContent = full ? T.maxed : T.upgrade(lira(cost)); buy.ariaDisabled = String(full || cost > this.save.money); this.parts();
    } else {
      this.bars(now); buy.textContent = T.buy(lira(price)); buy.ariaDisabled = String(!own && price > this.save.money);
      put('#g-note', !own && price > this.save.money ? T.short(lira(price - this.save.money)) : '');
    }
  }
  private parts(): void {
    const id = this.garage.car, tune = this.save.cars[id]?.tune ?? newTune(), row = $('#parts'), at = row.scrollLeft;
    row.replaceChildren(...PARTS.map(p => { const b = el('button', `<span>${say(PART_NAME[p])}</span><small><s>${Array.from({ length: MAX_LEVEL }, (_, i) => `<i class="${i < tune[p] ? 'on' : ''}"></i>`).join('')}</s>${tune[p] < MAX_LEVEL ? lira(partPrice(id, tune[p])) : 'MAX'}</small>`, 'card'); b.dataset.part = p; b.ariaPressed = String(p === this.part); b.onclick = () => { this.part = p; this.panel(); }; return b; }));
    row.scrollLeft = at;
  }
  private upgrade(): void {
    if (buyPart(this.save, this.part, this.garage.car)) return; // the note already says why
    this.commit(); this.sound.shot('countdown_go', 0.5); this.panel();
  }
  private async buy(): Promise<void> {
    const id = this.garage.car, price = PRICE[id]; if (this.save.cars[id] || price > this.save.money) return;
    if (!(await this.ask(T.ask(FLEET[id].name, lira(price)), T.left(lira(this.save.money - price)), T.yes)) || buyCar(this.save, id)) return;
    this.commit(); this.panel(); this.garage.swingIn(); this.sound.shot('countdown_go', 0.9);
    put('#u-name', FLEET[id].name); $('#unlock').hidden = false; this.unlockTimer = window.setTimeout(() => this.closeUnlock(), 4000);
  }
  private closeUnlock(): void { clearTimeout(this.unlockTimer); $('#unlock').hidden = true; }
  /** A yes-or-no question; closing it any other way is a no. */
  private ask(text: string, sub: string, yes: string): Promise<boolean> {
    const d = $<HTMLDialogElement>('#d-ask'); put('#ask-text', text); put('#ask-sub', sub); put('#ask-yes', yes); d.returnValue = '';
    $('#ask-yes').onclick = () => d.close('yes'); $('#ask-no').onclick = () => d.close(); d.showModal();
    return new Promise(done => d.addEventListener('close', () => done(d.returnValue === 'yes'), { once: true }));
  }

  // ---------- race selection
  private nextEvent(): RaceEvent { return EVENTS.find(e => isOpen(this.save, e) && !this.save.stars[e.id]) ?? EVENTS.filter(e => isOpen(this.save, e)).pop()!; }
  private races(): void {
    const s = this.save, next = this.nextEvent();
    $('#r-power').innerHTML = `${T.yours} <b>${rating(spec(s))}</b>`;
    $('#r-chapters').replaceChildren(...CHAPTERS.map((c, i) => { const b = el('button', say(c)); b.role = 'tab'; b.ariaSelected = String(i === this.chapter); b.onclick = () => { this.chapter = i; this.races(); }; return b; }));
    $('#r-list').replaceChildren(this.today(), ...EVENTS.filter(e => e.chapter === this.chapter).map((e, i) => {
      const lock = lockReason(s, e), best = s.best[e.id], score = s.score[e.id], place = s.place[e.id];
      const why = lock && [lock.after && T.after(say(lock.after.name)), lock.stars && T.needStars(lock.stars)].filter(Boolean).join(' · ');
      const was = e.mode === 'drift' ? score && num(score) : best && clock(best);
      const info = why || `${this.rule(e)}<br>${say(PLACES[e.place].name)}, ${T[e.time]} · ${e.mode === 'chase' ? T.seconds(CHASE_TIME) : T.laps(e.laps)} · <u>${[T.easy, T.even, T.hard, T.brutal][difficulty(s, e)]}</u>${e.mode === 'time' || e.mode === 'drift' || e.mode === 'chase' ? '' : ` · ${T.rivals} ${rating(rivalSpec('kagero', e))}`}${was ? ` · ${T.best} ${place ? `${ordinal(place)} ` : ''}${was}` : ''}`;
      return this.row(e, String(e.chapter * 5 + i + 1), info, `${lira(e.purse[0])}<small>${stars(s.stars[e.id] ?? 0)}</small>`, !!lock, e === next);
    }));
    $('#r-list .next')?.scrollIntoView({ block: 'nearest' });
  }
  private row(e: RaceEvent, tag: string, info: string, side: string, locked: boolean, next: boolean): HTMLLIElement {
    const b = el('button', `<i>${tag}</i><b>${say(e.name)} <q>${T.mode[e.mode]}</q></b><span>${info}</span><em>${side}</em>`, `ev${next ? ' next' : ''}`);
    b.dataset.id = e.id; b.ariaDisabled = String(locked); b.onclick = () => { if (!locked) void this.begin(e); }; const li = el('li'); li.append(b); return li;
  }
  /** One line on what to do. */
  private rule(e: RaceEvent): string {
    if (e.mode === 'duel') return T.rule.duel(rivalNames(e)[0]);
    if (e.mode === 'time') return T.rule.time(clock(targetsOf(e, this.save.miss[e.id])[2]));
    if (e.mode === 'drift') return T.rule.drift(num(targetsOf(e, this.save.miss[e.id])[2]));
    return T.rule[e.mode];
  }
  private today(): HTMLLIElement {
    const day = dayKey(), e = daily(day), done = dailyDone(this.save, day), streak = this.save.daily?.streak;
    const info = `${this.rule(e)}<br>${say(PLACES[e.place].name)}, ${T[e.time]} · ${T.lent(FLEET[e.car!].name)} · ${done ? T.taken : T.clear}${streak ? ` · ${T.streak(streak)}` : ''}`;
    const li = this.row(e, '★', info, done ? '✓' : lira(e.purse[0]), false, false); li.firstElementChild!.classList.add('today'); return li;
  }
  /** The very first race is preceded by one short word on the controls. */
  private async begin(e: RaceEvent): Promise<void> {
    if (!settings.seen) { const d = $<HTMLDialogElement>('#d-how'); d.returnValue = ''; d.showModal(); $('#how-go').onclick = () => d.close('go'); if (!(await new Promise(done => d.addEventListener('close', () => done(d.returnValue === 'go'), { once: true })))) return; settings.seen = true; keep(); }
    this.go(e);
  }

  // ---------- results
  /** Pays out the moment the line is crossed, so nothing is lost if the game is closed on the result screen. */
  finish(e: RaceEvent, race: Race, wallHits: number): void {
    const s = this.save, open = EVENTS.filter(x => isOpen(s, x)), had = s.money, place = race.result, time = race.player.done, score = race.drift.score, today = !!e.car;
    const out = today ? { money: settleDaily(s, e.id.slice(6), place).money, stars: 0, newStars: 0, record: false } : settle(s, e, place, race.police ? 0 : time, wallHits, score); this.raced = e; this.commit();
    // Your best time trial run becomes the ghost to beat
    if (e.mode === 'time' && !today && out.record) writeGhost(store, e.id, race.record);
    const news = [
      ...this.decided(e, race),
      ...EVENTS.filter(x => isOpen(s, x) && !open.includes(x)).map(x => T.newRace(say(x.name))),
      ...READY().filter(c => !s.cars[c.id] && PRICE[c.id] <= s.money && PRICE[c.id] > had).map(c => T.newCar(c.name)),
      ...(out.record ? [e.mode === 'drift' ? T.newScore(num(score)) : `${T.record}: ${clock(time)}`] : []),
    ].map(t => `<li>${t}</li>`);
    if (!out.record && time && e.mode !== 'time' && !race.police) news.push(`<li class="dim">${T.time}: ${clock(time)}</li>`); if (!today && (s.stars[e.id] ?? 0) < 3) news.push(`<li class="dim">${T.clean(e.clean)}</li>`);
    const title = race.police ? (place > 3 ? T.busted : T.escaped) : place === 1 ? T.won : race.player.out ? T.out : e.mode === 'duel' ? T.lost : race.cars.length === 1 && place > 3 ? T.missed : T.finished(place);
    put('#f-title', title); $('#s-result').classList.toggle('won', place === 1); put('#f-event', `${say(e.name)} · ${T.mode[e.mode]}`); put('#f-money', `+${lira(out.money)}`);
    $('#f-stars').innerHTML = today ? `<span>${s.daily ? T.streak(s.daily.streak) : ''}${dailyDone(s, dayKey()) && !out.money ? ` · ${T.taken}` : ''}</span>` : `${stars(out.stars)}<span>${T.starsWon(out.newStars)}</span>`; $('#f-news').innerHTML = news.join('');
    const next = today ? undefined : EVENTS[EVENTS.indexOf(e) + 1]; $('#f-next').hidden = !next || !isOpen(s, next);
  }
  /** What settled it: time or score against the targets, who was knocked out, how the duel went. */
  private decided(e: RaceEvent, race: Race): string[] {
    const t = race.targets, me = race.player, list = (show: (v: number) => string): string => t.map((v, i) => `${'★'.repeat(3 - i)} ${show(v)}`).join(' · ');
    if (race.police) return [T.peak(Math.round(race.police.peak * 100))];
    if (e.mode === 'time') return [`${T.time}: ${clock(me.done)}`, `${T.target}: ${list(clock)}`];
    if (e.mode === 'drift') return [T.score(num(race.drift.score)), `${T.target}: ${list(num)}`];
    if (e.mode === 'knockout') return race.fallen.map((c, i) => T.fell(i + 1, c === me ? T.you : race.names[race.cars.indexOf(c)]));
    if (e.mode === 'duel') { const o = race.cars[0]; return [race.result === 1 ? T.wonDuel(race.names[0]) : T.gapDuel(race.names[0], num(me.done - o.done, 1))]; }
    return [];
  }

  // ---------- settings
  applySound(): void { this.sound.setMuted(!settings.sound); $('#mute').classList.toggle('off', !settings.sound); }
  toggleSound(): void { settings.sound = !settings.sound; keep(); this.applySound(); }
  private options(): void {
    const row = (name: string, choices: [label: string, on: boolean, pick: () => void][]): HTMLElement => { const d = el('div', `<span>${name}</span>`), seg = el('span', '', 'seg'); for (const [label, on, pick] of choices) { const b = el('button', label, 'line'); b.ariaPressed = String(on); if (label === 'English') b.lang = 'en'; b.onclick = () => { if (!on) { pick(); this.options(); } }; seg.append(b); } d.append(seg); return d; };
    const flip = (name: string, on: boolean, f: () => void): HTMLElement => row(name, [[T.on, on, f], [T.off, !on, f]]);
    const lang = (l: 'tr' | 'en') => (): void => { settings.lang = l; keep(); location.reload(); };
    $('#set-rows').replaceChildren(flip(T.sound, settings.sound, () => this.toggleSound()), flip(T.music, settings.music, () => { settings.music = !settings.music; keep(); }), row(T.lang, [['Türkçe', TR, lang('tr')], ['English', !TR, lang('en')]]));
  }
}
