/** Draws the police: one of our own cars' far bodies in a two-tone livery with a light bar and push bar, and the light it throws on the road and house fronts.
 *  No force's badge or lettering. All cars together cost two draws and one lamp. */
import * as THREE from 'three';
import { loadCar, Car } from '../car/car';
import { cam } from '../ctx';
import { placeAt } from '../audio/city';
import { PLACES } from './place';
import { Glows, flatten, thin, tinted } from './fleet_view';
import type { Race } from './sim';

/** Three on the hunt and two across the road. */
const MOST = 5, BASE = 'kante' as const;
/** How far the house fronts stand from the middle of the road, metres. */
const WALL = 12.6;
/** The word on the doors and the boot, drawn once. */
const word = (): THREE.CanvasTexture => {
  const cv = document.createElement('canvas'); cv.width = 256; cv.height = 64; const c = cv.getContext('2d')!;
  c.fillStyle = '#fff'; c.font = '800 58px "Arial Narrow", Arial, sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('POL\u0130S', 128, 36, 250);
  const t = new THREE.CanvasTexture(cv); t.anisotropy = 8; return t;
};
/** Vertex colours past what paint can be mark what the shader draws itself. */
const PAINT = new THREE.Color(0, 0, 9), GLASS = new THREE.Color(0, 0, 8), RED = new THREE.Color(9, 0, 9), BLUE = new THREE.Color(0, 9, 9);
/** One draw for the whole car: two-tone paint with a door band and lettering, panel gaps, dark glass, lit lamps and the flashing lenses.
 *  It is all worked out from where the point is on the car, so the thinned far body keeps crisp edges. */
const skin = (w: number, len: number, roof: number, flash: { value: THREE.Vector2 }): THREE.MeshStandardMaterial => {
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.24, metalness: 0.3, side: THREE.DoubleSide }), text = word();
  m.userData.text = text;
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, { uText: { value: text }, uFlash: flash });
    s.vertexShader = 'varying vec3 vAt; varying float vCar;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n vAt = position; vCar = float(gl_InstanceID);');
    s.fragmentShader = 'varying vec3 vAt; varying float vCar; uniform sampler2D uText; uniform vec2 uFlash;\n' + s.fragmentShader
      .replace('#include <color_fragment>', `#include <color_fragment>
  vec3 lit = vec3(0.0); float rough = -1.0, side = step(${(w - 0.28).toFixed(2)}, abs(vAt.x)), z = vAt.z, y = vAt.y;
  if (vColor.b > 7.5) {
    if (vColor.r > 4.0) { float f = mod(vCar, 2.0) < 0.5 ? uFlash.x : uFlash.y; diffuseColor.rgb = vec3(0.12, 0.0, 0.0); lit = vec3(3.4, 0.06, 0.04) * f; }
    else if (vColor.g > 4.0) { float f = mod(vCar, 2.0) < 0.5 ? uFlash.y : uFlash.x; diffuseColor.rgb = vec3(0.0, 0.01, 0.12); lit = vec3(0.08, 0.35, 3.8) * f; }
    else if (vColor.b < 8.5) { diffuseColor.rgb = vec3(0.004, 0.006, 0.01); rough = 0.04; }
    else {
      // navy nose, tail and sills; white doors and roof
      bool white = y > ${(roof - 0.14).toFixed(2)} || (abs(z) < ${(len * 0.2).toFixed(2)} && y > 0.36);
      vec3 c = white ? vec3(0.72, 0.75, 0.8) : vec3(0.006, 0.014, 0.075);
      if (side > 0.5 && y > 0.52 && y < 0.68) c = y > 0.64 ? vec3(0.5, 0.02, 0.02) : vec3(0.01, 0.09, 0.62);
      // door shut lines and the handle of each
      if (side > 0.5 && y > 0.3 && y < 0.95 && abs(abs(z) - ${(len * 0.2).toFixed(2)}) < 0.012) c *= 0.12;
      if (side > 0.5 && abs(y - 0.8) < 0.022 && (abs(z - 0.28) < 0.09 || abs(z + 0.68) < 0.09)) c *= 0.15;
      lit = c * 0.1; // the street's own light on it
      vec2 door = vec2((vAt.x > 0.0 ? -z : z) / 1.15 + 0.5, (y - 0.76) / 0.22);
      if (side > 0.5 && door.x > 0.0 && door.x < 1.0 && door.y > 0.0 && door.y < 1.0) c = mix(c, vec3(0.004, 0.012, 0.09), texture2D(uText, door).a);
      vec2 boot = vec2(vAt.x / 0.8 + 0.5, (y - 0.66) / 0.2);
      if (z > ${(len / 2 - 0.3).toFixed(2)} && boot.x > 0.0 && boot.x < 1.0 && boot.y > 0.0 && boot.y < 1.0) { float a = texture2D(uText, boot).a; c = mix(c, vec3(0.8), a); lit += vec3(0.25) * a; }
      diffuseColor.rgb = c;
    }
  } else if (max(vColor.r, vColor.g) > 1.5) { lit = vColor.rgb; diffuseColor.rgb = vec3(0.0); }`)
      .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\n if (rough >= 0.0) roughnessFactor = rough;')
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n totalEmissiveRadiance += lit;');
  };
  return m;
};

export class PoliceView {
  private meshes: THREE.InstancedMesh[] = []; private dead = false; private t = 0; private roof = 1.3; private half = 2.3; private wide = 0.95;
  private readonly flash = { value: new THREE.Vector2() };
  private readonly glow = new Glows(MOST * 11 + 2);
  /** made at once, so the race's shaders are built knowing about it */
  private readonly lamp = new THREE.PointLight(0x2050ff, 0, 24, 1.6);
  private readonly m = new THREE.Matrix4(); private readonly q = new THREE.Quaternion(); private readonly p = new THREE.Vector3(); private readonly one = new THREE.Vector3(1, 1, 1); private readonly up = new THREE.Vector3(0, 1, 0);
  private readonly spot = { x: 0, z: 0, h: 0 };
  readonly ready: Promise<void>;
  constructor(private readonly parent: THREE.Object3D) { parent.add(this.lamp, this.glow.mesh); this.ready = this.load(); }
  private async load(): Promise<void> {
    const model = await loadCar(BASE, 'far'); if (this.dead) return;
    const car = new Car(model, { id: BASE, join: false });
    // Sized from the model itself; its nose is towards -Z
    const size = new THREE.Box3().setFromObject(car.body), w = (this.wide = size.max.x), len = size.max.z - size.min.z, roof = (this.roof = size.max.y), nose = -(this.half = size.max.z);
    const extra: THREE.BufferGeometry[] = [];
    const add = (bw: number, h: number, l: number, x: number, y: number, z: number, c: THREE.Color | number): void => { extra.push(tinted(new THREE.BoxGeometry(bw, h, l).translate(x, y, z), new THREE.Color(c))); };
    // light bar: a dark foot, two coloured lenses a side and a clear one in the middle, parted by dark ribs
    add(1.22, 0.05, 0.34, 0, roof + 0.02, 0.1, 0x0d0e10);
    for (const x of [1, -1]) for (const at of [0.24, 0.46]) add(0.19, 0.13, 0.28, x * at, roof + 0.11, 0.1, x > 0 ? RED : BLUE);
    add(0.2, 0.1, 0.24, 0, roof + 0.095, 0.1, new THREE.Color(1.7, 1.7, 1.8));
    // push bar: two uprights and two rails ahead of the nose
    for (const x of [-0.42, 0.42]) add(0.08, 0.46, 0.08, x, 0.52, nose - 0.1, 0x17181b);
    for (const y of [0.46, 0.7]) add(1.2, 0.07, 0.07, 0, y, nose - 0.11, 0x23252a);
    const head = new THREE.Color(1.8, 1.65, 1.35), tail = new THREE.Color(2.6, 0.05, 0.03);
    const shell = await thin(flatten(car, mesh => {
      const mt = mesh.material as THREE.MeshStandardMaterial, n = mesh.name;
      return n === 'paint' ? PAINT : n === 'glass' ? GLASS : n === 'drl' || n === 'lens' ? head : n === 'tail' ? tail : mt.map ? new THREE.Color(0x55585e) : mt.color;
    }, extra), 8000); if (this.dead) return;
    const inst = (g: THREE.BufferGeometry, mat: THREE.Material): THREE.InstancedMesh => { const i = new THREE.InstancedMesh(g, mat, MOST); i.count = 0; i.frustumCulled = false; this.parent.add(i); return i; };
    this.meshes = [inst(shell, skin(w, len, roof, this.flash))];
    car.paint.dispose(); car.rimMat.dispose(); car.tailMat.dispose();
  }
  update(race: Race, dt: number): void {
    const police = race.police; if (!police || !this.meshes.length) return;
    // Two quick flashes a side
    this.t += dt; const beat = (this.t * 2.2) % 1, on = beat % 0.25 < 0.17 ? 1 : 0.25, r = beat < 0.5 ? on : 0.06, b = beat < 0.5 ? 0.06 : on;
    this.flash.value.set(0.1 + r, 0.1 + b);
    const all = [...police.cars, ...police.block].slice(0, MOST), t = race.track, sea = PLACES[t.place].sea, me = race.player; let near = 1e9;
    all.forEach((c, i) => {
      // One that would sit on the lens is left out of the picture: its light on the street says where it is
      const lens = Math.hypot(c.x - cam.position.x, c.z - cam.position.z) < 4.8;
      this.m.compose(this.p.set(c.x, lens ? -50 : 0, c.z), this.q.setFromAxisAngle(this.up, c.h), this.one); for (const mesh of this.meshes) mesh.setMatrixAt(i, this.m);
      // the two sides of the bar alternate from car to car
      const R = i % 2 ? b : r, B = i % 2 ? r : b, cr = R * 1.0 + B * 0.02, cg = R * 0.02 + B * 0.1, cb = R * 0.02 + B * 1.0;
      if (!lens) this.glow.shade(c.x, c.z, this.wide * 2.5, this.half * 2.3, c.h + Math.PI);
      this.glow.put(c.x, 0.06, c.z, 17, 17, cr * 0.42, cg * 0.42, cb * 0.42);
      for (const side of [-1, 1]) {
        if ((t.reverse ? -side : side) < 0 && placeAt(t.fwd(c.s), t.length, sea).left < 0.5) continue; // open water has no wall to catch it
        const w = t.at(c.s, side * WALL, this.spot); this.q.setFromAxisAngle(this.up, w.h + Math.PI / 2); this.glow.put(w.x, 3.6, w.z, 21, 10, cr * 0.4, cg * 0.4, cb * 0.4, this.q);
      }
      if (!lens) this.glow.put(c.x, this.roof + 0.2, c.z, 2.6, 1.3, cr * 0.3, cg * 0.3, cb * 0.3, cam.quaternion);
      // its own lamps, seen from the end they face
      if (!lens) {
        const fx = Math.sin(c.h + Math.PI), fz = Math.cos(c.h + Math.PI), ahead = (c.x - cam.position.x) * fx + (c.z - cam.position.z) * fz < 0, at = ahead ? this.half : -this.half;
        for (const side of [this.wide - 0.3, 0.3 - this.wide]) this.glow.put(c.x + fx * at + fz * side, 0.72, c.z + fz * at - fx * side, ahead ? 0.8 : 0.7, ahead ? 0.55 : 0.45, ahead ? 0.3 : 0.55, ahead ? 0.28 : 0.02, ahead ? 0.22 : 0.01, cam.quaternion);
      }
      const far = Math.hypot(c.x - me.x, c.z - me.z); if (far < near) { near = far; this.lamp.position.set(c.x + (me.x - c.x) * 0.45, 2.1, c.z + (me.z - c.z) * 0.45); } // leant towards you, so it catches your paint
    });
    for (const mesh of this.meshes) { mesh.count = all.length; mesh.instanceMatrix.needsUpdate = true; }
    this.lamp.color.setRGB(r + 0.02, 0.05, b + 0.02); this.lamp.intensity = near < 60 ? 24 : 0;
    // their colour washing over you and the road you are on, once they are close
    const wash = Math.max(0, 1 - near / 30) * 0.1; if (wash > 0) { this.glow.put(me.x, 0.07, me.z, 9, 9, r * wash, (r + b) * wash * 0.06, b * wash); this.glow.put(me.x, 0.9, me.z, 3.4, 1.6, r * wash * 0.45, 0, b * wash * 0.45, cam.quaternion); }
    this.glow.done();
  }
  dispose(): void {
    this.dead = true; this.parent.remove(this.lamp); for (const i of [...this.meshes, this.glow.mesh]) { this.parent.remove(i); i.geometry.dispose(); const mt = i.material as THREE.Material; (mt.userData.text as THREE.Texture | undefined)?.dispose(); mt.dispose(); i.dispose(); }
    this.meshes = [];
  }
}
