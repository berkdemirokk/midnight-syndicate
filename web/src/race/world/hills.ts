/**
 * Hills, for the eye only: the simulation, targets, ghosts and online play stay flat. One height field per place, a pure function of
 * the road, so every phone has the same one. Everything is built and lit as if flat; only the last line of each vertex shader raises
 * the vertex on screen by H(there) - H(camera). The wet road's mirror is drawn flat: its picture is laid on the road and rides with it.
 */
import * as THREE from 'three';
import { PLACES, climbAt, type Edge, type PlaceId } from '../place';
import { rampSpots } from '../ramps';
import { hr } from './hour';
import type { Track } from '../sim';

/**
 * The lie of the land, after the real place; positive up, the grid at 0. top: metres the land would reach before the gradient limit; steep:
 * that limit; swell: small rolls on top. shore: rises with the distance from the water. peak: a hill round the point `s` of the lap.
 * side: climbs towards +x (east, a lap starting northwards). ridge: the start straight runs along a crest, the land falls either side.
 * Real streets here are often steeper (12 to 20 % in Galata, Balat, Naples); ours reach about 13-14 %, and heights are a fraction of the real ones.
 */
/** 'road': the land follows the road's own climb (profile: [distance, metres] eased between marks) and rises or falls away beside it:
 *  where place.open says 'drop' it falls steeply, 'rock' it rises steeply, elsewhere it rises gently. No gradient limit: the road climbs
 *  at its own grade and a hairpin's legs stand on terraces, as on a mountain. */
interface Land { shape: 'shore' | 'peak' | 'side' | 'ridge' | 'roll' | 'road'; top: number; steep: number; swell?: number; /** Length of the swell's waves against the usual: short ones make crests the road drops out of sight behind. */ wave?: number; from?: number; run?: number; s?: number }
const LAND: Record<PlaceId, Land> = {
  // Ortakoy and Besiktas: the Bosphorus road is level with the water, the slopes of Yildiz stand behind it
  // the European shore at the water, a climb to the bridge 40 m over the strait, the long fall back to the Asian shore, the low bridge home
  coast: { shape: 'road', top: 0, steep: 0 },
  // Istiklal runs level along its ridge; the side streets drop steeply towards Tophane and Kasimpasa
  beyoglu: { shape: 'ridge', top: -30, steep: 0.11, from: 36, run: 170, swell: 0 },
  // Nisantasi sits on a broad ridge in Sisli, falling to the Ihlamur and Dolapdere valleys
  nisantasi: { shape: 'ridge', top: -12, steep: 0.06, from: 70, run: 240 },
  // Galata climbs from the quays to the tower (ground about 35 to 60 m above the sea within a few hundred metres)
  galata: { shape: 'road', top: 0, steep: 0 },
  // Bagdat Avenue follows the low coastal plain of Kadikoy: nearly flat
  bagdat: { shape: 'roll', top: 0, steep: 0.04, swell: 2.5 },
  // Yildirim lies on the foot of Uludag (about 150 m up): one long climb towards the mountain
  yildirim: { shape: 'side', top: 36, steep: 0.122, from: 40, run: 300, swell: 4.5, wave: 0.55 },
  // Balat and Fener climb very steeply straight from the Golden Horn
  balat: { shape: 'road', top: 0, steep: 0 }, // along the Golden Horn level, then steep up the lanes and down again to the water
  // Uludag: flat on the grid, up the hairpins at about 9 %, over the crest and down the far side
  uludag: { shape: 'road', top: 0, steep: 0 },
  // Central Tokyo: low plateaus cut by small valleys, short gentle slopes
  tokyo: { shape: 'roll', top: 0, steep: 0.045, swell: 4 },
  // Osaka is flat but for the low Uemachi plateau (highest 38 m) behind the waterfront
  osaka: { shape: 'shore', top: 5, steep: 0.035, from: 160, run: 300 },
  // Kyoto's basin rises to the east into Higashiyama, the old lanes climbing towards Kiyomizu
  kyoto: { shape: 'side', top: 19, steep: 0.07, from: 30, run: 320, swell: 1 },
  // Naples climbs from the flat Caracciolo waterfront towards the Vomero (about 200 m)
  napoli: { shape: 'shore', top: 32, steep: 0.122, from: 36, run: 200, swell: 5, wave: 0.55 },
  // Como: a level lakefront, the hills (Brunate) standing behind the town
  como: { shape: 'shore', top: 18, steep: 0.066, from: 95, run: 190 },
  // Central Rome lies between about 13 and 60 m: the hills are low, the rises gentle
  roma: { shape: 'roll', top: 0, steep: 0.05, swell: 9 },
  // Izmir: the Kordon is dead flat; Kadifekale (186 m) rises well inland
  izmir: { shape: 'shore', top: 16, steep: 0.063, from: 210, run: 260 },
  // Ankara is hilly: the citadel hill over Ulus, and rolling slopes round it
  ankara: { shape: 'peak', top: 30, steep: 0.1, s: 415, from: 50, run: 280, swell: 3, wave: 0.6 },
};
/** The two lands either side of a strait, as polygons [x, z], each closed far out on its own side. */
export const straitLands = (t: Track): [number, number][][] => {
  t = t.base; const place = PLACES[t.place], L = t.length, quay = -7.5 - place.walk; if (!place.strait) return [];
  const walk = (edges: Edge[]): [number, number][] => edges.flatMap(e => { if (Array.isArray(e)) return [e];
    const [a, b] = e.s, way = b >= a ? 1 : -1, out: [number, number][] = []; for (let q = a; way > 0 ? q <= b : q >= b; q += way * 6) { const p = t.at(((q % L) + L) % L, quay); out.push([p.x, p.z]); } return out; });
  const e = walk(place.strait.east), w = walk(place.strait.west), N = e[0][1], S = e[e.length - 1][1];
  return [[...e, [4000, S], [4000, N]], ...(w.length ? [[...w, [-4000, w[w.length - 1][1]], [-4000, w[0][1]]] as [number, number][]] : [])]; // a shore with no far side: water all the way out
};
export const inside = (poly: [number, number][], x: number, z: number): boolean => { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const [xi, zi] = poly[i], [xj, zj] = poly[j]; if ((zi > z) !== (zj > z) && x < ((xj - xi) * (z - zi)) / (zj - zi) + xi) c = !c; } return c; };

/** Whether the land here follows the road (a mountain road, steep lanes): its ground between the legs is steep by design. */
export const followsRoad = (id: PlaceId): boolean => LAND[id].shape === 'road';
/** Grid step, how far the grid reaches past the road, and how far round a flat stretch nothing rises: road and pavements. */
export const CELL = 6, MARGIN = 190, FLAT = 21;

export class Field {
  readonly low: number; /** 1: open water; 2: the road's own deck over it */ readonly wet: Uint8Array; /** 1: within 24 m of the road's edge, where the land follows it (slopes draws it finer there) */ readonly close: Uint8Array; /** the land follows the road: drawn everywhere but on open water */ readonly follows: boolean; readonly x0: number; readonly z0: number; readonly nx: number; readonly nz: number; readonly h: Float32Array;
  constructor(tr: Track) {
    this.follows = LAND[tr.place].shape === 'road' && (!PLACES[tr.place].sea || !!PLACES[tr.place].strait); // a shore of its own lets its level water show through
    const t = tr.base; // the town is laid out along the forward road, whichever way the race runs
    const place = PLACES[t.place], land = LAND[t.place], L = t.length;
    const x0 = (this.x0 = Math.min(...t.x) - MARGIN), z0 = (this.z0 = Math.min(...t.z) - MARGIN);
    const nx = (this.nx = Math.ceil((Math.max(...t.x) + MARGIN - x0) / CELL) + 1), nz = (this.nz = Math.ceil((Math.max(...t.z) + MARGIN - z0) / CELL) + 1);
    const h = (this.h = new Float32Array(nx * nz));
    const swell = land.swell ?? 0, shore = place.sea ? Array.from({ length: Math.ceil((place.sea + 90) / 8) }, (_, k) => { const s = -45 + k * 8, p = t.at((s + L) % L, 0), q = t.at((s + 2 + L) % L, 0), l = Math.hypot(q.x - p.x, q.z - p.z) || 1; return [p.x, p.z, (q.x - p.x) / l, (q.z - p.z) / l]; }) : [];
    const peak = land.s === undefined ? undefined : t.at(land.s, 0), line = t.at(0, 0).x, ease = (v: number): number => { const k = Math.max(0, Math.min(1, v)); return k * k * (3 - 2 * k); };
    let seed = ([...t.place].reduce((a, c) => a * 31 + c.charCodeAt(0), 7) % 2147483646) + 1; const rnd = (): number => (seed = (seed * 16807) % 2147483647) / 2147483647;
    const waves = [[430, 0.5], [270, 0.33], [180, 0.17]].map(([long, a]) => { const q = rnd() * Math.PI * 2, len = long * (land.wave ?? 1); return [(Math.cos(q) * 2 * Math.PI) / len, (Math.sin(q) * 2 * Math.PI) / len, rnd() * 7, a]; });
    const fixed = new Uint8Array(nx * nz), near = { i: 0, s: 0, d: 0, tx: 0, tz: 0 }, wet = (place.open ?? []).some(o => o[3] === 'water');
    const openAt = (sf: number, side: number): string | undefined => { for (const [a, b, sd, what] of place.open ?? []) if (sd === side && sf > a && sf < b) return what; return undefined; };
    const rise = (sf: number): number => climbAt(t.place, sf, L);
    /** Cells on the water side of a shore: kept at 0 to the end. */
    const water = (this.wet = new Uint8Array(nx * nz)), lands = straitLands(t), deck = lands.length ? 9 : 2; const close = (this.close = new Uint8Array(nx * nz));
    for (let j = 1; j < nz - 1; j++) for (let i = 1; i < nx - 1; i++) {
      const x = x0 + i * CELL, z = z0 + j * CELL, k = j * nx + i; let v = 0;
      if (shore.length && !lands.length) { let best = 1e18, side = 0; for (const [px, pz, tx, tz] of shore) { const d = (x - px) ** 2 + (z - pz) ** 2; if (d < best) { best = d; side = (x - px) * -tz + (z - pz) * tx; } }
        // The water lies left of the road up to `sea`: all of that side is level, however far out
        if (side < -6 && this.nearest(t, x, z) > best - 100) water[k] = 1;
        if (land.shape === 'shore') v = land.top * ease((Math.sqrt(best) - land.from!) / land.run!); }
      if (peak) v = land.top * (1 - ease((Math.hypot(x - peak.x, z - peak.z) - land.from!) / land.run!));
      else if (land.shape === 'side') v = land.top * ease((x - line - land.from!) / land.run!);
      else if (land.shape === 'ridge') v = land.top * ease((Math.abs(x - line) - land.from!) / land.run!);
      if (swell) for (const [kx, kz, ph, a] of waves) v += swell * 2 * a * Math.sin(kx * x + kz * z + ph);
      if (land.shape === 'road' || wet) {
        t.near(x, z, -1, near); // the whole lap each time: the legs of a hairpin lie close on the ground and far apart along the road
        const sf = t.fwd(near.s), side = Math.sign(near.d) || 1, beyond = Math.abs(near.d) - 7.5 - place.walk, what = openAt(sf, side);
        if (lands.length ? !lands.some(p => inside(p, x, z)) : what === 'water' && beyond > 0) water[k] = 1;
        if (land.shape === 'road' && beyond <= deck) { fixed[k] = 1; if (water[k]) water[k] = 2; }
        if (land.shape === 'road' && beyond < 24) close[k] = 1;
        if (land.shape === 'road') v = (rise(sf) + (beyond > 0 ? Math.max(-55, Math.min(34, Math.max(0, beyond - CELL * 1.6) * (what === 'drop' ? -1.1 : what === 'rock' ? 1 : what === 'water' ? 0 : 0.22))) : 0)) * Math.min(1, Math.min(i, j, nx - 1 - i, nz - 1 - j) / 16); // down to nothing at the grid's edge; the land beside the road only starts to rise or fall a cell and a half back from the verge, so the road is never tipped by the land at its kerb and no tile of the slope lies over it
      }
      h[k] = water[k] === 1 ? 0 : v;
    }
    const pin = (s: number, level = land.shape === 'road' ? rise(tr.fwd(((s % L) + L) % L)) : 0): void => { const p = tr.at(((s % L) + L) % L, 0), r = Math.ceil(FLAT / CELL), ci = Math.round((p.x - x0) / CELL), cj = Math.round((p.z - z0) / CELL);
      for (let j = Math.max(0, cj - r); j <= Math.min(nz - 1, cj + r); j++) for (let i = Math.max(0, ci - r); i <= Math.min(nx - 1, ci + r); i++) if (Math.hypot(x0 + i * CELL - p.x, z0 + j * CELL - p.z) <= FLAT) { h[j * nx + i] = level; fixed[j * nx + i] = 1; } };
    for (const [a, b] of flats(tr)) for (let s = a; s <= b; s += 4) pin(s);
    // Nowhere steeper than the limit: each point is at most its neighbour plus the rise between them (two sweeps each way)
    if (land.shape !== 'road') {
    const a = land.steep * CELL, d = a * Math.SQRT2, rises = h.map(v => Math.max(0, v)), falls = h.map(v => Math.max(0, -v)); let g = rises; const low = (k: number, i: number, j: number, di: number, dj: number, up: number): void => { const u = i + di, v = j + dj; if (u >= 0 && v >= 0 && u < nx && v < nz && g[v * nx + u] + up < g[k]) g[k] = g[v * nx + u] + up; };
    // Hills and hollows are limited each on their own
    for (g of [rises, falls]) for (let pass = 0; pass < 2; pass++) for (const e of [1, -1]) for (let jj = 0; jj < nz; jj++) for (let ii = 0; ii < nx; ii++) { const i = e > 0 ? ii : nx - 1 - ii, j = e > 0 ? jj : nz - 1 - jj, k = j * nx + i; low(k, i, j, -e, 0, a); low(k, i, j, 0, -e, a); low(k, i, j, -e, -e, d); low(k, i, j, e, -e, d); }
    for (let k = 0; k < h.length; k++) h[k] = rises[k] - falls[k];
    }
    // A mountain road: the road and its verge keep the road's own climb; the ground between the legs of a hairpin is eased into a slope
    if (land.shape === 'road') { const tmp = new Float32Array(h.length); for (let pass = 0; pass < 14; pass++) { tmp.set(h); for (let j = 1; j < nz - 1; j++) for (let i = 1; i < nx - 1; i++) { const k = j * nx + i; if (!fixed[k] && water[k] !== 1) h[k] = 0.2 * tmp[k] + 0.2 * (tmp[k - 1] + tmp[k + 1] + tmp[k - nx] + tmp[k + nx]); } } }
    // Round the crests and the feet; what was level stays level
    const tmp = new Float32Array(h.length), level = h.map(v => (v === 0 ? 0 : 1));
    for (let pass = 0; pass < (land.shape === 'road' ? 0 : 4); pass++) { tmp.set(h); for (let j = 1; j < nz - 1; j++) for (let i = 1; i < nx - 1; i++) { const k = j * nx + i; h[k] = level[k] * (4 * tmp[k] + 2 * (tmp[k - 1] + tmp[k + 1] + tmp[k - nx] + tmp[k + nx]) + tmp[k - nx - 1] + tmp[k - nx + 1] + tmp[k + nx - 1] + tmp[k + nx + 1]) / 16; } }
    this.low = h.reduce((m, v) => Math.min(m, v), 0);
  }
  private nearest(t: Track, x: number, z: number): number { let best = 1e18; for (let i = 0; i < t.x.length; i += 4) { const d = (t.x[i] - x) ** 2 + (t.z[i] - z) ** 2; if (d < best) best = d; } return best; }
  /** Whether the nearest cell is land (or a deck), not open water. */
  dry(x: number, z: number): boolean { const i = Math.round((x - this.x0) / CELL), j = Math.round((z - this.z0) / CELL); return i < 0 || j < 0 || i >= this.nx || j >= this.nz || this.wet[j * this.nx + i] !== 1; }
  /** Metres of rise at a point, the same bilinear reading the shaders make. 0 outside the grid. */
  at(x: number, z: number): number {
    const u = Math.max(0, Math.min(this.nx - 1.001, (x - this.x0) / CELL)), v = Math.max(0, Math.min(this.nz - 1.001, (z - this.z0) / CELL)), i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j, k = j * this.nx + i, h = this.h;
    return (h[k] * (1 - a) + h[k + 1] * a) * (1 - b) + (h[k + this.nx] * (1 - a) + h[k + this.nx + 1] * a) * b;
  }
}
/** Stretches of the lap that stay level: the grid, ramps with their whole flight, under a bridge. */
export const flats = (t: Track): [number, number][] => [
  [-150, 90],
  ...(PLACES[t.place].sea ? [[-45, PLACES[t.place].sea + 20] as [number, number]] : []), // the road along the water
  /* the same in every mode, ramps standing or not */ ...rampSpots(t).map(r => [r.s - 14, r.s + r.len + (r.kind === 'low' ? 90 : 145)] as [number, number]),
  ...PLACES[t.place].lots.filter(l => l.what === 'rail').map(l => [l.s - 20, l.s + l.len + 20] as [number, number]),
];

// ---- the screen side ----

const map = { value: null as THREE.Texture | null }, box = { value: new THREE.Vector4() }, on = { value: new THREE.Vector2() };
const LIFT = `
uniform sampler2D hlMap; uniform vec4 hlBox; uniform vec2 hlOn;
void main(){ hlMain();
  // The vertex's place in the world, read back from where it was about to be drawn. Left alone: screen quads (w = 1), the sky (z = w), flat cameras
  if(hlOn.x>0. && projectionMatrix[2][3]<0. && abs(gl_Position.w-1.)>1e-5 && gl_Position.z!=gl_Position.w){
    vec3 v=vec3(gl_Position.x/projectionMatrix[0][0],gl_Position.y/projectionMatrix[1][1],-gl_Position.w); vec2 xz=(v*mat3(viewMatrix)).xz+cameraPosition.xz;
    gl_Position+=projectionMatrix*vec4(viewMatrix[1].xyz*(textureLod(hlMap,(xz-hlBox.xy)*hlBox.zw,0.).r-hlOn.y),0.); } }`;

type Compile = THREE.Material['onBeforeCompile'];
const wrapped = new WeakMap<Compile, Compile>();
const lifting = (own: Compile): Compile => {
  let f = wrapped.get(own); if (f) return f;
  f = function (this: THREE.Material, s, r) {
    own.call(this, s, r); if ((this as THREE.RawShaderMaterial).isRawShaderMaterial || s.vertexShader.includes('hlMain')) return;
    Object.assign(s.uniforms, { hlMap: map, hlBox: box, hlOn: on }); s.vertexShader = s.vertexShader.replace(/void\s+main\s*\(\s*(void)?\s*\)/, 'void hlMain()') + (s.vertexShader.includes('hlLev') ? LIFT.replace('-hlOn.y', '-hlOn.y+hlLev') : LIFT);
  };
  f.toString = () => own.toString(); // three tells programs apart by this text
  wrapped.set(own, f); wrapped.set(f, f); return f;
};
// Every material, whoever makes it and whatever it already does to its shader, gets the lift after its own changes
{
  const proto = THREE.Material.prototype as unknown as Record<string, unknown>, plain = proto.onBeforeCompile as Compile, mine = new WeakMap<THREE.Material, Compile>();
  Object.defineProperty(proto, 'onBeforeCompile', { configurable: true, get(this: THREE.Material) { return lifting(mine.get(this) ?? plain); }, set(this: THREE.Material, f: Compile) { mine.set(this, f); } });
}

/** Part of the slope ahead the view tips with, so a climb and a crest are felt. */
const AHEAD = 24;
/** Reduced motion: the view follows less of the slope. */
let TIP = 0.55;
let live: Field | undefined;
const dir = new THREE.Vector3(), flat = new THREE.Quaternion();
const tip = (cam: THREE.Camera): number => { cam.getWorldDirection(dir); const l = Math.hypot(dir.x, dir.z) || 1, x = cam.position.x, z = cam.position.z, ax = x + (dir.x / l) * AHEAD, az = z + (dir.z / l) * AHEAD, here = live!.at(x, z);
  // over open water (a bridge's side, the strait beyond a bend) the land ahead is no guide: keep level; and never more than a steep street's pitch
  const ahead = live!.dry(ax, az) ? live!.at(ax, az) : here; return Math.atan(Math.max(-0.25, Math.min(0.25, (ahead - here) / AHEAD))) * (live!.follows ? TIP * 0.45 : TIP); }; // where the land follows the road the camera leans less, so a climb reads as one
/** For marks placed on the screen by hand (name tags): moves a point of the flat world to where it is seen. Call before .project(cam). */
export const seen = (p: THREE.Vector3, cam: THREE.Camera): THREE.Vector3 => {
  if (!live) return p; const a = tip(cam), right = dir.set(1, 0, 0).applyQuaternion(cam.quaternion);
  p.y += live.at(p.x, p.z) - live.at(cam.position.x, cam.position.z); return p.sub(cam.position).applyAxisAngle(right, -a).add(cam.position);
};

// Three culls a thing where it stands in the flat world; cars, traffic and the rest that move must be tested where they are drawn
{
  const meets = THREE.Frustum.prototype.intersectsObject, ball = new THREE.Sphere();
  THREE.Frustum.prototype.intersectsObject = function (this: THREE.Frustum, o: THREE.Object3D): boolean {
    const g = (o as THREE.Mesh).geometry; if (!live || !on.value.x || o.userData.hlStill || !g || (o as THREE.InstancedMesh).isInstancedMesh) return meets.call(this, o as THREE.Mesh);
    const own = (o as THREE.SkinnedMesh).boundingSphere; if (!own && !g.boundingSphere) g.computeBoundingSphere(); ball.copy(own ?? g.boundingSphere!).applyMatrix4(o.matrixWorld); ball.center.y += live.at(ball.center.x, ball.center.z) - on.value.y;
    return this.intersectsSphere(ball);
  };
}

/** Hills are on only while the shared scene holding this group is drawn by the player's camera: never in the mirror, the garage or a bake. */
export const hills = (group: THREE.Object3D, field: Field, mirrored: () => boolean): void => {
  const half = new Uint16Array(field.h.length); for (let i = 0; i < half.length; i++) half[i] = THREE.DataUtils.toHalfFloat(field.h[i]);
  const tex = new THREE.DataTexture(half, field.nx, field.nz, THREE.RedFormat, THREE.HalfFloatType); tex.magFilter = tex.minFilter = THREE.LinearFilter; tex.needsUpdate = true;
  let scene: THREE.Scene | undefined, before: THREE.Scene['onBeforeRender'], after: THREE.Scene['onAfterRender'], turned = false;
  if (typeof matchMedia === 'function' && (matchMedia('(prefers-reduced-motion: reduce)').matches || /[?&]reduced\b/.test(location.search))) TIP = 0.3;
  group.addEventListener('added', () => {
    scene = group.parent as THREE.Scene; before = scene.onBeforeRender; after = scene.onAfterRender;
    scene.onBeforeRender = (_r, _s, cam) => {
      if (mirrored()) { on.value.set(0, 0); return; }
      live = field; map.value = tex; box.value.set(field.x0 - CELL / 2, field.z0 - CELL / 2, 1 / (field.nx * CELL), 1 / (field.nz * CELL)); on.value.set(1, field.at(cam.position.x, cam.position.z));
      flat.copy(cam.quaternion); cam.rotateX(tip(cam)); cam.updateMatrixWorld(); turned = true;
    };
    scene.onAfterRender = (_r, _s, cam) => { on.value.set(0, 0); if (turned) { cam.quaternion.copy(flat); cam.updateMatrixWorld(); turned = false; } };
  });
  group.addEventListener('removed', () => { if (scene) { scene.onBeforeRender = before; scene.onAfterRender = after; scene = undefined; } live = undefined; on.value.set(0, 0); tex.dispose(); });
};

/**
 * A straight edge stays straight when its ends are raised, and the ground under it does not. Edges longer than `min` that would stand more
 * than `tol` metres off the land are halved, again and again; neighbours judge a shared edge alike, so no crack opens.
 */
export const drape = (g: THREE.BufferGeometry, at: THREE.Vector3, field: Field, tol: number, min: number): void => {
  const P = g.getAttribute('position'), index = g.index; if (!index || (g as THREE.InstancedBufferGeometry).isInstancedBufferGeometry) return;
  const x: number[] = [], z: number[] = [], y: number[] = [], made: [number, number][] = [], mids = new Map<string, number>(), deep: number[] = [], n = P.count;
  for (let i = 0; i < n; i++) { x.push(P.getX(i) + at.x); y.push(P.getY(i) + at.y); z.push(P.getZ(i) + at.z); }
  // What a house holds level (kit.ts Bag.home) keeps its long edges straight whatever the land does
  const gl = g.getAttribute('gloss'), ax = g.getAttribute('ax'), level = gl?.itemSize === 4 ? (i: number): boolean => i < n && gl.getW(i) > 0 : ax?.itemSize === 3 ? (i: number): boolean => i < n && ax.getZ(i) !== 0 : (): boolean => false;
  const mid = (a: number, b: number): number => {
    if (level(a) || level(b)) return -1;
    const dx = x[b] - x[a], dz = z[b] - z[a], l = Math.hypot(dx, dz); if (!(l >= min && l <= 600) || Math.max(deep[a] ?? 0, deep[b] ?? 0) >= 6) return -1; // judged by the two ends alone, so it ends and neighbours agree // the sea and the far shore are level
    const key = a < b ? `${a},${b}` : `${b},${a}`; let m = mids.get(key); if (m !== undefined) return m;
    const ha = field.at(x[a], z[a]), hb = field.at(x[b], z[b]); let off = 0; for (const t of [0.25, 0.5, 0.75]) off = Math.max(off, Math.abs(field.at(x[a] + dx * t, z[a] + dz * t) - (ha + (hb - ha) * t)));
    if (!(off > tol)) m = -1; else { m = x.length; deep[m] = Math.max(deep[a] ?? 0, deep[b] ?? 0) + 1; x.push((x[a] + x[b]) / 2); y.push((y[a] + y[b]) / 2); z.push((z[a] + z[b]) / 2); made.push([a, b]); }
    mids.set(key, m); return m;
  };
  const out: number[] = [], split = (a: number, b: number, c: number): void => {
    const ab = mid(a, b), bc = mid(b, c), ca = mid(c, a);
    if (ab >= 0 && bc >= 0 && ca >= 0) { split(a, ab, ca); split(ab, b, bc); split(ca, bc, c); split(ab, bc, ca); }
    else if (ab >= 0 && bc >= 0) { split(ab, b, bc); split(a, ab, bc); split(a, bc, c); }
    else if (bc >= 0 && ca >= 0) { split(bc, c, ca); split(b, bc, ca); split(b, ca, a); }
    else if (ca >= 0 && ab >= 0) { split(ca, a, ab); split(c, ca, ab); split(c, ab, b); }
    else if (ab >= 0) { split(a, ab, c); split(ab, b, c); }
    else if (bc >= 0) { split(b, bc, a); split(bc, c, a); }
    else if (ca >= 0) { split(c, ca, b); split(ca, a, b); }
    else out.push(a, b, c);
  };
  for (let i = 0; i < index.count; i += 3) split(index.getX(i), index.getX(i + 1), index.getX(i + 2));
  if (!made.length) return;
  for (const [name, a] of Object.entries(g.attributes)) {
    const size = a.itemSize, Type = ((a as THREE.InterleavedBufferAttribute).data?.array ?? a.array).constructor as new (n: number) => THREE.TypedArray, to = new THREE.BufferAttribute(new Type(x.length * size), size, a.normalized);
    for (let i = 0; i < n; i++) for (let k = 0; k < size; k++) to.setComponent(i, k, a.getComponent(i, k));
    made.forEach(([p, q], j) => { for (let k = 0; k < size; k++) to.setComponent(n + j, k, (to.getComponent(p, k) + to.getComponent(q, k)) / 2); });
    g.setAttribute(name, to);
  }
  g.setIndex(new THREE.BufferAttribute(x.length < 65536 ? new Uint16Array(out) : new Uint32Array(out), 1));
};

/** Ground under the raised quarters: the flat land of the place stays where it was, this follows the hills just under the street.
 *  Where the land follows the road it is the whole ground, so it carries its own light: each corner is shaded by the slope it stands on
 *  against the sun, and turns from grass or earth to bare rock where it is steep (tint: [ground, rock]). */
/** The colour woods give a slope seen from far off. */
const WOOD = new THREE.Color(0x24331f);
export const slopes = (field: Field, material: THREE.Material, tint?: [number, number, number?]): THREE.Mesh[] => {
  const STEP = field.follows ? 2 : 3, tiles = new Map<string, { p: number[]; c: number[] }>(), sun = new THREE.Vector3(...hr.dir).normalize(), night = new THREE.Color(hr.land);
  const g = new THREE.Color(tint?.[0] ?? hr.land), rock = new THREE.Color(tint?.[1] ?? hr.land), warm = hr.sun && hr.lamp > 0 ? [0.95, 0.72, 0.6] : [1, 1, 1], c = new THREE.Color(), dry = g.clone().lerp(new THREE.Color(0x8a7a50), 0.6), snow = new THREE.Color(0xeef2f7), moon = new THREE.Color(0x4a5a86);
  const shade = (x: number, z: number): THREE.Color => {
    const dx = (field.at(x + 3, z) - field.at(x - 3, z)) / 6, dz = (field.at(x, z + 3) - field.at(x, z - 3)) / 6, l = Math.hypot(dx, 1, dz), up = 1 / l, lit = (-dx * sun.x + sun.y - dz * sun.z) / l;
    // mottled: brighter and darker tufts, broad drier patches; snow above the snow line where the place has one
    const tuft = Math.sin(x * 12.9898 + z * 78.233) * 43758.5453, n = tuft - Math.floor(tuft), patch = 0.5 + 0.5 * Math.sin(x * 0.031 + Math.sin(z * 0.023) * 2) * Math.cos(z * 0.027 + x * 0.008);
    if (!hr.sun) return tint ? c.copy(g).lerp(rock, Math.min(1, Math.max(0, (1 - up - 0.18) * 3))).lerp(moon, 0.5).multiplyScalar(0.17 * (0.8 + 0.6 * Math.max(0, lit)) * (0.6 + 0.8 * n) * (0.8 + 0.4 * patch)) : c.copy(night).multiplyScalar(0.6 + 0.4 * up); // moonlight on the slopes, mottled, the steep rock apart from the grass: not one flat dark sheet
    // far off the slopes read as woods and scrub, not paint: broad dark blotches of trees on the gentler ground, a lighter scrub between
    const woods = 0.5 + 0.5 * Math.sin(x * 0.019 + Math.sin(z * 0.013 + x * 0.004) * 2.6) * Math.cos(z * 0.017 - x * 0.006 + Math.sin(x * 0.011) * 1.7), wood = Math.max(0, Math.min(1, (woods - 0.56) * 5)) * Math.max(0, Math.min(1, (up - 0.72) * 6));
    c.copy(g).lerp(dry, patch * patch * 0.8).lerp(rock, Math.min(1, Math.max(0, (1 - up - 0.18) * 3))); if (tint?.[2] !== undefined) c.lerp(snow, Math.min(1, 1.7 * Math.min(1, Math.max(0, (field.at(x, z) - tint[2]) / 10)) * Math.max(0, up * 1.3 - 0.35) * (patch < 0.62 ? 1 : 0.25) * (0.7 + 0.4 * n))); // in patches, and not on the steep
    // then the trees over all of it, snow or grass: the blotches of wood, and single dark trees scattered over the open ground between
    // (not on the verge itself, where the trees stand as trees and the ground is gravel and grass)
    const ci = Math.round((x - field.x0) / CELL), cj = Math.round((z - field.z0) / CELL), verge = ci >= 0 && cj >= 0 && ci < field.nx && cj < field.nz && field.close[cj * field.nx + ci] === 1;
    if (tint && !verge) c.lerp(WOOD, Math.min(0.92, wood * (0.7 + 0.3 * n) + (n > 0.78 ? 0.55 : 0) * Math.max(0, Math.min(1, (up - 0.8) * 8))));
    else if (tint) c.multiplyScalar(0.86 + 0.28 * Math.abs(Math.sin(x * 1.7 + z * 2.3) * Math.cos(x * 2.9 - z * 1.3))); // gravel and tufts on the verge: no flat sheet
    c.multiplyScalar((0.5 + 0.75 * Math.max(0, lit)) * (0.78 + 0.44 * n)); return c.setRGB(c.r * warm[0], c.g * warm[1], c.b * warm[2]);
  };
  // Near the road, where the land follows it, the tiles are one cell (6 m), so a slope rising from the verge never lies over the road's
  // surface between its edges; farther off two cells. Where the two sizes meet, each side hangs a skirt down from its edge to hide the seam.
  const fine = (i: number, j: number): boolean => { if (!field.follows) return false; for (let v = 0; v <= STEP; v++) for (let u = 0; u <= STEP; u++) { const a = i + u, b = j + v; if (a < field.nx && b < field.nz && field.close[b * field.nx + a]) return true; } return false; };
  const bag = (i: number, j: number): { p: number[]; c: number[] } => { const key = `${Math.floor(i / 48)},${Math.floor(j / 48)}`; let p = tiles.get(key); if (!p) tiles.set(key, (p = { p: [], c: [] })); return p; };
  const put = (p: { p: number[]; c: number[] }, x: number, y: number, z: number): void => { p.p.push(x, y, z); if (field.follows && tint) { const k = shade(x, z); p.c.push(k.r, k.g, k.b); } };
  const tile = (i: number, j: number, n: number): boolean => {
    let most = 0, dry = 0, deck = 0; for (let v = 0; v <= n; v++) for (let u = 0; u <= n; u++) { const k = (j + v) * field.nx + i + u; most = Math.max(most, Math.abs(field.h[k])); dry += field.wet[k] ? 0 : 1; deck += field.wet[k] === 2 ? 1 : 0; }
    if (field.follows ? !dry || deck : most < 0.05) return false; // over the water a bridge carries the road; nothing stands under it
    const p = bag(i, j), x = field.x0 + i * CELL, z = field.z0 + j * CELL, s = n * CELL, y = -0.55; // a little deep: in a hollow these flat triangles run above the land they stand for
    for (const [a, b] of [[0, 0], [0, s], [s, 0], [s, 0], [0, s], [s, s]]) put(p, x + a, y, z + b);
    return true;
  };
  const skirt = (i: number, ax: number, az: number, bx: number, bz: number, j: number): void => { const p = bag(i, j); for (const [x, y, z] of [[ax, -0.55, az], [bx, -0.55, bz], [bx, -4.55, bz], [ax, -0.55, az], [bx, -4.55, bz], [ax, -4.55, az]] as const) put(p, x, y, z); };
  for (let j = 0; j + STEP < field.nz; j += STEP) for (let i = 0; i + STEP < field.nx; i += STEP) {
    const here = fine(i, j);
    if (here) { for (let v = 0; v < STEP; v++) for (let u = 0; u < STEP; u++) tile(i + u, j + v, 1); }
    else if (!tile(i, j, STEP)) continue;
    if (!field.follows) continue;
    // a skirt along each edge this block shares with a block of the other size
    const x = field.x0 + i * CELL, z = field.z0 + j * CELL, s = STEP * CELL;
    for (const [di, dj, ax, az, bx, bz] of [[-1, 0, x, z, x, z + s], [1, 0, x + s, z, x + s, z + s], [0, -1, x, z, x + s, z], [0, 1, x, z + s, x + s, z + s]] as const) {
      const ni = i + di * STEP, nj = j + dj * STEP; if (ni < 0 || nj < 0 || ni + STEP >= field.nx || nj + STEP >= field.nz) continue; if (fine(ni, nj) !== here) skirt(i, ax, az, bx, bz, j); }
  }
  const own = field.follows && tint ? new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide }) : material;
  return [...tiles.values()].map(p => { const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(p.p, 3)); if (p.c.length) geo.setAttribute('color', new THREE.Float32BufferAttribute(p.c, 3)); geo.computeBoundingSphere(); return new THREE.Mesh(geo, own); });
};

/** Keeps a mesh's culling sphere where the shader will draw it: raised by the land under it, less the camera's own height. */
export const culled = (o: THREE.Mesh, field: Field): ((camH: number) => void) | undefined => {
  const g = o.geometry; if (!o.frustumCulled || (o as unknown as THREE.InstancedMesh).isInstancedMesh) return;
  if (!g.boundingSphere) g.computeBoundingSphere(); const s = g.boundingSphere!, P = g.getAttribute('position'), y = s.center.y, h = field.at(o.position.x + s.center.x, o.position.z + s.center.z);
  let spread = 0; for (let i = 0; i < P.count; i++) spread = Math.max(spread, Math.abs(field.at(o.position.x + P.getX(i), o.position.z + P.getZ(i)) - h));
  s.radius += spread; o.userData.hlStill = true; /* its sphere is moved here, not by the frustum test */ return camH => { s.center.y = y + (camH < -1e8 ? 0 : h - camH); };
};
