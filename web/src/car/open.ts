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
  leather?: 'hide' | 'seat';
  driver?: boolean; // sits at the wheel, in a helmet the colour of the car
  /** A low windscreen standing round the front of the opening: half outline (s, z) of its foot, its height and how far the top leans back. */
  screen?: { foot: P2[]; height: number; lean: number; frame?: Mat };
}

/** The driver of a closed car, placed by its steering wheel (s, y, z): helmet in the car's colour, shoulders under a harness, arms out to
 * two gloved hands on the rim, a seat back behind. Drawn in bright enough stuff to be made out through the glass. */
export function driver({ put, w, q }: Kit, s: number, y: number, z: number): void {
  const hero = q === 'hero';
  const ball = (m: Mat, c: V3, rs: number, ry: number, rz: number, seg = hero ? 18 : 9): void => { const g = new THREE.SphereGeometry(1, seg, Math.ceil(seg * 0.7)); g.scale(rz, ry, rs); const at = w(c); g.translate(at.x, at.y, at.z); put(m, g, false); };
  const rod = (m: Mat, path: V3[], r: number): void => put(m, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(path.map(w)), hero ? 12 : 4, r, hero ? 8 : 5, false), false);
  const head: V3 = [s + 0.52, y + 0.19, z];
  ball('paint', head, 0.12, 0.11, 0.108);
  { const v = new THREE.SphereGeometry(1, hero ? 24 : 10, hero ? 5 : 2, Math.PI * 1.5 - 1.15, 2.3, 1.22, 0.55), at = w(head); v.scale(0.11, 0.113, 0.123); v.translate(at.x, at.y, at.z); put('gloss', v, false); }
  ball('cabin', [s + 0.55, y - 0.04, z], 0.1, 0.1, 0.23); ball('cabin', [s + 0.58, y - 0.18, z], 0.1, 0.2, 0.16);
  for (const d of [-1, 1]) {
    rod('seat', [[s + 0.45, y - 0.12, z + d * 0.07], [s + 0.5, y + 0.055, z + d * 0.1], [s + 0.62, y + 0.01, z + d * 0.09]], 0.017); // harness over the shoulder
    rod('cabin', [[s + 0.52, y - 0.02, z + d * 0.2], [s + 0.3, y - 0.1, z + d * 0.23], [s + 0.04, y + 0.06, z + d * 0.16]], 0.042);
    ball('hide', [s + 0.015, y + 0.07, z + d * 0.155], 0.045, 0.04, 0.035, hero ? 10 : 6);
  }
  ball('seat', [s + 0.71, y - 0.03, z], 0.055, 0.23, 0.19); // the seat's back and head rest, behind the shoulders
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
  const leather = o.leather ?? (lip === 'seat' ? 'seat' : 'hide'), h = o.floor - 0.42;
  seats(k, o.seat, sz, leather, h);
  const rod = (m: Mat, path: V3[], r: number): void => { put(m, tube(path, r), false); };
  for (const z of [sz, -sz]) { // a four-point harness on each seat, and its buckle
    for (const d of [-0.07, 0.07]) rod('trim', [[o.seat - 0.02, h + 1.08, z + d], [o.seat - 0.085, h + 0.92, z + d], [o.seat - 0.12, h + 0.6, z + d * 0.35]], 0.013);
    rod('chrome', [[o.seat - 0.14, h + 0.6, z - 0.035], [o.seat - 0.14, h + 0.6, z + 0.035]], 0.016);
  }
  if (o.screen) {
    const foot = curve(o.screen.foot), N = hero ? 28 : q === 'race' ? 14 : 8, { height, lean } = o.screen;
    const low = Array.from({ length: N + 1 }, (_, i): V3 => { const [s, z] = foot[Math.round((i / N) * (foot.length - 1))]; return [s, proj.find('top', s, z, p => p[1] > o.floor + 0.14).p[1] - 0.008, z]; });
    const high = low.map(([s, y, z], i): V3 => { const k_ = 1 - Math.pow(i / N, 4) * 0.85; return [s + lean * k_, y + height * k_, z * 0.97]; });
    const pos: number[] = [], idx: number[] = [];
    low.forEach((p, i) => { pos.push(...w(p).toArray(), ...w(high[i]).toArray()); if (i) { const j = i * 2; idx.push(j - 2, j - 1, j, j, j - 1, j + 1); } });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); put('glass', g);
    put(o.screen.frame ?? 'chrome', tube(high, 0.008));
    put(o.screen.frame ?? 'chrome', tube(low.map(([s, y, z]): V3 => [s, y + 0.012, z]), 0.01));
    put(o.screen.frame ?? 'chrome', tube([low[N], high[N]], 0.009));
  }
  // dashboard across the front of the opening, and the wheel before the driver
  const front = rim[0], s0 = front[0], top = front[1] - 0.035, wide = Math.max(...rim.filter(p => p[0] < s0 + 0.3).map(p => p[2])) - 0.05;
  put('cabin', plate([[s0 - 0.03, top], [s0 + 0.17, top - 0.02], [s0 + 0.22, top - 0.09], [s0 + 0.12, top - 0.17], [s0 - 0.03, top - 0.17]], 'side', -wide, wide * 2, 0.008), false);
  const ws = s0 + 0.34, wy = top - 0.04, sw = new THREE.TorusGeometry(0.17, 0.015, hero ? 10 : 5, hero ? 40 : 14);
  sw.rotateX(-0.35); sw.translate(-sz, wy, ws - mid); put('trim', sw, false);
  put('trim', tube([[s0 + 0.14, top - 0.09, -sz], [ws, wy, -sz]], 0.022), false);
  if (o.driver) { // seen from behind all race: helmet, shoulders, back and both arms to the rim of the wheel
    const s = o.seat - 0.14, y = o.floor + 0.07, z = -sz, blob = (m: Mat, c: V3, r: [number, number, number]): void => {
      const g = new THREE.SphereGeometry(1, hero ? 24 : 12, hero ? 16 : 8), at = w(c); g.scale(r[2], r[1], r[0]); g.translate(at.x, at.y, at.z); put(m, g, false);
    };
    blob('cabin', [s, y + 0.34, z], [0.1, 0.26, 0.16]); blob('cabin', [s - 0.01, y + 0.52, z], [0.105, 0.095, 0.235]);
    for (const d of [-0.09, 0.09]) rod('seat', [[s + 0.09, y + 0.53, z + d], [s - 0.01, y + 0.625, z + d], [s - 0.11, y + 0.52, z + d * 0.8]], 0.016); // the harness over the shoulders
    blob('paint', [s - 0.04, y + 0.695, z], [0.119, 0.11, 0.104]); { // the visor, a band round the face, and a stripe over the crown
      const v = new THREE.SphereGeometry(1, hero ? 24 : 10, 6, Math.PI * 1.5 - 1.15, 2.3, 1.22, 0.6), at = w([s - 0.04, y + 0.695, z]);
      v.scale(0.1066, 0.1127, 0.1226); v.translate(at.x, at.y, at.z); put('gloss', v, false);
      rod('trim', [-0.55, 0, 0.6, 1.2, 1.8, 2.3].map((t): V3 => [s - 0.04 - 0.12 * Math.cos(t + 0.55), y + 0.695 + 0.111 * Math.sin(t + 0.55), z]), 0.011);
    }
    blob('cabin', [s - 0.03, y + 0.6, z], [0.055, 0.06, 0.055]);
    for (const d of [-1, 1]) {
      rod('cabin', [[s - 0.02, y + 0.53, z + d * 0.18], [(s + ws) / 2, (y + 0.4 + wy) / 2 - 0.05, z + d * 0.23], [ws + 0.02, wy + 0.02, z + d * 0.15]], 0.045);
      blob('trim', [ws + 0.01, wy + 0.025, z + d * 0.15], [0.035, 0.035, 0.035]);
    }
  }
  for (const a of [-1.2, 1.2, Math.PI]) put('chrome', tube([[ws, wy, -sz], [ws - 0.06 * Math.cos(a), wy + 0.16 * Math.cos(a), -sz + 0.16 * Math.sin(a)]], 0.007), false);
}
