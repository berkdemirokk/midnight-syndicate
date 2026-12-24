/** Builds the car meshes offline and writes public/cars/*.bin. Run: npx tsx tools/bake.ts [car id ...] */
import { mkdirSync, writeFileSync } from 'node:fs';
import type { BufferGeometry } from 'three';
import { mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { buildBody } from '../src/car/build';
import type { CarDesign, Quality } from '../src/car/design';
import { FLEET } from '../src/car/fleet';
import { SCALE, type PartHead } from '../src/car/model';
mkdirSync('public/cars', { recursive: true });
const ids = process.argv.slice(2).length ? process.argv.slice(2) : Object.values(FLEET).filter(c => c.ready).map(c => c.id);
for (const id of ids) {
const { design } = (await import(`../src/car/${id}.ts`)) as { design: CarDesign }, DIM = design.dim;
for (const q of ['hero', 'race', 'far'] as Quality[]) {
  const parts: [string, BufferGeometry][] = [...buildBody(design, q)];
  for (const [n, wd] of [['front', DIM.tyreWF], ['rear', DIM.tyreWR]] as const) for (const [k, g] of Object.entries(design.wheel(DIM.wheelR, wd, q === 'hero'))) parts.push([`${n}.${k}`, g as BufferGeometry]);
  const head: PartHead[] = [], chunks: Buffer[] = []; let at = 0, body = 0, wheels = 0; const by: Record<string, number> = {};
  for (const [name, raw] of parts) {
    for (const k of Object.keys(raw.attributes)) if (!['position', 'normal', 'uv'].includes(k)) raw.deleteAttribute(k);
    const g = mergeVertices(raw, 1e-5), p = g.getAttribute('position'), n = g.getAttribute('normal'), uv = g.getAttribute('uv'), src = g.getIndex()!, V = p.count;
    const pos = new Int16Array(V * 4), fine = design.fineNormals && !name.includes('.'), nr = fine ? new Int16Array(V * 4) : new Int8Array(V * 4), full = fine ? 32767 : 127, t = new Float32Array(V * 2), ix: number[] = [];
    for (let i = 0; i < V; i++) { const c = [p.getX(i), p.getY(i), p.getZ(i)], m = [n.getX(i), n.getY(i), n.getZ(i)]; for (let k = 0; k < 3; k++) { if (Math.abs(c[k]) > SCALE) throw new Error(name); pos[i * 4 + k] = Math.round((c[k] / SCALE) * 32767); nr[i * 4 + k] = Math.round(m[k] * full); } t[i * 2] = uv.getX(i); t[i * 2 + 1] = uv.getY(i); }
    const same = (a: number, b: number) => pos[a * 4] === pos[b * 4] && pos[a * 4 + 1] === pos[b * 4 + 1] && pos[a * 4 + 2] === pos[b * 4 + 2];
    for (let i = 0; i < src.count; i += 3) { const a = src.getX(i), b = src.getX(i + 1), c = src.getX(i + 2); if (!same(a, b) && !same(b, c) && !same(a, c)) ix.push(a, b, c); }
    const bufs = [pos, nr, t, new Uint32Array(ix)].map(a => Buffer.from(a.buffer)); chunks.push(...bufs);
    head.push({ name, verts: V, idx: ix.length, at, ...(fine ? { n16: 1 as const } : {}) }); at += bufs.reduce((s, b) => s + b.length, 0);
    if (name.includes('.')) wheels += (ix.length / 3) * 2; else { body += ix.length / 3; by[name] = ix.length / 3; }
  }
  let h = Buffer.from(JSON.stringify(head)); const len = Buffer.alloc(4); len.writeUInt32LE(h.length); h = Buffer.concat([h, Buffer.alloc((4 - (h.length % 4)) % 4, 32)]);
  const out = Buffer.concat([len, h, ...chunks]); writeFileSync(`public/cars/${design.id}_${q}.bin`, out);
  console.log(design.id, q, 'body', body, 'wheels', wheels, 'kB', Math.round(out.length / 1024), JSON.stringify(by));
}
}
