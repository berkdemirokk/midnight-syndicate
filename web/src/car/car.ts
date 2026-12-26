import * as THREE from 'three';
import type { Mat, Quality } from './design';
import { FLEET, type CarId } from './fleet';
import { livery, noWing, rimFor, wingFor, type Livery } from './look';
import { loadModel, type Model } from './model';
import { streetPaint } from './paint';
import { plateText, RIM_COLORS, STRIPE_COLORS, type Look } from '../career';
import type { WheelParts } from './wheel';

const canvasTex = (wd: number, ht: number, draw: (c: CanvasRenderingContext2D) => void, srgb = true): THREE.CanvasTexture => {
  const cv = document.createElement('canvas'); cv.width = wd; cv.height = ht; draw(cv.getContext('2d')!);
  const t = new THREE.CanvasTexture(cv); if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
};
const hexTex = (): THREE.CanvasTexture => {
  const t = canvasTex(128, 74, c => {
    c.fillStyle = '#020202'; c.fillRect(0, 0, 128, 74); c.strokeStyle = '#3c3e42'; c.lineWidth = 5;
    const cell = (x: number, y: number): void => { c.beginPath(); for (let i = 0; i < 6; i++) { const a = (i * Math.PI) / 3; c.lineTo(x + 42.7 * Math.cos(a), y + 42.7 * Math.sin(a) * 1.0); } c.closePath(); c.stroke(); };
    for (const [x, y] of [[0, 0], [128, 0], [0, 74], [128, 74], [64, 37]]) cell(x, y);
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(1 / 0.062, 1 / 0.036); return t;
};
const discTex = (): THREE.CanvasTexture => canvasTex(512, 64, c => { // lathe UV: x runs around the disc, y across it
  c.fillStyle = '#8b8e93'; c.fillRect(0, 0, 512, 64); c.fillStyle = '#101113';
  for (let i = 0; i < 24; i++) for (let k = 0; k < 3; k++) { c.beginPath(); c.ellipse(i * 21.33 + 4 + k * 5.5, 25 + k * 4.4, 1.7, 1.1, 0, 0, 7); c.fill(); }
});
const drawPlate = (c: CanvasRenderingContext2D, text: string): void => {
  c.fillStyle = '#f2f3ef'; c.fillRect(0, 0, 512, 112); c.fillStyle = '#1238a0'; c.fillRect(0, 0, 44, 112);
  c.strokeStyle = '#111'; c.lineWidth = 5; c.strokeRect(3, 3, 506, 106); c.fillStyle = '#fff'; c.font = '700 26px sans-serif'; c.fillText('TR', 5, 98);
  c.fillStyle = '#0a0a0a'; c.font = '700 88px "Arial Narrow", Arial, sans-serif'; c.textAlign = 'center'; c.fillText(text, 280, 88, 430);
};
const plateTex = (text: string): THREE.CanvasTexture => canvasTex(512, 112, c => drawPlate(c, text));
const PLATE: Record<CarId, string> = { kagero: '34 KGR 01', aurelion: '34 AUR 07', lumessa: '34 LMS 12', falke: '34 FLK 66', furore: '34 FRR 08', vantaro: '34 VNT 63', funke: '34 FNK 30', halcyon: '34 HLC 21', kante: '34 KNT 44', meridian: '34 MRD 12', sperber: '34 SPB 18' };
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
const tinted = new Map<string, THREE.Material>();
const tint = (of: THREE.Material, k: number, roof: boolean): THREE.Material => {
  if (!k) return of; const key = `${k}:${roof}`; let m = tinted.get(key);
  if (!m) { const c = of.clone() as THREE.MeshPhysicalMaterial; c.onBeforeCompile = of.onBeforeCompile; c.customProgramCacheKey = of.customProgramCacheKey; c.color.setHex(TINTS[k - 1][0]); c.opacity = TINTS[k - 1][1]; tinted.set(key, m = c); }
  return m;
};
/** Metallic (factory), solid gloss, matte. */
const FINISH: [metalness: number, roughness: number, clearcoat: number][] = [[0.45, 0.34, 1], [0.05, 0.2, 1], [0.35, 0.6, 0]];
/** Changing a shape hands the old one's GPU memory back; it is uploaded again if ever picked again. */
const swap = (m: THREE.Mesh, g: THREE.BufferGeometry): void => { if (m.geometry !== g) { m.geometry.dispose(); m.geometry = g; } };

export interface CarOptions { id?: CarId; paint?: THREE.ColorRepresentation; rim?: THREE.ColorRepresentation; look?: Look; }
export const loadCar = (id: CarId, q: Quality): Promise<Model> => loadModel(`cars/${id}_${q}.bin`);
/** Glass and black gloss catch the street's lamps and rain as the paint does. */
const street = <T extends { glass: THREE.Material; gloss: THREE.Material }>(m: T): T => { streetPaint(m.glass, 0); streetPaint(m.gloss, 0); return m; };
let fixed: Record<Exclude<Mat, 'paint' | 'plate'>, THREE.Material> & { tyre: THREE.Material; disc: THREE.Material; caliper: THREE.Material } | undefined;
/** A lamp or headlight point mirrored in clearcoat is thousands of times brighter than the paint and blooms into a ball; hold it to a small glint. */
const soft = <M extends THREE.Material>(m: M, sky = 1, coat = sky): M => { // sky: share of the environment that is mirrored; coat: the same for the clear lacquer, which is white and washes colour out
  if (sky !== 1 || coat !== 1) m.customProgramCacheKey = () => `soft${sky},${coat}`;
  m.onBeforeCompile = s => { if (sky !== 1 || coat !== 1) s.fragmentShader = s.fragmentShader.replace('#include <lights_fragment_maps>', `#include <lights_fragment_maps>
  radiance *= ${sky.toFixed(2)};
  #if defined(USE_CLEARCOAT) && (defined(USE_FOG) || ${sky === coat ? 1 : 0})
  clearcoatRadiance *= ${coat.toFixed(2)};
  #endif`);
    s.fragmentShader = s.fragmentShader.replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
  reflectedLight.directSpecular = min(reflectedLight.directSpecular, vec3(0.5));
  #ifdef USE_CLEARCOAT
  clearcoatSpecularDirect = min(clearcoatSpecularDirect, vec3(0.9));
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
  { float l = dot(outgoingLight, vec3(.2126, .7152, .0722)), up = (vec4(normal, 0.) * viewMatrix).y;
    outgoingLight = mix(vec3(l), outgoingLight, .25) * (.022 / (.022 + l));
    outgoingLight += vec3(.028, .031, .038) * smoothstep(.2, .55, up) * (1. - smoothstep(.75, .92, up));
    outgoingLight += vec3(.012, .001, .001) * smoothstep(.05, -.5, up) * smoothstep(1.5, 2.1, vBack); } // the tail lamps' light off the road reaches only the very back
  #include <opaque_fragment>`); };
  m.customProgramCacheKey = () => 'satin'; return m;
};
const materials = () => fixed ??= street({
  gloss: soft(new THREE.MeshPhysicalMaterial({ color: 0x07080a, roughness: 0.22, metalness: 0.2, clearcoat: 1, clearcoatRoughness: 0.06, side: THREE.DoubleSide })),
  trim: satin(new THREE.MeshStandardMaterial({ color: 0x0d0e10, roughness: 0.45, metalness: 0, side: THREE.DoubleSide })),
  glass: soft(new THREE.MeshPhysicalMaterial({ color: 0x06080a, roughness: 0.03, metalness: 0, transparent: true, opacity: 0.72, specularIntensity: 1, envMapIntensity: 1.3 })),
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

export const BARS = new Set<CarId>(['aurelion', 'falke', 'kante']);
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
  constructor(g: Model, o: CarOptions) {
    super();
    const m = materials(), entry = FLEET[o.id ?? 'kagero'], DIM = entry.dim, mid = (DIM.axleF + DIM.axleR) / 2;
    const wheels = [true, false].flatMap(front => [1, -1].map(side => ({ x: side * (front ? DIM.trackF : DIM.trackR), z: (front ? DIM.axleF : DIM.axleR) - mid, front })));
    const cal = (m.caliper as THREE.MeshPhysicalMaterial).clone(); cal.color.set(entry.caliper);
    this.paint = new THREE.MeshPhysicalMaterial({ color: o.paint ?? entry.paint, metalness: 0.45, roughness: 0.34, clearcoat: 1, clearcoatRoughness: 0.035, side: THREE.DoubleSide });
    this.rimMat = new THREE.MeshStandardMaterial({ color: o.rim ?? entry.rim, metalness: 0.95, roughness: 0.27, side: THREE.DoubleSide });
    soft(this.paint, 1, 0.3); streetPaint(this.paint);
    this.carId = entry.id; this.stripe = livery(this.paint, entry.id); this.rimWas = o.rim ?? entry.rim;
    this.tailMat = lightGuide((m.tail as THREE.MeshBasicMaterial).clone());
    // A car with its own roof colour has a dark canopy: tone down the sky in it, or the grazing reflection turns black to pale grey.
    const canopy = new Map<Mat, THREE.Material>();
    if (entry.roof) {
      const roof = streetPaint(soft((m.gloss as THREE.MeshPhysicalMaterial).clone(), 0.22), 0), pane = streetPaint(soft((m.glass as THREE.MeshPhysicalMaterial).clone(), 0.22), 0);
      roof.color.set(entry.roof); pane.opacity = 0.8; canopy.set('gloss', roof).set('glass', pane);
    }
    for (const [k, gm] of g.body as Map<Mat, THREE.BufferGeometry>) {
      const mesh = new THREE.Mesh(gm, k === 'paint' ? this.paint : k === 'tail' ? this.tailMat : k === 'plate' ? plate(entry.id) : canopy.get(k) ?? m[k]);
      mesh.name = k; if (k === 'line') this.fine.push(mesh); mesh.castShadow = k !== 'glass' && k !== 'line'; mesh.receiveShadow = k === 'paint'; if (k === 'glass') mesh.renderOrder = 2; this.body.add(mesh);
    }
    this.add(this.body);
    for (const wd of wheels) {
      const p = wd.front ? g.front : g.rear, hub = new THREE.Group(), roll = new THREE.Group();
      hub.position.set(wd.x, DIM.wheelR, wd.z);
      const face = new THREE.Group(); if (wd.x < 0) face.rotation.y = Math.PI;
      const add = (parent: THREE.Object3D, ge: THREE.BufferGeometry, mt: THREE.Material): THREE.Mesh => { const h = new THREE.Mesh(ge, mt); h.castShadow = true; parent.add(h); return h; };
      add(roll, p.tyre, m.tyre); this.rimMeshes.push({ mesh: add(roll, p.rim, this.rimMat), p, front: wd.front }); this.fine.push(add(roll, p.disc, m.disc));
      // Calipers sit behind the front axle and ahead of the rear one; the shape's arc opens towards -Z before turning.
      const clamp = add(face, p.caliper, cal); this.fine.push(clamp); const toRear = wd.front ? 1 : -1; clamp.rotation.x = (wd.x < 0 ? -toRear : toRear) > 0 ? Math.PI : 0;
      face.add(roll); hub.add(face); this.add(hub); this.spin.push(roll); if (wd.front) this.steer.push(hub);
      roll.userData.dir = wd.x < 0 ? -1 : 1;
    }
    this.model = g;
    for (const mesh of this.body.children as THREE.Mesh[]) if (mesh.name === 'glass' || mesh.name === 'plate') this.panes.push({ mesh, was: mesh.material as THREE.Material });
    if (o.look) this.dress(o.look);
  }
  private readonly model!: Model;
  /** Puts a look on, or with none takes the car back to how it left the factory. Paint colour is set on `paint` by the caller. */
  dress(look: Look = {}): void {
    const [metalness, roughness, clearcoat] = FINISH[look.finish ?? 0] ?? FINISH[0]; Object.assign(this.paint, { metalness, roughness, clearcoat }); this.paint.userData.matte = !clearcoat;
    this.stripe.uStripe.value = look.stripe ?? 0; this.stripe.uStripeC.value.set(look.stripeColor ?? STRIPE_COLORS[0]);
    this.rimMat.color.set(look.rimColor && RIM_COLORS.includes(look.rimColor) ? look.rimColor : this.rimWas);
    for (const w of this.rimMeshes) swap(w.mesh, rimFor(this.carId, look.rim ?? 0, w.front, w.p));
    const text = plateText(look.plate);
    for (const { mesh, was } of this.panes) mesh.material = mesh.name === 'plate' ? (text ? ownPlate(text) : was) : tint(was, look.tint ?? 0, !!FLEET[this.carId].roof);
    const design = look.wing ?? 0, parts = design ? wingFor(this.carId, design, this.model.body) : {};
    const gloss = this.body.getObjectByName('gloss') as THREE.Mesh | undefined; if (gloss) swap(gloss, design ? noWing(this.carId, this.model.body, this.model.body.get('gloss')!) : this.model.body.get('gloss')!);
    for (const w of this.wing.splice(0)) { this.body.remove(w); w.geometry.dispose(); }
    for (const [name, g] of [['paint', parts.paint], ['wing', parts.gloss]] as const) if (g) {
      const mesh = new THREE.Mesh(g, name === 'paint' ? this.paint : materials().gloss); mesh.name = name; mesh.castShadow = true; this.wing.push(mesh); this.body.add(mesh);
    }
  }
  setWheels(rollAngle: number, steerAngle: number): void {
    for (const r of this.spin) r.rotation.x = -rollAngle * (r.userData.dir as number);
    for (const s of this.steer) s.rotation.y = steerAngle;
  }
  setFine(on: boolean): void { for (const o of this.fine) o.visible = on; }
  /** Over 1 the bloom gives each lamp's own shape a soft glow; a bar across the whole tail has far more area and gets less. dim: for the road mirror, which would stretch that glow down the whole lane. */
  setBrake(on: boolean, dim = 1): void { const k = dim * (BARS.has(this.carId) ? 0.45 : 1); if (on) this.tailMat.color.setRGB(8.5 * k, 0.11 * k, 0.06 * k); else this.tailMat.color.setRGB(2.8 * k, 0.01 * k, 0.013 * k); }
  triangles(): number { let n = 0; this.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh) n += (m.geometry.index?.count ?? m.geometry.getAttribute('position').count) / 3; }); return n; }
}
