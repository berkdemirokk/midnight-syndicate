/**
 * The street in the paint and the glass. No extra pass: the reflected ray is carried to a make-believe house front a few metres away, so lamps,
 * shop signs and roof lines travel over the body as the car drives; the two nearest real street lamps add hard glints. In rain, beads and running
 * streaks sit on top. Races only (they have fog, the showroom has none). Flake shows everywhere.
 */
import * as THREE from 'three';

/** 0 night, 1 sunset, 2 day; sun direction in the world. Set once per race by env.ts. */
export const streetHour = { value: 0 }, streetSun = { value: [0, 1, 0] as [number, number, number] };
/** Set by view.ts: rain 0 or 1, seconds for the running water, and the two street lamps nearest the player. */
export const streetRain = { value: 0 }, streetTime = { value: 0 }, /** The lap's tunnel: x, z of its middle and its half length. In it a car mirrors lamps, whatever the hour. */
streetTube = { value: new THREE.Vector3(0, 0, -1) }, streetLamps = { value: [new THREE.Vector3(0, -99, 0), new THREE.Vector3(0, -99, 0)] };

const HEAD = `varying vec3 vStWorld, vStLocal, vStN;
uniform float stHour, stRain, stTime; uniform vec3 stSun, stTube, stLamp[2];
float stH(vec2 p){ return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
`;

/** Heater lines across the rear glass. */
const HEATER = `{ float h = (vStLocal.y - vStLocal.z * .5) * 26., w = max(fwidth(h), 1e-4);
    float on = smoothstep(.1, .25, vStN.z) * smoothstep(.3, .5, vStLocal.z) * (1. - smoothstep(.35, .8, w));
    outgoingLight = mix(outgoingLight, outgoingLight * .42 + vec3(.05, .022, .008), on * (1. - smoothstep(.13, .13 + w, abs(fract(h) - .5))));
  }`;
/** Road film thrown up over the sills and the tail: mottled, with dried specks. The paint higher up keeps its own colour. */
const GRIME = `{ vec2 gp = vec2(vStLocal.x + vStLocal.z, vStLocal.y), q = gp * vec2(7., 15.), i = floor(q), f = fract(q); f = f * f * (3. - 2. * f);
    float n = mix(mix(stH(i), stH(i + vec2(1., 0.)), f.x), mix(stH(i + vec2(0., 1.)), stH(i + 1.), f.x), f.y);
    float low = smoothstep(.5, .16, vStLocal.y) + .7 * smoothstep(1.5, 2.2, vStLocal.z) * smoothstep(.72, .3, vStLocal.y);
    vec2 s = gp * 75.; float speck = step(.9, stH(floor(s))) * smoothstep(.5, .25, length(fract(s) - .5)) * (1. - smoothstep(.4, .9, fwidth(s.x)));
    float dirt = min(low * (.2 + 1.1 * n * n + speck * .55), 1.) * (.5 + .3 * stRain);
    outgoingLight = mix(outgoingLight, outgoingLight * .35 + vec3(.05, .041, .03) * (stHour < .5 ? 1. : 3.), dirt);
  }`;

/** kind: 0 black gloss (reflections and water only), 1 paint, 2 glass. */
const frag = (kind: 0 | 1 | 2): string => `
  float stFlake = 0.;
  ${kind === 1 ? `{
    vec3 c = floor(vStLocal * 170.); stFlake = fract(sin(dot(c, vec3(12.99, 78.23, 37.72))) * 43758.55);
    float near = 1. - smoothstep(.3, .9, length(fwidth(vStLocal * 170.))); // grain only where a flake covers a pixel or more
    outgoingLight *= 1. + (stFlake - .5) * .22 * near;
    // Lacquer over metallic: the base falls off towards the edges, and single flakes flash where the eye looks straight in
    float nv0 = abs(dot(normal, normalize(vViewPosition)));
    outgoingLight *= mix(.8, 1.06, smoothstep(.05, .85, nv0));
    outgoingLight += diffuseColor.rgb * .7 * pow(stFlake, 40.) * nv0 * nv0 * near * min(dot(outgoingLight, vec3(.33)) * 4., 1.);
  }` : ''}
  #ifdef USE_FOG
  {
    vec3 N = normalize((vec4(normal, 0.) * viewMatrix).xyz), turn = fwidth(N);
    // A chamfer or a thin fin turns away within a pixel: its grazing shine would flicker as a white hairline, so it is taken down there
    float calm = 1. - smoothstep(.12, .5, length(turn)); outgoingLight = min(outgoingLight, mix(diffuseColor.rgb * .35 + .03, vec3(4.), calm));
    vec3 V = normalize(cameraPosition - vStWorld), R = reflect(-V, N);
    float low = smoothstep(.12, .78, vStWorld.y), nv = clamp(dot(N, V), 0., 1.), up = max(N.y, 0.);
    // the film of water is never level: it breaks the reflections up, where a pixel is fine enough to show it
    if (stRain > .5) { vec3 w = vStLocal * 31.; R = normalize(R + .009 * vec3(sin(w.y + w.z * 1.7), sin(w.z + w.x * 1.3), sin(w.x + w.y * 1.9)) * (1. - smoothstep(.3, .9, length(fwidth(w))))); }
    ${kind === 1 ? 'outgoingLight *= mix(.5, 1., low) * (1. - .22 * stRain); // the lower flanks see road; wet paint is deeper' : ''}
    float flat_ = max(length(R.xz), .2), far = 8. / flat_;
    vec3 q = vStWorld + R * far; float h = q.y, s = q.x * .83 + q.z * .56, F = .06 + .94 * pow(1. - nv, 4.);
    vec3 m = vec3(0.), glint = vec3(0.); float road = 0.;
    bool nite = stHour < .5 || distance(vStWorld.xz, stTube.xy) < stTube.z;
    if (nite) {
      // Shop fronts: soft, long shapes, mostly warm, now and then a coloured sign
      float bay = fract(s / 4.6), pane = smoothstep(0., .25, bay) * (1. - smoothstep(.55, .85, bay)), id = stH(vec2(floor(s / 4.6), 3.));
      vec3 sign = id < .16 ? vec3(.1, .75, .8) : id < .3 ? vec3(1., .12, .35) : id < .4 ? vec3(.35, .3, 1.) : mix(vec3(1., .55, .18), vec3(1., .78, .5), pane);
      float bar = smoothstep(.03, .09, abs(fract(s / 1.15) - .5)); // window bars: hard edges are what reads as a mirror
      m += sign * (.06 + .8 * pane * bar) * smoothstep(-.3, .5, h) * (1. - smoothstep(2.05, 2.2, h));
      m += (id < .5 ? sign.bgr : vec3(1., .25, .1)) * 1.5 * smoothstep(2.3, 2.38, h) * (1. - smoothstep(2.62, 2.7, h)) * step(.12, bay) * step(bay, .8); // the sign board over the window
      // Lamps overhead, strung along the street: they run over the deck lid, the roof and the rear glass
      vec2 over = vStWorld.xz + R.xz * min((5.5 - vStWorld.y) / max(R.y, .16), 30.), cellL = (fract(over / vec2(8.3, 10.7)) - .5) * vec2(8.3, 10.7);
      m += vec3(1., .74, .42) * (smoothstep(.75, .2, length(cellL * vec2(1., .28))) * ${kind === 1 ? '3.2' : '0.4'} + smoothstep(.12, .04, abs(cellL.x - 2.2)) * .35) * smoothstep(.1, .3, R.y);
      float u = abs(fract((vStWorld.x + vStWorld.z) / 13.) - .5); m += vec3(1., .72, .4) * exp(-u * u * 70.) * smoothstep(.55, .98, R.y) * 1.1; // the lamp passing overhead
      m += vec3(.06, .1, .22) * smoothstep(0., .6, R.y); // night sky, so the deck is not black
      for (int i = 0; i < 2; i++) { vec3 L = stLamp[i] - vStWorld; float d2 = dot(L, L), a = max(dot(R, L * inversesqrt(d2)), 0.); glint += vec3(1., .68, .34) * (pow(a, 900.) * 3. + pow(a, 200.) * 1. + pow(a, 24.) * .14) / (1. + d2 * .004); }
${kind === 1 ? `      // Lamp heads along the pavement, small and very bright: on a curved panel each becomes a streak that slides as the car goes
      float post = (fract(s / 7.7) - .5) * 7.7;
      m += vec3(1., .8, .52) * 2.6 * exp(-post * post * 9. - (h - 3.7) * (h - 3.7) * 5.);
      // Wet road under the flank: dark, with the shops and lamps standing in it as long broken smears
      road = smoothstep(.02, -.22, R.y);
      vec2 wet = vStWorld.xz + R.xz * min(vStWorld.y / max(-R.y, .06), 14.);
      float smear = smoothstep(.45, 1.15, .5 + .5 * sin(wet.x * 2.3 + sin(wet.y * .7) * 2.) * sin(wet.y * 1.9 + wet.x * .4)), ripple = .9 + .1 * sin(wet.x * 9. + wet.y * 7.);
      m = mix(m, (vec3(.04, .06, .12) + mix(vec3(1., .55, .2), vec3(1., .14, .22), step(.6, fract(wet.x * .09 + wet.y * .13))) * smear * ripple * 1.15) * (.55 + .45 * stRain), road * .85);
` : ''}      m *= 1. - .92 * smoothstep(.45, .85, -N.y); // the floor sees only road: without this a flying car showed the pink smears as ovals
      F = F * 1.35 + .1 + .06 * stRain;
    } else {
      bool dusk = stHour < 1.5;
      float roof = 5. + 3.5 * fract(sin(floor(s / 9.) * 51.3) * 917.3), sky = smoothstep(roof - .15, roof + .15, h);
      float win = smoothstep(.3, .5, abs(fract(s / 3.2) - .5) * 2.) * smoothstep(.3, .5, abs(fract(h / 2.9) - .5) * 2.);
      vec3 wall = (dusk ? vec3(.5, .27, .16) : vec3(.62, .55, .45)) * (.55 + .5 * fract(sin(floor(s / 9.) * 17.1) * 331.7)) * (1. - .45 * win);
      vec3 sk = mix(dusk ? vec3(1.5, .7, .35) : vec3(1.1, 1.25, 1.45), dusk ? vec3(.1, .14, .34) : vec3(.12, .28, .75), smoothstep(.02, .5, R.y));
      m = mix(wall, sk, sky); m = mix(m, vec3(.05, .045, .04), smoothstep(.02, -.08, R.y)); // road under the horizon
      m += (dusk ? vec3(1., .55, .2) : vec3(1., .93, .8)) * pow(max(dot(R, stSun), 0.), 600.) * 14.;
${kind === 1 ? `      // A lacquered body by day is drawn by what it mirrors: panels that look down go dark, those that look up take the sky, and the mirror
      // is never quite gone where the eye looks straight in
      outgoingLight *= mix(.5, 1.08, smoothstep(-.35, .6, N.y));
      F = F * 1.3 + .1;
` : '      F *= .9;\n'}    }
    ${kind === 1 ? '// What the body mirrors takes on some of its colour, so that a red car stays red under white lamps and blue sky\n    vec3 hue = mix(vec3(1.), diffuseColor.rgb / max(max(diffuseColor.r, diffuseColor.g), max(diffuseColor.b, .02)), .65);' : 'vec3 hue = vec3(1.);'}
${kind === 1 ? `    // The two soft strip lights every car advert hangs: one along the shoulder, one over the upper panels. They follow the form, so
    // the body lines can be read on dark paint. Narrow only where the surface turns slowly enough to draw them without shimmer
    float wide = max(fwidth(R.y), .001), l1 = (R.y - .16) / (.035 + wide), l2 = (R.y - .52) / (.06 + wide);
    vec3 strip = nite ? vec3(.55, .68, 1.05) : vec3(.42, .46, .54);
    outgoingLight += strip * (exp(-l1 * l1) * .65 + exp(-l2 * l2) * .35) * (.35 + .65 * pow(1. - nv, 1.5)) * calm * mix(vec3(1.), diffuseColor.rgb * 2.5, .25) * (nite ? 1. + .3 * stRain : .7);
    // Flakes right under a lamp catch it one by one
    outgoingLight += min(glint, vec3(1.)) * pow(stFlake, 14.) * .9 * (1. - smoothstep(.3, .9, length(fwidth(vStLocal * 170.))));
` : ''}    outgoingLight += min((m * min(F, .8) + glint * (${kind === 1 ? '.25 + .5 * F' : '.3 + F'})) * hue, vec3(${kind === 1 ? '.85' : '.9'})) * mix(mix(.35, 1., low), 1., road * .7) * mix(.25, 1., calm);
    if (nite) {
      // A thin cool edge from the sky draws the outline against the dark road
      outgoingLight += vec3(.2, .34, .8) * mix(hue, vec3(1.), .5) * pow(1. - nv, 3.5) * smoothstep(-.45, .4, N.y) * smoothstep(0., .16, nv) * calm * ${kind === 1 ? '.65' : '.4'}; // gone where the surface is seen edge on
      ${kind === 1 ? '// Light bounced off the street and the shops keeps the body its own colour: brightest on what faces up, then on what faces the lens\n      outgoingLight += diffuseColor.rgb * (vec3(.2, .18, .19) * up * up + vec3(.13, .1, .08) * (.3 + .7 * nv)) * mix(.5, 1., low);' : ''}
    }
    ${kind === 1 ? GRIME : kind === 2 ? HEATER : ''}
    if (stRain > .5) {
      vec3 n = abs(vStN), p = vStLocal; vec2 uv = n.y > .6 ? p.xz : n.x > n.z ? p.zy : p.xy;
      uv += .012 * vec2(sin(uv.y * 41.), sin(uv.x * 37.)); // no rows
      vec2 cell = uv * 38., id = floor(cell); float r0 = stH(id), near = 1. - smoothstep(.3, .75, fwidth(cell.x));
      vec2 f = (fract(cell) - .5 - (vec2(stH(id + 7.), stH(id + 13.)) - .5) * .45) / (.08 + .22 * r0 * r0);
      float bead = step(.52, stH(id + 3.)) * smoothstep(1., .65, length(f)) * near;
      // capped: a lamp or a sign in a drop is a small warm point, never a white stroke
      vec3 sheen = min(vec3(.14, .18, .3) + glint + m * .25, vec3(.55)); float wet = ${kind === 2 ? '1.' : 'mix(.3, 1., smoothstep(.15, .8, vStN.y))'}; // thickest on roof, lid and glass
      outgoingLight = outgoingLight * (1. - .3 * wet * bead * smoothstep(-.6, .8, f.y)) + sheen * wet * bead * (smoothstep(.75, 0., length(f - vec2(0., -.45))) * (.4 + 1.1 * stH(id + 17.)) + .06);
      // A few thin runs, drawn back by the wind (towards +z): along the top, and level along the flanks
      vec2 ru = n.y > .6 ? vec2(p.x, p.z) : n.x > n.z ? vec2(p.y, p.z) : vec2(p.x, -p.y);
      float col = ru.x * 16., k = stH(vec2(floor(col), 5.)), wob = sin(ru.y * 19. + k * 40.) * .2;
      float run = fract(-ru.y * (.9 + .5 * k) + stTime * (.5 + .9 * stH(vec2(floor(col), 9.))) + k * 7.);
      float line = smoothstep(.1, .02, abs(fract(col) - .5 + wob)) * step(.8, k) * smoothstep(0., .1, run) * smoothstep(.4, .1, run);
      outgoingLight += sheen * line * wet * .3 * (1. - smoothstep(.15, .45, fwidth(col))); // gone at race distance: there it is only wet gloss
    }
  }
  #endif
`;

/** Adds the street to a car's paint (or, with kind 0, to glass and black gloss). Keeps what the material's shader already does. */
export const streetPaint = <M extends THREE.Material>(mat: M, kind: 0 | 1 | 2 = 1): M => {
  const was = mat.onBeforeCompile, key = mat.customProgramCacheKey();
  mat.onBeforeCompile = (s, r) => {
    was.call(mat, s, r); Object.assign(s.uniforms, { stHour: streetHour, stSun: streetSun, stRain: streetRain, stTime: streetTime, stTube: streetTube, stLamp: streetLamps });
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vStWorld, vStLocal, vStN;').replace('#include <project_vertex>', '#include <project_vertex>\nvStLocal = transformed; vStN = objectNormal; vStWorld = (modelMatrix * vec4(transformed, 1.)).xyz;');
    // Glass is clear where the eye looks straight through it and a mirror only at a slant, so the driver shows
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + HEAD).replace('#include <opaque_fragment>', frag(kind) + (kind === 2 ? 'diffuseColor.a *= mix(.68, 1.25, pow(1. - abs(dot(normal, normalize(vViewPosition))), 2.));\n' : '') + '#include <opaque_fragment>')
      .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\n#ifdef USE_FOG\nroughnessFactor *= 1. - .4 * stRain;\n#endif');
  };
  mat.customProgramCacheKey = () => `${key}|street${kind}`;
  return mat;
};
