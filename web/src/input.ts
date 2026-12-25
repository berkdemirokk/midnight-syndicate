/** Keyboard and touch buttons to one Input per frame. */
import { $, touch } from './ctx';
import { settings } from './screens/settings';
import type { Input } from './race/sim';
const keys = new Set<string>(), pad = { left: false, right: false, brake: false, nitro: false };
addEventListener('keydown', e => { if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); keys.add(e.code); }); addEventListener('keyup', e => keys.delete(e.code)); addEventListener('blur', () => { keys.clear(); release(); });
export const release = (): void => { for (const k of Object.keys(pad) as (keyof typeof pad)[]) pad[k] = false; };
for (const k of Object.keys(pad) as (keyof typeof pad)[]) { const b = $(`#${k}`), set = (v: boolean) => (e: Event): void => { e.preventDefault(); pad[k] = v; b.classList.toggle('on', v); }; b.addEventListener('pointerdown', e => { b.releasePointerCapture(e.pointerId); set(true)(e); }); b.addEventListener('pointerenter', e => { if (e.buttons) set(true)(e); }); /* a finger may slide from one button to the next */ for (const n of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(n, set(false)); b.addEventListener('contextmenu', e => e.preventDefault()); }
/** Button size and which thumb steers, as chosen in the settings. */
export const layout = (): void => { document.body.dataset.pads = settings.size; document.body.classList.toggle('swap', settings.swap); };
layout();
const has = (a: string, b: string): boolean => keys.has(a) || keys.has(b);
const now: Input = { steer: 0, throttle: 0, brake: 0, nitro: false }; // one object, refilled every frame
export const read = (): Input => { const l = pad.left || has('ArrowLeft', 'KeyA'), g = pad.right || has('ArrowRight', 'KeyD'), brake = pad.brake || has('ArrowDown', 'KeyS'); now.steer = +g - +l; now.throttle = touch ? (brake ? 0 : 1) : +has('ArrowUp', 'KeyW'); now.brake = +brake; now.nitro = pad.nitro || has('Space', 'ShiftLeft'); return now; };
