/**
 * The other way through: at some bends the inside pavement becomes an island and a narrow lane runs behind it, shorter than the road
 * and tighter. A pure function of the road, so every phone has the same ones. No DOM.
 */
import { PLACES, type PlaceId } from './place';


/** a to b: metres along the lap from where the kerb opens to where it closes. side: +1 right. near, far: the lane's two edges, metres from the centre line. */
export interface Bypass { a: number; b: number; side: 1 | -1; near: number; far: number; /** 0 strings of bulbs, 1 a roof or a row of arches, 2 cloth sails */ kind: number }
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
/** One to four a road, as [a, b, side]; the order decides what is built over each (world/lane.ts). Found by driving each bend that has room behind its houses both ways (tools/bypass_find.ts): taken cleanly one is worth up to a second. */
const AT: Record<PlaceId, [number, number, 1 | -1][]> = {
  coast: [], // rebuilt Dec 30: the shore road has no side lanes (water on the left, the bridge, the tunnel)
  uludag: [],
  beyoglu: [[1610, 1870, 1], [986, 1186, -1], [674, 874, 1]],
  nisantasi: [[1598, 1858, 1], [1202, 1462, -1]],
  galata: [[1034, 1264, -1], [1886, 2116, -1], [1358, 1588, 1]],
  bagdat: [[2582, 2782, 1]],
  yildirim: [[1538, 1768, -1], [698, 928, -1], [1106, 1366, 1]],
  balat: [], // rebuilt Dec 30: the lanes are too narrow for side lanes
  tokyo: [[1550, 1810, 1], [1982, 2212, -1], [1178, 1438, -1], [758, 1018, 1]],
  osaka: [[1118, 1348, -1], [2054, 2284, -1]],
  kyoto: [[842, 1072, 1], [1730, 1960, -1], [1166, 1396, -1]],
  napoli: [[1802, 2032, -1], [1238, 1468, -1]],
  como: [[1394, 1654, 1], [1862, 2092, 1], [938, 1168, 1]],
  roma: [[1610, 1870, 1], [2042, 2272, -1], [1226, 1486, -1], [638, 898, 1]],
  izmir: [[1322, 1582, -1], [1802, 2062, -1]],
  ankara: [[1682, 1942, 1], [2138, 2368, -1], [1310, 1570, -1], [710, 970, 1]],
};
export const bypassesOf = (place: PlaceId): Bypass[] => AT[place].map(([a, b, side], i) => { const near = HALF + PLACES[place].walk; return { a, b, side, near, far: near + LANE_W, kind: i % 3 }; });
