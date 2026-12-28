/** Fewer draws for the same picture: parts that share a way of shading are joined into one geometry at load time.
 * Each joined part keeps its own colour, roughness, metalness, glow, grille picture and satin finish as per-vertex values, read by a material made for that.
 * The four wheels of a car become one skinned mesh per part, each wheel its own bone, so they still roll and steer one by one. */
import * as THREE from 'three';

export interface Piece {
  g: THREE.BufferGeometry;
  /** Where the part sits in the joined geometry's space; none: already there. */
  at?: THREE.Matrix4;
  bone?: number;
  /** Per-vertex shading, taken from the part's own material. */
  look?: { color: THREE.Color; rough: number; metal: number; map: number; kind: number; glow: THREE.Color };
}

/** Satin black plastic's shading of outgoingLight (see satin() in car.ts); needs vBack, the object-space z. */
export const SATIN = `float l = dot(outgoingLight, vec3(.2126, .7152, .0722)), up = (vec4(normal, 0.) * viewMatrix).y;
    outgoingLight = mix(vec3(l), outgoingLight, .25) * (.022 / (.022 + l));
    outgoingLight += vec3(.028, .031, .038) * smoothstep(.2, .55, up) * (1. - smoothstep(.75, .92, up));
    outgoingLight += vec3(.012, .001, .001) * smoothstep(.05, -.5, up) * smoothstep(1.5, 2.1, vBack); // the tail lamps' light off the road reaches only the very back
`;

const sameType = (list: THREE.BufferAttribute[]): boolean => list.every(a => a.array.constructor === list[0].array.constructor && a.itemSize === list[0].itemSize && a.normalized === list[0].normalized);
const v = new THREE.Vector3(); // scratch within one vertex only: steps of two joins may interleave

/** One geometry out of many; with bones, also the skinning attributes. Plain copies wherever no transform is needed, so the values are the same bits. */
export const join = (pieces: Piece[], skinned = false): THREE.BufferGeometry => { const it = joinSteps(pieces, skinned); for (;;) { const r = it.next(); if (r.done) return r.value; } };
/** CHUNK vertices between pauses: well under a millisecond each on a phone. */
const CHUNK = 4096;
/** `join` in small steps: it pauses every CHUNK vertices, so the work can be spread over idle time. The same values as `join`. */
export function* joinSteps(pieces: Piece[], skinned = false): Generator<void, THREE.BufferGeometry, void> {
  const n3 = new THREE.Matrix3(), out = new THREE.BufferGeometry(), counts = pieces.map(p => p.g.getAttribute('position').count), total = counts.reduce((a, b) => a + b, 0);
  const pos = new Float32Array(total * 3), uv = new Float32Array(total * 2), normals = pieces.map(p => p.g.getAttribute('normal') as THREE.BufferAttribute), moved = pieces.some(p => p.at);
  const raw = !moved && sameType(normals), N = raw ? new (normals[0].array.constructor as Float32ArrayConstructor)(total * normals[0].itemSize) : new Float32Array(total * 3), ns = raw ? normals[0].itemSize : 3;
  let o = 0, idx = 0;
  for (const p of pieces) idx += p.g.index ? p.g.index.count : p.g.getAttribute('position').count;
  const I = total < 65536 ? new Uint16Array(idx) : new Uint32Array(idx); idx = 0;
  const look = pieces.some(p => p.look), col = look ? new Float32Array(total * 3) : undefined, pbr = look ? new Float32Array(total * 4) : undefined, glow = look ? new Float32Array(total * 3) : undefined;
  const skin = skinned ? new Uint8Array(total * 4) : undefined, weight = skinned ? new Uint8Array(total * 4) : undefined;
  for (let k = 0; k < pieces.length; k++) {
    const p = pieces[k];
    const P = p.g.getAttribute('position'), Nn = normals[k], U = p.g.getAttribute('uv'), n = counts[k]; if (p.at) n3.getNormalMatrix(p.at);
    for (let i = 0; i < n; i++) {
      v.fromBufferAttribute(P, i); if (p.at) v.applyMatrix4(p.at); v.toArray(pos, (o + i) * 3);
      if (!raw) { v.fromBufferAttribute(Nn, i); if (p.at) v.applyMatrix3(n3).normalize(); v.toArray(N, (o + i) * 3); }
      if (U) { uv[(o + i) * 2] = U.getX(i); uv[(o + i) * 2 + 1] = U.getY(i); }
      if (p.look) { p.look.color.toArray(col!, (o + i) * 3); pbr!.set([p.look.rough, p.look.metal, p.look.map, p.look.kind], (o + i) * 4); p.look.glow.toArray(glow!, (o + i) * 3); }
      if (skin) { skin[(o + i) * 4] = p.bone ?? 0; weight![(o + i) * 4] = 255; }
      if (i % CHUNK === CHUNK - 1) yield;
    }
    if (raw) N.set(Nn.array.subarray(0, n * ns), o * ns);
    if (p.g.index) { const src = p.g.index.array; for (let i = 0; i < src.length; i++) I[idx + i] = src[i] + o; idx += src.length; } else { for (let i = 0; i < n; i++) I[idx + i] = o + i; idx += n; }
    o += n; yield;
  }
  yield;
  out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  out.setAttribute('normal', new THREE.BufferAttribute(N, ns, raw ? normals[0].normalized : false));
  out.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  if (look) { out.setAttribute('color', new THREE.BufferAttribute(col!, 3)); out.setAttribute('pbr', new THREE.BufferAttribute(pbr!, 4)); out.setAttribute('glow', new THREE.BufferAttribute(glow!, 3)); }
  if (skin) { out.setAttribute('skinIndex', new THREE.BufferAttribute(skin, 4)); out.setAttribute('skinWeight', new THREE.BufferAttribute(weight!, 4, true)); }
  out.setIndex(new THREE.BufferAttribute(I, 1)); out.computeBoundingBox(); out.computeBoundingSphere(); return out;
}

/** How a joined part is shaded beyond its colour and finish: plain; satin black plastic; front face only (in a two-faced draw); a tail lamp, unlit, front face only;
 * a rim in the car's own rim colour (`rim`); a lamp lens under clear lacquer, its lamp-light highlights held small as car.ts's soft() does;
 * a daytime light: separate emitters in a row, hottest seen head on; a caliper under clear lacquer, front face only; unlit, its colour as it is (black lines). Lacquer needs a `coat` material, whose value it is. */
export const KIND = { plain: 0, satin: 1, front: 2, tail: 3, rim: 4, lens: 5, caliper: 6, unlit: 7, led: 8 } as const;
/** A part's own material as per-vertex values for `joined`. */
export const lookOf = (m: THREE.MeshStandardMaterial, kind: number = KIND.plain): NonNullable<Piece['look']> =>
  ({ color: m.color.clone(), rough: m.roughness, metal: m.metalness, map: m.map ? 1 : 0, kind, glow: m.emissive.clone().multiplyScalar(m.emissiveIntensity) });

/** Standard shading with colour, roughness, metalness, glow, the grille picture and the kind (KIND) read per vertex.
 * Satin is the black plastic's shading, as car.ts's satin(); a tail lamp is drawn as car.ts's lightGuide() in `tail`, a colour shared with the car.
 * A part with the picture also glows through it (the plate, whose glow map is its picture). cull: front-face-only parts in a two-faced draw. */
export const joined = (o: { side: THREE.Side; map?: THREE.Texture | null; key: string; tail?: THREE.Color; rim?: THREE.Color; cull?: boolean; coat?: number }): THREE.MeshStandardMaterial => {
  const base = { color: 0xffffff, vertexColors: true, side: o.side, map: o.map ?? null }, m = o.coat ? new THREE.MeshPhysicalMaterial({ ...base, clearcoat: o.coat, clearcoatRoughness: 0 }) : new THREE.MeshStandardMaterial(base), tail = { value: o.tail ?? new THREE.Color(0) }, rim = { value: o.rim ?? new THREE.Color(0) };
  m.onBeforeCompile = s => {
    s.uniforms.uTail = tail; s.uniforms.uRim = rim; const stand = (o.tail ? '#define TAIL\n' : '') + (o.rim ? '#define RIM\n' : '') + (o.cull ? '#define CULL\n' : ''); // a discard costs a phone GPU its hidden-surface removal: only where front-face-only parts share a two-faced draw
    s.vertexShader = stand + s.vertexShader;
    s.fragmentShader = stand + s.fragmentShader;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 pbr; attribute vec3 glow; varying float vAxle; varying vec4 vPbr; varying vec3 vGlow; varying float vBack; varying vec3 vTn, vTv, vObj; varying vec2 vTuv;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvPbr = pbr; vGlow = glow; vAxle = abs(normal.x); vBack = position.z; vObj = position; vTuv = uv;')
      .replace('#include <project_vertex>', '#include <project_vertex>\n#ifdef TAIL\nvTn = normalMatrix * normal; vTv = -mvPosition.xyz;\n#endif');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nuniform vec3 uTail, uRim; varying float vAxle; varying vec4 vPbr; varying vec3 vGlow; varying float vBack; varying vec3 vTn, vTv, vObj; varying vec2 vTuv;
  // Emitters 2.6 cm apart along a lamp, whichever way it runs; gone before they would shimmer
  float ledRow(float p){ float c = fract(p), w = fwidth(p); return mix(1., smoothstep(.06, .2, c) * (1. - smoothstep(.8, .94, c)), 1. - smoothstep(.2, .45, w)); }
  // Inside a lamp: a grid of little reflector cups 2 cm across, each with its own bulb eye; flat again before it would shimmer
  float lampCells(vec3 o){ vec2 c = vec2(o.x + o.z * .5, o.y) * 46., f = fract(c) - .5; float near = 1. - smoothstep(.35, .8, max(fwidth(c.x), fwidth(c.y)));
    return mix(1., .3 + .6 * smoothstep(.5, .3, max(abs(f.x), abs(f.y))) + 1.1 * exp(-dot(f, f) * 18.), near); }`)
      .replace('#include <clipping_planes_fragment>', '#include <clipping_planes_fragment>\n#ifdef CULL\nif ((abs(vPbr.w - 2.5) < 1. || abs(vPbr.w - 6.) < .5) && !gl_FrontFacing) discard;\n#endif')
      .replace('#include <color_fragment>', `#include <color_fragment>
  #ifdef RIM
  // The rim's face is cut bright, its spoke flanks and barrel sit in shade: the design reads from a car away, in the player's own colour
  if (abs(vPbr.w - 4.) < .5) diffuseColor.rgb = uRim * mix(.38, 1.18, smoothstep(.6, .92, vAxle));
  if (abs(vPbr.w - 2.) < .5) {
    float side = smoothstep(.1, .14, abs(vTuv.y - .5) - .25), a = vTuv.x * 84. + abs(vTuv.y - .5) * 22., r = vTuv.y * 70.;
    float sipe = (1. - step(.16, fract(a))) * (1. - smoothstep(.2, .5, fwidth(a))), rib = step(.5, fract(r)) * (1. - smoothstep(.2, .5, fwidth(r)));
    diffuseColor.rgb *= mix(1. - .7 * sipe, .8 + .9 * rib, side);
    // Outer wall (end of the lathe profile): a raised bead, then two arcs of made-up lettering, blocks and gaps, never a real glyph
    float v = vTuv.y, t = vTuv.x * 120., band = (v - .898) / .05, fade = 1. - smoothstep(.25, .6, fwidth(t));
    float arc = step(fract(vTuv.x * 2. + .1), .34), cut = fract(sin(floor(t) * 91.7 + floor(band * 3.) * 13.1) * 437.5);
    float ink = arc * step(0., band) * step(band, 1.) * step(.14, fract(t)) * step(fract(t), .84) * step(.3, cut) * fade;
    float bead = 1. - smoothstep(.004, .004 + max(fwidth(v), 1e-4), abs(v - .875));
    diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.17, .172, .175), max(ink, bead * .5));
  }
  #endif
  #ifdef TAIL
  if (abs(vPbr.w - 3.) < .5) { diffuseColor.rgb = uTail; float tk = pow(abs(dot(normalize(vTn), normalize(vTv))), 8.); diffuseColor.rgb = diffuseColor.rgb * (.3 + 1.25 * tk) + vec3(0., .1, .045) * tk * tk * diffuseColor.r; diffuseColor.rgb *= lampCells(vObj) * (.85 + .15 * ledRow(vObj.x * 38.)); }
  #endif`)
      .replace('#include <map_fragment>', '#ifdef USE_MAP\nvec4 mapTexel = texture2D( map, vMapUv ); diffuseColor *= mix(vec4(1.), mapTexel, step(.5, vPbr.z));\n#endif')
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor = vPbr.x;')
      .replace('#include <metalnessmap_fragment>', 'float metalnessFactor = vPbr.y;')
      .replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance = vGlow;\n#ifdef USE_MAP\ntotalEmissiveRadiance *= mix(vec3(1.), mapTexel.rgb, step(.5, vPbr.z)); // the plate glows through its own picture\n#endif\nif (abs(vPbr.w - 8.) < .5) totalEmissiveRadiance *= .3 + .85 * ledRow((vObj.x + vObj.y) * 38.);\nif (abs(vPbr.w - 5.) < .5) { float nv = abs(dot(normal, normalize(vViewPosition))); float cup = lampCells(vObj); totalEmissiveRadiance *= (.15 + 2.2 * pow(nv, 12.)) * cup; diffuseColor.rgb *= (.2 + .8 * nv * nv) * mix(1., cup, .7); } // a projector: dark round its edge, a hot eye')
      .replace('#include <lights_physical_fragment>', '#include <lights_physical_fragment>\n#ifdef USE_CLEARCOAT\nif (vPbr.w < 4.5 || vPbr.w > 7.5) material.clearcoat = 0.;\n#endif')
      .replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
  #ifdef USE_CLEARCOAT
  if (abs(vPbr.w - 5.) < .5) { reflectedLight.directSpecular = min(reflectedLight.directSpecular, vec3(0.5)); clearcoatSpecularDirect = min(clearcoatSpecularDirect, vec3(0.9)); }
  #endif`)
      .replace('#include <opaque_fragment>', `
  { vec2 c = vec2(vObj.x + vObj.z, vObj.y + vObj.z * .6) * 55.; float near = 1. - smoothstep(.3, .75, max(fwidth(c.x), fwidth(c.y)));
    float x = vObj.x * 6.2 + .5, f = fract(x), w = max(fwidth(x), 1e-4), under = smoothstep(1.5, 1.7, vBack) * (1. - smoothstep(.4, .52, vObj.y));
    if (vPbr.w > .5 && vPbr.w < 1.5) { ${SATIN}
      outgoingLight *= 1. + (mod(floor(c.x) + floor(c.y), 2.) - .5) * .7 * near; // carbon weave
      // Diffuser strakes: a lit edge and the shadow beside it
      outgoingLight *= 1. - .75 * under * smoothstep(.5 - w, .5 + w, f) * (1. - smoothstep(.82 - w, .82 + w, f));
      outgoingLight += vec3(.045, .048, .058) * under * (1. - smoothstep(.05, .05 + w, abs(f - .45))) * (1. - smoothstep(.2, .5, w));
    } }
  if (abs(vPbr.w - 7.) < .5) outgoingLight = diffuseColor.rgb;
  #ifdef TAIL
  if (abs(vPbr.w - 3.) < .5) outgoingLight = diffuseColor.rgb;
  #endif
  #include <opaque_fragment>`);
  };
  const key = `${o.key}${o.tail ? '+tail' : ''}${o.rim ? '+rim' : ''}${o.cull ? '+cull' : ''}`; m.customProgramCacheKey = () => key; return m; // the defines are not in three's own key
};

/** Bones are read relative to the car, so only the wheels' own turning reaches the shader, whatever carries the car. */
export class CarSkeleton extends THREE.Skeleton {
  constructor(bones: THREE.Bone[], rest: THREE.Matrix4[], private readonly car: THREE.Object3D) { super(bones, rest.map(m => m.clone().invert())); }
  private readonly inv = new THREE.Matrix4(); private readonly rel = new THREE.Matrix4();
  override update(): void {
    this.inv.copy(this.car.matrixWorld).invert();
    for (let i = 0; i < this.bones.length; i++) { this.rel.multiplyMatrices(this.inv, this.bones[i].matrixWorld).multiply(this.boneInverses[i]); this.rel.toArray(this.boneMatrices!, i * 16); }
    if (this.boneTexture) this.boneTexture.needsUpdate = true;
  }
}
