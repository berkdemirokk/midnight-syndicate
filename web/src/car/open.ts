/**
 * Open cars. A design with `open` has its cockpit cut out of the top of the body, at every detail level: a padded rolled edge round the
 * opening, door tops and trim down to a floor, two seats, a dashboard and a steering wheel. A design's own `cabin` replaces nothing here:
 * it is drawn as well (hero and race only), for what that one car adds. Roof, side and rear glass are just regions such a design leaves out.
 */
import * as THREE from 'three';
import { Projector, type Region } from './cutter';
import type { Kit, Mat } from './design';
import { across, curve, seats } from './funke';
import { polygon, type P2 } from './field';
import type { BodySurface, V3 } from './surface';

export interface Open {
  /** Half outline of the opening seen from above, (s, z), from its front on the centre line (z = 0) to its rear on the centre line. */
  rim: P2[];
  floor: number; // height of the cockpit floor
  seat: number; // s of the seat backs
  seatZ?: number;
  lip?: Mat; // the padding round the edge, leather unless said
}

/** The hole itself. It takes only what lies well above the floor, so sills and belly stay. */
export const opening = (o: Open): Region => ({ name: 'cockpit', view: 'top', field: polygon(across(curve(o.rim), 'top')), where: p => o.floor + 0.14 - p[1], material: null, detail: 0.014, exact: true });

export function cockpit(k: Kit, o: Open, surf: BodySurface): void {
  const { put, plate, w, mid, q } = k, hero = q === 'hero', proj = new Projector(surf), lip = o.lip ?? 'hide', sz = o.seatZ ?? 0.34;
  const line = curve(o.rim), step = Math.max(1, Math.round(line.length / (hero ? 48 : q === 'race' ? 24 : 12)));
  const pts = line.filter((_, i) => i % step === 0 || i === line.length - 1);
  const rim = pts.map(([s, z]): V3 => [s, proj.find('top', s, z, p => p[1] > o.floor + 0.14).p[1], z]);
  const tube = (path: V3[], r: number): THREE.BufferGeometry => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(path.map(w), false, 'catmullrom', 0.2), (path.length - 1) * (hero ? 2 : 1), r, hero ? 10 : q === 'race' ? 6 : 4, false);
  put(lip, tube(rim.map(([s, y, z]): V3 => [s, y - 0.008, z]), 0.024));
  // the walls: a deep door top in the lip's leather, then dark trim down to the floor, both drawing in a little
  const inner = (p: V3, y: number, d: number): V3 => [p[0], y, Math.max(0, p[2] - d)];
  const strip = (m: Mat, a: (p: V3) => V3, b: (p: V3) => V3): void => {
    const pos: number[] = [], idx: number[] = [];
    rim.forEach((p, i) => { pos.push(...w(a(p)).toArray(), ...w(b(p)).toArray()); if (i) { const j = i * 2; idx.push(j - 2, j - 1, j, j, j - 1, j + 1); } });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); put(m, g);
  };
  strip(lip, p => inner(p, p[1] - 0.012, 0.006), p => inner(p, p[1] - 0.11, 0.035));
  strip('cabin', p => inner(p, p[1] - 0.11, 0.035), p => inner(p, o.floor, 0.06));
  put('cabin', plate(across(pts.map(([s, z]): P2 => [s, Math.max(0, z - 0.055)]), 'top'), 'top', o.floor - 0.02, 0.02, 0), false);
  seats(k, o.seat, sz, lip === 'seat' ? 'seat' : 'hide', o.floor - 0.42);
  // dashboard across the front of the opening, and the wheel before the driver
  const front = rim[0], s0 = front[0], top = front[1] - 0.035, wide = Math.max(...rim.filter(p => p[0] < s0 + 0.3).map(p => p[2])) - 0.05;
  put('cabin', plate([[s0 - 0.03, top], [s0 + 0.17, top - 0.02], [s0 + 0.22, top - 0.09], [s0 + 0.12, top - 0.17], [s0 - 0.03, top - 0.17]], 'side', -wide, wide * 2, 0.008), false);
  const ws = s0 + 0.34, wy = top - 0.04, sw = new THREE.TorusGeometry(0.17, 0.015, hero ? 10 : 5, hero ? 40 : 14);
  sw.rotateX(-0.35); sw.translate(-sz, wy, ws - mid); put('trim', sw, false);
  put('trim', tube([[s0 + 0.14, top - 0.09, -sz], [ws, wy, -sz]], 0.022), false);
  for (const a of [-1.2, 1.2, Math.PI]) put('chrome', tube([[ws, wy, -sz], [ws - 0.06 * Math.cos(a), wy + 0.16 * Math.cos(a), -sz + 0.16 * Math.sin(a)]], 0.007), false);
}
