/** Keyboard and touch buttons to one Input per frame. */
import { $, touch } from './ctx';
import type { Input } from './race/sim';
const keys = new Set<string>(), pad = { left: false, right: false, brake: false, nitro: false };
addEventListener('keydown', e => { if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) e.preventDefault(); keys.add(e.code); }); addEventListener('keyup', e => keys.delete(e.code)); addEventListener('blur', () => { keys.clear(); release(); });
export const release = (): void => { for (const k of Object.keys(pad) as (keyof typeof pad)[]) pad[k] = false; };
for (const k of Object.keys(pad) as (keyof typeof pad)[]) { const b = $(`#${k}`), set = (v: boolean) => (e: Event): void => { e.preventDefault(); pad[k] = v; b.classList.toggle('on', v); }; b.addEventListener('pointerdown', set(true)); for (const n of ['pointerup', 'pointercancel', 'pointerleave']) b.addEventListener(n, set(false)); b.addEventListener('contextmenu', e => e.preventDefault()); }
const has = (...c: string[]): boolean => c.some(k => keys.has(k));
export const read = (): Input => { const l = pad.left || has('ArrowLeft', 'KeyA'), g = pad.right || has('ArrowRight', 'KeyD'), brake = pad.brake || has('ArrowDown', 'KeyS'); return { steer: +g - +l, throttle: touch ? (brake ? 0 : 1) : +has('ArrowUp', 'KeyW'), brake: +brake, nitro: pad.nitro || has('Space', 'ShiftLeft') }; };
