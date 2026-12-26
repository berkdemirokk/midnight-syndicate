/** Measures the time and drift targets by scripted driving and writes src/race/targets.ts. Run after any change to the driving model or a road:
 *  npx tsx tools/targets.ts */
import { writeFileSync } from 'node:fs';
import { FLEET, READY } from '../src/car/fleet';
import { PLACES, type PlaceId } from '../src/race/place';
import { EVENTS, daily, measureTargets, type RaceEvent } from '../src/career';

const table: [string, number[]][] = EVENTS.filter(e => e.mode === 'time' || e.mode === 'drift').map(e => [e.id, measureTargets(e)]);
for (const mode of ['time', 'drift'] as const) for (const place of Object.keys(PLACES) as PlaceId[]) for (const c of READY()) {
  const e: RaceEvent = { ...daily('2027-01-01'), mode, place, car: c.id, laps: 2 };
  table.push([`${mode}|${place}|${c.id}`, measureTargets(e)], [`${mode}|${place}|${c.id}|wet`, measureTargets({ ...e, rain: true })]);
}
writeFileSync('src/race/targets.ts', `/** Written by tools/targets.ts: gold, silver, bronze. Seconds for time, points for drift. Do not edit. */
export const TARGETS: Record<string, readonly [number, number, number]> = {
${table.map(([k, v]) => `  '${k}': [${v.map(x => Math.round(x * 100) / 100).join(', ')}],`).join('\n')}
};
`);
console.log(table.filter(([k]) => !k.includes('|')).map(([k, v]) => `${k} ${v.join(' ')}`).join('\n'), `\n${Object.keys(FLEET).length} cars, ${table.length} rows`);
