/** Race HUD (#race). What comes after the line is in screens/screens.ts. */
import { seen } from './world/hills';
import { speed, speedUnit } from '../units';
import { Vector3 } from 'three';
import { $, cam, touch } from '../ctx';
import { LANG, LOCALE, say, table } from '../lang';
import { release } from '../input';
import type { Sound } from '../audio';
import { freePay } from '../career';
import { ghostAt, ghostTime } from './modes';
import { CHASE_TIME } from './police';
import { Teacher, type Lesson } from './teach';
import { settings } from '../screens/settings';
import { DRAG, type CarSim, type Race } from './sim';
const tr = { lap: 'Tur', togo: 'Kalan', go: 'BAS!', last: 'Son tur', best: 'En iyi', final: 'SON TUR', done: 'FİNİŞ', wrong: 'TERS YÖN', brake: 'Fren', draft: 'Rüzgâr koridoru', drift: 'Drift', lost: 'Drift bozuldu', nitro: 'Nitro', out: (w: string) => `${w} elendi`, youOut: 'Elendin', lastOne: 'Sondasın: bu turda elenirsin', target: 'Hedef', score: 'Puan', ghost: 'Hayalet', missed: 'Hedef kaçtı', skill: { launch: 'Kusursuz çıkış', perfect: 'Tam zamanında nitro', near: 'Kıl payı', sling: 'Rüzgârdan fırladın', wreck: 'Devirdin', air: 'Havalandın', lane: 'Kestirme', bigair: 'Büyük atlayış', roll: 'Havada tam tur', burst: 'Nitro patlaması', turn: 'Tam dönüş' }, police: 'Polis peşinde', bust: 'Yakalanma', copName: 'POLİS', busted: 'YAKALANDIN', escaped: 'KAÇTIN!', block: 'Barikat!', right: 'Sağdan geç ▶', left: '◀ Soldan geç', up: (n: number) => `${n}. sıraya çıktın`, down: (n: number) => `${n}. sıraya düştün`, passed: (w: string) => `${w} geride`, by: (w: string) => `${w} geçti`, bestLap: 'En iyi tur', place: (n: number) => `${n}. sıra` };
export type HudText = typeof tr;
const en: HudText = { lap: 'Lap', togo: 'To go', go: 'GO!', last: 'Last lap', best: 'Best', final: 'FINAL LAP', done: 'FINISH', wrong: 'WRONG WAY', brake: 'Brake', draft: 'Slipstream', drift: 'Drift', lost: 'Drift lost', nitro: 'Nitro', out: (w: string) => `${w} is out`, youOut: 'You are out', lastOne: 'Last: you go out this lap', target: 'Target', score: 'Score', ghost: 'Ghost', missed: 'Targets missed', skill: { launch: 'Perfect start', perfect: 'Perfect nitro', near: 'Near miss', sling: 'Slingshot', wreck: 'Taken out', air: 'Air time', lane: 'Shortcut', bigair: 'Big jump', roll: 'Barrel roll', burst: 'Nitro burst', turn: 'Full turn' }, police: 'Police on your tail', bust: 'Bust', copName: 'POLICE', busted: 'BUSTED', escaped: 'ESCAPED!', block: 'Roadblock!', right: 'Go right ▶', left: '◀ Go left', up: (n: number) => `Up to ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, down: (n: number) => `Down to ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, passed: (w: string) => `${w} behind you`, by: (w: string) => `${w} came past`, bestLap: 'Best lap', place: (n: number) => `${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}` };
const T = table('hud', tr, en);
$('#lapname').textContent = T.lap; $('#lastname').textContent = T.last; $('#bestname').textContent = T.best; $('#warn').textContent = T.wrong; $('#draft').textContent = T.draft; $('#barname').textContent = T.nitro; $('#brakename').textContent = T.brake; $('#bustname').textContent = T.bust;
const TIPS: Record<Lesson, [tr: string, en: string, pads: string]> = {
  pads: ['Gaz kendiliğinden', 'Throttle is automatic', '#left,#right,#nitro,#brake'],
  launch: ['Yeşil yanınca nitroya bas', 'Green light: hit nitro', '#nitro'],
  steer: ['Yön ver: ◀\u00a0▶', 'Steer: ◀\u00a0▶', '#left,#right'], brake: ['Viraj geliyor: frene bas', 'Bend ahead: brake', '#brake'], drift: ['Drift: yönü basılı tut, frene dokun', 'Drift: hold a steer, then tap brake', '#brake'],
  wall: ['Duvardan ayrıl: yönü çevir', 'Off the wall: steer away', '#left,#right'],
  nitro: ['Düz yol: nitroyu basılı tut', 'Straight road: hold nitro', '#nitro'], mark: ['Bırak; çubuk altın bölgedeyken bas', 'Let go, press again while the bar is in gold', '#nitro'], draft: ['Rakibin arkasına gir, rüzgârı o kessin', 'Tuck in behind a rival', ''],
  burst: ['Çubuk doluyken nitroya iki kez bas', 'Full bar: tap nitro twice', '#nitro'], turn: ['Düz yolda frene iki kez dokun: tam dönüş', 'On a straight, tap brake twice: full turn', '#brake'],
};
// on a keyboard the buttons have no picture on screen: name the key
const SPACE = ` (${say({ tr: 'boşluk', en: 'Space' })})`, KEY: Partial<Record<Lesson, string>> = { launch: SPACE, nitro: SPACE, burst: SPACE, brake: ' (↓)', drift: ' (↓)', turn: ' (↓)' };
// names over the buttons while the first grid shows them (index.html, .coach)
for (const [id, tr, en] of [['#left', 'Yön', 'Steer'], ['#nitro', 'Nitro', 'Nitro'], ['#brake', 'Fren', 'Brake']]) $(id).dataset.tip = say({ tr, en });
let teacher: Teacher, told: Lesson | undefined;
/** One prompt at a time, with the button it means lit up. */
const teach = (race: Race, dt: number): void => {
  const l = settings.hints ? teacher.step(race, dt) : undefined; if (l === told) return; told = l;
  for (const e of document.querySelectorAll('.pad.teach')) e.classList.remove('teach');
  flag('#hint', 'show', !!l); flag('#race', 'coach', l === 'pads'); if (!l) return; const [tr, en, pads] = TIPS[l]; put('#hint', l === 'steer' && document.body.classList.contains('tilt') ? say({ tr: 'Telefonu eğerek yön ver', en: 'Tilt the phone to steer' }) : !touch && l === 'pads' ? say({ tr: 'Gaz ↑ · Fren ↓ · Yön ← → · Nitro boşluk', en: 'Throttle ↑ · Brake ↓ · Steer ← → · Nitro Space' }) : say({ tr, en }) + (touch ? '' : KEY[l] ?? ''));
  if (pads) for (const e of document.querySelectorAll(pads)) e.classList.add('teach');
};
/** What each boss says on the grid, after beating you and after losing to you. */
export type Lines = Record<string, [string, string, string]>;
const LINES = table('lines', {
  Samyeli: ['Sahil yolu benim. Farlarımı izle de kaybolma.', 'Hızlıydın ama yetmedi. Sahil hâlâ bende.', 'İyi sürdün. Sahil artık senin.'],
  Keşişleme: ['Islak taş affetmez. Ayağını tart.', 'Dar sokak acele sevmez.', 'Bu sokakları benden iyi okudun.'],
  Kıble: ['Köprünün altından ilk ben geçerim.', 'Yaklaştın. Köprü yine benim.', 'Tamam, köprü senin. İyi bak ona.'],
  Boran: ['Buraya kadar geldin. Şimdi fırtınayla tanış.', 'Güzel denemeydi. Efsane kolay devrilmez.', 'Boğaz yeni efsanesini buldu.'],
}, {
  Samyeli: ['The coast road is mine. Follow my tail lights.', 'Quick, but not quick enough. The coast stays mine.', 'Well driven. The coast is yours now.'],
  Keşişleme: ['Wet stone forgives nothing. Watch your foot.', 'Narrow streets hate a hurry.', 'You read these streets better than I do.'],
  Kıble: ['Nobody gets under the bridge before me.', 'Close. The bridge is still mine.', 'Fine, the bridge is yours. Look after it.'],
  Boran: ['So you made it here. Meet the storm.', 'Nice try. A legend does not fall that easily.', 'The strait has a new legend.'],
});
const map = $<HTMLCanvasElement>('#map'), mc = map.getContext('2d')!, ARC = 2 * Math.PI * 52 * 0.75;
const fmt = (t: number): string => { const m = Math.max(0, t), cs = Math.round(m * 100); return `${Math.floor(cs / 6000)}:${((cs % 6000) / 100).toFixed(2).padStart(5, '0')}`; };
/** Write only what changed: the HUD runs every frame. */
const found = new Map<string, HTMLElement>(), el = <T extends Element = HTMLElement>(id: string): T => { let e = found.get(id); if (!e) found.set(id, (e = $(id))); return e as unknown as T; };
const put = (id: string, s: string): void => { const e = el(id); if (e.textContent !== s) e.textContent = s; };
const flag = (id: string, c: string, on: boolean): void => { el(id).classList.toggle(c, on); };
/** Restart a CSS animation. */
const play = (e: HTMLElement, c: string): void => { e.classList.remove(c); void e.offsetWidth; e.classList.add(c); };

const fresh = () => ({ beat: 4, lap: NaN, lapStart: 0, best: 0, pos: 0, held: 0, call: 0, rank: 0, mapT: 0, wrong: 0, turn: -1, fill: -1,
  ends: 0, level: 0, boosts: 0, bank: 0, cues: 0, fallen: 0, mark: '', warned: false, blocks: 0, ended: false, said: '', lit: '' });
// score and target numbers, grouped the way the reader writes them
const num = (v: number): string => v.toLocaleString(LOCALE);
let S = fresh();
$('#call').addEventListener('animationend', e => (e.currentTarget as HTMLElement).classList.remove('show')); // the drift score moves back up
export const resetHud = (): void => { const u = document.querySelector('#gauge small'); if (u) u.textContent = speedUnit(); S = fresh(); teacher = new Teacher(); told = undefined; $('#race').classList.remove('coach'); for (const e of document.querySelectorAll('.pad.teach')) e.classList.remove('teach'); $('#rush').style.opacity = '0'; for (const id of ['#hint', '#call', '#drift', '#warn', '#draft', '#lapinfo', '#say', '#behind', '#chase']) $(id).className = ''; $('#edge').style.opacity = '0'; for (const e of $('#tags').children) (e as HTMLElement).style.display = 'none'; put('#last', '–'); put('#best', '–'); put('#kmh', '0'); put('#goal', ''); $('#mark').style.width = '0'; };
/** One banner at a time; a weightier one is not talked over. */
const call = (title: string, sub: string, rank: number, line = false): void => { if (S.call > 0 && rank < S.rank) return; S.call = 1.9; S.rank = rank; put('#calltitle', title); put('#callsub', sub); const e = $('#call'); e.classList.toggle('big', rank > 1); e.classList.toggle('small', rank < 1); e.classList.toggle('cross', line); play(e, 'show'); };

/** Under FINISH: the place, if there were others, and the time. */
const crossed = (race: Race, c: CarSim): string => { const t = fmt(c.done || race.clock); if (!race.rivals.length || race.police || race.mode === 'time' || race.mode === 'drift') return t; const n = race.position(); return `${T.place(n)} · ${t}`; };
const laps = (race: Race, c: CarSim): void => {
  // A race picked up part way (review runs) has no lap start to measure from
  if (Number.isNaN(S.lap)) { S.lap = c.lap; S.lapStart = race.clock > 1 && c.lap >= 0 ? NaN : 0; return; }
  if (c.lap <= S.lap) return; S.lap = c.lap; if (c.lap === 0) return; // over the line from the grid: the first lap runs from the green light
  if (Number.isNaN(S.lapStart)) { S.lapStart = race.clock; if (c.lap >= race.laps) call(T.done, crossed(race, c), 3, true); else if (c.lap === race.laps - 1) call(T.final, '', 3); return; }
  const t = race.clock - S.lapStart, record = !S.best || t < S.best; S.lapStart = race.clock; if (record) S.best = t;
  put('#last', fmt(t)); put('#best', fmt(S.best)); flag('#lapinfo', 'show', true);
  if (c.lap >= race.laps) call(T.done, crossed(race, c), 3, true); else if (c.lap === race.laps - 1) call(T.final, `${T.last} ${fmt(t)}`, 3); else call(fmt(t), record ? T.bestLap : T.last, 1);
};
/** A change of place is announced once it has held for a moment, so side-by-side does not flicker. */
const places = (race: Race, dt: number): void => {
  if (!race.rivals.length) return; // alone there is no place to announce
  const now = race.position(); if (!S.pos || race.phase !== 'race' || race.clock < 2.5) { S.pos = now; return; }
  if (now === S.pos) { S.held = 0; return; } if ((S.held += dt) < 0.45) return;
  const up = now < S.pos, other = race.order[up ? now : now - 2], name = other ? race.names[race.cars.indexOf(other)] ?? '' : '';
  S.pos = now; S.held = 0; call(up ? T.up(now) : T.down(now), name ? (up ? T.passed(name) : T.by(name)) : '', 2); play($('#pos'), up ? 'up' : 'down');
};
/** The score itself is kept by the race (race/modes.ts); this only shows it. */
const drift = (race: Race, c: CarSim, dt: number, sound: Sound): void => {
  const e = $('#drift'), d = race.drift, level = d.chain > 20 ? c.driftLevel : 0;
  if (level !== S.level) { if (level > S.level) sound.shot('countdown_beep', 0.16 + 0.08 * level); S.level = level; e.dataset.level = String(level); }
  if (c.driftBoosts !== S.boosts) { S.boosts = c.driftBoosts; sound.near(); }
  if (d.ends !== S.ends) {
    S.ends = d.ends;
    if (d.end === 'lost') { e.className = 'lost'; play(e, 'out'); put('#dname', T.lost); put('#dmult', ''); put('#dgain', ''); S.bank = 1.1; }
    else if (d.end === 'banked') { e.className = 'banked'; play(e, 'out'); put('#dgain', d.gain >= 0.01 ? `+${Math.round(d.gain * 100)}% ${T.nitro}` : ''); S.bank = 1.5; }
    else e.className = '';
    return;
  }
  if (d.chain > 20 && !c.done) { if (!e.classList.contains('live')) { e.className = 'live'; put('#dname', T.drift); put('#dgain', ''); } put('#dscore', String(Math.round(d.chain / 10) * 10)); put('#dmult', d.mult > 1 ? `×${d.mult}` : ''); }
  else if (S.bank > 0 && (S.bank -= dt) <= 0) e.className = '';
};
/** Skill rewards, cars knocked out, the marked stretch of the nitro bar and the one line saying what there is to beat. */
const modes = (race: Race, c: CarSim, sound: Sound): void => {
  if (race.mode === 'drag' && c.done && !S.ended) { S.ended = true; call(T.done, crossed(race, c), 3, true); } // the end of the strip is not a lap line
  if (race.skills.count !== S.cues) { S.cues = race.skills.count; call(T.skill[race.skills.last], '', race.skills.last === 'wreck' ? 2 : 0); if (race.skills.last === 'near') sound.near(); else sound.shot('countdown_beep', 0.45); }
  if (race.fallen.length !== S.fallen) { S.fallen = race.fallen.length; const o = race.fallen[S.fallen - 1]; if (o === c) call(T.youOut, '', 3); else call(T.out(race.names[race.cars.indexOf(o)] ?? ''), '', 3); sound.shot('countdown_beep', 0.7); }
  const m = race.skills.mark, mark = m ? `${(m[0] * 100).toFixed(1)}%/${((m[1] - m[0]) * 100).toFixed(1)}%` : '';
  if (mark !== S.mark) { S.mark = mark; const [left, width] = mark ? mark.split('/') : ['0', '0'], s = el('#mark').style; s.left = left; s.width = width; }
  let goal = '';
  if (race.mode === 'time') {
    const i = race.targets.findIndex(t => (c.done || race.clock) <= t); goal = i < 0 ? T.missed : `${'★'.repeat(3 - i)} ${fmt(race.targets[i])}`;
    const was = race.ghost && c.progress(race.track) > 20 ? ghostTime(race.ghost, c.progress(race.track)) : undefined;
    if (was !== undefined) { const d = (c.done || race.clock) - was; goal += `   ${T.ghost} ${d < 0 ? '−' : '+'}${Math.abs(d).toFixed(1)}`; }
  } else if (race.mode === 'drift') {
    const score = race.drift.score, next = [...race.targets].reverse().find(t => score < t), got = race.targets.filter(t => score >= t).length;
    goal = `${T.score} ${num(score)}${next ? `   ${'★'.repeat(got + 1)} ${num(next)}` : '   ★★★'}`;
  } else if (race.mode === 'knockout' && race.phase === 'race' && race.live.length > 1 && race.position() === race.live.length) goal = T.lastOne;
  else if (race.mode === 'free') { const d = Math.max(0, c.progress(race.track)); goal = `₺${num(freePay(race.drift.score, race.skills.tally.near, d))}   ${(d / 1000).toFixed(1).replace('.', LANG === 'en' ? '.' : ',')} km`; }
  put('#goal', goal);
};
/** The chase: clock and meter in the middle, the light of whoever is on you at the edges, roadblocks and how it ended. */
const chase = (race: Race, c: CarSim): void => {
  const p = race.police; if (!p) return; const on = race.phase === 'race';
  put('#ctime', fmt(Math.max(0, CHASE_TIME - race.clock)).slice(0, -3)); el('#bust').style.setProperty('--k', p.meter.toFixed(3)); flag('#chase', 'hot', p.meter > 0.65);
  if (on && !S.warned) { S.warned = true; call(T.police, '', 3); }
  if (p.blocks !== S.blocks) { S.blocks = p.blocks; call(T.block, p.gap > 0 ? T.right : T.left, 4); }
  if (race.phase === 'finish' && !S.ended) { S.ended = true; S.call = 0; call(p.peak >= 1 ? T.busted : T.escaped, '', 5); }
  // the nearest one, and whether it is behind the camera's sight
  const fx = -Math.sin(c.h), fz = -Math.cos(c.h); let near = 1e9, behind = 1e9;
  for (const o of p.cars) { const dx = o.x - c.x, dz = o.z - c.z, d = Math.hypot(dx, dz); near = Math.min(near, d); if (dx * fx + dz * fz < -3) behind = Math.min(behind, d); }
  el('#edge').style.opacity = String(on ? Math.round(Math.max(0, Math.min(1, (45 - near) / 35)) * 20) / 20 : 0);
  flag('#behind', 'show', on && behind < 60); if (behind < 60) put('#behind', `▼ ${T.copName} ${Math.max(1, Math.round(behind - 3))} m ▼`);
};
const spot = new Vector3();
/** Where #race sits on the page: asked once, not every frame. */
let frame: DOMRect | undefined; addEventListener('resize', () => { frame = undefined; });
const PROMPTS = ['#call', '#hint', '#say', '#warn', '#draft', '#behind'];
/** A rival's name over their car when close. */
const tags = (race: Race, c: CarSim): void => {
  let lastX = -1e4, lastY = -1e4;
  const box = el('#tags'), w = innerWidth, h = innerHeight, at = (frame?.width ? frame : (frame = el('#race').getBoundingClientRect()));
  let over: DOMRect[] | undefined; // the prompts on screen this frame, read only when a name is about to be drawn
  for (let i = 0; i < box.children.length; i++) {
    const e = box.children[i] as HTMLElement, o = i < race.rivals.length ? race.rivals[i].car : undefined;
    let show = !!o && !o.out && race.phase === 'race' && Math.hypot(o.x - c.x, o.z - c.z) < 32;
    if (show) { seen(spot.set(o!.x, 1.75 + o!.y, o!.z), cam).project(cam); show = spot.z < 1 && Math.abs(spot.x) < 0.9 && Math.abs(spot.y) < 0.8; }
    // two names on one spot read as neither
    if (show) { const x = (spot.x / 2) * w, y = (spot.y / 2) * h; show = Math.abs(x - lastX) > 70 || Math.abs(y - lastY) > 18; if (show) { lastX = x; lastY = y; } }
    // a name never covers a prompt (a banner, a tip, a warning or the boss's line): it steps aside until the prompt is gone
    if (show) {
      over ??= PROMPTS.map(q => el(q)).filter(p => p.classList.contains('show')).map(p => p.getBoundingClientRect());
      const x = (spot.x / 2 + 0.5) * w, y = (0.5 - spot.y / 2) * h, half = 8 + (race.names[i]?.length ?? 6) * 4.5;
      show = !over.some(r => x + half > r.left && x - half < r.right && y > r.top && y - 22 < r.bottom);
    }
    const d = show ? 'block' : 'none'; if (e.style.display !== d) e.style.display = d; if (!show) continue;
    const name = race.names[i] ?? ''; if (e.textContent !== name) e.textContent = name;
    e.style.transform = `translate(${Math.round((spot.x / 2 + 0.5) * w - at.left)}px,${Math.round((0.5 - spot.y / 2) * h - at.top)}px) translate(-50%,-100%)`;
  }
};
/** A boss speaks on the grid and again after the line. */
const boss = (race: Race): void => {
  const name = race.names[0] ?? '', lines = race.mode === 'duel' ? LINES[name] : undefined, at: number = race.phase === 'grid' ? 0 : race.phase === 'finish' ? (race.result === 1 ? 2 : 1) : -1, text = lines?.[at] ?? '';
  if (text === S.said) return; S.said = text; put('#sayname', text ? name : ''); put('#sayline', text); flag('#say', 'show', !!text);
};
let fitted: { t?: Race['track']; x: number; z: number; kx: number; kz: number } = { x: 0, z: 0, kx: 1, kz: 1 };
const minimap = (race: Race, c: CarSim): void => {
  // The loop is stretched to fill the little map, each way on its own but never by more than twice the other
  const t = race.track; if (t !== fitted.t) { const [x0, x1, z0, z1] = [Math.min(...t.x), Math.max(...t.x), Math.min(...t.z), Math.max(...t.z)], kz = Math.min(232 / (z1 - z0), 224 / (x1 - x0)), kx = Math.min(112 / (x1 - x0), kz * 2); fitted = { t, x: (x0 + x1) / 2, z: (z0 + z1) / 2, kx, kz: Math.min(kz, kx * 2) }; }
  const f = fitted, X = (x: number): number => 70 + (x - f.x) * f.kx, Z = (z: number): number => 130 + (z - f.z) * f.kz;
  mc.clearRect(0, 0, 140, 260); mc.beginPath(); for (let i = 0; i <= t.n; i += 6) mc.lineTo(X(t.x[i % t.n]), Z(t.z[i % t.n])); mc.closePath(); mc.strokeStyle = 'rgba(8,10,16,.7)'; mc.lineWidth = 11; mc.stroke(); mc.strokeStyle = 'rgba(255,255,255,.85)'; mc.lineWidth = 4; mc.stroke();
  for (const b of t.bypass) { mc.beginPath(); for (let i = 0; i <= 10; i++) { const p = t.at(b.a + ((b.b - b.a) * i) / 10, b.side * Math.sin((Math.PI * i) / 10) * 34); mc.lineTo(X(p.x), Z(p.z)); } mc.strokeStyle = '#ffc35c'; mc.lineWidth = 3; mc.stroke(); } // the side lane, drawn wider apart than it is
  mc.fillStyle = '#fff'; mc.fillRect(X(t.x[0]) - 8, Z(t.z[0]) - 2, 16, 4); // start line
  if (race.ghost && race.phase === 'race' && race.clock < race.ghost.t) { const g = ghostAt(race.ghost, race.clock), w = t.at(g.p, g.d); mc.beginPath(); mc.arc(X(w.x), Z(w.z), 5.5, 0, 7); mc.strokeStyle = '#9fd8ff'; mc.lineWidth = 3; mc.stroke(); }
  for (const v of race.traffic?.cars ?? []) { mc.fillStyle = '#aab2bd'; mc.fillRect(X(v.x) - 2.5, Z(v.z) - 2.5, 5, 5); }
  for (const v of race.police?.cars ?? []) { mc.beginPath(); mc.arc(X(v.x), Z(v.z), 5.5, 0, 7); mc.fillStyle = '#3f8cff'; mc.fill(); }
  for (const v of race.live) if (v !== c) { mc.beginPath(); mc.arc(X(v.x), Z(v.z), 5.5, 0, 7); mc.fillStyle = '#ffc35c'; mc.fill(); }
  // our car is an arrow, so the way we face is plain
  mc.save(); mc.translate(X(c.x), Z(c.z)); mc.rotate(Math.atan2(-Math.sin(c.h) * f.kx, Math.cos(c.h) * f.kz)); mc.beginPath(); mc.moveTo(0, -13); mc.lineTo(9, 9); mc.lineTo(0, 4); mc.lineTo(-9, 9); mc.closePath(); mc.fillStyle = '#ff3b30'; mc.strokeStyle = '#fff'; mc.lineWidth = 2; mc.fill(); mc.stroke(); mc.restore();
};
export const hud = (race: Race, sound: Sound, dt: number): void => {
  const c = race.player, rev = c.rev, grid = race.phase === 'grid';
  put('#kmh', String(speed(c.speed))); put('#pos', String(race.position())); put('#lapname', race.mode === 'drag' ? T.togo : T.lap); put('#lap', race.police ? '–' : race.mode === 'drag' ? `${Math.max(0, Math.round(DRAG - c.progress(race.track)))} m` : race.mode === 'free' ? String(Math.max(1, c.lap + 1)) : `${Math.min(race.laps, Math.max(1, c.lap + 1))}/${race.laps}`); put('#time', fmt(c.done || race.clock)); put('#gear', grid ? 'N' : String(c.gear)); flag('#gear', 'shift', !grid && c.shift < 0.22);
  // the dial and the bar move in steps too small to see, so the page is only touched when they do
  const turn = Math.round(rev * 200), fill = Math.round(c.nitro * 400);
  if (turn !== S.turn) { S.turn = turn; const dial = el<SVGCircleElement>('#rev'); dial.style.strokeDashoffset = String(ARC * (1 - turn / 200)); dial.style.stroke = turn > 180 ? '#ff4a3a' : '#fff'; }
  if (fill !== S.fill) { S.fill = fill; el('#fill').style.transform = `scaleX(${fill / 400})`; }
  flag('#nitro', 'ready', c.nitro > 0.25); flag('#bar', 'boost', c.boosting); flag('#bar', 'low', c.nitro < 0.12);
  const cd = Math.ceil(-race.clock); if (grid && cd < S.beat && cd <= 3 && cd >= 1) { S.beat = cd; const e = $('#count'); e.textContent = String(cd); e.className = ''; play(e, 'pop'); sound.shot('countdown_beep', 0.7); }
  if (!grid && S.beat > 0) { S.beat = 0; if (race.clock < 2) { const e = $('#count'); e.textContent = T.go; e.className = 'go'; play(e, 'pop'); sound.shot('countdown_go', 0.8); } }
  // Three lamps over the grid, lit red one by one and all green on the start; the nitro button lights green for as long as a press launches
  const lit = race.phase === 'finish' || (!grid && race.clock > 1.2) || race.clock < -3.3 ? 'off' : grid ? `r${Math.max(0, Math.min(3, 4 - cd))}` : 'go'; if (lit !== S.lit) { S.lit = lit; el('#lights').dataset.s = lit; }
  flag('#nitro', 'now', race.phase === 'race' && race.clock < 0.3); // lit with the green lamps; a press a moment early counts too
  if (S.call > 0) S.call -= dt;
  laps(race, c); places(race, dt); drift(race, c, dt, sound); modes(race, c, sound); chase(race, c); tags(race, c); boss(race); teach(race, dt);
  // wind at the edges of the picture: only from about 200 km/h, or on nitro
  const rush = race.phase === 'race' ? c.boosting ? 1 : Math.round(Math.max(0, Math.min(1, (c.speed - 53) / 14)) * 20) / 20 : 0; el('#rush').style.opacity = String(rush);
  const solo = race.cars.length === 1; flag('#race', 'solo', solo); flag('#race', 'chase', !!race.police); if (!solo) { const of = `/${race.live.length}`, pos = el('#pos'); if (pos.dataset.of !== of) pos.dataset.of = of; }
  const draft = race.phase === 'race' && c.draft >= 0.5 && c.speed > 25; flag('#draft', 'show', draft);
  // Wrong way: travelling, or pointing, against the road for a moment
  const i = c.idx % race.track.n, tx = race.track.tx[i], tz = race.track.tz[i], against = race.phase === 'race' && (c.vx * tx + c.vz * tz < -5 || (-Math.sin(c.h) * tx - Math.cos(c.h) * tz < -0.5 && c.speed > 3));
  S.wrong = against ? S.wrong + dt : 0; flag('#warn', 'show', S.wrong > 0.8);
  if (race.phase === 'finish' && document.body.dataset.mode === 'race' && race.clock > race.endAt + 1.6) {
    document.body.dataset.mode = 'done'; release(); dispatchEvent(new Event('se:result'));
  }
  if ((S.mapT -= dt) < 0) { S.mapT = 0.06; minimap(race, c); }
};
