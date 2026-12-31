/** GLSL shared by every surface of the city: one sky, one haze, one set of street lamps, so nothing looks lit by another scene. */
import { HUE } from './span';
import * as THREE from 'three';
import { LAMP_D, LAMP_I, LAMP_RGB, LAMP_Y, WHITE, type Cell, type Layout } from './kit';
import { BOARD, BRICK, CONCRETE, PANE, ROOM, vegAtlas } from './atlas';
import { hourOf, hr, shBox, shMap, vec } from './hour';
import type { PlaceId, Time } from '../place';
export { shBox, shMap };

const f = (n: number): string => n.toFixed(4);
/** Tileable value noise: R broad, G medium, B fine, A another broad field. One fetch replaces a loop of hashes. */
export const noise = ((): THREE.DataTexture => {
  const N = 256, d = new Uint8Array(N * N * 4); let s = 11; const r = (): number => ((s = (s * 16807) % 2147483647) / 2147483647);
  const field = (cells: number, oct: number): Float32Array => { const o = new Float32Array(N * N); let amp = 0.5, sum = 0; for (let k = 0; k < oct; k++, cells *= 2, amp *= 0.5) { const g = Array.from({ length: cells * cells }, r), sm = (x: number): number => x * x * (3 - 2 * x); sum += amp;
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const u = (x * cells) / N, v = (y * cells) / N, i = Math.floor(u), j = Math.floor(v), a = sm(u - i), b = sm(v - j), q = (p: number, w: number): number => g[(w % cells) * cells + (p % cells)]; o[y * N + x] += amp * ((q(i, j) * (1 - a) + q(i + 1, j) * a) * (1 - b) + (q(i, j + 1) * (1 - a) + q(i + 1, j + 1) * a) * b); } } return o.map(v => v / sum); };
  [field(4, 5), field(16, 3), field(64, 2), field(4, 4)].forEach((q, c) => { for (let i = 0; i < N * N; i++) d[i * 4 + c] = Math.max(0, Math.min(255, ((q[i] - 0.5) * 1.5 + 0.5) * 255)); });
  const t = new THREE.DataTexture(d, N, N); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.needsUpdate = true; return t;
})();
export const time = { value: 0 }, inMirror = { value: 0 };

export const NIGHT_HAZE = `
  uniform sampler2D nz;
  vec3 dusk(vec3 v){ float y=max(v.y,0.); return mix(vec3(.010,.022,.072),vec3(.0012,.0034,.0180),pow(y,.42))+vec3(.070,.032,.030)*exp(-y*11.); }
  vec3 skyBase(vec3 v){ return dusk(v)+vec3(.012,.016,.026)*pow(max(dot(v,vec3(-.565,.328,-.757)),0.),5.); }
  float hazeOf(float d){ return 1.-exp(-pow(d*.00175,1.2)); }
  // The player's dipped beams on what stands ahead: walls, kerbside things, signs. From the camera, which rides behind the car, so no uniform; the road has its own pool.
  float beams(vec3 v,float y){ vec2 f=-vec2(viewMatrix[0][2],viewMatrix[2][2]); f/=length(f)+1e-4; float a=dot(v.xz,f)-6.,s=(v.x*f.y-v.z*f.x)/(1.6+max(a,0.)*.34);
    return smoothstep(1.,8.,a)*exp(-s*s)/(1.+a*a*.0011)*smoothstep(.12,.5,y)*mix(1.,.16,smoothstep(1.2,3.2,y)); }
  vec3 haze(vec3 c,vec3 wp){ vec3 v=wp-cameraPosition; float d=length(v); c+=min(c,vec3(.35))*vec3(2.7,2.75,2.9)*beams(v,wp.y); return mix(c,dusk(v/d)*.8+vec3(.015,.018,.032)*exp(-max(wp.y,0.)/16.),hazeOf(d)); }`;
/** Sky and haze of the hour. A live binding: materials read it when they are built, after setHour(). */
export let HAZE = NIGHT_HAZE;
const sunHaze = (): string => {
  const S = hr.dir, flat = Math.hypot(S[0], S[2]), dusk = hr.time === 'sunset';
  return `
  uniform sampler2D nz;
  const vec3 SUND=${vec(S)},SUNC=${vec(hr.col)},SKYA=${vec(hr.sky)},GNDA=${vec(hr.ground)};
  vec3 dusk(vec3 v){ float y=max(v.y,0.),to=max(dot(v.xz/(length(v.xz)+1e-4),vec2(${(S[0] / flat).toFixed(4)},${(S[2] / flat).toFixed(4)})),0.);
    ${dusk ? `vec3 c=mix(mix(vec3(.50,.22,.30),vec3(1.05,.38,.07),to*to),vec3(.42,.24,.36),smoothstep(.02,.20,y)); c=mix(c,vec3(.065,.09,.26),smoothstep(.10,.42,y)); return mix(c,vec3(.022,.038,.13),smoothstep(.36,.85,y));`
      : `vec3 c=mix(vec3(.56,.68,.82),vec3(.16,.37,.78),smoothstep(0.,.17,y)); c=mix(c,vec3(.025,.11,.46),smoothstep(.10,.55,y)); return c+vec3(.14,.11,.06)*to*to*(1.-y);`} }
  vec3 skyBase(vec3 v){ float m=max(dot(v,SUND),0.); return dusk(v)+${dusk ? 'vec3(1.,.45,.12)*(pow(m,7.)*.22+pow(m,120.)*.55)' : 'vec3(1.,.9,.7)*(pow(m,8.)*.12+pow(m,200.)*.6)'}; }
  float hazeOf(float d){ return 1.-exp(-pow(d*${hr.hz.toFixed(5)},1.2)); }
  // A photograph's colours, not a paint box's: they are pulled towards grey before the air is laid over them
  vec3 haze(vec3 c,vec3 wp){ vec3 v=wp-cameraPosition; float d=length(v); v/=d; c=mix(vec3(dot(c,vec3(.2126,.7152,.0722))),c,${dusk ? '.94' : '.93'}); return mix(c,dusk(vec3(v.x,max(v.y,0.)*.4,v.z))*.85+SUNC*.015*pow(max(dot(v,SUND),0.),4.),hazeOf(d)*.85); }`;
};
/** Rain thickens the air and greys the glow of the town in it. */
const rainHaze = (): string => NIGHT_HAZE.replace('d*.00175', 'd*.0031').replace('dusk(v/d)*.8+vec3(.015,.018,.032)', 'dusk(v/d)*.9+vec3(.018,.028,.054)');
/** Snow: thick pale air, the town's glow scattered white. */
const snowHaze = (): string => NIGHT_HAZE.replace('d*.00175', 'd*.0026').replace('dusk(v/d)*.8+vec3(.015,.018,.032)', 'dusk(v/d)*.95+vec3(.05,.056,.072)');
export const setHour = (t: Time, rain = false, snow = false, place?: PlaceId): void => { hourOf(t, rain, snow, place); HAZE = hr.snow ? snowHaze() : hr.sun ? sunHaze() : rain ? rainHaze() : NIGHT_HAZE; };
/** Sunlight for the shaders that can carry the shadow map (uniforms shMap, shBox): needs HAZE before it. Empty at night. */
export const sunGLSL = (): string => !hr.sun ? '' : `
  uniform sampler2D shMap; uniform vec4 shBox;
  float sunLit(vec3 p){ vec2 h=texture2D(shMap,(p.xz-shBox.xy)*shBox.zw).rg*32.,l=smoothstep(vec2(-.35),vec2(.08),p.y-h); float dapple=smoothstep(.40,.64,texture2D(nz,vec2(p.x+p.y*.6,p.z-p.y*.4)*.11).g); return l.x*mix(.3+.7*dapple,1.,l.y); }
  vec3 ambient(vec3 n){ return mix(GNDA,SKYA,n.y*.5+.5)+GNDA*SUNC*.12*(1.-max(n.y,0.))+SUNC*vec3(.075,.058,.042)*max(-dot(n.xz,SUND.xz),0.); /* a wall turned from the sun faces the sunlit one across the street */ }`;
/** Street lamps from track coordinates: x metres right of the centre line, y metres along the lap. */
export const lampGLSL = (l: Layout): string => `
  const vec3 LAMP=vec3(${LAMP_RGB.map(x => f(x * hr.lamp * (l.place.street.wild ? 0 : 1))).join()}); // a mountain road has no street lamps
  float lampRow(float s,float o){ return mod(s-o+${f(l.sp / 2)},${f(l.sp)})-${f(l.sp / 2)}; }
  float lampGround(vec2 q){ float a=lampRow(q.y,6.),b=lampRow(q.y,${f(6 + l.sp / 2)}),h=${f(LAMP_Y)}; vec2 r=vec2(q.x+${f(LAMP_D)},q.x-${f(LAMP_D)});
    vec2 e=vec2(r.x*r.x+a*a,r.y*r.y+b*b)+h*h; vec2 k=h*${f(LAMP_I)}/(e*sqrt(e)); return k.x+k.y; }
  float lampWall(float s,float o,float y,float w){ float a=lampRow(s,o),h=y-${f(LAMP_Y)},e=w*w+a*a+h*h; return w*${f(LAMP_I)}/(e*sqrt(e)); }`;

/** Detail drawn onto the dressing itself, no triangle or texel added: relief, courses, wear and wet on plain walls, a room behind shop glass, blinds in dark panes. */
/** Snow lying on whatever faces up (sills, kerbs, roofs, awnings, the tops of things), thinner in patches; glass and gloss stay clear. */
const SNOW_DUST = `{ float up=smoothstep(.55,.88,Nf.y)*(1.-step(.02,vG))*(1.-room), dab=smoothstep(.32,.62,texture2D(nz,wP.xz*.19).g*.7+texture2D(nz,wP.xz*.031).r*.5); c=mix(c,vec3(.80,.84,.93)*max(vC,vec3(.05,.055,.07)),up*dab*.92); }`;
const box = (c: Cell): string => `vec4(${c.map(x => x.toFixed(5)).join()})`;
const surfaceGLSL = (): string => `
  float inCell(vec4 c){ vec2 s=step(c.xy-.0002,vU)*step(vU,c.zw+.0002); return s.x*s.y; }
  float groove(float v,float p){ float d=abs(fract(v/p+.5)-.5)*p, f=max(fwidth(v),.004); return clamp((.016-d)/f+.5,0.,1.)*min(1.,.05/f); }
  // Factor on the colour of an upright plain or concrete face; 1 anywhere else
  vec3 wall(vec3 N,float pale){ float w=(1.-smoothstep(.2,.4,abs(N.y)))*max(inCell(${box(WHITE)}),inCell(${box(CONCRETE)}))*(1.-step(.02,vG)); vec2 q=vec2(dot(wP.xz,normalize(vec2(-N.z,N.x)+1e-5)),wP.y);
    vec4 a=texture2D(nz,q*.11), b=texture2D(nz,(q+vec2(.02,.06))*.11); float near=1.-smoothstep(35.,85.,distance(cameraPosition,wP));
    float f=1.+((a.b-b.b)*.32+(a.g-b.g)*.38)*near+(a.b-.5)*.09*near;
    f*=1.-.21*smoothstep(.58,.84,texture2D(nz,q*vec2(.23,.011)).g)*(.4+a.r); // rain has carried dirt down the wall
    float worn=smoothstep(.63,.66,a.r*.65+a.g*.35); vec3 k=mix(vec3(1.),vec3(.86,.83,.78),worn); // where the render has been patched
    float low=(1.-smoothstep(3.6,3.9,q.y))*near, row=floor(q.y/.44); // the street floor is laid in blocks
    f*=1.+low*(.22*groove(q.y-.035,.44)-.28*max(groove(q.y,.44),groove(q.x+row*.47,.94))+(fract(sin(row*17.3+floor((q.x+row*.47)/.94)*41.7)*437.5)-.5)*.09);
    float foot=1.-smoothstep(.25,1.3,q.y+(a.g-.5)*.9); f*=1.-${hr.rain ? '.42' : '.24'}*foot;
    float fade=smoothstep(.42,.78,texture2D(nz,q*.031).b)*near; k*=mix(vec3(1.),vec3(1.05,1.03,.99),fade*.55); f*=1.-.10*smoothstep(.55,.8,texture2D(nz,q*vec2(.9,.05)).r)*smoothstep(1.5,6.,q.y)*near; // paint washed out in patches, thin streaks run down from the sills
    // the grain of the render and big soft mottling, on pale paint and painted boards too (the noise is soft, so it is pushed hard)
    float up=1.-smoothstep(.2,.4,abs(N.y)),mw=up*max(w,inCell(${box(BOARD)}))*near, grain=clamp((.82+.36*texture2D(nz,q*.83).g)*(.72+.56*texture2D(nz,q*.047).r),.7,1.2);
    return mix(vec3(1.),f*k,w*(1.-.5*pale))*mix(1.,grain,mw); } // white paint shows every stain at full strength, so it gets fewer
  // Old brick keeps its size on any wall: the picture is 1.2 by 2.4 metres, repeated, however large the face it is put on
  uniform sampler2D veg;
  vec4 face(vec3 N){ if(vU.x>1.) return texture2D(veg,vU-vec2(1.,0.)); /* the vegetation cards */ vec4 c=${box(BRICK)}; if(inCell(c)<.5||abs(N.y)>.5) return texture2D(map,vU); vec2 k=vec2(1.2,2.4), q=vec2(dot(wP.xz,normalize(vec2(-N.z,N.x))),wP.y)/k; return textureGrad(map,c.xy+(.03+.94*fract(q))*(c.zw-c.xy),dFdx(q)*(c.zw-c.xy),dFdy(q)*(c.zw-c.xy)); }
  // Shop glass: the drawn room stands a metre behind it, so it slides as the car goes by; past its edge is the side of the room
  vec4 behind(vec3 N,out float room,out float edge){ vec4 c=${box(ROOM[0])}; room=inCell(c); if(room<.5){ c=${box(ROOM[1])}; room=inCell(c); } if(room<.5){ c=${box(ROOM[2])}; room=inCell(c); }
    vec3 d1=dFdx(wP),d2=dFdy(wP); vec2 t1=dFdx(vU),t2=dFdy(vU); vec3 p1=cross(N,d1),p2=cross(d2,N); float det=dot(d1,p2); edge=0.;
    if(room<.5||abs(det)<1e-10) return face(N);
    vec3 E=normalize(wP-cameraPosition), off=(E/max(abs(dot(E,N)),.3)+N*sign(-dot(E,N)))*1.1*smoothstep(.2,.65,abs(dot(E,N)));
    vec2 u=(c.xy+c.zw)*.5+(vU-(c.xy+c.zw)*.5)*.86+vec2(dot(p2*t1.x+p1*t2.x,off),dot(p2*t1.y+p1*t2.y,off))/det;
    vec2 over=max(max(c.xy-u,u-c.zw),0.)/(c.zw-c.xy); edge=smoothstep(0.,.09,max(over.x,over.y));
    return textureGrad(map,c.zw-abs(mod(u-c.xy,2.*(c.zw-c.xy))-(c.zw-c.xy)),t1,t2); }
  // Some of the dark windows have a blind drawn part of the way, each floor and bay its own
  float blind(vec3 N){ vec4 c=${box(PANE[1])}; if(inCell(c)<.5) return 0.; vec2 t=(vU-c.xy)/(c.zw-c.xy); float h=fract(sin(dot(floor(vec2(dot(wP.xz,normalize(vec2(-N.z,N.x)+1e-5))/1.9,wP.y/3.1)),vec2(12.99,78.23)))*43758.5);
    return step(1.-max(h-.45,0.)*1.7,t.y)*(.78+.22*step(.35,fract(wP.y*9.))); }`;

/** Houses stand level on a slope: hills.ts adds hlLev, metres, to the rise of the land (kit.ts packs it in gloss.w). */
const LEVEL = 'float hlLev=0.; float levelOf(float w){ return w>0.?(w*255.-128.)/64.:0.; }';
/** By day and at sunset the vertices hold the plain colour and the sun is worked out here. A colour 8 or more bright is something that burns (lit sign, lamp). */
const sunVertex = `attribute vec4 color; attribute vec4 gloss; ${LEVEL} uniform float uT; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG,vE,vO;
  void main(){ hlLev=levelOf(gloss.w); vU=uv; float m=color.a*color.a*16.; vE=step(7.9,m); vC=color.rgb*(m-8.*vE); vN=normal; vG=gloss.x; vO=gloss.z; vec4 w=modelMatrix*vec4(position,1.); if(gloss.y>0.){ float f=w.x*.7+w.z*.9; w.xyz+=gloss.y*.5*vec3(sin(uT*1.9+f)+.5*sin(uT*4.3+f*2.7),.35*sin(uT*2.7+f*1.6),cos(uT*1.6+f)+.5*sin(uT*5.1+f*2.1)); } wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`;
const sunFragment = (): string => `uniform sampler2D map; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG,vE,vO; ${HAZE} ${sunGLSL()} ${surfaceGLSL()}
  void main(){ if(vO>0.){ gl_FragColor=vec4(haze(vec3(.022,.021,.032),wP),vO); return; } vec3 Nf=normalize(vN+1e-3); float room,edge; vec4 t=behind(Nf,room,edge); t.rgb*=1.-.55*edge; float shade=blind(Nf); float a=clamp((t.a-.42)/max(fwidth(t.a),.001)+.5,0.,1.); if(a<.04) discard; vec3 A=t.rgb*min(vC,vec3(.74)); vec4 gr=texture2D(nz,vec2(wP.x+wP.z,wP.y*1.7)*.043); float pale=smoothstep(.34,.62,dot(vC,vec3(.3333))); A*=mix(.66+.38*gr.g+.30*gr.r,1.,max(max(smoothstep(120.,300.,distance(cameraPosition,wP)),min(1.,vG*1.5)),pale*.75));
    vec3 V=normalize(cameraPosition-wP),N=normalize(vN+1e-3); if(dot(N,V)<0.) N=-N; float leaf=step(.4375,vU.x)*step(vU.x,.6875)*step(.25,vU.y)*step(vU.y,.5);
    A*=mix(vec3(1.),vec3(.74,.92,.72),leaf); A=mix(A,vec3(dot(A,vec3(.3333)))*vec3(1.,.96,.9),.35*room*(1.-vE)); A*=wall(Nf,pale)*(1.-.5*room*(1.-vE))*(1.-.42*room*smoothstep(2.1,3.5,wP.y)); /* by day a shop is darker than the street: its glass shows more of the street than of the room */ /* the head of a shop window lies in the shade of what hangs over it */ A*=mix(vec3(1.),vec3(.87,.82,.75),pale*(1.-leaf)*(1.-.5*abs(Nf.y))); /* white walls bleach flat under this sun */ A=mix(A,vec3(.42,.38,.30),shade); float gl=max(vG*(1.-shade),room*.74); float lit=sunLit(wP+N*.35),ndl=max((dot(N,SUND)+.45*vG)/(1.+.45*vG),0.); /* paint and sheet metal turn into shade gradually */ ndl=mix(ndl,.35+.45*abs(dot(N,SUND))+.5*pow(max(dot(-V,SUND),0.),3.),leaf);
    vec3 c=A*(ambient(N)*(.5+.5*smoothstep(0.,3.2,wP.y))+SUNC*ndl*lit*(.82+.18*smoothstep(.1,1.1,wP.y)));
    if(gl>.01){ vec3 R=reflect(-V,N); float fr=.05+.95*pow(1.-clamp(dot(N,V),0.,1.),4.); fr=max(fr,.3*step(.75,gl)); /* a pane shows the sky over the roofs opposite, and their shaded fronts below that */ c+=mix(GNDA*.6,skyBase(R),smoothstep(-.02,.3,R.y+(gr.b-.5)*.35*(1.-.85*step(.75,gl))))*fr*gl*.7+SUNC*pow(max(dot(R,SUND),0.),60.)*lit*gl*.15;
      c+=SKYA*room*.22*smoothstep(.62,.95,texture2D(nz,vec2(wP.x+wP.z+wP.y*.8,wP.y*.1)*.06).g); /* the glass itself: bright patches that lie on it, not in the room */ }
    c=mix(c,t.rgb*vC,vE);
    gl_FragColor=vec4(haze(c,wP),a); }`;

/** Everything whose light is baked into its vertices. `gloss` adds a night-street reflection for glass and car paint. */
/** air: share of the night's haze this surface takes (the boats out on the strait must read from far off). */
export const dressMaterial = (map: THREE.Texture, air = 1): THREE.ShaderMaterial => new THREE.ShaderMaterial({
  uniforms: { map: { value: map }, veg: { value: vegAtlas() }, nz: { value: noise }, uT: time, shMap, shBox }, side: THREE.DoubleSide, alphaToCoverage: true,
  vertexShader: hr.sun ? sunVertex : `attribute vec4 color; attribute vec4 gloss; ${LEVEL} uniform float uT; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG,vO;
    void main(){ hlLev=levelOf(gloss.w); vU=uv; vC=color.rgb*(color.a*color.a*16.); vN=normal; vG=gloss.x; vO=gloss.z; vec4 w=modelMatrix*vec4(position,1.); if(gloss.y>0.){ float f=w.x*.7+w.z*.9; w.xyz+=gloss.y*.5*vec3(sin(uT*1.9+f)+.5*sin(uT*4.3+f*2.7),.35*sin(uT*2.7+f*1.6),cos(uT*1.6+f)+.5*sin(uT*5.1+f*2.1)); } wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`,
  fragmentShader: hr.sun ? sunFragment() : `uniform sampler2D map,shMap; uniform vec4 shBox; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG,vO; ${HAZE} ${surfaceGLSL()}
    void main(){ if(vO>0.){ gl_FragColor=vec4(haze(vec3(.004,.004,.007),wP),vO*.8); return; } vec3 Nf=normalize(vN+1e-3); float room,edge; vec4 t=behind(Nf,room,edge); t.rgb*=1.-.6*edge; float a=clamp((t.a-.42)/max(fwidth(t.a),.001)+.5,0.,1.); if(a<.04) discard; vec3 c=t.rgb*vC*wall(Nf,0.); ${hr.snow ? SNOW_DUST : ''} c=mix(c,vec3(.075,.062,.045)*(.5+dot(vC,vec3(1.))),blind(Nf)); float pool=texture2D(shMap,(wP.xz-shBox.xy)*shBox.zw).r, hy=(wP.y-4.6)*(wP.y>4.6?.34:.2); c+=t.rgb*min(vC,vec3(.5))*pool*exp(-hy*hy)*${f((hr.rain ? 2.4 : 2.0))}*vec3(1.,.72,.45)*(1.-step(1.,max(vC.r,vC.g))); c+=t.rgb*vec3(.11,.058,.022)*pool*exp(-hy*hy)*(1.-step(1.,max(vC.r,vC.g))); /* the pool each street lamp throws up the wall beside it */ vec4 gr=texture2D(nz,vec2(wP.x+wP.z,wP.y*1.7)*.043); c*=mix(.62+.42*gr.g+.36*gr.r,1.,smoothstep(120.,300.,distance(cameraPosition,wP))); // stain and age on every plain surface; far off it only streaks the steel
      float g=max(${hr.rain ? 'max(vG,.16*step(.012,dot(c,vec3(.33))))' : 'vG'},room*.55); if(g>.01){ vec3 V=normalize(cameraPosition-wP),N=normalize(vN+1e-3); N*=sign(dot(N,V)); vec3 R=reflect(-V,N); float fr=.05+.95*pow(1.-clamp(dot(N,V),0.,1.),4.);
        float st=texture2D(nz,vec2(atan(R.z,R.x)*.9,.3+wP.x*.004)).g; vec3 e=skyBase(R)*1.4+vec3(1.,.56,.24)*1.5*smoothstep(-.02,.1,R.y)*smoothstep(.62,.18,R.y)*smoothstep(.42,.78,st); c+=e*fr*g; }
      c=min(c,vec3(mix(1.1,16.,smoothstep(8.,30.,distance(cameraPosition,wP))))); /* a lamp head passing the lens at full strength veiled half the picture through the bloom */
      gl_FragColor=vec4(mix(c,haze(c,wP),${air.toFixed(2)}),a); }`,
});

/** Lamps, bulbs and distant lights in one draw. Never smaller than two pixels: a far light gets dimmer instead of flickering. */
export const glowMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({
  uniforms: { uP: { value: 540 }, uT: time }, visible: hr.lamp > 0, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
  vertexShader: `attribute vec3 color; attribute float size; attribute vec4 mv; attribute vec2 fx; uniform float uP,uT; varying vec3 vC;
    // mv: path and speed (above 0 runs along it again and again, below 0 goes there and back). fx: blink period (below 0: a tired lamp that flickers now and then) and phase
    void main(){ vec3 o=position; float b=1.; if(mv.w>0.){ float f=fract(uT*mv.w+fx.y); o+=mv.xyz*f; b=smoothstep(0.,.02,f)*smoothstep(1.,.98,f); } else if(mv.w<0.) o+=mv.xyz*sin(-uT*mv.w);
      if(fx.x>0.) b*=smoothstep(.0,.03,fract(uT/fx.x+fx.y))*smoothstep(.22,.16,fract(uT/fx.x+fx.y)); else if(fx.x<0.) b*=1.-.8*step(.86,sin(uT*.8+fx.y*40.))*step(.5,fract(sin(floor(uT*15.))*437.));
      vec4 p=viewMatrix*modelMatrix*vec4(o,1.); b*=${hr.lamp.toFixed(2)}; gl_Position=projectionMatrix*p; float d=max(-p.z,.1),px=${hr.rain ? '1.55*' : ''}size*uP*projectionMatrix[1][1]*.5/d,q=clamp(px,2.2,260.); vC=color*b*min(1.,px*px/(q*q))*exp(-d*.0009)*smoothstep(1.5,9.,d); gl_PointSize=q; }`,
  fragmentShader: `varying vec3 vC; void main(){ float r=length(gl_PointCoord-.5)*2.; if(r>1.) discard; float k=1.-r; gl_FragColor=vec4(vC*(${hr.rain ? 'k*k*.30+k*k*k*.35+smoothstep(.10,.02,r)*.8' : 'k*k*k*.55+smoothstep(.22,.05,r)*.9'}),1.); }`,
});

/** The bridge's solid steel and concrete. At night it is lit by floods at the foot of each leg and on the cross beams, in the colour of the show, the broad faces brighter than the sides. */
let bridgeMat: THREE.ShaderMaterial | undefined, bridgeHaze = '';
export const bridgeMaterial = (): THREE.ShaderMaterial => bridgeMat && bridgeHaze === HAZE + hr.sun ? bridgeMat : ((bridgeHaze = HAZE + hr.sun), (bridgeMat = new THREE.ShaderMaterial({
  uniforms: { nz: { value: noise }, uT: time, shMap, shBox }, side: THREE.DoubleSide,
  vertexShader: `attribute vec3 aK; varying vec3 wP,vN,vK; void main(){ vK=aK; vN=normal; vec4 w=modelMatrix*vec4(position,1.); wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`,
  fragmentShader: `uniform float uT; varying vec3 wP,vN,vK; ${HAZE} ${sunGLSL()} ${HUE}
    float seam(float v,float p){ float d=abs(fract(v/p+.5)-.5)*p, f=max(fwidth(v),1e-3); return clamp((.2-d)/f+.5,0.,1.)*min(1.,.8/f); }
    void main(){ vec3 V=normalize(cameraPosition-wP),N=normalize(vN+1e-3); if(dot(N,V)<0.) N=-N; float y=wP.y, k=vK.x, u=vK.y, wide=vK.z;
      vec2 rel=wP.xz-vec2(${f(-128)},${f(-285)}); vec2 along=vec2(${f(-Math.cos((37 * Math.PI) / 180))},${f(-Math.sin((37 * Math.PI) / 180))}); float x=dot(rel,along), ph=x/1074.;
      float broad=abs(dot(N.xz,along)), edge=k<.5&&wide>0.?clamp((.45-min(u,wide-u))/max(fwidth(u),1e-3)+.5,0.,1.)*min(1.,.6/max(fwidth(u),1e-3)):0.;
      float plates=k<.5?max(seam(y,8.5),.6*seam(u-wide*.5,30.)):0.;
      ${hr.sun ? `vec3 A=k<.5?vec3(.47,.48,.5):k<1.5?vec3(.10,.105,.115):vec3(.30,.28,.25);
      // by day: each steel plate its own shade, rust and grime run down from every seam and gather low, the edges of each leg catch the light; the concrete mottled and stained
      float pid=fract(sin(dot(floor(vec2(u/3.1,y/8.5)),vec2(12.99,78.23)))*43758.5), streak=smoothstep(.45,.95,texture2D(nz,vec2(u*.31+wP.x*.007,y*.0045)).r)*(.55+.45*smoothstep(0.,4.,mod(y,8.5)));
      if(k<.5){ A*=(.9+.18*pid)*(1.-.22*streak)*(1.-.18*exp(-max(y,0.)/22.)); A=mix(A,vec3(.36,.24,.17),.16*streak*step(.6,pid)); A*=1.+.22*edge; A*=1.-.45*plates; }
      else if(k>1.5){ float m=texture2D(nz,wP.xz*.05+vec2(0.,y*.03)).g; A*=(.78+.4*m)*(1.-.25*streak); }
      vec3 c=A*(ambient(N)+SUNC*max(dot(N,SUND),0.));
      gl_FragColor=vec4(haze(c,wP),1.); }` : `vec3 col=hue(ph,uT), c=vec3(.006,.009,.020)*(.7+.6*max(N.y,0.));
      if(k<.5){ // cones of flood light standing on the foot and on each cross beam: pale at the lamp, spreading and sinking into the deep colour
        float m=u/max(wide,.1), lit=.11, hot=0.; for(int i=0;i<4;i++){ float b=i==0?3.5:i==1?58.:i==2?115.5:161.5, h=y-b; if(h<0.) continue;
          float w=.13+h*.016, a=(m-.27)/w, z=(m-.73)/w, cone=min(1.,exp(-a*a)+exp(-z*z)), fade=exp(-h/(i==0?34.:17.)); lit+=(.25+.95*cone)*fade*(i==0?1.:.8); hot+=cone*exp(-h/8.); }
        lit+=.25*exp(-abs(y-53.5)/5.)+.22*exp(-abs(y-112.7)/3.5)+.3*exp(-abs(y-157.7)/5.);
        float face=N.y<-.5?.75:N.y>.5?.06:.08+.92*broad*broad*broad;
        c+=(mix(vec3(.34,.001,.012),vec3(1.,.045,.015),clamp(lit*.8+hot*.4,0.,1.))*(col.r*min(lit,1.1)+.05))*face*(1.-.6*plates)*(.9+.2*texture2D(nz,vec2(u*.05+wP.x*.003,y*.013)).g); c+=col*edge*lit*.35; }
      else if(k<1.5){ c+=col*(N.y<-.3?.011+.019*smoothstep(.5,0.,abs(fract(x/17.9)-.5)):.075*(1.-max(N.y,0.))); c*=1.-.25*seam(x,21.5); }
      else c+=(vec3(.085,.062,.048)*exp(-max(y,0.)/9.)+col*(.16*exp(-max(y,0.)/26.)+.035))*(.5+.5*broad)*(.75+.5*texture2D(nz,vec2(wP.x+wP.z,y)*.02).g);
      float d=distance(cameraPosition,wP); gl_FragColor=vec4(mix(c,dusk(-V)*.8+vec3(.015,.018,.032),hazeOf(d)*${hr.rain ? '.5' : '.34'}),1.); }`}`,
})));
