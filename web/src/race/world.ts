/** Bosphorus night: road, waterfront, shop rows, lamps, bridge, mosque and sky. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { ROAD, type Track } from './sim';

const H = ROAD / 2, WALK = 5.5, LAMP = 0xffa04a;
/** Sea lies left of the road for this part of the lap (metres). */
export const SEA_TO = 760;
const rnd = (() => { let s = 7; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();
const tex = (u: string, srgb = true): THREE.Texture => { const t = new THREE.TextureLoader().load(u); if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };

/** Strip along the track between two lateral offsets. */
const ribbon = (t: Track, a: number, b: number, ya: number, yb: number, from = 0, to = t.length, v = 4): THREE.BufferGeometry => {
  const n = Math.max(2, Math.round((to - from) / 4)), pos: number[] = [], uv: number[] = [], idx: number[] = [];
  for (let i = 0; i <= n; i++) {
    const s = from + ((to - from) * i) / n, p = t.at(s, a), q = t.at(s, b); pos.push(p.x, ya, p.z, q.x, yb, q.z); uv.push(a / v, s / v, b / v, s / v);
    if (i) { const k = i * 2; idx.push(k - 2, k, k - 1, k - 1, k, k + 1); }
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g;
};
const bar = (t: Track, d: number, w: number, y0: number, y1: number, from: number, to: number): THREE.BufferGeometry =>
  mergeGeometries([ribbon(t, d - w / 2, d - w / 2, y0, y1, from, to), ribbon(t, d - w / 2, d + w / 2, y1, y1, from, to), ribbon(t, d + w / 2, d + w / 2, y1, y0, from, to)])!;

const glowTex = (): THREE.Texture => { const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d')!, g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.25, 'rgba(255,255,255,.42)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); return new THREE.CanvasTexture(c); };

export interface Reflect { tex: { value: THREE.Texture | null }; mat: { value: THREE.Matrix4 }; on: { value: number }; }

export class World {
  readonly group = new THREE.Group();
  readonly reflect: Reflect = { tex: { value: null }, mat: { value: new THREE.Matrix4() }, on: { value: 1 } };
  /** Hidden while the mirror image is drawn. */
  readonly wet: THREE.Object3D[] = [];
  readonly lamps: THREE.Vector3[] = [];
  readonly glow = glowTex();
  constructor(private readonly t: Track) {
    this.sky(); this.ground(); this.houses(); void this.models();
  }
  private add<T extends THREE.Object3D>(o: T): T { this.group.add(o); return o; }
  /** Far-away chunks are hidden; the rest are frustum culled by three.js. */
  private readonly chunks: { o: THREE.Object3D; c: THREE.Vector3; far: number }[] = [];
  /**
   * Instances of one mesh split by ground cell, so the renderer can cull what is behind or beside the camera.
   * One mesh for the whole track has a bounding sphere the size of the track and is never culled.
   */
  private chunked(g: THREE.BufferGeometry, m: THREE.Material, mats: THREE.Matrix4[], far: number, cell = 140): THREE.InstancedMesh[] {
    const cells = new Map<string, THREE.Matrix4[]>(), v = new THREE.Vector3();
    for (const x of mats) { v.setFromMatrixPosition(x); const k = `${Math.floor(v.x / cell)},${Math.floor(v.z / cell)}`; (cells.get(k) ?? cells.set(k, []).get(k)!).push(x); }
    return [...cells.values()].map(l => { const im = new THREE.InstancedMesh(g, m, l.length); l.forEach((x, i) => im.setMatrixAt(i, x)); im.computeBoundingSphere(); this.add(im); this.chunks.push({ o: im, c: im.boundingSphere!.center.clone(), far: far + im.boundingSphere!.radius }); return im; });
  }
  /** Like chunked(), for meshes of several shapes that share one material: each cell becomes one merged mesh, one draw. */
  private baked(m: THREE.Material, parts: { g: THREE.BufferGeometry; x: THREE.Matrix4 }[], far: number, cell = 260): void {
    const cells = new Map<string, THREE.BufferGeometry[]>(), v = new THREE.Vector3();
    for (const { g, x } of parts) { v.setFromMatrixPosition(x); const k = `${Math.floor(v.x / cell)},${Math.floor(v.z / cell)}`; (cells.get(k) ?? cells.set(k, []).get(k)!).push(g.clone().applyMatrix4(x)); }
    for (const list of cells.values()) { const g = mergeGeometries(list); if (!g) continue; g.computeBoundingSphere(); const e = this.add(new THREE.Mesh(g, m)); this.chunks.push({ o: e, c: g.boundingSphere!.center.clone(), far: far + g.boundingSphere!.radius }); }
  }
  /** Called once a frame before drawing (main view and mirror). */
  /** reach: share of each chunk's draw distance; the mirror uses less, since far reflections are a few pixels on the road. */
  cull(eye: THREE.Vector3, reach = 1): void { for (const k of this.chunks) { const f = k.far * reach; k.o.visible = k.c.distanceToSquared(eye) < f * f; } }

  private sky(): void {
    const m = new THREE.ShaderMaterial({
      side: THREE.BackSide, depthWrite: false, fog: false,
      vertexShader: 'varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*vec4(mat3(modelViewMatrix)*position,1.); gl_Position=p.xyww; }',
      fragmentShader: `varying vec3 d;
        float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
        float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n(p);p=p*2.03+7.;a*=.5;}return s;}
        void main(){ vec3 v=normalize(d); float y=max(v.y,0.); vec3 c=mix(vec3(.030,.034,.075),vec3(.004,.006,.018),pow(y,.45));
          c+=vec3(.16,.065,.022)*exp(-y*9.); vec2 q=v.xz/(y+.18)*1.4; float k=smoothstep(.46,.8,fbm(q)); c=mix(c,vec3(.055,.045,.075)+vec3(.07,.03,.012)*exp(-y*5.),k*.75*smoothstep(0.,.12,y));
          vec2 g=v.xz/(1.+y)*190.; float s=step(.9965,h(floor(g)))*smoothstep(.45,.0,length(fract(g)-.5)); c+=vec3(.7)*s*(1.-k)*smoothstep(.15,.5,y);
          float mo=dot(v,normalize(vec3(-.62,.36,-.7))); c+=vec3(.9,.88,.8)*smoothstep(.99935,.9995,mo)+vec3(.05,.055,.075)*pow(max(mo,0.),60.);
          gl_FragColor=vec4(c,1.);
        }`,
    });
    const s = this.add(new THREE.Mesh(new THREE.SphereGeometry(10, 32, 16), m)); s.frustumCulled = false; s.renderOrder = -10;
    // Far shores: hills full of window lights
    const c = document.createElement('canvas'); c.width = 2048; c.height = 128; const x = c.getContext('2d')!;
    const hill = (px: number): number => 62 + 22 * Math.sin(px / 170) + 12 * Math.sin(px / 61 + 1) + 5 * Math.sin(px / 23); x.fillStyle = '#070a14'; x.beginPath(); x.moveTo(0, 128); for (let i = 0; i <= 2048; i += 4) x.lineTo(i, hill((i * 2 * Math.PI * 170 * 2) / 2048)); x.lineTo(2048, 128); x.fill();
    for (let i = 0; i < 5200; i++) { const px = rnd() * 2048, top = hill((px * 2 * Math.PI * 170 * 2) / 2048), py = top + 3 + Math.pow(rnd(), 0.7) * (124 - top); x.fillStyle = rnd() < 0.8 ? `rgba(255,${170 + rnd() * 50},${90 + rnd() * 60},${0.25 + rnd() * 0.7})` : `rgba(190,215,255,${0.2 + rnd() * 0.5})`; x.fillRect(px, py, 1.3, 1.3); }
    const tx = new THREE.CanvasTexture(c); tx.colorSpace = THREE.SRGBColorSpace; tx.wrapS = THREE.RepeatWrapping; tx.repeat.x = 2;
    const ring = this.add(new THREE.Mesh(new THREE.CylinderGeometry(1500, 1500, 150, 64, 1, true), new THREE.MeshBasicMaterial({ map: tx, transparent: true, side: THREE.BackSide, fog: false }))); ring.position.y = 66;
  }

  /** Standard material plus a stretched, noise-broken mirror image: rain-wet asphalt and dark water. */
  private wetMaterial(p: THREE.MeshStandardMaterialParameters, strength: number, spread: number, water: boolean): THREE.MeshStandardMaterial {
    const m = new THREE.MeshStandardMaterial(p), r = this.reflect, time = this.time;
    m.onBeforeCompile = s => {
      Object.assign(s.uniforms, { rTex: r.tex, rMat: r.mat, rOn: r.on, uT: time });
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec4 rUv; varying vec3 wP; uniform mat4 rMat;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvec4 wp=modelMatrix*vec4(position,1.); wP=wp.xyz; rUv=rMat*wp;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        varying vec4 rUv; varying vec3 wP; uniform sampler2D rTex; uniform float rOn,uT;
        float rh(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);} float rn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(rh(i),rh(i+vec2(1,0)),f.x),mix(rh(i+vec2(0,1)),rh(i+vec2(1,1)),f.x),f.y);}`)
        .replace('#include <opaque_fragment>', `
        { vec3 V=normalize(cameraPosition-wP); float fr=.05+.95*pow(1.-max(V.y,0.),4.); vec2 uv=rUv.xy/rUv.w; float dist=length(cameraPosition-wP);
          ${water ? 'float w1=rn(wP.xz*.55+uT*.6)+rn(wP.xz*1.7-uT*.8)*.5-.75; uv+=vec2(w1*.018,w1*.03); float pud=1.;'
            : 'vec2 g=vec2(rn(wP.xz*23.),rn(wP.xz*23.+9.))-.5; uv+=g*.012/(1.+dist*.05); float pud=.30+.70*smoothstep(.36,.62,rn(wP.xz*.16)*.65+rn(wP.xz*.6)*.35);'}
          vec3 c=vec3(0.); float j=rh(gl_FragCoord.xy*.37)-.5; for(int i=0;i<6;i++){ float o=(float(i)-2.5+j)*${spread.toFixed(4)}; c+=texture2D(rTex,uv+vec2(o*.12,o)).rgb; }
          outgoingLight+=c/6.*fr*pud*${strength.toFixed(2)}*rOn; }
        #include <opaque_fragment>`);
    };
    return m;
  }
  readonly time = { value: 0 };

  private ground(): void {
    const t = this.t, col = tex('tex/asphalt_basecolor.jpg'), nrm = tex('tex/asphalt_normal.jpg', false);
    for (const x of [col, nrm]) x.wrapS = x.wrapT = THREE.RepeatWrapping;
    const wet = (m: THREE.Mesh): void => { this.add(m); this.wet.push(m); };
    wet(new THREE.Mesh(ribbon(t, H, -H, 0, 0), this.wetMaterial({ map: col, normalMap: nrm, normalScale: new THREE.Vector2(0.7, 0.7), color: 0x8a8d96, roughness: 0.5, metalness: 0 }, 2.1, 0.014, false)));
    const pave = document.createElement('canvas'); pave.width = pave.height = 256; const x = pave.getContext('2d')!; x.fillStyle = '#57534e'; x.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 8; i++) for (let j = 0; j < 8; j++) { const v = 78 + rnd() * 26; x.fillStyle = `rgb(${v},${v * 0.96},${v * 0.9})`; x.fillRect(i * 32 + 1 + (j % 2) * 16, j * 32 + 1, 30, 30); }
    const pt = new THREE.CanvasTexture(pave); pt.wrapS = pt.wrapT = THREE.RepeatWrapping; pt.colorSpace = THREE.SRGBColorSpace; pt.anisotropy = 8;
    const walk = new THREE.MeshStandardMaterial({ map: pt, roughness: 0.7 });
    this.add(new THREE.Mesh(mergeGeometries([ribbon(t, H + WALK, H, 0.16, 0.16), ribbon(t, -H, -H - WALK, 0.16, 0.16)])!, walk));
    // Red and white kerbs make bends and speed readable
    const kc = document.createElement('canvas'); kc.width = 8; kc.height = 64; const k = kc.getContext('2d')!; k.fillStyle = '#d9d6cf'; k.fillRect(0, 0, 8, 64); k.fillStyle = '#a01418'; k.fillRect(0, 0, 8, 32);
    const kt = new THREE.CanvasTexture(kc); kt.wrapS = kt.wrapT = THREE.RepeatWrapping; kt.colorSpace = THREE.SRGBColorSpace; kt.anisotropy = 8;
    this.add(new THREE.Mesh(mergeGeometries([bar(t, H + 0.12, 0.3, 0, 0.17, 0, t.length), bar(t, -H - 0.12, 0.3, 0, 0.17, 0, t.length)])!, new THREE.MeshStandardMaterial({ map: kt, roughness: 0.55, side: THREE.DoubleSide })));
    // Paint: edge lines, lane dashes, start line
    const lines: THREE.BufferGeometry[] = [ribbon(t, H - 0.35, H - 0.5, 0.012, 0.012), ribbon(t, -H + 0.5, -H + 0.35, 0.012, 0.012)];
    for (let s = 0; s < t.length - 4; s += 10) for (const d of [-2.5, 2.5]) lines.push(ribbon(t, d + 0.08, d - 0.08, 0.012, 0.012, s, s + 4));
    this.add(new THREE.Mesh(mergeGeometries(lines)!, new THREE.MeshStandardMaterial({ color: 0xc9c6bb, roughness: 0.45 })));
    const chk = document.createElement('canvas'); chk.width = 60; chk.height = 12; const h = chk.getContext('2d')!; for (let i = 0; i < 20; i++) for (let j = 0; j < 4; j++) { h.fillStyle = (i + j) % 2 ? '#eee' : '#111'; h.fillRect(i * 3, j * 3, 3, 3); }
    const ct = new THREE.CanvasTexture(chk); ct.magFilter = THREE.NearestFilter; ct.colorSpace = THREE.SRGBColorSpace; const sl = new THREE.Mesh(new THREE.PlaneGeometry(ROAD, 3), new THREE.MeshStandardMaterial({ map: ct, roughness: 0.5 })); const p0 = t.at(0, 0); sl.rotation.set(-Math.PI / 2, 0, p0.h, 'YXZ'); sl.position.set(p0.x, 0.014, p0.z); this.add(sl);

    // Land behind the pavements, cut along the quay; sea beyond it
    const quay = -H - WALK, sh = new THREE.Shape(), a = t.at(-40, quay); sh.moveTo(a.x, a.z + 700); for (let s = -40; s <= SEA_TO; s += 8) { const p = t.at(s, quay); sh.lineTo(p.x, p.z); } const e = t.at(SEA_TO, quay); sh.lineTo(e.x + 60, e.z - 500); sh.lineTo(900, e.z - 500); sh.lineTo(900, a.z + 700);
    const land = new THREE.ShapeGeometry(sh); land.rotateX(Math.PI / 2); land.translate(0, -0.03, 0); this.add(new THREE.Mesh(land, new THREE.MeshStandardMaterial({ color: 0x1b1a1b, roughness: 0.95, side: THREE.DoubleSide })));
    this.add(new THREE.Mesh(ribbon(t, quay, quay, 0.16, -3, -40, SEA_TO), new THREE.MeshStandardMaterial({ color: 0x4a4742, roughness: 0.9, side: THREE.DoubleSide })));
    const sea = new THREE.Mesh(new THREE.PlaneGeometry(3000, 3000), this.wetMaterial({ color: 0x03070d, roughness: 0.35 }, 1.25, 0.022, true)); sea.rotation.x = -Math.PI / 2; sea.position.set(-1500 + 260, -1.7, 0); wet(sea);
    // Quay railing: posts and two rails, drawn once
    const post = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.035, 0.045, 1.05, 6), new THREE.MeshStandardMaterial({ color: 0x14161a, roughness: 0.4, metalness: 0.7 }), Math.floor(SEA_TO / 2.5)), M = new THREE.Matrix4();
    for (let i = 0; i < post.count; i++) { const p = t.at(i * 2.5, quay + 0.25); post.setMatrixAt(i, M.makeTranslation(p.x, 0.68, p.z)); } post.frustumCulled = false; this.add(post);
    this.add(new THREE.Mesh(mergeGeometries([bar(t, quay + 0.25, 0.07, 1.14, 1.2, 0, SEA_TO), bar(t, quay + 0.25, 0.04, 0.68, 0.72, 0, SEA_TO)])!, new THREE.MeshStandardMaterial({ color: 0x1b1e23, roughness: 0.35, metalness: 0.7, side: THREE.DoubleSide })));
    // Race barriers: low concrete with red reflectors on the outside of bends
    const spans: THREE.BufferGeometry[] = [], band: THREE.BufferGeometry[] = [];
    for (let s = 0; s < t.length; s += 12) { const c = t.k[Math.floor(s / t.step) % t.n]; if (Math.abs(c) < 0.006) continue; const d = c > 0 ? -H - 0.55 : H + 0.55; spans.push(bar(t, d, 0.34, 0.1, 0.92, s, s + 11.6)); for (let u = 0.5; u < 11; u += 2.8) band.push(ribbon(t, d - Math.sign(d) * 0.18, d - Math.sign(d) * 0.18, 0.6, 0.69, s + u, s + u + 1.5)); }
    this.add(new THREE.Mesh(mergeGeometries(spans)!, new THREE.MeshStandardMaterial({ color: 0x8f8b84, roughness: 0.8, side: THREE.DoubleSide }))); this.add(new THREE.Mesh(mergeGeometries(band)!, new THREE.MeshBasicMaterial({ color: 0x9c1218, side: THREE.DoubleSide })));
  }

  /** Terraced houses: photographic fronts on stepped volumes with real cornices, awnings, bays and tiled roofs. */
  private houses(): void {
    const W = 7, HT = 14, kinds: { front: THREE.BufferGeometry; plain: THREE.BufferGeometry }[] = [];
    const quad = (x0: number, x1: number, y0: number, y1: number, z: number, u: [number, number]): THREE.BufferGeometry => { const g = new THREE.PlaneGeometry(x1 - x0, y1 - y0); g.translate((x0 + x1) / 2, (y0 + y1) / 2, z); const a = g.getAttribute('uv'); for (let i = 0; i < 4; i++) a.setXY(i, u[0] + (u[1] - u[0]) * ((a.getX(i) * (x1 - x0) + x0 + W / 2) / W), (a.getY(i) * (y1 - y0) + y0) / HT); return g; };
    const box = (w: number, h: number, d: number, x: number, y: number, z: number, c: number): THREE.BufferGeometry => tint(new THREE.BoxGeometry(w, h, d).translate(x, y, z), c);
    const tint = (g: THREE.BufferGeometry, c: number): THREE.BufferGeometry => { const n = g.getAttribute('position').count, k = new THREE.Color(c), a = new Float32Array(n * 3); for (let i = 0; i < n; i++) k.toArray(a, i * 3); g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv'); return g.index ? g.toNonIndexed() : g; };
    const plaster = [0x8a7a66, 0xb0a894, 0x7d5a60, 0x7a4334, 0x86816f, 0x9a8d79, 0x6f7a72, 0x96886f], cloth = [0x5c1620, 0x1d3f30, 0xb9ae98, 0x2c5054];
    for (let i = 0; i < 4; i++) {
      const u: [number, number] = [i / 4 + 0.002, (i + 1) / 4 - 0.002], y1 = 4.7;
      // Ground floor set back 0.35 m, upper floors forward, so the street has depth and shadow
      const parts = [quad(-W / 2, W / 2, 0, y1, -0.35, u), quad(-W / 2, W / 2, y1, HT, 0, u)];
      const roof = new THREE.CylinderGeometry(0.01, 1, 2.2, 4, 1).rotateY(Math.PI / 4).scale((W * 1.06) / Math.SQRT2, 1, 11.6 / Math.SQRT2).translate(0, HT + 1.4, -5.5);
      const aw = new THREE.BufferGeometry(), z0 = -0.3, z1 = 1.15; aw.setAttribute('position', new THREE.Float32BufferAttribute([-3.2, 4.45, z0, 3.2, 4.45, z0, 3.2, 3.75, z1, -3.2, 4.45, z0, 3.2, 3.75, z1, -3.2, 3.75, z1, -3.2, 3.75, z1, 3.2, 3.75, z1, 3.2, 3.5, z1, -3.2, 3.75, z1, 3.2, 3.5, z1, -3.2, 3.5, z1], 3)); aw.computeVertexNormals();
      kinds.push({ front: mergeGeometries(parts)!, plain: mergeGeometries([
        box(W - 0.02, HT, 10.8, 0, HT / 2, -5.85, plaster[i]), box(W, 0.1, 0.4, 0, y1, -0.18, 0x6a645b), box(W + 0.1, 0.32, 0.55, 0, HT + 0.1, 0.12, plaster[i + 4]), box(W + 0.16, 0.12, 0.8, 0, HT + 0.32, 0.16, 0x8c8577),
        box(0.7, 1.6, 0.7, 2.1, HT + 2, -4, 0x5b3a30), tint(roof, 0x5a2a1e), tint(aw, cloth[i]), box(0.22, HT, 0.12, -W / 2 + 0.05, HT / 2, 0.02, plaster[(i + 5) % 8]) ])! });
    }
    const t = this.t, spots: { m: THREE.Matrix4; k: number }[] = [], q = new THREE.Quaternion(), up = new THREE.Vector3(0, 1, 0);
    const free = (x: number, z: number): boolean => { const n = t.near(x, z, -1); return Math.abs(n.d) > H + WALK - 0.4; };
    for (const side of [1, -1]) for (let s = 0, k = side > 0 ? 0 : 3; s < t.length - 4; k++) {
      const c = t.k[Math.floor(s / t.step) % t.n], off = side * (H + WALK), stretch = Math.max(0.6, 1 + c * off * 1); // spacing on the bend's own radius
      if (side < 0 && (s < SEA_TO + 12 || s > t.length - 45)) { s += 4; continue; }
      const p = t.at(s + W / 2, off), back = t.at(s + W / 2, off + side * 9); if (rnd() < 0.06 || !free(back.x, back.z)) { s += W / stretch; continue; }
      q.setFromAxisAngle(up, p.h + (side > 0 ? -Math.PI / 2 : Math.PI / 2)); spots.push({ m: new THREE.Matrix4().compose(new THREE.Vector3(p.x, 0.14, p.z), q, new THREE.Vector3(1, 0.92 + rnd() * 0.3, 1)), k: (k * 3 + Math.floor(rnd() * 2)) % 8 }); s += W / stretch;
    }
    const plain = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.88, side: THREE.DoubleSide }), fronts: { g: THREE.BufferGeometry; x: THREE.Matrix4 }[] = [], plains: typeof fronts = [];
    for (let r = 0; r < 2; r++) {
      const day = tex(`tex/row_0${r + 1}_delit.jpg`), night = tex(`tex/row_0${r + 1}_night.jpg`), mat = new THREE.MeshStandardMaterial({ map: day, emissiveMap: night, emissive: 0xffffff, emissiveIntensity: 1.9, roughness: 0.82 });
      // Street lamps and shop light wash the lower floors: baked as a height gradient instead of dozens of real lights
      mat.onBeforeCompile = sh => { sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nvarying float hY;').replace('#include <begin_vertex>', '#include <begin_vertex>\nhY=position.y;'); sh.fragmentShader = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying float hY;').replace('#include <opaque_fragment>', 'outgoingLight+=diffuseColor.rgb*vec3(1.,.60,.28)*(.34*exp(-abs(hY-4.6)*.30)+.035);\n#include <opaque_fragment>'); };
      for (let i = 0; i < 4; i++) for (const o of spots) if (o.k === r * 4 + i) { fronts.push({ g: kinds[i].front, x: o.m }); plains.push({ g: kinds[i].plain, x: o.m }); }
      this.baked(mat, fronts.splice(0), 900);
    }
    this.baked(plain, plains, 900);
  }

  private async models(): Promise<void> {
    const ld = new GLTFLoader(), get = async (f: string): Promise<THREE.Group> => (await ld.loadAsync(`models/${f}.glb`)).scene, t = this.t;
    const flat = (g: THREE.Group): { g: THREE.BufferGeometry; m: THREE.Material }[] => { g.updateMatrixWorld(true); const o: { g: THREE.BufferGeometry; m: THREE.Material }[] = []; g.traverse(n => { const e = n as THREE.Mesh; if (e.isMesh) o.push({ g: e.geometry.clone().applyMatrix4(e.matrixWorld), m: e.material as THREE.Material }); }); return o; };
    // One mesh per material role instead of one per glTF node: the mosque alone was dozens of draw calls, twice with the mirror
    const merged = (parts: { g: THREE.BufferGeometry; m: THREE.Material }[], role: (name: string) => string, make: (role: string) => THREE.Material, at: (o: THREE.Object3D) => void): void => {
      const by = new Map<string, THREE.BufferGeometry[]>();
      for (const { g, m } of parts) { const k = role(m.name), n = g.getAttribute('position').count, c = g.index ? g.toNonIndexed() : g.clone();
        for (const a of Object.keys(c.attributes)) if (!['position', 'normal', 'uv', 'color'].includes(a)) c.deleteAttribute(a);
        const v = c.getAttribute('position').count; if (!c.getAttribute('normal')) c.computeVertexNormals(); if (!c.getAttribute('uv')) c.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(v * 2), 2));
        if (!c.getAttribute('color')) c.setAttribute('color', new THREE.BufferAttribute(new Float32Array(v * 3).fill(1), 3)); else if (c.getAttribute('color').itemSize === 4) { const o = c.getAttribute('color'), t = new Float32Array(v * 3); for (let i = 0; i < v; i++) { t[i * 3] = o.getX(i); t[i * 3 + 1] = o.getY(i); t[i * 3 + 2] = o.getZ(i); } c.setAttribute('color', new THREE.BufferAttribute(t, 3)); }
        void n; (by.get(k) ?? by.set(k, []).get(k)!).push(c); }
      for (const [k, list] of by) { const g = mergeGeometries(list); if (!g) continue; const e = new THREE.Mesh(g, make(k)); at(e); this.add(e); }
    };
    const place: THREE.Matrix4[] = [], q = new THREE.Quaternion(), up = new THREE.Vector3(0, 1, 0);
    for (let s = 6; s < t.length; s += 26) for (const sd of [-1, 1]) { const p = t.at(s + (sd > 0 ? 13 : 0), sd * (H + 1.1)); q.setFromAxisAngle(up, p.h); place.push(new THREE.Matrix4().compose(new THREE.Vector3(p.x, 0.15, p.z), q, new THREE.Vector3(1, 1.18, 1))); this.lamps.push(new THREE.Vector3(p.x, 5.4, p.z)); }
    // Glow sprites and light pools: two draws for every lamp in the city
    const pool = new THREE.InstancedMesh(new THREE.PlaneGeometry(15, 15).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ map: this.glow, color: new THREE.Color(LAMP).multiplyScalar(0.2), blending: THREE.AdditiveBlending, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }), this.lamps.length), M = new THREE.Matrix4();
    this.lamps.forEach((l, i) => pool.setMatrixAt(i, M.makeTranslation(l.x, 0.19, l.z))); pool.frustumCulled = false; this.add(pool); this.wet.push(pool);
    const pg = new THREE.BufferGeometry().setFromPoints(this.lamps); this.add(new THREE.Points(pg, new THREE.PointsMaterial({ map: this.glow, color: new THREE.Color(LAMP).multiplyScalar(0.9), size: 4.2, blending: THREE.AdditiveBlending, transparent: true, depthWrite: false })));
    const [lamp, bridge, mosque, ferry] = await Promise.all(['prop_promenade_lamp', 'landmark_bridge_v2_lod1', 'landmark_mosque_v2_lod1', 'ferry_lod0'].map(get));
    for (const { g, m } of flat(lamp)) this.chunked(g, /Lamp/.test(m.name) ? new THREE.MeshBasicMaterial({ color: 0xffd9a0 }) : m, place, 230, 180); // past 230 m only the glow sprite is left
    // Bridge: crosses the strait ahead of the coast road, red night lighting
    const lit = (name: string): THREE.Material => /Lamp/.test(name) ? new THREE.MeshBasicMaterial({ color: 0xffe2b8 }) : /Steel/.test(name) ? new THREE.MeshStandardMaterial({ color: 0x5a2626, emissive: 0x6a0c06, emissiveIntensity: 0.32, roughness: 0.55, metalness: 0.4 }) : /Cable/.test(name) ? new THREE.MeshBasicMaterial({ color: 0xa8302a }) : new THREE.MeshStandardMaterial({ color: 0x35302f, emissive: 0x2a0806, roughness: 0.9 });
    merged(flat(bridge), n => /Lamp/.test(n) ? 'Lamp' : /Steel/.test(n) ? 'Steel' : /Cable/.test(n) ? 'Cable' : 'Deck', lit, e => { e.position.set(-505, 0, -780); e.rotation.y = 0.12; /* 220 m further south than before: the east tower stood beside the last bend and filled the sky as a red slab */ });
    const warm = (name: string): THREE.Material => /Lamp|Glass/.test(name) ? new THREE.MeshBasicMaterial({ color: 0xffc070 }) : new THREE.MeshStandardMaterial({ color: /Dome/.test(name) ? 0x6f7680 : 0xb9ab92, emissive: /Dome/.test(name) ? 0x141822 : 0x5c3f1e, emissiveIntensity: 0.8, roughness: 0.85 });
    const mp = t.at(560, -H - 34); merged(flat(mosque), n => /Lamp|Glass/.test(n) ? 'Lamp' : /Dome/.test(n) ? 'Dome' : 'Stone', warm, e => { e.position.set(mp.x, -0.2, mp.z); e.rotation.y = 0.9; });
    const pier = new THREE.Mesh(new THREE.BoxGeometry(52, 2.6, 46), new THREE.MeshStandardMaterial({ color: 0x4a4540, roughness: 0.9 })); pier.position.set(mp.x, -1.2, mp.z); pier.rotation.y = 0.9; this.add(pier);
    for (const [x, z, r] of [[-120, 40, 0.4], [-260, -240, 2.2]]) for (const { g, m } of flat(ferry)) { const e = new THREE.Mesh(g, /glass/.test(m.name) ? new THREE.MeshBasicMaterial({ color: 0xffc880 }) : new THREE.MeshStandardMaterial({ color: 0xb8bcc2, emissive: 0x33302a, vertexColors: !!g.getAttribute('color') })); e.position.set(x, -1.7, z); e.rotation.y = r; this.add(e); }
  }
}

/** Mirror camera below the road plane; writes a small image the wet materials read. */
export class Mirror {
  readonly target: THREE.WebGLRenderTarget; private readonly cam = new THREE.PerspectiveCamera(); private readonly clip = new THREE.Plane(new THREE.Vector3(0, 1, 0), -0.02);
  constructor(size: number) { this.target = new THREE.WebGLRenderTarget(size, Math.round(size * 0.56), { type: THREE.HalfFloatType }); }
  render(r: THREE.WebGLRenderer, scene: THREE.Scene, cam: THREE.PerspectiveCamera, w: World, hide: THREE.Object3D[]): void {
    const c = this.cam, d = new THREE.Vector3(0, 0, -1).applyQuaternion(cam.quaternion), up = new THREE.Vector3(0, 1, 0).applyQuaternion(cam.quaternion);
    c.position.set(cam.position.x, -cam.position.y, cam.position.z); c.up.set(up.x, -up.y, up.z); c.lookAt(c.position.x + d.x, c.position.y - d.y, c.position.z + d.z); c.projectionMatrix.copy(cam.projectionMatrix); c.projectionMatrixInverse.copy(cam.projectionMatrixInverse); c.updateMatrixWorld();
    w.reflect.mat.value.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1).multiply(c.projectionMatrix).multiply(c.matrixWorldInverse);
    const was = [...w.wet, ...hide].map(o => [o, o.visible] as const); for (const [o] of was) o.visible = false;
    const tm = r.toneMapping, cl = r.clippingPlanes; r.toneMapping = THREE.NoToneMapping; r.clippingPlanes = [this.clip]; w.reflect.tex.value = null;
    r.setRenderTarget(this.target); r.clear(); r.render(scene, c); r.setRenderTarget(null); r.toneMapping = tm; r.clippingPlanes = cl; w.reflect.tex.value = this.target.texture; for (const [o, v] of was) o.visible = v;
  }
}
