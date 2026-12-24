/** Race HUD and result screen (#race, #done). */
import { $, TR } from '../ctx';
import { release } from '../input';
import type { Sound } from '../audio';
import { LAPS, type Race } from './sim';
const T = TR ? { again: 'Tekrar yarış', garage: 'Garaj', lap: 'Tur', win: 'Kazandın', place: (n: number) => `${n}. bitirdin`, go: 'BAS!', drift: 'DRİFT', bank: 'PUAN', draft: 'RÜZGÂR BOŞLUĞU' }
  : { again: 'Race again', garage: 'Garage', lap: 'Lap', win: 'You won', place: (n: number) => `You finished ${n}${['th', 'st', 'nd', 'rd'][n] ?? 'th'}`, go: 'GO!', drift: 'DRIFT', bank: 'BANKED', draft: 'SLIPSTREAM' };
$('#again').textContent = T.again; $('#back').textContent = T.garage; $('#lapname').textContent = T.lap;
const map = $<HTMLCanvasElement>('#map'), mc = map.getContext('2d')!, ARC = 2 * Math.PI * 52 * 0.75; let mapT = 0, beat = 4, gear = 1, place = 4, pts = 0, idle = 0, total = 0;
const tag = $('#tag'), dpts = $('#dpts'), dname = $('#dname'), gearEl = $('#gear'), posEl = $('#pos'), rush = $('#rush'), draft = $('#draft'); draft.textContent = T.draft;
export const resetHud = (): void => { beat = 4; gear = 1; place = 4; pts = 0; idle = 0; total = 0; tag.classList.remove('on', 'bank'); };
/** Drift points banked this race (display only: nothing is paid out yet). */
export const driftTotal = (): number => total;
const pop = (e: HTMLElement, k: string): void => { e.classList.remove(k); void e.offsetWidth; e.classList.add(k); };
const fmt = (t: number): string => { const m = Math.max(0, t); return `${Math.floor(m / 60)}:${(m % 60).toFixed(2).padStart(5, '0')}`; };
export const hud = (race: Race, sound: Sound, dt: number): void => {
  const c = race.player, rev = c.rev, k = Math.round(c.speed * 3.6); $('#kmh').textContent = String(k); $('#pos').textContent = String(race.position()); $('#lap').textContent = `${Math.min(LAPS, Math.max(1, c.lap + 1))}/${LAPS}`; $('#time').textContent = fmt(c.done || race.clock);
  $<SVGCircleElement>('#rev').style.strokeDashoffset = String(ARC * (1 - rev)); $<SVGCircleElement>('#rev').style.stroke = rev > 0.9 ? '#ff4a3a' : '#fff'; $('#fill').style.transform = `scaleX(${c.nitro.toFixed(3)})`; $('#nitro').classList.toggle('ready', c.nitro > 0.25);
  if (c.gear !== gear) { if (c.gear > gear) pop(gearEl, 'up'); gear = c.gear; gearEl.textContent = String(gear); }
  const p = race.position(); if (p < place && race.phase === 'race') pop(posEl, 'gain'); place = p;
  rush.style.opacity = String(Math.min(1, (c.boosting ? 0.75 : 0) + Math.max(0, c.speed * 3.6 - 190) / 120)); draft.classList.toggle('on', c.draft > 0.35 && race.phase === 'race');
  // Drift points: held while the car stays sideways, banked a moment after it straightens, lost on a hard knock
  if (race.phase === 'race' && c.drift > 0.2 && c.speed > 9) { pts += dt * c.speed * c.drift * 12; idle = 0; tag.classList.add('on'); tag.classList.remove('bank'); dname.textContent = T.drift; dpts.textContent = Math.round(pts).toLocaleString(TR ? 'tr' : 'en'); }
  else if (pts > 0) { if (c.hit > 0.6) { pts = 0; tag.classList.remove('on'); } else if ((idle += dt) > 0.7) { total += Math.round(pts); pts = 0; idle = -1.2; tag.classList.add('bank'); dname.textContent = T.bank; } }
  else if (idle < 0 && (idle += dt) >= 0) tag.classList.remove('on', 'bank');
  const cd = Math.ceil(-race.clock); if (race.phase === 'grid' && cd < beat && cd <= 3) { beat = cd; const e = $('#count'); e.textContent = String(cd); e.classList.remove('pop'); void e.offsetWidth; e.classList.add('pop'); sound.shot('countdown_beep', 0.7); }
  if (race.phase !== 'grid' && beat > 0) { beat = 0; const e = $('#count'); e.textContent = T.go; e.classList.remove('pop'); void e.offsetWidth; e.classList.add('pop'); sound.shot('countdown_go', 0.8); }
  if (race.phase === 'finish' && document.body.dataset.mode === 'race' && race.clock > c.done + 1.6) { document.body.dataset.mode = 'done'; release(); $('#result').textContent = race.result === 1 ? T.win : T.place(race.result); $('#rtime').textContent = fmt(c.done); }
  if ((mapT -= dt) < 0) { mapT = 0.06; const t = race.track, X = (x: number): number => 14 + (x + 16) * 0.46, Z = (z: number): number => 12 + (z + 604) * 0.235; mc.clearRect(0, 0, 140, 260); mc.beginPath(); for (let i = 0; i <= t.n; i += 6) mc.lineTo(X(t.x[i % t.n]), Z(t.z[i % t.n])); mc.closePath(); mc.strokeStyle = 'rgba(8,10,16,.7)'; mc.lineWidth = 11; mc.stroke(); mc.strokeStyle = 'rgba(255,255,255,.85)'; mc.lineWidth = 4; mc.stroke();
    for (const v of race.cars) { mc.beginPath(); mc.arc(X(v.x), Z(v.z), v === c ? 7.5 : 5, 0, 7); mc.fillStyle = v === c ? '#ff3b30' : '#ffc35c'; mc.fill(); } }
};
