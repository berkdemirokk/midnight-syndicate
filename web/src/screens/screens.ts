/** Everything around the car: home panel, buying, tuning, race selection, results, settings. Rules live in career.ts. */
import './screens.css';
import { TASKS, countTasks, tasksFor, today as todayTasks, type TaskId } from '../tasks';
import { sharePhoto } from '../photo';
import { sendSave } from '../cloud';
import { maybeAsk } from '../review';
import { distance, kmh, speedUnit } from '../units';
import { canSend, mark, share, sharing } from '../measure';
import { LINKS, shown } from '../links';
import type { Sound } from '../audio';
import type { CueName } from '../audio/cues';
import { FLEET, READY, type CarId } from '../car/fleet';
import { paintsOf } from '../iap';
import { Shop, ownedPacks } from './shop';
import { CHAPTERS, EVENTS, NEON_COLORS, POOL_WEEK, settleOnline, WEEKLY_PRIZE, isWeekly, seeWeek, settleWeekly, weekEnds, weekKey, weekly, weeklyBonus, weeksInRow, weekStreak, freePay, seasonOf, settleFree, MAX_LEVEL, PARTS, PART_NAME, PRICE, SAVE_KEY, buyCar, buyLook, buyPart, daily, dailyDone, dayKey, difficulty, eased, isOpen, isSolo, loadSave, lockReason, award, dailyPrize, nextStreak, onRoad, SEASONS, newTune, partPrice, rating, rivalNames, rivalSpec, settle, settleDaily, spec, starCount, targetsOf, tuned, lookCost, withLook, plateText, LOOK_MAX, RIM_COLORS, STRIPE_COLORS, type Look, type LookKey, type Part, type RaceEvent } from '../career';
import { $, q, test, touch } from '../ctx';
import { LANG, say } from '../lang';
import { LANGS, type Lang } from '../lang/pick';
import { MORE, PAINTS } from './paints';
import type { Garage } from '../garage';
import { compare } from '../garage/compare';
import { layout } from '../input';
import { stats, type Stats } from '../garage/stats';
import { PLACES } from '../race/place';
import { CHASE_TIME } from '../race/police';
import { writeGhost } from '../race/modes';
import { standings, type Standing } from '../race/standings';
import type { Race, Spec } from '../race/sim';
import { keep, settings, store } from './settings';
import { T, clock, lira, num, ordinal } from './text';
import { Menu, weather } from '../menu';
import { postTime, postWeekly, ranked, type Session } from '../net';
import { arrive, edge, show } from './motion';

/** Roads that are a city of their own; the others are quarters of Istanbul. */
const CITIES = ['tokyo', 'napoli', 'como', 'roma', 'osaka', 'kyoto', 'izmir', 'ankara'];
type Cat = keyof typeof T.cats;
const CATS = Object.keys(T.cats) as Cat[];
/** Where the car turns to show each choice; 0 is the resting three-quarter view. */
const AIM: Partial<Record<Cat, number>> = { rim: -0.55, rimColor: -0.55, wing: 4.4, plate: 3.75, tint: -0.4 };
const aim = (c: Cat): number => AIM[c] ?? 0;
const put = (id: string, text: string): void => { $(id).textContent = text; };
const stars = (n: number): string => '★'.repeat(n) + '☆'.repeat(3 - n);
/** The stars of a result: those held before stand lit, the new ones land in their empty places one by one. */
const won = (n: number, fresh: number): string => Array.from({ length: 3 }, (_, i) => (i < n - fresh ? '★' : i < n ? `<b class="s"><u>☆</u><i style="--i:${i - n + fresh}">★</i></b>` : '☆')).join('');
const el = <K extends keyof HTMLElementTagNameMap>(tag: K, html = '', cls = ''): HTMLElementTagNameMap[K] => { const e = document.createElement(tag); e.innerHTML = html; e.className = cls; return e; };
type Row = [name: string, value: (s: Stats) => number, digits: number, unit: string, lowIsGood: boolean];
// Review runs fake the notch and home-bar insets: ?auto&insets=top,right,bottom,left in points (index.html reads them as --st --sr --sb --sl)
if (test && q.has('insets')) { const [t = 0, r = 0, b = 0, l = 0] = q.get('insets')!.split(',').map(Number); for (const [k, v] of [['--st', t], ['--sr', r], ['--sb', b], ['--sl', l]] as const) document.documentElement.style.setProperty(k, `${v}px`); }
const ROWS: Row[] = [[T.top, s => kmh(s.top), 0, speedUnit(), false], [T.sprint, s => s.sprint, 1, T.s, true], [T.grip, s => s.grip, 2, 'g', false], [T.brake, s => s.brake, 0, 'm', true]];

export type View = 'menu' | 'home' | 'tune' | 'style' | 'races';
/** The privacy policy and support pages, as plain links; one whose address is not set is left out. */
const links = (): HTMLElement[] => { const out = ([[T.privacy, LINKS.privacy], [T.support, LINKS.support]] as const).filter(([, u]) => shown(u)).map(([name, u]) => { const a = document.createElement('a'); a.href = u; a.target = '_blank'; a.rel = 'noopener'; a.textContent = name; return a; }); if (!out.length) return []; const d = document.createElement('div'); d.className = 'set-links'; d.append(...out); return [d]; };

export class Screens {
  readonly save = loadSave(store);
  private screen: View = 'menu'; private racesFrom: View = 'menu'; private readonly menu: Menu; private cat: Cat = 'paint'; private tried?: { key: LookKey; value: number | string }; /** what the car wore when the styling tab was opened, for undo */ private before?: { paint: string; look?: Look }; private part: Part = 'engine'; private chapter = 0; private raced?: RaceEvent; /** beaten with money for a part in hand: the result leads to the workshop */ private short = false; /** when the first race's controls card came up */ private cardAt = 0; private unlockTimer = 0; /** sounds and the prize count of the result, started when it shows */ private cues: [CueName, number][] = []; private prize = 0; /** refreshes the finishing order while the others come in */ private tableTimer?: ReturnType<typeof setInterval>;
  constructor(private readonly garage: Garage, private readonly sound: Sound, private readonly go: (e: RaceEvent, net?: Session) => void, toMenu: (to?: 'tune') => void) {
    edge($('#f-news')); edge($('#r-list')); edge($('#h-list'), 'x'); edge($('#set-scroll'));
    garage.car = this.save.car; garage.paint = this.save.cars[this.save.car]!.paint; garage.look = this.save.cars[this.save.car]!.look; garage.onpick = id => this.pick(id);
    for (const [id, text] of Object.entries({ '#g-place': T.place, '#g-fleet b': T.fleet, '#g-fleet span': T.n(READY().length), '#start': T.race, '#g-tune': T.tune, '#g-back': `‹ ${T.back}`, '#f-back': T.menu, '#g-menu': `‹ ${T.menu}`, '#f-retry': T.retry, '#f-next': T.next, '#d-settings h2': T.settings, '#credits summary': T.credits, '#set-reset': T.reset, '#set-close': T.close, '#ask-no': T.no, '#lh-text h2': T.howTitle, '#lh-drive': touch ? T.howTouch : T.howKeys, '#lh-drift': T.howDrift, '#lh-steer b': T.howSteer, '#lh-pedal b': T.howPedal, '#u-text': T.joined, '#d-pause h2': T.paused, '#p-go': T.resume, '#p-again': T.restart, '#p-quit': T.quitMenu, '#u-tap': T.tap })) put(id, text);
    $('#g-gear').ariaLabel = T.settings; $('#gup').ariaLabel = T.gearUp; $('#gdn').ariaLabel = T.gearDown; $('#g-photo').ariaLabel = T.photo; $('#f-photo').ariaLabel = T.photo;
    // A photo of the car as it stands (the buttons are not in it), and of the race behind the result
    $('#g-photo').onclick = () => void this.photo($('#g-photo'), FLEET[this.save.car].name); $('#f-photo').onclick = () => void this.photo($('#f-photo'), this.raced ? `${say(this.raced.name)} · ${say(PLACES[this.raced.place].name)}` : ''); $('#pause').ariaLabel = T.pause; $('#mute').ariaLabel = T.sound; for (const [id, name] of [['#left', T.padL], ['#right', T.padR], ['#brake', T.padB]]) $(id).ariaLabel = name; $('#w-money').title = T.money; $('#w-stars').title = T.stars;
    this.paints(); this.tabs(); addEventListener('se:result', () => this.reveal());
    $('#start').onclick = () => this.open('races'); $('#g-menu').onclick = () => this.open('menu'); $('#g-tune').onclick = () => this.open('tune'); $('#g-back').onclick = () => this.open('home'); put('#g-undo', T.undo); $('#g-undo').onclick = () => this.undo(); $('#r-back').onclick = () => this.open(this.racesFrom); $('#g-buy').onclick = () => void (this.screen === 'tune' ? this.upgrade() : this.screen === 'style' ? this.keepLook() : this.buy());
    $('#f-back').onclick = () => toMenu(); $('#f-retry').onclick = () => (this.raced!.id === 'online' ? this.menu.lobby.rematch() : void this.begin(isWeekly(this.raced!) ? weekly(weekKey()) : this.raced!.car ? daily(dayKey()) : EVENTS.find(x => x.id === this.raced!.id) ?? this.raced!)); $('#f-next').onclick = () => (this.short ? toMenu('tune') : void this.begin(EVENTS[EVENTS.findIndex(x => x.id === this.raced!.id) + 1]));
    // Retrying yesterday's daily after midnight races today's; last week's trial after Monday 00:00 UTC races this week's
    $('#g-gear').onclick = () => this.settingsDialog(); $('#set-close').onclick = () => $<HTMLDialogElement>('#d-settings').close();
    $('#set-reset').onclick = () => void this.ask(T.reset, T.resetAsk, T.resetYes).then(yes => { if (!yes) return; for (const k of [SAVE_KEY, 'se.car', 'se.paint', ...EVENTS.map(e => `se.ghost.${e.id}`)]) store.removeItem(k); location.reload(); });
    $('#unlock').onclick = () => this.closeUnlock();
    this.menu = new Menu(this, garage);
    new Shop(() => this.save, bought => { this.commit(); if (bought) { this.sound.ui('unlock'); mark('buy'); } if (document.body.dataset.mode === 'garage') { if (this.screen === 'menu') this.wallet(); else this.panel(); } }); $('#r-chapters').className = 'seg';
    const seasons = el('div', '', 'seg'); seasons.id = 'r-season'; seasons.role = 'group'; seasons.ariaLabel = T.season;
    SEASONS.forEach((n, i) => { const b = el('button', `<span>${say(n)}</span><small></small>`); b.onclick = () => { const next = this.nextEvent(); this.chapter = i === seasonOf(next) ? next.chapter : i * 4; this.races(); }; seasons.append(b); });
    edge(seasons, 'x'); $('#r-chapters').before(seasons);
    const stars3 = el('p', T.starRule(EVENTS[0].clean)); stars3.id = 'r-rule'; $('#s-races h2').replaceWith(stars3); // the same for every race, so it is said once
    this.applySound(); this.open('menu');
  }

  settingsDialog(): void { this.options(); show($<HTMLDialogElement>('#d-settings')); }
  private commit(): void { const t = JSON.stringify(this.save); store.setItem(SAVE_KEY, t); sendSave(t); }
  private owned(): boolean { return !!this.save.cars[this.garage.car]; }

  /** Back to the home screen (or another one). The car on show goes back to the one you drive when you tune or leave. */
  open(screen: View = 'menu'): void {
    if (screen === 'races' && this.screen !== 'races') this.racesFrom = this.screen;
    if (screen === 'style' && this.screen !== 'style') { const o = this.save.cars[this.garage.car]; this.before = o && { paint: o.paint, look: o.look }; }
    // What was only tried on comes off
    this.tried = undefined; this.garage.setLook(this.save.cars[this.garage.car]?.look); this.garage.aim(screen === 'style' ? aim(this.cat) : (screen === 'home' || screen === 'menu') && this.screen === 'style' ? 0 : undefined);
    this.screen = screen; $('#garage').dataset.screen = screen; this.garage.drama = screen === 'menu' && !matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (screen !== 'home' && !this.owned()) this.pick(this.save.car);
    if (screen === 'menu') { this.wallet(); this.menu.render(); } else if (screen === 'races') { this.chapter = this.nextEvent().chapter; this.races(); } else this.panel();
    for (const sel of screen === 'menu' ? ['#s-menu'] : screen === 'races' ? ['#s-races'] : ['#g-car', '#g-bottom']) arrive($(sel));
    put('#r-back', `‹ ${this.racesFrom === 'menu' ? T.menu : T.back}`); this.frameCar(); requestAnimationFrame(() => { this.garage.reveal(false); });
  }
  /** On a wide screen the panel stands on the right, so the car moves left to stay in view. */
  frameCar(): void { const panel = this.screen === 'races' ? '#s-races' : this.screen === 'menu' ? '#m-feature' : '#g-car'; // the menu's cards stand on the left, so there the car goes right
    this.garage.shift(panel && innerWidth > innerHeight ? ($(panel).offsetWidth / 2) * (this.screen === 'menu' ? -0.8 : 1) : 0); }
  private wallet(): void {
    const n = starCount(this.save); put('#w-money', lira(this.save.money)); put('#w-stars', `${n}/${EVENTS.length * 3}`); put('#w-level', T.levelShort(1 + Math.floor(n / 5))); // a level for every five stars
  }

  private pick(id: CarId): void {
    const own = this.save.cars[id]; if (own) { this.save.car = id; this.commit(); }
    this.garage.look = own?.look; this.garage.setPaint(own?.paint ?? FLEET[id].paint); void this.garage.select(id).then(() => this.panel()); this.panel();
  }

  // ---------- styling
  private tabs(): void {
    const t = el('div', '', 'seg'); t.id = 'g-tabs'; t.role = 'tablist';
    for (const [screen, name] of [['tune', T.perf], ['style', T.style]] as const) { const b = el('button', name); b.dataset.tab = screen; b.role = 'tab'; b.onclick = () => { if (this.screen !== screen) this.open(screen); }; t.append(b); }
    $('#g-note').before(t);
    const look = el('div'); look.id = 'look'; const cats = el('div'), opts = el('div'); cats.id = 'l-cats'; opts.id = 'l-opts';
    for (const c of CATS) { const b = el('button', T.cats[c]); b.dataset.cat = c; b.onclick = () => this.choose(c); cats.append(b); }
    look.append(cats, opts); $('#g-bottom').append(look);
  }
  private choose(c: Cat): void { this.cat = c; this.tried = undefined; this.garage.setLook(this.save.cars[this.garage.car]?.look); this.garage.aim(aim(c)); $('#l-opts').scrollLeft = 0; this.panel(); }
  /** A tap puts it on at once. Free and owned choices are kept straight away, the others wait for the buy button. */
  private tryOn(key: LookKey, value: number | string | undefined): void {
    const id = this.garage.car, own = this.save.cars[id]!;
    if (value === undefined || !lookCost(own.look, key, value)) { buyLook(this.save, key, value, id); this.commit(); this.tried = undefined; this.garage.setLook(own.look); }
    else { this.tried = { key, value }; this.garage.setLook(withLook(own.look, key, value)); }
    this.panel();
  }
  private keepLook(): void {
    const t = this.tried; if (!t || buyLook(this.save, t.key, t.value, this.garage.car)) return;
    this.tried = undefined; this.commit(); this.garage.setLook(this.save.cars[this.garage.car]!.look); this.sound.ui('buy'); this.panel();
  }
  /** Back to what the car wore on the way in. What was bought stays bought. */
  private undo(): void {
    const own = this.save.cars[this.garage.car], b = this.before; if (!own || !b) return;
    own.paint = b.paint; own.look = own.look?.had ? { ...b.look, had: own.look.had } : b.look; this.tried = undefined; this.commit();
    this.garage.setPaint(own.paint); this.garage.setLook(own.look); $('#l-opts').dataset.cat = ''; this.panel();
  }
  private worn(look: Look, paint: string): void {
    const dot = (hex: string): string => `<i style="--c:${hex}"></i>`, p = [...MORE, ...paintsOf(ownedPacks())].find(c => c[0] === paint);
    const value: Partial<Record<Cat, string>> = { paint: dot(paint) + (p ? say({ tr: p[1], en: p[2] }) : T.factory), finish: T.finishes[look.finish ?? 0], rim: T.rims[look.rim ?? 0], rimColor: look.rimColor ? `${dot(look.rimColor)}${RIM_COLORS.indexOf(look.rimColor) + 1}` : T.factory,
      wing: T.wings[look.wing ?? 0], stripe: (look.stripe ? dot(look.stripeColor ?? STRIPE_COLORS[0]) : '') + T.stripes[look.stripe ?? 0], tint: T.tints[look.tint ?? 0], neon: (look.neon ? dot(NEON_COLORS[look.neon - 1]) : '') + T.neons[look.neon ?? 0], plate: look.plate ?? T.factory }; // every one is from our own lists or passed plateText
    $('#g-look').innerHTML = CATS.filter(c => c !== 'stripeColor').map(c => `<div class="${c === this.cat || (c === 'stripe' && this.cat === 'stripeColor') ? 'on' : ''}"><dt>${T.cats[c]}</dt><dd>${value[c]}</dd></div>`).join('');
  }
  private looks(): void {
    const own = this.save.cars[this.garage.car]!, look: Look = this.tried ? withLook(own.look, this.tried.key, this.tried.value) : own.look ?? {}, c = this.cat, row = $('#l-opts'), at = row.scrollLeft;
    this.worn(look, own.paint);
    const b0 = this.before, plain = (l?: Look): string => JSON.stringify({ ...l, had: undefined }, Object.keys(LOOK_MAX).concat('rimColor', 'stripeColor', 'plate'));
    $('#g-undo').hidden = !this.tried && (!b0 || (b0.paint === own.paint && plain(b0.look) === plain(own.look)));
    for (const b of $('#l-cats').children as HTMLCollectionOf<HTMLElement>) b.ariaPressed = String(b.dataset.cat === c);
    const chip = (on: boolean, name: string, html: string, pick: () => void, cls = 'opt'): HTMLElement => { const b = el('button', html, cls); b.ariaPressed = String(on); b.ariaLabel = name; b.dataset.opt = name; b.onclick = pick; return b; };
    const swatch = (hex: string, name: string, on: boolean, pick: () => void): HTMLElement => { const b = chip(on, name, '', pick, 'sw'); b.style.setProperty('--c', hex); return b; };
    const priced = (key: LookKey, value: number | string | undefined, name: string): string => { const cost = lookCost(own.look, key, value); return `${name}<small>${cost ? lira(cost) : value === undefined ? '' : T.owned}</small>`; };
    let out: HTMLElement[];
    if (c === 'paint') out = [...paintsOf(ownedPacks()), ...MORE].map(([hex, tr, en]) => swatch(hex, say({ tr, en }), hex === own.paint, () => { own.paint = hex; this.commit(); this.garage.setPaint(hex); this.panel(); }));
    else if (c === 'rimColor') out = [chip(!look.rimColor, T.factory, T.factory, () => this.tryOn(c, undefined)), ...RIM_COLORS.map((hex, i) => swatch(hex, `${T.cats.rimColor} ${i + 1}`, look.rimColor === hex, () => this.tryOn(c, hex)))];
    else if (c === 'stripeColor') out = STRIPE_COLORS.map((hex, i) => swatch(hex, `${T.cats.stripeColor} ${i + 1}`, (look.stripeColor ?? STRIPE_COLORS[0]) === hex, () => this.tryOn(c, hex)));
    else if (c === 'plate') { if (row.dataset.cat === c) return; out = [this.plateForm(look)]; }
    else {
      const names = { finish: T.finishes, rim: T.rims, wing: T.wings, stripe: T.stripes, tint: T.tints, neon: T.neons }[c];
      out = Array.from({ length: LOOK_MAX[c] + 1 }, (_, i) => chip((look[c] ?? 0) === i, names[i], priced(c, i || undefined, names[i]), () => this.tryOn(c, i || undefined)));
    }
    row.dataset.cat = c; row.replaceChildren(...out); row.scrollLeft = at;
  }
  private plateForm(look: Look): HTMLElement {
    const f = el('form', '<b>34</b>'), [, letters = '', digits = ''] = (look.plate ?? '').split(' ');
    const box = (name: string, value: string, max: number, mode: string, drop: RegExp): HTMLInputElement => { const i = el('input'); i.value = value; i.maxLength = max; i.inputMode = mode; i.ariaLabel = name; i.placeholder = mode === 'numeric' ? '1234' : 'ABC'; i.autocomplete = 'off'; i.spellcheck = false; i.setAttribute('autocapitalize', 'characters'); i.oninput = () => { i.value = i.value.toUpperCase().replace(drop, ''); }; return i; };
    const a = box(T.letters, letters, 3, 'text', /[^A-Z]/g), b = box(T.digits, digits, 4, 'numeric', /\D/g), go = el('button', T.try, 'line'), fac = el('button', T.factory, 'line'); fac.type = 'button';
    f.onsubmit = e => { e.preventDefault(); const text = plateText(`34 ${a.value} ${b.value}`); if (text) this.tryOn('plate', text); else put('#g-note', T.badPlate); };
    fac.onclick = () => { a.value = b.value = ''; this.tryOn('plate', undefined); };
    f.append(a, b, go, fac); return f;
  }

  private paints(): void {
    const sw = $('#paints'); sw.setAttribute('aria-label', T.paint);
    for (const [c, tr, en] of PAINTS) { const b = el('button'); b.style.setProperty('--c', c); b.dataset.c = c; b.ariaLabel = say({ tr, en }); b.onclick = () => { const own = this.save.cars[this.garage.car]; this.garage.setPaint(c); if (own) { own.paint = c; this.commit(); } this.panel(); }; sw.append(b); }
  }

  // ---------- the car panel (home and tuning)
  private bars(now: Spec, next?: Spec, mine?: Spec): void {
    const a = stats(now), b = next && stats(next), y = mine && stats(mine), fleet = Object.values(FLEET).map(c => stats(c.spec)), rows = this.screen === 'tune' ? ROWS : ROWS.slice(0, 3);
    // A bar is the figure against the best stock car; differences are stretched so that they can be seen.
    const width = (v: number, [, f, , , low]: Row): number => { const best = (low ? Math.min : Math.max)(...fleet.map(f)); return Math.min(1, Math.max(0.04, 1 - (1 - (low ? best / v : v / best)) * 3)); };
    $('#g-stats').innerHTML = rows.map(row => { const [name, f, d, unit] = row, digits = b && d === 1 ? 2 : d, was = num(f(a), digits), will = b ? num(f(b), digits) : was;
      // Against the car you drive: what you would gain or give up
      const d0 = y ? Number((f(a) - f(y)).toFixed(d)) : 0, vs = d0 ? ` <b class="${(d0 < 0) === row[4] ? 'up' : 'down'}">${d0 > 0 ? '+' : '−'}${num(Math.abs(d0), d)}</b>` : '';
      return `<div><dt>${name}</dt><dd>${was}${will !== was ? ` → <b>${will}</b>` : ''} ${unit}${vs}</dd><i style="--k:${width(f(a), row).toFixed(3)};--n:${b ? width(f(b), row).toFixed(3) : 0}"></i></div>`; }).join('');
  }
  private panel(): void {
    if (this.screen === 'races' || this.screen === 'menu') return;
    const id = this.garage.car, e = FLEET[id], own = this.save.cars[id], tune = this.screen === 'tune', style = this.screen === 'style', now = own ? spec(this.save, id) : e.spec, price = PRICE[id];
    this.wallet();
    put('#g-maker', e.maker); put('#garage h1', e.name); put('#g-kind', `${say(e.kind)} · ${T.power} ${rating(now)}`);
    for (const b of $('#paints').children as HTMLCollectionOf<HTMLElement>) b.ariaPressed = String(b.dataset.c === this.garage.paint);
    for (const b of $('#strip').querySelectorAll<HTMLElement>('button')) b.querySelector('u')!.textContent = this.save.cars[b.dataset.id as CarId] ? '' : lira(PRICE[b.dataset.id as CarId]);
    const show = (sel: string, on: boolean): void => { $(sel).hidden = !on; };
    const shop = tune || style;
    show('#g-buy', tune || !own || !!this.tried); show('#start', !shop && !!own); show('#g-tune', !shop && !!own); show('#g-back', shop || !own); if (!style) show('#g-undo', false); show('#g-tabs', shop); $('#paints').hidden = !own || shop; $('#g-stats').hidden = style;
    for (const b of $('#g-tabs').children as HTMLCollectionOf<HTMLElement>) b.ariaSelected = String(b.dataset.tab === this.screen);
    put('#g-back', own ? `‹ ${T.back}` : `‹ ${FLEET[this.save.car].name}`); $('#g-back').onclick = () => (own ? this.open('home') : this.pick(this.save.car));
    const buy = $('#g-buy');
    if (style) {
      const t = this.tried, cost = t ? lookCost(own!.look, t.key, t.value) : 0;
      put('#g-note', !t ? T.pickLook : `${T.preview} · ${T.cats[t.key as Cat]}${cost > this.save.money ? ` · ${T.short(lira(cost - this.save.money))}` : ''}`);
      buy.textContent = T.buyLook(lira(cost)); buy.ariaDisabled = String(cost > this.save.money); this.looks();
    } else if (tune) {
      const level = own!.tune[this.part], cost = partPrice(id, level), full = level >= MAX_LEVEL;
      this.bars(now, full ? undefined : tuned(e.spec, { ...own!.tune, [this.part]: level + 1 }));
      put('#g-note', `${say(PART_NAME[this.part])} · ${T.level(level)}${!full && cost > this.save.money ? ` · ${T.short(lira(cost - this.save.money))}` : ''}`);
      buy.textContent = full ? T.maxed : T.upgrade(lira(cost)); buy.ariaDisabled = String(full || cost > this.save.money); this.parts();
    } else {
      const mine = own ? undefined : spec(this.save); this.bars(now, undefined, mine); buy.textContent = T.buy(lira(price)); buy.ariaDisabled = String(!own && price > this.save.money);
      let note = '';
      if (mine) {
        const v = compare(this.save, id), name = FLEET[this.save.car].name;
        note = v.today > 0 ? T.vsUp(name, v.today, v.max) : !v.today ? T.vsSame(name, v.max) : v.full > 0 ? T.vsGrows(name, -v.today, v.full) : T.vsWeak(name, -v.today);
        if (price > this.save.money) note += ` ${T.short(lira(price - this.save.money))}.`;
      }
      put('#g-note', note);
    }
  }
  private parts(): void {
    const id = this.garage.car, tune = this.save.cars[id]?.tune ?? newTune(), row = $('#parts'), at = row.scrollLeft;
    row.replaceChildren(...PARTS.map(p => { const b = el('button', `<span>${say(PART_NAME[p])}</span><small><s>${Array.from({ length: MAX_LEVEL }, (_, i) => `<i class="${i < tune[p] ? 'on' : ''}"></i>`).join('')}</s>${tune[p] < MAX_LEVEL ? lira(partPrice(id, tune[p])) : 'MAX'}</small>`, 'card'); b.dataset.part = p; b.ariaPressed = String(p === this.part); b.onclick = () => { this.part = p; this.panel(); }; return b; }));
    row.scrollLeft = at;
  }
  private upgrade(): void {
    if (buyPart(this.save, this.part, this.garage.car)) return; // the note already says why
    this.commit(); this.sound.ui('upgrade'); this.panel();
  }
  private async buy(): Promise<void> {
    const id = this.garage.car, price = PRICE[id]; if (this.save.cars[id] || price > this.save.money) return;
    if (!(await this.ask(T.ask(FLEET[id].name, lira(price)), T.left(lira(this.save.money - price)), T.yes)) || buyCar(this.save, id)) return;
    this.commit(); this.panel(); this.garage.swingIn(); this.sound.ui('unlock');
    put('#u-name', FLEET[id].name); $('#unlock').hidden = false; this.unlockTimer = window.setTimeout(() => this.closeUnlock(), 4000);
  }
  private closeUnlock(): void { clearTimeout(this.unlockTimer); $('#unlock').hidden = true; }
  /** A yes-or-no question; closing it any other way is a no. */
  private ask(text: string, sub: string, yes: string): Promise<boolean> {
    const d = $<HTMLDialogElement>('#d-ask'); put('#ask-text', text); put('#ask-sub', sub); put('#ask-yes', yes); $('#ask-yes').classList.toggle('erase', yes === T.resetYes); d.returnValue = '';
    $('#ask-yes').onclick = () => d.close('yes'); $('#ask-no').onclick = () => d.close(); show(d);
    return new Promise(done => d.addEventListener('close', () => done(d.returnValue === 'yes'), { once: true }));
  }

  // ---------- race selection
  nextEvent(): RaceEvent { return EVENTS.find(e => isOpen(this.save, e) && !this.save.stars[e.id]) ?? EVENTS.filter(e => isOpen(this.save, e)).pop()!; }
  private races(): void {
    const s = this.save, next = this.nextEvent();
    $('#r-power').innerHTML = `${T.yours} <b>${rating(spec(s))}</b>`;
    const season = Math.floor(this.chapter / 4);
    const bar = $('#r-season');
    Array.from(bar.children as HTMLCollectionOf<HTMLElement>).forEach((b, i) => {
      b.ariaPressed = String(i === season); b.lastElementChild!.textContent = `★ ${starCount(s, i)}/${3 * EVENTS.filter(e => seasonOf(e) === i).length}`;
      if (i === season) bar.scrollLeft = b.offsetLeft - bar.offsetLeft - (bar.clientWidth - b.offsetWidth) / 2; // the season in hand stays in view
    });
    // A chapter named after a city says, quietly, which country it is in
    $('#r-chapters').replaceChildren(...CHAPTERS.slice(season * 4, season * 4 + 4).map((c, at) => { const i = season * 4 + at, road = EVENTS.find(e => e.chapter === i)!.place, b = el('button', `${say(c)}${CITIES.includes(road) ? `<small>${T.countries[PLACES[road].country]}</small>` : ''}`); b.role = 'tab'; b.ariaSelected = String(i === this.chapter); b.onclick = () => { this.chapter = i; this.races(); }; return b; }));
    $('#r-list').replaceChildren(this.today(), this.week(), this.tasks(), ...EVENTS.filter(e => e.chapter === this.chapter).map((e, i) => {
      const lock = lockReason(s, e), best = s.best[e.id], score = s.score[e.id], place = s.place[e.id];
      const why = lock && [lock.after && T.after(say(lock.after.name)), lock.stars && T.needStars(lock.stars)].filter(Boolean).join(' · ');
      const was = e.mode === 'drift' ? score && num(score) : best && clock(best);
      // second line: where, how long, how hard; solo targets under it
      const info = why || `${say(PLACES[e.place].name)}, ${weather(e)} · ${e.mode === 'chase' ? T.seconds(CHASE_TIME) : T.laps(e.laps)} · <u>${[T.easy, T.even, T.hard, T.brutal][difficulty(s, e)]}</u>${e.mode === 'time' || e.mode === 'drift' || e.mode === 'chase' ? '' : ` · ${T.rivals} ${rating(onRoad(rivalSpec('kagero', e), e))}`}${e.cap ? ` · ${T.capped(e.cap)}` : ''}${was ? ` · ${T.best} ${place && !isSolo(e.mode) ? `${ordinal(place)} ` : ''}${was}` : ''}${isSolo(e.mode) ? `<br>${this.goals(e)}` : ''}`;
      return this.row(e, String((e.chapter % 4) * 5 + i + 1), info, `${lira(e.purse[0])}<small>${stars(s.stars[e.id] ?? 0)}</small>`, !!lock, e === next);
    }));
    $('#r-list .next')?.scrollIntoView({ block: 'nearest' });
  }
  private row(e: RaceEvent, tag: string, info: string, side: string, locked: boolean, next: boolean): HTMLLIElement {
    // What the kind of race asks is told on the next row and on the one in focus (screens.css, .why); the row in turn carries the start button's look
    const b = el('button', `<i>${tag}</i><div><b>${say(e.name)} <q>${T.mode[e.mode]}</q></b>${locked ? '' : `<span class="why">${this.rule(e)}</span>`}<span>${info}</span></div><em>${side}${next ? `<s>${T.go}</s>` : ''}</em>`, `ev${next ? ' next' : ''}`);
    b.dataset.id = e.id; b.ariaDisabled = String(locked); b.onclick = () => { if (!locked) void this.begin(e); }; const li = el('li'); li.append(b); return li;
  }
  /** One line on what to do. */
  private rule(e: RaceEvent): string {
    if (e.mode === 'duel') return T.rule.duel(rivalNames(e)[0]);
    return T.rule[e.mode];
  }
  /** The three targets of a solo run. */
  private goals(e: RaceEvent): string {
    const show = e.mode === 'drift' ? num : clock;
    return targetsOf(e, this.save.miss[e.id]).map((v, i) => `${'★'.repeat(3 - i)} ${show(v)}`).reverse().join(' · ');
  }
  private async photo(b: HTMLElement, line: string): Promise<void> {
    if (b.ariaBusy === 'true') return; b.ariaBusy = 'true'; this.sound.ui('tap'); try { await sharePhoto(line); } finally { b.ariaBusy = 'false'; }
  }
  /** A finished task on the result screen. */
  private jobDone(j: { id: TaskId; pay: number }): string { return `${T.taskDone(T.task[j.id](TASKS[j.id].need))} · +${lira(j.pay)}`; }
  /** Today's three tasks under the day's and week's races: not a race, so not a button. */
  private tasks(): HTMLLIElement {
    const day = dayKey(), t = todayTasks(this.save, day), ids = tasksFor(day), left = ids.reduce((a, id, i) => a + (t.paid[i] ? 0 : TASKS[id].pay), 0);
    const line = ids.map((id, i) => `<span class="job${t.paid[i] ? ' done' : ''}">${T.task[id](TASKS[id].need)} · ${t.paid[i] ? '✓' : `${t.got[i]}/${TASKS[id].need}`}</span>`).join('');
    const box = el('div', `<i>☰</i><div><b>${T.tasks}</b><span class="why">${T.taskRule}</span>${line}</div><em>${left ? lira(left) : '✓'}</em>`, 'tasks'); // not .ev: it is no race to start box.setAttribute('role', 'group');
    const li = el('li'); li.append(box); return li;
  }
  private today(): HTMLLIElement {
    const day = dayKey(), e = daily(day), done = dailyDone(this.save, day), streak = this.save.daily?.streak;
    const info = `${say(PLACES[e.place].name)}, ${weather(e)} · ${T.lent(FLEET[e.car!].name)} · ${done ? T.taken : T.clear}${streak ? ` · ${T.streak(streak)}` : ''}`;
    const li = this.row(e, '★', info, done ? '✓' : lira(dailyPrize(nextStreak(this.save, day))), false, false); li.firstElementChild!.classList.add('today'); return li;
  }
  /** This week's trial: the road, the lent car, how long it has left and what the next tier pays. */
  private week(): HTMLLIElement {
    const wk = weekKey(), e = weekly(wk), s = this.save; seeWeek(s, wk);
    const w = s.weekly?.week === wk ? s.weekly : undefined, tier = w?.tier ?? 0, left = Math.max(0, weekEnds().getTime() - Date.now()), d = Math.floor(left / 864e5), h = Math.floor((left % 864e5) / 36e5), row = weeksInRow(s, wk);
    const next = tier < 3 ? Math.round(((WEEKLY_PRIZE[tier + 1] - WEEKLY_PRIZE[tier]) * weeklyBonus(weekStreak(s, wk))) / 10) * 10 : 0;
    const info = `${say(PLACES[e.place].name)}, ${weather(e)} · ${T.lent(FLEET[e.car!].name)} · ${T.weekLeft(d, h)}${w?.best ? ` · ${T.weekBest(clock(w.best))}` : ''}${row ? ` · ${T.weekRow(row)}` : ''}<br>${this.goals(e)}`;
    const li = this.row(e, '◆', info, tier >= 3 ? '✓' : lira(next), false, false); li.querySelector('.why')!.textContent = T.weekRule; li.firstElementChild!.classList.add('today', 'week'); return li;
  }
  /** The first race shows the controls on its loading screen, where the buttons will be, instead of stopping for them. */
  async begin(e: RaceEvent, net?: Session): Promise<void> {
    const first = !settings.seen; if (first) { settings.seen = true; keep(); } $('#loading').classList.toggle('how', first); this.cardAt = first ? performance.now() : 0;
    this.go(eased(e, this.save.miss[e.id]), net);
  }

  /** The race waits until the controls card has been up long enough to read, or a tap says it was. */
  read(): Promise<void> {
    const left = this.cardAt ? 6500 - (performance.now() - this.cardAt) : 0; this.cardAt = 0; if (left <= 0) return Promise.resolve();
    $('#load').textContent = `${T.go} ›`; return new Promise(done => { const end = (): void => { clearTimeout(timer); removeEventListener('pointerdown', end); removeEventListener('keydown', end); done(); }, timer = setTimeout(end, left); addEventListener('pointerdown', end); addEventListener('keydown', end); });
  }

  // ---------- results
  /** The result has just come up: its sounds on their beats and the prize counted up from nothing. */
  private reveal(): void {
    for (const [name, at] of this.cues) this.sound.ui(name, at); this.cues = [];
    const to = this.prize, e = $('#f-money'); if (!to || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const t0 = performance.now(), tick = (now: number): void => { const k = Math.min(1, (now - t0 - 250) / 750); if (document.body.dataset.mode !== 'done') return void (e.textContent = `+${lira(to)}`);
      e.textContent = `+${lira(k <= 0 ? 0 : Math.round((to * (1 - (1 - k) ** 3)) / 10) * 10)}`; if (k < 1) requestAnimationFrame(tick); else e.textContent = `+${lira(to)}`; };
    requestAnimationFrame(tick);
  }
  /** Pays out the moment the line is crossed, so nothing is lost if the game is closed on the result screen. */
  finish(e: RaceEvent, race: Race, wallHits: number): void {
    const s = this.save, open = EVENTS.filter(x => isOpen(s, x)), had = s.money, place = race.result, time = race.player.done, score = race.drift.score, today = !!e.car;
    mark('finish', { e: e.id, pos: place, mode: e.mode });
    // A quick or online race is for its own sake: nothing is paid and nothing is written
    $('#f-table').replaceChildren(); put('#f-retry', T.retry); this.cues = []; this.prize = 0;
    if (e.mode === 'free') return this.roamed(e, race);
    if (e.id === 'quick' || e.id === 'online') return this.friendly(e, race);
    if (isWeekly(e)) return this.weekResult(e, race, wallHits);
    if (ranked(e, true)) postTime(e.place, time);
    const out = today ? { money: settleDaily(s, e.id.slice(6), place).money, stars: 0, newStars: 0, record: false } : settle(s, e, place, race.police ? 0 : time, wallHits, score); this.raced = e;
    const k = race.skills, lapAtLine = !!time && !k.rubbed, feat = { place, mode: e.mode, wallHits, cleanLap: k.cleanLap || lapAtLine, near: k.tally.near, wreck: k.tally.wreck, launch: k.tally.launch > 0, score, peak: race.police?.peak ?? 1 }, got = award(s, feat), jobs = countTasks(s, dayKey(), feat, e.time);
    this.commit();
    // Timed from the moment the result shows, the same beats as its stars and lines (screens.css, #f-stars .s i)
    for (let i = 0; i < out.newStars; i++) this.cues.push(['star', 0.62 + i * 0.3]); if (out.record) this.cues.push(['best', 0.75 + out.newStars * 0.3]);
    if (got.length) this.cues.push(['achievement', 1.3 + out.newStars * 0.3]);
    if ([20, 40, 60].some(i => !open.includes(EVENTS[i]) && isOpen(s, EVENTS[i]))) this.cues.push(['unlock', 2.2]); // a new season opens
    this.prize = out.money + jobs.reduce((a, j) => a + j.pay, 0); if (jobs.length) this.cues.push(['achievement', 1.6 + out.newStars * 0.3]);
    // Your best time trial run becomes the ghost to beat
    if (e.mode === 'time' && !today && out.record) writeGhost(store, e.id, race.record);
    const follow = EVENTS[EVENTS.findIndex(x => x.id === e.id) + 1];
    const news = [
      ...EVENTS.filter(x => isOpen(s, x) && !open.includes(x)).map(x => T.newRace(say(x.name))), // what comes next stands first: the list scrolls
      ...READY().filter(c => !s.cars[c.id] && PRICE[c.id] <= s.money && PRICE[c.id] > had).map(c => T.newCar(c.name)),
      ...(e.mode === 'circuit' && place > 1 && time && race.order[0].done ? [T.behind(num(time - race.order[0].done, 1), wallHits)] : []),
      ...(!today && place > 3 && follow && !isOpen(s, follow) && !race.police && !isSolo(e.mode) ? [T.topThree] : []),
      ...this.decided(e, race),
      ...got.map(a => T.feat(say(a.name))),
      ...jobs.map(j => this.jobDone(j)),
      ...(out.record ? [e.mode === 'drift' ? T.newScore(num(score)) : `${T.record}: ${clock(time)}`] : []),
    ].map(t => `<li>${t}</li>`);
    if (!out.record && time && e.mode !== 'time' && !race.police) news.push(`<li class="dim">${T.time}: ${clock(time)}</li>`); if (!today && place <= 3 && (s.stars[e.id] ?? 0) < 3) news.push(`<li class="dim">${isSolo(e.mode) ? T.third(e.clean) : T.clean(e.clean)}</li>`);
    const title = race.police ? (place > 3 ? T.busted : T.escaped) : isSolo(e.mode) ? this.soloTitle(e, race) : place === 1 ? T.won : race.player.out ? T.out : e.mode === 'duel' ? T.lost : T.finished(place);
    $('#f-retry').hidden = false; put('#f-title', title); $('#s-result').classList.toggle('won', place === 1); put('#f-event', `${say(e.name)} · ${T.mode[e.mode]}`); put('#f-money', `+${lira(this.prize)}`);
    $('#f-stars').innerHTML = today ? `<span>${s.daily ? T.streak(s.daily.streak) : ''}${dailyDone(s, dayKey()) && !out.money ? ` · ${T.taken}` : ''}</span>` : `${won(out.stars, out.newStars)}<span>${T.starsWon(out.newStars)}</span>`; $('#f-news').innerHTML = news.join('');
    const next = today ? undefined : follow, tune = s.cars[s.car]!.tune; $('#f-next').hidden = !next || !isOpen(s, next);
    this.short = !today && place > 3 && $('#f-next').hidden && PARTS.some(p => tune[p] < MAX_LEVEL && partPrice(s.car, tune[p]) <= s.money); if (this.short) $('#f-next').hidden = false; put('#f-next', this.short ? T.upgradeNow : T.next);
    if (race.cars.length > 1) this.table(race);
    if (place === 1 && !race.police) setTimeout(() => maybeAsk(true, s.races), 2600); // a win the player earned: maybe the moment to ask for a rating
  }
  /** A run alone has no places: its headline is the points or the time. */
  private soloTitle(e: RaceEvent, race: Race): string {
    return race.result > 3 ? T.missed : e.mode === 'drift' ? T.scored(num(race.drift.score)) : T.timed(clock(race.player.done));
  }
  /** The weekly trial: a new tier pays the difference, the best time this week goes to the weekly board and becomes the ghost. */
  private weekResult(e: RaceEvent, race: Race, wallHits: number): void {
    const s = this.save, week = e.id.slice(5), was = s.weekly?.week, time = race.player.done, tier = race.result <= 3 ? 4 - race.result : 0, out = settleWeekly(s, week, tier, time); this.raced = e;
    const k = race.skills, feat = { place: race.result, mode: e.mode, wallHits, cleanLap: k.cleanLap || (!!time && !k.rubbed), near: k.tally.near, wreck: k.tally.wreck, launch: k.tally.launch > 0, score: 0, peak: 1 }, got = out.stale ? [] : award(s, feat), jobs = out.stale ? [] : countTasks(s, dayKey(), feat, e.time);
    this.commit(); mark('week', { e: e.id, tier, stale: out.stale });
    if (out.best && !out.stale) { if (was && was !== week) store.removeItem(`se.ghost.week-${was}`); writeGhost(store, e.id, race.record); postWeekly(time, week >= POOL_WEEK ? 'weekly2' : 'weekly'); }
    if (out.money) this.cues.push(['star', 0.62]); if (out.best) this.cues.push(['best', 0.9]); if (got.length) this.cues.push(['achievement', 1.3]);
    this.prize = out.money + jobs.reduce((a, j) => a + j.pay, 0); if (jobs.length) this.cues.push(['achievement', 1.6]);
    const news = [...got.map(a => T.feat(say(a.name))), ...jobs.map(j => this.jobDone(j)), ...(out.best ? [`${T.record}: ${clock(time)}`] : time ? [`${T.time}: ${clock(time)}`] : []), ...(out.tier && !out.stale ? [T.weekTier(T.tiers[out.tier])] : []), ...(out.stale ? [T.weekStale] : out.tier >= 3 ? [T.weekDone] : [T.weekNext(this.goals(e))])].map(t => `<li>${t}</li>`);
    $('#f-retry').hidden = false; put('#f-title', this.soloTitle(e, race)); $('#s-result').classList.toggle('won', tier === 3); put('#f-event', `${say(e.name)} · ${T.mode[e.mode]}`); put('#f-money', `+${lira(this.prize)}`);
    $('#f-stars').innerHTML = `<span>${out.streak ? T.weekRow(out.streak) : ''}</span>`; $('#f-news').innerHTML = news.join(''); $('#f-next').hidden = true; if (tier === 3 && out.money) setTimeout(() => maybeAsk(true, s.races), 2600);
  }
  /** Free driving: what the drive earned, paid on the spot. */
  private roamed(e: RaceEvent, race: Race): void {
    const d = Math.max(0, race.player.progress(race.track)), near = race.skills.tally.near, score = race.drift.score, want = freePay(score, near, d), got = settleFree(this.save, dayKey(), want); this.raced = e; this.commit();
    put('#f-title', T.freeRide); $('#s-result').classList.toggle('won', got > 0); put('#f-event', say(PLACES[e.place].name)); put('#f-money', `+${lira(got)}`);
    $('#f-stars').innerHTML = got < want ? `<span>${T.freeFull}</span>` : ''; $('#f-news').innerHTML = T.freeNews(distance(d, num), near, num(score)).map(t => `<li>${t}</li>`).join(''); $('#f-next').hidden = true; $('#f-retry').hidden = false;
  }
  private friendly(e: RaceEvent, race: Race): void {
    const place = race.result, time = race.player.done, online = e.id === 'online'; this.raced = e; if (ranked(e, false)) postTime(e.place, time);
    put('#f-title', race.police ? (place > 3 ? T.busted : T.escaped) : isSolo(e.mode) ? this.soloTitle(e, race) : place === 1 ? T.won : race.player.out ? T.out : T.finished(place)); $('#s-result').classList.toggle('won', place === 1); put('#f-event', `${say(e.name)} · ${T.mode[e.mode]}`); put('#f-money', time ? clock(time) : '–');
    const humans = online ? this.menu.lobby.racing?.setup?.ids.length ?? 0 : 0, paid = online ? settleOnline(this.save, dayKey(), e.mode === 'drift' ? 3 : place, humans) : undefined; // a drift's place is known only once every score is in: it pays the third prize if (paid?.money) { this.commit(); this.prize = paid.money; this.cues.push(['star', 0.62]); }
    put('#f-money', paid?.money ? `+${lira(paid.money)}` : $('#f-money').textContent ?? '');
    $('#f-stars').innerHTML = `<span>${paid?.money ? T.onlinePaid(paid.left) : humans > 1 && paid && !paid.left ? T.onlineDone : T.friendly}</span>`; $('#f-news').innerHTML = this.decided(e, race).map(t => `<li>${t}</li>`).join(''); $('#f-next').hidden = true; $('#f-retry').hidden = false; if (online) put('#f-retry', T.rematch);
    const net = online ? this.menu.lobby.racing : undefined;
    if (net && e.mode === 'drift') { this.scores(race, net); net.onscore = () => { if (document.body.dataset.mode === 'done') this.scores(race, net); }; }
    else if (race.cars.length > 1) this.table(race, net);
  }
  /** Online drift: everyone by score, the others' as their phones report them; those still driving show a dash. The place follows as scores come in. */
  private scores(race: Race, net: Session): void {
    const me = { name: T.you_, score: race.drift.score, me: true }, rows = [me, ...[...net.peers.values()].map(p => ({ name: p.name || '?', score: p.score, me: false }))].sort((a, b) => (b.score ?? -1) - (a.score ?? -1));
    const place = rows.findIndex(r => r.me) + 1; race.result = place;
    put('#f-title', place === 1 && rows.every(r => r.me || r.score !== undefined) ? T.won : T.finished(place)); $('#s-result').classList.toggle('won', place === 1);
    $('#f-table').replaceChildren(...rows.map((r, i) => { const li = el('li', `<b>${i + 1}</b><span>${r.name}</span><em>${r.score === undefined ? '–' : num(r.score)}</em>`); li.classList.toggle('me', r.me); return li; }));
  }
  /** Everyone in order with the car each drove, the winner's time and the others' gaps; computer drivers online are named as such. The others are still finishing behind the result, so it is refreshed until they are all in. */
  private table(race: Race, net?: Session): void {
    clearInterval(this.tableTimer);
    const cell = (s: Standing): [text: string, guess: boolean] => (s.car as { gone?: boolean }).gone && net ? [T.gone, false] : s.out ? [T.knocked, false] : s.done ? [s.place === 1 ? clock(s.done) : `+${num(s.gap, 2)}`, false] /* a dead heat reads +0.00 */ : s.guess ? [`≈ +${num(s.guess, 1)}`, true] : [T.racing, true];
    const paint = (): boolean => {
      const rows = standings(race);
      $('#f-table').replaceChildren(...rows.map(s => {
        const li = el('li', '', s.me ? 'me f-order' : 'f-order'), name = el('span'), bot = !s.me && !!net && net.bot(s.car), model = race.models[s.index], [text, guess] = cell(s);
        name.textContent = s.me ? T.you_ : race.names[s.index]; if (model) name.append(Object.assign(el('small', '', 'f-order-car'), { textContent: ` ${model}` })); if (bot) name.append(Object.assign(el('small'), { textContent: ` · ${T.cpu}` }));
        const b = el('b'), t = el('em', '', guess ? 'f-order-gap f-order-live' : 'f-order-gap'); b.textContent = String(s.place); t.textContent = text; li.append(b, name, t); return li;
      }));
      return rows.every(s => s.done || s.out || (s.car as { gone?: boolean }).gone);
    };
    if (paint()) return;
    this.tableTimer = setInterval(() => { const mode = document.body.dataset.mode; if (mode === 'garage' || mode === 'load' || (mode === 'race' && race.phase !== 'finish') || paint()) clearInterval(this.tableTimer); }, 500);
  }
  /** What settled it: time or score against the targets, who was knocked out, how the duel went. */
  private decided(e: RaceEvent, race: Race): string[] {
    const t = race.targets, me = race.player, list = (show: (v: number) => string): string => t.map((v, i) => `${'★'.repeat(3 - i)} ${show(v)}`).join(' · ');
    if (race.police) return [T.peak(Math.round(race.police.peak * 100))];
    if (e.mode === 'time') return [...(race.result > 3 ? [`${T.time}: ${clock(me.done)}`] : []), ...(t.length ? [`${T.target}: ${list(clock)}`] : [])];
    if (e.mode === 'drift') return [...(race.result > 3 ? [T.score(num(race.drift.score))] : []), ...(t.length ? [`${T.target}: ${list(num)}`] : [])];
    if (e.mode === 'knockout') return race.fallen.map((c, i) => T.fell(i + 1, c === me ? T.you : race.names[race.cars.indexOf(c)]));
    if (e.mode === 'duel') { const o = race.cars[0]; return [race.result === 1 ? T.wonDuel(race.names[0]) : T.gapDuel(race.names[0], num(me.done - o.done, 1))]; }
    return [];
  }

  // ---------- settings
  applySound(): void { this.sound.setMuted(!settings.sound); $('#mute').classList.toggle('off', !settings.sound); }
  toggleSound(): void { settings.sound = !settings.sound; keep(); this.applySound(); }
  private options(): void {
    const row = (name: string, choices: [label: string, on: boolean, pick: () => void][]): HTMLElement => { const d = el('div', `<span>${name}</span>`), seg = el('span', '', 'seg'); seg.role = 'group'; seg.ariaLabel = name; for (const [label, on, pick] of choices) { const b = el('button', label); b.ariaPressed = String(on); b.onclick = () => { if (!on) { pick(); this.options(); } }; seg.append(b); } d.append(seg); return d; };
    const flip = (name: string, on: boolean, f: () => void): HTMLElement => row(name, [[T.on, on, f], [T.off, !on, f]]);
    const set = <K extends keyof typeof settings>(k: K, v: (typeof settings)[K]): void => { settings[k] = v; keep(); layout(); };
    const pick = <K extends keyof typeof settings>(name: string, k: K, choices: [string, (typeof settings)[K]][]): HTMLElement => row(name, choices.map(([label, v]) => [label, settings[k] === v, () => set(k, v)]));
    // Each language under its own name, all six in sight (screens.css, .langs)
    const langs = row(T.lang, (Object.keys(LANGS) as Lang[]).map(l => [LANGS[l], l === LANG, (): void => { settings.lang = l; keep(); location.reload(); }])); langs.className = 'langs'; Array.from(langs.lastElementChild!.children).forEach((b, i) => { (b as HTMLElement).lang = Object.keys(LANGS)[i]; });
    $('#set-rows').replaceChildren(flip(T.sound, settings.sound, () => this.toggleSound()), flip(T.music, settings.music, () => { settings.music = !settings.music; keep(); }), langs,
      flip(T.haptics, settings.haptics, () => set('haptics', !settings.haptics)),
      // Battery saver stands in for the picture and the frame rate, so those two step aside while it is on
      flip(T.battery, settings.battery, () => { set('battery', !settings.battery); this.options(); }),
      ...(settings.battery ? [] : [pick(T.picture, 'picture', [[T.auto, 'auto'], [T.sharp, 'sharp'], [T.saving, 'saving']]), pick(T.fps, 'fps', [['60', 60], ['30', 30]])]),
      pick(T.camera, 'camera', [[T.chase, 'chase'], [T.far, 'far'], [T.bonnet, 'bonnet']]),
      pick(T.size, 'size', [[T.small, 'small'], [T.normal, 'normal'], [T.large, 'large']]),
      pick(T.sides, 'swap', [[T.normal, false], [T.swapped, true]]),
      pick(T.units, 'units', [['km/h', 'km'], ['mph', 'mi']]),
      pick(T.help, 'help', [[T.normal, 'normal'], [T.strong, 'strong']]),
      pick(T.gears, 'gears', [[T.auto, 'auto'], [T.manualGears, 'manual']]),
      pick(T.textSize, 'text', [[T.normal, 'normal'], [T.large, 'large']]),
      pick(T.colorMode, 'colors', [[T.normal, 'normal'], [T.clearColors, 'clear']]),
      // the anonymous data switch shows only once there is somewhere to send to; until then nothing leaves the phone
      ...(canSend() ? [flip(T.share, sharing(), () => { share(!sharing()); this.options(); })] : []),
      ...links());
  }
}
