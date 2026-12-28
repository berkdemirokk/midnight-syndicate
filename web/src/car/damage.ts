/**
 * What a race leaves on a car: up to six places in body space (nose at -z), each with a dent, scraped paint and, on a very hard blow, breakage.
 * Looks only. The numbers live in one set of uniforms per car, read by every material that moves with the body, so nothing pokes through.
 * No new draws or triangles: the vertex shader pushes the body in, the fragment shader bends the normal (so a dent catches the light on any mesh)
 * and takes the lacquer off. An undamaged car skips it all.
 */
import * as THREE from 'three';

export const SPOTS = 6;
const clamp = (v: number, a: number, b: number): number => Math.max(a, Math.min(b, v));
const DEEP = 0.06; // metres: more would show the wheels through the arches

export class Damage {
  /** x y z radius; dent depth (m), scraped 0-1, broken 0-1, unused. */
  readonly uniforms = { uDmgA: { value: Array.from({ length: SPOTS }, () => new THREE.Vector4(0, 0, 0, 1)) }, uDmgB: { value: Array.from({ length: SPOTS }, () => new THREE.Vector4()) }, uDmgN: { value: 0 } };
  get count(): number { return this.uniforms.uDmgN.value; }
  reset(): void { this.uniforms.uDmgN.value = 0; for (const b of this.uniforms.uDmgB.value) b.set(0, 0, 0, 0); }
  /** A blow of strength 0-1 at a point of the body: a touch only scratches, from a quarter up it dents, a very hard one breaks. */
  knock(x: number, y: number, z: number, strength: number): void {
    const s = clamp(strength, 0, 1); if (s < 0.05) return;
    const i = this.spot(x, y, z), b = this.uniforms.uDmgB.value[i], deep = clamp((s - 0.22) * 0.085, 0, DEEP);
    b.x = Math.min(DEEP, Math.max(b.x, deep) + Math.min(b.x, deep) * 0.25); b.y = Math.min(1, b.y + (0.45 + 0.45 * s) * (1 - b.y * 0.5)); b.z = Math.max(b.z, clamp((s - 0.65) / 0.3, 0, 1));
    this.uniforms.uDmgA.value[i].w = Math.max(this.uniforms.uDmgA.value[i].w, 0.38 + 0.3 * s);
  }
  /** Sliding along something: scraped paint that builds up, no dent. amount: seconds times how hard. */
  rub(x: number, y: number, z: number, amount: number): void {
    if (!(amount > 0)) return;
    const i = this.spot(x, y, z), b = this.uniforms.uDmgB.value[i];
    b.y = Math.min(1, Math.max(b.y, 0.5) + amount * 0.3); this.uniforms.uDmgA.value[i].w = Math.max(this.uniforms.uDmgA.value[i].w, 0.55);
  }
  /** How badly hurt: metres of dent plus what is broken. */
  hurt(): number { let n = 0; for (let i = 0; i < this.count; i++) { const b = this.uniforms.uDmgB.value[i]; n += b.x + b.z * 0.05; } return n; }
  /** The place for a new blow: one close by takes it (and leans towards it), else a free one, else the nearest of all. */
  private spot(x: number, y: number, z: number): number {
    const A = this.uniforms.uDmgA.value, n = this.count; let best = -1, near = 1e9;
    for (let i = 0; i < n; i++) { const d = Math.hypot(A[i].x - x, A[i].y - y, (A[i].z - z) * 0.7); if (d < near) { near = d; best = i; } }
    if (near > 0.5 && n < SPOTS) { this.uniforms.uDmgN.value = n + 1; A[n].set(x, y, z, 0.4); return n; }
    const a = A[best]; a.x += (x - a.x) * 0.25; a.y += (y - a.y) * 0.25; a.z += (z - a.z) * 0.25; return best;
  }
}

const UNI = `uniform vec4 uDmgA[${SPOTS}], uDmgB[${SPOTS}]; uniform float uDmgN; varying vec3 vDm;\n`;

const VERT = `
  vDm = position;
  if (uDmgN > 0.) {
    vec3 push = vec3(0.); float sag = 0.;
    for (int i = 0; i < ${SPOTS}; i++) {
      if (float(i) >= uDmgN) break;
      vec4 A = uDmgA[i], B = uDmgB[i];
      float f = 1. - smoothstep(0., 1., length(position - A.xyz) / A.w);
      push -= normalize(vec3(A.x, 0., A.z * .45) + vec3(.001)) * B.x * f;
      // Broken at nose or tail: that corner of the bumper hangs
      if (B.z > 0. && abs(A.z) > 1.3) sag = max(sag, B.z * smoothstep(abs(A.z) - .55, abs(A.z) - .1, position.z * sign(A.z)) * smoothstep(-.3, .8, position.x * sign(A.x)));
    }
    float l = length(push); if (l > ${DEEP}) push *= ${DEEP} / l;
    transformed += push * (1. - smoothstep(.82, 1., position.y)); // the glass and the cabin stay
    transformed.y -= min(sag * .09 * (1. - smoothstep(.32, .62, position.y)), max(position.y - .07, 0.));
  }
`;

const HEAD = UNI + `float dmgBare = 0., dmgDull = 0., dmgOut = 0.;
float dmgHash(vec2 p){ return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float dmgNoise(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(dmgHash(i), dmgHash(i + vec2(1., 0.)), f.x), mix(dmgHash(i + vec2(0., 1.)), dmgHash(i + 1.), f.x), f.y); }
// One layer of scratches: rows n to the metre, each cut into strokes of its own length, slant and width that taper to nothing at both ends.
// q: across, along (m); w: how much "across" changes over a pixel; many: share of strokes that are there. Returns cover of the mark and of its deep core.
vec2 dmgStrokes(vec2 q, float w, float n, float many){
  float u = q.x * n, row = mod(floor(u), 289.), k = dmgHash(vec2(row, n)), s = q.y * (2. + 3.5 * k) + k * 17., t = fract(s);
  vec2 id = vec2(row, mod(floor(s), 289.)); float a = dmgHash(id), b = dmgHash(id + 5.3);
  float half_ = (.05 + .17 * b * b) * smoothstep(0., .3, t) * smoothstep(1., .55, t), aa = max(w * n, 1e-4);
  float d = abs(fract(u) - .5 - (a - .5) * .25 - (b - .5) * .3 * (t - .5));
  float on = step(1. - many, dmgHash(id + 11.7)), far = smoothstep(.35, .9, aa); // too fine to draw: its average shade instead
  return on * mix(clamp((half_ - d) / aa + .5, 0., 1.) * min(2. * half_ / aa, 1.) * vec2(1., 0.) + vec2(0., clamp((half_ * .45 - d) / aa + .5, 0., 1.) * min(half_ / aa, 1.)), vec2(half_ * 2., half_), far);
}
`;

const FRAG = `
  if (uDmgN > 0.) {
    vec3 p = vDm; float dent = 0., scr = 0., br = 0.;
    for (int i = 0; i < ${SPOTS}; i++) {
      if (float(i) >= uDmgN) break;
      vec4 A = uDmgA[i], B = uDmgB[i]; vec3 d = p - A.xyz;
      float r = length(d) / A.w, f = 1. - smoothstep(0., 1., r);
      dent = max(dent, f * B.x); br = max(br, B.z * (1. - smoothstep(.3, .75, r)));
      dmgOut = max(dmgOut, min(B.z * 2., 1.) * (1. - smoothstep(.65, .9, r))); // a lamp goes out further than the lacquer splits: half lit it still glows
      scr = max(scr, B.y * (1. - smoothstep(.3, 1., length(d * vec3(1., 2.4, .6)) / A.w))); // long along the car, narrow up and down
    }
    // Derivatives are taken here, where every pixel of the car runs: inside the branch below their edges would sparkle
    float seam = 1. - smoothstep(.3, .9, fwidth(p.y * 14.)), h = 0.;
    // On a lid or a roof height barely changes, so the marks run across it by x instead
    bool lid = abs(normalize(cross(dFdx(p), dFdy(p))).y) > .75;
    float wx = fwidth(p.x - .05 * p.z), wy = fwidth(p.y - .05 * (p.z + p.x)), sw = lid ? wx : wy;
    if (scr + dent + br > 0.) {
      // Strokes along the car in three sizes, bowed a little; where the rub was hardest they are many, wide and down to the metal
      vec2 g = vec2((lid ? p.x - .05 * p.z : p.y - .05 * (p.z + p.x)) + .009 * sin(p.z * 3.7 + p.x * 3.) + .0025 * sin(p.z * 11. + p.y * 8.), p.z + p.x * .8);
      float patch_ = smoothstep(.2, .75, dmgNoise(vec2(g.x * 9., g.y * 2.2)) + scr * .45), many = scr * patch_;
      vec2 wide = dmgStrokes(g, sw, 34., many * .9), mid_ = dmgStrokes(g + .37, sw, 85., many), hair = dmgStrokes(g + .71, sw, 210., min(many * 1.3, 1.));
      float there = smoothstep(0., .25, scr);
      float primer = max(wide.x, mid_.x * .8) * there, steel = max(wide.y, mid_.y * .7) * there * smoothstep(.45, .8, scr), bare = max(primer, hair.x * .55 * there);
      diffuseColor.rgb *= 1. - .22 * scr * dmgNoise(p.zy * 7.) - .08 * scr; // road grime and rubber round the marks
      diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.36, .35, .33), hair.x * .5 * there);
      diffuseColor.rgb = mix(diffuseColor.rgb, mix(vec3(.2, .195, .19), vec3(.38, .375, .36), mid_.x), primer * .95);
      diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.72, .73, .76), steel);
      roughnessFactor = mix(roughnessFactor, mix(.7, .32, steel), bare); metalnessFactor = mix(metalnessFactor, steel * .7, bare);
      // Split lacquer and glass: thin dark lines, and a lamp under them goes mostly dark
      float crack = br * (1. - smoothstep(.01, .03, abs(dmgNoise(vec2(p.x + p.z, p.y) * 9.) - .5))) * smoothstep(.45, .7, dmgNoise(p.xy * 5. + p.z * 3.)) * seam; // broken off short, never a net
      diffuseColor.rgb *= 1. - .8 * crack; totalEmissiveRadiance *= 1. - .92 * dmgOut;
      dmgBare = max(bare, crack); dmgDull = max(dmgBare * .85, min(dent * 9., .5)); // a creased panel mirrors the street badly
      // The dent and its creases, as a height the light is bent by
      // Smooth folds, never the noise's lattice: its square facets mirrored the shop fronts as blocks of pixels
      float w = dmgNoise(p.zy * 4. + p.x) * 7.; // bends the folds, so they never run in a row
      h = -dent * (1.1 + .3 * sin(p.z * 15. + p.y * 9. + p.x * 6. + w) * sin(p.y * 17. - p.z * 5. + w)) - bare * .0008;
      diffuseColor.rgb *= 1. - min(dent * 4., .22); // and the hollow sits in its own shade
    }
    vec2 dh = clamp(vec2(dFdx(h), dFdy(h)), -.01, .01); vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition);
    if (dh != vec2(0.)) {
      vec3 r1 = cross(sy, normal), r2 = cross(normal, sx);
      float det = dot(sx, r1) * faceDirection;
      normal = normalize(abs(det) * normal - sign(det) * (dh.x * r1 + dh.y * r2) + normal * 1e-9);
      #ifdef USE_CLEARCOAT
      clearcoatNormal = normal;
      #endif
    }
  }
`;

/** Makes a material move and wear with a car's damage. Call last: it keeps what the material's shader already does. The program count stays the same. */
export const dented = <M extends THREE.Material>(mat: M, damage: Damage): M => {
  const was = mat.onBeforeCompile, key = mat.customProgramCacheKey();
  mat.onBeforeCompile = (s, r) => {
    was.call(mat, s, r); Object.assign(s.uniforms, damage.uniforms);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + UNI).replace('#include <begin_vertex>', '#include <begin_vertex>' + VERT);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + HEAD)
      .replace('#include <lights_physical_fragment>', FRAG + '#include <lights_physical_fragment>\n#ifdef USE_CLEARCOAT\nmaterial.clearcoat *= 1. - dmgBare;\n#endif')
      .replace('#include <opaque_fragment>', 'outgoingLight = mix(outgoingLight, min(outgoingLight, diffuseColor.rgb * .5 + .03), dmgDull); // scraped paint mirrors nothing\n#ifdef TAIL\nif (abs(vPbr.w - 3.) < .5) outgoingLight *= 1. - .99 * dmgOut; // a broken tail lamp is dark: it is unlit, so the glow has no other switch\n#endif\n#include <opaque_fragment>');
  };
  mat.customProgramCacheKey = () => `${key}|dmg`; return mat;
};
