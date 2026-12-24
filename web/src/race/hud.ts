/** Race HUD and result screen (#race, #done). */
import { $, TR } from '../ctx';
import { release } from '../input';
import type { Sound } from '../audio';
import { LAPS, type CarSim, type Race } from './sim';
const T = TR ? { again: 'Tekrar yarış', garage: 'Garaj', lap: 'Tur', win: 'Kazandın', place: (n: number) => `${n}. bitirdin`, go: 'BAS!', last: 'Son tur', best: 'En iyi', final: 'SON TUR', done: 'FİNİŞ', wrong: 'TERS YÖN', brake: 'Fren', draft: 'Rüzgâr koridoru', drift: 'Drift', lost: 'Drift bozuldu', nitro: 'Nitro', you: 'Sen', up: (n: number) => `${n}. sıraya çıktın`, down: (n: number) => `${n}. sıraya düştün`, passed: (w: string) => `${w} geride`, by: (w: string) => `${w} geçti`, score: 'Drift puanı', bestLap: 'En iyi tur' }
  : { again: 'Race again', garage: 'Garage', lap: 'Lap', win: 'You won', place: (n: number) => `You finished ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, go: 'GO!', last: 'Last lap', best: 'Best', final: 'FINAL LAP', done: 'FINISH', wrong: 'WRONG WAY', brake: 'Brake', draft: 'Slipstream', drift: 'Drift', lost: 'Drift lost', nitro: 'Nitro', you: 'You', up: (n: number) => `Up to ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, down: (n: number) => `Down to ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, passed: (w: string) => `${w} behind you`, by: (w: string) => `${w} came past`, score: 'Drift score', bestLap: 'Best lap' };
/** Rival drivers carry the names of Istanbul winds, in grid order. */
const NAMES = ['Poyraz', 'Lodos', 'Karayel'];
$('#again').textContent = T.again; $('#back').textContent = T.garage; $('#lapname').textContent = T.lap; $('#lastname').textContent = T.last; $('#bestname').textContent = T.best; $('#warn').textContent = T.wrong; $('#draft').textContent = T.draft; $('#barname').textContent = T.nitro; $('#brakename').textContent = T.brake;
const map = $<HTMLCanvasElement>('#map'), mc = map.getContext('2d')!, ARC = 2 * Math.PI * 52 * 0.75;
const fmt = (t: number): string => { const m = Math.max(0, t), cs = Math.round(m * 100); return `${Math.floor(cs / 6000)}:${((cs % 6000) / 100).toFixed(2).padStart(5, '0')}`; };
/** Write only what changed: the HUD runs every frame. */
const found = new Map<string, HTMLElement>(), el = <T extends Element = HTMLElement>(id: string): T => { let e = found.get(id); if (!e) found.set(id, (e = $(id))); return e as unknown as T; };
const put = (id: string, s: string): void => { const e = el(id); if (e.textContent !== s) e.textContent = s; };
const flag = (id: string, c: string, on: boolean): void => { el(id).classList.toggle(c, on); };
/** Restart a CSS animation. */
const play = (e: HTMLElement, c: string): void => { e.classList.remove(c); void e.offsetWidth; e.classList.add(c); };

const fresh = () => ({ beat: 4, lap: NaN, lapStart: 0, best: 0, pos: 4, held: 0, call: 0, rank: 0, mapT: 0, wrong: 0, turn: -1, fill: -1,
  drift: 0, grace: 0, time: 0, gain: 0, nitro: 0, total: 0, bank: 0, board: 0 });
let S = fresh();
export const resetHud = (): void => { S = fresh(); for (const id of ['#call', '#drift', '#warn', '#draft', '#lapinfo']) $(id).className = ''; $('#table').textContent = ''; put('#last', '–'); put('#best', '–'); put('#kmh', '0'); };
/** One banner at a time; a weightier one is not talked over. */
const call = (title: string, sub: string, rank: number): void => { if (S.call > 0 && rank < S.rank) return; S.call = 1.9; S.rank = rank; put('#calltitle', title); put('#callsub', sub); const e = $('#call'); e.classList.toggle('big', rank > 1); play(e, 'show'); };

const laps = (race: Race, c: CarSim): void => {
  // A race picked up part way (review runs) has no lap start to measure from
  if (Number.isNaN(S.lap)) { S.lap = c.lap; S.lapStart = race.clock > 1 && c.lap >= 0 ? NaN : 0; return; }
  if (c.lap <= S.lap) return; S.lap = c.lap;
  if (Number.isNaN(S.lapStart)) { S.lapStart = race.clock; if (c.lap >= LAPS) call(T.done, fmt(c.done || race.clock), 3); else if (c.lap === LAPS - 1) call(T.final, '', 3); return; }
  const t = race.clock - S.lapStart, record = !S.best || t < S.best; S.lapStart = race.clock; if (record) S.best = t;
  put('#last', fmt(t)); put('#best', fmt(S.best)); flag('#lapinfo', 'show', true);
  if (c.lap >= LAPS) call(T.done, fmt(c.done || race.clock), 3); else if (c.lap === LAPS - 1) call(T.final, `${T.last} ${fmt(t)}`, 3); else call(fmt(t), record ? T.bestLap : T.last, 1);
};
/** A change of place is announced once it has held for a moment, so side-by-side does not flicker. */
const places = (race: Race, dt: number): void => {
  const now = race.position(); if (race.phase !== 'race' || race.clock < 2.5) { S.pos = now; return; }
  if (now === S.pos) { S.held = 0; return; } if ((S.held += dt) < 0.45) return;
  const up = now < S.pos, other = race.order[up ? now : now - 2], name = other ? NAMES[race.cars.indexOf(other)] ?? '' : '';
  S.pos = now; S.held = 0; call(up ? T.up(now) : T.down(now), name ? (up ? T.passed(name) : T.by(name)) : '', 2); play($('#pos'), up ? 'up' : 'down');
};
/** Points build while the tail is out and pay out when it comes back cleanly; a knock loses them. */
const drift = (c: CarSim, dt: number): void => {
  const e = $('#drift'), sliding = c.drift > 0.15 && c.speed > 12, gained = Math.max(0, c.nitro - S.nitro); S.nitro = c.nitro;
  if (sliding) { if (!S.drift) { S.time = S.gain = 0; } S.grace = 0.4; S.time += dt; S.drift += dt * c.speed * c.drift * 14 * Math.min(4, 1 + Math.floor(S.time / 1.2)); }
  if (S.grace > 0) {
    // the simulation fills nitro while sliding: report exactly what it gave
    if (!c.boosting) S.gain += gained;
    if (c.hit > 0.25) { S.drift = S.grace = 0; e.className = 'lost'; play(e, 'out'); put('#dname', T.lost); put('#dmult', ''); put('#dgain', ''); S.bank = 1.1; return; }
    if (!sliding && (S.grace -= dt) <= 0) {
      if (S.drift > 60) { S.total += Math.round(S.drift / 10) * 10; e.className = 'banked'; play(e, 'out'); put('#dgain', S.gain >= 0.01 ? `+${Math.round(S.gain * 100)}% ${T.nitro}` : ''); S.bank = 1.5; } else e.className = '';
      S.drift = S.grace = 0; return;
    }
    if (S.drift > 20) { if (!e.classList.contains('live')) { e.className = 'live'; put('#dname', T.drift); put('#dgain', ''); } put('#dscore', String(Math.round(S.drift / 10) * 10)); const m = Math.min(4, 1 + Math.floor(S.time / 1.2)); put('#dmult', m > 1 ? `×${m}` : ''); }
  } else if (S.bank > 0 && (S.bank -= dt) <= 0) e.className = '';
};
const minimap = (race: Race, c: CarSim): void => {
  const t = race.track, X = (x: number): number => 14 + (x + 16) * 0.46, Z = (z: number): number => 12 + (z + 604) * 0.235;
  mc.clearRect(0, 0, 140, 260); mc.beginPath(); for (let i = 0; i <= t.n; i += 6) mc.lineTo(X(t.x[i % t.n]), Z(t.z[i % t.n])); mc.closePath(); mc.strokeStyle = 'rgba(8,10,16,.7)'; mc.lineWidth = 11; mc.stroke(); mc.strokeStyle = 'rgba(255,255,255,.85)'; mc.lineWidth = 4; mc.stroke();
  mc.fillStyle = '#fff'; mc.fillRect(X(t.x[0]) - 8, Z(t.z[0]) - 2, 16, 4); // start line
  for (const v of race.cars) if (v !== c) { mc.beginPath(); mc.arc(X(v.x), Z(v.z), 5.5, 0, 7); mc.fillStyle = '#ffc35c'; mc.fill(); }
  // our car is an arrow, so the way we face is plain
  mc.save(); mc.translate(X(c.x), Z(c.z)); mc.rotate(Math.atan2(-Math.sin(c.h) * 0.46, Math.cos(c.h) * 0.235)); mc.beginPath(); mc.moveTo(0, -13); mc.lineTo(9, 9); mc.lineTo(0, 4); mc.lineTo(-9, 9); mc.closePath(); mc.fillStyle = '#ff3b30'; mc.strokeStyle = '#fff'; mc.lineWidth = 2; mc.fill(); mc.stroke(); mc.restore();
};
/** All four drivers. Those still on the road show an estimate until they cross the line. */
const results = (race: Race): void => {
  const list = $('#table'), goal = LAPS * race.track.length, lead = race.order[0].done;
  while (list.children.length < race.order.length) { const li = document.createElement('li'); li.append(document.createElement('i'), document.createElement('span'), document.createElement('b'), document.createElement('em')); list.append(li); }
  race.order.forEach((v, i) => {
    const li = list.children[i], [n, who, time, gap] = li.children, mine = v === race.player, at = v.done || race.clock + Math.max(0, goal - v.progress(race.track)) / Math.max(30, v.speed);
    li.className = mine ? 'me' : ''; n.textContent = String(i + 1); who.textContent = mine ? T.you : NAMES[race.cars.indexOf(v)] ?? ''; time.textContent = v.done ? fmt(v.done) : '…'; gap.textContent = i ? `${v.done ? '+' : '≈ +'}${Math.max(0, at - lead).toFixed(v.done ? 2 : 1)}` : '';
  });
};

export const hud = (race: Race, sound: Sound, dt: number): void => {
  const c = race.player, rev = c.rev, grid = race.phase === 'grid';
  put('#kmh', String(Math.round(c.speed * 3.6))); put('#pos', String(race.position())); put('#lap', `${Math.min(LAPS, Math.max(1, c.lap + 1))}/${LAPS}`); put('#time', fmt(c.done || race.clock)); put('#gear', grid ? 'N' : String(c.gear)); flag('#gear', 'shift', !grid && c.shift < 0.22);
  // the dial and the bar move in steps too small to see, so the page is only touched when they do
  const turn = Math.round(rev * 200), fill = Math.round(c.nitro * 400);
  if (turn !== S.turn) { S.turn = turn; const dial = el<SVGCircleElement>('#rev'); dial.style.strokeDashoffset = String(ARC * (1 - turn / 200)); dial.style.stroke = turn > 180 ? '#ff4a3a' : '#fff'; }
  if (fill !== S.fill) { S.fill = fill; el('#fill').style.transform = `scaleX(${fill / 400})`; }
  flag('#nitro', 'ready', c.nitro > 0.25); flag('#bar', 'boost', c.boosting); flag('#bar', 'low', c.nitro < 0.12);
  const cd = Math.ceil(-race.clock); if (grid && cd < S.beat && cd <= 3 && cd >= 1) { S.beat = cd; const e = $('#count'); e.textContent = String(cd); play(e, 'pop'); sound.shot('countdown_beep', 0.7); }
  if (!grid && S.beat > 0) { S.beat = 0; if (race.clock < 2) { const e = $('#count'); e.textContent = T.go; play(e, 'pop'); sound.shot('countdown_go', 0.8); } }
  if (S.call > 0) S.call -= dt;
  laps(race, c); places(race, dt); drift(c, dt);
  const draft = race.phase === 'race' && c.draft > 0.3 && c.speed > 25; flag('#draft', 'show', draft);
  // Wrong way: travelling, or pointing, against the road for a moment
  const i = c.idx % race.track.n, tx = race.track.tx[i], tz = race.track.tz[i], against = race.phase === 'race' && (c.vx * tx + c.vz * tz < -5 || (-Math.sin(c.h) * tx - Math.cos(c.h) * tz < -0.5 && c.speed > 3));
  S.wrong = against ? S.wrong + dt : 0; flag('#warn', 'show', S.wrong > 0.8);
  if (race.phase === 'finish' && document.body.dataset.mode === 'race' && race.clock > c.done + 1.6) {
    document.body.dataset.mode = 'done'; release(); $('#result').textContent = race.result === 1 ? T.win : T.place(race.result); flag('#done', 'won', race.result === 1);
    put('#rtime', `${S.best ? `${T.bestLap} ${fmt(S.best)}` : ''}${S.total ? `   ${T.score} ${S.total}` : ''}`); S.board = 0;
  }
  if (document.body.dataset.mode === 'done' && (S.board -= dt) < 0) { S.board = 0.25; results(race); }
  if ((S.mapT -= dt) < 0) { S.mapT = 0.06; minimap(race, c); }
};
