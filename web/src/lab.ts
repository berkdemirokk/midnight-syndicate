/** Model review page: fixed cameras that match the design sheet, used by tools/shots.mjs. ?car=<id>&cam=side|front|rear|fq|rq */
import * as THREE from 'three';
import { Car, loadCar } from './car/car';
import type { CarId } from './car/fleet';
import { studioEnv } from './studio';
const q = new URLSearchParams(location.search), cam = q.get('cam') ?? 'fq';
const none = q.get('bg') === 'none', r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, alpha: none }); r.setPixelRatio(devicePixelRatio); r.setSize(innerWidth, innerHeight); // bg=none: a cut-out car on a clear page, for the app icons
r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1; document.body.style.margin = '0'; document.body.append(r.domElement);
const sc = new THREE.Scene(); sc.background = none ? null : new THREE.Color(q.get('bg') === 'dark' ? 0x14161b : 0xf4f4f4); sc.environment = studioEnv(r, q.get('bg') !== 'dark' && !none);
const id = (q.get('car') ?? 'kagero') as CarId;
const t0 = performance.now(), ql = (q.get('q') ?? 'hero') as 'hero', car = new Car(await loadCar(id, ql), { id, paint: q.has('paint') ? '#' + q.get('paint') : undefined }); const ms = performance.now() - t0; sc.add(car);
(window as unknown as { __car: Car }).__car = car; if (q.has("look")) car.dress(JSON.parse(q.get("look")!)); // ?look={"kit":3}: a look to review
if (q.get('clay')) car.traverse(o => { const m = o as THREE.Mesh; if (m.isMesh && m.name === 'paint') m.material = new THREE.MeshNormalMaterial({ side: THREE.DoubleSide }); });
const a = innerWidth / innerHeight, asp = (h: number, x: number, y: number, z: number, ty = 0.66): THREE.Camera => { const c = new THREE.OrthographicCamera((-h * a) / 2, (h * a) / 2, h / 2, -h / 2, 0.1, 60); c.position.set(x, y, z); c.lookAt(0, ty, 0); return c; };
const persp = (x: number, y: number, z: number, f = 24): THREE.Camera => { const c = new THREE.PerspectiveCamera(f, a, 0.1, 80); c.position.set(x, y, z); c.lookAt(0, 0.58, 0); return c; };
const cams: Record<string, () => THREE.Camera> = {
  side: () => asp(1.62, -20, 0.66, 0), front: () => asp(1.62, 0, 0.66, -20), rear: () => asp(1.62, 0, 0.66, 20), top: () => asp(2.6, 0, 20, 0.001),
  fq: () => persp(-4.6, 1.35, -7.6, 21), rq: () => persp(-4.6, 1.5, 7.6, 21), low: () => persp(-4, 0.75, -6.4, 32), nose: () => persp(-1.6, 1.0, -5.2, 26), tail: () => persp(1.4, 1.5, 6, 26), wheel: () => { const c = new THREE.PerspectiveCamera(20, a, 0.1, 50); c.position.set(-4, 0.7, -2.6); c.lookAt(-0.9, 0.42, -1.3); return c; },
};
const num = (k: string): number[] | undefined => q.get(k)?.split(',').map(Number);
// Any camera for close checks: lab.html?cam=at&eye=x,y,z&at=x,y,z&fov=20
cams.at = () => { const e = num('eye') ?? [0, 1, 6], t = num('at') ?? [0, 0.5, 0], c = new THREE.PerspectiveCamera(Number(q.get('fov') ?? 20), a, 0.05, 80); c.position.set(e[0], e[1], e[2]); c.lookAt(t[0], t[1], t[2]); return c; };
const c = cams[cam]();
const sun = new THREE.DirectionalLight(0xffffff, 1.4); sun.position.set(-4, 8, -3); sc.add(sun);
const g = new THREE.Mesh(new THREE.CircleGeometry(30, 48), new THREE.MeshStandardMaterial({ color: q.get('bg') === 'dark' ? 0x1a1c21 : 0xe8e8e8, roughness: 0.6 })); g.rotation.x = -Math.PI / 2; if (!['side', 'front', 'rear'].includes(cam) && !none) sc.add(g);
r.render(sc, c); (window as unknown as { __ready: unknown }).__ready = { ms, tris: car.triangles(), calls: r.info.render.calls };
