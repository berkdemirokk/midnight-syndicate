// Bakes the parked cars in public/models from the repository's traffic models (CC BY 4.0, vinish.dev). Their lod2 has holes in the paint,
// so the paint comes from lod1, collapsed; glass, trim and lamps stay lod2's.
// Run from web/: node tools/traffic_bake.mjs
import { execFileSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { MeshoptSimplifier as S } from 'three/examples/jsm/libs/meshopt_simplifier.module.js';

const PAINT = 2000;
const TYPE = { 5126: Float32Array, 5123: Uint16Array, 5125: Uint32Array, 5121: Uint8Array }, SIZE = { SCALAR: 1, VEC3: 3, VEC4: 4 };
/** Area of the triangle starting at index i, m². */
const area = (p, x, i) => { const [a, b, c] = [x[i], x[i + 1], x[i + 2]].map(k => p.subarray(k * 3, k * 3 + 3)), u = [0, 1, 2].map(j => b[j] - a[j]), w = [0, 1, 2].map(j => c[j] - a[j]); return Math.hypot(u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]) / 2; };
await S.ready;
for (const f of ['cab', 'van', 'panel_van']) {
  const open = lod => { const b = execFileSync('git', ['show', `HEAD:game/assets/vehicles/traffic_${f}/traffic_${f}_lod${lod}.glb`], { maxBuffer: 1e8 }), len = b.readUInt32LE(12), j = JSON.parse(b.subarray(20, 20 + len)), bin = b.subarray(28 + len);
    const read = i => { const a = j.accessors[i], v = j.bufferViews[a.bufferView], n = SIZE[a.type], T = TYPE[a.componentType], step = v.byteStride ?? n * T.BYTES_PER_ELEMENT, out = new T(a.count * n); for (let k = 0; k < a.count; k++) { const o = bin.byteOffset + (v.byteOffset ?? 0) + (a.byteOffset ?? 0) + k * step; out.set(new T(bin.buffer.slice(o, o + n * T.BYTES_PER_ELEMENT)), k * n); } return { a: out, n, max: a.normalized ? (T === Uint16Array ? 65535 : 255) : 1 }; };
    return { j, read }; };
  const fine = open(1), rough = open(2), j = rough.j;
  const out = { asset: { version: '2.0', copyright: j.asset.copyright }, scene: 0, scenes: [{ nodes: [] }], nodes: [], meshes: [], materials: [], accessors: [], bufferViews: [], buffers: [{ byteLength: 0 }] }, chunks = []; let size = 0, total = 0;
  const add = (arr, type, componentType, extra) => { const bytes = Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength), pad = (4 - (bytes.length % 4)) % 4; out.bufferViews.push({ buffer: 0, byteOffset: size, byteLength: bytes.length }); chunks.push(bytes, Buffer.alloc(pad)); size += bytes.length + pad; return out.accessors.push({ bufferView: out.bufferViews.length - 1, componentType, type, count: arr.length / SIZE[type], ...extra }) - 1; };
  const node = n => out.scenes[0].nodes.push(out.nodes.push(n) - 1);
  const parts = [];
  for (const [src, paint] of [[fine, true], [rough, false]]) for (const n of src.j.nodes) {
    if (/^wheel_/.test(n.name)) { if (!paint) node({ name: n.name, translation: n.translation }); continue; } // only the hubs' places: the game turns its own wheels
    if (n.mesh === undefined || /^(col_|brake_|interior|exhaust)/.test(n.name)) continue;
    if (n.rotation || n.scale || n.translation || n.matrix) throw new Error(`${f}: ${n.name} has a transform`);
    for (const p of src.j.meshes[n.mesh].primitives) { const name = src.j.materials[p.material].name;
      // lod2 has no head lamps and its trim is torn into black shards: both come from lod1, the trim's big faces only (they fill the slots in the paint)
      if (paint ? name === 'M_Paint' || name === 'M_LightFront' || name === 'M_Trim' : name !== 'M_Paint' && name !== 'M_Trim') parts.push({ n, p, src, paint: name === 'M_Paint', big: paint && name === 'M_Trim' }); }
  }
  for (const { n, p, src, paint, big } of parts) {
      const { read } = src, name = src.j.materials[p.material].name, pos = read(p.attributes.POSITION).a, col = p.attributes.COLOR_0 === undefined ? null : read(p.attributes.COLOR_0), all = read(p.indices).a, raw = big ? all.filter((_, i) => area(pos, all, i - (i % 3)) > 0.002) : all;
      let map = new Map(), P = [], N = [], C = [], I = [];
      const corner = (k, n, key) => { let v = map.get(key); if (v === undefined) { map.set(key, (v = map.size)); P.push(...pos.subarray(k * 3, k * 3 + 3)); N.push(...n); for (let c = 0; c < 4; c++) C.push(col && c < col.n ? Math.round((col.a[k * col.n + c] / col.max) * 255) : 255); } I.push(v); };
      if (!paint) { const nrm = read(p.attributes.NORMAL).a; for (const k of raw) corner(k, nrm.subarray(k * 3, k * 3 + 3), k); }
      else {
        // Flat shading splits every corner, which pins the simplifier: weld by place, collapse, then give the edges their creases back
        const at = new Map(), ix = new Uint32Array(raw.length); for (let i = 0; i < raw.length; i++) { const k = raw[i], key = [0, 1, 2].map(a => Math.round(pos[k * 3 + a] * 1000)).join(); if (!at.has(key)) at.set(key, k); ix[i] = at.get(key); }
        const [small] = S.simplify(ix, pos, 3, PAINT * 3, 0.004, []);
        const face = [], around = new Map(); for (let i = 0; i < small.length; i += 3) { const [a, b, c] = [0, 1, 2].map(k => [0, 1, 2].map(x => pos[small[i + k] * 3 + x])), u = b.map((v, x) => v - a[x]), w = c.map((v, x) => v - a[x]), n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], l = Math.hypot(...n) || 1; face.push({ area: n, unit: n.map(v => v / l) }); for (let k = 0; k < 3; k++) (around.get(small[i + k]) ?? around.set(small[i + k], []).get(small[i + k])).push(i / 3); }
        for (let i = 0; i < small.length; i++) { const k = small[i], own = face[Math.floor(i / 3)].unit, sum = [0, 0, 0]; for (const t of around.get(k)) if (face[t].unit[0] * own[0] + face[t].unit[1] * own[1] + face[t].unit[2] * own[2] > 0.75) for (let x = 0; x < 3; x++) sum[x] += face[t].area[x];
          const l = Math.hypot(...sum) || 1, n = sum.map(v => v / l); corner(k, n, `${k},${n.map(v => Math.round(v * 50)).join()}`); }
      }
      const min = [0, 1, 2].map(a => Math.min(...P.filter((_, i) => i % 3 === a))), max = [0, 1, 2].map(a => Math.max(...P.filter((_, i) => i % 3 === a)));
      let m = out.materials.findIndex(x => x.name === name); if (m < 0) m = out.materials.push({ name, doubleSided: true }) - 1;
      node({ name: `${n.name}_${name}`, mesh: out.meshes.push({ primitives: [{ material: m, indices: add(new Uint16Array(I), 'SCALAR', 5123), attributes: { POSITION: add(new Float32Array(P), 'VEC3', 5126, { min, max }), NORMAL: add(new Float32Array(N), 'VEC3', 5126), COLOR_0: add(new Uint8Array(C), 'VEC4', 5121, { normalized: true }) } }] }) - 1 });
      total += I.length / 3; console.log(f, name, raw.length / 3, '->', I.length / 3);
  }
  out.buffers[0].byteLength = size;
  let text = JSON.stringify(out); text += ' '.repeat((4 - (text.length % 4)) % 4);
  const head = (length, type) => { const h = Buffer.alloc(8); h.writeUInt32LE(length, 0); h.write(type, 4, 'latin1'); return h; }, magic = Buffer.alloc(12); magic.write('glTF'); magic.writeUInt32LE(2, 4); magic.writeUInt32LE(28 + text.length + size, 8);
  writeFileSync(`public/models/traffic_${f}.glb`, Buffer.concat([magic, head(text.length, 'JSON'), Buffer.from(text), head(size, 'BIN\0'), ...chunks])); console.log(f, total, 'triangles');
}
