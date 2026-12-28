/** Measures the time and drift targets by scripted driving and writes src/race/targets.ts. Run after any change to the driving model or a road:
 *  npx tsx tools/targets.ts */
import { execFile } from 'node:child_process'; import { writeFileSync } from 'node:fs'; import { promisify } from 'node:util';
import { FLEET, READY } from '../src/car/fleet';
import { PLACES, type PlaceId } from '../src/race/place';
import { EVENTS, daily, measureTargets, type RaceEvent } from '../src/career';

type Row = [string, number[]]; const PARTS = 4, places = Object.keys(PLACES) as PlaceId[];
/** The rows of one road, or of the career for ''. */
const rows = (place: PlaceId | ''): Row[] => {
  if (!place) return EVENTS.filter(e => e.mode === 'time' || e.mode === 'drift').map(e => [e.id, measureTargets(e)]);
  return (['time', 'drift'] as const).flatMap(mode => READY().flatMap((c): Row[] => { const e: RaceEvent = { ...daily('2027-01-01'), mode, place, car: c.id, laps: 2 }; return [[`${mode}|${place}|${c.id}`, measureTargets(e)], [`${mode}|${place}|${c.id}|wet`, measureTargets({ ...e, rain: true })]]; }));
};
const all = ['', ...places] as const, part = process.argv[2];
if (part !== undefined) { process.stdout.write(JSON.stringify(all.filter((_, i) => i % PARTS === +part).map(p => [p, rows(p)]))); process.exit(0); }
// four at once: the roads do not depend on each other
const done = new Map((await Promise.all(Array.from({ length: PARTS }, (_, i) => promisify(execFile)(process.execPath, [...process.execArgv, process.argv[1], String(i)], { maxBuffer: 1e8 })))).flatMap(r => JSON.parse(r.stdout) as [string, Row[]][]));
const by = (mode: string): Row[] => places.flatMap(p => done.get(p)!.filter(([k]) => k.startsWith(mode))), table: Row[] = [...done.get('')!, ...by('time'), ...by('drift')];
// A script slides well in one car and badly in the next by luck: no car's drift targets stray far from what is usual on that road in that weather
for (const place of places) for (const wet of [false, true]) {
  const own = table.filter(([k]) => k.startsWith(`drift|${place}|`) && k.endsWith('|wet') === wet), mid = own.map(r => r[1][1]).sort((a, b) => a - b)[own.length >> 1], round = (v: number): number => Math.round(v / 100) * 100;
  for (const r of own) { const silver = round(Math.min(mid * 1.35, Math.max(mid * 0.7, r[1][1]))); r[1] = [silver * 2, silver, Math.min(r[1][2], round(silver * 0.6))]; }
}
writeFileSync('src/race/targets.ts', `/** Written by tools/targets.ts: gold, silver, bronze. Seconds for time, points for drift. Do not edit. */
export const TARGETS: Record<string, readonly [number, number, number]> = {
${table.map(([k, v]) => `  '${k}': [${v.map(x => Math.round(x * 100) / 100).join(', ')}],`).join('\n')}
};
`);
console.log(table.filter(([k]) => !k.includes('|')).map(([k, v]) => `${k} ${v.join(' ')}`).join('\n'), `\n${Object.keys(FLEET).length} cars, ${table.length} rows`);
