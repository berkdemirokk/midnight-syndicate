/** Mode switch and frame loop. Lead-owned glue; the work is in garage.ts, race/view.ts, race/hud.ts, audio.ts and race/sim.ts. */
import { settings, store } from './screens/settings'; // first: a chosen language must be in place before ctx.ts reads it
import '@fontsource/saira-condensed/500.css';
import '@fontsource/saira-condensed/700.css';
import '@fontsource/saira-condensed/800.css';
import { Sound } from './audio';
import { EVENTS, daily, dayKey, eventSpecs, rivalNames, spec, targetsOf, wallCounter, type RaceEvent } from './career';
import { FLEET, READY } from './car/fleet';
import { $, fit, fx, q, r, test, view as screen } from './ctx';
import { Garage } from './garage';
import { read, release } from './input';
import { hud, resetHud } from './race/hud';
import type { PlaceId, Time } from './race/place';
import { Drifter, FIELD, readGhost } from './race/modes';
import { Race, Rival } from './race/sim';
import { RaceView, type Entrant } from './race/view';
import { Screens } from './screens/screens';
import { T } from './screens/text';

const sound = new Sound(), garage = new Garage(); let mode: 'garage' | 'load' | 'race' = 'garage', race: Race | undefined, view: RaceView | undefined, auto: Rival | Drifter | undefined, acc = 0;
// The career event being driven (none for the ?race review shortcut), whether it is paid out, and the wall hits so far.
let event: RaceEvent | undefined, paid = false, walls = wallCounter();
// Review runs choose with ?place= and ?time=
const PLACE = (q.get('place') ?? 'coast') as PlaceId, TIME = (q.get('time') ?? 'night') as Time;
const RIVAL_PAINT = ['#c8780c', '#c4c6c8', '#0f4a45'];

const showGarage = async (): Promise<void> => { if (mode === 'load') return; race = undefined; mode = 'load'; sound.play(false); await garage.enter(); mode = 'garage'; document.body.dataset.mode = 'garage'; ui.open(); };
const step = (dt: number, inp: Parameters<Race['step']>[1]): void => { race!.step(dt, inp); walls.step(dt, race!.player.scrape); };
const startRace = async (e?: RaceEvent): Promise<void> => {
  if (mode === 'load') return; mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = T.loading; void sound.start(); event = e; paid = false; walls = wallCounter(); garage.shift(0); document.body.classList.toggle('career', !!e);
  // Rivals drive every finished car; the simulation gives them the player's spec so the race stays fair.
  const car = e ? e.car ?? ui.save.car : garage.car, paint = e ? ui.save.cars[car]?.paint ?? FLEET[car].paint : garage.paint, cars = READY(), mine = FLEET[car], who: Entrant[] = [...RIVAL_PAINT.slice(0, e ? FIELD[e.mode] : 3).map((paint, i) => ({ id: cars[(cars.indexOf(mine) + 1 + i) % cars.length].id, paint })), { id: car, paint }];
  const place = e?.place ?? PLACE, time = e?.time ?? TIME;
  sound.cars(who.map(e => e.id)); race = new Race(e ? eventSpecs(e, spec(ui.save), who.map(w => w.id)) : Array(4).fill(mine.spec), test ? 1 : 1 + Math.floor(Math.random() * 1e6), e?.skills, e?.laps, place, e ? { mode: e.mode, traffic: e.traffic, police: e.police, targets: targetsOf(e, ui.save.miss[e.id]), names: rivalNames(e), ghost: e.mode === 'time' ? readGhost(store, e.id) : undefined } : {}); auto = race.mode === 'drift' ? new Drifter(race.player, 0.9) : new Rival(race.player, 0.98, 3.2); if (view && (view.time !== time || view.world.track.place !== place)) { view.dispose(); view = undefined; } view ??= new RaceView(race, time); await view.enter(race, who); acc = 0; resetHud();
  if (test) for (const end = Number(q.get('skip') ?? 0); race.clock < end && !(race.phase === 'finish' && race.clock > race.endAt + 1.5);) step(1 / 120, auto.drive(race.track, race.live, race.player, race.clock));
  view.settle(race); last = performance.now(); mode = 'race'; document.body.dataset.mode = 'race'; sound.play(true);
};
const ui = new Screens(garage, sound, e => void startRace(e), () => void showGarage());
// Pausing freezes the race on its last picture. Closing the menu any other way than by a button goes on racing.
const menu = $<HTMLDialogElement>('#d-pause'), pause = (): void => { if (mode !== 'race' || menu.open || race!.phase === 'finish') return; release(); sound.play(false); menu.returnValue = ''; menu.showModal(); };
$('#pause').onclick = pause; addEventListener('keydown', e => { if (e.code === 'Escape' && mode === 'race' && !document.querySelector('dialog[open]')) { e.preventDefault(); pause(); } });
for (const [id, to] of [['#p-go', 'go'], ['#p-again', 'again'], ['#p-quit', 'quit']]) $(id).onclick = () => menu.close(to);
menu.onclose = () => { last = performance.now(); if (menu.returnValue === 'again') void startRace(event); else if (menu.returnValue === 'quit') void showGarage(); else sound.play(true); };
$('#mute').onclick = () => ui.toggleSound();
addEventListener('resize', () => requestAnimationFrame(() => { if (mode === 'garage') ui.frameCar(); }));

let last = performance.now(), slow = 0, frames = 0, tick = 0;
const raceFrame = (dt: number): void => {
  const R = race!, me = R.player; acc = Math.min(acc + dt, 0.1); const inp = test ? auto!.drive(R.track, R.live, me, R.clock) : read(); if (test && q.has('boost')) inp.nitro = true;
  const hit0 = me.hit; while (acc >= 1 / 120) { step(1 / 120, inp); acc -= 1 / 120; } if (me.hit > hit0 + 0.12) { sound.shot('impact_light', Math.min(1, me.hit + 0.2)); if (navigator.userActivation?.hasBeenActive) navigator.vibrate?.(20); }
  view!.frame(R, dt); sound.race(R, inp.throttle); hud(R, sound, dt);
  if (event && !paid && R.phase === 'finish') { paid = true; ui.finish(event, R, walls.hits); }
};
const frame = (now: number): void => {
  requestAnimationFrame(frame); const music = sound.bus.music; if (music) music.gain.value = settings.music ? 0.42 : 0; // 0.42: its level in audio.ts
  const dt = Math.min(0.1, (now - last) / 1000); last = now;
  if (menu.open) return;
  if (mode === 'race') raceFrame(test ? 1 / 30 : dt); else if (mode === 'garage') { garage.frame(dt); sound.garage(); } else return;
  r.info.reset(); if (mode === 'race') view!.drawMirror(); fx.render(dt);
  Object.assign(window, { __frames: ++frames, __race: race && { phase: race.phase, clock: race.clock, pos: race.position(), d: race.player.d, kmh: race.player.speed * 3.6, lap: race.player.lap }, __info: { calls: r.info.render.calls, tris: r.info.render.triangles, textures: r.info.memory.textures } });
  // Hold the frame rate: after a second below 50 fps the picture is drawn at a lower resolution
  if (!test && mode === 'race' && !q.has('scale')) { slow = slow * 0.97 + dt * 0.03; if (++tick > 90 && slow > 0.02 && screen.scale > 0.75) { screen.scale = Math.max(0.75, screen.scale * 0.85); fit(); tick = 0; } }
};
// A lost graphics context (memory pressure, driver reset) takes the baked light with it: start again from the save instead of racing on behind a black screen
r.domElement.addEventListener('webglcontextlost', () => {
  sound.play(false); mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = T.loading; const at = Number(sessionStorage.getItem('se.lost') ?? 0), again = (): void => { sessionStorage.setItem('se.lost', String(Date.now())); location.reload(); };
  setTimeout(() => (document.hidden ? document.addEventListener('visibilitychange', again, { once: true }) : again()), Math.max(800, at + 15_000 - Date.now())); // a second loss soon after waits, so it cannot reload in a loop
});
document.addEventListener('visibilitychange', () => { last = performance.now(); if (document.hidden) { sound.play(false); pause(); } else if (mode === 'race' && !menu.open) sound.play(true); });
document.body.classList.toggle('touch', matchMedia('(pointer: coarse)').matches || q.has('touch'));
const pick = q.get('car') as keyof typeof FLEET | null; if (pick && FLEET[pick]) garage.car = pick;
// ?auto drives by itself and goes straight to a race, unless &menu keeps it in the garage (tools/flow.mjs)
await showGarage(); if (pick && FLEET[pick]) void garage.select(pick); // Review runs: ?event=c1e3 or ?event=daily goes into that event
const ev = test ? q.get('event') : null;
if (q.has('race') || (test && !q.has('menu'))) await startRace(ev === 'daily' ? daily(dayKey()) : EVENTS.find(e => e.id === ev)); requestAnimationFrame(frame);
