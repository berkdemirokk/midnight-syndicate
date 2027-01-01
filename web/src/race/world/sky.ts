/** Night sky with moonlit cloud, layered far hills full of houses. */
import * as THREE from 'three';
import { canvas, seeded, softly } from './kit';
import { HAZE, inMirror, noise, time } from './shader';
import { hr } from './hour';

/** Sunset: cloud lit from below, orange near the sun and violet away from it. Day: a few bright cumulus over hazy blue. */
const sunSky = (): string => {
  const set = hr.time === 'sunset';
  return `varying vec3 d; uniform float inMirror; ${HAZE}
    float cl(vec2 q){ return texture2D(nz,q*.11).r*.60+texture2D(nz,q*.37+.3).r*.27+texture2D(nz,q*1.3).g*.13; }
    void main(){ vec3 v=normalize(d); float y=max(v.y,0.),m=max(dot(v,SUND),0.); vec3 c=skyBase(v); vec2 q=v.xz/(y+.16),sq=SUND.xz/(SUND.y+.16);
      vec2 s=${set ? 'vec2(q.x*.8+q.y*.35,q.y*1.5-q.x*.3)' : 'q*1.25+2.3'}; float a=cl(s),b=cl(s+normalize(sq-q+1e-4)*.16);
      float k=smoothstep(${set ? '.47,.68' : '.55,.70'},a)*smoothstep(.0,.10,y),edge=clamp((a-b)*${set ? '6.+.4' : '5.+.55'},0.,1.);
      float disc=smoothstep(${set ? '.99978,.99990' : '.99990,.99995'},m)*(1.-inMirror*.6); c+=SUNC*disc*${set ? '4.' : '8.'};
      ${set ? `vec3 lit=mix(vec3(.85,.26,.24),vec3(1.7,.66,.18),pow(m,3.))*(.75+.5*edge), body=mix(vec3(.13,.10,.23),vec3(.34,.14,.20),exp(-y*5.)); vec3 cc=mix(body,lit,clamp(edge*(.55+.6*pow(m,2.))+pow(m,12.)*.6,0.,1.)); c=mix(c,cc,k*.9);
      float high=smoothstep(.56,.78,cl(vec2(q.x*.35-q.y*.2,q.y*2.1)+5.1))*smoothstep(.12,.4,y); c=mix(c,vec3(1.0,.45,.40)*(.55+.6*m),high*.4*(1.-k));`
        : `vec3 cc=mix(vec3(.50,.58,.74),vec3(1.12,1.10,1.06),edge); c=mix(c,cc,k*.92); c=mix(c,vec3(.78,.83,.92),smoothstep(.60,.90,cl(vec2(q.x*.3,q.y*1.4)+7.7))*.22*smoothstep(.1,.5,y));`}
      gl_FragColor=vec4(c,1.); }`;
};

/** A low lid of rain cloud, lit from underneath by the town, drifting; now and then, far off, a flicker of lightning inside it. */
const rainSky = (): string => `varying vec3 d; uniform float inMirror,uT; ${HAZE}
  float cl(vec2 q){ return texture2D(nz,q*.11).r*.60+texture2D(nz,q*.37+.3).r*.28+texture2D(nz,q*1.3).r*.12; }
  void main(){ vec3 v=normalize(d); float y=max(v.y,0.); vec2 q=v.xz/(y+.17)+vec2(uT*.02,uT*.008);
    float a=cl(q), b=cl(q*2.1+4.7-uT*.012); vec3 c=mix(vec3(.006,.012,.034),vec3(.030,.040,.074),smoothstep(.38,.66,a))+vec3(.030,.026,.030)*smoothstep(.5,.75,b);
    c+=vec3(.095,.050,.040)*exp(-y*8.)*(.55+.9*a); // the town's sodium glow on the cloud base
    float slot=floor(uT/9.), t=fract(uT/9.)*9., h=fract(sin(slot*91.3)*4375.85), bolt=step(.55,h)*(exp(-abs(t-.3)*18.)+.6*exp(-abs(t-.55)*26.));
    vec2 to=vec2(cos(h*40.),sin(h*40.)); c+=vec3(.55,.62,.85)*bolt*smoothstep(.35,.75,a)*pow(max(dot(normalize(v.xz),to),0.),6.)*exp(-y*2.5)*(1.-inMirror*.4);
    gl_FragColor=vec4(c,1.); }`;

export const sky = (): THREE.Mesh => {
  const m = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, uniforms: { nz: { value: noise }, inMirror, uT: time },
    vertexShader: `varying vec3 d; varying vec4 cp,mp; void main(){ d=position; cp=projectionMatrix*vec4(mat3(modelViewMatrix)*position,1.); mp=projectionMatrix*vec4(mat3(modelViewMatrix)*vec3(-.565,.328,-.757),1.); gl_Position=cp.xyww; }`,
    fragmentShader: hr.sun ? sunSky() : hr.rain ? rainSky() : `varying vec3 d; varying vec4 cp,mp; uniform float inMirror; uniform mat4 projectionMatrix; ${HAZE}
      float cl(vec2 q){ return texture2D(nz,q*.11).r*.62+texture2D(nz,q*.37+.3).r*.26+texture2D(nz,q*1.3).r*.12; }
      void main(){ vec3 v=normalize(d),mo=normalize(vec3(-.565,.328,-.757)); float y=max(v.y,0.); vec3 c=skyBase(v); vec2 q=v.xz/(y+.22),mq=mo.xz/(mo.y+.22);
        vec2 g=v.xz/(1.+y)*230.; vec2 cell=floor(g); float h=fract(sin(dot(cell,vec2(127.1,311.7)))*43758.5453); float star=step(.9972,h)*smoothstep(.5,.05,length(fract(g)-.5))*fract(h*9173.); 
        float a=cl(q),b=cl(q+normalize(mq-q+1e-4)*.55); float k=smoothstep(.40,.60,a)*smoothstep(.0,.16,y); float near=max(dot(v,mo),0.); // cloud thins towards the moon side: lit edge
        c+=vec3(.55,.6,.7)*star*(1.-k)*smoothstep(.12,.5,y); float edge=clamp((a-b)*5.+.35,0.,1.);
        // measured on the picture plane, not by angle: by angle the moon stretches into an ellipse near the picture's edge
        vec2 off=(cp.xy/cp.w-mp.xy/mp.w)/vec2(projectionMatrix[0][0],projectionMatrix[1][1]); float mr=mp.w>0.?dot(off,off):9.; float disc=1.-smoothstep(.0180*.0180,.0208*.0208,mr); vec3 mc=vec3(.98,.95,.86)*(.62+.6*texture2D(nz,(v.xy-mo.xy)*9.).r); c=mix(c,mc,disc*(1.-inMirror*.85)); c+=(vec3(.045,.052,.070)*exp(-mr*140.)+vec3(.018,.022,.032)*exp(-mr*14.))*(1.-inMirror*.7);
        vec3 cc=vec3(.008,.010,.020)+vec3(.120,.136,.185)*edge*(.20+pow(near,4.)*.85)*(1.-inMirror*.45)+vec3(.048,.026,.028)*exp(-y*7.)*(1.15-edge); c=mix(c,cc,k*.86);
        gl_FragColor=vec4(c,1.); }` });
  const s = new THREE.Mesh(new THREE.SphereGeometry(10, 32, 16), m); s.frustumCulled = false; s.renderOrder = -10; return s;
};

/** One ring of hills: silhouettes of stacked houses with lit windows, paler the farther they stand.
 *  near: the far bank of a narrow inlet, a low hill packed with houses whose roofs, domes and minarets make the skyline, with little air in front. */
const hills = (seed: number, high: number, haze: number, lights: number, near = false): HTMLCanvasElement => canvas(2048, 256, c => {
  const r = seeded(seed), T = Math.PI * 2, [a1, a3, a7] = near ? [0.1, 0.06, 0.05] : [0.26, 0.15, 0.07], top = (x: number): number => { const f = x / 2048; return 256 - high * ((near ? 0.7 : 0.52) + a1 * Math.sin(f * T + seed) + a3 * Math.sin(f * T * 3 + seed * 2) + a7 * Math.sin(f * T * 7 + seed)); };
  // hill: ground and trees near → far; wall: what a house front adds; far: the air in front of it
  const P = { night: { hill: [9, 11, 20], far: [35, 33, 54], wall: [9, 7, 6], foot: '120,66,34' }, sunset: { hill: [32, 24, 42], far: [112, 70, 100], wall: [24, 10, 6], foot: '225,125,80' }, day: { hill: [52, 76, 54], far: [142, 170, 204], wall: [26, 24, 20], foot: '178,200,226' } }[hr.time];
  const shade = (k: number): string => `rgb(${P.hill.map((v, i) => Math.round(v + (P.far[i] - v) * haze + k * P.wall[i])).join()})`;
  const wallCol = (k: number): string => { if (hr.time !== 'day') return shade(0.25 + k * 1.1); const w = [[216, 206, 188], [198, 160, 128], [224, 220, 210], [164, 106, 84], [186, 180, 168]][Math.floor(r() * 5)]; return `rgb(${w.map((v, i) => Math.round(v + (P.far[i] - v) * (0.3 + haze * 0.4))).join()})`; };
  c.fillStyle = shade(0); c.beginPath(); c.moveTo(0, 256); for (let x = 0; x <= 2048; x += 3) c.lineTo(x, top(x) + (r() < 0.4 ? r() * 3 : 0)); c.lineTo(2048, 256); c.fill();
  // Trees on the crest, then terraces of house fronts from top to shore
  for (let i = 0; i < 900; i++) { const x = r() * 2048, y = top(x); c.fillStyle = shade(-0.3); c.beginPath(); c.arc(x, y + 1, 1.5 + r() * 3.5, 0, 7); c.fill(); }
  // Close up the crest is not a ridge but a roofline: blocks of flats, domes and minarets stand up out of it
  if (near) for (let x = r() * 20; x < 2048; x += 8 + r() * 26) {
    const y = top(x) + 2, k = r(), w = 10 + r() * 22; c.fillStyle = shade(-0.1 + r() * 0.3);
    if (k < 0.07) { const d = 7 + r() * 6; c.beginPath(); c.arc(x + d, y - 4, d, Math.PI, 0); c.fill(); c.fillRect(x, y - 4, d * 2, 6); for (const e of [-3, d * 2 + 1]) { c.fillRect(x + e, y - 30 - r() * 8, 2, 34); c.beginPath(); c.moveTo(x + e - 0.6, y - 30); c.lineTo(x + e + 1, y - 38); c.lineTo(x + e + 2.6, y - 30); c.fill(); } x += d * 2; }
    else if (k < 0.45) { const h = 5 + r() * 14; c.fillRect(x, y - h, w, h + 4); if (r() < 0.6) { c.beginPath(); c.moveTo(x - 1, y - h); c.lineTo(x + w / 2, y - h - 3 - r() * 3); c.lineTo(x + w + 1, y - h); c.fill(); } }
  }
  const soft = (shrink: number, draw: (c: CanvasRenderingContext2D) => void): void => (hr.time === 'day' ? softly(c, shrink, draw) : draw(c)); // by day hard little squares alias into pixels across the water
  soft(2, c => {
  for (let j = 0; j < 11; j++) for (let x = r() * 12; x < 2048; ) { const f = (j + 0.6) / 11, t = top(x), y = t + (256 - t) * f + (r() - 0.5) * 5, sc = hr.time === 'day' && !near ? 0.66 : 1, w = (9 + r() * 15) * sc, h = (8 + r() * 11 + f * 6) * sc; if (r() < (hr.time === 'day' ? (near ? 0.8 : j % 3 === 1 ? 0.85 : 0.12) : 0.72)) { c.fillStyle = wallCol(r() + f * 0.7); c.globalAlpha = hr.time === 'day' ? 0.85 : 1; c.fillRect(x, y - h, w, h + 3); c.globalAlpha = 1; if (hr.time === 'day') { // by day a house is a wall with rows of windows under a tiled roof, among garden trees
        c.fillStyle = `rgb(${[186, 118, 98].map((v, i) => Math.round(v + (P.far[i] - v) * (0.2 + haze * 0.6))).join()})`; c.beginPath(); c.moveTo(x - 1, y - h + 1); c.lineTo(x + w * 0.5, y - h - 5); c.lineTo(x + w + 1, y - h + 1); c.fill(); c.fillRect(x - 1, y - h, w + 2, 3.5); for (let k = 0; k < 3; k++) { c.fillStyle = shade(-0.3 + r() * 0.7); c.beginPath(); c.arc(x + w + r() * 9 - 2, y - r() * 6 + 1, 2 + r() * 4.5, 0, 7); c.fill(); } }
      else if (r() < 0.5) { c.fillStyle = shade(-0.2); c.beginPath(); c.moveTo(x - 0.8, y - h); c.lineTo(x + w / 2, y - h - 2.6); c.lineTo(x + w + 0.8, y - h); c.fill(); }
      for (let q = 0; q < 3; q++) if (r() < lights * (hr.time === 'day' ? 0 : hr.lamp)) { const warm = r(); c.fillStyle = warm < 0.72 ? `rgba(255,${168 + r() * 50},${84 + r() * 60},${0.35 + r() * 0.65})` : warm < 0.9 ? `rgba(255,236,205,${0.3 + r() * 0.6})` : `rgba(170,205,255,${0.3 + r() * 0.5})`; c.fillRect(x + 1 + r() * (w - 4), y - h + 1 + r() * (h - 3), 2.4, 2.8); } } x += w + r() * 5; }
  });
  // Broad soft woods between the terraces break up the grid of houses
  if (hr.time === 'day') soft(3, c => { for (let i = 0; i < (near ? 70 : 180); i++) { const x = r() * 2048, t = top(x), y = t + (250 - t) * r(); c.fillStyle = shade(-0.45 + r() * 0.5); for (let k = 0; k < 4; k++) { c.beginPath(); c.ellipse(x + k * 13 + r() * 8, y + r() * 8, 10 + r() * 12, 7 + r() * 8, 0, 0, 7); c.fill(); } } });
  // By day the air between turns the whole far side pale and blue, and takes the hard contrast out of it
  if (hr.time === 'day') { c.globalCompositeOperation = 'source-atop'; c.fillStyle = `rgba(150,180,214,${(near ? 0.1 : 0.42) + haze * 0.3})`; c.fillRect(0, 0, 2048, 256); c.globalCompositeOperation = 'source-over'; }
  const g = c.createLinearGradient(0, 150, 0, 256); g.addColorStop(0, '#0000'); g.addColorStop(1, `rgba(${P.foot},${0.18 + haze * 0.2})`); c.globalCompositeOperation = 'source-atop'; c.fillStyle = g; c.fillRect(0, 0, 2048, 256);
});
/** k: nearer by this much (a narrow inlet), at the same angle above the water. */
export const farShore = (k = 1): THREE.Mesh[] => (k < 1
  ? [[1900 * k, 5, 250 * k, 112, 0.3, 0.24, 8], [1450 * k, 9, 170 * k, 128, 0.06, 0.42, 6]] as const // an inlet: the far bank is a low built-up hill, close and clear
  : [[1900 * k, 5, 250 * k, 150, 0.9, 0.24, 8], [1450 * k, 9, 170 * k, 205, 0.25, 0.42, 6]] as const).map(([R, seed, h, high, hz, li, rep], i) => {
  const t = new THREE.CanvasTexture(hills(seed, high, hz, li, k < 1)); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = THREE.RepeatWrapping; t.repeat.x = rep; t.anisotropy = 4; const m = new THREE.Mesh(new THREE.CylinderGeometry(R, R, h, 48, 1, true), new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.BackSide, fog: false, depthWrite: false })); m.position.y = h / 2 - 4 * k; m.renderOrder = -9 + i; return m;
});

/** Uludag behind Yildirim: one broad ridge with snow along its summits, on the side the road climbs towards. */
export const mountain = (): THREE.Mesh => {
  const col = { night: ['#141a2a', '#5d6a8c'], sunset: ['#4a3652', '#e8a9a0'], day: ['#4a6482', '#e4ecf4'] }[hr.time], R = 1750, H = 780;
  const t = new THREE.CanvasTexture(canvas(1024, 256, c => {
    const top = (x: number): number => 256 - 230 * Math.sin((Math.PI * x) / 1024) ** 0.6 * (0.8 + 0.12 * Math.sin(x / 90) + 0.07 * Math.sin(x / 37 + 2) + 0.02 * Math.sin(x / 11));
    const ridge = (): void => { c.beginPath(); c.moveTo(0, 256); for (let x = 0; x <= 1024; x += 4) c.lineTo(x, top(x)); c.lineTo(1024, 256); c.fill(); };
    c.fillStyle = col[0]; ridge(); c.globalCompositeOperation = 'source-atop'; c.fillStyle = col[1];
    // Snow above one ragged height, with short gullies running on down
    // snow down to a ragged line, its edge soft, thinning into streaks down the gullies and ribs: no hard cut edges or solid triangles
    for (let x = 0; x < 1024; x += 2) { const line = 104 + 18 * Math.sin(x / 61) + 9 * Math.sin(x / 23 + 1) + 6 * Math.sin(x / 7.3), gully = Math.max(0, Math.sin(x / 29 + Math.sin(x / 71) * 2)) ** 4 * (34 + 18 * Math.sin(x / 97)), end = line + gully;
      const g = c.createLinearGradient(0, end - 18, 0, end + 6); g.addColorStop(0, col[1]); g.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = col[1]; c.globalAlpha = 0.92; c.fillRect(x, 0, 2, end - 18); c.fillStyle = g; c.fillRect(x, end - 18, 2, 24); }
    c.globalAlpha = 1;
    // forest on the lower slopes, darker towards the foot
    const foot = c.createLinearGradient(0, 120, 0, 256); foot.addColorStop(0, 'rgba(20,40,30,0)'); foot.addColorStop(1, hr.time === 'day' ? 'rgba(34,58,48,0.75)' : 'rgba(8,12,16,0.6)'); c.fillStyle = foot; c.fillRect(0, 120, 1024, 136);
    c.globalAlpha = 1;
  }));
  t.colorSpace = THREE.SRGBColorSpace; t.wrapS = THREE.RepeatWrapping; t.repeat.x = 3; // three summits round the ring, not one ridge stretched flat; the ends meet in a valley
  const m = new THREE.Mesh(new THREE.CylinderGeometry(R, R, H, 48, 1, true) /* all round, so no cut end shows: from anywhere on the lap the mountains stand over the low roofs */, new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.BackSide, fog: false, depthWrite: false })); m.position.y = H / 2 - 30; m.renderOrder = -9; return m;
};
