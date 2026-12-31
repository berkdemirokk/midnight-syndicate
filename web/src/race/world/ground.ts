/** The flat ground the hills do not cover: inland one sheet under everything; by a strait the two lands out past the hills' grid; by the sea
 *  the land side of the shore. Kept apart from road.ts so a test can build it without a page. */
import * as THREE from 'three';
import { H, type Layout } from './kit';
import { CELL, MARGIN, inside, straitLands } from './hills';

export const land = (lay: Layout): THREE.BufferGeometry => {
  if (!lay.sea) return new THREE.PlaneGeometry(2400, 2400).rotateX(Math.PI / 2).translate(0, -0.06, 0); // inland: ground everywhere
  if (lay.place.strait) { // a land on each side of the water, out past the hills' grid: inside it the hills draw the ground themselves
    const t = lay.t, lands = straitLands(t), x0 = Math.min(...t.x) - MARGIN + 2 * CELL, x1 = Math.max(...t.x) + MARGIN - 2 * CELL, z0 = Math.min(...t.z) - MARGIN + 2 * CELL, z1 = Math.max(...t.z) + MARGIN - 2 * CELL, S = 40, p: number[] = [];
    for (let z = -2600; z < 2600; z += S) for (let x = -2900; x < 2300; x += S) { const cx = x + S / 2, cz = z + S / 2; if ((cx > x0 && cx < x1 && cz > z0 && cz < z1) || !lands.some(l => inside(l, cx, cz))) continue; p.push(x, -0.06, z, x, -0.06, z + S, x + S, -0.06, z, x + S, -0.06, z, x, -0.06, z + S, x + S, -0.06, z + S); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.computeVertexNormals(); return g; }
  const t = lay.t, quay = -H - lay.walk, SEA_TO = lay.sea, sh = new THREE.Shape(), a = t.at(-40, quay); sh.moveTo(a.x, a.z + 700); for (let s = -40; s <= SEA_TO; s += 8) { const p = t.at(s, quay); sh.lineTo(p.x, p.z); } const e = t.at(SEA_TO, quay); sh.lineTo(e.x + 60, e.z - 500); sh.lineTo(900, e.z - 500); sh.lineTo(900, a.z + 700);
  return new THREE.ShapeGeometry(sh).rotateX(Math.PI / 2).translate(0, -0.06, 0);
};
/** Whether the world lays that ground over the land's rises (World.lift). Not by the sea: its shore polygon has edges hundreds of metres long
 *  that the drape does not halve, and one raised far corner tilted a whole triangle up over Osaka's road (Dec 31). The hills draw every rise there. */
export const landDraped = (lay: Layout): boolean => !lay.sea || !!lay.place.strait;
