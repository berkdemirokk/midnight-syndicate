/** Sound, music, language, picture, camera, buttons, vibration and whether the controls were explained. Imported before ctx.ts, so it must import nothing that touches them. */
import { isLang, type Lang } from '../lang/pick';
export interface Settings {
  sound: boolean; music: boolean; lang?: Lang; seen: boolean; /** has opened Online in the app: only then is Game Center signed in at launch */ online: boolean;
  picture: 'auto' | 'sharp' | 'saving'; fps: 60 | 30; camera: 'chase' | 'far' | 'bonnet'; size: 'small' | 'normal' | 'large'; swap: boolean; haptics: boolean;
  /** battery saver: 30 frames a second, fewer pixels, no glow, whatever the picture and frame-rate settings say */ battery: boolean;
  /** steering sensitivity, tilt steering and the prompts on the road */ steer: 'normal' | 'low' | 'high'; tilt: boolean; hints: boolean;
  /** km/h and km, or mph and miles; first guessed from the phone's language */ units: 'km' | 'mi';
  /** steering help (strong: the car follows more of the bend and keeps off the walls by itself, not online), larger text, colours told apart without red and green */ help: 'normal' | 'strong'; text: 'normal' | 'large'; colors: 'normal' | 'clear'; /** automatic gears, or changed by the player (not online) */ gears: 'auto' | 'manual';
}
const KEY = 'se.settings';
/** localStorage that stays quiet when the browser blocks it. */
export const store = {
  getItem: (k: string): string | null => { try { return localStorage.getItem(k); } catch { return null; } },
  setItem: (k: string, v: string): void => { try { localStorage.setItem(k, v); } catch { /* storage blocked */ } },
  removeItem: (k: string): void => { try { localStorage.removeItem(k); } catch { /* storage blocked */ } },
};
const read = (): Partial<Settings> => { try { return JSON.parse(store.getItem(KEY) ?? '{}') ?? {}; } catch { return {}; } };
const was = read();
/** A stored value that is not one of the choices falls back to the first. */
const one = <T>(v: unknown, all: readonly T[]): T => (all.includes(v as T) ? (v as T) : all[0]);
export const settings: Settings = { sound: was.sound !== false, music: was.music !== false, lang: isLang(was.lang) ? was.lang : undefined, seen: was.seen === true, online: was.online === true,
  picture: one(was.picture, ['auto', 'sharp', 'saving'] as const), fps: one(was.fps, [60, 30] as const), camera: one(was.camera, ['chase', 'far', 'bonnet'] as const), size: one(was.size, ['normal', 'small', 'large'] as const), swap: was.swap === true, haptics: was.haptics !== false, battery: was.battery === true,
  steer: one(was.steer, ['normal', 'low', 'high'] as const), tilt: was.tilt === true, hints: was.hints !== false, help: one(was.help, ['normal', 'strong'] as const), gears: one(was.gears, ['auto', 'manual'] as const), text: one(was.text, ['normal', 'large'] as const), colors: one(was.colors, ['normal', 'clear'] as const), units: was.units === 'km' || was.units === 'mi' ? was.units : /^en-(US|GB)$/i.test(globalThis.navigator?.language ?? '') ? 'mi' : 'km' };
export const keep = (): void => store.setItem(KEY, JSON.stringify(settings));
