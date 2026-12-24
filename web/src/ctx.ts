/** Shared by all modes: renderer, camera, post chain, quality tier, language. Lead-owned; other modules only read it. */
import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';

export const q = new URLSearchParams(location.search), test = q.has('auto');
export const $ = <T extends Element = HTMLElement>(s: string): T => document.querySelector<T>(s)!;
export const TR = navigator.language.startsWith('tr') || !navigator.language.startsWith('en');
export const touch = matchMedia('(pointer: coarse)').matches || q.has('touch');

/** phone: target 60 fps on an iPhone 16. ?tier=phone|desk forces one. */
export type Tier = 'phone' | 'desk';
export const tier: Tier = (q.get('tier') as Tier | null) ?? (touch ? 'phone' : 'desk');
export const QUALITY = { phone: { mirror: 512, msaa: 2, maxScale: 1.6, bloom: 0.5, heroCar: 'race' }, desk: { mirror: 768, msaa: 4, maxScale: 1.5, bloom: 1, heroCar: 'race' } } as const;
export const Q = QUALITY[tier];

export const r = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance' }); r.toneMapping = THREE.ACESFilmicToneMapping; r.info.autoReset = false; $('#view').append(r.domElement);
export const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(50, 1, 0.3, 2600);
const target = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: Q.msaa });
export const fx = new EffectComposer(r, target), bloom = new UnrealBloomPass(new THREE.Vector2(4, 4), 0.42, 0.55, 0.9);
fx.addPass(new RenderPass(scene, cam)); fx.addPass(bloom); fx.addPass(new OutputPass());
export const view = { scale: q.has('scale') ? Number(q.get('scale')) : Math.min(devicePixelRatio, Q.maxScale) };
export const fit = (): void => { const w = innerWidth, h = innerHeight; r.setPixelRatio(view.scale); r.setSize(w, h); fx.setPixelRatio(view.scale); fx.setSize(w, h); bloom.setSize(w * view.scale * Q.bloom, h * view.scale * Q.bloom); cam.aspect = w / h; cam.updateProjectionMatrix(); };
addEventListener('resize', fit); fit();

const shade = new THREE.CanvasTexture((() => { const c = document.createElement('canvas'); c.width = 128; c.height = 256; const x = c.getContext('2d')!; x.filter = 'blur(13px)'; x.fillStyle = '#000'; x.beginPath(); x.roundRect(27, 27, 74, 202, 18); x.fill(); return c; })());
/** Soft contact shadow that lies under a car. */
export const shadow = (): THREE.Mesh => { const m = new THREE.Mesh(new THREE.PlaneGeometry(3, 5.9), new THREE.MeshBasicMaterial({ map: shade, transparent: true, depthWrite: false, opacity: 0.95, polygonOffset: true, polygonOffsetFactor: -4 })); m.rotation.x = -Math.PI / 2; m.position.y = 0.03; m.renderOrder = 1; return m; };
