/**
 * The light a car lays around itself: red pooled on the wet road behind it, two headlamp fans ahead and, in rain, the drops lit in those beams.
 * One additive draw per car, in car space (-Z forward), so it follows the car with no per-frame work beyond three numbers.
 */
import * as THREE from 'three';

export interface Glow { mesh: THREE.Mesh; brake: { value: number } }
/** time and rain are shared by every car. front and rear: where the lamps are along the car; track: half their spacing. */
export const carGlow = (front: number, rear: number, track: number, time: { value: number }, rain: boolean): Glow => {
  const pos: number[] = [], kind: number[] = [], idx: number[] = [];
  const quad = (x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, k: number, spread = 0): void => {
    const b = pos.length / 3; pos.push(x0 - spread, y1, z0, x1 + spread, y1, z0, x1, y0, z1, x0, y0, z1); kind.push(k, k, k, k); idx.push(b, b + 2, b + 1, b, b + 3, b + 2);
  };
  quad(-2.6, 2.6, rear - 0.7, rear + 6.5, 0.026, 0.026, 0); // red on the road behind
  quad(-1.6, 1.6, front - 17, front + 0.2, 0.028, 0.028, 1, 3.2); // white on the road ahead
  if (rain) for (const x of [-track, track]) quad(x - 0.12, x + 0.12, front - 9, front, 0.62, 0.62, 2, 1.5); // the beam itself, only drops show it
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('aK', new THREE.Float32BufferAttribute(kind, 1)); g.setIndex(idx);
  const brake = { value: 0 };
  const m = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -6,
    uniforms: { uT: time, uB: brake, uW: { value: rain ? 1 : 0 }, uF: { value: front }, uR: { value: rear }, uX: { value: track } },
    vertexShader: 'attribute float aK; varying float vK; varying vec3 p; void main(){ vK=aK; p=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `uniform float uT,uB,uW,uF,uR,uX; varying float vK; varying vec3 p;
      float h(vec2 q){ return fract(sin(dot(q,vec2(12.99,78.23)))*43758.55); }
      float n(vec2 q){ vec2 i=floor(q), f=fract(q); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+1.),f.x), f.y); }
      void main(){ vec3 c;
        if(vK<.5){ float d=p.z-uR, x=abs(p.x)-uX;
          float a=exp(-x*x*(2.2+3.*uW))*smoothstep(-.7,.1,d)*exp(-max(d,0.)*mix(.85,.42,uW)) + .25*exp(-p.x*p.x*.5-d*d*.4);
          a*=smoothstep(6.4,2.5,d); // gone before the sheet's end, so no edge shows
          a*=mix(1., .25+1.5*n(vec2(p.x*11.,d*2.3-uT*9.))*n(vec2(p.x*4.,d*.7)), mix(.45,.85,uW)); // the wet road breaks the pool into streaks
          c=vec3(1.,.012,.01)*a*(.052+.16*uB)*(1.+.7*uW); }
        else { float d=uF-p.z, w=.32+d*.11, x=abs(p.x)-uX-d*.03, a=exp(-x*x/(w*w))*smoothstep(0.,1.6,d)*exp(-d*.17);
          if(vK<1.5) c=vec3(.5,.62,.9)*a*(.11+.05*uW)*smoothstep(17.,11.,d);
          else { float drops=pow(n(vec2(p.x*26.,p.z*3.+uT*31.)),7.); c=vec3(.6,.72,1.)*a*(drops*1.4+.025)*smoothstep(9.,4.,d); } }
        gl_FragColor=vec4(c,1.); }`,
  });
  const mesh = new THREE.Mesh(g, m); mesh.renderOrder = 4; mesh.name = 'glow'; return { mesh, brake };
};
