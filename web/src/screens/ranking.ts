/** Best times per place through Game Center: the top 25, your own place with its neighbours, everyone or friends. Also the players' faces. */
import { ACHIEVEMENTS, EVENTS, type Save } from '../career';
import { $, TR, q, test } from '../ctx';
import { gc, listen, nativeReady, photoUrl, playerId, ranked, readBoard, type Board, type Row, type Scope } from '../net';
import { PLACES, type PlaceId } from '../race/place';
import { show } from './motion';
import { T, clock } from './text';

/** Faces the app has sent, by player id. */
export const photos = new Map<string, string>();
listen(e => { const id = playerId(e.id), url = e.type === 'avatar' ? photoUrl(e.data) : undefined; if (id && url && photos.size < 200) photos.set(id, url); });
export const avatar = (name: string, id: string): HTMLElement => {
  const a = document.createElement('i'), url = photos.get(id); a.className = 'avatar'; a.style.fontStyle = 'normal';
  if (url) a.style.backgroundImage = `url(${url})`; else a.textContent = name.split(/\s+/).filter(Boolean).slice(0, 2).map(w => [...w][0].toUpperCase()).join('') || '?';
  return a;
};
/** Review runs only (?auto&sample): obviously made up, to see the screen without Game Center. */
export const sample = test && q.has('sample');
const fake = (place: PlaceId, scope: Scope): Board => ({ place, scope, state: 'ok', rows: [...Array.from({ length: scope === 'world' ? 25 : 4 }, (_, i) => i + 1), ...(scope === 'world' ? [46, 47, 48, 49, 50] : [])].map(rank => ({ rank, id: `s${rank}`, cs: 9000 + rank * 73, me: rank === (scope === 'world' ? 48 : 3), name: `Örnek Sürücü ${rank}` })) });

export class Ranking {
  private place: PlaceId = 'coast'; private scope: Scope = 'world'; private rows: Row[] = []; private note = ''; private timer = 0; /** the third choice: what has been earned, kept in the save */ private feats = false;
  /** save and race: without Game Center the screen still shows the times kept on this phone, and a way to set one. */
  constructor(private readonly save: () => Save, private readonly race: (place: PlaceId) => void) {
    const d = $<HTMLDialogElement>('#d-rank'); $('#d-rank h2').textContent = T.rankTitle; $('#k-close').onclick = () => d.close();
    d.addEventListener('close', () => clearTimeout(this.timer));
    listen(e => {
      if (this.feats) return;
      if (e.type === 'avatar' && d.open) return this.paint();
      const b = readBoard(e); if (!b || !d.open || b.place !== this.place || b.scope !== this.scope) return;
      this.take(b);
    });
  }
  private take(b: Board): void { clearTimeout(this.timer); this.rows = b.rows; this.note = b.state === 'signin' ? T.rankSignin : b.state === 'offline' ? T.rankOffline : b.rows.length ? '' : T.rankEmpty; this.paint(); }
  open(place = this.place): void {
    this.place = place; $('#k-close').textContent = `‹ ${$<HTMLDialogElement>('#d-online').open ? T.online : $('#garage').dataset.screen === 'menu' ? T.menu : T.back}`; show($<HTMLDialogElement>('#d-rank')); this.ask(); }
  private ask(): void {
    clearTimeout(this.timer); this.rows = [];
    if (this.feats) return this.paint();
    if (sample) return this.take(fake(this.place, this.scope));
    if (!nativeReady()) { this.note = T.rankApp; return this.paint(); }
    this.note = T.rankLoading; this.paint(); gc({ cmd: 'board', place: this.place, scope: this.scope });
    this.timer = window.setTimeout(() => { this.note = T.rankOffline; this.paint(); }, 15_000);
  }
  private paint(): void {
    const seg = <V extends string>(sel: string, list: [V, string][], now: V, pick: (v: V) => void): void => $(sel).replaceChildren(...list.map(([v, name]) => { const b = document.createElement('button'); b.textContent = name; b.ariaPressed = String(v === now); b.onclick = () => { pick(v); this.ask(); }; return b; }));
    seg<Scope | 'feats'>('#k-scope', [['world', T.world], ['friends', T.friends], ['feats', T.feats]], this.feats ? 'feats' : this.scope, v => { this.feats = v === 'feats'; if (v !== 'feats') this.scope = v; });
    $('#d-rank h2').textContent = this.feats ? T.feats : T.rankTitle; $('#k-places').hidden = this.feats; $('#k-list').classList.toggle('feats', this.feats);
    if (this.feats) return this.earned();
    seg('#k-places', (Object.keys(PLACES) as PlaceId[]).map(p => [p, document.documentElement.lang === 'tr' ? PLACES[p].name.tr : PLACES[p].name.en]), this.place, v => { this.place = v; });
    $('#k-state').textContent = `${sample ? `${T.sample} · ` : ''}${this.note || T.rankRule}`;
    let last = 0;
    $('#k-list').replaceChildren(...this.rows.flatMap(r => {
      const li = document.createElement('li'), n = document.createElement('b'), name = document.createElement('span'), time = document.createElement('em');
      n.textContent = String(r.rank); name.className = 'n'; name.textContent = r.name; time.textContent = clock(r.cs / 100); li.className = r.me ? 'me' : ''; li.append(n, avatar(r.name, r.id), name, time);
      const gap = r.rank > last + 1 && last ? [Object.assign(document.createElement('li'), { className: 'gap', textContent: '⋯' })] : []; last = r.rank; return [...gap, li];
    }));
    if (!this.rows.length && this.note && this.note !== T.rankLoading) this.local();
    $('#k-list .me')?.scrollIntoView({ block: 'nearest' });
  }
  private earned(): void {
    const has = this.save().ach;
    $('#k-state').textContent = `${has.length}/${ACHIEVEMENTS.length}`;
    $('#k-list').replaceChildren(...ACHIEVEMENTS.map(a => {
      const li = document.createElement('li'), mark = document.createElement('b'), text = document.createElement('span'), name = document.createElement('strong'), how = document.createElement('small'), got = has.includes(a.id);
      li.className = got ? 'got' : ''; mark.textContent = got ? '★' : '☆'; name.textContent = TR ? a.name.tr : a.name.en; how.textContent = TR ? a.how.tr : a.how.en; text.className = 'n'; text.append(name, how); li.append(mark, text);
      if (got) li.append(Object.assign(document.createElement('em'), { textContent: '✓' }));
      return li;
    }));
  }
  private local(): void {
    const best = this.save().best, li = (cls: string, ...kids: (Node | string)[]): HTMLElement => { const l = Object.assign(document.createElement('li'), { className: cls }); l.append(...kids); return l; };
    const mine = EVENTS.filter(e => e.place === this.place && ranked(e, true) && best[e.id]).sort((a, b) => best[a.id] - best[b.id]);
    const go = Object.assign(document.createElement('button'), { className: 'main', textContent: T.raceHere, onclick: () => { $<HTMLDialogElement>('#d-rank').close(); $<HTMLDialogElement>('#d-online').close(); this.race(this.place); } });
    $('#k-list').replaceChildren(li('gap', mine.length ? T.yourTimes : T.noTimes), ...mine.map(e => li('me', Object.assign(document.createElement('span'), { className: 'n', textContent: TR ? e.name.tr : e.name.en }), Object.assign(document.createElement('em'), { textContent: clock(best[e.id]) }))), li('go', go));
  }
}
