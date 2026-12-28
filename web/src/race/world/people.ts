/**
 * The crowd's figures: eight real people (vinish.dev, CC BY 4.0) on Quaternius clips (CC0), baked by tools/people_bake.py.
 * Corners, vertices and bone matrices are read from data textures, so every person of one level of detail is one draw.
 */
import * as THREE from 'three';
import { HAZE, time } from './shader';
import { hr } from './hour';

export const CLIPS = ['walk', 'idle', 'talk', 'sit', 'sittalk', 'phone', 'lean', 'umbrella', 'play'] as const;
export type Clip = (typeof CLIPS)[number];
interface Meta { bones: number; frames: number; clips: Record<Clip, [number, number, number]>; stride: number[]; figures: string[]; lods: { verts: number; tris: number }[]; layers: number; bytes: number[]; }
/** Instanced attributes: iP place and heading, iA figure, clip (16 more: cheering), cycle position and size, iL light, iW where it comes from, iT clothing tint. */
export interface Crowd { m: THREE.Mesh; g: THREE.InstancedBufferGeometry; a: THREE.InstancedBufferAttribute[]; }
/** Each figure's shoulder joint in its rest pose, metres out and up, read off the bake: the cheering arms turn about it. */
const SHOULDER = [[0.185, 1.37], [0.188, 1.39], [0.176, 1.37], [0.175, 1.342], [0.168, 1.301], [0.17, 1.24], [0.158, 1.277], [0.166, 1.324]].map(p => new THREE.Vector2(...p));
const ATTR: [string, number][] = [['iP', 4], ['iA', 4], ['iL', 3], ['iW', 3], ['iT', 3]];
export const crowd = (material: THREE.Material, n: number, share?: Crowd): Crowd => {
  const g = new THREE.InstancedBufferGeometry(), a = share?.a ?? ATTR.map(([, z]) => new THREE.InstancedBufferAttribute(new Float32Array(n * z), z).setUsage(THREE.DynamicDrawUsage));
  ATTR.forEach(([k], i) => g.setAttribute(k, a[i])); g.instanceCount = 0; g.setDrawRange(0, 0);
  const m = new THREE.Mesh(g, material); m.frustumCulled = false; return { m, g, a };
};

const vertexShader = `precision highp usampler2D; attribute vec4 iP,iA; attribute vec3 iL,iW,iT; uniform sampler2D tv,tb; uniform usampler2D ti; uniform ivec2 size; uniform float wet,nt; uniform vec2 shoulder[8]; uniform vec3 clips[9]; // (three.js cannot fill an array of ivec3 from vectors)
  varying vec3 vC,vL,vK,vN,wP,vR; varying vec2 vU; varying vec3 vB; varying float vY; flat varying int vLayer; flat varying float vSeed;
  vec4 at(sampler2D t,int i){ return texelFetch(t,ivec2(i&2047,i>>11),0); }
  void main(){ int fig=int(iA.x),clip=int(iA.y); float cheer=clip>15?1.:0.; if(clip>15) clip-=16; int corner=fig*size.x+gl_VertexID,v=(fig*size.y+int(texelFetch(ti,ivec2(corner&2047,corner>>11),0).r))*4;
    vec4 A=at(tv,v),B=at(tv,v+1),C=at(tv,v+2),D=at(tv,v+3); int flag=int(D.w+.5);
    if(wet>.5&&clip==0&&fract(iA.w*91.7)<.65) clip=7;
    // phone, umbrella and lute belong to every figure and fold away when not in use
    if((flag==3&&clip!=5)||(flag==4&&clip!=7)||(flag==5&&clip!=8)){ gl_Position=vec4(0.); return; }
    ivec3 c=ivec3(clips[clip]); float f=fract(iA.z)*float(c.y),k=fract(f); int f0=int(f),row=fig*c.z; mat4x3 M=mat4x3(0.);
    for(int j=0;j<2;j++){ int bone=int((j==0?A.w:B.w)+.5); float w=j==0?C.z:1.-C.z; if(w<=0.) continue;
      for(int q=0;q<2;q++){ int t=(row+c.x+(f0+q)%c.y)*size_bones+bone*3; float ww=w*(q==0?1.-k:k); vec4 r0=at(tb,t),r1=at(tb,t+1),r2=at(tb,t+2);
        M+=mat4x3(vec3(r0.x,r1.x,r2.x)*ww,vec3(r0.y,r1.y,r2.y)*ww,vec3(r0.z,r1.z,r2.z)*ww,vec3(r0.w,r1.w,r2.w)*ww); } }
    vec3 p=M*vec4(A.xyz,1.),n=normalize(mat3(M)*B.xyz); 
    if(cheer>.5){ // both arms thrown up and pumped, a hop on the beat: bones 5-7 and 11-13 are the arms, turned about the shoulder
      int j0=int(A.w+.5),j1=int(B.w+.5); float arm=0.,sd=0.; if((j0>=5&&j0<=7)||(j0>=11&&j0<=13)){ arm+=C.z; sd=j0<8?-1.:1.; } if((j1>=5&&j1<=7)||(j1>=11&&j1<=13)){ arm+=1.-C.z; sd=j1<8?-1.:1.; }
      float beat=nt*(5.2+1.6*fract(iA.w*61.))+iA.w*400.,hop=max(0.,sin(beat));
      if(arm>0.){ int t=(row+c.x+f0%c.y)*size_bones+(sd<0.?15:33); vec4 S=vec4(shoulder[fig].x*sd,shoulder[fig].y,.024,1.); vec3 q0=vec3(dot(at(tb,t),S),dot(at(tb,t+1),S),dot(at(tb,t+2),S));
        float a=sd*arm*(2.35+.3*sin(beat*2.+sd)),ca=cos(a),sa=sin(a); mat2 R=mat2(ca,sa,-sa,ca); p.xy=q0.xy+R*(p.xy-q0.xy); n.xy=R*n.xy; }
      p.y+=hop*.07; }
    vY=p.y; p*=iA.w; float s=sin(iP.w),co=cos(iP.w);
    vec3 w=vec3(iP.x+p.x*co+p.z*s,iP.y+p.y,iP.z-p.x*s+p.z*co),N=vec3(n.x*co+n.z*s,n.y,-n.x*s+n.z*co); wP=w; vU=C.xy; vLayer=int(C.w+.5);
    // one person keeps one size, so it seeds what sets them apart
    vSeed=fract(iA.w*137.31+iA.x*.37); vR=A.xyz;
    // which part of the body: x head, y bare-skin candidates (head, neck, forearms, hands), z how deep in a crease between two bones (collar, cuff, waist, elbow, knee)
    int b0=int(A.w+.5),b1=int(B.w+.5); float w0=C.z; bool head=b0==4,bare=head||b0==3||b0==6||b0==7||b0==12||b0==13;
    bool cuff=(b0==7&&b1==6)||(b0==6&&b1==7)||(b0==13&&b1==12)||(b0==12&&b1==13),collar=(b0==3&&b1==2)||(b0==2&&b1==3)||(b0==4&&b1==3)||(b0==3&&b1==4);
    vB=vec3(head?1.:0.,bare?1.:0.,4.*w0*(1.-w0)*(cuff||collar?1.6:1.));
    vec3 col=D.rgb; bool screen=col.r<0.; if(screen) col=vec3(0.); if(flag==1) col*=iT; if(flag==2) col*=mix(vec3(1.),iT,.35); if(screen) vLayer=-1;
    // lamps from one side, sky from above, little from the wet ground; the lamp term is finished per pixel, where folds can bend it
    vec3 V=normalize(cameraPosition-w),L=normalize(iW+vec3(0.,1e-4,0.)); if(dot(N,V)<0.) N=-N; float lamp=length(iW),hemi=.62+.38*N.y;
    vL=iL*hemi; vK=iW; vN=N; vC=col;
    vL+=vec3(1.,.66,.36)*lamp*pow(clamp(1.-dot(N,V),0.,1.),3.)*max(0.,dot(-V,L)*.6+.4)*1.6;
    if(screen){ vL=vec3(1.); vC=vec3(.35,.5,.8); } else if(clip==5&&flag==0&&vY>1.25) vL+=vec3(.09,.115,.16)*max(0.,-n.z*.8+.2-n.y*.3);
    gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`;
const fragmentShader = `precision highp sampler2DArray; uniform sampler2DArray layers; varying vec3 vC,vL,vK,vN,wP,vR; varying vec2 vU; varying vec3 vB; varying float vY; flat varying int vLayer; flat varying float vSeed; ${HAZE}
  void main(){ if(vLayer<0){ gl_FragColor=vec4(haze(vC*vL,wP),1.); return; }
    bool face=vB.x>.5&&(vLayer==4||vLayer==8||vLayer==9||vLayer==12||vLayer==13||vLayer==15||vLayer>=18); // the bake's skin layers, with eyes, brows and mouth painted on
    vec3 tx=texture(layers,vec3(vU,vLayer)).rgb; if(face){ vec3 base=textureLod(layers,vec3(vU,vLayer),6.).rgb; tx=max(base+(texture(layers,vec3(vU,vLayer),-.8).rgb-base)*1.7,vec3(.01)); } // from the road the features shrink to a few pixels: held against the smaller mips
    vec3 c=vC*tx,N=normalize(vN),V=normalize(cameraPosition-wP); float lamp=length(vK); vec3 L=vK/max(lamp,1e-4),warm=vec3(1.,.6,.29)*lamp;
    float lum=dot(c,vec3(.3,.6,.1)); bool skin=face||(vB.y>.5&&c.r>c.b*1.3&&c.r>c.g*1.06&&lum>.02),hair=vB.x>.5&&!skin;
    // noise stuck to the body in its rest pose, so nothing swims as they walk
    vec2 q=vec2(vR.x+vR.z*.7,vR.y)+vSeed*7.; float crease=smoothstep(.25,1.,vB.z); vec3 lit; if(!skin) c=min(c,vec3(.46,.44,.41)); // white shoes and shirts are cloth, not lamps
    if(skin){ c*=mix(vec3(.95,.88,.83),vec3(.78,.66,.57),smoothstep(.45,.95,fract(vSeed*7.7))); c=mix(vec3(dot(c,vec3(.3,.6,.1))),c,.94); c*=.88+.24*texture2D(nz,q*2.3).g;
      // light bleeds a little past the edge of skin and turns red there; a soft shine; shade under brow, nose and chin
      float d=clamp((dot(N,L)+.45)/1.45,0.,1.); lit=vL+warm*(d*.66+.08)+warm*vec3(.06,.01,0.)*d*(1.-d)*2.; lit*=.72+.28*smoothstep(-.7,.25,N.y); lit+=vec3(.105,.08,.07)*(.6+.4*max(dot(N,V),0.)); // shop windows and wet ground: a face never goes black
      lit+=warm*pow(max(dot(N,normalize(L+V)),0.),9.)*.06/max(c.r,.15); }
    else if(hair){ float t=fract(vSeed*5.3); c*=t<.4?vec3(.5,.52,.56):t<.7?vec3(1.):t<.86?vec3(1.45,1.,.72):vec3(2.2,2.4,2.7); float st=texture2D(nz,vec2(q.x*9.,q.y*1.1)).b,band=pow(max(dot(N,normalize(L+V+vec3(0.,.35,0.))),0.),9.); c*=.45+1.1*st; lit=vL*.9+warm*(max(0.,dot(N,L))*.6+.08+band*st*2.2); }
    else{ // folds: the normal rocks up and down in long soft ridges, more of them where a limb bends
      float a=texture2D(nz,vec2(q.x*1.3,q.y*5.5)).g,b=texture2D(nz,vec2(q.x*3.+.4,q.y*2.2)).r; N=normalize(N+vec3((b-.5)*.9,(a-.5)*(.9+2.*crease),0.));
      // every coat its own dye: duller than it was bought, warmer, cooler or darker
      float h=fract(vSeed*3.1),g=dot(c,vec3(.3,.6,.1)); c=mix(vec3(g),c,.62+.3*fract(vSeed*11.)); c*=h<.25?vec3(1.12,1.,.84):h<.5?vec3(.84,.93,1.14):h<.7?vec3(.7,.7,.72):h<.85?vec3(1.04,1.1,.92):vec3(1.18,1.1,1.02);
      if(vY<.95&&fract(vSeed*17.)<.5) c=mix(c,vec3(dot(c,vec3(.3,.6,.1)))*(fract(vSeed*23.)<.5?vec3(.7,.75,.9):vec3(1.15,1.,.8)),.7); float knit=step(.7,fract(vSeed*13.))*sin(vR.y*260.)*.08; c*=(.82+.36*texture2D(nz,q*7.).b)*(1.+knit); c*=1.-.38*crease; c*=1.-.3*smoothstep(.35,1.,texture2D(nz,vec2(q.x*4.,q.y*.35)).b)*step(abs(N.z),.25); // cloth grain, shadow in the crease, a seam down the side
      float d=clamp((dot(N,L)+.25)/1.25,0.,1.); lit=(vL*(.85+.3*a))+warm*(d*d*1.35+.07)+(vL*.6+warm*(.2+.9*max(0.,dot(-V,L))))*pow(clamp(1.-dot(N,V),0.,1.),2.5); }
    lit+=vec3(1.,.66,.40)*pow(clamp(1.-dot(N,V),0.,1.),3.5)*RAIN*(.05+.10*max(dot(N,vec3(0.,1.,0.)),0.))/max(lum,.12); float ground=.62+.38*smoothstep(0.,.9,vY); gl_FragColor=vec4(haze(clamp(c*lit*ground,0.,4.),wP),1.); } /* capped: at a smoothed edge the varyings overshoot and one pixel came out thousands of times white */`;

/** Fetches the bake and fills the meshes in; until then they draw nothing. */
export class People {
  readonly material: THREE.ShaderMaterial[] = []; meta?: Meta;
  constructor(noise: THREE.Texture) {
    for (let i = 0; i < 2; i++) this.material.push(new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: vertexShader.replace('void main', 'uniform int size_bones; void main'), fragmentShader: fragmentShader.replace('RAIN', hr.rain ? '1.' : '0.'),
      uniforms: { nz: { value: noise }, wet: { value: hr.rain ? 1 : 0 }, nt: time, shoulder: { value: SHOULDER }, uT: time, tv: { value: null }, tb: { value: null }, ti: { value: null }, layers: { value: null }, size: { value: new THREE.Vector2() }, size_bones: { value: 0 }, clips: { value: CLIPS.map(() => new THREE.Vector3()) } } }));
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
