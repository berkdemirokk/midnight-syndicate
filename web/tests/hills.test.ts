import test from 'node:test';
import assert from 'node:assert/strict';
import { PLACES, type PlaceId } from '../src/race/place';
import { Track } from '../src/race/sim';
import { CELL, Field, flats , followsRoad } from '../src/race/world/hills';

for (const id of Object.keys(PLACES) as PlaceId[]) test(`hills of ${id}: level where it must be, never steep, no steps`, () => {
  const t = new Track(id), f = new Field(t), L = t.length;
  // Level: at 0, or where the land follows the road at the road's own height there (a grid part way up a mountain, a ramp on a bridge deck)
  const flatAt = (s: number, d: number): void => { const p = t.at((s + L * 2) % L, d), c = t.at((s + L * 2) % L, 0), level = followsRoad(id) ? f.at(c.x, c.z) : 0; for (const [x, z] of [[p.x, p.z], [p.x + 2, p.z], [p.x, p.z + 2]]) assert.ok(Math.abs(f.at(x, z) - level) < (followsRoad(id) ? 0.3 : 1e-9), `${id} s ${Math.round(s)} d ${d} is ${f.at(x, z)}, not ${level}`); };
  for (const [a, b] of flats(t)) for (let s = a; s <= b; s += 3) for (const d of [-7.5, 0, 7.5]) flatAt(s, d);
  if (PLACES[id].sea) for (let s = -20; s <= PLACES[id].sea; s += 5) for (const d of [-14, -7.5, 0, 7.5]) flatAt(s, d);
  let steep = 0, jump = 0, top = 0;
  for (let z = f.z0; z < f.z0 + (f.nz - 1) * CELL; z += 3.1) for (let x = f.x0; x < f.x0 + (f.nx - 1) * CELL; x += 3.1) {
    const h = f.at(x, z), dx = f.at(x + 1, z) - h, dz = f.at(x, z + 1) - h; top = Math.max(top, h); steep = Math.max(steep, Math.hypot(dx, dz)); jump = Math.max(jump, Math.abs(f.at(x + 0.01, z + 0.01) - h));
  }
  let road = 0, roadTop = 0, roadLow = 0, up = 0; for (let s = 0; s < L; s += 4) { const p = t.at(s, 0), q = t.at((s + 4) % L, 0), a = f.at(p.x, p.z), b = f.at(q.x, q.z); road = Math.max(road, Math.abs(b - a) / 4); roadTop = Math.max(roadTop, a); roadLow = Math.min(roadLow, a); up += Math.max(0, b - a); }
  console.log(`${id}: land to ${top.toFixed(1)} m, road ${roadLow.toFixed(1)} to ${roadTop.toFixed(1)} m, climbs ${up.toFixed(0)} m a lap, steepest ${(steep * 100).toFixed(1)} % (on the road ${(road * 100).toFixed(1)} %)`);
  assert.ok(road < (followsRoad(id) ? 0.25 : 0.145), `road ${road}`); /* Balat and the mountain climb as steeply as the real ones */ assert.ok(steep < (followsRoad(id) ? (PLACES[id].strait ? 7 : 3) : 0.2), `steep ${steep}`); /* a bridge deck stands over the water on cells nobody draws */ /* where the land follows the road, the ground between a hairpin's legs, a drop or a rock face is steep by design */ // off the road a sharp corner of level ground may tip a little more
  assert.ok(jump < (followsRoad(id) ? (PLACES[id].strait ? 0.12 : 0.045) : 0.003), `step ${jump}`);
  assert.equal(f.at(f.x0 - 50, f.z0 - 50), 0);
});

// The slope is drawn as flat triangles between its cells (world/hills.ts slopes: one cell near the road, two farther off) and the road as a
// strip whose surface runs straight from kerb to kerb; where the land follows the road, no triangle of the slope may stand over that surface,
// or the land shows through the road and cars seem to drive in the grass (Uludag's rock cut, Dec 31).
for (const id of (Object.keys(PLACES) as PlaceId[]).filter(followsRoad)) test(`the land of ${id} never lies over its road`, () => {
  const t = new Track(id), f = new Field(t), L = t.length, S = 2, H = 7.5;
  const tile = (x: number, z: number): number => {
    const gi = (x - f.x0) / CELL, gj = (z - f.z0) / CELL, bi = Math.floor(gi / S) * S, bj = Math.floor(gj / S) * S; let fine = false;
    for (let v = 0; v <= S; v++) for (let u = 0; u <= S; u++) if (f.close[(bj + v) * f.nx + bi + u]) fine = true;
    const n = fine ? 1 : S, i0 = Math.floor(gi / n) * n, j0 = Math.floor(gj / n) * n, u = (gi - i0) / n, v = (gj - j0) / n, h = (i: number, j: number): number => f.at(f.x0 + i * CELL, f.z0 + j * CELL) - 0.55;
    return u + v <= 1 ? h(i0, j0) + (h(i0 + n, j0) - h(i0, j0)) * u + (h(i0, j0 + n) - h(i0, j0)) * v : h(i0 + n, j0 + n) + (h(i0, j0 + n) - h(i0 + n, j0 + n)) * (1 - u) + (h(i0 + n, j0) - h(i0 + n, j0 + n)) * (1 - v);
  };
  let worst = 0, at = 0;
  for (let s = 0; s < L; s += 2) { const a = t.at(s, -H), b = t.at(s, H), ha = f.at(a.x, a.z), hb = f.at(b.x, b.z);
    for (let d = -H + 0.5; d <= H - 0.5; d += 1) { const p = t.at(s, d), o = tile(p.x, p.z) - (ha + (hb - ha) * (d + H) / (2 * H)); if (o > worst) { worst = o; at = s; } } }
  assert.ok(worst < 0.3, `${id}: the slope stands ${worst.toFixed(2)} m over the road at ${at}`);
});
