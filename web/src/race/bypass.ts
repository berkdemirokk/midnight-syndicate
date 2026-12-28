/**
 * The other way through: at some bends the inside pavement becomes an island and a narrow lane runs behind it, shorter than the road
 * and tighter. A pure function of the road, so every phone has the same ones. No DOM.
 */
import { PLACES, type PlaceId } from './place';


/** a to b: metres along the lap from where the kerb opens to where it closes. side: +1 right. near, far: the lane's two edges, metres from the centre line. */
export interface Bypass { a: number; b: number; side: 1 | -1; near: number; far: number }
/** Lane width; metres over which the road widens at either end; how far in the island begins and over how many metres it grows. */
export const LANE_W = 7.2, OPEN = 70, ISLE = 56, NOSE = 24;
const HALF = 7.5;
const ease = (x: number): number => { const t = Math.max(0, Math.min(1, x)); return t * t * (3 - 2 * t); };

/** Metres into the opening from its nearer end; below 0 the road is as it always is. */
export const into = (b: Bypass, s: number): number => Math.min(s - b.a, b.b - s);
/** The outside edge of everything that can be driven on. */
export const outer = (b: Bypass, s: number): number => HALF + (b.far - HALF) * ease(into(b, s) / OPEN);
/** Half the island's width here, 0 where there is none: it starts as a point and widens. */
export const island = (b: Bypass, s: number): number => ((b.near - HALF) / 2) * ease((into(b, s) - ISLE) / NOSE);
/** The way through for a scripted driver who would otherwise be at d: metres right of the centre line. */
export const through = (b: Bypass, s: number, d: number): number => { const m = ease((into(b, s) - 3) / 60); return b.side * Math.min(outer(b, s) - 1.4, d * b.side + ((b.near + b.far) / 2 - d * b.side) * m); }; // past the island's nose before it begins

/** Pavement between the lane and the houses behind it. */
const PATH = 1.8;
/** Where the houses stand on the lane's side: metres from the centre line. */
export const wallAt = (b: Bypass, s: number): number => outer(b, s) + b.near - HALF + (PATH - b.near + HALF) * ease(into(b, s) / OPEN);
/** The two edges a car at e (metres to the lane's side of the centre line) is between, into out: [lower, upper, 1 in the lane behind the island]. */
export const between = (b: Bypass, s: number, e: number, out: [number, number, number]): [number, number, number] => {
  const half = island(b, s), mid = (HALF + b.near) / 2, lane = half > 0 && e > mid; out[0] = lane ? mid + half : -HALF; out[1] = half > 0 && !lane ? mid - half : outer(b, s); out[2] = lane ? 1 : 0; return out;
};
/** One on every road, as [a, b, side]. Found by driving each bend that has room behind its houses both ways (tools/bypass_find.ts): taken cleanly it is worth half a second or so. */
const AT: Record<PlaceId, [number, number, 1 | -1]> = {
  coast: [1262, 1522, -1], beyoglu: [1610, 1870, 1], nisantasi: [1598, 1858, 1], galata: [1034, 1264, -1], bagdat: [2582, 2782, 1], yildirim: [1538, 1768, -1], balat: [938, 1198, 1],
  tokyo: [1550, 1810, 1], osaka: [1118, 1348, -1], kyoto: [842, 1072, 1], napoli: [1802, 2032, -1], como: [1394, 1654, 1], roma: [1610, 1870, 1], izmir: [1322, 1582, -1], ankara: [1682, 1942, 1],
};
export const bypassOf = (place: PlaceId): Bypass => { const [a, b, side] = AT[place], near = HALF + PLACES[place].walk; return { a, b, side, near, far: near + LANE_W }; };
