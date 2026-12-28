/**
 * What a car lays around itself at night: a contact shadow under the floor, red pooled on the wet road behind, a headlamp pool with a
 * cut-off ahead and two soft beams in the haze. No sheet of lit drops in the beam: seen from the front its noise drew hard white strokes.
 * One draw per car (premultiplied: the shadow darkens, the light adds), in car space (-Z forward), with no per-frame work beyond three numbers.
 */
import * as THREE from 'three';

export interface Glow { mesh: THREE.Mesh; brake: { value: number } }
/** time and rain are shared by every car. front and rear: where the lamps are along the car; track: half their spacing. */
export const carGlow = (front: number, rear: number, track: number, time: { value: number }, rain: boolean): Glow => {
  const pos: number[] = [], kind: number[] = [], idx: number[] = [];
  const quad = (x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, k: number, spread = 0): void => {
    const b = pos.length / 3; pos.push(x0 - spread, y1, z0, x1 + spread, y1, z0, x1, y0, z1, x0, y0, z1); kind.push(k, k, k, k); idx.push(b, b + 2, b + 1, b, b + 3, b + 2);
  };
  quad(-track - 0.45, track + 0.45, front - 0.55, rear + 0.45, 0.031, 0.031, 2); // contact shadow, first so that the red lies over it
  quad(-track - 1.1, track + 1.1, rear - 0.3, rear + 4.6, 0.033, 0.033, 0); // red on the road just behind
  quad(-1.6, 1.6, front - 17, front + 0.2, 0.028, 0.028, 1, 3.2); // white on the road ahead
  for (const s of [-1, 1]) { const b = pos.length / 3, x = s * track; // one beam from each lamp, falling to the road
    pos.push(x - 0.08, 0.66, front, x + 0.08, 0.66, front, x + s * 0.6 + 0.85, 0.12, front - 11, x + s * 0.6 - 0.85, 0.12, front - 11); kind.push(3, 3, 3, 3); idx.push(b, b + 2, b + 1, b, b + 3, b + 2); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aK', new THREE.Float32BufferAttribute(kind, 1)); g.setIndex(idx);
  const brake = { value: 0 };
  const m = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -6,
    uniforms: { uT: time, uB: brake, uW: { value: rain ? 1 : 0 }, uF: { value: front }, uR: { value: rear }, uX: { value: track } },
    vertexShader: 'attribute float aK; varying float vK, vD; varying vec3 p; void main(){ vK=aK; p=position; vec4 mv=modelViewMatrix*vec4(position,1.); vD=length(mv.xyz); gl_Position=projectionMatrix*mv; }',
    fragmentShader: `uniform float uT,uB,uW,uF,uR,uX; varying float vK, vD; varying vec3 p;
      float h(vec2 q){ return fract(sin(dot(q,vec2(12.99,78.23)))*43758.55); }
      float n(vec2 q){ vec2 i=floor(q), f=fract(q); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+1.),f.x), f.y); }
      void main(){ vec3 c=vec3(0.); float o=0.;
        if(vK>2.5){ float d=uF-p.z, u=clamp(d/11.,0.,1.), s=abs(p.x)-uX-u*.6, a=exp(-s*s/pow(.06+u*.6,2.)*1.6)*smoothstep(0.,.08,u)*pow(1.-u,1.5);
          a*=.7+.6*n(vec2(p.x*3.,d*.9+uT*5.)); // haze drifting through
          c=vec3(.45,.55,.8)*a*(.05+.09*uW)*smoothstep(3.5,7.5,vD); }
        else if(vK>1.5){ float x=abs(p.x)-uX, z=(p.z-(uF+uR)*.5)/((uR-uF)*.5);
          o=.82*(1.-smoothstep(-.12,.4,x))*(1.-smoothstep(.82,1.18,abs(z)));
          o=max(o,.93*exp(-x*x*14.)*(exp(-pow((p.z-uR+.55)*2.4,2.))+exp(-pow((p.z-uF-.75)*2.4,2.)))); } // where the tyres meet the road
        else if(vK<.5){ float d=p.z-uR, x=abs(p.x)-uX;
          float wob=(n(vec2(p.x*2.,d*2.6-uT*9.))-.5)*.16*uW*smoothstep(.2,2.,d), sx=x+wob;
          float a=exp(-sx*sx*mix(16.,30.,uW))*smoothstep(-.3,.1,d)*exp(-max(d,0.)*mix(1.2,.6,uW))*smoothstep(4.6,1.6,d); // one streak under each lamp, bent by the water
          a*=(.35+1.3*n(vec2(p.x*38.,d*7.-uT*11.)))*mix(1., .4+1.2*n(vec2(p.x*9.,d*2.-uT*7.)), .7); // broken by the road's grain
          a+=.12*exp(-x*x*3.)*smoothstep(1.1,.55,x)*exp(-max(d,0.)*1.1)*smoothstep(-.3,.4,d); // and the glow around it, gone before the sheet ends
          c=vec3(1.,.012,.008)*a*(.024+.035*uB)*(1.+.9*uW); }
        else { float d=uF-p.z, w=.3+d*.1, x=abs(p.x)-uX-d*.03, a=exp(-x*x/(w*w))*smoothstep(0.,1.6,d)*exp(-d*.14);
          float cut=1.-smoothstep(12.5,13.6,d-abs(p.x)*.35); // a sharp far edge, higher towards the kerb, as a dipped beam throws
          c=vec3(.55,.66,.92)*(a*(.14+.05*uW)+.05*exp(-pow((d-10.5)*.45,2.))*exp(-p.x*p.x*.35))*cut*smoothstep(2.,4.5,vD); }
        gl_FragColor=vec4(c,o); }`,
  });
  const mesh = new THREE.Mesh(g, m); mesh.renderOrder = 4; mesh.name = 'glow'; return { mesh, brake };
};
