/** Mode switch and frame loop. Lead-owned glue; the work is in garage.ts, race/view.ts, race/hud.ts, audio.ts and race/sim.ts. */
import '@fontsource/saira-condensed/500.css';
import '@fontsource/saira-condensed/700.css';
import '@fontsource/saira-condensed/800.css';
import { Sound } from './audio';
import { FLEET, READY } from './car/fleet';
import { $, TR, cam, fit, fx, q, r, scene, test, view as screen } from './ctx';
import { Garage } from './garage';
import { read } from './input';
import { hud, resetHud } from './race/hud';
import { Race, Rival } from './race/sim';
import { RaceView, type Entrant } from './race/view';

const sound = new Sound(), garage = new Garage(); let mode: 'garage' | 'load' | 'race' = 'garage', race: Race | undefined, view: RaceView | undefined, auto: Rival | undefined, acc = 0;
const RIVAL_PAINT = ['#c8780c', '#c4c6c8', '#0f4a45'];

const showGarage = async (): Promise<void> => { race = undefined; mode = 'load'; sound.play(false); await garage.enter(); mode = 'garage'; document.body.dataset.mode = 'garage'; };
const startRace = async (): Promise<void> => {
  if (mode === 'load') return; mode = 'load'; document.body.dataset.mode = 'load'; $('#load').textContent = TR ? 'Yükleniyor' : 'Loading'; void sound.start();
  // Rivals drive every finished car; the simulation gives them the player's spec so the race stays fair.
  const cars = READY(), mine = FLEET[garage.car], who: Entrant[] = [...RIVAL_PAINT.map((paint, i) => ({ id: cars[(cars.indexOf(mine) + 1 + i) % cars.length].id, paint })), { id: garage.car, paint: garage.paint }];
  sound.cars(who.map(e => e.id)); race = new Race(Array(4).fill(mine.spec), test ? 1 : 1 + Math.floor(Math.random() * 1e6)); auto = new Rival(race.player, 0.98, 3.2); view ??= new RaceView(race); await view.enter(race, who); acc = 0; resetHud();
  if (test) for (const end = Number(q.get('skip') ?? 0); race.clock < end && !(race.player.done && race.clock > race.player.done + 1.5);) race.step(1 / 120, auto.drive(race.track, race.cars, race.player, race.clock));
  view.settle(race); last = performance.now(); mode = 'race'; document.body.dataset.mode = 'race'; sound.play(true);
};
$('#start').onclick = () => void startRace(); $('#again').onclick = () => void startRace(); $('#back').onclick = () => void showGarage();
$('#mute').onclick = () => { sound.setMuted(!sound.muted); $('#mute').classList.toggle('off', sound.muted); };

let last = performance.now(), slow = 0, frames = 0, tick = 0;
const raceFrame = (dt: number): void => {
  const R = race!, me = R.player; acc = Math.min(acc + dt, 0.1); const inp = test ? auto!.drive(R.track, R.cars, me, R.clock) : read(); if (test && q.has('boost')) inp.nitro = true;
  const hit0 = me.hit; while (acc >= 1 / 120) { R.step(1 / 120, inp); acc -= 1 / 120; } if (me.hit > hit0 + 0.12) { sound.shot('impact_light', Math.min(1, me.hit + 0.2)); if (navigator.userActivation?.hasBeenActive) navigator.vibrate?.(20); }
  view!.frame(R, dt); sound.race(R, inp.throttle); hud(R, sound, dt);
};
const frame = (now: number): void => {
  requestAnimationFrame(frame); const dt = Math.min(0.1, (now - last) / 1000); last = now;
  if (mode === 'race') raceFrame(test ? 1 / 30 : dt); else if (mode === 'garage') { garage.frame(dt); sound.garage(); } else return;
  r.info.reset(); if (mode === 'race') view!.drawMirror(); fx.render(dt);
  Object.assign(window, { __frames: ++frames, __race: race && { phase: race.phase, clock: race.clock, pos: race.position(), d: race.player.d, kmh: race.player.speed * 3.6, lap: race.player.lap }, __info: { calls: r.info.render.calls, tris: r.info.render.triangles, textures: r.info.memory.textures } });
  // Hold the frame rate: after a second below 50 fps the picture is drawn at a lower resolution
  if (!test && mode === 'race' && !q.has('scale')) { slow = slow * 0.97 + dt * 0.03; if (++tick > 90 && slow > 0.02 && screen.scale > 0.75) { screen.scale = Math.max(0.75, screen.scale * 0.85); fit(); tick = 0; } }
};
document.addEventListener('visibilitychange', () => { last = performance.now(); if (document.hidden) sound.play(false); else if (mode === 'race') sound.play(true); });
document.body.classList.toggle('touch', matchMedia('(pointer: coarse)').matches || q.has('touch'));
const pick = q.get('car') as keyof typeof FLEET | null; if (pick && FLEET[pick]) { garage.car = pick; garage.paint = FLEET[pick].paint; }
if (test) Object.assign(window, { __scene: scene, __cam: cam, __r: r }); // probes in tools/ read these
await showGarage(); if (q.has('race') || test) await startRace(); requestAnimationFrame(frame);
