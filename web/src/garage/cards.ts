/** Pictures on the collection strip, rendered once from the real models in the hall's own light. */
import * as THREE from 'three';
import { Car, loadCar, prepare } from '../car/car';
import { FLEET, READY, type CarId } from '../car/fleet';
import { r } from '../ctx';
const W = 440, H = 190;
const film = (x: number): number => Math.round(255 * Math.pow(Math.min(1, Math.max(0, (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14))), 1 / 2.2));
const shoot = (o: THREE.Object3D, env: THREE.Texture, eye: [number, number, number], at: [number, number, number], fov: number, light = 1): string => {
  const s = new THREE.Scene(), c = new THREE.PerspectiveCamera(fov, W / H, 0.1, 50), t = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, samples: 4 }), was = r.getRenderTarget(), px = new Uint16Array(W * H * 4); s.add(o); s.environment = env; s.environmentIntensity = light; s.background = new THREE.Color(0x050506); c.position.set(...eye); c.lookAt(...at);
  r.setRenderTarget(t); r.clear(); r.render(s, c); r.readRenderTargetPixels(t, 0, 0, W, H, px); r.setRenderTarget(was); t.dispose();
  const cv = document.createElement('canvas'); cv.width = W; cv.height = H; const x = cv.getContext('2d')!, im = x.createImageData(W, H), h = THREE.DataUtils.fromHalfFloat; for (let y = 0; y < H; y++) for (let i = 0; i < W; i++) { const a = ((H - 1 - y) * W + i) * 4, b = (y * W + i) * 4; for (let k = 0; k < 3; k++) im.data[b + k] = film(h(px[a + k])); im.data[b + 3] = 255; } x.putImageData(im, 0, 0); return cv.toDataURL('image/webp', 0.88);
};
/** Close on the left headlight, as a photographer would frame a new car. */
export const carCard = async (id: CarId, env: THREE.Texture): Promise<string> => { const model = await loadCar(id, 'far'); await prepare(model, id); const c = new Car(model, { id }), L = FLEET[id].dim.length / 2; c.setWheels(0, 0.25); const u = shoot(c, env, [-2.9, 0.8, -L - 2.3], [-0.52, 0.5, -L + 0.62], 15.5, 1.5); c.dispose(); return u; };
/** The next car stays under its cover: cloth let down over a finished car's outline, so nothing about it is given away. */
export const coverCard = async (env: THREE.Texture): Promise<string> => {
  const far = new Car(await loadCar(READY()[0].id, 'far'), { join: false }), nx = 60, nz = 120, X = 1.5, Z = 3, h = new Float32Array((nx + 1) * (nz + 1)), v = new THREE.Vector3(); far.updateMatrixWorld(true);
  far.traverse(o => { const m = o as THREE.Mesh; if (!m.isMesh) return; const p = m.geometry.getAttribute('position'); for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i).applyMatrix4(m.matrixWorld); const a = Math.round(((v.x + X) / (2 * X)) * nx), b = Math.round(((v.z + Z) / (2 * Z)) * nz); if (a > 0 && b > 0 && a < nx && b < nz) h[b * (nx + 1) + a] = Math.max(h[b * (nx + 1) + a], v.y + 0.03); } });
  const lo = h.slice(); for (let k = 0; k < 260; k++) for (let b = 1; b < nz; b++) for (let a = 1; a < nx; a++) { const i = b * (nx + 1) + a; h[i] = Math.max(lo[i], (h[i - 1] + h[i + 1] + h[i - nx - 1] + h[i + nx + 1]) / 4 - 0.0012); }
  const g = new THREE.PlaneGeometry(2 * X, 2 * Z, nx, nz).rotateX(-Math.PI / 2), p = g.getAttribute('position'); for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i), y = h[Math.round(((z + Z) / (2 * Z)) * nz) * (nx + 1) + Math.round(((x + X) / (2 * X)) * nx)], fold = Math.sin(z * 13 + Math.sin(z * 3.7) * 2.5 + x * 11) * Math.exp(-(((y - 0.35) / 0.3) ** 2)) * 0.035; p.setXYZ(i, x + Math.sign(x) * fold, y + 0.012 * Math.sin(x * 7 + z * 4), z); } g.computeVertexNormals();
  return shoot(new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: 0x5a4632, roughness: 0.72, side: THREE.DoubleSide })), env, [-7.2, 0.95, -4.4], [0, 0.42, 0], 24, 1.5);
};
