import type { PlaceId } from './place';
/** Bosphorus night: assembles the city from src/race/world/, decides each frame what is drawn, and renders the mirror image. */
import * as THREE from 'three';
import { Car } from '../car/car';
import { join, joined, KIND, lookOf } from '../car/merge';
import { q, tier } from '../ctx';
import type { Track } from './sim';
import { district, dressAtlas } from './world/atlas';
import { dress, type Glow, type Pair } from './world/dress';
import { Fronts, frontMaterial, plan, shell, signs } from './world/houses';
import { Bag, KERB, Layout, canvas } from './world/kit';
import { Life, type Spot, type Wisp } from './world/life';
import { FERRY, horn, landmarks, lots } from './world/landmarks';
import { ground, land, type Reflect } from './world/road';
import { dressMaterial, glowMaterial, inMirror, setHour, time } from './world/shader';
import { bakeShadow, hr } from './world/hour';
import { skyline, terraces, valley, wild } from './world/wild';
import { PLACES, hasTunnel } from './place';
import type { Time } from './place';
import { farShore, mountain, sky } from './world/sky';
import { quaySquare, streaks } from './world/quay';
import { span } from './world/span';
import { italianShore, italianSigns } from './world/italy';
import { beacon, tokyoSigns } from './world/tokyo';
import { CITIES } from './world/cities';
import { rain as rainfall } from './world/rain';
import { snow as snowfall } from './world/snow';
import { sideLane } from './world/lane';
import { setPieces } from './world/sets';
import { Field, culled, drape, hills, slopes } from './world/hills';
import { landDraped } from './world/ground';
import { moments } from './world/moments';
import { tube, tunnel, tunnelShade } from './world/tunnel';
import { streetTube } from '../car/paint';
import { shadows, traffic, type Parked } from './world/traffic';

export { type Reflect };
/** Distances in metres from the camera to the nearest edge of a stretch of street. */
const D = tier === 'phone' ? { near: 18, far: 200, front: 440, mirrorFar: 34, mirrorFront: 200, plain: 90, chunk: 76, boxes: 60 } : { near: 85, far: 520, front: 900, mirrorFar: 180, mirrorFront: 620, plain: 260, chunk: 60, boxes: 150 };
/** Phone: where a place's own fronts are heavy, the whole copy of its houses gives way to the thinned one sooner than D.plain. */
const FINE: Partial<Record<PlaceId, number>> = { tokyo: 46, nisantasi: 80, ankara: 66, roma: 74 };
/** And where the thinned one itself stops being drawn: far off in the night haze. */
const FAR: Partial<Record<PlaceId, number>> = { tokyo: 290, ankara: 360 };
/** One mesh and where it is drawn: [from, to) metres in the picture and in the mirror; to = 0 means never. */
interface Item { o: THREE.Mesh; r: number; main: [number, number]; mirror: [number, number]; at?: THREE.Vector3; way?: THREE.Vector3; /** measured from this sphere instead of its own */ by?: THREE.Sphere; }
const ALWAYS: [number, number] = [-1e9, 1e9], NEVER: [number, number] = [0, 0];

/** The tightest-centred sphere round several meshes together, as one mesh's own would be: centre of their box, out to the farthest vertex. */
const sphere = (ms: THREE.Mesh[]): THREE.Sphere => { const box = new THREE.Box3(), v = new THREE.Vector3(); for (const m of ms) { m.geometry.computeBoundingBox(); box.union(m.geometry.boundingBox!.clone().translate(m.position)); } const c = box.getCenter(new THREE.Vector3()); let r = 0;
  for (const m of ms) { const P = m.geometry.getAttribute('position'); for (let i = 0; i < P.count; i++) r = Math.max(r, v.fromBufferAttribute(P, i).add(m.position).distanceToSquared(c)); } return new THREE.Sphere(c, Math.sqrt(r)); };
const glowTex = (): THREE.Texture => new THREE.CanvasTexture(canvas(128, 128, x => { const g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.25, 'rgba(255,255,255,.42)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); }));

export class World {
  readonly group = new THREE.Group();
  readonly reflect: Reflect = { tex: { value: null }, mat: { value: new THREE.Matrix4() }, on: { value: 1 } };
  /** Hidden while the mirror image is drawn. */
  readonly wet: THREE.Object3D[] = [];
  readonly lamps: THREE.Vector3[] = [];
  readonly glow = glowTex();
  readonly time = time;
  /** Resolves when bridge, mosque and ferries are in. */
  readonly ready: Promise<void>;
  private readonly drops: THREE.Object3D[] = [];
  private readonly items: Item[] = []; private readonly lights: Glow[] = []; private readonly life: Life; private readonly nearAt: THREE.Mesh[] = [];
  /** The hills of this place (world/hills.ts) and the culling spheres that have to ride them. */
  readonly field: Field; private readonly raised: ((camH: number) => void)[] = [];
  constructor(readonly track: Track, hour: Time = 'night', rain = false, snowing = false, reverse = false) {
    setHour(hour, rain, snowing, track.place); // before anything is built: shaders and baked vertices read it
    const t = track;
    const lay = new Layout(t); lay.reverse = reverse; this.lamps.push(...lay.left, ...lay.right);
    this.field = new Field(t); if (!q.has('flat')) lay.rise = (x, z) => this.field.at(x, z), hills(this.group, this.field, () => inMirror.value > 0); // ?flat: review only, the picture without them
    const free = (o: THREE.Mesh, mirror: boolean, tol = 0.08, min = 6): void => { this.lift(o, tol, min); this.group.add(o); if (!mirror) this.wet.push(o); };
    free(sky(), true); if (lay.sea) for (const h of farShore(lay.place.inlet ? 0.5 : 1)) free(h, true); if (t.place === 'yildirim') { free(mountain(), true); free(skyline(-330, -700, 700, 0.34), false, 1e9); } /* Uludag behind, the domes and minarets of the old town across the valley */ /* inland the streets themselves are the horizon */ for (const m of ground(lay, this.reflect)) free(m, false, 0.004, 3); // road and paint lie within 6 mm of each other
    const earth = new THREE.MeshBasicMaterial({ color: hr.land, side: THREE.DoubleSide }); const flatLand = new THREE.Mesh(land(lay), earth); if (!lay.sea && !q.has('flat')) flatLand.position.y = this.field.low; /* under the deepest hollow */ if (landDraped(lay)) free(flatLand, false); else { this.group.add(flatLand); this.wet.push(flatLand); } const tint: [number, number, number?] | undefined = lay.place.street.wild ? [0x55613c, 0x5f5c52, 72] : lay.place.street.terraces || lay.t.place === 'galata' ? [0x857b6c, 0x7a7266] : lay.place.strait ? [0x66704c, 0x7c776c] : undefined; /* the whole ground where the land follows the road */ for (const m of q.has('flat') ? [] : slopes(this.field, earth, tint)) free(m, false, 1e9); if (lay.t.place === 'galata') free(skyline(-575, -900, 1100), false, 1e9); // the old city across the Golden Horn
    if (lay.place.street.wild) { if (hr.sun) earth.color.set(0x56644f); free(valley(lay, this.field.low), false, 1e9); } // the valley floor in the haze, a town far below
    const atlas = dressAtlas(); const pen = (atlas.image as HTMLCanvasElement).getContext('2d')!, neon = lay.place.houses.tokyo, italy = lay.place.houses.italy, city = CITIES[t.place]; if (neon) tokyoSigns(pen); else { signs(pen); if (italy) italianSigns(pen); city?.signs?.(pen); }
    const home = PLACES[t.place]; district(pen, home.name.tr.toLocaleUpperCase(home.country === 'tr' ? 'tr' : 'it'));
    const mat = dressMaterial(atlas), front = frontMaterial(lay), n = Math.ceil(t.length / D.chunk), houses = plan(lay), at = (s: number): number => Math.min(n - 1, Math.floor((((s % t.length) + t.length) % t.length) / D.chunk));
    // A dense quarter (close blocks, kerbs lined with cars) keeps its near detail in half chunks, so less of it is drawn behind and beside the camera
    const dense = lay.place.street.edge === 'kerb', cut = dense ? 2 : 1, atN = (s: number): number => Math.min(n * cut - 1, Math.floor((((s % t.length) + t.length) % t.length) / (D.chunk / cut)));
    const pairs: Pair[] = Array.from({ length: n }, () => ({ near: new Bag(lay), far: new Bag(lay) })), halves: Pair[] = Array.from({ length: n * cut }, (_, k) => (cut === 1 ? pairs[k] : { near: new Bag(lay), far: pairs[Math.floor(k / cut)].far })), body = pairs.map(() => new Bag(lay)), lit = pairs.map(() => new Bag(lay)), fronts = pairs.map(() => new Fronts(lay)), used = new Set<number>();
    for (const h of houses) { const c = at(h.s); used.add(c); if (!h.block) fronts[c].house(h); shell(body[c], h, fronts[c], lit[c]); }
    const spots: Spot[] = [], wisps: Wisp[] = [], cars: Parked[] = []; dress(lay, s => halves[atN(s)], houses, this.lights, spots, wisps, cars); sideLane(lay, s => halves[atN(s)], this.lights, spots, wisps, cars); wild(lay, s => halves[atN(s)]); terraces(lay, s => halves[atN(s)]);
    // The sun's shade: houses from the plan, tree crowns from the leaf sprays just built
    // Parked cars arrive later, so their shade is laid here from where they will stand; the lots add their own buildings
    const parked = cars.map(c => { const p = t.at(c.s, c.d); return { x: p.x - Math.sin(p.h) * 2.2, z: p.z - Math.cos(p.h) * 2.2, turn: p.h, half: 0.9, deep: 4.4, high: 1.5 }; });
    const shade = houses.map(h => ({ x: h.x, z: h.z, turn: h.turn, half: h.w / 2, deep: 10.8, high: h.block ? 4.6 + h.floors * 3.25 * h.tall + 1.6 : Fronts.height(h) + 1.1 }));
    const inland = lots(lay, this.lights, spots, shade), quay = lay.sea ? quaySquare(lay, this.lights, spots, wisps) : undefined;
    const over = setPieces(lay, s => halves[atN(s)], s => lit[at(s)], this.lights);
    const leaves: number[] = []; for (const { near: b } of halves) for (let v = 0; v < b.p.length / 3; v++) { const u = b.t[v * 2], w = b.t[v * 2 + 1]; if (u > 0.4375 && u < 0.6875 && w > 0.25 && w < 0.5) leaves.push(b.p[v * 3], b.p[v * 3 + 1], b.p[v * 3 + 2]); }
    bakeShadow([...shade, ...parked, ...over, ...tunnelShade(lay)], leaves, this.lamps);
    if (hr.rain) { const drips: number[] = []; for (const h of houses) if (!h.arcade && (!h.block || h.top)) { const eave = h.top ?? 0, wide = eave ? h.w / 2 - 0.25 : 2.6; /* an old row house drips off its eaves, the rest off the awnings */ for (let x = -wide; x <= wide; x += 0.65) { const o = Math.sin(h.turn), c = Math.cos(h.turn), out = eave ? (h.eave ?? 0.6) - 0.04 : 1.25; drips.push(h.x + c * x + o * out, eave || 3.1, h.z - o * x + c * out); } } for (const o of rainfall(this.lamps, drips)) { free(o as THREE.Mesh, false); this.drops.push(o); } }
    if (hr.snow) for (const o of snowfall(this.lamps)) { free(o as THREE.Mesh, false); this.drops.push(o); }
    if (hasTunnel(t.place)) { streetTube.value.copy(tube(lay)); for (const m of tunnel(lay)) free(m, m.renderOrder === 0); } else streetTube.value.set(1e6, 1e6, 0); // no tunnel: nowhere is inside one
    this.life = new Life(lay, spots, wisps, s => this.nearAt[atN(s)]?.visible ?? false); for (const o of this.life.objects) free(o as THREE.Mesh, !!o.userData.mirror);
    for (const o of [...moments(lay).children]) free(o as THREE.Mesh, false); // waves, pigeons, a train: src/race/world/moments.ts
    this.ready = Promise.all([lay.sea ? city?.shore ? city.shore(lay, this.lights) : italy ? italianShore(lay, this.lights) : (lay.place.inlet ? horn(lay, this.lights) : landmarks(lay, this.lights)) : undefined, traffic()]).then(([l, park]) => {
      for (const b of inland) { this.put(b.mesh(mat), [-1e9, D.plain / 2], NEVER); this.put(b.thin(0.55).mesh(mat), [D.plain / 2, D.front], [-1e9, D.mirrorFront]); }
      // Where many cars line the kerbs (a quarter's block streets, folded close together) the farther ones are boxes: the same chunk, two distances
      const boxes = dense ? pairs.map(p => p.far.clone()) : undefined;
      for (const c of cars) park(halves[atN(c.s)].near, pairs[at(c.s)].far, c, boxes?.[at(c.s)]);
      this.group.add(shadows(c => { const p = t.at(c.s, c.d); return new THREE.Matrix4().makeRotationY(p.h + c.rot).setPosition(p.x, KERB + 0.02, p.z); }, cars));
      // Lit signs are never thinned out: their letters have to read far down the street and in the wet road
      for (const n of lit) if (n.tris) this.put(n.mesh(mat), [-1e9, tier === 'phone' && neon ? 340 : D.front], [-1e9, tier === 'phone' && neon ? 140 : D.mirrorFront]);
      if (city?.far) { const far = new Bag(lay); city.far(far, this.lights); this.put(far.mesh(mat), ALWAYS, ALWAYS); }
      if (neon) { const far = new Bag(lay); beacon(far, 10, -640, this.lights); this.put(far.mesh(mat), ALWAYS, ALWAYS); }
      pairs.forEach((p, i) => {
        if (used.has(i)) { if (fronts[i].tris) this.put(fronts[i].mesh(front), [-1e9, D.front], [-1e9, D.mirrorFront]); const fine = dense ? D.plain * 0.75 : (tier === 'phone' && FINE[t.place]) || D.plain; this.put(body[i].mesh(mat), [-1e9, fine], dense ? NEVER : [-1e9, D.mirrorFar]); if (dense) { this.put(body[i].thin(0.6).mesh(mat), [fine, D.plain * 2.4], [-1e9, D.mirrorFar]); this.put(body[i].thin(1.8).mesh(mat), [D.plain * 2.4, D.front], NEVER); } else this.put(body[i].thin(tier === 'phone' && neon ? 1.1 : 0.6).mesh(mat), [fine, (tier === 'phone' && FAR[t.place]) || D.front], NEVER); } // the quarter's flats are many and close: a third, coarser copy far off, and the mirror takes the coarser one
        // the halves switch together, as one chunk would; the renderer then leaves out the half that is behind or beside the camera
        const hs = Array.from({ length: cut }, (_, j) => halves[i * cut + j].near.mesh(mat)), by = cut > 1 ? sphere(hs) : undefined;
        hs.forEach((m, j) => { const k = i * cut + j; if (by && !halves[k].near.tris) return; const it = this.put(m, [-1e9, D.near], NEVER); it.by = by; this.nearAt[k] = it.o; }); if (p.far.tris) { this.put(p.far.mesh(mat), [D.near, boxes ? D.boxes : D.far], boxes ? NEVER : [-1e9, D.mirrorFar]); if (boxes) this.put(boxes[i].mesh(mat), [D.boxes, D.far], [-1e9, D.mirrorFar]); } // the wet road's blurred mirror takes the coarser copies
      });
      if (!l) return this.points();
      if (quay) { this.put(quay.mesh(mat), [-1e9, 120], NEVER); this.put(quay.thin(0.7).mesh(mat), [120, D.front], [-1e9, D.mirrorFront]); }
      free(streaks(l.shine), false); if ('far' in l) free(l.far, true); if (l.spans) free(span(l.spans), true);
      this.put(l.bridge.mesh(dressMaterial(atlas, 0.35)), ALWAYS, ALWAYS); this.put(l.shore.mesh(mat), [-1e9, D.plain], NEVER); this.put(l.shore.thin(0.8).mesh(mat), [D.plain, D.front], [-1e9, D.mirrorFront]);
      for (const f of l.ferries) for (const i of [this.put(f.b.mesh(mat), [-1e9, 160], NEVER), this.put(f.b.thin(1.4).mesh(mat), [160, 1e9], tier === 'phone' ? NEVER : ALWAYS)]) { i.at = i.o.position.clone(); i.way = f.way; }
      this.put(l.mosque.mesh(mat), [-1e9, 130], NEVER); this.put(l.mosque.thin(0.55).mesh(mat), [130, D.plain * 2], NEVER); this.put(l.mosque.thin(1.1).mesh(mat), [D.plain * 2, 1e9], NEVER); this.put(l.mosque.thin(1.7).mesh(mat), NEVER, ALWAYS); this.points();
    });
  }
  private put(o: THREE.Mesh, main: [number, number], mirror: [number, number]): Item { const r = o.geometry.boundingSphere!.radius; if (main[0] > 0) this.lift(o, 0.35, 16); else this.lift(o, 0.1, 6); /* a copy seen only from far off may stand a little off the land */ this.group.add(o); const i: Item = { o, r, main, mirror }; this.items.push(i); return i; }
  /** Bends a still mesh to the land under it: long edges are split, and its culling sphere is moved as the shader moves it. */
  private lift(o: THREE.Mesh, tol: number, min: number): void { if (!q.has('flat')) drape(o.geometry, o.position, this.field, tol, min); const f = culled(o, this.field); if (f) this.raised.push(f); }
  private points(): void {
    const g = new THREE.BufferGeometry().setFromPoints(this.lights.map(l => l.p)); g.setAttribute('color', new THREE.Float32BufferAttribute(this.lights.flatMap(l => [...l.c]), 3)); g.setAttribute('mv', new THREE.Float32BufferAttribute(this.lights.flatMap(l => [...(l.mv ?? [0, 0, 0, 0])]), 4)); g.setAttribute('fx', new THREE.Float32BufferAttribute(this.lights.flatMap(l => [...(l.fx ?? [0, 0])]), 2)); g.setAttribute('size', new THREE.Float32BufferAttribute(this.lights.map(l => l.size), 1));
    const p = new THREE.Points(g, glowMaterial()); p.frustumCulled = false; p.renderOrder = 3; p.onBeforeRender = (r, _s, _c, _g, m) => { const t = r.getRenderTarget(); (m as THREE.ShaderMaterial).uniforms.uP.value = t ? t.height : r.domElement.height; (m as THREE.ShaderMaterial).uniformsNeedUpdate = true; }; this.group.add(p);
  }
  /** Level of detail and distance; the frustum test is the renderer's own. */
  /** People, gulls and mist for the picture just about to be drawn. */
  live(cam: THREE.PerspectiveCamera): void { this.life.update(cam); const dry = this.inside(cam.position.x, cam.position.z) > 0.12; for (const o of this.drops) o.visible = !dry; }
  /** How deep in the tunnel a point is: 0 outside, 1 from about 12 m behind a portal. */
  inside(x: number, z: number): number { const m = streetTube.value; return Math.max(0, Math.min(1, (m.z - Math.hypot(x - m.x, z - m.y)) / 12)); }
  select(cam: THREE.Vector3, mirror: boolean): void { inMirror.value = mirror ? 1 : 0; const camH = mirror ? -1e9 : this.field.at(cam.x, cam.z); for (const f of this.raised) f(camH); for (const i of this.items) { if (i.way) i.o.position.copy(i.at!).addScaledVector(i.way, Math.sin(time.value * FERRY)); const d = (i.by ? i.by.center.distanceTo(cam) - i.by.radius : i.o.position.distanceTo(cam) - i.r) * (hr.rain ? 1.25 : 1) /* rain haze hides the far detail sooner, and pays for the rain */, [a, b] = mirror ? i.mirror : i.main; i.o.visible = d >= a && d < b; } }
}

/** A car for the mirror: vertices nearer than 9 cm are joined, wheels and body in three draws. Wet asphalt cannot show more. */
const lowCar = (car: Car): THREE.Group => {
  const by = new Map<THREE.Material, { id: Map<string, number>; p: number[]; i: number[]; seen: Set<string> }>(), out = new THREE.Group(), v = new THREE.Vector3(), all = car.pieces(), inv = car.matrixWorld.clone().invert(), M = new THREE.Matrix4(); let dark: THREE.Material | undefined;
  for (const o of all) if (o.name === 'trim') dark = o.material as THREE.Material;
  for (const m of all) { if (m.name === 'mesh') continue; const own = m.name === 'paint' || m.name === 'tail' || m.name === 'drl' ? (m.material as THREE.Material) : dark ?? (m.material as THREE.Material); let g = by.get(own); if (!g) by.set(own, (g = { id: new Map(), p: [], i: [], seen: new Set() }));
    const P = m.geometry.getAttribute('position'), ix = m.geometry.index!, C = m.name === 'tail' || m.name === 'drl' ? 0.05 : 0.09, map: number[] = []; M.multiplyMatrices(inv, m.matrixWorld);
    for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i).applyMatrix4(M); const k = `${Math.round(v.x / C)},${Math.round(v.y / C)},${Math.round(v.z / C)}`; let j = g.id.get(k); if (j === undefined) { g.id.set(k, (j = g.p.length / 3)); g.p.push(v.x, v.y, v.z); } map.push(j); }
    for (let i = 0; i < ix.count; i += 3) { const [a, b, c] = [map[ix.getX(i)], map[ix.getX(i + 1)], map[ix.getX(i + 2)]]; if (a === b || b === c || a === c) continue; const k = [a, b, c].sort((x, y) => x - y).join(); if (!g.seen.has(k)) { g.seen.add(k); g.i.push(a, b, c); } } }
  // The paint keeps the car's own material; lamps and black plastic are one draw that shades each as its own material would
  const rest: { g: THREE.BufferGeometry; m: THREE.Material }[] = [];
  for (const [m, g] of by) { const e = new THREE.BufferGeometry(); e.setAttribute('position', new THREE.Float32BufferAttribute(g.p, 3)); e.setIndex(g.i); e.computeVertexNormals(); e.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array((g.p.length / 3) * 2), 2)); if (m === car.paint) out.add(new THREE.Mesh(e, m)); else rest.push({ g: e, m }); }
  const looks = rest.map(({ m }) => m === car.tailMat ? { color: new THREE.Color(1, 1, 1), rough: 1, metal: 0, map: 0, kind: KIND.tail, glow: new THREE.Color(0) } : m instanceof THREE.MeshStandardMaterial && (m === dark || m.side !== THREE.FrontSide) ? lookOf(m, m === dark ? KIND.satin : KIND.plain) : m instanceof THREE.MeshStandardMaterial ? lookOf(m, KIND.front) : undefined);
  if (looks.every(l => l)) { const g = join(rest.map(({ g }, i) => ({ g, look: looks[i] }))), m = joined({ side: THREE.DoubleSide, key: 'join-stand', tail: car.tailMat.color, cull: true }); m.userData.own = true; out.add(new THREE.Mesh(g, m)); for (const { g } of rest) g.dispose(); }
  else for (const { g, m } of rest) out.add(new THREE.Mesh(g, m));
  return out;
};

/** Review only: ?stand=distance,offset,turn,pitch,height puts the camera on the pavement (degrees, metres) instead of behind the car. */
const STAND = q.get('stand')?.split(',').map(Number);
const stand = (cam: THREE.PerspectiveCamera, w: World): void => { const [s, d, yaw = 0, pitch = 0, y = 1.6] = STAND!, p = w.track.at(s, d); cam.position.set(p.x, y + (Math.abs(d) > 7.5 ? 0.16 : 0), p.z); cam.rotation.set((pitch * Math.PI) / 180, p.h - (yaw * Math.PI) / 180, 0, 'YXZ'); cam.up.set(0, 1, 0); if (cam.fov !== 55) { cam.fov = 55; cam.updateProjectionMatrix(); } cam.updateMatrixWorld(); };

/** Review only: ?beside=metres looks at the player's car from its right. */
const BESIDE = Number(q.get('beside') ?? 0);
const beside = (cam: THREE.PerspectiveCamera, car: THREE.Object3D): void => { const h = car.rotation.y; cam.position.set(car.position.x + Math.cos(h) * BESIDE, 0.9, car.position.z - Math.sin(h) * BESIDE); cam.lookAt(car.position.x, 0.7, car.position.z); cam.updateMatrixWorld(); };

/** Mirror camera below the road plane; writes a small image the wet materials read. */
export class Mirror {
  readonly target: THREE.WebGLRenderTarget; private readonly cam = new THREE.PerspectiveCamera(); private readonly low = new Map<Car, THREE.Group>();
  // scratch, reused: the mirror is drawn every frame
  private readonly d = new THREE.Vector3(); private readonly up = new THREE.Vector3(); private readonly cars: Car[] = []; private readonly off: THREE.Object3D[] = [];
  constructor(size: number) { this.target = new THREE.WebGLRenderTarget(size, Math.round(size * 0.56), { type: THREE.HalfFloatType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, anisotropy: tier === 'phone' ? 4 : 8 }); }
  /** Frees the stand-ins of a race that is over; their materials belong to the cars, but for the joined one made here. */
  clear(): void { for (const g of this.low.values()) for (const m of g.children as THREE.Mesh[]) { m.geometry.dispose(); const mt = m.material as THREE.Material; if (mt.userData.own) mt.dispose(); } this.low.clear(); }
  /** The stand-in of a car, made on first use. It hangs beside the car and follows it off a ramp. */
  stand(k: Car): THREE.Group {
    let g = this.low.get(k); if (!g) { k.updateWorldMatrix(true, true); this.low.set(k, (g = lowCar(k))); g.visible = false; k.parent!.add(g); }
    g.position.copy(k.position); g.rotation.copy(k.rotation); return g;
  }
  render(r: THREE.WebGLRenderer, scene: THREE.Scene, cam: THREE.PerspectiveCamera, w: World, hide: THREE.Object3D[]): void {
    if (STAND) stand(cam, w);
    const c = this.cam, d = this.d.set(0, 0, -1).applyQuaternion(cam.quaternion), up = this.up.set(0, 1, 0).applyQuaternion(cam.quaternion), cars = this.cars, off = this.off;
    c.position.set(cam.position.x, -cam.position.y, cam.position.z); c.up.set(up.x, -up.y, up.z); c.lookAt(c.position.x + d.x, c.position.y - d.y, c.position.z + d.z); c.projectionMatrix.copy(cam.projectionMatrix); c.projectionMatrixInverse.copy(cam.projectionMatrixInverse); c.updateMatrixWorld();
    w.reflect.mat.value.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1).multiply(c.projectionMatrix).multiply(c.matrixWorldInverse);
    // Cars are swapped for their simple stand-ins, whichever detail level is showing
    cars.length = off.length = 0; for (const o of scene.children) for (const k of o.children) if (k instanceof Car && k.visible) cars.push(k);
    for (const k of cars) { const g = this.stand(k); k.visible = false; g.visible = true; }
    if (BESIDE && cars.length) beside(cam, cars[cars.length - 1].parent!);
    // only what was showing is switched off, so only that is switched back on
    for (const o of w.wet) if (o.visible) off.push(o); for (const o of hide) if (o.visible) off.push(o); for (const o of off) o.visible = false; w.select(cam.position, true);
    const tm = r.toneMapping; r.toneMapping = THREE.NoToneMapping; w.reflect.tex.value = null;
    r.setRenderTarget(this.target); r.clear(); r.render(scene, c); r.setRenderTarget(null); r.toneMapping = tm; w.reflect.tex.value = this.target.texture;
    for (const o of off) o.visible = true; for (const k of cars) { k.visible = true; this.low.get(k)!.visible = false; } w.select(cam.position, false); w.live(cam);
  }
}
