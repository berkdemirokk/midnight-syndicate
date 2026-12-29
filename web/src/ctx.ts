/** Shared by all modes: renderer, camera, post chain, quality tier, language. Lead-owned; other modules only read it. */
import * as THREE from 'three';
import { LANG, TR } from './lang';
import { settings } from './screens/settings';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';

export const q = new URLSearchParams(location.search), test = q.has('auto');
export const $ = <T extends Element = HTMLElement>(s: string): T => document.querySelector<T>(s)!;
export { LANG, TR };
export type { Lang } from './lang/pick';
document.documentElement.lang = LANG; // CSS upper-casing and VoiceOver follow it
export const touch = matchMedia('(pointer: coarse)').matches || q.has('touch');

/** phone: target 60 fps on an iPhone 16. ?tier=phone|desk forces one. */
export type Tier = 'phone' | 'desk';
export const tier: Tier = (q.get('tier') as Tier | null) ?? (touch ? 'phone' : 'desk');
/** maxScale, sharp, saving: pixels drawn per point for the three picture settings. An iPhone 16 has three. */
export const QUALITY = { phone: { mirror: 896, msaa: 4, maxScale: 2.4, sharp: 3, saving: 1.5, bloom: 0.65, heroCar: 'race' }, desk: { mirror: 768, msaa: 4, maxScale: 1.5, sharp: 2, saving: 1.2, bloom: 1, heroCar: 'race' } } as const;
export const Q = QUALITY[tier];
/** The player asked for the high picture: every pixel of the screen, the large mirror and the full glow. */
export const high = (): boolean => settings.picture === 'sharp' && !settings.battery;

export const r = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance' }); r.toneMapping = THREE.ACESFilmicToneMapping; r.info.autoReset = false; $('#view').append(r.domElement);
export const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(50, 1, 0.3, 2600);
const target = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: Q.msaa, resolveDepthBuffer: false }); // nothing reads the depth back: one blit of two million pixels less a pass
export const fx = new EffectComposer(r, target), bloom = new UnrealBloomPass(new THREE.Vector2(4, 4), 0.42, 0.55, 0.9);
/** The finish, in the pass that tone maps anyway: speed blur, fine sharpening, a light grade. All zero leaves the picture as it was. */
const output = new OutputPass();
export const look = { uBlur: { value: 0 }, uGrade: { value: 0 }, uSharp: { value: 0 }, uSoft: { value: 0 }, uLens: { value: 0 }, uGrain: { value: 0 }, uTexel: { value: new THREE.Vector2() }, uKeep: { value: new THREE.Vector4(0.5, 0.35, 0.2, 0.2) } }; // uKeep: the player's car on screen, centre and half sizes
Object.assign(output.uniforms, look);
output.material.fragmentShader = `precision highp float; uniform sampler2D tDiffuse; uniform float uBlur,uGrade,uSharp,uSoft,uLens,uGrain; uniform vec2 uTexel; uniform vec4 uKeep; varying vec2 vUv;
#include <tonemapping_pars_fragment>
#include <colorspace_pars_fragment>
float outside(vec2 p){ return smoothstep(.85,1.5,length((p-uKeep.xy)/uKeep.zw)); }
void main(){
  vec3 c=texture2D(tDiffuse,vUv).rgb;
  vec2 away=vUv-vec2(.5,.55); float w=uBlur*smoothstep(.12,.62,length(away*vec2(1.,.8)))*(uBlur>0.?outside(vUv):0.);
  // A long lens wide open, for the start and the finish: the car and the road under its wheels stay sharp, the street behind melts into round discs
  float o=uLens>0.?uLens*outside(vUv)*smoothstep(.03,.3,abs(vUv.y-uKeep.y+uKeep.w*.6)):0.;
  if(o>.0008){ vec3 sum=c; float n=1., j=6.283*fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.0058)))); float asp=uTexel.y/uTexel.x;
    for(int i=0;i<20;i++){ float a=float(i)*2.39996+j, q=sqrt((float(i)+.5)/20.)*o; vec2 p=vUv+vec2(cos(a)/asp,sin(a))*q; vec3 t=min(texture2D(tDiffuse,p).rgb,vec3(6.)); float k=mix(.02,1.,outside(p))*(1.+min(dot(t,vec3(.33)),3.)); sum+=t*k; n+=k; } c=sum/n; }
  else if(w>.0008){ vec3 sum=c; float n=1., j=fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.0058)))); // jittered, so six taps do not show as six copies
    for(int i=1;i<7;i++){ vec2 p=vUv-away*w*((float(i)-j)/6.); float k=outside(p); sum+=texture2D(tDiffuse,p).rgb*k; n+=k; } c=sum/n; }
  else if(uSharp>0.){ // held between the neighbours, so an edge gets crisper without a halo
    vec3 a=texture2D(tDiffuse,vUv+vec2(uTexel.x,0.)).rgb, b=texture2D(tDiffuse,vUv-vec2(uTexel.x,0.)).rgb, d=texture2D(tDiffuse,vUv+vec2(0.,uTexel.y)).rgb, e=texture2D(tDiffuse,vUv-vec2(0.,uTexel.y)).rgb;
    c=clamp(c+(c-(a+b+d+e)*.25)*uSharp, min(c,min(min(a,b),min(d,e))), max(c,max(max(a,b),max(d,e))));
  }
  #ifdef ACES_FILMIC_TONE_MAPPING
  c=mix(ACESFilmicToneMapping(c),AgXToneMapping(c*1.7),uSoft); // the film curve alone burns lamps out and turns brick and leaves poster-hard; the softer one keeps colour in the lights and shapes in the dark
  #endif
  gl_FragColor=vec4(c,1.);
  #ifdef SRGB_TRANSFER
  gl_FragColor=sRGBTransferOETF(gl_FragColor);
  #endif
  if(uGrade>0.){ vec3 g=gl_FragColor.rgb; float l=dot(g,vec3(.2126,.7152,.0722));
    g=mix(g,g*g*(3.-2.*g),uGrade*smoothstep(.04,.3,l)); // the darks are left alone
    g=mix(vec3(dot(g,vec3(.2126,.7152,.0722))),g,1.+uGrade*.3);
    if(uGrade<.2) g*=mix(vec3(.88,.96,1.16),vec3(1.06,1.,.93),smoothstep(.05,.55,l)); // night (day and dusk grade harder): cool shadows under warm lamps
    g*=1.-.16*smoothstep(.45,1.05,length((vUv-.5)*vec2(1.25,1.15)));
    // film grain, finest in the darks, new every frame
    gl_FragColor.rgb=g+(fract(52.98*fract(dot(gl_FragCoord.xy+uGrain*61.,vec2(.0671,.0058))))-.5)*.022*(1.-l)*step(.0001,uGrain); }
}`;
output.needsSwap = false; // one target is enough: the second one of the chain is then never allocated
// One runaway pixel (an edge overshoot, a lamp's point in a gloss) is spread by the bloom into a milky veil over the whole picture: cap what goes into the glow
bloom.materialHighPassFilter.fragmentShader = bloom.materialHighPassFilter.fragmentShader.replace('0.0, 65504.0', '0.0, 16.0');
fx.addPass(new RenderPass(scene, cam)); fx.addPass(bloom); fx.addPass(output);
export const view = { scale: q.has('scale') ? Number(q.get('scale')) : Math.min(devicePixelRatio, Q.maxScale) };
export const fit = (): void => { const w = innerWidth, h = innerHeight; r.setPixelRatio(view.scale); r.setSize(w, h); fx.setPixelRatio(view.scale); fx.setSize(w, h); const glow = Math.min(view.scale, 1.6) * (high() ? 1 : Q.bloom); bloom.setSize(w * glow, h * glow); look.uTexel.value.set(1 / (w * view.scale), 1 / (h * view.scale)); // the glow keeps its size and cost whatever the sharpness
   cam.aspect = w / h; cam.updateProjectionMatrix(); };
addEventListener('resize', fit); fit();

const shade = new THREE.CanvasTexture((() => { const c = document.createElement('canvas'); c.width = 128; c.height = 256; const x = c.getContext('2d')!; x.filter = 'blur(13px)'; x.fillStyle = '#000'; x.beginPath(); x.roundRect(27, 27, 74, 202, 18); x.fill(); return c; })());
/** Soft contact shadow that lies under a car. */
export const shadow = (): THREE.Mesh => { const m = new THREE.Mesh(new THREE.PlaneGeometry(3, 5.9), new THREE.MeshBasicMaterial({ map: shade, transparent: true, depthWrite: false, opacity: 0.95, polygonOffset: true, polygonOffsetFactor: -4 })); m.rotation.x = -Math.PI / 2; m.position.y = 0.03; m.renderOrder = 1; return m; };
