/** Mode switch and frame loop. Lead-owned glue; the work is in garage.ts, race/view.ts, race/hud.ts, audio.ts and race/sim.ts. */
import { settings, store } from './screens/settings';
import { alive, mark, progressFrom, startMeasure } from './measure';
import { startCloud } from './cloud';
import { afterDraw } from './photo';
startMeasure(); // as soon as main.ts runs, so a later error is kept
let cloudNewer = false; // a save in iCloud further on than the phone's: start again on it, but never in the middle of a race
startCloud(() => { if (document.body.dataset.mode === 'race') cloudNewer = true; else location.reload(); });
import '@fontsource/saira-condensed/500.css';
import '@fontsource/saira-condensed/700.css';
import '@fontsource/saira-condensed/800.css';
import { Sound } from './audio';
import { EVENTS, daily, dayKey, weekKey, weekly, eventSpecs, rivalNames, spec, targetsOf, wallCounter, type RaceEvent } from './career';
import { FLEET, READY } from './car/fleet';
import { $, Q, bloom, fit, fx, high, look, q, r, test, view as screen } from './ctx';
import { Garage } from './garage';
import { read, release } from './input';
import { STEPS, feel, governor, haptic, idleFps, pacer, warm } from './native';
import { hud, resetHud } from './race/hud';
import { PLACES, type PlaceId, type Time } from './race/place';
import { Drama } from './race/drama';
import { Drifter, FIELD, readGhost } from './race/modes';
import { Race, Rival } from './race/sim';
import { Director, SHOTS, Tape } from './race/replay';
import { sharePhoto } from './photo';
import { CLIP_MOST, Clip, canRecord, shareClip } from './clip';
import { RaceView, type Entrant } from './race/view';
import { Screens } from './screens/screens';
import { ONLINE_SPEC, type Session } from './net';
import { T } from './screens/text';
import { say } from './lang';

const sound = new Sound(), garage = new Garage(); let mode: 'garage' | 'load' | 'race' = 'garage', race: Race | undefined, view: RaceView | undefined, auto: Rival | Drifter | undefined, acc = 0;
// The career event being driven (none for the ?race review shortcut), whether it is paid out, and the wall hits so far.
let event: RaceEvent | undefined, paid = false, walls = wallCounter(), net: Session | undefined;
// A line over the race about the others: who left, or that we are waiting
let noteUntil = 0; const note = (text: string, seconds = 3): void => { $('#net-note').textContent = text; $('#net-note').hidden = !text; noteUntil = performance.now() + seconds * 1000; };
const offline = (): void => { net?.leave(); net = undefined; note(''); };
// Review runs choose with ?place= and ?time=
const PLACE = (q.get('place') ?? 'coast') as PlaceId, TIME = (q.get('time') ?? 'night') as Time;
const RIVAL_PAINT = ['#c8780c', '#c4c6c8', '#0f4a45', '#8e1626', '#d9d4c4', '#2c4a8a', '#4a4e54'];

/** The loading screen of a race: its street, its name and one thing worth knowing. */
let tip = Math.floor(Math.random() * T.tips.length);
const card = (e?: RaceEvent): void => {
  $('#loading').classList.toggle('going', !!e); if (!e) return;
  $('#l-art').style.setProperty('--art', `url("${new URL(`places/${e.place}.webp`, document.baseURI)}")`); $('#l-title').textContent = say(e.name); $('#l-sub').textContent = `${say(PLACES[e.place].name)} · ${T.mode[e.mode]}`; $('#l-tip').textContent = T.tips[tip++ % T.tips.length];
};
const showGarage = async (to?: 'tune'): Promise<void> => { if (cloudNewer) return location.reload(); if (mode === 'load') return; alive('garage'); offline(); race = undefined; card(); mode = 'load'; sound.play(false); await garage.enter(); look.uBlur.value = look.uGrade.value = look.uSharp.value = look.uSoft.value = look.uLens.value = look.uGrain.value = 0; quality(); mode = 'garage'; document.body.dataset.mode = 'garage'; ui.open(to); };
const step = (dt: number, inp: Parameters<Race['step']>[1]): void => { if (net) net.step(dt, inp); else race!.step(dt, inp); walls.step(dt, race!.player.scrape); tape?.tick(); };
// The race on tape, for the replay after the flag (not online: the others' cars arrive from the network)
let tape: Tape | undefined, replay: { t: number; speed: number; playing: boolean; idle: number } | undefined;
const startRace = async (e?: RaceEvent, online?: Session): Promise<void> => {
  if (mode === 'load') return; if (online !== net) offline(); net = online; if (net) net.onleft = n => note(T.playerLeft(n)); mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = T.loading; card(e); void sound.start(); event = e; paid = false; walls = wallCounter(); mark('start', { e: e?.id ?? (online ? 'online' : 'quick') }); alive('race'); garage.shift(0); document.body.classList.toggle('career', !!e);
  // Rivals drive every finished car; the simulation gives them the player's spec so the race stays fair.
  const car = e ? e.car ?? ui.save.car : garage.car, paint = e ? ui.save.cars[car]?.paint ?? FLEET[car].paint : garage.paint, cars = READY(), mine = FLEET[car], who: Entrant[] = [...RIVAL_PAINT.slice(0, FIELD[e?.mode ?? 'circuit']).map((paint, i) => ({ id: cars[(cars.indexOf(mine) + 1 + i) % cars.length].id, paint })), { id: car, paint, look: e ? ui.save.cars[car]?.look : garage.look }];
  const place = e?.place ?? PLACE, time = e?.time ?? TIME, rain = e ? !!e.rain : q.has('rain'), snowing = e ? !!e.snow : q.has('snow');
  if (net) who.splice(0, who.length, ...net.grid().map(g => ({ id: g.car, paint: g.paint, look: g.look })));
  sound.cars(who.map(e => e.id)); race = new Race(net ? Array(4).fill({ ...ONLINE_SPEC, wet: rain || snowing }) : e ? eventSpecs(e, spec(ui.save), who.map(w => w.id)) : who.map(() => ({ ...mine.spec, wet: rain || snowing })), net ? net.setup!.seed : test ? 1 : 1 + Math.floor(Math.random() * 1e6), e?.skills, e?.laps, place, e ? { mode: e.mode, reverse: e.reverse, traffic: e.traffic, police: e.police, targets: targetsOf(e, ui.save.miss[e.id]), names: net ? net.grid().slice(0, 3).map(g => g.name) : rivalNames(e), models: who.map(w => FLEET[w.id].name), ghost: e.mode === 'time' ? readGhost(store, e.id, e.place) : undefined } : {}); auto = race.mode === 'drift' ? new Drifter(race.player, 0.9) : new Rival(race.player, 0.98, 3.2); if (!net && !test && settings.help === 'strong') Object.assign(race.player, { assist: 0.72, guard: 1 }); race.player.manual = !net && !test && settings.gears === 'manual'; if (view && (view.time !== time || view.rain !== rain || view.snow !== snowing || view.world.track.place !== place)) { view.dispose(); view = undefined; } view ??= new RaceView(race, time, rain, snowing); await view.enter(race, who); acc = 0; drama = new Drama(); resetHud(); net?.attach(race);;
  tape = net ? undefined : new Tape(race); replay = undefined; $('#f-replay').hidden = !!net; $('#f-photo').hidden = !net; // the replay has the photo button: one square button on the result
  if (test && !net) for (const end = Number(q.get('skip') ?? 0); race.clock < end && !(race.phase === 'finish' && race.clock > race.endAt + 1.5);) step(1 / 120, auto.drive(race.track, race.live, race.player, race.clock));
  view.settle(race); shot = 0; document.body.classList.remove('moment'); applied = -1; quality();
  // one picture behind the loading text uploads what the first frame would otherwise stall on
  view.frame(race, 0); view.drawMirror(); fx.render(0); if (!test && !net) await ui.read(); /* online the others are already waiting */ last = performance.now(); mode = 'race'; document.body.dataset.mode = 'race'; sound.play(true);
};
const ui = new Screens(garage, sound, (e, online) => void startRace(e, online), to => void showGarage(to));
progressFrom(() => ({ races: ui.save.races, chapter: EVENTS.reduce((m, e) => (ui.save.stars[e.id] ? Math.max(m, e.chapter) : m), 0) }));
// Pausing freezes the race on its last picture. Closing the menu any other way than by a button goes on racing.
const menu = $<HTMLDialogElement>('#d-pause'), pause = (): void => { if (mode !== 'race' || replay || menu.open || race!.phase === 'finish') return; release(); sound.play(false); $('#p-again').hidden = !!net; /* others are still driving: no starting over */ $('#p-quit').textContent = race!.mode === 'free' && race!.phase === 'race' ? T.freeEnd : T.quitMenu; menu.returnValue = ''; menu.showModal(); };
$('#pause').onclick = () => pause();
addEventListener('keydown', e => { if (e.code === 'Escape' && mode === 'race' && !document.querySelector('dialog[open]')) { e.preventDefault(); pause(); } });
for (const [id, to] of [['#p-go', 'go'], ['#p-again', 'again'], ['#p-quit', 'quit']]) $(id).onclick = () => menu.close(to);
menu.onclose = () => { last = performance.now(); if (menu.returnValue === 'again') void startRace(net ? undefined : event); else if (menu.returnValue === 'quit') { mark('quit', { e: event?.id ?? (net ? 'online' : 'quick'), s: Math.round(race?.clock ?? 0) }); if (race?.mode === 'free' && race.phase === 'race') { race.stop(); sound.play(true); } else void showGarage(); } else sound.play(true); };
// Held upright in a browser: the race waits and the notice covers every screen (a popover shown last lies above an open dialog)
const upright = matchMedia('(orientation:portrait) and (pointer:coarse)'), turn = (): void => { const n = $('#turn'); if (!upright.matches) { if (n.matches(':popover-open')) n.hidePopover(); return; } pause(); n.lastElementChild!.textContent = T.turnIt; if (!n.matches(':popover-open')) n.showPopover(); };
upright.addEventListener('change', turn); turn();
$('#mute').onclick = () => ui.toggleSound();
addEventListener('resize', () => requestAnimationFrame(() => { if (mode === 'garage') ui.frameCar(); }));

let last = performance.now(), frames = 0;
// Pixels drawn answer the setting, the heat and, on "auto", the frame time. Render targets are rebuilt at most every two seconds.
const due = pacer(), govern = governor(); let share = 1, applied = -1, fine = high(), fps = 60, built = -1e9, every = 1, touched = 0;
for (const k of ['pointerdown', 'pointermove', 'pointerup', 'keydown', 'resize']) addEventListener(k, () => { touched = performance.now(); }, { capture: true, passive: true });
const quality = (dt = 0): void => {
  // Battery saver holds the third step of saving (30 a second, fewer pixels, a lighter mirror) and the picture's saving size; the heat can still take more
  const saver = settings.battery, level = Math.max(warm(dt), saver ? 2 : 0), s = STEPS[level]; fps = Math.min(s.fps, saver ? 30 : settings.fps); every = test ? 1 : s.every; if (mode === 'garage') fps = idleFps((performance.now() - touched) / 1000, fps);
  // The result screen covers the race that drives on behind it: half the pictures are enough there
  if (mode === 'race' && paid && race?.phase === 'finish' && !shot) fps = Math.min(fps, 30);
  // The glow is the dearest pass after the scene itself: off in battery saver and at the hottest step
  bloom.enabled = !saver && level < 3;
  const want = q.has('scale') ? Number(q.get('scale')) : Math.min(devicePixelRatio, saver || settings.picture === 'saving' ? Q.saving : settings.picture === 'sharp' ? Q.sharp : Q.maxScale);
  const scale = q.has('scale') ? want : Math.max(Math.min(1.25, want), want * s.scale * (settings.picture === 'auto' ? share : 1)), now = performance.now();
  if (Math.abs(scale - screen.scale) > 0.001 && (!dt || now - built > 2000)) { screen.scale = scale; built = now; fit(); }
  if (fine !== high()) { fine = high(); applied = -1; fit(); } // the glow and the mirror follow the setting at once
  if (level !== applied && view) { applied = level; view.lower(s.rate, s.mirror); }
};
// The finish shot: seconds into it, and a tap that began inside it ends it (a thumb still resting on a button from the race does not)
let shot = 0, armed = false, skip = false, drama = new Drama(); const SHOT = 2.5;
// Slow motion for the big moments: never online (the others do not wait), never with reduced motion
const big = (R: Race, wall: number): number => { if (net || view!.calm || shot) return 1; const k = drama.step(R, wall); if (drama.began) { view!.kick(drama.wreck ? R.downed : undefined); haptic('hit', 1); } return k; };
addEventListener('pointerdown', () => { armed = !!shot; }, true); addEventListener('pointerup', () => { skip ||= armed && !!shot; }, true); addEventListener('keydown', () => { skip ||= !!shot; });
const slowMotion = (dt: number, wall: number): number => {
  if (!shot) return dt; shot += wall; // the shot lasts by the clock on the wall, the race inside it goes slowly
  if (shot >= SHOT || skip) { shot = view!.moment = 0; document.body.classList.remove('moment'); return dt; }
  view!.moment = shot; return dt * (0.3 + 0.7 * Math.max(0, (shot - SHOT + 0.5) / 0.5)); // eases back to full speed at the end
};
const raceFrame = (real: number, wall: number): void => {
  const R = race!, me = R.player, was = R.phase, dt = slowMotion(real, wall) * big(R, wall); acc = Math.min(acc + dt, 0.1); const inp = test ? auto!.drive(R.track, R.live, me, R.clock) : read(); if (test && q.has('boost')) inp.nitro = true;
  net?.tick(); const waiting = !!net && !net.running; const late = net?.lag(); if (late !== undefined && !Number.isNaN(late)) acc = Math.max(0, Math.min(0.5, late)); if (waiting) { acc = 0; note(T.waiting, 0.2); } else if (noteUntil && performance.now() > noteUntil) { noteUntil = 0; $('#net-note').hidden = true; }
  const hit0 = me.hit, land0 = me.landings, knock0 = R.smash?.knocks ?? 0; while (acc >= 1 / 120) { step(1 / 120, inp); acc -= 1 / 120; } if (me.landings > land0) { sound.shot('land', Math.min(1, me.lastAir * 1.1)); haptic('hit', Math.min(1, me.lastAir)); } else if (R.smash && R.smash.knocks > knock0) { sound.shot('smash', R.smash.power); haptic('hit', 0.35); } else if (me.hit > hit0 + 0.12) { sound.shot('impact_light', Math.min(1, me.hit + 0.2)); }
  feel(R); if (was === 'race' && R.phase === 'finish' && !view!.calm && !net) { shot = 0.001; armed = skip = false; document.body.classList.add('moment'); }
  view!.frame(R, dt); sound.race(R, inp.throttle); hud(R, sound, dt);
  if (event && !paid && R.phase === 'finish' && (!net || R.clock > R.endAt + 1)) { paid = true; if (net) R.result = R.position(); /* a second for the others' finishes to arrive */ ui.finish(event, R, walls.hits); }
};
/** The replay: the tape writes the cars, the view draws them, the director picks the shots. Its bar hides after a few seconds untouched. */
const SPEEDS = [1, 0.5, 0.25], bar = $('#replay'), seek = $<HTMLInputElement>('#rp-seek');
const replayFrame = (wall: number): void => {
  const P = replay!, T0 = tape!.start, T1 = tape!.end, dt = P.playing ? wall * P.speed : 0;
  if (P.playing) { P.t += dt; if (P.t >= T1) { P.t = T1; P.playing = false; replayBar(); } }
  tape!.show(P.t); view!.frame(race!, dt); sound.race(race!, race!.player.throttle);
  seek.value = String(Math.round(((P.t - T0) / Math.max(0.1, T1 - T0)) * 1000));
  if (P.playing && (P.idle += wall) > 3) bar.classList.add('idle');
  if (clip) { const s = Math.floor(clip.seconds); $('#rp-rec span').textContent = `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`; if (clip.seconds >= CLIP_MOST || !P.playing) void endClip(true); }
};
// A video of the replay: from where it stands, until the button again, the end of the tape or half a minute
let clip: Clip | undefined;
const endClip = async (keep: boolean): Promise<void> => {
  const c = clip; if (!c) return; clip = undefined; $('#replay').classList.remove('rec'); $('#rp-rec span').textContent = T.replay.video; $('#rp-rec').ariaLabel = T.replay.record;
  const b = await c.stop(); if (b && keep) { mark('clip', { s: Math.round(c.seconds) }); await shareClip(b); }
};
const replayBar = (): void => {
  const P = replay; if (!P) return; const play = $('#rp-play'); play.ariaLabel = P.playing ? T.replay.pause : T.replay.play; play.dataset.on = String(P.playing);
  $('#rp-slow').textContent = `${P.speed === 1 ? '1' : P.speed === 0.5 ? '½' : '¼'}×`; $('#rp-cam').textContent = T.replay.shots[SHOTS.indexOf(view!.director!.shot)];
};
const watch = (): void => {
  if (!race || !view || !tape || tape.count < 20 || net) return;
  tape.begin(); view.director = new Director(); replay = { t: tape.start, speed: 1, playing: true, idle: 0 }; tape.show(replay.t); view.settle(race);
  document.body.dataset.mode = 'replay'; bar.classList.remove('idle'); replayBar(); mark('replay', { e: event?.id ?? 'quick' });
};
const unwatch = (): void => { if (!replay || !race || !view) return; void endClip(false); tape!.finish(); view.director = undefined; replay = undefined; view.settle(race); document.body.dataset.mode = 'done'; };
const restart = (): void => { if (!replay) return; replay.t = tape!.start; replay.playing = true; view!.director!.reset(); tape!.show(replay.t); view!.settle(race!); replayBar(); };
$('#rp-tag span').textContent = T.replay.tag; $('#rp-close').textContent = T.replay.back; $('#f-replay').ariaLabel = T.replay.watch; $('#rp-again').ariaLabel = T.replay.again; $('#rp-photo').ariaLabel = T.photo; $('#rp-cam').ariaLabel = T.replay.cam; seek.ariaLabel = T.replay.seek;
$('#f-replay').onclick = () => watch(); $('#rp-rec').hidden = !canRecord(); $('#rp-rec span').textContent = T.replay.video; $('#rp-rec').ariaLabel = T.replay.record;
$('#rp-rec').onclick = () => {
  const P = replay; if (!P) return; if (clip) return void endClip(true);
  if (P.t >= tape!.end - 0.5) restart(); P.playing = true; replayBar();
  clip = new Clip(event ? `${say(event.name)} · ${T.replay.tag}` : T.replay.tag, settings.sound ? sound.tap() : undefined); $('#replay').classList.add('rec'); $('#rp-rec').ariaLabel = T.replay.stop;
}; $('#rp-close').onclick = () => unwatch(); $('#rp-again').onclick = () => restart();
$('#rp-play').onclick = () => { const P = replay; if (!P) return; if (!P.playing && P.t >= tape!.end - 0.05) return restart(); P.playing = !P.playing; replayBar(); };
$('#rp-slow').onclick = () => { const P = replay; if (!P) return; P.speed = SPEEDS[(SPEEDS.indexOf(P.speed) + 1) % SPEEDS.length]; replayBar(); };
$('#rp-cam').onclick = () => { const d = view?.director; if (!d) return; d.shot = SHOTS[(SHOTS.indexOf(d.shot) + 1) % SHOTS.length]; d.reset(); replayBar(); };
$('#rp-photo').onclick = () => void sharePhoto(event ? `${say(event.name)} · ${T.replay.tag}` : T.replay.tag);
seek.oninput = () => { const P = replay; if (!P) return; const was = P.t; P.t = tape!.start + (Number(seek.value) / 1000) * (tape!.end - tape!.start); if (P.t < was - 1) { view!.director!.reset(); tape!.show(P.t); view!.settle(race!); } };
// any touch brings the bar back
bar.addEventListener('pointerdown', () => { if (replay) { replay.idle = 0; bar.classList.remove('idle'); } }, true);
addEventListener('keydown', e => { if (!replay) return; if (e.code === 'Escape') { e.preventDefault(); unwatch(); } else if (e.code === 'Space') { e.preventDefault(); $('#rp-play').click(); } });
const frame = (now: number): void => {
  requestAnimationFrame(frame); const music = sound.bus.music; if (music) music.gain.value = settings.music ? 0.42 : 0; // 0.42: its level in audio.ts
  if (!due(now, fps) && !test) return;
  const dt = Math.min(0.1, (now - last) / 1000); last = now; quality(dt);
  if (menu.open && !net) return; // an online race does not wait for a menu
  if (mode === 'race' && replay) replayFrame(test ? 1 / 30 : dt); else if (mode === 'race') raceFrame(test && !net ? 1 / 30 : dt, dt); else if (mode === 'garage') { garage.frame(dt); sound.garage(); } else return;
  r.info.reset(); if (mode === 'race' && frames % every === 0) view!.drawMirror(); fx.render(dt); afterDraw(r.domElement);
  Object.assign(window, { __replay: replay && { t: replay.t, start: tape!.start, end: tape!.end, playing: replay.playing, frames: tape!.count }, __frames: ++frames, __race: race && { phase: race.phase, clock: race.clock, pos: race.position(), d: race.player.d, kmh: race.player.speed * 3.6, lap: race.player.lap, s: race.player.s, block: race.police?.block[0] && ((race.police.block[0].s - race.player.s + race.track.length * 1.5) % race.track.length) - race.track.length / 2 /* metres to the roadblock, for the store pictures */, gap: Math.min(99, ...race.cars.filter(c => c !== race!.player).map(c => Math.hypot(c.x - race!.player.x, c.z - race!.player.z))) /* to the nearest car, so a picture can wait for clear road */ }, __info: { calls: r.info.render.calls, tris: r.info.render.triangles, textures: r.info.memory.textures } });
  if (!test && mode === 'race' && settings.picture === 'auto' && !settings.battery) share = govern(dt, fps);
};
// A lost graphics context (memory pressure, driver reset) takes the baked light with it: start again from the save instead of racing on behind a black screen
r.domElement.addEventListener('webglcontextlost', () => {
  sound.play(false); mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = T.loading; const at = Number(sessionStorage.getItem('se.lost') ?? 0), again = (): void => { sessionStorage.setItem('se.lost', String(Date.now())); location.reload(); };
  setTimeout(() => (document.hidden ? document.addEventListener('visibilitychange', again, { once: true }) : again()), Math.max(800, at + 15_000 - Date.now())); // a second loss soon after waits, so it cannot reload in a loop
});
document.addEventListener('visibilitychange', () => { last = performance.now(); if (document.hidden) { net?.leave(); sound.play(false); pause(); } // in the background we cannot drive: the others go on without us
   else if (mode === 'race' && !menu.open) sound.play(true); });
document.body.classList.toggle('touch', matchMedia('(pointer: coarse)').matches || q.has('touch'));
const pick = q.get('car') as keyof typeof FLEET | null; if (pick && FLEET[pick]) garage.car = pick;
// ?auto drives by itself and goes straight to a race, unless &menu keeps it in the garage (tools/flow.mjs)
await showGarage(); if (pick && FLEET[pick]) void garage.select(pick); // Review runs: ?event=c1e3 or ?event=daily goes into that event
const ev = test ? q.get('event') : null;
if (q.has('race') || (test && !q.has('menu'))) await startRace(ev === 'daily' ? daily(dayKey()) : ev === 'weekly' ? weekly(weekKey()) : EVENTS.find(e => e.id === ev)); requestAnimationFrame(frame);
// The first picture is drawn: the opening screen makes way
requestAnimationFrame(() => requestAnimationFrame(() => { const b = $('#boot'); b.classList.add('gone'); setTimeout(() => b.remove(), 700); }));
