/**
 * Where a car's lamps glow and its exhaust burns, read from the baked model's own parts so that every car in the fleet
 * brings its own: lamp glows are shaped to the outer half of the 'tail' and 'lens' (or 'drl') parts, jets in the chrome tips at the back.
 */
import * as THREE from 'three';

/** tail and head: x is the half spacing of the pair; tailR and headR: half width and half height of one lamp. pipes: one point per jet. Car space, -Z forward. */
export interface Fittings { tail: THREE.Vector3; head: THREE.Vector3; tailR: THREE.Vector2; headR: THREE.Vector2; pipes: THREE.Vector3[]; }
type Parts = Map<string, THREE.BufferGeometry>;
type Lamp = { at: THREE.Vector3; r: THREE.Vector2 };

/** The outer half of a mirrored lamp part: middle, size and face (dir +1 rear, -1 front). */
const pair = (g: THREE.BufferGeometry | undefined, dir: 1 | -1): Lamp | null => {
  if (!g) return null; const p = g.getAttribute('position'); let wide = 0;
  for (let i = 0; i < p.count; i++) wide = Math.max(wide, Math.abs(p.getX(i)));
  const box = new THREE.Box3(), v = new THREE.Vector3(); let y = 0, n = 0;
  for (let i = 0; i < p.count; i++) if (Math.abs(p.getX(i)) > wide * 0.55) { box.expandByPoint(v.set(Math.abs(p.getX(i)), p.getY(i), p.getZ(i) * dir)); y += p.getY(i); n++; }
  return { at: new THREE.Vector3((box.min.x + box.max.x) / 2, y / n, (box.max.z + 0.02) * dir), r: new THREE.Vector2((box.max.x - box.min.x) / 2, (box.max.y - box.min.y) / 2) };
};

/** Chrome low down at the back, grouped into tips. A wide single outlet takes two jets side by side. */
const tips = (g: THREE.BufferGeometry | undefined, rear: number): THREE.Vector3[] => {
  if (!g) return []; const p = g.getAttribute('position'), CELL = 0.035, cells = new Map<string, number[]>();
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i); if (z < rear - 0.45 || y > 0.62 || y < 0.12) continue; const k = `${Math.round(x / CELL)},${Math.round(y / CELL)}`; let l = cells.get(k); if (!l) cells.set(k, (l = [])); l.push(x, y, z); }
  const out: { at: THREE.Vector3; w: number; h: number }[] = [];
  while (cells.size) { // flood touching cells into one tip
    const todo = [cells.keys().next().value!], box = new THREE.Box3(), v = new THREE.Vector3();
    while (todo.length) {
      const k = todo.pop()!, l = cells.get(k); if (!l) continue; cells.delete(k); for (let i = 0; i < l.length; i += 3) box.expandByPoint(v.set(l[i], l[i + 1], l[i + 2]));
      const [a, b] = k.split(',').map(Number); for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) todo.push(`${a + i},${b + j}`);
    }
    const w = box.max.x - box.min.x, h = box.max.y - box.min.y; if (w < 0.04 || h < 0.03) continue;
    out.push({ at: box.getCenter(new THREE.Vector3()).setZ(box.max.z), w, h });
  }
  out.sort((a, b) => b.w * b.h - a.w * a.h);
  if (out.length === 1 && out[0].w > out[0].h * 1.8) { const o = out[0]; return [-1, 1].map(s => o.at.clone().setX(o.at.x + s * o.w * 0.28)); }
  return out.slice(0, 4).map(o => o.at);
};

export const fittings = (body: Parts, dim: { length: number; axleF: number; axleR: number }): Fittings => {
  const mid = (dim.axleF + dim.axleR) / 2, rear = dim.length - mid;
  const pipes = tips(body.get('chrome'), rear); if (!pipes.length) pipes.push(new THREE.Vector3(-0.3, 0.3, rear - 0.16), new THREE.Vector3(0.3, 0.3, rear - 0.16)); // a car with no bright tips still needs its jets
  const tail = pair(body.get('tail'), 1) ?? { at: new THREE.Vector3(0.65, 0.75, rear - 0.2), r: new THREE.Vector2(0.15, 0.04) }, head = pair(body.get('lens') ?? body.get('drl'), -1) ?? { at: new THREE.Vector3(0.6, 0.62, 0.3 - mid), r: new THREE.Vector2(0.1, 0.05) };
  return { tail: tail.at, head: head.at, tailR: tail.r, headR: head.r, pipes };
};
