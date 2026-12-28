/** Fifteen roads in three countries: a row of country tabs and, below it, that country's roads as picture tiles.
 *  Built once and only updated, so scroll and focus survive a repaint. Used by the quick race, the waiting room and the ranking. */
import { say } from '../lang';
import { PLACES, type Country, type PlaceId } from '../race/place';
import { T } from './text';

const IDS = Object.keys(PLACES) as PlaceId[], COUNTRIES: Country[] = ['tr', 'jp', 'it'];
const div = (cls: string, role: string, label: string): HTMLDivElement => { const d = document.createElement('div'); d.className = cls; d.role = role; d.ariaLabel = label; return d; };

export const placePicker = (pick: (p: PlaceId) => void) => {
  const tabs = div('seg ctabs', 'tablist', T.countryL), tiles = div('tiles', 'group', T.place_);
  let chosen: PlaceId = 'coast', open: Country = 'tr', votes: (p: PlaceId) => number = () => 0;
  const countries = COUNTRIES.map(c => { const b = document.createElement('button'), dot = document.createElement('small'); b.role = 'tab'; b.dataset.country = c; b.append(T.countries[c], dot); b.onclick = () => { open = c; draw(); }; tabs.append(b); return { c, b, dot }; });
  tabs.onkeydown = e => { const by = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0; if (!by) return; e.preventDefault(); const t = countries[(countries.findIndex(x => x.c === open) + by + countries.length) % countries.length]; open = t.c; draw(); t.b.focus(); };
  const roads = IDS.map(id => {
    const b = document.createElement('button'), name = document.createElement('span'), dots = document.createElement('small'); name.textContent = say(PLACES[id].name); b.dataset.place = id; b.append(name, dots); b.onclick = () => pick(id);
    b.style.setProperty('--art', `url("${new URL(`places/${id}.webp`, document.baseURI)}")`); tiles.append(b); return { id, b, dots };
  });
  const draw = (): void => {
    for (const { c, b, dot } of countries) { const voted = IDS.some(id => PLACES[id].country === c && votes(id)); b.ariaSelected = String(c === open); dot.textContent = voted ? '●' : ''; b.ariaLabel = voted ? `${T.countries[c]}, ${T.votes(IDS.reduce((n, id) => n + (PLACES[id].country === c ? votes(id) : 0), 0))}` : T.countries[c]; }
    for (const { id, b, dots } of roads) { const n = votes(id); b.hidden = PLACES[id].country !== open; b.ariaPressed = String(id === chosen); dots.textContent = '●'.repeat(n); b.ariaLabel = n ? `${say(PLACES[id].name)}, ${T.votes(n)}` : say(PLACES[id].name); }
  };
  return {
    tabs, tiles,
    /** The chosen road and, in the waiting room, who voted for what. The open country stays. */
    paint(now: PlaceId, v?: (p: PlaceId) => number): void { chosen = now; if (v) votes = v; draw(); },
    /** A screen just opened: on the country of the chosen road. */
    show(now: PlaceId): void { open = PLACES[now].country; this.paint(now); },
  };
};
