/** The bridge's own light: cables, hangers, portal outlines and deck lamps as glowing ribbons in one instanced draw, never thinner than a few pixels,
 *  bright enough for the bloom to catch, with a slow colour wave running along the span. */
import * as THREE from 'three';
import { time } from './shader';

/** show: phase of the colour wave, or below 0 for the lamp's own colour. w: width in metres. bead: metres between lamps, 0 a solid line. fade: how much it dims upwards. */
export interface Span { a: THREE.Vector3; b: THREE.Vector3; c?: [number, number, number]; show?: number; w: number; k: number; bead?: number; fade?: number; }

/** Shared with the tower wash, so light and washed stone turn together. */
export const WAVE = `vec3 pal(float i){ return i<.5?vec3(.04,.16,1.):(i<1.5?vec3(.85,.02,.72):(i<2.5?vec3(1.,.02,.05):vec3(.78,.84,1.))); }
  vec3 wave(float p,float t){ float k=fract(t*.045+p)*4.,i=floor(k); return mix(pal(i),pal(mod(i+1.,4.)),smoothstep(.25,1.,k-i)); }`;

export const span = (spans: Span[]): THREE.Mesh => {
  const g = new THREE.InstancedBufferGeometry(), at = (n: string, size: number, f: (s: Span) => number[]): void => { g.setAttribute(n, new THREE.InstancedBufferAttribute(new Float32Array(spans.flatMap(f)), size)); };
  g.setAttribute('position', new THREE.Float32BufferAttribute([-1, 0, 0, 1, 0, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = spans.length;
  at('aA', 3, s => s.a.toArray()); at('aB', 3, s => s.b.toArray()); at('aC', 3, s => s.c ?? [1, 1, 1]); at('aS', 4, s => [s.show ?? -1, s.w, s.k, s.fade ?? 0]); at('aD', 1, s => [s.bead ?? 0]);
  const m = new THREE.ShaderMaterial({
    uniforms: { uT: time }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
    vertexShader: `attribute vec3 aA,aB,aC; attribute vec4 aS; attribute float aD; uniform float uT; varying vec3 vC; varying vec2 vU; varying float vD; ${WAVE}
      void main(){ vec3 p=mix(aA,aB,position.y), to=cameraPosition-p, d=normalize(aB-aA), side=normalize(cross(d,to)+vec3(1e-5)); float far=length(to), w=max(aS.y,far*.0050); /* some three pixels of a phone picture at any distance: thinner ribbons break into dashes */
        vec3 c=aC; bool hung=aS.w>0.; /* hangers and legs: shorter waves, and a pulse running along them */
        if(aS.x>=0.) c*=hung?wave(aS.x+p.x/330.,uT*2.)*(.55+.9*pow(.5+.5*sin(p.x*.042-uT*2.1+position.y*2.4),2.)):wave(aS.x+p.x/900.,uT);
        vC=c*aS.z*sqrt(min(1.,aS.y*1.7/w))*exp(-far*.00045) /* widened far off, so dimmed: ribbons that pile up stay coloured, not white */*(1.-aS.w*position.y); vU=vec2(position.x, position.y*length(aB-aA)/max(aD,1e-3)); vD=aD;
        gl_Position=projectionMatrix*viewMatrix*vec4(p+side*position.x*w,1.); }`,
    fragmentShader: `varying vec3 vC; varying vec2 vU; varying float vD;
      void main(){ float x=vU.x*vU.x, a=exp(-x*9.)+.3*max(0.,1.-x); if(vD>0.){ float f=max(fwidth(vU.y),.001); a*=mix(.45+1.5*smoothstep(.5,.1,abs(fract(vU.y)-.5)), 1., min(1.,f*2.)); } gl_FragColor=vec4(vC*a,1.); }`,
  });
  const s = new THREE.Mesh(g, m); s.frustumCulled = false; s.renderOrder = 1; return s;
};
