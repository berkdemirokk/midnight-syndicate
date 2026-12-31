/** Wet surfaces: asphalt, pavement, markings, sea. They read the mirror image; sharp in puddles, long and soft on rough asphalt. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { tier } from '../../ctx';
import { decalMap, paveMap, roadMask } from './atlas';
import { BEND, H, KERB, type Layout } from './kit';
import { HAZE, lampGLSL, noise, shBox, shMap, sunGLSL, time } from './shader';
import { hr } from './hour';
import { CITIES } from './cities';
import { island, outer, wallAt } from '../bypass';
import { CELL, MARGIN, inside, straitLands } from './hills';

export interface Reflect { tex: { value: THREE.Texture | null }; mat: { value: THREE.Matrix4 }; on: { value: number }; }
type Kind = 'road' | 'pave' | 'mark' | 'sea';
const TAPS = tier === 'phone' ? 4 : 7;

/** The quarter's lanes are laid in stone setts: rows of small rough stones, each its own shade, dark open joints that hold the rain; no lane paint.
 *  Far off, where a pixel covers many stones, they average into one worn grey. Between the two distances the asphalt runs on. */
/** Size across and along, metres; two tones; the tone it averages to far off. Unnamed: the old quarter's brown setts. */
const STONE = {
  old: [0.2, 0.16, '.30,.28,.25', '.36,.31,.26', '.19,.172,.15'], granite: [0.3, 0.2, '.20,.195,.18', '.25,.235,.21', '.135,.13,.12'], sampietrini: [0.13, 0.13, '.085,.08,.085', '.115,.10,.095', '.062,.058,.06'],
  pale: [0.62, 0.42, '.32,.29,.24', '.37,.33,.26', '.27,.245,.2', '.13,.115,.095'], basalt: [0.5, 0.34, '.085,.09,.105', '.11,.115,.13', '.066,.07,.08'],
} as const;
const setts = (lay: Layout): string => { const [a, b] = lay.place.paving ? [lay.place.paving.from, lay.place.paving.to] : lay.place.setts ?? [0, 0], [sw, sl, one, two, away, gap = '.04,.035,.03'] = STONE[lay.place.paving?.stone ?? 'old'], quarter = b > a ? `smoothstep(${(a - 5).toFixed(1)},${(a + 5).toFixed(1)},vK.y)*(1.-smoothstep(${(b - 5).toFixed(1)},${(b + 5).toFixed(1)},vK.y))` : '0.'; return ` // the quarter's lanes, and everywhere the side lane beyond the kerb line
      { float side=smoothstep(7.5,8.1,abs(vK.x)),cob=max(${quarter},side);
        if(cob>0.){ vec2 q=vec2(vK.x/${sw},vK.y/${sl}); float row=floor(q.y); q.x+=fract(row*.618)+(texture2D(nz,vec2(row*.13,.5)).g-.5)*.4; vec2 c=floor(q),f=fract(q);
          float h=fract(sin(dot(c,vec2(12.9898,78.233)))*43758.5453),h2=fract(h*91.7); vec2 e=min(f,1.-f)*vec2(${sw},${sl}); float fw=max(fwidth(vK.x),fwidth(vK.y));
          float j=min(e.x,e.y)+(h2-.5)*.012, joint=(1.-smoothstep(.01,.026+fw,j)), crown=smoothstep(.0,.09,j), far2=smoothstep(${(sl * 0.2).toFixed(3)},${(sl * 0.68).toFixed(3)},fw); joint*=1.-far2;
          vec3 sc=mix(vec3(${one}),vec3(${two}),step(.7,h2))*(.62+.6*h)*(1.+(grit-.5)*.5)*(.86+.18*crown);
          // far off, wide soft patches of wear: courses drawn across the road read as smeared planks by day
          float course=texture2D(nz,vec2(vK.x*.05,vK.y*.023)).g; vec3 col=mix(mix(sc,vec3(${gap}),joint),vec3(${away})*(1.+(grit-.5)*.5+(course-.5)*.55),far2);
          diffuseColor.rgb=mix(diffuseColor.rgb,col*${hr.sun ? 'mix(.6,.5,side)' : '.85'},cob); pud=mix(pud,max(pud*.55,joint*${hr.rain ? '.95' : hr.sun ? '.3' : '.7'}),cob); damp=mix(damp,max(damp,${hr.sun ? '.15*side' : '.55'}+joint*.45),cob); rgh=mix(rgh,mix(.62,.3,damp),cob); } }`; };

/** Snow: banked white along the kerbs and thin grey slush between the wheel tracks on the road; the pavements lie white, trodden in patches. */
const ROAD_SNOW = `{ vec4 sn=texture2D(nz,vK.xy*vec2(.09,.05)); float bank=smoothstep(4.9,6.7,abs(vK.x)+(sn.g-.5)*1.6), slush=.22*smoothstep(.45,.75,sn.r)*(1.-smoothstep(.0,.7,abs(fract(vK.x/1.9)-.5)*1.9)), k=clamp(bank+slush,0.,1.);
  diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.6,.64,.72)*(.85+.3*sn.b),k); pud*=1.-k; damp=mix(damp,.2,bank); rgh=mix(rgh,.92,k); }`;
const PAVE_SNOW = `{ vec4 sn=texture2D(nz,wP.xz*.11); float k=off*.86*smoothstep(.28,.56,sn.g*.8+Z.r*.4)*(1.-.5*smoothstep(.55,.8,Y.b)); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.64,.68,.76)*(.88+.24*sn.b),k); pud*=1.-k; rgh=mix(rgh,.92,k); }`;
const wet = (p: THREE.MeshStandardMaterialParameters, kind: Kind, lay: Layout, ref: Reflect, mask?: THREE.Texture): THREE.MeshStandardMaterial => {
  const m = new THREE.MeshStandardMaterial({ ...p, fog: false, envMapIntensity: 0 }); if (mask) m.addEventListener('dispose', () => mask.dispose()); // the shader holds it, so nobody else would free it
  m.customProgramCacheKey = () => `wet-${kind}-${hr.time}-${hr.rain}-${hr.snow}-${lay.walk}-${lay.place.street.edge ?? ''}-${lay.place.setts ?? ''}-${lay.place.paving?.stone ?? ''}-${lay.t.place}`;
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, { rTex: ref.tex, rMat: ref.mat, rOn: ref.on, uT: time, nz: { value: noise }, mk: { value: mask ?? null }, shMap, shBox });
    s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>\nattribute vec3 trk; varying vec3 vK; varying vec3 wP; uniform mat4 rMat; varying vec4 rUv;`).replace('#include <begin_vertex>', '#include <begin_vertex>\nvK=trk; vec4 wp=modelMatrix*vec4(position,1.); wP=wp.xyz; rUv=rMat*wp;');
    // Lamps come from the track-coordinate formula, so the moving point lights would light the road twice
    const lights = THREE.ShaderChunk.lights_fragment_begin.replace('( NUM_POINT_LIGHTS > 0 )', '( 0 > 1 )');
    const surface = kind === 'road' ? `
      vec4 M=texture2D(mk,vec2(vK.x/15.+.5,vK.y/${(lay.t.length / Math.round(lay.t.length / 60)).toFixed(4)})); vec4 Z=texture2D(nz,wP.xz*.021),Y=texture2D(nz,wP.xz*.13);
      float far=smoothstep(30.,140.,length(cameraPosition-wP));
      // Water stands shallow where the road is worn or falls away: in the wheel tracks and against the gutters; rims are soft and the stones of the asphalt poke through
      float dl=abs(abs(mod(vK.x+2.5,5.)-2.5)-.82),track=exp(-dl*dl*6.),gut=smoothstep(6.0,7.35,abs(vK.x))*(1.-1.35*smoothstep(7.5,8.6,abs(vK.x))),run=texture2D(nz,vec2(vK.x*.13,vK.y*.017)).g;
      float water=(Z.r-.5)*.55+(Y.g-.5)*.34*(1.-far*.6)+(run-.5)*.55*track+track*.07+gut*.2+(M.b-.55)*-.3;
      float stone=texture2D(nz,vK.xy*vec2(2.3,1.9)).b,grit=texture2D(nz,vK.xy*vec2(1.37,1.13)+.21).b,px=max(fwidth(vK.x),1e-4),py=max(fwidth(vK.y),1e-4); ${hr.sun ? `pud=smoothstep(.34,.52,water+gut*.12+(stone-.5)*.16*(1.-far)); damp=clamp((Z.a-.6)*1.2+gut*.35+pud,0.,1.);` : `pud=smoothstep(.05,.30,water+(stone-.5)*.16*(1.-far)${hr.rain ? '+.19' : ''}); damp=clamp(.55+(Z.a-.5)*.7+(Y.r-.5)*.3+track*.18+gut*.2+pud,0.,1.);`}
      vec3 a2=texture2D(map,vMapUv*.31+.37).rgb; diffuseColor.rgb=mix(diffuseColor.rgb,a2,.45); diffuseColor.rgb*=M.r*2.1*(1.+(grit-.5)*.55+(stone-.5)*.25);
      // Lane paint as geometry would be: crisp edges at any distance, rubbed thin on the stones' tops and split by fine cracks, never torn
      float lx=min(abs(abs(vK.x)-2.5),abs(abs(vK.x)-6.93)),dy=mod(vK.y-.6,${(lay.t.length / Math.round(lay.t.length / 60) / 6).toFixed(4)}),on=step(4.7,abs(vK.x));
      float paint=clamp((.075-lx)/px+.5,0.,1.)*max(on,clamp((2.-abs(dy-2.))/py+.5,0.,1.));
      if(paint>0.){ float cr=abs(texture2D(nz,vK.xy*vec2(.83,.41)).g-.5),crack=(1.-smoothstep(.006,.016+fwidth(cr),cr))*(1.-far),rub=smoothstep(.55,.85,texture2D(nz,vK.xy*vec2(.37,.09)).r);
        paint*=1.-.7*crack-rub*(.18+.3*smoothstep(.45,.7,grit)); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.52,.51,.46)*(.82+.24*Y.b+(grit-.5)*.35),paint); }
      ${hr.sun ? `diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.09,.087,.088)*(.62+.76*Z.a)*(1.+(grit-.5)*.7),.42*(1.-paint)); { float lc=abs(mod(vK.x+2.5,5.)-2.5); diffuseColor.rgb*=1.-(1.-paint)*(.28*exp(-lc*lc*4.)*smoothstep(.45,.7,Y.r*.6+Z.g*.6)); diffuseColor.rgb*=mix(vec3(1.),vec3(.86,.8,.72),smoothstep(5.5,7.3,abs(vK.x))*(.55+.6*Y.r)*(1.-paint)); }` : ''} /* more of the stone's own grey left in, oil dripped down the middle of each lane, brown dust swept against the kerbs */ // A road with a history: cut and filled patches with their tar edges, sealed cracks, and two dark bands in every lane where tyres run
      { vec2 g=vec2(vK.x/2.4+.5,vK.y/8.5); vec2 cell=floor(g),f=fract(g); float h=fract(sin(dot(cell,vec2(12.9898,78.233)))*43758.5453);
        if(h<.2){ vec2 lo=vec2(.06+h,.1+h*2.),hi=vec2(.94-h*1.5,.55+h*2.); vec2 e=min(f-lo,hi-f)*vec2(2.4,8.5); float in_=min(e.x,e.y)+(Y.g-.5)*.09+(stone-.5)*.035; diffuseColor.rgb*=mix(1.,(h<.1?.84:1.11)+(grit-.5)*.3,smoothstep(-.015,.025,in_)*(1.-paint)); diffuseColor.rgb*=1.-.3*(1.-smoothstep(.006,.02+fwidth(in_),abs(in_)))*(1.-paint); }
        float seam=0.; for(int i=0;i<2;i++){ float fi=float(i),at=-5.3+fi*4.7+(texture2D(nz,vec2(fi*.37,vK.y*.021)).g-.5)*1.5+(Y.g-.5)*.07; seam=max(seam,(1.-smoothstep(.004+.008*far,.016+.014*far,abs(vK.x-at)))*step(.62,texture2D(nz,vec2(fi*.21+.6,vK.y*.0047)).r)); }
        float across=abs(mod(vK.y+(Y.g-.5)*.12,27.3)-13.); seam=max(seam,(1.-smoothstep(.005+.02*far,.018+.035*far,across))*step(.7,Z.a));
        diffuseColor.rgb*=1.-(1.-paint)*(.3*seam+.14*(1.-smoothstep(.012,.04,abs(abs(vK.x)-2.45))));
        diffuseColor.rgb*=1.-.3*exp(-dl*dl*9.)*(.55+.9*Y.r)*(1.-paint*.6); // black rubber where cars brake into a bend
        float skid=vK.z*exp(-dl*dl*38.)*smoothstep(.42,.6,run+(Y.g-.5)*.25); diffuseColor.rgb*=1.-.55*skid*(1.-paint*.5)*step(abs(vK.x),7.5); } diffuseColor.rgb*=mix(${hr.sun ? '1.' : '.8'},.45,damp)*mix(1.,.62,pud); rgh=mix(.42+M.g*.5,.34,damp);${setts(lay)}${hr.snow ? ROAD_SNOW : ''}`
      : kind === 'pave' && lay.place.street.wild ? `
      vec4 Z=texture2D(nz,wP.xz*.031+.2),Y=texture2D(nz,wP.xz*.41); pud=0.; damp=.0; /* a gravel verge: grit and stones, no kerb, no paint */
      diffuseColor.rgb=vec3(.36,.33,.29)*(.62+.55*Y.b+.25*(Z.g-.5))*${hr.sun ? "1." : ".62"}; rgh=.95;${hr.snow ? PAVE_SNOW : ''}`
      : kind === 'pave' ? `
      vec4 Z=texture2D(nz,wP.xz*.027+.4),Y=texture2D(nz,wP.xz*.17); float e=abs(vK.x)-${H.toFixed(1)},water=(Z.r-.5)*.7+(Y.g-.5)*.36,off=step(.6,abs(vK.x)-${H.toFixed(1)});
      // Joints are what is darker than its surroundings in the drawing; water sits in them long after the faces have drained
      float joint=smoothstep(.012,.05,dot(texture2D(map,vMapUv,3.).rgb-texture2D(map,vMapUv).rgb,vec3(.333)));
      ${hr.sun ? `pud=off*smoothstep(.34,.55,water); damp=clamp((Z.a-.62)*1.1+joint*.25+pud,0.,1.);` : `pud=off*max(smoothstep(${hr.rain ? '.06,.30,water+.17' : '.0,.48,water'}),joint*smoothstep(-.2,.12,water)*.85); damp=clamp(.55+(Z.a-.5)*.7+(Y.r-.5)*.4+pud,0.,1.);`}
      if(e<.45){ float st=smoothstep(.48,.52,abs(fract(vK.y/3.)-.5)*2.); vec3 pt=${lay.place.street.edge === 'kerb' ? 'mix(vec3(.012,.012,.013),vec3(.58,.36,.02),st)' : 'mix(vec3(.40,.018,.020),vec3(.56,.54,.49),st)'}; /* a quarter paints its kerbs black and yellow */ diffuseColor.rgb=mix(diffuseColor.rgb,pt*(.55+.6*Y.b),vK.z*smoothstep(.22,.42,Y.r+.12)); float kj=abs(fract(vK.y)-.5), kw=max(fwidth(vK.y),.002); diffuseColor.rgb*=(1.-.5*clamp((.014-(.5-kj))/kw+.5,0.,1.)*min(1.,.04/kw))*(1.-.3*smoothstep(.09,.0,e)); /* joints between the stones, dirt against the gutter */ }
      diffuseColor.rgb*=mix(${hr.sun ? '1.1' : '.95'},.5,damp)*(1.-.45*smoothstep(${(lay.walk - 1.1).toFixed(2)},${(lay.walk + 0.3).toFixed(2)},e)); /* grime and shade gather at the foot of the walls */ rgh=mix(.75,.42,damp);${hr.snow ? PAVE_SNOW : ''}`
      : kind === 'mark' ? `rgh=.45; pud=0.; damp=.5; vec4 Y=texture2D(nz,wP.xz*.3); diffuseColor.rgb*=.6*(.7+.4*Y.b); diffuseColor.a*=.86;`
      : `rgh=.3; pud=1.; damp=1.;`;
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
      varying vec3 vK,wP; varying vec4 rUv; uniform sampler2D rTex,mk; uniform float rOn,uT; float pud,damp,rgh; ${HAZE} ${lampGLSL(lay)} ${sunGLSL()}`)
      .replace('#include <map_fragment>', `#include <map_fragment>\n${surface}`)
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor=mix(rgh,.16,pud);')
      .replace('#include <normal_fragment_maps>', kind === 'road' ? 'vec3 flatN=normal;\n#include <normal_fragment_maps>\nvec3 bumpN=normal; normal=normalize(mix(normal,flatN,max(pud*.96,smoothstep(20.,110.,length(cameraPosition-wP))*.8)));' : '#include <normal_fragment_maps>')
      .replace('#include <lights_fragment_begin>', lights)
      // envMapIntensity does not reach scene.environment: the cars' baked shop windows lay over the street as an orange wash in some bends
      .replace('#include <lights_fragment_maps>', '')
      .replace('#include <opaque_fragment>', `
      { vec3 V=cameraPosition-wP; float dist=length(V); V/=dist; float nv=max(V.y,0.),fr=.02+.98*pow(clamp(1.-nv,0.,1.),5.); vec2 uv=rUv.xy/rUv.w; outgoingLight=min(outgoingLight-reflectedLight.directSpecular*.85,vec3(1.2)); // the mirror image already carries the lights
        ${kind === 'sea' ? `
        vec4 A=texture2D(nz,wP.xz*vec2(.019,.031)+uT*vec2(.006,.010)),B=texture2D(nz,wP.xz*vec2(.071,.103)-uT*vec2(.013,.009)),C=texture2D(nz,wP.xz*vec2(.23,.31)+uT*vec2(.028,-.019));
        // A long swell rolls in under the chop: two crossing trains, bent by noise so no line is straight
        float swell=sin(dot(wP.xz,vec2(.21,.07))+uT*.9+A.r*5.)*.6+sin(dot(wP.xz,vec2(.06,-.13))+uT*.6+A.b*4.)*.4, calm=smoothstep(60.,500.,dist);
        float w=(A.g-.5)+(B.g-.5)*.8+(B.b-.5)*.35+(C.g-.5)*.45*(1.-calm)+swell*.22*(1.-calm); float am=mix(.11,.045,smoothstep(20.,400.,dist));
        vec3 c=vec3(0.); for(int i=0;i<${TAPS};i++){ float o=(float(i)/${(TAPS - 1).toFixed(1)}-.35); c+=min(textureGrad(rTex,uv+vec2(w*am*.25,w*am+o*am*1.5),vec2(.004,0.),vec2(0.,.03)).rgb,vec3(5.)); } c/=${TAPS.toFixed(1)};
        ${hr.sun ? `vec3 nn=normalize(vec3((B.g-.5)*.5+(C.g-.5)*.6*(1.-calm)+swell*.05,1.,(B.b-.5)*.5+(C.b-.5)*.6*(1.-calm))); vec3 nf=normalize(nn+vec3((C.b-.5)*.9+(B.r-.5)*.4,0.,(C.r-.5)*.9+(B.a-.5)*.4)*(1.-calm*.8)); // Waves stay readable to the horizon (their noise is stretched across the view), and the sun lays a path that narrows with distance
        float rip=(texture2D(nz,wP.xz*vec2(.013,.047)+uT*vec2(.004,.012)).g-.5)+(texture2D(nz,wP.xz*vec2(.041,.127)-uT*vec2(.010,.006)).g-.5)*.8+swell*.06;
        // Far out a pixel covers tens of metres and world waves average away: there the streaks are laid by viewing angle, so they stay as fine lines up to the horizon
        float az=atan(V.z,V.x); rip=mix(rip,((texture2D(nz,vec2(az*2.4+uT*.004,V.y*17.)).g-.5)+(texture2D(nz,vec2(az*6.5-uT*.007,V.y*57.+uT*.02)).g-.5))*1.0,smoothstep(14.,70.,dist)); float crest=smoothstep(-.14,.18,rip);
        float off=acos(clamp(dot(normalize(-V.xz),normalize(SUND.xz)),-1.,1.)), wide=mix(.42,.09,calm), path=exp(-off*off/(wide*wide));
        float fw=.02+${hr.time === 'day' ? '.34' : '.42'}*pow(1.-nv,4.);
        outgoingLight=${hr.time === 'day' ? 'vec3(.018,.16,.19)' : 'vec3(.012,.075,.085)'}*(SKYA*.8+SUNC*SUND.y*.5)*(1.+swell*.35+w*.7)*(1.-fw)+min(c,vec3(1.4))*fw*(.15+1.25*crest)*(.45+.55*path)*rOn;
        outgoingLight+=SUNC*path*smoothstep(.10,.30,rip)*${hr.time === 'sunset' ? '.8' : '.25'};
        float gl=max(dot(reflect(-V,nf),SUND),0.); outgoingLight+=SUNC*(pow(gl,${hr.time === 'sunset' ? '420.)*2.6' : '300.)*1.4'}+pow(gl,40.)*.025);` : `outgoingLight=vec3(.004,.008,.014)*(1.+swell*.5)+c*(.10+.66*pow(1.-nv,4.))*clamp(.62+w*2.3,0.,2.2)*rOn;
        // The moon's broken path: only the facets that happen to tip its way shine
        vec3 nn=normalize(vec3((B.g-.5)*.5+(C.g-.5)*.6+swell*.05,1.,(B.b-.5)*.5+(C.b-.5)*.6)); float gl=max(dot(reflect(-V,nn),vec3(-.565,.328,-.757)),0.); outgoingLight+=vec3(.55,.62,.75)*(pow(gl,220.)*.9+pow(gl,24.)*.025);`}`
        : `
        vec4 G=texture2D(nz,vK.xy*vec2(1.7,1.1)); vec2 j=(G.bg-.5)+(texture2D(nz,vK.xy*vec2(5.3,3.7)).bg-.5); float nearK=1./(1.+dist*.06);
        vec2 rip=texture2D(nz,vK.xy*.21+uT*vec2(.031,.022)).gb-texture2D(nz,vK.xy*.27-uT*vec2(.025,.034)).gb;
        vec2 push=vec2(0.);
        ${hr.rain ? `// Drops only bend the reflection in standing water: a soft lens a few centimetres wide, gone in a third of a second, never a light of its own
        float still=smoothstep(.6,1.,pud)*(1.-smoothstep(6.,12.,dist)); if(still>0.){ for(int i=0;i<2;i++){ vec2 q=vK.xy*(i==0?5.:3.7)+float(i)*.47, cell=floor(q); float h=fract(sin(dot(cell,vec2(127.1,311.7)))*43758.5453), t=fract(uT*(1.3+h*.6)+h*9.)*2.6; vec2 o=fract(q)-.5-(vec2(fract(h*7.3),fract(h*13.7))-.5)*.5; vec2 u=o/(.07+.08*min(t,1.)); push+=u*exp(-dot(u,u)*1.5)*max(0.,1.-t); } push*=still; }` : ''}
        vec3 sharp=pud>.01?min(textureLod(rTex,uv+(j*vec2(.0022,.004)+rip*vec2(.004,.013))*nearK+push*.003,dist*.012+(1.-pud)*2.5).rgb,vec3(6.)):vec3(0.);
        // Rough wet stone smears a light into a long narrow streak along the line of sight, not sideways
        vec3 c=vec3(0.); float W=0.; for(int i=0;i<${TAPS};i++){ float o=float(i)/${(TAPS - 1).toFixed(1)}-.42,k=1.-abs(o)*1.15; c+=k*min(textureGrad(rTex,uv+vec2(j.x*.012*nearK+o*j.y*.004,o*.25+j.y*.055*nearK),vec2(.008,0.),vec2(0.,${tier === 'phone' ? (hr.rain ? '.13' : '.12') : '.05'})).rgb,vec3(3.5)); W+=k; } c/=W;
        float grain=.75+.5*G.b; float rough=(.12+1.05*pow(1.-nv,4.2))*mix(.38,1.,damp)*mix(grain,1.,smoothstep(25.,90.,dist));
        ${hr.sun ? `float lit=sunLit(wP); vec3 n=vec3(0.,1.,0.);
        outgoingLight=diffuseColor.rgb*(ambient(n)+SUNC*SUND.y*lit+LAMP*lampGround(vK.xy)*1.6)*${kind === 'mark' ? '1.35' : '1.'};
        // Dry stone and asphalt only take a sheen against a low sun; the mirror shows in what is still wet
        float sheen=max(dot(reflect(-V,n),SUND),0.); outgoingLight+=SUNC*(pow(sheen,14.)*.09+pow(sheen,90.)*.16)*(.35+1.3*G.b*G.b)*(1.+${kind === 'road' ? 'exp(-pow(abs(abs(mod(vK.x+2.5,5.)-2.5)-.82),2.)*7.)' : '0.'})*.7*lit*(1.-pud)+c*rough*.12*damp*rOn; outgoingLight=mix(outgoingLight,outgoingLight*(1.-fr)+sharp*min(.8,fr*1.35+.04),pud*.9*rOn);`
        : `vec3 refl=mix(c*rough*${kind === 'pave' ? '.8' : '1.05'},sharp*min(.8,fr*1.35+.04)*mix(grain,1.,pud),pud*.9)*rOn*${hr.rain ? '1.75' : '1.'};
        ${hr.rain ? `// Rain: the faint part of the image falls back so the asphalt stays dark between the streaks, and the streaks stop short of the bloom
        float lum=dot(refl,vec3(.2126,.7152,.0722)); refl*=lum/(lum+.07)/(1.+lum*1.5);` : `// Dry night: only the bright part of the image stays, as streaks
        float lum=dot(refl,vec3(.2126,.7152,.0722)); refl*=lum/(lum+.04)/(1.+lum)*1.15;`} outgoingLight+=refl;
        float lg=lampGround(vK.xy); outgoingLight+=diffuseColor.rgb*LAMP*${kind === 'pave' ? 'lg' : 'lg*lg*1.9'}*${hr.rain ? '2.' : '3.4'}; /* squared on the road: pools under the lamps, dark between */ /* wet stone soaks up what dry stone throws back */`}`} outgoingLight=haze(outgoingLight,wP); }
      #include <opaque_fragment>`);
  };
  return m;
};

type Across = readonly (readonly [number, number, number])[];
/** Strip along the lap. pts: [lateral offset, height, u], or how they lie at each distance; trk carries lateral, distance and how sharp the bend is. */
export const strip = (lay: Layout, shape: Across | ((s: number) => Across), from: number, to: number, vPer: number, stepLen = 4): THREE.BufferGeometry => {
  let pts = typeof shape === 'function' ? shape(from) : shape, left = false;
  const n = Math.max(1, Math.round((to - from) / stepLen)), P: number[] = [], U: number[] = [], K: number[] = [], N: number[] = [], I: number[] = [], w = (pts.length - 1) * 2;
  for (let i = 0; i <= n; i++) {
    const s = from + ((to - from) * i) / n; if (typeof shape === 'function') pts = shape(s); left ||= pts[0][0] > pts[pts.length - 1][0] + 0.01; /* a shape may close to nothing at its ends */ const b = Math.min(1, Math.max(0, (lay.bend(s, 8) - BEND) * 900));
    for (let q = 0; q < pts.length - 1; q++) { const [A, B] = [pts[q], pts[q + 1]], L = Math.hypot(B[0] - A[0], B[1] - A[1]) || 1, o = lay.t.at(s, 0), rx = Math.cos(o.h), rz = -Math.sin(o.h), nl = -(B[1] - A[1]) / L, ny = (B[0] - A[0]) / L, sg = ny < 0 ? -1 : 1;
      for (const e of [A, B]) { const p = lay.t.at(s, e[0]); P.push(p.x, e[1], p.z); U.push(e[2], s / vPer); K.push(e[0], s, b); N.push(rx * nl * sg, ny * sg, rz * nl * sg); } }
    if (i) for (let q = 0; q < w; q += 2) { const k = i * w + q; I.push(k - w, k + 1, k, k - w, k - w + 1, k + 1); }
  }
  // Points run left to right or right to left; faces must look up
  const g = new THREE.BufferGeometry(); for (const [k, a, z] of [['position', P, 3], ['uv', U, 2], ['trk', K, 3], ['normal', N, 3]] as const) g.setAttribute(k, new THREE.Float32BufferAttribute(a, z)); if (left) for (let i = 0; i < I.length; i += 3) [I[i + 1], I[i + 2]] = [I[i + 2], I[i + 1]]; g.setIndex(I); g.computeBoundingSphere(); return g;
};
const load = (u: string, srgb: boolean): THREE.Texture => { const t = new THREE.TextureLoader().load(u); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };

/** For the road, trk.z marks the metres before a bend, where the cars brake: 0 to 1. */
const braking = (lay: Layout, g: THREE.BufferGeometry): THREE.BufferGeometry => { const k = g.getAttribute('trk'); for (let i = 0; i < k.count; i++) { const s = k.getY(i), ahead = Math.max(lay.bend(s + 22, 14), lay.bend(s + 48, 10)); k.setZ(i, Math.min(1, Math.max(0, (ahead - BEND) * 200))); } return g; };
export const ground = (lay: Layout, ref: Reflect): THREE.Mesh[] => {
  const L = lay.t.length, out: THREE.Mesh[] = [], road = wet({ map: load('tex/asphalt_basecolor.jpg', true), normalMap: load('tex/asphalt_normal.jpg', false), normalScale: new THREE.Vector2(0.9, 0.9) }, 'road', lay, ref, roadMask()), h = lay.place.houses, stone = !!h.italy || lay.t.place === 'kyoto', /* no yellow guide strip on Italian or old Kyoto pavements */ wild = !!lay.place.street.wild, pave = wet({ map: paveMap(!stone && !wild), color: wild ? 0x6e675c : h.italy ? 0xd6cbbd : stone ? 0xeae6da : 0xffffff }, 'pave', lay, ref); // a mountain road has a gravel verge, level with the asphalt
  const along = L / Math.round(L / 4), pv = L / Math.round(L / 11.4), parts = tier === 'phone' ? 3 : 10;
  for (let i = 0; i < parts; i++) {
    const a = (i * L) / parts, b = ((i + 1) * L) / parts; out.push(new THREE.Mesh(braking(lay, strip(lay, [[-H, 0, -H / 4], [H, 0, H / 4]], a, b, along)), road));
    const lanes = lay.t.bypass.filter(w => w.b > a && w.a < b), walks: THREE.BufferGeometry[] = [];
    for (const sd of [-1, 1]) { const cuts = [a, ...lanes.filter(w => w.side === sd).sort((x, y) => x.a - y.a).flatMap(w => [Math.max(a, w.a), Math.min(b, w.b)]), b]; for (let c = 0; c < cuts.length; c += 2) if (cuts[c + 1] > cuts[c]) walks.push(strip(lay, q => { const w = lay.ledge(q); return (wild ? [[H, 0, 0], [H + w + 0.4, -0.04, 5.8]] as const : [[H, 0, 0], [H, 0.13, 0.13], [H + 0.03, KERB, 0.16], [H + w + 0.4, KERB + 0.04, 5.8]] as const).map(([d, y, u]) => [d * sd, y, u / 5.8] as const); }, cuts[c], cuts[c + 1], pv)); }
    for (const w of lanes) if (w.a >= a) { // the side lane goes with the stretch it begins in: its road, the pavement behind it and the island between
      const sd = w.side, mid = (H + w.near) / 2, flip = (p: Across): Across => p.map(([d, y, u]) => [d * sd, y, u] as const), first = w.a + 57, last = w.b - 57;
      const old = out.pop()!; out.push(new THREE.Mesh(mergeGeometries([old.geometry, strip(lay, s => { const o = outer(w, s); return [[H * sd, 0, (H * sd) / 4], [o * sd, 0, (o * sd) / 4]]; }, w.a, w.b, along)])!, road));
      walks.push(strip(lay, s => { const o = outer(w, s), e = wallAt(w, s) + 0.4; return flip([[o, 0, 0], [o, 0.13, 0.02], [o + 0.03, KERB, 0.03], [e, KERB + 0.04, (e - o) / 5.8]]); }, w.a, w.b, pv, 3));
      walks.push(strip(lay, s => { const h = island(w, s), l = mid - h, r = mid + h, e = Math.min(0.03, h / 2); return flip([[l, 0, 0], [l, 0.13, 0.02], [l + e, KERB, 0.03], [r - e, KERB, (r - l) / 5.8], [r, 0.13, (r - l) / 5.8], [r, 0, (r - l) / 5.8 + 0.02]]); }, first, last, pv, 2));
    }
    out.push(new THREE.Mesh(mergeGeometries(walks)!, pave));
  }
  const mark = wet({ map: decalMap(CITIES[lay.t.place]?.slow ?? (lay.place.houses.tokyo ? '徐行' : lay.place.houses.italy ? 'PIANO' : undefined)), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3 }, 'mark', lay, ref), marks: THREE.BufferGeometry[] = [], decal = (s: number, len: number, d0: number, d1: number, u0: number, v0: number, u1: number, v1: number): void => { const g = strip(lay, [[d0, 0.006, u0], [d1, 0.006, u1]], s, s + len, 1, 2), u = g.getAttribute('uv'), k = g.getAttribute('trk'); for (let i = 0; i < u.count; i++) u.setY(i, v0 + ((k.getY(i) - s) / len) * (v1 - v0)); marks.push(g); };
  decal(-1, 3, -H, H, 0.5, 0.25, 1, 0.5); for (const s of [148, 420, 700, 1195, 1410, 1660, 1905].filter(s => !lay.place.street.wild /* no crossings on a mountain road */ && ![lay.place.setts, lay.place.paving && /* no crossings painted on Istiklal or the old Kyoto lanes */ (lay.place.paving.stone === 'granite' || lay.place.paving.stone === 'pale') ? [lay.place.paving.from, lay.place.paving.to] : undefined].some(q => q && s > q[0] - 40 && s < q[1] + 6))) { decal(s, 3.6, -H + 0.2, H - 0.2, 0, 0, 0.5, 1); decal(s - 34, 6, 2.9, 6.6, 0.5, 0.5, 1, 1); }
  if (lay.t.place === 'tokyo') for (const way of [1, -1]) marks.push(strip(lay, s => { const c = way * (s - 309) / 9 * (H - 2); return [[c - 2, 0.007 + way * 0.001, 0], [c + 2, 0.007 + way * 0.001, 0.13]]; }, 300, 318, 1, 1.5));
  const m = new THREE.Mesh(mergeGeometries(marks)!, mark); m.renderOrder = -1; out.push(m);
  if (!lay.sea) return out;
  const strait = !!lay.place.strait, sea = new THREE.PlaneGeometry(strait ? 7000 : 3000, strait ? 7000 : 3000, 1, 1).rotateX(-Math.PI / 2); sea.setAttribute('trk', new THREE.Float32BufferAttribute(new Float32Array(12), 3)); const s = new THREE.Mesh(sea, wet({ color: 0x03070d }, 'sea', lay, ref)); if (strait) s.position.set(-300, -1.7, 0); else s.position.set(-1240, -1.7, 0); out.push(s); return out;
};

/** Dark land behind the pavements, cut along the quay. */
export const land = (lay: Layout): THREE.BufferGeometry => {
  if (!lay.sea) return new THREE.PlaneGeometry(2400, 2400).rotateX(Math.PI / 2).translate(0, -0.06, 0); // inland: ground everywhere
  if (lay.place.strait) { // a land on each side of the water, out past the hills' grid: inside it the hills draw the ground themselves
    const t = lay.t, lands = straitLands(t), x0 = Math.min(...t.x) - MARGIN + 2 * CELL, x1 = Math.max(...t.x) + MARGIN - 2 * CELL, z0 = Math.min(...t.z) - MARGIN + 2 * CELL, z1 = Math.max(...t.z) + MARGIN - 2 * CELL, S = 40, p: number[] = [];
    for (let z = -2600; z < 2600; z += S) for (let x = -2900; x < 2300; x += S) { const cx = x + S / 2, cz = z + S / 2; if ((cx > x0 && cx < x1 && cz > z0 && cz < z1) || !lands.some(l => inside(l, cx, cz))) continue; p.push(x, -0.06, z, x, -0.06, z + S, x + S, -0.06, z, x + S, -0.06, z, x, -0.06, z + S, x + S, -0.06, z + S); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.computeVertexNormals(); return g; }
  const t = lay.t, quay = -H - lay.walk, SEA_TO = lay.sea, sh = new THREE.Shape(), a = t.at(-40, quay); sh.moveTo(a.x, a.z + 700); for (let s = -40; s <= SEA_TO; s += 8) { const p = t.at(s, quay); sh.lineTo(p.x, p.z); } const e = t.at(SEA_TO, quay); sh.lineTo(e.x + 60, e.z - 500); sh.lineTo(900, e.z - 500); sh.lineTo(900, a.z + 700);
  return new THREE.ShapeGeometry(sh).rotateX(Math.PI / 2).translate(0, -0.06, 0);
};
