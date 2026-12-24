/** GLSL shared by every surface of the city: one sky, one haze, one set of street lamps, so nothing looks lit by another scene. */
import * as THREE from 'three';
import { LAMP_D, LAMP_I, LAMP_RGB, LAMP_Y, type Layout } from './kit';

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

export const HAZE = `
  uniform sampler2D nz;
  vec3 dusk(vec3 v){ float y=max(v.y,0.); return mix(vec3(.018,.026,.062),vec3(.0030,.0052,.0165),pow(y,.42))+vec3(.105,.050,.022)*exp(-y*8.); }
  vec3 skyBase(vec3 v){ return dusk(v)+vec3(.012,.016,.026)*pow(max(dot(v,vec3(-.565,.328,-.757)),0.),5.); }
  float hazeOf(float d){ return 1.-exp(-pow(d*.00175,1.2)); }
  vec3 haze(vec3 c,vec3 wp){ vec3 v=wp-cameraPosition; float d=length(v); return mix(c,dusk(v/d)*.8+vec3(.042,.022,.009)*exp(-max(wp.y,0.)/16.),hazeOf(d)); }`;
/** Street lamps from track coordinates: x metres right of the centre line, y metres along the lap. */
export const lampGLSL = (l: Layout): string => `
  const vec3 LAMP=vec3(${LAMP_RGB.map(f).join()});
  float lampRow(float s,float o){ return mod(s-o+${f(l.sp / 2)},${f(l.sp)})-${f(l.sp / 2)}; }
  float lampGround(vec2 q){ float a=lampRow(q.y,6.),b=lampRow(q.y,${f(6 + l.sp / 2)}),h=${f(LAMP_Y)}; vec2 r=vec2(q.x+${f(LAMP_D)},q.x-${f(LAMP_D)});
    vec2 e=vec2(r.x*r.x+a*a,r.y*r.y+b*b)+h*h; vec2 k=h*${f(LAMP_I)}/(e*sqrt(e)); return k.x+k.y; }
  float lampWall(float s,float o,float y,float w){ float a=lampRow(s,o),h=y-${f(LAMP_Y)},e=w*w+a*a+h*h; return w*${f(LAMP_I)}/(e*sqrt(e)); }`;

/** Everything whose light is baked into its vertices. `gloss` adds a night-street reflection for glass and car paint. */
export const dressMaterial = (map: THREE.Texture): THREE.ShaderMaterial => new THREE.ShaderMaterial({
  uniforms: { map: { value: map }, nz: { value: noise }, uT: time }, side: THREE.DoubleSide, alphaToCoverage: true,
  vertexShader: `attribute vec4 color; attribute vec2 gloss; uniform float uT; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG;
    void main(){ vU=uv; vC=color.rgb*(color.a*color.a*16.); vN=normal; vG=gloss.x; vec4 w=modelMatrix*vec4(position,1.); if(gloss.y>0.){ float f=w.x*.7+w.z*.9; w.xyz+=gloss.y*.5*vec3(sin(uT*1.9+f)+.5*sin(uT*4.3+f*2.7),.35*sin(uT*2.7+f*1.6),cos(uT*1.6+f)+.5*sin(uT*5.1+f*2.1)); } wP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`,
  fragmentShader: `uniform sampler2D map; varying vec2 vU; varying vec3 vC,vN,wP; varying float vG; ${HAZE}
    void main(){ vec4 t=texture2D(map,vU); float a=clamp((t.a-.42)/max(fwidth(t.a),.001)+.5,0.,1.); if(a<.04) discard; vec3 c=t.rgb*vC; vec4 gr=texture2D(nz,vec2(wP.x+wP.z,wP.y*1.7)*.043); c*=mix(.62+.42*gr.g+.36*gr.r,1.,smoothstep(120.,300.,distance(cameraPosition,wP))); // stain and age on every plain surface; far off it only streaks the steel
      if(vG>.01){ vec3 V=normalize(cameraPosition-wP),N=normalize(vN); N*=sign(dot(N,V)); vec3 R=reflect(-V,N); float fr=.05+.95*pow(1.-max(dot(N,V),0.),4.);
        float st=texture2D(nz,vec2(atan(R.z,R.x)*.9,.3+wP.x*.004)).g; vec3 e=skyBase(R)*1.4+vec3(1.,.56,.24)*1.5*smoothstep(-.02,.1,R.y)*smoothstep(.62,.18,R.y)*smoothstep(.42,.78,st); c+=e*fr*vG; }
      gl_FragColor=vec4(haze(c,wP),a); }`,
});

/** Lamps, bulbs and distant lights in one draw. Never smaller than two pixels: a far light gets dimmer instead of flickering. */
export const glowMaterial = (): THREE.ShaderMaterial => new THREE.ShaderMaterial({
  uniforms: { nz: { value: noise }, uP: { value: 540 }, uT: time, inMirror }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
  vertexShader: `attribute vec3 color; attribute float size; attribute vec4 mv; attribute vec2 fx; uniform float uP,uT; varying vec3 vC;
    // mv: path and speed (above 0 runs along it again and again, below 0 goes there and back). fx: blink period (below 0: a tired lamp that flickers now and then) and phase
    void main(){ vec3 o=position; float b=1.; if(mv.w>0.){ float f=fract(uT*mv.w+fx.y); o+=mv.xyz*f; b=smoothstep(0.,.02,f)*smoothstep(1.,.98,f); } else if(mv.w<0.) o+=mv.xyz*sin(-uT*mv.w);
      if(fx.x>0.) b*=smoothstep(.0,.03,fract(uT/fx.x+fx.y))*smoothstep(.22,.16,fract(uT/fx.x+fx.y)); else if(fx.x<0.) b*=1.-.8*step(.86,sin(uT*.8+fx.y*40.))*step(.5,fract(sin(floor(uT*15.))*437.));
      vec4 p=viewMatrix*modelMatrix*vec4(o,1.); gl_Position=projectionMatrix*p; float d=max(-p.z,.1),px=size*uP*projectionMatrix[1][1]*.5/d,q=clamp(px,2.2,260.); vC=color*b*min(1.,px*px/(q*q))*exp(-d*.0009)*smoothstep(1.5,9.,d); gl_PointSize=q; }`,
  fragmentShader: `varying vec3 vC; void main(){ float r=length(gl_PointCoord-.5)*2.; if(r>1.) discard; float k=1.-r; gl_FragColor=vec4(vC*(k*k*k*.55+smoothstep(.22,.05,r)*.9),1.); }`,
});
