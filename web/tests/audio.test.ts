import test from 'node:test';
import assert from 'node:assert/strict';
import { BANDS, ENGINES, HITS, SR, bandRpm, engineLoop, hitSound, noiseLoop, peak, rms, type Engine } from '../src/audio/synth';
import { bandsAt, hear, heatFor, rpmFor, trackFor } from '../src/audio/model';
import { CUES, cueSound, type CueName } from '../src/audio/cues';
import { TUNES, tuneLoop } from '../src/audio/music';
import { Maker } from '../src/audio/maker';
import { AIR, CARTS, CITY, LOOPED, SEA_TO, STREETS, citySound, ferryAt, placeAt } from '../src/audio/city';
import { reflectionDelay, streetImpulse } from '../src/audio/space';
import { FLEET } from '../src/car/fleet';
import { MAX, Voices } from '../src/audio/voices';
const engines = Object.keys(ENGINES) as Engine[];
/** Strength of one engine order (cycles per crank turn) in a loop, dB. */
const order = (e: Engine, band: number, k: number): number => {
  const { data, rpm } = engineLoop(e, band, true), w = (2 * Math.PI * k * rpm) / 60 / SR; let re = 0, im = 0;
  for (let i = 0; i < data.length; i++) { re += data[i] * Math.cos(w * i); im += data[i] * Math.sin(w * i); }
  return 20 * Math.log10(Math.hypot(re, im) / data.length + 1e-9);
};
const mean = (v: number[]): number => v.reduce((a, b) => a + b) / v.length;
/** How far the strongest of the side orders sits from the firing order, averaged over the rev range, dB. */
const side = (e: Engine, fire: number, others: number[]): number => mean([1, 3, 5, 6, 7, 8, 9].map(b => Math.max(...others.map(k => order(e, b, k))) - order(e, b, fire)));
/** The jump where a loop wraps is no bigger than the jumps inside it. */
const seam = (x: Float32Array): number => { let inner = 0; for (let i = 1; i < x.length; i++) inner = Math.max(inner, Math.abs(x[i] - x[i - 1])); return Math.abs(x[0] - x[x.length - 1]) / inner; };

test('firing order: V6 third order, V12 sixth, cross-plane V8 fourth with strong half orders', () => {
  const v6 = side('v6', 3, [1.5, 4.5]), v12 = side('v12', 6, [3, 9]), v8 = side('v8', 4, [1.5, 2.5]);
  console.log('side order vs firing order, dB: v6', v6.toFixed(1), 'v12', v12.toFixed(1), 'v8', v8.toFixed(1));
  assert.ok(v6 < -8, `v6 ${v6}`); assert.ok(v12 < -10, `v12 ${v12}`); assert.ok(v8 > -8 && v8 < 0, `v8 ${v8}`);
});
test('the other six: flat six on third, flat-plane V8 with no half orders, raw V12 on sixth, straight six on third, big V8 burbling, five on 2.5', () => {
  const f6 = side('f6', 3, [1.5, 4.5]), v8f = side('v8f', 4, [1.5, 2.5]), v12r = side('v12r', 6, [3, 9]), i6t = side('i6t', 3, [1.5, 4.5]), v8b = side('v8b', 4, [1.5, 2.5]), i5t = side('i5t', 2.5, [1, 1.5, 3.5]);
  console.log('side order vs firing order, dB:', { f6, v8f, v12r, i6t, v8b, i5t });
  assert.ok(f6 < -6, `f6 ${f6}`); assert.ok(v8f < -25, `v8f ${v8f}`); assert.ok(v12r < -8, `v12r ${v12r}`); assert.ok(i6t < -18, `i6t ${i6t}`);
  assert.ok(v8b > -10 && v8b < 0, `v8b ${v8b}`); assert.ok(i5t > -15 && i5t < -4, `i5t ${i5t}`);
  const f6m = side('f6m', 3, [1.5, 4.5]); assert.ok(f6m < -6, `f6m ${f6m}`); // the mid-engined flat six leads on third order too
});
test('engine loops are seamless, level, in range and repitched by a quarter at most', () => {
  for (const e of engines) for (let b = 0; b < BANDS; b++) for (const on of [true, false]) {
    const l = engineLoop(e, b, on); assert.ok(seam(l.data) <= 1, `${e} ${b} ${on} seam ${seam(l.data)}`); assert.ok(peak(l.data) < 0.71 && rms(l.data) > 0.08, `${e} ${b} ${on}`);
    assert.ok(Math.abs(l.rpm / bandRpm(e, b) - 1) < 0.01);
  }
  for (const e of engines) for (let r = ENGINES[e].idle; r <= ENGINES[e].red; r += 37) {
    const [i, a, c] = bandsAt(e, r); assert.ok(Math.abs(a * a + c * c - 1) < 1e-9); for (const [n, g] of [[i, a], [i + 1, c]]) if (g > 0.01) assert.ok(r / bandRpm(e, n) > 0.78 && r / bandRpm(e, n) < 1.28, `${e} ${r} on band ${n}`);
  }
});
test('noise loops are seamless and one-shots start and end in silence', () => {
  for (const n of ['road', 'wind', 'hiss', 'scrub', 'squeal', 'scrape', 'nitro', 'turbo', 'water', 'street', 'room', 'rain', 'spray', 'crowd'] as const) { const x = noiseLoop(n); assert.ok(seam(x) <= 1, `${n} ${seam(x)}`); assert.ok(peak(x) <= 0.8 && rms(x) > 0.1, n); }
  for (const h of HITS) { const x = hitSound(h); assert.ok(x[0] === 0, h); assert.ok(Math.abs(x[x.length - 1]) < 1e-6, h); assert.ok(peak(x) <= 0.86, h); }
});
test('revs: idle at rest, clutch on the launch, red line at the top of a gear', () => {
  assert.equal(rpmFor('v8', 0.12, 0, 0), ENGINES.v8.idle); assert.ok(rpmFor('v8', 0.12, 1, 0) > 3000); assert.equal(rpmFor('v12', 1, 1, 60), ENGINES.v12.red);
});
test('a rival is panned to its side and drops in pitch once it has gone by', () => {
  const me = { x: 0, z: 0, h: 0, speed: 0 }, at = (x: number, z: number) => hear(me, { x, z, h: 0, speed: 50 }); // heading 0 is -Z
  assert.ok(at(3, 0).pan > 0.3 && at(-3, 0).pan < -0.3);
  assert.ok(at(1, 30).doppler > 1.1, 'behind and closing'); assert.ok(at(1, -30).doppler < 0.9, 'ahead and leaving'); assert.ok(Math.abs(at(3, 0).doppler - 1) < 0.02);
});
test('every car has its own engine voice', () => { const used = Object.values(FLEET).map(f => f.engine); assert.equal(new Set(used).size, used.length); for (const e of used) assert.ok(ENGINES[e], e); });
test('city loops are seamless, its events start and end in silence', () => {
  for (const k of CITY) { const x = citySound(k); assert.ok(peak(x) <= 0.85 && rms(x) > 0.02, k); if (LOOPED.includes(k)) assert.ok(seam(x) <= 1, `${k} ${seam(x)}`); else assert.ok(x[0] === 0 && Math.abs(x[x.length - 1]) < 1e-6, k); }
});
test('the echo follows the place: one wall on the coast, two in the shop street, sooner when near a wall', () => {
  const coast = placeAt(300, 2274), street = placeAt(1400, 2274);
  assert.deepEqual([coast.left, coast.right, coast.sea], [0, 1, 1]); assert.deepEqual([street.left, street.right, street.sea], [1, 1, 0]); assert.ok(placeAt(SEA_TO + 10, 2274).left > 0 && placeAt(SEA_TO + 10, 2274).left < 1);
  const inland = placeAt(10, 2274, 0); assert.deepEqual([inland.left, inland.sea], [1, 0]);
  assert.ok(reflectionDelay(7) < reflectionDelay(13) && reflectionDelay(13) < reflectionDelay(19));
  for (const x of streetImpulse(48000)) { assert.ok(Math.abs(x.reduce((e, v) => e + v * v, 0) - 1) < 1e-3); const late = x.subarray(48000).reduce((e, v) => e + v * v, 0); assert.ok(late < 0.01, `tail ${late}`); }
});
test('city sources stand where the world draws them', () => {
  assert.equal(CARTS.length, 8); assert.deepEqual(CARTS[0], [52, -10.4]); assert.deepEqual(ferryAt(0, 0), { x: -120, z: 40 });
  const far = ferryAt(1, Math.PI / 2 / 0.03); assert.ok(Math.abs(Math.hypot(far.x + 260, far.z + 240) - 210) < 1e-6);
});
test('music: the road picks its tune, the pace and the last lap push it, loops have no seam', () => {
  const r = (over: object) => trackFor({ phase: 'race', clock: 10, endAt: 0, player: { spec: {} }, ...over });
  assert.deepEqual([r({}), r({ player: { spec: { wet: true } } }), r({ police: {} }), r({ phase: 'finish', clock: 9, endAt: 2 })], ['raceway', 'rain', 'chase', 'menu']);
  assert.deepEqual([trackFor({ phase: 'race', clock: 10, endAt: 0, player: { spec: {} } }, { sun: true }), trackFor({ phase: 'race', clock: 10, endAt: 0, player: { spec: {} } }, { neon: true }), trackFor({ phase: 'race', clock: 10, endAt: 0, player: { spec: { wet: true } } }, { neon: true }), trackFor({ phase: 'race', clock: 10, endAt: 0, player: { spec: {} }, police: {} }, { sun: true })], ['sun', 'neon', 'rain', 'chase']);
  assert.ok(heatFor(10, false, false, false) < heatFor(60, false, false, false) && heatFor(60, false, false, false) < heatFor(60, true, false, false) && heatFor(60, false, true, false) === 1);
  for (const t of TUNES) { const x = tuneLoop(t, 0); assert.ok(seam(x) <= 1, `${t} ${seam(x)}`); assert.ok(peak(x) <= 0.8 && rms(x) > 0.1, t); }
});
test('cues: silent at both ends, interface ones short and quieter than the moments', () => {
  for (const k of Object.keys(CUES) as CueName[]) { const x = cueSound(k); assert.ok(x[0] === 0 && x[x.length - 1] === 0, k); }
  for (const k of ['tap', 'back', 'seg', 'car', 'no'] as const) assert.ok(cueSound(k).length < 0.3 * SR && peak(cueSound(k)) < 0.25, k);
  assert.ok(peak(cueSound('win')) > 0.6 && peak(cueSound('loss')) > 0.5);
});
test('without a worker the sounds are still made, engines before the rest and music last', async () => {
  const maker = new Maker(() => { throw new Error('no worker'); }), got: string[] = [], warn = console.warn; console.warn = () => {};
  const want = (name: string, rank: number) => maker.want(['cue', 'tap'], rank).then(m => { assert.ok(m.data.length); got.push(name); });
  await Promise.all([want('first', 1), want('music', 2), want('sfx', 1), want('engine', 0)]); console.warn = warn;
  assert.deepEqual(got, ['first', 'engine', 'sfx', 'music']); // the first was already in hand
});
test('each road sounds its own: Galata close and ringing with gulls, a far tram and a crowd at the tower; the avenue wide and dry', () => {
  assert.ok(AIR.galata.wall < AIR.coast.wall && AIR.galata.ring > 1 && AIR.galata.gulls && AIR.galata.bell && AIR.galata.square);
  assert.ok(AIR.bagdat.wall > AIR.coast.wall && AIR.bagdat.ring < 1 && !AIR.bagdat.gulls && !AIR.bagdat.square);
  // Yildirim: flats close on both sides, plain concrete, no tram and no crowd at night
  assert.ok(AIR.yildirim.wall < AIR.coast.wall && AIR.yildirim.ring > 1 && AIR.yildirim.gulls && !AIR.yildirim.bell && !AIR.yildirim.square);
  // Balat: the narrowest lanes, old stone and brick that ring most of all, gulls off the Golden Horn and a tram bell streets away
  assert.ok(AIR.balat.wall < AIR.yildirim.wall && AIR.balat.ring > AIR.yildirim.ring && AIR.balat.gulls && AIR.balat.bell && !AIR.balat.square);
  // Beyoglu: tall old fronts and a crowd that carries; Nisantasi: shop fronts behind trees, softer; no two roads share one air
  assert.ok(AIR.beyoglu.wall < AIR.coast.wall && AIR.beyoglu.ring > 1 && AIR.beyoglu.talk > AIR.coast.talk && !AIR.beyoglu.bell);
  assert.ok(AIR.nisantasi.wall > AIR.coast.wall && AIR.nisantasi.ring < 1);
  assert.ok(AIR.tokyo.wall < AIR.coast.wall && AIR.tokyo.ring > 1 && AIR.tokyo.talk > AIR.coast.talk && !AIR.tokyo.gulls && !AIR.tokyo.bell && AIR.tokyo.square);
  const airs = Object.values(AIR).map(a => JSON.stringify(a)); assert.equal(new Set(airs).size, airs.length);
});
test('the three countries share almost nothing on their streets', () => {
  const own = (c: keyof typeof STREETS) => { const { calls, ...slots } = STREETS[c]; return new Set([...Object.values(slots), ...calls]); };
  for (const [a, b] of [['tr', 'it'], ['tr', 'jp'], ['it', 'jp']] as const) assert.ok([...own(a)].filter(k => own(b).has(k)).length <= 2, `${a} ${b}`);
  for (const c of ['tr', 'it', 'jp'] as const) for (const k of own(c)) assert.ok(CITY.includes(k), k);
});

test('the town cannot crowd out a knock the player just made', () => {
  let begun = 0; const node = () => ({ gain: { value: 0 }, playbackRate: { value: 1 }, connect: () => undefined, disconnect: () => undefined, start: () => { begun++; } });
  const v = new Voices({ currentTime: 0, createBufferSource: node, createGain: node } as unknown as BaseAudioContext), b = { duration: 5 } as AudioBuffer, to = {} as AudioNode;
  for (let i = 0; i < MAX * 2; i++) v.shot(b, to, 1); const town = begun; assert.ok(town < MAX);
  v.shot(b, to, 1); assert.equal(begun, town); v.shot(b, to, 1, 1, 0, 0, true); assert.equal(begun, town + 1);
});
