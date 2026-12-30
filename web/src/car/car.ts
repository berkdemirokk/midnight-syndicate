import * as THREE from 'three';
import { cracked, Damage, dented } from './damage';
import type { Mat, Quality } from './design';
import { FLEET, type CarId } from './fleet';
import { kitFor, livery, noWing, rimFor, wingFor, type Livery } from './look';
import { CarSkeleton, joined, joinSteps, KIND, lookOf, SATIN, type Piece } from './merge';
import { loadModel, type Model } from './model';
import { streetPaint } from './paint';
import { NEON_COLORS, plateText, RIM_COLORS, STRIPE_COLORS, type Look } from '../career';
import type { WheelParts } from './wheel';

const canvasTex = (wd: number, ht: number, draw: (c: CanvasRenderingContext2D) => void, srgb = true): THREE.CanvasTexture => {
  const cv = document.createElement('canvas'); cv.width = wd; cv.height = ht; draw(cv.getContext('2d')!);
  const t = new THREE.CanvasTexture(cv); if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
};
const hexTex = (): THREE.CanvasTexture => {
  const t = canvasTex(128, 74, c => {
    c.fillStyle = '#010101'; c.fillRect(0, 0, 128, 74);
    const cell = (x: number, y: number): void => { c.beginPath(); for (let i = 0; i < 6; i++) { const a = (i * Math.PI) / 3; c.lineTo(x + 42.7 * Math.cos(a), y + 42.7 * Math.sin(a) * 1.0); } c.closePath(); c.stroke(); };
    for (const [dy, width, colour] of [[6, 7, '#101113'], [0, 6, '#33363a'], [-1.5, 2, '#7d828a']] as const) { c.strokeStyle = colour; c.lineWidth = width; for (const [x, y] of [[0, 0], [128, 0], [0, 74], [128, 74], [64, 37]]) cell(x, y + dy); }
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(1 / 0.062, 1 / 0.036); return t;
};
const discTex = (): THREE.CanvasTexture => canvasTex(512, 64, c => { // lathe UV: x runs around the disc, y across it
  c.fillStyle = '#8b8e93'; c.fillRect(0, 0, 512, 64);
  for (let y = 0; y < 64; y += 3) { c.fillStyle = y % 2 ? '#989ba1' : '#7f8287'; c.fillRect(0, y, 512, 1); }
  c.fillStyle = 'rgba(110,80,60,.45)'; c.fillRect(0, 45, 512, 6); c.fillStyle = 'rgba(60,70,120,.35)'; c.fillRect(0, 49, 512, 4); // heat bloom
  c.fillStyle = '#101113';
  for (let i = 0; i < 36; i++) c.fillRect(i * 14.22, 26, 7, 12); // vanes between the two faces
  for (let i = 0; i < 24; i++) for (let k = 0; k < 3; k++) { c.beginPath(); c.ellipse(i * 21.33 + 4 + k * 5.5, 47 + k * 4.4, 1.7, 1.1, 0, 0, 7); c.fill(); }
});
const drawPlate = (c: CanvasRenderingContext2D, text: string): void => {
  c.fillStyle = '#f2f3ef'; c.fillRect(0, 0, 512, 112); c.fillStyle = '#1238a0'; c.fillRect(0, 0, 44, 112);
  c.strokeStyle = '#111'; c.lineWidth = 5; c.strokeRect(3, 3, 506, 106); c.fillStyle = '#fff'; c.font = '700 26px sans-serif'; c.fillText('TR', 5, 98);
  c.fillStyle = '#0a0a0a'; c.font = '700 88px "Arial Narrow", Arial, sans-serif'; c.textAlign = 'center'; c.fillText(text, 280, 88, 430);
};
const plateTex = (text: string): THREE.CanvasTexture => canvasTex(512, 112, c => drawPlate(c, text));
const PLATE: Record<CarId, string> = { kagero: '34 ALI 17', aurelion: '34 AUR 07', lumessa: '34 LMS 12', falke: '34 FLK 66', furore: '34 FRR 08', vantaro: '34 VNT 63', funke: '34 FNK 30', halcyon: '34 HLC 21', kante: '34 KNT 44', meridian: '34 MRD 12', sperber: '34 SPB 18', corsaro: '34 CRS 62', vesper: '34 VSP 55', solara: '34 SLR 24', yakamoz: '34 YKM 96' };
const plates = new Map<CarId, THREE.Material>();
/** A plate is lit by its own two little lamps: the picture glows a little. */
const lit = (map: THREE.Texture): THREE.MeshStandardMaterial => new THREE.MeshStandardMaterial({ map, roughness: 0.45, emissive: 0xdfe6ff, emissiveMap: map, emissiveIntensity: 0.45 });
const plate = (id: CarId): THREE.Material => { let m = plates.get(id); if (!m) plates.set(id, m = lit(plateTex(PLATE[id]))); return m; };

/** The player's own plate: one picture, redrawn in place when the text changes. */
let mine: { text: string; m: THREE.MeshStandardMaterial } | undefined;
const ownPlate = (text: string): THREE.Material => {
  if (!mine) mine = { text, m: lit(plateTex(text)) };
  else if (mine.text !== text) { const t = mine.m.map!; drawPlate((t.image as HTMLCanvasElement).getContext('2d')!, mine.text = text); t.needsUpdate = true; }
  return mine.m;
};
const TINTS: [color: number, opacity: number][] = [[0x000000, 0.95], [0x3d2206, 0.82], [0x062a52, 0.82]];
/** Per car: a tinted pane carries that car's cracks. */
const tint = (tinted: Map<string, THREE.Material>, own: THREE.Material[], of: THREE.Material, k: number): THREE.Material => {
  if (!k) return of; const key = `${k}:${of.uuid}`; let m = tinted.get(key);
  if (!m) { const c = of.clone() as THREE.MeshPhysicalMaterial; c.onBeforeCompile = of.onBeforeCompile; c.customProgramCacheKey = of.customProgramCacheKey; c.color.setHex(TINTS[k - 1][0]); c.opacity = TINTS[k - 1][1]; tinted.set(key, m = c); own.push(c); }
  return m;
};
/** Metallic (factory), solid gloss, matte. */
/** Metallic, gloss, matte, pearl. Pearl: a thin film over the paint that shifts its colour with the angle you see it from (three's iridescence, on the one car that wears it). */
const FINISH: [metalness: number, roughness: number, clearcoat: number][] = [[0.45, 0.34, 1], [0.05, 0.2, 1], [0.35, 0.6, 0], [0.55, 0.28, 1]];
/** Every shape a car wears is shared (the model's own, or made once per model and design and kept), so changing one disposes nothing: another car of the same kind may be drawing it. */
const swap = (m: THREE.Mesh, g: THREE.BufferGeometry): void => { m.geometry = g; };

/** z of the middle of the rear window: the glass behind the roof that looks up and back. */
const rearGlass = (g: Model): number => {
  const G = g.body.get('glass'); if (!G) return 1; const P = G.getAttribute('position'), N = G.getAttribute('normal'); let z = 0, n = 0, last = 0;
  for (let i = 0; i < P.count; i++) last = Math.max(last, P.getZ(i));
  for (let i = 0; i < P.count; i++) if (P.getZ(i) > 0.3 && N.getZ(i) > 0.25 && N.getY(i) > 0.3) { z += P.getZ(i); n++; }
  return n ? z / n : last || 1; // no window that looks back: the end of the glass there is
};
/** Height of the paint on the centre line at z: where the bonnet or the boot lid lies. */
const lidHeight = (g: Model, z: number): number => {
  const P = g.body.get('paint')!.getAttribute('position'); let y = 0;
  for (let i = 0; i < P.count; i++) if (Math.abs(P.getX(i)) < 0.45 && Math.abs(P.getZ(i) - z) < 0.12) y = Math.max(y, P.getY(i));
  return y || 0.8;
};
export interface CarOptions { id?: CarId; paint?: THREE.ColorRepresentation; rim?: THREE.ColorRepresentation; look?: Look; /** shared by the two models of one car in a race; none: its own, and nothing ever marks it */ damage?: Damage; }
export const loadCar = (id: CarId, q: Quality): Promise<Model> => loadModel(`cars/${id}_${q}.bin`);
/** Glass and black gloss catch the street's lamps and rain as the paint does. */
const street = <T extends { glass: THREE.Material; gloss: THREE.Material }>(m: T): T => { streetPaint(m.glass, 2); streetPaint(m.gloss, 0); return m; };
let fixed: Record<Exclude<Mat, 'paint' | 'plate'>, THREE.Material> & { tyre: THREE.Material; disc: THREE.Material; caliper: THREE.Material } | undefined;
/** A lamp or headlight point mirrored in clearcoat is thousands of times brighter than the paint and blooms into a ball; hold it to a small glint. */
const soft = <M extends THREE.Material>(m: M, sky = 1, coat = sky, cap = 0.5): M => { // cap: ceiling of a lamp's own highlight // sky: share of the environment that is mirrored; coat: the same for the clear lacquer, which is white and washes colour out
  if (sky !== 1 || coat !== 1) m.customProgramCacheKey = () => `soft${sky},${coat},${cap}`;
  m.onBeforeCompile = s => { if (sky !== 1 || coat !== 1) s.fragmentShader = s.fragmentShader.replace('#include <lights_fragment_maps>', `#include <lights_fragment_maps>
  radiance *= ${sky.toFixed(2)};
  #if defined(USE_CLEARCOAT) && (defined(USE_FOG) || ${sky === coat ? 1 : 0})
  clearcoatRadiance *= ${coat.toFixed(2)};
  #endif`);
    s.fragmentShader = s.fragmentShader.replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
  reflectedLight.directSpecular = min(reflectedLight.directSpecular, vec3(${cap.toFixed(2)}));
  #ifdef USE_CLEARCOAT
  clearcoatSpecularDirect = min(clearcoatSpecularDirect, vec3(${(cap * 1.8).toFixed(2)}));
  #ifdef USE_FOG
  clearcoatSpecularDirect = min(clearcoatSpecularDirect, vec3(${coat < sky ? 0.22 : 0.9}));
  #endif
  #endif`); };
  return m;
};
/** A tail lamp as a light guide: a hot line down the middle of each bar, deep red at its edges. */
const lightGuide = <M extends THREE.MeshBasicMaterial>(m: M): M => {
  m.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vTn, vTv;').replace('#include <project_vertex>', '#include <project_vertex>\nvTn = normalMatrix * normal; vTv = -mvPosition.xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vTn, vTv;').replace('#include <color_fragment>', '#include <color_fragment>\nfloat tk = pow(abs(dot(normalize(vTn), normalize(vTv))), 8.); diffuseColor.rgb = diffuseColor.rgb * (.3 + 1.25 * tk) + vec3(0., .1, .045) * tk * tk * diffuseColor.r;');
  };
  m.customProgramCacheKey = () => 'guide'; return m;
};
/** Satin black plastic. A warm street lamp turns a flat dark plate tan like cardboard, so its light is held under a low ceiling and mostly
 * drained of colour; only the chamfers, turned part way up, keep a thin cool line. */
const satin = <M extends THREE.Material>(m: M): M => {
  m.onBeforeCompile = s => { s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying float vBack;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvBack = position.z;'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vBack;').replace('#include <opaque_fragment>', `
  { ${SATIN} }
  #include <opaque_fragment>`); };
  m.customProgramCacheKey = () => 'satin'; return m;
};
const materials = () => fixed ??= street({
  gloss: soft(new THREE.MeshPhysicalMaterial({ color: 0x07080a, roughness: 0.22, metalness: 0.2, clearcoat: 1, clearcoatRoughness: 0.06, side: THREE.DoubleSide }), 0.4, 0.4, 0.06), // a flat black wing under the hall's warm lamps turned brown
  trim: satin(new THREE.MeshStandardMaterial({ color: 0x0d0e10, roughness: 0.45, metalness: 0, side: THREE.DoubleSide })),
  glass: soft(new THREE.MeshPhysicalMaterial({ color: 0x06080a, roughness: 0.03, metalness: 0, transparent: true, opacity: 0.66, specularIntensity: 1, envMapIntensity: 1.3 })),
  mesh: new THREE.MeshStandardMaterial({ color: 0xffffff, map: hexTex(), roughness: 0.5, metalness: 0.4, side: THREE.DoubleSide }),
  drl: new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xe8f1ff, emissiveIntensity: 3.2 }),
  tail: new THREE.MeshBasicMaterial({ color: 0xe00a12 }),
  chrome: new THREE.MeshStandardMaterial({ color: 0xcfd2d6, roughness: 0.16, metalness: 1 }),
  lens: soft(new THREE.MeshPhysicalMaterial({ color: 0xdfe8f4, roughness: 0.05, metalness: 0.1, emissive: 0xbcd2ff, emissiveIntensity: 0.5, clearcoat: 1 })),
  line: new THREE.MeshBasicMaterial({ color: 0x020203 }),
  cabin: new THREE.MeshStandardMaterial({ color: 0x15161a, roughness: 0.85, side: THREE.DoubleSide }),
  hide: new THREE.MeshStandardMaterial({ color: 0x7a4526, roughness: 0.62, side: THREE.DoubleSide }),
  seat: new THREE.MeshStandardMaterial({ color: 0x6e0c11, roughness: 0.7, side: THREE.DoubleSide }),
  tyre: new THREE.MeshStandardMaterial({ color: 0x0f1011, roughness: 0.86 }),
  disc: new THREE.MeshStandardMaterial({ color: 0xffffff, map: discTex(), roughness: 0.4, metalness: 0.8, side: THREE.DoubleSide }),
  caliper: new THREE.MeshPhysicalMaterial({ color: 0xc10d0f, roughness: 0.3, clearcoat: 0.8 }),
});

/** Parts drawn together: all plain standard shading on both faces (the black plastic, grille, cabin and leather), and on the front face only
 * (lamps and their lenses, chrome, black lines, the plate and the tail lamps, the last two each car's own, so that draw's material is the car's).
 * The black lines are fine detail, left out of a second geometry for cars that do not show it. */
const JOIN = { inside: ['trim', 'mesh', 'cabin', 'hide', 'seat'], front: ['drl', 'chrome', 'plate', 'tail', 'lens', 'line'] } as const satisfies Record<string, Mat[]>;
/** One each a car, so each carries its own car's damage; the programs are shared. */
const insideMat = () => joined({ side: THREE.DoubleSide, map: (materials().mesh as THREE.MeshStandardMaterial).map, key: 'join-inside' });
const TAIL_LOOK = { color: new THREE.Color(1, 1, 1), rough: 1, metal: 0, map: 0, kind: KIND.tail, glow: new THREE.Color(0) };
const unlit = (m: THREE.MeshBasicMaterial): NonNullable<Piece['look']> => ({ color: m.color.clone(), rough: 1, metal: 0, map: 0, kind: KIND.unlit, glow: new THREE.Color(0) });
/** Joined geometry, made once per model and kept with it, like the model's own parts. */
const joins = new WeakMap<Model, Map<string, THREE.BufferGeometry>>();
/** Joins started ahead of time (see prepare) and not finished yet. */
const pending = new WeakMap<Model, Map<string, Generator<void, THREE.BufferGeometry, void>>>();
/** While prepare() walks a stand-in car through its looks: the joins it would need, collected instead of made. */
let wanted: Map<string, { model: Model; key: string; steps: () => Generator<void, THREE.BufferGeometry, void> }> | undefined;
const HOLD = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0], 3)); HOLD.computeBoundingBox(); HOLD.computeBoundingSphere();
function* steps(pieces: () => Piece[], skinned: boolean): Generator<void, THREE.BufferGeometry, void> { const list = pieces(); yield; return yield* joinSteps(list, skinned); } // a new rim design is drawn in its own step
const finish = (it: Generator<void, THREE.BufferGeometry, void>): THREE.BufferGeometry => { for (;;) { const r = it.next(); if (r.done) return r.value; } };
const joinOnce = (model: Model, key: string, pieces: () => Piece[], skinned = false): THREE.BufferGeometry => {
  let m = joins.get(model); if (!m) joins.set(model, m = new Map()); let g = m.get(key); if (g) return g;
  if (wanted) { if (!wanted.has(key)) wanted.set(key, { model, key, steps: () => steps(pieces, skinned) }); return HOLD; }
  const half = pending.get(model)?.get(key); m.set(key, g = finish(half ?? steps(pieces, skinned))); pending.get(model)?.delete(key); return g; // needed now: what prepare() began is finished here
};

// ---------- joining ahead of time, in small steps while the page is idle
type Job = { model: Model; key: string; it: Generator<void, THREE.BufferGeometry, void>; soon: boolean; done: () => void };
const jobs: Job[] = []; let pumping = false;
const idle = (soon: boolean, f: (left: () => number) => void): void => {
  // Safari and WKWebView have no requestIdleCallback: a timer, a few milliseconds of work at a time
  if (!soon && typeof requestIdleCallback === 'function') requestIdleCallback(d => { const end = performance.now() + Math.min(d.timeRemaining(), 8); f(() => (d.didTimeout ? 0 : end - performance.now())); }, { timeout: 400 });
  else { setTimeout(() => { const end = performance.now() + (soon ? 6 : 4); f(() => end - performance.now()); }, soon ? 0 : 20); }
};
const pump = (): void => {
  if (pumping || !jobs.length) return; pumping = true;
  idle(jobs.some(j => j.soon), left => {
    pumping = false;
    do {
      const k = Math.max(0, jobs.findIndex(j => j.soon)), j = jobs[k], m = joins.get(j.model)!;
      if (m.has(j.key)) { jobs.splice(k, 1); j.done(); continue; } // already made, by a car that could not wait
      const r = j.it.next(); if (!r.done) continue;
      m.set(j.key, r.value); pending.get(j.model)?.delete(j.key); jobs.splice(k, 1); j.done();
    } while (jobs.length && left() > 1);
    pump();
  });
};
/** Joins ahead of time what a car of this model will need for these rim designs, with or without its fine parts, a few milliseconds at a time,
 * so building it or changing its rims later costs no frame. soon: the car is wanted next, so its steps go first and do not wait for idle time. */
export const prepare = (model: Model, id: CarId, o: { rims?: number[]; lite?: boolean; soon?: boolean } = {}): Promise<void> => {
  const rims = o.rims?.length ? o.rims : [0], found = (wanted = new Map());
  try { const c = new Car(model, { id, look: { rim: rims[0] } }); for (const fine of o.lite ? [true, false] : [true]) { c.setFine(fine); for (const rim of rims) c.dress({ rim }); } c.dispose(); } finally { wanted = undefined; }
  const waits: Promise<void>[] = [];
  for (const w of found.values()) {
    let p = pending.get(w.model); if (!p) pending.set(w.model, p = new Map()); if (joins.get(w.model)?.has(w.key)) continue;
    const old = jobs.find(j => j.model === w.model && j.key === w.key); if (old) { old.soon ||= !!o.soon; waits.push(new Promise(f => { const was = old.done; old.done = () => { was(); f(); }; })); continue; }
    const it = w.steps(); p.set(w.key, it); waits.push(new Promise(f => jobs.push({ model: w.model, key: w.key, it, soon: !!o.soon, done: f })));
  }
  pump(); return Promise.all(waits).then(() => undefined);
};
/** Calipers in each car's own colour, shared by every car of that kind. */
const calipers = new Map<CarId, THREE.MeshPhysicalMaterial>();

export const BARS = new Set<CarId>(['aurelion', 'falke', 'kante']);
/** join: false keeps one mesh per part and per wheel, for code that bakes a car into something else rather than drawing it. */
export interface CarBuild { join?: boolean }
type Wheel = { p: WheelParts; front: boolean; roll: THREE.Object3D; clamp: THREE.Object3D };
/** A soft rounded rectangle of light, brightest just inside the car's outline: shared by every car with a neon. */
let glow: THREE.CanvasTexture | undefined;
const neonGlow = (): THREE.CanvasTexture => {
  if (glow) return glow; const W = 64, H = 128, c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d')!, px = g.createImageData(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const u = Math.abs(x / (W - 1) - 0.5) * 2, v = Math.abs(y / (H - 1) - 0.5) * 2, r = Math.hypot(Math.max(0, u - 0.55) / 0.45, Math.max(0, v - 0.72) / 0.28), a = Math.max(0, 1 - r) ** 1.6 * (0.55 + 0.45 * Math.min(1, Math.max(u, v) / 0.8));
    const i = (y * W + x) * 4; px.data[i] = px.data[i + 1] = px.data[i + 2] = 255; px.data[i + 3] = Math.round(255 * a * 0.85);
  }
  g.putImageData(px, 0, 0); glow = new THREE.CanvasTexture(c); glow.colorSpace = THREE.SRGBColorSpace; return glow;
};
export class Car extends THREE.Group {
  readonly paint: THREE.MeshPhysicalMaterial;
  readonly rimMat: THREE.MeshStandardMaterial;
  readonly tailMat: THREE.MeshBasicMaterial;
  readonly body = new THREE.Group();
  private readonly spin: THREE.Object3D[] = [];
  private readonly carId: CarId;
  private readonly stripe: Livery;
  private readonly rimWas: THREE.ColorRepresentation;
  private readonly rimMeshes: { mesh: THREE.Mesh; p: WheelParts; front: boolean }[] = [];
  private readonly panes: { mesh: THREE.Mesh; was: THREE.Material }[] = [];
  private readonly wing: THREE.Mesh[] = [];
  private readonly steer: THREE.Object3D[] = [];
  private readonly fine: THREE.Object3D[] = []; // brake discs and calipers: eight draws nobody sees from across the road
  private readonly wheelList: Wheel[] = [];
  /** Every part as its own mesh, before joining: what the mirror's stand-in and other bakes are made from. */
  private readonly parts: { name: string; g: THREE.BufferGeometry; m: THREE.Material; on: THREE.Object3D; wheel?: Wheel; rim?: true }[] = [];
  private readonly own: THREE.Material[] = [];
  private readonly tinted = new Map<string, THREE.Material>();
  readonly damage: Damage;
  /** This car's black gloss: its own copy, to carry its damage. */
  private readonly gloss: THREE.Material;
  private skeleton?: THREE.Skeleton;
  private readonly wheelMeshes: { mesh: THREE.SkinnedMesh; front: boolean }[] = []; private rimDesign = 0; private fineOn = true;
  constructor(g: Model, o: CarOptions & CarBuild) {
    super();
    const m = materials(), entry = FLEET[o.id ?? 'kagero'], DIM = entry.dim, mid = (DIM.axleF + DIM.axleR) / 2, together = o.join !== false;
    const wheels = [true, false].flatMap(front => [1, -1].map(side => ({ x: side * (front ? DIM.trackF : DIM.trackR), z: (front ? DIM.axleF : DIM.axleR) - mid, front })));
    let cal = calipers.get(entry.id); if (!cal) { calipers.set(entry.id, cal = (m.caliper as THREE.MeshPhysicalMaterial).clone()); cal.color.set(entry.caliper); }
    this.paint = new THREE.MeshPhysicalMaterial({ color: o.paint ?? entry.paint, metalness: 0.45, roughness: 0.34, clearcoat: 1, clearcoatRoughness: 0.035, side: THREE.DoubleSide });
    this.rimMat = new THREE.MeshStandardMaterial({ color: o.rim ?? entry.rim, metalness: 0.95, roughness: 0.27, side: THREE.DoubleSide });
    soft(this.paint, 1, 0.3); streetPaint(this.paint);
    this.carId = entry.id; this.stripe = livery(this.paint, entry.id); this.rimWas = o.rim ?? entry.rim;
    this.tailMat = lightGuide((m.tail as THREE.MeshBasicMaterial).clone());
    const damage = this.damage = o.damage ?? new Damage(); dented(this.paint, damage);
    const gloss = m.gloss.clone(); gloss.onBeforeCompile = m.gloss.onBeforeCompile; gloss.customProgramCacheKey = m.gloss.customProgramCacheKey; this.gloss = dented(gloss, damage); this.own.push(gloss);
    this.own.push(this.paint, this.rimMat, this.tailMat);
    // A car with its own roof colour has a dark canopy: tone down the sky in it, or the grazing reflection turns black to pale grey.
    const canopy = new Map<Mat, THREE.Material>();
    if (entry.roof) {
      const roof = streetPaint(soft((m.gloss as THREE.MeshPhysicalMaterial).clone(), 0.22), 0), pane = streetPaint(soft((m.glass as THREE.MeshPhysicalMaterial).clone(), 0.22), 2);
      roof.color.set(entry.roof); dented(roof, damage); cracked(pane, damage); pane.opacity = 0.8; canopy.set('gloss', roof).set('glass', pane); this.own.push(roof, pane);
    }
    const glass = m.glass.clone(); glass.onBeforeCompile = m.glass.onBeforeCompile; glass.customProgramCacheKey = m.glass.customProgramCacheKey; cracked(glass, damage); this.own.push(glass);
    damage.fit(DIM.axleF - mid, DIM.axleR - mid, DIM.wheelR, -mid, DIM.length - mid, rearGlass(g), lidHeight(g, -mid + 0.65), lidHeight(g, DIM.length - mid - 0.4));
    const body = g.body as Map<Mat, THREE.BufferGeometry>, group = new Map<Mat, keyof typeof JOIN>();
    if (together) for (const [k, list] of Object.entries(JOIN) as [keyof typeof JOIN, readonly Mat[]][]) { const here = list.filter(n => body.has(n)); if (here.length > 1) for (const n of here) group.set(n, k); }
    for (const [k, gm] of body) {
      const mat = k === 'paint' ? this.paint : k === 'tail' ? this.tailMat : k === 'plate' ? plate(entry.id) : canopy.get(k) ?? (k === 'gloss' ? this.gloss : k === 'glass' ? glass : m[k]); this.parts.push({ name: k, g: gm, m: mat, on: this.body });
      if (group.has(k)) continue;
      const mesh = new THREE.Mesh(gm, mat);
      mesh.name = k; if (k === 'line') this.fine.push(mesh); mesh.castShadow = k !== 'glass' && k !== 'line'; mesh.receiveShadow = k === 'paint'; if (k === 'glass') mesh.renderOrder = 2; this.body.add(mesh);
    }
    for (const k of Object.keys(JOIN) as (keyof typeof JOIN)[]) {
      const list = JOIN[k].filter(n => group.get(n) === k); if (!list.length) continue;
      const make = (fine: boolean): THREE.BufferGeometry => joinOnce(g, `${entry.id}:${k}${fine ? '' : ':lite'}`, () => list.filter(n => fine || n !== 'line').map(n => ({ g: body.get(n)!,
        look: n === 'tail' ? TAIL_LOOK : n === 'line' ? unlit(m.line as THREE.MeshBasicMaterial) : lookOf((n === 'plate' ? plate(entry.id) : m[n]) as THREE.MeshStandardMaterial, n === 'trim' ? KIND.satin : n === 'lens' ? KIND.lens : n === 'drl' ? KIND.led : KIND.plain) })));
      const geo = make(true);
      let mat: THREE.MeshStandardMaterial; if (k !== 'front') this.own.push(mat = dented(insideMat(), damage)); else { mat = joined({ side: THREE.FrontSide, key: 'join-front', map: list.includes('plate') ? (plate(entry.id) as THREE.MeshStandardMaterial).map : null, tail: list.includes('tail') ? this.tailMat.color : undefined, coat: list.includes('lens') ? (m.lens as THREE.MeshPhysicalMaterial).clearcoat : undefined }); this.own.push(dented(mat, damage)); this.front = mat; }
      const mesh = new THREE.Mesh(geo, mat); mesh.name = k; mesh.castShadow = true; this.body.add(mesh); if (list.includes('line')) this.lined = { mesh, make };
    }
    this.add(this.body);
    for (const wd of wheels) {
      const p = wd.front ? g.front : g.rear, hub = new THREE.Group(), roll = together ? new THREE.Bone() : new THREE.Group();
      hub.position.set(wd.x, DIM.wheelR, wd.z);
      const face = new THREE.Group(); if (wd.x < 0) face.rotation.y = Math.PI;
      // Calipers sit behind the front axle and ahead of the rear one; the shape's arc opens towards -Z before turning.
      const toRear = wd.front ? 1 : -1, clamp = together ? new THREE.Bone() : new THREE.Mesh(p.caliper, cal); clamp.rotation.x = (wd.x < 0 ? -toRear : toRear) > 0 ? Math.PI : 0; face.add(clamp);
      const w: Wheel = { p, front: wd.front, roll, clamp }; this.wheelList.push(w);
      this.parts.push({ name: 'caliper', g: p.caliper, m: cal, on: clamp, wheel: w }, { name: 'tyre', g: p.tyre, m: m.tyre, on: roll, wheel: w }, { name: 'rim', g: p.rim, m: this.rimMat, on: roll, wheel: w, rim: true }, { name: 'disc', g: p.disc, m: m.disc, on: roll, wheel: w });
      if (!together) {
        const add = (parent: THREE.Object3D, ge: THREE.BufferGeometry, mt: THREE.Material): THREE.Mesh => { const h = new THREE.Mesh(ge, mt); h.castShadow = true; parent.add(h); return h; };
        add(roll, p.tyre, m.tyre); this.rimMeshes.push({ mesh: add(roll, p.rim, this.rimMat), p, front: wd.front }); this.fine.push(add(roll, p.disc, m.disc));
        (clamp as THREE.Mesh).castShadow = true; this.fine.push(clamp);
      }
      face.add(roll); hub.add(face); this.add(hub); this.spin.push(roll); if (wd.front) this.steer.push(hub);
      roll.userData.dir = wd.x < 0 ? -1 : 1;
    }
    if (together) {
      // Each axle's wheels in one skinned draw: a bone for each wheel's roll and one for each caliper; tyres, rims, discs and calipers each shaded as their own
      // material (the rims in the car's rim colour). Without the fine parts (discs, calipers) it is another geometry, so the draw stays one.
      // Two draws, not one: a car half out of the picture leaves its far axle unculled otherwise, and triangles are the tighter budget.
      this.updateMatrixWorld(true);
      const W = this.wheelList, bones = [...W.map(w => w.roll), ...W.map(w => w.clamp)] as THREE.Bone[], rest = bones.map(b => b.matrixWorld.clone());
      this.skeleton = new CarSkeleton(bones, rest, this);
      const tyre = lookOf(m.tyre as THREE.MeshStandardMaterial, KIND.front), rim = lookOf(this.rimMat, KIND.rim), disc = lookOf(m.disc as THREE.MeshStandardMaterial), caliper = lookOf(cal, KIND.caliper);
      this.wheelGeo = (design: number, fine: boolean, front: boolean): THREE.BufferGeometry => joinOnce(g, `${entry.id}:wheels:${design}:${fine}:${front}`, () => {
        const on = (part: (w: Wheel) => THREE.BufferGeometry, look: NonNullable<Piece['look']>, clamp = false): Piece[] => W.flatMap((w, i) => w.front === front ? [{ g: part(w), at: rest[clamp ? i + 4 : i], bone: clamp ? i + 4 : i, look }] : []);
        return [...on(w => w.p.tyre, tyre), ...on(w => rimFor(this.carId, design, w.front, w.p), rim), ...(fine ? [...on(w => w.p.disc, disc), ...on(w => w.p.caliper, caliper, true)] : [])];
      }, true);
      const mat = joined({ side: THREE.DoubleSide, map: (m.disc as THREE.MeshStandardMaterial).map, key: 'join-wheel', rim: this.rimMat.color, cull: true, coat: cal.clearcoat }); this.own.push(mat);
      this.rimDesign = o.look?.rim ?? 0; // straight to the look's own rims: no join of the factory ones on the way
      for (const front of [true, false]) { const s = new THREE.SkinnedMesh(this.wheelGeo(this.rimDesign, true, front), mat); s.bindMode = THREE.DetachedBindMode; s.bind(this.skeleton, new THREE.Matrix4()); s.castShadow = true; this.fit(s); this.add(s); this.wheelMeshes.push({ mesh: s, front }); }
    }
    this.model = g;
    for (const mesh of this.body.children as THREE.Mesh[]) if (mesh.name === 'glass' || mesh.name === 'plate') this.panes.push({ mesh, was: mesh.material as THREE.Material });
    if (o.look) this.dress(o.look);
  }
  private wheelGeo?: (design: number, fine: boolean, front: boolean) => THREE.BufferGeometry;
  /** The joined draw that carries the black lines, and its geometry with or without them. */
  private lined?: { mesh: THREE.Mesh; make: (fine: boolean) => THREE.BufferGeometry };
  /** The joined lamps, chrome, plate and tail lamps: its picture is the plate's. */
  private front?: THREE.MeshStandardMaterial;
  /** Culled by the wheels' resting shape, a little larger for the front wheels' steering. */
  private fit(s: THREE.SkinnedMesh): void { s.boundingBox = s.geometry.boundingBox!.clone(); s.boundingSphere = s.geometry.boundingSphere!.clone(); s.boundingSphere.radius += 0.15; }
  private readonly model!: Model;
  /** The light under the car: one flat glow on the road, a single draw, made only once a neon is chosen. */
  private neon?: THREE.Mesh<THREE.PlaneGeometry, THREE.MeshBasicMaterial>;
  private setNeon(n: number): void {
    if (!n) { if (this.neon) this.neon.visible = false; return; }
    if (!this.neon) {
      const d = FLEET[this.carId].dim, mid = (d.axleF + d.axleR) / 2, g = new THREE.PlaneGeometry(Math.max(d.trackF, d.trackR) * 2 + 0.9, d.length + 0.7); g.rotateX(-Math.PI / 2);
      this.neon = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ map: neonGlow(), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
      this.neon.position.set(0, 0.025, d.length / 2 - mid); this.neon.renderOrder = 1; this.neon.name = 'neon'; this.own.push(this.neon.material); this.add(this.neon);
    }
    this.neon.visible = true; this.neon.material.color.set(NEON_COLORS[n - 1] ?? NEON_COLORS[0]).multiplyScalar(1.6);
  }
  /** Puts a look on, or with none takes the car back to how it left the factory. Paint colour is set on `paint` by the caller. */
  dress(look: Look = {}): void {
    const [metalness, roughness, clearcoat] = FINISH[look.finish ?? 0] ?? FINISH[0]; Object.assign(this.paint, { metalness, roughness, clearcoat }); this.paint.userData.matte = !clearcoat;
    const pearl = look.finish === 3; if (pearl !== this.paint.iridescence > 0) { this.paint.iridescence = pearl ? 1 : 0; this.paint.iridescenceIOR = 1.6; this.paint.iridescenceThicknessRange = [260, 520]; this.paint.needsUpdate = true; }
    this.stripe.uStripe.value = look.stripe ?? 0; this.stripe.uStripeC.value.set(look.stripeColor ?? STRIPE_COLORS[0]);
    this.setNeon(look.neon ?? 0);
    this.rimMat.color.set(look.rimColor && RIM_COLORS.includes(look.rimColor) ? look.rimColor : this.rimWas);
    for (const w of this.rimMeshes) swap(w.mesh, rimFor(this.carId, look.rim ?? 0, w.front, w.p));
    this.rimDesign = look.rim ?? 0; if (this.wheelGeo) for (const w of this.wheelMeshes) { swap(w.mesh, this.wheelGeo(this.rimDesign, this.fineOn, w.front)); this.fit(w.mesh); }
    const text = plateText(look.plate);
    for (const { mesh, was } of this.panes) mesh.material = mesh.name === 'plate' ? (text ? ownPlate(text) : was) : tint(this.tinted, this.own, was, look.tint ?? 0);
    if (this.front?.map) this.front.map = ((text ? ownPlate(text) : plate(this.carId)) as THREE.MeshStandardMaterial).map;
    const design = look.wing ?? 0, parts = design ? wingFor(this.carId, design, this.model.body) : {};
    const gloss = this.body.getObjectByName('gloss') as THREE.Mesh | undefined; if (gloss) swap(gloss, design ? noWing(this.carId, this.model.body, this.model.body.get('gloss')!) : this.model.body.get('gloss')!);
    for (const w of this.wing.splice(0)) this.body.remove(w); // the wing's shapes are kept per car kind and design (wingFor), and shared
    for (const [name, g] of [['paint', parts.paint], ['wing', parts.gloss]] as const) if (g) {
      const mesh = new THREE.Mesh(g, name === 'paint' ? this.paint : this.gloss); mesh.name = name; mesh.castShadow = true; this.wing.push(mesh); this.body.add(mesh);
    }
    // the body kit rides with the wing: kept per car kind and design, shared, and taken off the same way
    const kit = look.kit ? kitFor(this.carId, look.kit, this.model.body) : {};
    for (const [name, g] of [['paint', kit.paint], ['wing', kit.gloss]] as const) if (g) {
      const mesh = new THREE.Mesh(g, name === 'paint' ? this.paint : this.gloss); mesh.name = name; mesh.castShadow = true; this.wing.push(mesh); this.body.add(mesh);
    }
  }
  setWheels(rollAngle: number, steerAngle: number): void {
    for (const r of this.spin) r.rotation.x = -rollAngle * (r.userData.dir as number);
    for (const s of this.steer) s.rotation.y = steerAngle;
  }
  setFine(on: boolean): void { for (const o of this.fine) o.visible = on; this.fineOn = on; if (this.lined) this.lined.mesh.geometry = this.lined.make(on); if (this.wheelGeo) for (const w of this.wheelMeshes) { w.mesh.geometry = this.wheelGeo(this.rimDesign, on, w.front); this.fit(w.mesh); } }
  /** Over 1 the bloom gives each lamp's own shape a soft glow; a bar across the whole tail has far more area and gets less. dim: for the road mirror, which would stretch that glow down the whole lane. */
  setBrake(on: boolean, dim = 1): void { const k = dim * (BARS.has(this.carId) ? 0.45 : 1); if (on) this.tailMat.color.setRGB(8.5 * k, 0.11 * k, 0.06 * k); else this.tailMat.color.setRGB(2.8 * k, 0.01 * k, 0.013 * k); }
  triangles(): number { let n = 0; this.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) n += (m.geometry.index?.count ?? m.geometry.getAttribute('position').count) / 3; }); return n; }
  /** Every part as a plain mesh where it is now, as if nothing were joined; not drawn. Panes, plate, wing and rims as currently dressed. */
  pieces(): THREE.Mesh[] {
    this.updateWorldMatrix(true, true); const out: THREE.Mesh[] = [], wings = (): void => { for (const w of this.wing) { const m = new THREE.Mesh(w.geometry, w.material); m.name = w.name; m.matrixWorld.copy(w.matrixWorld); out.push(m); } };
    // in the order a walk through the unjoined car meets them: body, wing, then each wheel's caliper, tyre, rim and disc
    for (const p of this.parts) {
      if (p.wheel && p === this.parts.find(q => q.wheel)) wings();
      const mesh = p.wheel ? undefined : (this.body.children as THREE.Mesh[]).find(c => c.name === p.name && c.isMesh && !this.wing.includes(c));
      const geo = p.rim ? rimFor(this.carId, this.rimDesign, p.wheel!.front, p.wheel!.p) : mesh?.geometry ?? p.g, mat = (mesh?.material as THREE.Material | undefined) ?? p.m;
      const m = new THREE.Mesh(geo, mat); m.name = p.wheel ? '' : p.name; m.matrixWorld.copy(p.on.matrixWorld); m.matrixAutoUpdate = false; out.push(m);
    }
    if (!this.parts.some(q => q.wheel)) wings();
    return out;
  }
  /** GPU memory of this car alone: its own materials and its wheels' bones. Shapes stay with the model. */
  dispose(): void { this.skeleton?.dispose(); for (const m of this.own) m.dispose(); }
}
