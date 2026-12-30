/** The shop dialog. It only exists inside the app, and lists only what the App Store answers with, at the price it names. */
import { theme, type Save } from '../career';
import { mark } from '../measure';
import { FLEET } from '../car/fleet';
import { $, q, test } from '../ctx';
import { say } from '../lang';
import { PACKS, THEME, grant, iap, nothingNew, isSku, onWord, shopReady, starterDue, type Sku } from '../iap';
import { show } from './motion';
import { store } from './settings';
import { T } from './text';

const KEY = 'se.iap', SEEN = 'se.offer.starter';
/** What is owned, as last heard: kept so that a start without a network still knows. */
export const ownedPacks = (): Sku[] => { try { const x = JSON.parse(store.getItem(KEY) ?? '[]') as unknown; return Array.isArray(x) ? x.filter(isSku) : []; } catch { return []; } };
theme.owned = ownedPacks().includes(THEME); // known at start, before the App Store answers
export class Shop {
  private prices: Partial<Record<Sku, string>> = {}; private waiting = false; private note = '';
  constructor(private readonly save: () => Save, private readonly changed: (bought?: Sku) => void) {
    $('#g-shop').onclick = () => this.open(); $('#h-close').onclick = () => $<HTMLDialogElement>('#d-shop').close(); $('#h-restore').onclick = () => { this.waiting = true; this.note = ''; iap('restore'); this.paint(); };
    $('#g-shop').textContent = $('#d-shop h2').textContent = T.shop; $('#h-close').textContent = T.close; $('#h-restore').textContent = T.restore; $('#h-foot').textContent = T.shopFoot;
    $('#g-shop').hidden = true;
    onWord(w => {
      if (w.type === 'products') { if (Object.keys(w.prices).length) this.prices = w.prices; /* a failed second ask takes nothing away */ $('#g-shop').hidden = !Object.keys(this.prices).length && !ownedPacks().length; }
      else if (w.type === 'owned') { store.setItem(KEY, JSON.stringify(w.skus)); theme.owned = w.skus.includes(THEME); grant(this.save(), w.skus); this.changed(); }
      else if (w.type === 'done') { this.waiting = false; this.note = T.bought; this.changed(w.sku); }
      else { this.waiting = false; this.note = w.why === 'cancelled' ? '' : T.shopEnd[w.why]; }
      this.paint();
    });
    // Opened without a network: ask again when the player comes back to the game
    if (shopReady()) document.addEventListener('visibilitychange', () => { if (!document.hidden && !Object.keys(this.prices).length) iap('load'); });
    if (shopReady()) iap('load'); else if (test && q.has('shop')) { this.prices = { starter_pack: 'ÖRNEK', premium_car_collection: 'ÖRNEK', legendary_collection: 'ÖRNEK', exclusive_paint_pack: 'ÖRNEK', vip_collection: 'ÖRNEK', rainy_night_pack: 'ÖRNEK', supporter_pack: 'ÖRNEK', bosphorus_night_pack: 'ÖRNEK' }; $('#g-shop').hidden = false; } // for looking at the layout; no real price is made up
  }
  /** The one-time card on the result screen after a win (iap.ts starterDue). Hidden whenever it is not due. */
  offer(won: boolean): void {
    const card = $('#f-offer'), p = PACKS[0], s = this.save(), due = starterDue(won, this.prices.starter_pack, ownedPacks(), !!store.getItem(SEEN), s); card.hidden = !due; if (!due) return;
    store.setItem(SEEN, '1'); mark('offer');
    $('#o-head').textContent = T.offerHead; $('#o-name').textContent = say(p.name); $('#o-what').textContent = [...p.cars.map(c => FLEET[c].name), T.nPaints(p.paints.length)].join(' + ');
    const buy = $<HTMLButtonElement>('#o-buy'), close = $<HTMLButtonElement>('#o-close'); buy.textContent = this.prices.starter_pack!; buy.ariaLabel = `${say(p.name)}, ${buy.textContent}`; close.ariaLabel = T.close;
    buy.onclick = () => { card.hidden = true; this.waiting = true; this.note = ''; iap('buy', p.sku); this.paint(); show($<HTMLDialogElement>('#d-shop')); }; close.onclick = () => { card.hidden = true; };
  }
  private open(): void { mark('shop'); this.note = ''; this.paint(); show($<HTMLDialogElement>('#d-shop')); }
  private paint(): void {
    const mine = ownedPacks();
    $('#h-list').replaceChildren(...PACKS.filter(p => this.prices[p.sku] || mine.includes(p.sku)).map(p => {
      const li = document.createElement('li'), name = document.createElement('b'), what = document.createElement('span'), dots = document.createElement('p'), b = document.createElement('button'), s = this.save(), own = mine.includes(p.sku) || nothingNew(s, p);
      name.textContent = say(p.name); what.textContent = [...p.cars.map(c => `${s.cars[c] ? '✓ ' : ''}${FLEET[c].name}`), ...(p.looks ? [T.themeWhat] : []), ...(p.paints.length ? [T.nPaints(p.paints.length)] : [])].join(' + ');
      for (const [hex, tr, en] of p.paints) { const i = document.createElement('i'); i.style.setProperty('--c', hex); i.title = say({ tr, en }); dots.append(i); }
      b.className = own ? 'line' : 'main'; b.textContent = own ? `✓ ${T.owned}` : this.prices[p.sku]!; b.disabled = own || this.waiting; b.ariaLabel = `${name.textContent}, ${b.textContent}`; b.onclick = () => { this.waiting = true; this.note = ''; iap('buy', p.sku); this.paint(); };
      li.append(name, what, dots, b); return li;
    }));
    $('#h-note').textContent = this.waiting ? T.shopWait : this.note; $<HTMLButtonElement>('#h-restore').disabled = this.waiting;
  }
}
