/**
 * The crowd's figures: eight real people (vinish.dev, CC BY 4.0) on Quaternius clips (CC0), baked by tools/people_bake.py.
 * Corners, vertices and bone matrices are read from data textures, so every person of one level of detail is one draw.
 */
import * as THREE from 'three';
import { HAZE, time } from './shader';

export const CLIPS = ['walk', 'idle', 'talk', 'sit', 'sittalk', 'phone', 'lean', 'umbrella', 'play'] as const;
export type Clip = (typeof CLIPS)[number];
interface Meta { bones: number; frames: number; clips: Record<Clip, [number, number, number]>; stride: number[]; figures: string[]; lods: { verts: number; tris: number }[]; layers: number; bytes: number[]; }
/** Instanced attributes: iP place and heading, iA figure, clip, cycle position and size, iL light, iW where it comes from, iT clothing tint. */
export interface Crowd { m: THREE.Mesh; g: THREE.InstancedBufferGeometry; a: THREE.InstancedBufferAttribute[]; }
const ATTR: [string, number][] = [['iP', 4], ['iA', 4], ['iL', 3], ['iW', 3], ['iT', 3]];
export const crowd = (material: THREE.Material, n: number, share?: Crowd): Crowd => {
  const g = new THREE.InstancedBufferGeometry(), a = share?.a ?? ATTR.map(([, z]) => new THREE.InstancedBufferAttribute(new Float32Array(n * z), z).setUsage(THREE.DynamicDrawUsage));
  ATTR.forEach(([k], i) => g.setAttribute(k, a[i])); g.instanceCount = 0; g.setDrawRange(0, 0);
  const m = new THREE.Mesh(g, material); m.frustumCulled = false; return { m, g, a };
};

const vertexShader = `precision highp usampler2D; attribute vec4 iP,iA; attribute vec3 iL,iW,iT; uniform sampler2D tv,tb; uniform usampler2D ti; uniform ivec2 size; uniform vec3 clips[9]; // (three.js cannot fill an array of ivec3 from vectors)
  varying vec3 vC,vL,wP; varying vec2 vU; varying float vY; flat varying int vLayer;
  vec4 at(sampler2D t,int i){ return texelFetch(t,ivec2(i&2047,i>>11),0); }
  void main(){ int fig=int(iA.x),clip=int(iA.y),corner=fig*size.x+gl_VertexID,v=(fig*size.y+int(texelFetch(ti,ivec2(corner&2047,corner>>11),0).r))*4;
    vec4 A=at(tv,v),B=at(tv,v+1),C=at(tv,v+2),D=at(tv,v+3); int flag=int(D.w+.5);
    // phone, umbrella and lute belong to every figure and fold away when not in use
    if((flag==3&&clip!=5)||(flag==4&&clip!=7)||(flag==5&&clip!=8)){ gl_Position=vec4(0.); return; }
    ivec3 c=ivec3(clips[clip]); float f=fract(iA.z)*float(c.y),k=fract(f); int f0=int(f),row=fig*c.z; mat4x3 M=mat4x3(0.);
    for(int j=0;j<2;j++){ int bone=int((j==0?A.w:B.w)+.5); float w=j==0?C.z:1.-C.z; if(w<=0.) continue;
      for(int q=0;q<2;q++){ int t=(row+c.x+(f0+q)%c.y)*size_bones+bone*3; float ww=w*(q==0?1.-k:k); vec4 r0=at(tb,t),r1=at(tb,t+1),r2=at(tb,t+2);
        M+=mat4x3(vec3(r0.x,r1.x,r2.x)*ww,vec3(r0.y,r1.y,r2.y)*ww,vec3(r0.z,r1.z,r2.z)*ww,vec3(r0.w,r1.w,r2.w)*ww); } }
    vec3 p=M*vec4(A.xyz,1.),n=normalize(mat3(M)*B.xyz); vY=p.y; p*=iA.w; float s=sin(iP.w),co=cos(iP.w);
    vec3 w=vec3(iP.x+p.x*co+p.z*s,iP.y+p.y,iP.z-p.x*s+p.z*co),N=vec3(n.x*co+n.z*s,n.y,-n.x*s+n.z*co); wP=w; vU=C.xy; vLayer=int(C.w+.5);
    vec3 col=D.rgb; bool screen=col.r<0.; if(screen) col=vec3(0.); if(flag==1) col*=iT; if(flag==2) col*=mix(vec3(1.),iT,.35);
    // lamps from one side, sky from above, little from the wet ground; a thin warm edge on wet cloth and hair against the lamp
    vec3 V=normalize(cameraPosition-w),L=normalize(iW+vec3(0.,1e-4,0.)); if(dot(N,V)<0.) N=-N; float lamp=length(iW),hemi=.62+.38*N.y;
    vL=iL*hemi+vec3(1.,.6,.29)*lamp*(max(0.,dot(N,L))*.9+.12); vC=col;
    vL+=vec3(1.,.66,.36)*lamp*pow(1.-max(0.,dot(N,V)),3.)*max(0.,dot(-V,L)*.6+.4)*1.6;
    if(screen){ vL=vec3(1.); vC=vec3(.35,.5,.8); } else if(clip==5&&flag==0&&vY>1.25) vL+=vec3(.22,.34,.62)*max(0.,-n.z*.8+.2-n.y*.3);
    gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`;
const fragmentShader = `precision highp sampler2DArray; uniform sampler2DArray layers; varying vec3 vC,vL,wP; varying vec2 vU; varying float vY; flat varying int vLayer; ${HAZE}
  void main(){ vec3 c=vC*texture(layers,vec3(vU,vLayer)).rgb; vec4 f=texture2D(nz,vec2(wP.x+wP.z,wP.y)*.9); c*=.82+.36*f.g; // grain of cloth and skin
    float ground=.62+.38*smoothstep(0.,.9,vY); gl_FragColor=vec4(haze(c*vL*ground,wP),1.); }`;

/** Fetches the bake and fills the meshes in; until then they draw nothing. */
export class People {
  readonly material: THREE.ShaderMaterial[] = []; meta?: Meta;
  constructor(noise: THREE.Texture) {
    for (let i = 0; i < 2; i++) this.material.push(new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: vertexShader.replace('void main', 'uniform int size_bones; void main'), fragmentShader,
      uniforms: { nz: { value: noise }, uT: time, tv: { value: null }, tb: { value: null }, ti: { value: null }, layers: { value: null }, size: { value: new THREE.Vector2() }, size_bones: { value: 0 }, clips: { value: CLIPS.map(() => new THREE.Vector3()) } } }));
  }
  async load(base: string): Promise<Meta> {
    const image = new Image(); image.src = `${base}people.webp`;
    const [meta, bin] = await Promise.all([fetch(`${base}people.json`).then(r => r.json() as Promise<Meta>), fetch(`${base}people.bin`).then(r => r.arrayBuffer()), image.decode()]);
    let o = 0; const cut = meta.bytes.map(n => { const b = bin.slice(o, o + n); o += n; return b; });
    const data = (b: ArrayBuffer, index: boolean): THREE.DataTexture => {
      const per = index ? 1 : 4, h = Math.ceil(b.byteLength / 2 / per / 2048), d = new Uint16Array(2048 * h * per); d.set(new Uint16Array(b));
      const t = new THREE.DataTexture(d, 2048, h, index ? THREE.RedIntegerFormat : THREE.RGBAFormat, index ? THREE.UnsignedShortType : THREE.HalfFloatType); if (index) t.internalFormat = 'R16UI'; t.needsUpdate = true; return t;
    };
    const c = document.createElement('canvas'); c.width = 256; c.height = 256 * meta.layers; const x = c.getContext('2d', { willReadFrequently: true })!; x.translate(0, c.height); x.scale(1, -1); x.drawImage(image, 0, 0); // layer 0 is the bottom square, rows bottom up
    const layers = new THREE.DataArrayTexture(new Uint8Array(x.getImageData(0, 0, c.width, c.height).data.buffer), 256, 256, meta.layers);
    layers.colorSpace = THREE.SRGBColorSpace; layers.wrapS = layers.wrapT = THREE.RepeatWrapping; layers.magFilter = THREE.LinearFilter; layers.minFilter = THREE.LinearMipmapLinearFilter; layers.generateMipmaps = true; layers.anisotropy = 4; layers.needsUpdate = true;
    const bones = data(cut[4], false);
    this.material.forEach((m, i) => {
      const u = m.uniforms; u.tv.value = data(cut[i * 2], false); u.ti.value = data(cut[i * 2 + 1], true); u.tb.value = bones; u.layers.value = layers;
      u.size.value.set(meta.lods[i].tris * 3, meta.lods[i].verts); u.size_bones.value = meta.bones * 3; CLIPS.forEach((k, j) => u.clips.value[j].set(meta.clips[k][0], meta.clips[k][1], meta.frames));
    });
    return (this.meta = meta);
  }
}
