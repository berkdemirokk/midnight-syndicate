/**
 * What a race leaves on a car: up to six places in body space (nose at -z), each with a dent, scraped paint and, on a very hard blow, breakage.
 * Looks only. The numbers live in one set of uniforms per car, read by every material that moves with the body, so nothing pokes through.
 * No new draws or triangles: the vertex shader folds the body in, and the fragment shader lights it from the same depth function (so the
 * creases catch the light on any mesh) and takes the lacquer off. A very hard blow on an end also stands the lid open, drops that corner of the
 * bumper and stars the rear window. An undamaged car skips it all.
 */
import * as THREE from 'three';
import { streetHour } from './paint';

export const SPOTS = 6;
const clamp = (v: number, a: number, b: number): number => Math.max(a, Math.min(b, v));
const DEEP = 0.14; // metres; round the arches the sideways push is held at ARCH, or the wheels would show through
const ARCH = 0.045;

export class Damage {
  /** A: x y z radius. B: dent depth (m), scraped 0-1, broken 0-1, unused. L: bonnet, boot lid, front and rear bumper corner (signed by side).
   * X: front axle z, rear axle z, wheel radius, rear window z. E: nose z, tail z, bonnet height, boot lid height. */
  readonly uniforms = { uDmgA: { value: Array.from({ length: SPOTS }, () => new THREE.Vector4(0, 0, 0, 1)) }, uDmgB: { value: Array.from({ length: SPOTS }, () => new THREE.Vector4()) }, uDmgN: { value: 0 },
    uDmgL: { value: new THREE.Vector4() }, uDmgC: { value: 0 }, uDmgK: { value: 0 }, uDmgX: { value: new THREE.Vector4(-1.4, 1.4, 0.36, 1) }, uDmgE: { value: new THREE.Vector4(-2.3, 2.3, 0.75, 0.95) } };
  /** Where this car's wheels, ends and rear window are. Kept over reset(). */
  fit(frontZ: number, rearZ: number, wheelR: number, noseZ: number, tailZ: number, glassZ: number, bonnetY: number, deckY: number): void { this.uniforms.uDmgX.value.set(frontZ, rearZ, wheelR, glassZ); this.uniforms.uDmgE.value.set(noseZ, tailZ, bonnetY, deckY); }
  get count(): number { return this.uniforms.uDmgN.value; }
  reset(): void { this.uniforms.uDmgN.value = 0; this.uniforms.uDmgC.value = 0; this.uniforms.uDmgL.value.set(0, 0, 0, 0); for (const b of this.uniforms.uDmgB.value) b.set(0, 0, 0, 0); }
  /** A blow of strength 0-1 at a point of the body: a touch only scratches, from a quarter up it dents, a very hard one breaks. */
  knock(x: number, y: number, z: number, strength: number): void {
    const s = clamp(strength, 0, 1); if (s < 0.05) return;
    const i = this.spot(x, y, z), b = this.uniforms.uDmgB.value[i], deep = s > 0.22 ? Math.min(DEEP, 0.045 + (s - 0.22) * 0.122) : 0;
    b.x = Math.min(DEEP, Math.max(b.x, deep) + Math.min(b.x, deep) * 0.25); b.y = Math.min(1, b.y + (0.45 + 0.45 * s) * (1 - b.y * 0.5)); b.z = Math.max(b.z, clamp((s - 0.65) / 0.3, 0, 1));
    this.uniforms.uDmgA.value[i].w = Math.max(this.uniforms.uDmgA.value[i].w, 0.42 + 0.36 * s);
    const hard = clamp((s - 0.65) / 0.3, 0, 1), L = this.uniforms.uDmgL.value;
    if (hard > 0 && Math.abs(z) > 1.2) {
      const hang = (Math.sign(x) || 1) * hard;
      if (z < 0) { L.x = Math.max(L.x, hard); if (Math.abs(hang) > Math.abs(L.z)) L.z = hang; } else { L.y = Math.max(L.y, hard); if (Math.abs(hang) > Math.abs(L.w)) L.w = hang; }
    }
    if ((s > 0.9 || (z > 1.2 && s > 0.7)) && !this.uniforms.uDmgC.value) { this.uniforms.uDmgC.value = 1; this.uniforms.uDmgK.value = clamp(x * 0.35, -0.24, 0.24); }
  }
  /** Sliding along something: scraped paint that builds up, no dent. amount: seconds times how hard. */
  rub(x: number, y: number, z: number, amount: number): void {
    if (!(amount > 0)) return;
    const i = this.spot(x, y, z), b = this.uniforms.uDmgB.value[i];
    b.y = Math.min(1, Math.max(b.y, 0.5) + amount * 0.3); this.uniforms.uDmgA.value[i].w = Math.max(this.uniforms.uDmgA.value[i].w, 0.55);
  }
  /** How badly hurt: metres of dent plus what is broken. */
  hurt(): number { let n = 0; for (let i = 0; i < this.count; i++) { const b = this.uniforms.uDmgB.value[i]; n += b.x * 0.45 + b.z * 0.05; } return n; }
  /** The place for a new blow: one close by takes it (and leans towards it), else a free one, else the nearest of all. */
  private spot(x: number, y: number, z: number): number {
    const A = this.uniforms.uDmgA.value, n = this.count; let best = -1, near = 1e9;
    for (let i = 0; i < n; i++) { const d = Math.hypot(A[i].x - x, A[i].y - y, (A[i].z - z) * 0.7); if (d < near) { near = d; best = i; } }
    if (near > 0.5 && n < SPOTS) { this.uniforms.uDmgN.value = n + 1; A[n].set(x, y, z, 0.4); return n; }
    const a = A[best]; a.x += (x - a.x) * 0.25; a.y += (y - a.y) * 0.25; a.z += (z - a.z) * 0.25; return best;
  }
}

const UNI = `uniform vec4 uDmgA[${SPOTS}], uDmgB[${SPOTS}], uDmgL, uDmgX, uDmgE; uniform float uDmgN; varying vec3 vDm;
// A wave with a sharp edge at every crest and trough: folded sheet metal, not ripples
float dmgFold(float x){ return abs(fract(x) - .5) * 2.; }
// How far the panels are folded in at p. One function moves the vertex and lights the pixel, so the creases and their normals agree.
vec3 dmgPush(vec3 p){
  vec3 push = vec3(0.);
  for (int i = 0; i < ${SPOTS}; i++) {
    if (float(i) >= uDmgN) break;
    vec4 A = uDmgA[i], B = uDmgB[i]; vec3 d = p - A.xyz;
    float r = length(d * vec3(1., 1.2, .85)) / A.w;
    if (B.x <= 0. || r >= 1.) continue;
    float a = dmgFold(dot(d, vec3(1.3, 2.9, 1.9)) + float(i) * .37 + .2 * sin(d.z * 9.)), b = dmgFold(dot(d, vec3(1.1, -2.2, 2.7)) + .3);
    push -= normalize(vec3(A.x, 0., A.z * .45) + vec3(.001)) * B.x * (1. - smoothstep(.2, 1., r)) * (.45 + .75 * a * a + .35 * b);
  }
  float arch = min(length(vec2(p.z - uDmgX.x, p.y - uDmgX.z)), length(vec2(p.z - uDmgX.y, p.y - uDmgX.z)));
  float lim = mix(${ARCH}, ${DEEP}, smoothstep(uDmgX.z + .02, uDmgX.z + .22, arch));
  push.x = clamp(push.x, -lim, lim);
  float l = length(push); if (l > ${DEEP}) push *= ${DEEP} / l;
  // The number plate is one flat card: the bumper behind it holds its shape, or it would swallow the plate
  float plate = (1. - smoothstep(.24, .36, abs(p.x))) * (1. - smoothstep(.15, .3, min(p.z - uDmgE.x, uDmgE.y - p.z))) * (1. - smoothstep(.62, .72, p.y));
  return push * (1. - .92 * plate) * (1. - smoothstep(.86, 1.04, p.y)); // the glass and the cabin stay
}
// A lid sprung open: x how far it stands at p (m), y where p is across the gap round it (0 the body's side or no gap, 1 the lid). Bonnet hinged at the screen, boot lid at its front.
vec2 dmgLid(vec3 p){
  float f = p.z - uDmgE.x, t = uDmgE.y - p.z, side = 1. - smoothstep(.56, .66, abs(p.x));
  float mf = side * smoothstep(.2, .3, f) * (1. - step(1.25, f)) * smoothstep(uDmgE.z - .09, uDmgE.z - .04, p.y) * (1. - smoothstep(1.08, 1.16, p.y));
  float mr = side * smoothstep(.08, .18, t) * (1. - step(.8, t)) * smoothstep(uDmgE.w - .09, uDmgE.w - .04, p.y) * (1. - smoothstep(1.08, 1.16, p.y));
  float lf = uDmgL.x * .12 * clamp((1.25 - f) / .95, 0., 1.), lr = uDmgL.y * .11 * clamp((.8 - t) / .65, 0., 1.);
  return vec2(lf * mf + lr * mr, step(.02, lf) * mf + step(.02, lr) * mr);
}
// A bumper corner torn off its mounts: x drop (m), y how far out it swings (signed), z the dark slit left above it
vec3 dmgHang(vec3 p){
  vec3 o = vec3(0.);
  for (int e = 0; e < 2; e++) {
    float h = e == 0 ? uDmgL.z : uDmgL.w; if (h == 0.) continue;
    float end = e == 0 ? p.z - uDmgE.x : uDmgE.y - p.z, sg = sign(h);
    float w = abs(h) * (1. - smoothstep(.2, .75, end)) * smoothstep(.15, .8, p.x * sg), low = 1. - smoothstep(.48, .62, p.y);
    o += vec3(.17 * w * low, .06 * w * low * sg, step(.3, w) * (1. - smoothstep(.02, .045, abs(p.y - .55))));
  }
  return o;
}
`;

const VERT = `
  vDm = position;
  if (uDmgN > 0.) {
    transformed += dmgPush(position);
    transformed.y += dmgLid(position).x;
    vec3 hang = dmgHang(position);
    transformed.y -= min(hang.x, max(position.y - .05, 0.)); transformed.x += hang.y;
  }
`;

const HEAD = UNI + `uniform float dmgHour; float dmgBare = 0., dmgDull = 0., dmgOut = 0.;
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
      br = max(br, B.z * (1. - smoothstep(.3, .75, r)));
      dmgOut = max(dmgOut, min(B.z * 2., 1.) * (1. - smoothstep(.65, .9, r))); // a lamp goes out further than the lacquer splits: half lit it still glows
      scr = max(scr, B.y * (1. - smoothstep(.3, 1., length(d * vec3(1., 2.4, .6)) / A.w))); // long along the car, narrow up and down
    }
    dent = length(dmgPush(p));
    vec3 hang = dmgHang(p); // Round a sprung lid: a soft shadow on the body, the dark of the gap, then the lid's own edge with a thin lit lip
    float e = dmgLid(p).y, lip = smoothstep(.66, .72, e) * (1. - smoothstep(.84, .9, e));
    float gap = max(smoothstep(.08, .4, e) * (1. - smoothstep(.5, .68, e)), min(hang.z, 1.));
    float shade = smoothstep(0., .2, e) * (1. - smoothstep(.2, .45, e));
    // Derivatives are taken here, where every pixel of the car runs: inside the branch below their edges would sparkle
    float seam = 1. - smoothstep(.3, .9, fwidth(p.y * 14.)), h = 0.;
    // On a lid or a roof height barely changes, so the marks run across it by x instead
    bool lid = abs(normalize(cross(dFdx(p), dFdy(p))).y) > .75;
    vec3 px = dFdx(p), py = dFdy(p); vec2 dh = vec2(0.);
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
      // Lit by the very depth the vertices moved by: creases stay sharp between them too
      h = -bare * .0008;
      // Depth a pixel over, worked out anew at every pixel: taking the difference between neighbours gives blocks of two by two
      if (dent > 0.) dh = -vec2(length(dmgPush(p + px)) - dent, length(dmgPush(p + py)) - dent);
      // The hollow sits in its own shade, and the paint has split along the sharpest folds
      float deep_ = smoothstep(.006, .075, dent);
      // Scuffed where it was struck: rubbed matt and grey in blotches, so even a middling blow reads from behind
      float scuff = smoothstep(.008, .03, dent) * smoothstep(.35, .85, dmgNoise(vec2(p.z * 11. + p.x * 7., p.y * 17.)) * .65 + dmgNoise(vec2(p.y * 41. - p.z * 9., p.z * 37. + p.x * 29.)) * .35);
      diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * .55 + .035, scuff * .7); dmgBare = max(dmgBare, scuff * .6); // the paint's own colour, dulled: grey blotches read as camouflage
      diffuseColor.rgb *= 1. - .4 * deep_ * (.55 + .45 * dmgNoise(p.zy * 6.));
      float vein = abs(dmgNoise(vec2(p.z * 8. + p.y * 5., p.y * 13. - p.x * 6.)) - .5), split = deep_ * (1. - smoothstep(.012, .045, vein)) * smoothstep(.4, .6, dmgNoise(p.zy * 4.7 + 3.1)) * seam; // thin splits that start and stop
      diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.3, .29, .27), split * .8); dmgBare = max(dmgBare, split);
    }
    diffuseColor.rgb = mix(diffuseColor.rgb * (1. - .45 * shade), diffuseColor.rgb * 1.5 + .06, lip) * (1. - .93 * gap); totalEmissiveRadiance *= 1. - gap; dmgDull = max(dmgDull, gap); dmgBare = max(dmgBare, gap);
    dh = clamp(dh + vec2(dFdx(h), dFdy(h)), -.035, .035); vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition);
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
    was.call(mat, s, r); Object.assign(s.uniforms, damage.uniforms, { dmgHour: streetHour });
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + UNI).replace('#include <begin_vertex>', '#include <begin_vertex>' + VERT);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + HEAD)
      .replace('#include <lights_physical_fragment>', FRAG + '#include <lights_physical_fragment>\n#ifdef USE_CLEARCOAT\nmaterial.clearcoat *= 1. - dmgBare;\n#endif')
      .replace('#include <opaque_fragment>', `#ifdef USE_FOG
    if (dmgHour < .5) { // night, on the road: the player's dipped beams on the cars ahead, from the eye as in the city's beams() (race/world/shader.ts)
      float ahead = vViewPosition.z - 6., aside = -vViewPosition.x / (1.6 + max(ahead, 0.) * .34);
      outgoingLight += min(diffuseColor.rgb + .02, vec3(.55)) * vec3(.62, .64, .68) * smoothstep(1., 8., ahead) * exp(-aside * aside) / (1. + ahead * ahead * .0011) * max(dot(normal, normalize(vViewPosition)), 0.) * mix(1., .2, smoothstep(.7, 1.25, vDm.y)); }
#endif
` + 'outgoingLight = mix(outgoingLight, min(outgoingLight, diffuseColor.rgb * .5 + .03), dmgDull); // scraped paint mirrors nothing\n#ifdef TAIL\nif (abs(vPbr.w - 3.) < .5) outgoingLight *= 1. - .99 * dmgOut; // a broken tail lamp is dark: it is unlit, so the glow has no other switch\n#endif\n#include <opaque_fragment>');
  };
  mat.customProgramCacheKey = () => `${key}|dmg`; return mat;
};

/** Stars the rear window after a very hard blow: hairlines from the side that was hit, in a milky patch. Call last on the glass material. */
export const cracked = <M extends THREE.Material>(mat: M, damage: Damage): M => {
  const was = mat.onBeforeCompile, key = mat.customProgramCacheKey();
  mat.onBeforeCompile = (s, r) => {
    was.call(mat, s, r); Object.assign(s.uniforms, { uDmgC: damage.uniforms.uDmgC, uDmgK: damage.uniforms.uDmgK, uDmgX: damage.uniforms.uDmgX });
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vCr;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvCr = position;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform float uDmgC, uDmgK; uniform vec4 uDmgX; varying vec3 vCr;').replace('#include <opaque_fragment>', `
  if (uDmgC > 0. && vCr.z > .25) {
    vec2 q = vec2(vCr.x - uDmgK, (vCr.z - uDmgX.w) * 1.15); float r = length(q), w = max(fwidth(r), .002), turn = atan(q.y, q.x) / 6.2832 + .5;
    // Straight hairlines, each at its own angle and length, and a dense short star where the blow landed
    float u = turn * 13., i = floor(u), n = fract(sin(i * 91.7) * 437.5);
    float ray = clamp(1. - abs(fract(u) - .2 - .6 * n) * r * .483 / w, 0., 1.) * (1. - smoothstep(.12, .2 + .35 * n, r));
    float v = turn * 37., j = floor(v), m = fract(sin(j * 57.3) * 913.1);
    float star = clamp(1. - abs(fract(v) - .2 - .6 * m) * r * .17 / w, 0., 1.) * (1. - smoothstep(.03, .04 + .08 * m, r));
    star = max(star, clamp(1. - abs(r - .045 - .02 * m) / w, 0., 1.) * step(.4, m));
    float haze = (1. - smoothstep(.02, .24, r)) * (.6 + .4 * m), c = uDmgC * max(ray * .6, star * .8);
    outgoingLight *= 1. + uDmgC * (n - .5) * .5 * (1. - smoothstep(.15, .4, r)); // each shard mirrors the street a little differently
    outgoingLight = mix(outgoingLight, outgoingLight + vec3(.085, .095, .105), uDmgC * haze);
    outgoingLight = mix(outgoingLight, outgoingLight * .6 + vec3(.2, .22, .24), c); diffuseColor.a = mix(diffuseColor.a, 1., max(c * .8, uDmgC * haze * .4));
  }
  #include <opaque_fragment>`);
  };
  mat.customProgramCacheKey = () => `${key}|crack`; return mat;
};
