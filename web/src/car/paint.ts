/**
 * The street in the paint. No extra pass: the reflected ray is carried to a make-believe house front a few metres away, so lamps, shop
 * windows and roof lines travel over the body as the car drives. Races only (they have fog, the showroom has none). Flake shows everywhere.
 */
import type * as THREE from 'three';

/** 0 night, 1 sunset, 2 day; sun direction in the world. Set once per race by env.ts. */
export const streetHour = { value: 0 }, streetSun = { value: [0, 1, 0] as [number, number, number] };

const FRAG = `
  float stFlake = 0.;
  {
    vec3 c = floor(vStLocal * 170.); stFlake = fract(sin(dot(c, vec3(12.99, 78.23, 37.72))) * 43758.55);
    float near = 1. - smoothstep(.3, .9, length(fwidth(vStLocal * 170.))); // grain only where a flake covers a pixel or more
    outgoingLight *= 1. + (stFlake - .5) * .5 * near;
  }
  #ifdef USE_FOG
  {
    vec3 N = normalize((vec4(normal, 0.) * viewMatrix).xyz), V = normalize(cameraPosition - vStWorld), R = reflect(-V, N);
    float low = smoothstep(.12, .78, vStWorld.y);
    outgoingLight *= mix(.5, 1., low); // the lower flanks see road
    float flat_ = max(length(R.xz), .2), far = 8. / flat_;
    vec3 q = vStWorld + R * far; float h = q.y, s = q.x * .83 + q.z * .56, F = .06 + .94 * pow(1. - max(dot(N, V), 0.), 4.);
    vec3 m = vec3(0.);
    if (stHour < .5) {
      // Soft, long shapes only: a hard or small pattern breaks up into specks on a curved body at this size
      float bay = fract(s / 4.6), pane = smoothstep(0., .25, bay) * (1. - smoothstep(.55, .85, bay));
      m += mix(vec3(1., .55, .18), vec3(1., .78, .5), pane) * (.12 + .5 * pane) * smoothstep(-.3, .9, h) * (1. - smoothstep(2.2, 4., h)); // shop fronts
      float l = abs(fract(s / 11.) - .5) * 11., lh = (h - 5.) * .45; m += vec3(1., .66, .3) * exp(-(l * l * 1.6 + lh * lh)) * 3.5; // street lamps
      float u = abs(fract((vStWorld.x + vStWorld.z) / 13.) - .5); m += vec3(1., .72, .4) * exp(-u * u * 90.) * smoothstep(.7, 1., R.y) * .7; // the lamp passing overhead
      m += vec3(.05, .08, .16) * smoothstep(0., .6, R.y); // night sky, so the deck is not black
      F = F * 1.2 + .03;
    } else {
      bool dusk = stHour < 1.5;
      float roof = 5. + 3.5 * fract(sin(floor(s / 9.) * 51.3) * 917.3), sky = smoothstep(roof - .15, roof + .15, h);
      float win = smoothstep(.3, .5, abs(fract(s / 3.2) - .5) * 2.) * smoothstep(.3, .5, abs(fract(h / 2.9) - .5) * 2.);
      vec3 wall = (dusk ? vec3(.5, .27, .16) : vec3(.62, .55, .45)) * (.55 + .5 * fract(sin(floor(s / 9.) * 17.1) * 331.7)) * (1. - .45 * win);
      vec3 up = mix(dusk ? vec3(1.5, .7, .35) : vec3(1.1, 1.25, 1.45), dusk ? vec3(.1, .14, .34) : vec3(.12, .28, .75), smoothstep(.02, .5, R.y));
      m = mix(wall, up, sky); m = mix(m, vec3(.05, .045, .04), smoothstep(.02, -.08, R.y)); // road under the horizon
      m += (dusk ? vec3(1., .55, .2) : vec3(1., .93, .8)) * pow(max(dot(R, stSun), 0.), 600.) * 14.;
      F *= .9;
    }
    outgoingLight += m * min(F, .8) * mix(.35, 1., low);
  }
  #endif
`;

/** Adds the street to a car's paint material. Keeps what the material's shader already does. */
export const streetPaint = <M extends THREE.Material>(mat: M): M => {
  const was = mat.onBeforeCompile, key = mat.customProgramCacheKey();
  mat.onBeforeCompile = (s, r) => {
    was.call(mat, s, r); s.uniforms.stHour = streetHour; s.uniforms.stSun = streetSun;
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vStWorld, vStLocal;').replace('#include <project_vertex>', '#include <project_vertex>\nvStLocal = transformed; vStWorld = (modelMatrix * vec4(transformed, 1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vStWorld, vStLocal;\nuniform float stHour; uniform vec3 stSun;').replace('#include <opaque_fragment>', FRAG + '#include <opaque_fragment>');
  };
  mat.customProgramCacheKey = () => `${key}|street`;
  return mat;
};
