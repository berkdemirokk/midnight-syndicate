/** The sums behind the mix: pure functions, so tests can check them without a browser. */
import { BANDS, ENGINES, type Engine } from './synth';
export const clamp = (v: number, lo = 0, hi = 1): number => Math.max(lo, Math.min(hi, v));
/** 0 below a, 1 above b. */
export const ramp = (v: number, a: number, b: number): number => clamp((v - a) / (b - a));
/** Crank speed for the car's rev needle. Rolling to a stop it idles; on the throttle from rest the clutch holds it up. */
export const rpmFor = (e: Engine, rev: number, throttle: number, speed: number): number => {
  const d = ENGINES[e], span = d.red - d.idle, road = d.idle + span * ramp(rev, 0.12, 1);
  return speed < 14 ? Math.max(road, d.idle + span * 0.42 * throttle * (1 - speed / 14)) : road;
};
/** An rpm as a position along the loops, 0 to BANDS - 1. */
export const bandPos = (e: Engine, rpm: number): number => clamp(Math.log(rpm / ENGINES[e].idle) / Math.log(ENGINES[e].red / ENGINES[e].idle)) * (BANDS - 1);
/** Equal power between the two loops either side of an rpm: [lower band, its gain, upper gain]. */
export const bandsAt = (e: Engine, rpm: number): [number, number, number] => {
  const p = bandPos(e, rpm), i = Math.min(BANDS - 2, Math.floor(p)), t = ramp(p - i, 0.2, 0.8);
  return [i, Math.cos((t * Math.PI) / 2), Math.sin((t * Math.PI) / 2)];
};

export interface Body { x: number; z: number; h: number; speed: number; }
/** How one car sounds from another: metres, pan -1 (left) to 1, Doppler pitch factor. */
export const hear = (me: Body, o: Body): { dist: number; pan: number; doppler: number } => {
  const dx = o.x - me.x, dz = o.z - me.z, dist = Math.hypot(dx, dz), l = dist || 1, ux = dx / l, uz = dz / l;
  const mine = -Math.sin(me.h) * me.speed * ux - Math.cos(me.h) * me.speed * uz, away = -Math.sin(o.h) * o.speed * ux - Math.cos(o.h) * o.speed * uz;
  return { dist, pan: clamp(((dx * Math.cos(me.h) - dz * Math.sin(me.h)) / (dist + 4)) * 1.2, -1, 1), doppler: clamp((343 + mine) / (343 + away), 0.8, 1.25) };
};

/** Which music the road gets: the chase has its own, rain has its own, daylight its own, Japan's dry nights their own, any other dry night the streamed track; back to the menu's once the result has sounded. */
export const trackFor = (r: { police?: unknown; phase: string; clock: number; endAt: number; player: { spec: { wet?: boolean | number } } }, look: { sun?: boolean; neon?: boolean } = {}): 'menu' | 'rain' | 'chase' | 'raceway' | 'neon' | 'sun' =>
  r.phase === 'finish' && r.clock > r.endAt + 4 ? 'menu' : r.police ? 'chase' : r.player.spec.wet ? 'rain' : look.sun ? 'sun' : look.neon ? 'neon' : 'raceway';
/** How hard the music pushes, 0 to 1: pace, nitro, and the last lap. */
export const heatFor = (speed: number, boosting: boolean, last: boolean, grid: boolean): number => (grid ? 0.15 : clamp(0.2 + 0.55 * ramp(speed, 8, 65) + (boosting ? 0.25 : 0) + (last ? 0.35 : 0)));
