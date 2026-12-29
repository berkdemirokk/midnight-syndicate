/**
 * Our own waiting room: four seats, votes for place and weather, a countdown once everyone is ready, and a plain offer to
 * race computer drivers when nobody comes. Matchmaking and the race are net.ts; this only shows them.
 */
import type { Look } from '../career';
import { FLEET, type CarId } from '../car/fleet';
import { $, q } from '../ctx';
import type { Garage } from '../garage';
import { BroadcastTransport, KINDS, NativeTransport, SKIES, Session, TALK, cleanName, gc, listen, nativeReady, onlineEvent, packEvent, playerId, type Transport } from '../net';
import { show } from './motion';
import { placePicker } from './places';
import { keep, settings } from './settings';
import { avatar, myRank, sample } from './ranking';
import { rating, spec, starCount } from '../career';
import type { Screens } from './screens';
import { T } from './text';

const SEATS = 4, COUNT = 5, OFFER = 30, CPU = ['Poyraz', 'Lodos', 'Karayel'];
const make = <K extends keyof HTMLElementTagNameMap>(tag: K, text = '', cls = ''): HTMLElementTagNameMap[K] => Object.assign(document.createElement(tag), { textContent: text, className: cls });
/** Two made-up players for review pictures (?auto&sample); they say who they are as real ones would. */
const sampleRoom = (): Transport => {
  let msg: (from: string, d: Uint8Array) => void = () => undefined;
  return { me: '0', send: () => undefined, close: () => undefined, onMessage: f => { msg = f; }, onPeer: f => { setTimeout(() => {
    for (const [id, car, paint, ready, place, sky] of [['a', 'kante', '#c8780c', true, 'beyoglu', 'rain'], ['b', 'lumessa', '#1f3560', false, 'coast', 'rain']] as const) { f(id, true, `Örnek Sürücü ${id.toUpperCase()}`); msg(id, packEvent({ t: 'hello', v: TALK, car, paint, ready, place, sky })); }
  }, 300); } };
};

export class Lobby {
  /** The room that is open, and the session of the race that came out of it. */
  private session?: Session; private live?: Session;
  private wanted = false; private timer = 0; private since = 0; private from = 0; private myName = ''; private myId = ''; private readonly pics = new Map<string, Promise<string>>();
  private readonly dialog = $<HTMLDialogElement>('#d-online');
  private readonly roads = placePicker(place => this.session?.update({ place }));
  private readonly kind = make('div', '', 'seg'); private readonly kinds = KINDS.map(v => { const b = make('button', T.kinds[v]); b.append(make('small')); b.onclick = () => this.session?.update({ kind: v }); this.kind.append(b); return { v, b }; });
  private readonly sky = make('div', '', 'seg'); private readonly skies = SKIES.map(v => { const b = make('button', T.skies[v]); b.append(make('small')); b.onclick = () => this.session?.update({ sky: v }); this.sky.append(b); return { v, b }; });
  constructor(private readonly ui: Screens, private readonly garage: Garage, private readonly quick: () => void, rank: () => void) {
    this.sky.role = 'group'; this.sky.ariaLabel = T.weather; this.kind.role = 'group'; this.kind.ariaLabel = T.kindLabel; $('#d-online h2').textContent = T.online; $('#o-rank').textContent = T.rank; $('#o-invite').textContent = T.invite; $('#o-fill').textContent = T.fill;
    $('#o-close').onclick = () => this.dialog.close(); $('#o-rank').onclick = rank; $('#o-invite').onclick = () => gc({ cmd: 'invite' }); $('#o-fill').onclick = () => this.fill();
    // However the room is closed, we are out of it; a race that has begun keeps its session
    this.dialog.addEventListener('close', () => { clearInterval(this.timer); const s = this.session; this.session = undefined; if (s && !s.setup) { s.leave(); if (s === this.live) $('#f-retry').hidden = true; } });
    listen(e => {
      if (e.type === 'me') { this.myName = cleanName(e.name); this.myId = playerId(e.me); this.paint(); }
      else if (e.type === 'avatar' && this.dialog.open) this.paint();
      else if (e.type === 'activity') $('#o-activity').textContent = Number.isInteger(e.n) && (e.n as number) > 0 && (e.n as number) < 1e7 ? T.activity(e.n as number) : '';
      // A friend's invitation was accepted: go to the room
      // Already in a room: leave it first (the app keeps the invitation), or its players and its search would come along
      else if (e.type === 'invited') { if (this.dialog.open) { this.session?.leave(); this.session = undefined; this.open(); } else { this.wanted = true; this.invited(); } }
    });
    // Invitations only reach a signed-in player: sign in without a sheet, and only for someone who has been online before
    if (settings.online && nativeReady()) gc({ cmd: 'resume' });
  }
  /** A friend's invitation was accepted: the room opens as soon as the garage is up (the menu asks again each time it is drawn). */
  invited(): void { if (this.wanted && document.body.dataset.mode === 'garage') { this.wanted = false; this.open(); } }
  get racing(): Session | undefined { return this.live; }
  /** Same people again; if they have all gone, a fresh search. */
  rematch(): void {
    const s = this.live;
    if (s?.peers.size) { s.rematch(); this.enter(s); } else { s?.leave(); this.open(); }
  }
  open(): void {
    this.wanted = false; // whichever way the room opens, the app's next search takes the invitation
    $('#o-close').textContent = `‹ ${$('#garage').dataset.screen === 'menu' ? T.menu : T.back}`;
    // ?online=local: two pages of one browser, for testing
    const tr = sample ? sampleRoom() : nativeReady() ? new NativeTransport() : q.get('online') === 'local' && typeof BroadcastChannel !== 'undefined' ? new BroadcastTransport(q.get('name') ?? T.you_) : undefined;
    $('#o-activity').textContent = sample ? T.sample : '';
    if (!tr) { show(this.dialog); return this.none(); }
    if (nativeReady() && !settings.online) { settings.online = true; keep(); }
    const s = this.ui.save, own = s.cars[s.car]!;
    this.enter(new Session(tr, { car: s.car, paint: own.paint, look: own.look, place: 'coast', sky: 'night' }));
  }
  private none(): void {
    $('#o-status').textContent = `${T.offline} ${T.offlineWhy}`; $('#o-status').className = ''; $('#o-rows').replaceChildren();
    // Never an empty room: your car in its seat, the computer drivers a quick race would give you in the others
    const s = this.ui.save, own = s.cars[s.car]!, seat = (cls: string, name: string, sub: string, car?: CarId): HTMLElement => {
      const li = make('li', '', cls); li.append(avatar(name, ''), make('b', name));
      if (car) { const img = make('img'); img.alt = FLEET[car].name; void this.picture(car, own.paint, own.look).then(u => { img.src = u; }); li.append(img); }
      li.append(make('small', sub)); if (car) li.append(make('small', this.standing())); return li;
    };
    $('#o-seats').replaceChildren(seat('me', T.you_, FLEET[s.car].name, s.car), ...CPU.map(n => seat('empty', n, T.cpu))); $('#o-invite').hidden = $('#o-fill').hidden = true;
    const go = $('#o-go'); go.textContent = T.offlineGo; go.onclick = () => { this.dialog.close(); this.quick(); };
  }
  private standing(): string { const rank = myRank(); return `${T.levelShort(1 + Math.floor(starCount(this.ui.save) / 5))}${rank ? ` · #${rank.rank}` : ''}`; }
  private enter(session: Session): void {
    $('#o-rows').replaceChildren(); this.roads.show(session.mine.place ?? 'coast');
    this.session = session; this.since = performance.now() / 1000; this.from = 0;
    session.onchange = () => this.paint();
    session.onfail = why => { if (why === 'cancel') return this.dialog.close(); session.leave(); this.session = undefined; clearInterval(this.timer); this.none(); };
    session.onstart = setup => { this.live = session; gc({ cmd: 'finish' }); this.dialog.close(); void this.ui.begin(onlineEvent(setup.place, setup.sky, setup.kind), session); };
    if (!this.dialog.open) show(this.dialog);
    $('#o-invite').hidden = !nativeReady(); $('#o-go').onclick = () => session.update({ ready: !session.mine.ready });
    let beat = 0; clearInterval(this.timer); this.timer = window.setInterval(() => { this.clock(); if (nativeReady() && beat++ % 40 === 8) gc({ cmd: 'activity' }); }, 250);
    this.paint();
  }
  /** The countdown, and the offer after half a minute alone. */
  private clock(): void {
    const s = this.session; if (!s) return; const now = performance.now() / 1000, status = $('#o-status');
    if (s.all) { this.from ||= now; } else this.from = 0;
    const left = Math.ceil(COUNT - (now - this.from)), alone = !s.peers.size && now - this.since > (sample ? 2 : OFFER);
    // How long the search has run is said plainly; racing the computer meanwhile is always on offer
    const waited = Math.max(0, Math.floor(now - this.since)), text = this.from ? T.countdown(Math.max(1, left)) : !s.peers.size ? (alone ? T.nobody : `${T.searching} ${Math.floor(waited / 60)}:${String(waited % 60).padStart(2, '0')}`) : T.readyHint;
    if (status.textContent !== text) status.textContent = text; status.className = this.from ? 'count' : ''; $('#o-fill').hidden = !!s.peers.size;
    if (this.from && left <= 0 && s.host) { const v = s.tally(); s.start(v.place, v.sky, v.kind); }
  }
  /** Nobody came: an ordinary friendly race against the computer, called exactly that. */
  private fill(): void {
    const v = this.session!.tally(); this.dialog.close();
    void this.ui.begin({ ...onlineEvent(v.place, v.sky, v.kind), id: 'quick', name: { tr: 'Bilgisayara karşı', en: 'Against the computer' } });
  }
  private paint(): void {
    const s = this.session; if (!s || !this.dialog.open) return;
    const me = s.mine, people = [{ id: this.myId, name: this.myName || q.get('name') || T.you_, car: me.car as CarId | undefined, paint: me.paint, look: me.look, ready: me.ready, me: true }, ...[...s.peers].map(([id, p]) => ({ id, name: p.name || '?', car: p.car, paint: p.paint!, look: p.look, ready: p.ready, me: false }))];
    const seats = people.map(p => {
      const li = make('li', '', `${p.me ? 'me ' : ''}${p.ready ? 'ready' : ''}`), img = make('img'); img.alt = p.car ? FLEET[p.car].name : '';
      if (p.car) void this.picture(p.car, p.paint, p.look).then(u => { img.src = u; });
      li.append(avatar(p.name, p.id), make('b', p.name), img);
      // Car and power for everyone; level and ranking place only for yourself, which is all this phone knows
      if (p.car) li.append(make('small', `${FLEET[p.car].name} · ${T.power} ${rating(p.me ? spec(this.ui.save, p.car) : FLEET[p.car].spec)}`));
      li.append(make('small', `${p.me ? `${this.standing()} · ` : ''}${p.ready ? T.isReady : p.car ? T.connected : T.joining}`, p.ready || !p.car ? '' : 'on'));
      return li;
    });
    while (seats.length < SEATS) { const li = make('li', '', 'empty seek'), k = seats.length - 1; li.append(make('i', '?', 'avatar'), make('b', T.seek), make('small', `${CPU[k]} · ${T.cpuFills}`)); seats.push(li); }
    $('#o-seats').replaceChildren(...seats);
    const votes = [me, ...s.peers.values()], rows = $('#o-rows');
    for (const { v, b } of this.kinds) { const n = votes.filter(x => (x.kind ?? 'race') === v).length; b.ariaPressed = String(v === (me.kind ?? 'race')); b.ariaLabel = n ? `${T.kinds[v]}, ${T.votes(n)}` : T.kinds[v]; b.lastElementChild!.textContent = '●'.repeat(n); }
    for (const { v, b } of this.skies) { const n = votes.filter(x => x.sky === v).length; b.ariaPressed = String(v === me.sky); b.ariaLabel = n ? `${T.skies[v]}, ${T.votes(n)}` : T.skies[v]; b.lastElementChild!.textContent = '●'.repeat(n); }
    this.roads.paint(me.place ?? 'coast', v => votes.filter(x => x.place === v).length);
    // attached once per room: moving them again would drop the thumb's focus
    if (rows.firstElementChild !== this.roads.tabs) rows.replaceChildren(this.roads.tabs, this.kind, this.sky, this.roads.tiles);
    $('#o-go').textContent = me.ready ? T.unready : T.ready;
    this.clock();
  }
  private picture(car: CarId, paint: string, look?: Look): Promise<string> {
    const key = `${car}${paint}${JSON.stringify(look ?? {})}`; let p = this.pics.get(key);
    if (!p) this.pics.set(key, (p = this.garage.portrait(car, paint, look).catch(() => '')));
    return p;
  }
}
