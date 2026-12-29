/** Keyboard, touch buttons, tilt and game controllers to one Input per frame; the settings rows that belong to them. */
import { $, touch } from './ctx';
import { table } from './lang';
import { keep, settings } from './screens/settings';
import { stirs, tiltSteer } from './race/tilt';
import { forget } from './race/teach';
import { Taps } from './race/modes';
import type { Input } from './race/sim';
const keys = new Set<string>(), pad = { left: false, right: false, brake: false, nitro: false };
addEventListener('keydown', e => { if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); keys.add(e.code); }); addEventListener('keyup', e => keys.delete(e.code)); addEventListener('blur', () => { keys.clear(); release(); });
export const release = (): void => { for (const k of Object.keys(pad) as (keyof typeof pad)[]) pad[k] = false; };
for (const k of Object.keys(pad) as (keyof typeof pad)[]) { const b = $(`#${k}`), set = (v: boolean) => (e: Event): void => { e.preventDefault(); pad[k] = v; b.classList.toggle('on', v); }; b.addEventListener('pointerdown', e => { b.releasePointerCapture(e.pointerId); set(true)(e); }); b.addEventListener('pointerenter', e => { if (e.buttons) set(true)(e); }); /* a finger may slide from one button to the next */ for (const n of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(n, set(false)); b.addEventListener('contextmenu', e => e.preventDefault()); }
/** Button size and which thumb steers, as chosen in the settings. */
export const layout = (): void => { document.body.classList.toggle('manual', settings.gears === 'manual'); document.body.dataset.pads = settings.size; document.body.classList.toggle('swap', settings.swap); document.body.classList.toggle('big', settings.text === 'large'); document.body.classList.toggle('cb', settings.colors === 'clear'); };
layout();

// ---------- tilt: the arrows stay until motion data really arrives, so a web view that gives none loses nothing
let tilt = 0, felt = 0, stirred = -1e9, held = [0, 0, 0], listening = false;
const ios = typeof (globalThis.DeviceMotionEvent as unknown as { requestPermission?: unknown } | undefined)?.requestPermission === 'function';
const moved = (e: DeviceMotionEvent): void => {
  const g = e.accelerationIncludingGravity; if (g?.x == null || g.y == null || g.z == null) return;
  tilt = tiltSteer(g.x, g.y, g.z, screen.orientation?.angle ?? (window as { orientation?: number }).orientation ?? 0, ios, settings.steer); felt = performance.now();
  const at = [g.x, g.y, g.z]; if (stirs(held, at)) { held = at; stirred = felt; }
  document.body.classList.toggle('tilt', settings.tilt);
};
/** Must be called from a tap: iOS only asks then. False: no permission, or no data. */
const startTilt = async (): Promise<boolean> => {
  const D = globalThis.DeviceMotionEvent as unknown as { requestPermission?: () => Promise<string> } | undefined; if (!D) return false;
  try { if (D.requestPermission && (await D.requestPermission()) !== 'granted') return false; } catch { return false; }
  if (!listening) { listening = true; addEventListener('devicemotion', moved); }
  return new Promise(done => setTimeout(() => done(performance.now() - felt < 1000), 800));
};
if (settings.tilt) addEventListener('pointerup', () => void startTilt(), { once: true });

// ---------- game controller
const gp = (): Gamepad | undefined => [...(navigator.getGamepads?.() ?? [])].find(p => p?.connected) ?? undefined;
const down = (p: Gamepad, i: number): boolean => !!p.buttons[i]?.pressed;
const was: boolean[] = [];
const buttons = (): HTMLButtonElement[] => [...(document.querySelector('dialog[open]') ?? document).querySelectorAll<HTMLButtonElement>('button:not(.pad):not(:disabled)')].filter(b => b.getClientRects().length && getComputedStyle(b).visibility !== 'hidden');
const BACK = '#g-back,#r-back,#g-menu,#f-back,#o-close,#k-close';
/** Menus: A confirms, B goes back, the cross moves; Start pauses a race. */
let polling = false;
const menus = (): void => {
  const p = gp(); polling = !!p; if (!p) return; requestAnimationFrame(menus);
  const hit = (i: number): boolean => { const now = down(p, i), first = now && !was[i]; was[i] = now; return first; };
  const open = document.querySelector<HTMLDialogElement>('dialog[open]'), driving = document.body.dataset.mode === 'race' && !open;
  const start = hit(9), ok = hit(0), back = hit(1), prev = hit(12) || hit(14), next = hit(13) || hit(15);
  if (start) { if (driving) $('#pause').click(); else open?.close(); return; }
  if (driving) return;
  if (back) { if (open) open.close(); else buttons().find(b => b.matches(BACK))?.click(); return; }
  if (!ok && !prev && !next) return;
  const all = buttons(), at = all.indexOf(document.activeElement as HTMLButtonElement);
  if (ok) { if (at >= 0) all[at].click(); else (all.find(b => b.matches('.main,#m-career,#unlock')) ?? all[0])?.focus(); }
  else all[(at + (next ? 1 : -1) + all.length) % all.length]?.focus({ focusVisible: true } as FocusOptions);
};
addEventListener('gamepadconnected', () => { if (!polling) menus(); });

const has = (a: string, b: string): boolean => keys.has(a) || keys.has(b);
/** How fast a held arrow winds the wheel on, per second, at each sensitivity. */
const RATE = { low: 3.5, normal: 7, high: 1000 };
const now: Input = { steer: 0, throttle: 0, brake: 0, nitro: false }; // one object, refilled every frame
/** Manual gearbox: a tap on the gear buttons, E or Q, or the gamepad's Y and X asks for one change; the read after it clears it. */
let gearAsk = 0, upWas = false, downWas = false;
for (const [id, k] of [['#gup', 1], ['#gdn', -1]] as const) { const b = document.querySelector<HTMLElement>(id); b?.addEventListener('pointerdown', e => { e.preventDefault(); gearAsk = k; b.classList.add('on'); setTimeout(() => b.classList.remove('on'), 120); }); }
let wound = 0, then = 0;
const taps = new Taps();
export const read = (): Input => {
  const l = pad.left || has('ArrowLeft', 'KeyA'), g = pad.right || has('ArrowRight', 'KeyD'), c = gp();
  const t = performance.now(), dt = Math.min(0.1, (t - then) / 1000); then = t;
  const want = +g - +l; wound = !want || want * wound < 0 ? 0 : wound; wound += Math.sign(want - wound) * Math.min(Math.abs(want - wound), RATE[settings.steer] * dt);
  let steer = wound, gas = +has('ArrowUp', 'KeyW'), brake = pad.brake || has('ArrowDown', 'KeyS'), nitro = pad.nitro || has('Space', 'ShiftLeft');
  if (!want && settings.tilt && t - felt < 500) steer = tilt;
  if (c) {
    const x = c.axes[0] ?? 0, stick = Math.abs(x) > 0.12 ? Math.max(-1, Math.min(1, ((x - Math.sign(x) * 0.12) / 0.83) * (settings.steer === 'high' ? 1.35 : settings.steer === 'low' ? 0.85 : 1.1))) : 0, cross = +down(c, 15) - +down(c, 14);
    if (cross || stick) steer = cross || stick;
    gas = Math.max(gas, c.buttons[7]?.value ?? 0); brake ||= (c.buttons[6]?.value ?? 0) > 0.5 || down(c, 2) || down(c, 1); nitro ||= down(c, 0) || down(c, 5);
  }
  const up = has('KeyE', 'PageUp') || (!!c && down(c, 3)), dn = has('KeyQ', 'PageDown') || (!!c && down(c, 2) && false);
  if (up && !upWas) gearAsk = 1; if (dn && !downWas) gearAsk = -1; upWas = up; downWas = dn; now.gearUp = gearAsk > 0; now.gearDown = gearAsk < 0; gearAsk = 0;
  now.steer = steer; now.throttle = touch ? (brake ? 0 : 1) : gas; now.brake = +brake; now.nitro = nitro; taps.read(t, nitro, !!brake); now.burst = taps.burst; now.turn = taps.turn; now.hand = gas > 0.05 || (settings.tilt && t - stirred < 500); return now;
};

// ---------- settings rows. The dialog is rebuilt by screens.ts on every choice, so ours are added after it each time.
const tr = { steer: 'Direksiyon hassasiyeti', low: 'Az', normal: 'Orta', high: 'Çok', tilt: 'Eğerek sürüş', on: 'Açık', off: 'Kapalı', noTilt: 'Bu cihazda eğme verisi alınamıyor', hints: 'Yarışta ipuçları', how: 'Nasıl oynanır', again: 'İpuçlarını yeniden göster', ready: 'Sonraki yarışta' };
export type PadText = typeof tr;
const S = table('pads', tr, { steer: 'Steering sensitivity', low: 'Low', normal: 'Medium', high: 'High', tilt: 'Tilt to steer', on: 'On', off: 'Off', noTilt: 'No motion data on this device', hints: 'In-race tips', how: 'How to play', again: 'Show the tips again', ready: 'Next race' });
let note = '', asked = false;
const rows = document.getElementById('set-rows');
if (rows) {
  const row = (name: string, choices: [string, boolean, () => void][]): HTMLElement => {
    const d = document.createElement('div'), label = document.createElement('span'), seg = document.createElement('span'); d.className = 'mine'; label.textContent = name; seg.className = 'seg'; seg.role = 'group'; seg.ariaLabel = name;
    for (const [text, on, pick] of choices) { const b = document.createElement('button'); b.textContent = text; b.ariaPressed = String(on); b.onclick = () => { pick(); keep(); draw(); }; seg.append(b); }
    d.append(label, seg); return d;
  };
  const draw = (): void => {
    watch.disconnect(); for (const e of rows.querySelectorAll('.mine')) e.remove();
    rows.append(row(S.steer, (['low', 'normal', 'high'] as const).map(v => [S[v], settings.steer === v, () => { settings.steer = v; }])));
    if (touch && 'DeviceMotionEvent' in window) rows.append(row(note || S.tilt, [[S.on, settings.tilt, () => { settings.tilt = true; note = ''; void startTilt().then(ok => { if (!ok) { settings.tilt = false; note = S.noTilt; keep(); draw(); } }); }], [S.off, !settings.tilt, () => { settings.tilt = false; document.body.classList.remove('tilt'); }]]));
    rows.append(row(S.hints, [[S.on, settings.hints, () => { settings.hints = true; }], [S.off, !settings.hints, () => { settings.hints = false; }]]),
      row(S.how, [[asked ? S.ready : S.again, asked, () => { forget(); settings.hints = true; settings.seen = false; asked = true; }]]));
    const links = rows.querySelector('.set-links'); if (links) rows.append(links); // the privacy and support links stay last
    watch.observe(rows, { childList: true });
  };
  const watch = new MutationObserver(() => { asked = false; draw(); }); watch.observe(rows, { childList: true });
}
