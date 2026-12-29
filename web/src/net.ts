/**
 * Online racing without a server. Each phone drives its own car and tells the others where it is; the lowest player id is
 * the host, who picks the race and drives the fill-in rivals. No DOM apart from the two transports, so the rules run in tests.
 */
import { FLEET, type CarId } from './car/fleet';
import { readLook, type Look, type RaceEvent } from './career';
import { PLACES, type PlaceId } from './race/place';
import type { CarSim, Race, Rival, Spec } from './race/sim';
import { TURN } from './race/sim';

export interface Transport {
  readonly me: string;
  send(data: Uint8Array, reliable: boolean): void;
  onMessage(cb: (from: string, data: Uint8Array) => void): void;
  onPeer(cb: (id: string, joined: boolean, name: string) => void): void;
  /** Matchmaking could not happen: 'cancel' by the player, anything else is a fault. */
  onFail?(cb: (why: string) => void): void;
  close(): void;
}

/** Two pages of one browser, for testing and for the automated race. */
export class BroadcastTransport implements Transport {
  readonly me = Math.random().toString(36).slice(2, 10);
  private readonly ch: BroadcastChannel; private readonly seen = new Map<string, number>(); private readonly timer: ReturnType<typeof setInterval>;
  private msg: (from: string, data: Uint8Array) => void = () => undefined; private peer: (id: string, joined: boolean, name: string) => void = () => undefined;
  constructor(private readonly name: string, room = 'se.online') {
    this.ch = new BroadcastChannel(room);
    this.ch.onmessage = ({ data: m }) => {
      if (typeof m?.from !== 'string' || m.from === this.me) return;
      if (m.bye) return this.drop(m.from);
      const fresh = !this.seen.has(m.from); if (fresh && this.seen.size >= 3) return; this.seen.set(m.from, Date.now());
      if (fresh) { this.hi(); this.peer(m.from, true, cleanName(m.name)); }
      if (m.data instanceof Uint8Array) this.msg(m.from, m.data);
    };
    // A page that closes without a word is forgotten after a few missed calls
    this.timer = setInterval(() => { this.hi(); for (const [id, at] of this.seen) if (Date.now() - at > 4000) this.drop(id); }, 500);
    globalThis.addEventListener?.('pagehide', () => this.close(), { once: true }); this.hi();
  }
  private hi(): void { this.ch.postMessage({ from: this.me, name: this.name }); }
  private drop(id: string): void { if (this.seen.delete(id)) this.peer(id, false, ''); }
  send(data: Uint8Array): void { try { this.ch.postMessage({ from: this.me, name: this.name, data }); } catch { /* closed */ } }
  onMessage(cb: (from: string, data: Uint8Array) => void): void { this.msg = cb; }
  onPeer(cb: (id: string, joined: boolean, name: string) => void): void { this.peer = cb; }
  close(): void { clearInterval(this.timer); try { this.ch.postMessage({ from: this.me, bye: true }); this.ch.close(); } catch { /* twice */ } }
}

// ---------- the app's side: ios/GameCenter.swift
type Bridge = { postMessage(m: unknown): void };
export type FromApp = { type?: unknown; me?: unknown; id?: unknown; name?: unknown; data?: unknown; why?: unknown; n?: unknown; place?: unknown; scope?: unknown; state?: unknown; rows?: unknown };
const bridge = (): Bridge | undefined => (globalThis as { webkit?: { messageHandlers?: { gc?: Bridge } } }).webkit?.messageHandlers?.gc;
export const nativeReady = (): boolean => !!bridge();
export const gc = (m: object): void => bridge()?.postMessage(m);
const ears = new Set<(e: FromApp) => void>();
/** Every event of the app, to whoever listens. Nothing in it is trusted: the readers below check each field. */
export const listen = (f: (e: FromApp) => void): (() => void) => {
  (globalThis as { __gc?: (e: unknown) => void }).__gc = e => { if (e && typeof e === 'object') for (const l of [...ears]) l(e as FromApp); };
  ears.add(f); return () => void ears.delete(f);
};
/** A name from another player: no control or direction-override characters, and short. It only ever reaches textContent. */
export const cleanName = (x: unknown): string => (typeof x === 'string' ? x.replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, '').slice(0, 24) : '');
export const playerId = (x: unknown): string => (typeof x === 'string' && x.length <= 80 ? x : '');
/** A small JPEG made by the app, as a data URL; anything else is refused. */
export const photoUrl = (x: unknown): string | undefined => (typeof x === 'string' && x.length <= 24_000 && /^[A-Za-z0-9+/]+={0,2}$/.test(x) ? `data:image/jpeg;base64,${x}` : undefined);

export type Scope = 'world' | 'friends';
export interface Row { rank: number; id: string; name: string; cs: number; me: boolean; }
export interface Board { place: PlaceId; scope: Scope; state: 'ok' | 'signin' | 'offline'; rows: Row[]; }
const within = (x: unknown, max: number): x is number => Number.isInteger(x) && (x as number) >= 1 && (x as number) <= max;
/** A leaderboard answer, rebuilt field by field; a row that is not sane is left out. Times are whole hundredths, under an hour. */
export const readBoard = (e: FromApp): Board | null => {
  if (e.type !== 'board' || typeof e.place !== 'string' || !Object.hasOwn(PLACES, e.place) || (e.scope !== 'world' && e.scope !== 'friends') || (e.state !== 'ok' && e.state !== 'signin' && e.state !== 'offline')) return null;
  const rows: Row[] = [];
  for (const r of Array.isArray(e.rows) ? e.rows.slice(0, 40) : []) if (r && within(r.rank, 1e9) && within(r.cs, 360_000)) rows.push({ rank: r.rank, cs: r.cs, id: playerId(r.id), name: cleanName(r.name) || '?', me: r.me === true });
  return { place: e.place as PlaceId, scope: e.scope, state: e.state, rows: rows.sort((a, b) => a.rank - b.rank) };
};

export class NativeTransport implements Transport {
  me = '';
  private msg: (from: string, data: Uint8Array) => void = () => undefined; private peer: (id: string, joined: boolean, name: string) => void = () => undefined; private fail: (why: string) => void = () => undefined; private readonly deaf: () => void;
  /** Signs in if needed and starts looking; the waiting room is our own. */
  constructor() {
    this.deaf = listen(e => {
      const id = playerId(e.id);
      if (e.type === 'me') this.me = playerId(e.me);
      else if (e.type === 'join' && id) this.peer(id, true, cleanName(e.name));
      else if (e.type === 'left' && id) this.peer(id, false, '');
      else if (e.type === 'msg' && id && typeof e.data === 'string' && e.data.length < 1200) { try { this.msg(id, Uint8Array.from(atob(e.data), c => c.charCodeAt(0))); } catch { /* not base64 */ } }
      else if (e.type === 'fail') this.fail(String(e.why ?? ''));
    });
    gc({ cmd: 'find', max: 4 });
  }
  send(data: Uint8Array, reliable: boolean): void { gc({ cmd: 'send', reliable, data: btoa(String.fromCharCode(...data)) }); }
  onMessage(cb: (from: string, data: Uint8Array) => void): void { this.msg = cb; }
  onPeer(cb: (id: string, joined: boolean, name: string) => void): void { this.peer = cb; }
  onFail(cb: (why: string) => void): void { this.fail = cb; }
  close(): void { this.deaf(); gc({ cmd: 'leave' }); }
}
/** Which finished races go on a place's leaderboard: the same road over the same two laps, in your own car. */
export const ranked = (e: RaceEvent, career: boolean): boolean => e.laps === 2 && !e.car && (e.mode === 'time' || (career && e.mode === 'circuit'));
export const postTime = (place: PlaceId, seconds: number): void => { if (seconds > 0 && seconds < 3600) gc({ cmd: 'score', place, cs: Math.round(seconds * 100) }); };
/** The weekly trial's time goes to its own board, se.weekly: a recurring leaderboard that the owner sets to reset every Monday 00:00 UTC. Until it exists Game Center drops the score. */
export const postWeekly = (seconds: number, board: 'weekly' | 'weekly2' = 'weekly'): void => { if (seconds > 0 && seconds < 3600) gc({ cmd: 'score', place: board, cs: Math.round(seconds * 100) }); };

// ---------- packets
export interface State { slot: number; t: number; x: number; z: number; h: number; vx: number; vz: number; prog: number; done: number; steer: number; drift: number; brake: boolean; boost: boolean; /** metres of the wheels above the road */ y: number; /** a full turn under way: 1 one way round, -1 the other; a nitro burst running */ turn?: number; burst?: boolean; }
const MAGIC = 1, SIZE = 38;
export const packState = (s: State): Uint8Array => {
  const b = new Uint8Array(SIZE), v = new DataView(b.buffer); b[0] = MAGIC; b[1] = s.slot;
  [s.t, s.x, s.z, s.h, s.vx, s.vz, s.prog, s.done].forEach((f, i) => v.setFloat32(2 + i * 4, f));
  v.setInt8(34, Math.round(Math.max(-1, Math.min(1, s.steer)) * 127)); b[35] = Math.round(Math.max(0, Math.min(1, s.drift)) * 255); b[36] = (s.brake ? 1 : 0) | (s.boost ? 2 : 0) | (s.turn ? (s.turn > 0 ? 4 : 12) : 0) | (s.burst ? 16 : 0); b[37] = Math.round(Math.max(0, Math.min(5, s.y)) * 50); return b;
};
/** Null for anything that is not exactly a sane state packet. */
export const readState = (b: Uint8Array): State | null => {
  if (b.length !== SIZE || b[0] !== MAGIC || b[1] > 3 || b[36] > 31) return null;
  const v = new DataView(b.buffer, b.byteOffset, SIZE), f = Array.from({ length: 8 }, (_, i) => v.getFloat32(2 + i * 4)), [t, x, z, h, vx, vz, prog, done] = f, steer = v.getInt8(34) / 127;
  if (!f.every(Number.isFinite) || t < -10 || t > 3600 || Math.abs(x) > 5000 || Math.abs(z) > 5000 || Math.abs(h) > 1e4 || Math.abs(vx) > 150 || Math.abs(vz) > 150 || Math.abs(prog) > 1e5 || done < 0 || done > 3600 || steer < -1) return null;
  return { slot: b[1], t, x, z, h, vx, vz, prog, done, steer, drift: b[35] / 255, brake: !!(b[36] & 1), boost: !!(b[36] & 2), turn: b[36] & 4 ? (b[36] & 8 ? -1 : 1) : 0, burst: !!(b[36] & 16), y: b[37] / 50 };
};

/** The language the phones speak: raise it whenever a message changes. A friend invite passes the player group by, so everyone says it. */
export const TALK = 5; // 5: a race or a drift, and each phone's drift score
export type Event =
  | { t: 'hello'; v?: number; car: CarId; paint: string; look?: Look; ready?: boolean; place?: PlaceId; sky?: Sky; kind?: Kind }
  | { t: 'start'; seed: number; place: PlaceId; sky: Sky; ids: string[]; kind?: Kind }
  | { t: 'score'; s: number }
  | { t: 'loaded' } | { t: 'go' } | { t: 'ping'; n: number } | { t: 'pong'; n: number } | { t: 'bye' };
/** The weathers offered to a player; rain falls at night. */
export type Sky = 'night' | 'sunset' | 'rain';
export const SKIES: Sky[] = ['night', 'sunset', 'rain'];
/** What the room races: a race to the line, or a drift where the best score wins. */
export type Kind = 'race' | 'drift';
export const KINDS: Kind[] = ['race', 'drift'];
const isKind = (x: unknown): x is Kind => KINDS.includes(x as Kind);
const isPlace = (x: unknown): x is PlaceId => typeof x === 'string' && Object.hasOwn(PLACES, x), isSky = (x: unknown): x is Sky => SKIES.includes(x as Sky);
export const packEvent = (e: Event): Uint8Array => new TextEncoder().encode(JSON.stringify(e));
/** Events are short JSON; every field is checked and rebuilt, nothing is passed through. */
export const readEvent = (b: Uint8Array): Event | null => {
  if (b.length > 600 || b[0] !== 123) return null;
  let m: Record<string, unknown>; try { m = JSON.parse(new TextDecoder().decode(b)); } catch { return null; }
  const int = (x: unknown, max: number): x is number => Number.isInteger(x) && (x as number) >= 0 && (x as number) <= max;
  if (m.t === 'loaded' || m.t === 'go' || m.t === 'bye') return { t: m.t };
  if ((m.t === 'ping' || m.t === 'pong') && int(m.n, 1e9)) return { t: m.t, n: m.n };
  if (m.t === 'hello' && typeof m.car === 'string' && Object.hasOwn(FLEET, m.car) && typeof m.paint === 'string' && /^#[0-9a-f]{6}$/i.test(m.paint)) {
    const look = readLook(m.look).look; if (look) { delete look.plate; delete look.had; } // a stranger writes nothing on screen
    return { t: 'hello', ...(int(m.v, 1e6) ? { v: m.v } : {}), car: m.car as CarId, paint: m.paint, ...(look ? { look } : {}), ...(m.ready === true ? { ready: true } : {}), ...(isPlace(m.place) ? { place: m.place } : {}), ...(isSky(m.sky) ? { sky: m.sky } : {}), ...(isKind(m.kind) ? { kind: m.kind } : {}) };
  }
  if (m.t === 'start' && int(m.seed, 1e9) && isPlace(m.place) && isSky(m.sky) && Array.isArray(m.ids) && m.ids.length >= 1 && m.ids.length <= 4 && m.ids.every(i => typeof i === 'string' && i.length <= 80) && new Set(m.ids).size === m.ids.length)
    return { t: 'start', seed: m.seed, place: m.place, sky: m.sky, ids: m.ids as string[], ...(isKind(m.kind) ? { kind: m.kind } : {}) };
  if (m.t === 'score' && int(m.s, 1e7)) return { t: 'score', s: m.s };
  return null;
};

// ---------- a remote car, shown a little in the past
export const DELAY = 0.12, AHEAD = 0.25, RATE = 1 / 15;
const turn = (a: number, b: number, k: number): number => a + Math.atan2(Math.sin(b - a), Math.cos(b - a)) * k;
export class Buffer {
  private readonly q: State[] = []; private off?: number;
  /** now: the receiver's clock. Late and doubled packets find their place or are dropped. */
  push(s: State, now: number): void {
    const last = this.q[this.q.length - 1]; if (last && s.t <= last.t - 1) return;
    let i = this.q.length; while (i && this.q[i - 1].t > s.t) i--; if (i && this.q[i - 1].t === s.t) return; this.q.splice(i, 0, s); if (this.q.length > 24) this.q.shift();
    // The sender's clock against ours: the quickest packet is the truest, and it drifts down slowly if the line gets slower
    const off = s.t - now; this.off = this.off === undefined || off > this.off ? off : this.off + (off - this.off) * 0.02;
  }
  at(now: number): State | undefined {
    const q = this.q; if (!q.length) return; const t = now + this.off! - DELAY;
    let i = q.length - 1; while (i >= 0 && q[i].t > t) i--;
    if (i < 0) return q[0];
    const a = q[i], b = q[i + 1];
    if (!b) { const d = Math.min(AHEAD, t - a.t); return { ...a, x: a.x + a.vx * d, z: a.z + a.vz * d, prog: a.prog + Math.hypot(a.vx, a.vz) * d }; }
    const k = (t - a.t) / (b.t - a.t), mix = (u: number, v: number): number => u + (v - u) * k;
    return { ...a, t, x: mix(a.x, b.x), z: mix(a.z, b.z), h: turn(a.h, b.h, k), y: mix(a.y, b.y), vx: mix(a.vx, b.vx), vz: mix(a.vz, b.vz), prog: mix(a.prog, b.prog), steer: mix(a.steer, b.steer), drift: mix(a.drift, b.drift), done: b.done };
  }
}

// ---------- the session
export interface Peer { name: string; car?: CarId; paint?: string; look?: Look; ready?: boolean; place?: PlaceId; sky?: Sky; kind?: Kind; /** drift: its score once it has finished */ score?: number; buf: Buffer; heard: number; loaded: boolean; }
export interface Me { car: CarId; paint: string; look?: Look; ready?: boolean; place?: PlaceId; sky?: Sky; kind?: Kind; }
export interface Setup { seed: number; place: PlaceId; sky: Sky; /** humans, in grid order */ ids: string[]; kind?: Kind; }
/** Everyone drives the same figures online: cars and looks differ, speed does not. */
export const ONLINE_SPEC: Spec = FLEET.kagero.spec;
export const onlineEvent = (place: PlaceId, sky: Sky, kind: Kind = 'race'): RaceEvent => ({ mode: kind === 'drift' ? 'drift' : 'circuit', id: 'online', chapter: 0, name: { tr: 'Online Yarış', en: 'Online Race' }, laps: 2, place, time: sky === 'sunset' ? 'sunset' : 'night', rain: sky === 'rain', skills: [0.93, 0.91, 0.89], power: 1, purse: [0, 0, 0, 0], stars: 0, clean: 2 });
const GRID = [[-10, -3.2], [-17, 3.2], [-24, -3.2], [-31, 3.2]], TIMEOUT = 5;

export class Session {
  readonly peers = new Map<string, Peer>(); setup?: Setup;
  onchange: () => void = () => undefined; onstart: (s: Setup) => void = () => undefined; onleft: (name: string) => void = () => undefined; onfail: (why: string) => void = () => undefined;
  // the race in progress
  private race?: Race; private slots: (string | null)[] = []; private cars: CarSim[] = []; private bots: (Rival | undefined)[] = [];
  private startAt = Infinity; private resting = false; private loadedAt = 0; private sent = 0; private rtt = 0.1; private pinged = 0; private readonly from = new Map<number, Buffer>(); private dead = false;
  constructor(private readonly tr: Transport, readonly mine: Me, private readonly now: () => number = () => performance.now() / 1000) {
    tr.onPeer((id, joined, name) => { if (joined) { if (this.setup || this.peers.size >= 3) return; this.peers.set(id, { name, buf: new Buffer(), heard: this.now(), loaded: false }); this.say({ t: 'hello', v: TALK, ...this.mine }); } else this.drop(id); this.onchange(); });
    tr.onMessage((from, data) => this.take(from, data)); tr.onFail?.(why => this.onfail(why));
  }
  get me(): string { return this.tr.me; }
  get host(): boolean { return [...this.peers.keys()].every(id => this.me < id); }
  get running(): boolean { return this.now() >= this.startAt; }
  /** Everyone in the lobby has said which car they bring. */
  get ready(): boolean { return this.peers.size > 0 && [...this.peers.values()].every(p => p.car); }
  private say(e: Event): void { this.tr.send(packEvent(e), true); }
  /** My ready flag and votes, told to everyone. */
  update(patch: Partial<Me>): void { Object.assign(this.mine, patch); this.say({ t: 'hello', v: TALK, ...this.mine }); this.onchange(); }
  /** At least two, and everyone has said they are ready. */
  get all(): boolean { return this.ready && !!this.mine.ready && [...this.peers.values()].every(p => p.ready); }
  /** The most voted place and weather; a tie goes to the host's own choice, then to the first. */
  tally(): { place: PlaceId; sky: Sky; kind: Kind } {
    const votes = [this.mine, ...this.peers.values()], host = [...this.peers].find(([id]) => id < this.me && this.isHost(id))?.[1] ?? this.mine;
    const top = <V>(list: V[], own: V | undefined, pick: (v: { place?: PlaceId; sky?: Sky; kind?: Kind }) => V | undefined): V => { const n = (x: V): number => votes.filter(v => pick(v) === x).length + (x === own ? 0.5 : 0); return list.reduce((a, b) => (n(b) > n(a) ? b : a)); };
    return { place: top(Object.keys(PLACES) as PlaceId[], host.place, v => v.place), sky: top(SKIES, host.sky, v => v.sky), kind: top(KINDS, host.kind, v => v.kind) };
  }
  /** Host only. */
  start(place: PlaceId, sky: Sky, kind: Kind = 'race', seed = 1 + Math.floor(Math.random() * 1e6)): void {
    if (!this.host || !this.ready || this.setup) return;
    this.setup = { seed, place, sky, kind, ids: [this.me, ...this.peers.keys()].sort() }; this.say({ t: 'start', ...this.setup }); this.begun();
  }
  private begun(): void { this.mine.ready = false; for (const p of this.peers.values()) p.ready = false; this.onstart(this.setup!); }
  /** Back to the waiting room with the same people; the finished race stands still behind it. */
  /** Drift: my score at the line, told to the others (twice, a second apart, in case one is lost). */
  tellScore(score: number): void { const s = Math.max(0, Math.min(1e7, Math.round(score))); this.say({ t: 'score', s }); setTimeout(() => this.say({ t: 'score', s }), 1000); }
  onscore: () => void = () => {};
  rematch(): void { for (const p of this.peers.values()) p.score = undefined; this.resting = true; this.setup = undefined; this.startAt = 0; this.mine.ready = false; this.say({ t: 'hello', v: TALK, ...this.mine }); }
  /** Whether a car of the race is driven by the computer. */
  bot(c: CarSim): boolean { return this.slots[this.slotOf.get(c)!] === null; }
  private take(from: string, data: Uint8Array): void {
    const p = this.peers.get(from); if (!p) return; p.heard = this.now();
    const s = readState(data);
    if (s) { // a car is moved only by its owner, a rival only by the host
      const owner = this.slots[s.slot]; if (owner === undefined || (owner === null ? !this.isHost(from) : owner !== from)) return;
      let b = this.from.get(s.slot); if (!b) this.from.set(s.slot, b = new Buffer()); b.push(s, this.now());
      const c = this.cars.find(o => this.slotOf.get(o) === s.slot); if (c && s.done) c.done = s.done; // a finish is not shown late: it decides the places
      return;
    }
    const e = readEvent(data); if (!e) return;
    if (e.t === 'hello') { if (e.v !== TALK) return this.drop(from); /* an older game: its cars would stand still here */ Object.assign(p, { car: e.car, paint: e.paint, look: e.look, ready: e.ready, place: e.place, sky: e.sky, kind: e.kind }); this.onchange(); }
    else if (e.t === 'start') { if (this.setup || !this.isHost(from) || !e.ids.includes(this.me) || !e.ids.every(i => i === this.me || this.peers.has(i))) return; this.setup = { seed: e.seed, place: e.place, sky: e.sky, kind: e.kind ?? 'race', ids: e.ids }; this.rtt = 9; this.begun(); }
    else if (e.t === 'score') { p.score = e.s; this.onscore(); }
    else if (e.t === 'ping') this.say({ t: 'pong', n: e.n });
    else if (e.t === 'pong') { const d = ((Math.round(this.now() * 1000) % 1e9) - e.n) / 1000; if (d >= 0) this.rtt = Math.min(this.rtt, d); } // the quickest answer: the others were held up by loading
    else if (e.t === 'loaded') p.loaded = true;
    else if (e.t === 'go') { if (this.isHost(from) && this.startAt === Infinity) this.startAt = this.now() + Math.max(0, 0.6 - Math.min(this.rtt, 0.4) / 2); }
    else if (e.t === 'bye') this.drop(from);
  }
  private isHost(id: string): boolean { return id < this.me && [...this.peers.keys()].every(o => id <= o); }

  /** Who is on the grid for this phone: the others in grid order, the player last. Rivals carry no id. */
  grid(): { peer: string | null; car: CarId; paint: string; look?: Look; name: string }[] {
    const ids = this.setup!.ids, fill: CarId[] = ['falke', 'lumessa', 'halcyon'], paints = ['#c8780c', '#c4c6c8', '#0f4a45'], names = ['Poyraz', 'Lodos', 'Karayel'];
    const all = [0, 1, 2, 3].map(g => { const id = ids[g] ?? null, p = id ? this.peers.get(id) : undefined, k = g - ids.length;
      return id === this.me ? { peer: id, ...this.mine, name: '' } : id ? { peer: id, car: p?.car ?? 'kagero', paint: p?.paint ?? '#c4c6c8', look: p?.look, name: p?.name || '?' } : { peer: id, car: fill[k], paint: paints[k], name: names[k] }; });
    return [...all.filter(c => c.peer !== this.me), ...all.filter(c => c.peer === this.me)];
  }
  /** Takes the race over once it is built: common grid places, and only our own cars are simulated here. */
  attach(race: Race): void {
    const grid = this.grid(), ids = this.setup!.ids; this.race = race; this.cars = [...race.cars]; this.from.clear(); this.round.clear(); this.resting = false; this.startAt = Infinity; this.loadedAt = this.now(); this.sent = 0;
    this.bots = race.cars.map((_, i) => race.rivals[i]);
    this.slots = [];
    grid.forEach((who, i) => { const g = who.peer ? ids.indexOf(who.peer) : ids.length + ['Poyraz', 'Lodos', 'Karayel'].indexOf(who.name); this.slots[g] = who.peer; const c = race.cars[i], [s, d] = GRID[g]; c.place(race.track, s, d); c.lap = -1; this.slotOf.set(c, g); });
    for (const id of ids) if (id !== this.me && !this.peers.has(id)) this.gone(id); // left while loading
    this.say({ t: 'loaded' });
  }
  private readonly slotOf = new Map<CarSim, number>();
  /** Other players' cars whose full turn has been shown already. */
  private readonly round = new Set<CarSim>();
  /** Simulated on this phone: the player, and as host the rivals. */
  private local(c: CarSim): boolean { return c === this.race!.player || (this.slots[this.slotOf.get(c)!] === null && this.host); }
  /** How far the race clock is behind the shared start: both phones count the same seconds, however fast they draw. */
  lag(): number { return this.running && this.startAt > 0 ? -3.6 + this.now() - this.startAt - this.race!.clock : NaN; }
  /** One physics step: the race moves our cars, the others are placed from what their owners said. */
  step(dt: number, inp: Parameters<Race['step']>[1]): void {
    if (this.resting) return;
    const R = this.race!, host = this.host, here = this.cars.filter(c => this.local(c) && !c.out);
    R.rivals.splice(0, R.rivals.length, ...this.bots.filter((b): b is Rival => !!b && host && this.slots[this.slotOf.get(b.car)!] === null));
    const mine = here.filter(c => c !== R.player); // the computer's cars, which the host drives: another player's burst and full turn reach them here
    for (const c of this.cars) if (!this.local(c) && !c.out) { const was = c.bursts; this.place(c, dt); if (c.bursts !== was) R.blow(c, mine); if (c.turning > 0) R.whirl(c, mine); }
    R.live = here; R.step(dt, inp); R.live = this.cars.filter(c => !c.out);
    this.soft(dt);
  }
  private place(c: CarSim, dt: number): void {
    const s = this.from.get(this.slotOf.get(c)!)?.at(this.now()); if (!s) return; const R = this.race!, T = R.track, v = Math.hypot(s.vx, s.vz), was = c.speed, rate = Math.atan2(Math.sin(s.h - c.h), Math.cos(s.h - c.h)) / dt;
    c.x = s.x; c.z = s.z; c.y = s.y; c.h = s.h; c.vx = s.vx; c.vz = s.vz; c.steer = s.steer; c.drift = c.slip = s.drift; c.braking = s.brake; c.boosting = s.boost;
    if (!s.turn) this.round.delete(c); else if (!this.round.has(c)) { this.round.add(c); c.turning = TURN.time; c.turnWay = s.turn; c.turns++; }
    if (c.turning > 0) c.comeRound(dt);
    if (s.burst && c.burst <= 0) c.bursts++; c.burst = s.burst ? 1 : 0;
    const n = T.near(s.x, s.z, c.idx); c.idx = n.i; c.s = n.s; c.d = n.d; c.lap = Math.round((s.prog - n.s) / T.length);
    c.roll += (v * dt) / 0.372; c.longG += ((v - was) / dt / 9.81 - c.longG) * Math.min(1, dt * 4); c.latG += ((-rate * v) / 9.81 - c.latG) * Math.min(1, dt * 4); c.rev = Math.min(1, 0.2 + v / c.spec.top); c.throttle = 1;
  }
  /** Nobody can shove anybody: whoever is behind eases aside, the car in front feels nothing, and no speed is passed on. */
  private soft(dt: number): void {
    const R = this.race!;
    for (const me of R.live) {
      if (!this.local(me)) continue;
      for (const o of R.live) {
        if (o === me || this.local(o) || Math.abs(me.x - o.x) + Math.abs(me.z - o.z) > 9 || Math.abs(me.y - o.y) > 0.9 || me.progress(R.track) > o.progress(R.track)) continue;
        for (const p of [1.3, -1.3]) for (const k of [1.3, -1.3]) {
          const dx = me.x - Math.sin(me.h) * p - o.x + Math.sin(o.h) * k, dz = me.z - Math.cos(me.h) * p - o.z + Math.cos(o.h) * k, d = Math.hypot(dx, dz) || 1e-3; if (d >= 1.9) continue;
          const push = (1.9 - d) * Math.min(1, dt * 6); me.x += (dx / d) * push; me.z += (dz / d) * push;
        }
      }
      me.walls(R.track);
    }
  }
  /** Once a frame: send our cars, start the countdown, drop the silent. */
  tick(): void {
    const R = this.race, now = this.now(); if (!R || this.dead || this.resting) return;
    if (this.startAt === Infinity) {
      if (!this.host && now - this.pinged > 0.2) { this.pinged = now; this.say({ t: 'ping', n: Math.round(now * 1000) % 1e9 }); }
      const all = [...this.peers.values()].every(p => p.loaded);
      if (this.host && (all || now - this.loadedAt > 20)) { this.say({ t: 'go' }); this.startAt = now + 0.6; }
      else if (now - this.loadedAt > 30) this.startAt = now; // no word from the host: better alone than stuck
      for (const p of this.peers.values()) p.heard = now; // loading is silent
      return;
    }
    for (const [id, p] of this.peers) if (now - p.heard > TIMEOUT) this.drop(id);
    if (now - this.sent < RATE) return; this.sent = now;
    for (const c of this.cars) if (this.local(c)) this.tr.send(packState({ slot: this.slotOf.get(c)!, t: R.clock, x: c.x, z: c.z, h: c.h, vx: c.vx, vz: c.vz, prog: c.progress(R.track), done: c.done ?? 0, steer: c.steer, drift: c.drift, brake: c.braking, boost: c.boosting, y: c.y, turn: c.turning > 0 ? c.turnWay : 0, burst: c.burst > 0 }), false);
  }
  private drop(id: string): void {
    const p = this.peers.get(id); if (!p) return; this.peers.delete(id);
    if (this.race && !this.resting) { this.gone(id); this.onleft(p.name); } else if (this.setup) this.setup.ids = this.setup.ids.filter(i => i !== id); else this.onchange();
  }
  /** Their car leaves the road. If they were the host, the next lowest id picks the rivals up where they are. */
  private gone(id: string): void {
    const g = this.slots.indexOf(id), c = this.cars.find(o => this.slotOf.get(o) === g); if (g < 0 || !c) return;
    this.from.delete(g); Object.assign(c, { out: 1, gone: true, x: 1e5, z: 1e5, vx: 0, vz: 0, drift: 0, slip: 0, braking: false, boosting: false }); this.race!.live = this.race!.live.filter(o => o !== c);
  }
  /** Leaving for good: tell the others, and from here on the race on this phone is ours alone. */
  leave(): void {
    if (this.dead) return; this.say({ t: 'bye' }); const ids = [...this.peers.keys()]; for (const id of ids) this.drop(id); this.tr.close(); this.startAt = 0; this.dead = true;
  }
}
