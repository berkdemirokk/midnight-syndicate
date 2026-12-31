/** Pictures drawn in code: shop signs, people, foliage, ironwork, walls, plus the road, pavement and decal maps. */
import * as THREE from 'three';
import { hr } from './hour';
import { canvas, seeded, type Cell, type Rnd, softly } from './kit';

const AW = 2048, AH = 1024;
/** A 128 x 192 card of the vegetation picture, i from the left; u runs past 1 so the shader knows to look there. */
const vcell = (i: number): Cell => [1 + (i * 128 + 2) / 512, 1 - 190 / 192, 1 + (i * 128 + 126) / 512, 1 - 2 / 192];
const cell = (x: number, y: number, w: number, h: number, pad = 2): Cell => [(x + pad) / AW, 1 - (y + h - pad) / AH, (x + w - pad) / AW, 1 - (y + pad) / AH];
// All names are invented for this game; the words are ordinary Turkish trades
const SHOPS: [string, string, string, 0 | 1][] = [['Yakamoz Balık', '#0d2b3e', '#ffe6b8', 0], ['Çınaraltı Kahvesi', '#2b1a10', '#ffd890', 0], ['MERCAN PASTANESİ', '#5a1020', '#ffe9d0', 1], ['Poyraz Kitabevi', '#123326', '#f6e7c0', 0], ['LODOS LOKANTASI', '#101318', '#ffcf7a', 1], ['Nar Çiçek Evi', '#3d1230', '#ffd9e4', 0], ['Martı Çay Bahçesi', '#5b1414', '#fff0d0', 0], ['SEDEF KUYUMCU', '#0c1c18', '#ffe08a', 1],
  ['İskele Fırını', '#4a2a10', '#ffe6bc', 0], ['DALGA SAAT', '#14161c', '#d8ecff', 1], ['Erguvan Terzi', '#32204a', '#f4dcff', 0], ['KANDİLLİ EV YEMEKLERİ', '#1c2a14', '#ffeab0', 1], ['Fener Antika', '#1d2230', '#ffd080', 0], ['MANOLYA BUTİK', '#e9dfcc', '#3a1a14', 1], ['Simitçi Rıza', '#7a2a10', '#fff2d8', 0], ['BOĞAZ ECZANESİ', '#f0f2ee', '#0a7a3a', 1]];
const BLADES: [string, string, string][] = [['OTEL', '#101624', '#ff5a48'], ['KAHVE', '#24130a', '#ffc660'], ['ECZANE', '#e8f4ea', '#0c8a3c'], ['BALIK', '#0b2436', '#8fe0ff'], ['ÇAY', '#5b0f12', '#ffe9c0'], ['KİTAP', '#12281c', '#ffe08a'], ['PANSİYON', '#1a1230', '#ff9ad0'], ['LOKANTA', '#200d10', '#ffb45a']];
/** Pale signs need less light than dark ones with bright letters. */
export const BLADE_GLOW = BLADES.map(b => (parseInt(b[1].slice(1, 3), 16) > 128 ? 0.42 : 1.15));
export const SIGN = SHOPS.map((_, i) => cell((i % 2) * 512, Math.floor(i / 2) * 64, 512, 64)), BLADE = BLADES.map((_, i) => cell(1024 + i * 64, 0, 64, 192));
/** Signs of the stalls on the square, 128 x 32 each. */
export const STALL = Array.from({ length: 6 }, (_, i) => cell(768 + (i % 2) * 128, 896 + Math.floor(i / 2) * 32, 128, 32, 1));
export const CHEVRON = cell(1024, 192, 256, 128), STRIPE = [cell(1280, 192, 128, 64), cell(1408, 192, 128, 64)], SHUTTER = cell(256, 896, 256, 128), BARK = cell(384, 768, 128, 128), MENU = cell(1408, 256, 128, 64);
/** Rooms behind the shop windows of the apartment blocks (clothes, shoes and bags, books), and the dressed figures that stand in front of them. */
const ROOMS = [[1536, 0, 512, 208], [1536, 208, 512, 208], [0, 512, 448, 256]] as const;
export const ROOM = ROOMS.map(([x, y, w, h]) => cell(x, y, w, h)), FIGURE = Array.from({ length: 4 }, (_, i) => cell(448 + i * 112, 512, 112, 256));
export const LEAF = [cell(896, 512, 256, 256), cell(1152, 512, 256, 256)];
/** Conifers drawn as cut-out pictures for crossed cards: two firs (tiers of drooping needle sprays) and a cypress (a dense flame), in greys the
 *  vertex colour tints; and a tuft of grass for the verges. The dressing atlas has no room left, so they live in a picture of their own (vegAtlas),
 *  addressed by u past 1: the dressing shader samples it there (shader.ts face). */
export const FIR: Cell[] = [vcell(0), vcell(1)], CYPRESS = vcell(2), TUFT = vcell(3);
/** Old brick in courses; a louvred shutter leaf (grey, painted by the vertex colour). */
export const BRICK = cell(1920, 512, 128, 256), LOUVRE = cell(1984, 768, 64, 192, 1);
export const RAIL = cell(1408, 512, 512, 128), CONCRETE = cell(1408, 640, 512, 128), TILES = cell(0, 768, 256, 256), CRATE = cell(256, 768, 128, 128), STAR = cell(512, 768, 256, 256), PLANT = cell(768, 768, 256, 128), FLAG = cell(1024, 768, 192, 128), LITTER = cell(1024, 896, 256, 128), SIMIT = cell(1280, 768, 128, 128), CART = cell(1280, 896, 256, 64), BOARD = cell(1536, 768, 256, 256), PANE = [cell(1792, 768, 96, 192, 1), cell(1888, 768, 96, 192, 1)];

const speckle = (c: CanvasRenderingContext2D, r: Rnd, x: number, y: number, w: number, h: number, n: number, a: number, max = 26): void => { c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); for (let i = 0; i < n; i++) { const q = r() < 0.6 ? 0 : 255, s = 2 + r() * max; c.fillStyle = `rgba(${q},${q},${q},${a * r()})`; c.beginPath(); c.ellipse(x + r() * w, y + r() * h, s, s * (0.4 + r()), r() * 3, 0, 7); c.fill(); } c.restore(); };

/** A soft pool of light. */
const pool = (c: CanvasRenderingContext2D, x: number, y: number, R: number, col: string): void => { const g = c.createRadialGradient(x, y, 0, x, y, R); g.addColorStop(0, col); g.addColorStop(1, col.slice(0, 7) + '00'); c.fillStyle = g; c.fillRect(x - R, y - R, R * 2, R * 2); };
/** A shop seen through its window: lit back wall, dark ceiling with spots, oak floor, and what it sells. kind 0 clothes, 1 shoes and bags, 2 books. */
const room = (c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, kind: number, r: Rnd): void => {
  c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); const top = y + h * 0.13, foot = y + h * 0.84, g = c.createLinearGradient(0, top, 0, foot); [['#b08a62', '#6e4c30'], ['#a98f78', '#64503f'], ['#6b4a2c', '#3a2414']][kind].forEach((q, i) => g.addColorStop(i, q)); c.fillStyle = g; c.fillRect(x, top, w, foot - top);
  c.fillStyle = '#1c1511'; c.fillRect(x, y, w, h * 0.13); const f = c.createLinearGradient(0, foot, 0, y + h); f.addColorStop(0, '#5a3a22'); f.addColorStop(1, '#9a6c40'); c.fillStyle = f; c.fillRect(x, foot, w, y + h - foot); c.strokeStyle = '#2c1a0c70'; c.lineWidth = 1; for (let i = -9; i < 10; i++) { c.beginPath(); c.moveTo(x + w / 2 + i * w * 0.06, foot); c.lineTo(x + w / 2 + i * w * 0.15, y + h); c.stroke(); }
  const spots = kind === 2 ? 4 : 6; for (let i = 0; i < spots; i++) pool(c, x + (w * (i + 0.5)) / spots, top + h * 0.1, h * 0.3, '#ffd9a0a0');
  // shelf boards with light under each, filled by put()
  const shelf = (a: number, b: number, n: number, y0: number, y1: number, put: (px: number, py: number, step: number) => number): void => { c.fillStyle = '#2a1a10b0'; c.fillRect(a, y0, b - a, y1 - y0); const st = (y1 - y0) / n; for (let i = 0; i < n; i++) { const u = y0 + i * st, l = c.createLinearGradient(0, u, 0, u + st); l.addColorStop(0, '#ffd08cd0'); l.addColorStop(0.7, '#c8864420'); c.fillStyle = l; c.fillRect(a, u, b - a, st); for (let q = a + 3; q < b - 4;) q += put(q, u + st - 3, st - 5); c.fillStyle = '#23150c'; c.fillRect(a, u + st - 3, b - a, 3); } c.strokeStyle = '#23150c'; c.lineWidth = 3; c.strokeRect(a, y0, b - a, y1 - y0); };
  const CLOTH = ['#2b2e3a', '#6a2a30', '#c9b28c', '#e4d8c4', '#3d5046', '#86684a', '#1b1b20', '#7c8a96', '#a8553a'], pick = (): string => CLOTH[Math.floor(r() * CLOTH.length)];
  const rail = (a: number, b: number, ry: number, len: number): void => { let q = a + 4; while (q < b - 6) { const d = 5 + r() * 6, l = len * (0.75 + r() * 0.35), col = pick(); c.fillStyle = col; c.beginPath(); c.moveTo(q + d * 0.5, ry + 2); c.lineTo(q + d + 1, ry + 9); c.lineTo(q + d + 1.5, ry + l); c.lineTo(q - 1, ry + l); c.lineTo(q, ry + 9); c.fill(); const s = c.createLinearGradient(q - 1, 0, q + d + 1, 0); s.addColorStop(0, '#ffe2b440'); s.addColorStop(1, '#0009'); c.fillStyle = s; c.fillRect(q - 1, ry + 7, d + 2.5, l - 7); q += d + 0.6; } c.strokeStyle = '#d8b070'; c.lineWidth = 2; c.beginPath(); c.moveTo(a, foot + 4); c.lineTo(a, ry); c.lineTo(b, ry); c.lineTo(b, foot + 4); c.stroke(); };
  const bag = (px: number, py: number, s: number): number => { const b = s * (0.55 + r() * 0.4), t = b * (0.7 + r() * 0.3); c.fillStyle = pick(); c.beginPath(); c.moveTo(px + b * 0.1, py - t); c.lineTo(px + b * 0.9, py - t); c.lineTo(px + b, py); c.lineTo(px, py); c.fill(); c.strokeStyle = '#1a120c'; c.lineWidth = 1.5; c.beginPath(); c.arc(px + b / 2, py - t, b * 0.27, Math.PI, 0); c.stroke(); c.fillStyle = '#fff2'; c.fillRect(px + b * 0.12, py - t, b * 0.76, 2); return b + 5 + r() * 6; };
  const shoes = (px: number, py: number): number => { c.fillStyle = pick(); for (const o of [0, 9]) { c.beginPath(); c.moveTo(px + o, py - 8); c.lineTo(px + o + 5, py - 8); c.quadraticCurveTo(px + o + 8, py - 4, px + o + 16, py - 3); c.lineTo(px + o + 16, py); c.lineTo(px + o, py); c.fill(); } return 32 + r() * 8; };
  const spine = (px: number, py: number, s: number): number => { const b = 2.5 + r() * 4.5, t = s * (0.62 + r() * 0.3); c.fillStyle = ['#6a3028', '#33414e', '#b39c74', '#45523e', '#8e6434', '#c4b290', '#2e2622', '#54383a'][Math.floor(r() * 8)]; c.fillRect(px, py - t, b, t); c.fillStyle = '#fff3'; c.fillRect(px, py - t + 3, b, 1.2); return b + (r() < 0.06 ? 7 : 0.5); };
  if (kind === 0) { rail(x + w * 0.05, x + w * 0.29, y + h * 0.4, h * 0.32); rail(x + w * 0.71, x + w * 0.95, y + h * 0.4, h * 0.34); shelf(x + w * 0.35, x + w * 0.5, 4, y + h * 0.3, foot - 4, (px, py) => { const n = 2 + Math.floor(r() * 3); for (let i = 0; i < n; i++) { c.fillStyle = pick(); c.fillRect(px, py - 4 - i * 4, 17, 3.6); } return 21; }); c.fillStyle = '#e8c890'; c.fillRect(x + w * 0.55, y + h * 0.27, w * 0.09, h * 0.55); c.fillStyle = '#8a6a4c'; c.fillRect(x + w * 0.556, y + h * 0.285, w * 0.078, h * 0.52); }
  if (kind === 1) { shelf(x + w * 0.04, x + w * 0.36, 4, y + h * 0.24, foot - 4, (px, py) => shoes(px, py)); shelf(x + w * 0.41, x + w * 0.96, 3, y + h * 0.24, foot - 4, bag); }
  if (kind === 2) { shelf(x + w * 0.02, x + w * 0.47, 6, y + h * 0.17, foot - 2, spine); shelf(x + w * 0.53, x + w * 0.98, 6, y + h * 0.17, foot - 2, spine); }
  // a low table in the middle of the room, with a few things laid out
  const tx = x + w * 0.4, tw = w * 0.22, ty = y + h * 0.76; c.fillStyle = '#0005'; c.beginPath(); c.ellipse(tx + tw / 2, y + h * 0.93, tw * 0.6, 7, 0, 0, 7); c.fill(); c.fillStyle = '#3a2414'; c.fillRect(tx + 4, ty, 4, h * 0.17); c.fillRect(tx + tw - 8, ty, 4, h * 0.17); c.fillStyle = '#c89a62'; c.fillRect(tx, ty - 4, tw, 6); for (let q = tx + 6; q < tx + tw - 16; q += 20) for (let i = 0; i < 3; i++) { c.fillStyle = pick(); c.fillRect(q, ty - 8 - i * 4, 15, 3.6); }
  for (let i = 0; i < spots; i++) { const sx = x + (w * (i + 0.5)) / spots; if (kind === 2) { c.fillStyle = '#0c0a08'; c.fillRect(sx - 0.7, y, 1.4, h * 0.12); c.beginPath(); c.moveTo(sx - 4, y + h * 0.12); c.lineTo(sx + 4, y + h * 0.12); c.lineTo(sx + 13, y + h * 0.18); c.lineTo(sx - 13, y + h * 0.18); c.fill(); } const sy = y + h * (kind === 2 ? 0.185 : 0.09); pool(c, sx, sy, 17, '#fff0d0ff'); c.fillStyle = '#fffaf0'; c.beginPath(); c.ellipse(sx, sy, 5, 2.4, 0, 0, 7); c.fill(); }
  // the far corners sink into shade, or the room is a poster
  for (const s of [0, 1]) { const v = c.createLinearGradient(s ? x + w : x, 0, s ? x + w * 0.84 : x + w * 0.16, 0); v.addColorStop(0, '#0a0604c0'); v.addColorStop(1, '#0a060400'); c.fillStyle = v; c.fillRect(x, y, w, h); } c.restore();
};
/** A dressed shop-window figure, 1.9 m in 246 px: long coat, evening dress, suit, knitwear and trousers. Lit from the spots above. */
const figure = (c: CanvasRenderingContext2D, x: number, y: number, i: number): void => {
  const cx = x + 56, skin = '#cbb59a', path = (pts: readonly (readonly [number, number])[]): void => { c.beginPath(); pts.forEach(([a, b], k) => (k ? c.lineTo(cx + a, y + b) : c.moveTo(cx + a, y + b))); for (let k = pts.length - 1; k >= 0; k--) c.lineTo(cx - pts[k][0], y + pts[k][1]); c.closePath(); };
  const shade = (dark: number): void => { const g = c.createLinearGradient(cx - 34, 0, cx + 34, 0); g.addColorStop(0, `rgba(0,0,0,${dark})`); g.addColorStop(0.42, 'rgba(255,226,184,.22)'); g.addColorStop(1, `rgba(0,0,0,${dark + 0.12})`); c.fillStyle = g; c.fill(); }, line = (col: string, wd: number, ...p: [number, number][]): void => { c.strokeStyle = col; c.lineWidth = wd; c.beginPath(); p.forEach(([a, b], k) => (k ? c.lineTo(cx + a, y + b) : c.moveTo(cx + a, y + b))); c.stroke(); };
  c.lineCap = c.lineJoin = 'round'; c.fillStyle = '#8a8078'; c.beginPath(); c.ellipse(cx, y + 249, 24, 4, 0, 0, 7); c.fill(); const legs = (col: string, a: number, from: number): void => { line(col, a, [-8, from], [-9, 200], [-11, 236]); line(col, a, [8, from], [10, 200], [13, 236]); line('#17120f', 9, [-13, 243], [-9, 243]); line('#17120f', 9, [12, 243], [17, 243]); };
  legs(i === 1 ? skin : ['#1d1c22', '', '#20283a', '#b7a486'][i], i === 1 ? 8 : 15, 130); const col = ['#a8865a', '#7a1c2c', '#28324a', '#d9cdb8'][i], arm = i === 1 ? skin : col, wa = i === 1 ? 8 : 13; line(arm, wa, [-20, 58], [-28, 92], [-22, 126]); line(arm, wa, [20, 58], [29, 90], i === 3 ? [12, 104] : [24, 126]); c.fillStyle = skin; for (const [a, b] of [[-22, 131], i === 3 ? [9, 104] : [24, 131]]) { c.beginPath(); c.arc(cx + a, y + b, 4.5, 0, 7); c.fill(); }
  c.fillStyle = skin; c.fillRect(cx - 5, y + 34, 10, 16); c.beginPath(); c.ellipse(cx, y + 21, 11, 15, 0, 0, 7); c.fill(); shade(0.25);
  path([[[6, 46], [22, 52], [23, 74], [18, 104], [24, 140], [30, 190]], [[10, 52], [16, 56], [17, 76], [12, 100], [20, 130], [36, 214]], [[7, 46], [24, 52], [24, 80], [19, 108], [22, 142]], [[8, 44], [23, 52], [24, 84], [22, 122]]][i] as [number, number][]); c.fillStyle = col; c.fill(); shade(0.42);
  if (i === 0) { line('#0006', 1.5, [0, 60], [0, 188]); line('#4a3420', 5, [-18, 106], [18, 106]); c.fillStyle = '#7a2430'; c.fillRect(cx - 12, y + 42, 24, 9); c.fillRect(cx + 2, y + 48, 8, 44); } if (i === 1) for (const o of [-20, -9, 3, 15]) line('#0004', 1.5, [o * 0.4, 108], [o, 210]); if (i === 2) { c.fillStyle = '#efe8dc'; c.beginPath(); c.moveTo(cx - 8, y + 46); c.lineTo(cx + 8, y + 46); c.lineTo(cx, y + 84); c.fill(); line('#7a1c24', 4, [0, 52], [0, 78]); line('#0007', 1.5, [0, 84], [0, 140]); } if (i === 3) { for (let k = 0; k < 9; k++) line('#0002', 1, [-20, 58 + k * 7], [20, 58 + k * 7]); c.fillStyle = '#5a3420'; c.fillRect(cx + 4, y + 104, 26, 22); }
};
/** A spray of plane leaves: dark ones behind, lit ones in front, thinning out to single leaves at the rim so no outline shows. */
const leaves = (c: CanvasRenderingContext2D, x: number, y: number, r: Rnd): void => {
  c.strokeStyle = '#4a3e2c'; for (let i = 0; i < 7; i++) { const a = (i / 7) * 6.283 + r(); c.lineWidth = 2.5; c.beginPath(); c.moveTo(x + 128, y + 150); c.quadraticCurveTo(x + 128 + Math.cos(a) * 30, y + 128 + Math.sin(a) * 30, x + 128 + Math.cos(a) * 82, y + 128 + Math.sin(a) * 76); c.stroke(); }
  const lobes = Array.from({ length: 7 }, (_, i) => ({ a: (i / 7) * 6.283 + r(), d: 34 + r() * 34, s: 30 + r() * 20 }));
  for (let i = 0; i < 430; i++) { const f = i / 430, l = lobes[Math.floor(r() * 7)], a = r() * 6.283, g = Math.sqrt(-2 * Math.log(1 - r() * 0.93)) * l.s * 0.52, px = x + 128 + Math.cos(l.a) * l.d + Math.cos(a) * g, py = y + 128 + Math.sin(l.a) * l.d * 0.9 + Math.sin(a) * g, s = 5 + r() * 6; if (Math.hypot(px - x - 128, py - y - 128) > 114) continue;
    const v = 0.38 + f * 0.5 + r() * 0.22, dry = r() < 0.12; c.fillStyle = dry ? `rgb(${160 * v},${120 * v},${64 * v})` : `rgb(${(112 + r() * 30) * v},${130 * v},${72 * v})`; c.save(); c.translate(px, py); c.rotate(r() * 6.3); c.scale(1, 0.55 + r() * 0.45); c.beginPath(); for (let k = 0; k < 10; k++) { const q = (k / 10) * 6.283, z = s * (k % 2 ? 0.52 : 1); c.lineTo(Math.cos(q) * z, Math.sin(q) * z); } c.fill(); c.strokeStyle = '#0003'; c.lineWidth = 0.8; c.beginPath(); c.moveTo(-s * 0.8, 0); c.lineTo(s * 0.8, 0); c.stroke(); c.restore(); }
};

/** A conifer, 128 x 192, its foot at the bottom middle. kind 0 and 1: a fir, tier on tier of needle sprays drooping from the trunk, ragged at
 *  every edge, darker inside and underneath, lit at the tips; 2: a cypress, a tight flame of upturned sprays. Grey: the vertex colour greens it. */
const conifer = (c: CanvasRenderingContext2D, x: number, y: number, r: Rnd, kind: number): void => {
  c.save(); c.beginPath(); c.rect(x + 1, y + 1, 126, 190); c.clip(); const cx = x + 64, foot = y + 190, top = y + 6;
  const spray = (px: number, py: number, len: number, a: number, v: number): void => { // one spray: a twig and the needles off it
    c.strokeStyle = `rgb(${v * 0.62},${v * 0.62},${v * 0.6})`; c.lineWidth = 1.4; c.beginPath(); c.moveTo(px, py); const ex = px + Math.cos(a) * len, ey = py + Math.sin(a) * len; c.lineTo(ex, ey); c.stroke();
    for (let k = 0; k < len * 1.6; k++) { const f = k / (len * 1.6), qx = px + (ex - px) * f, qy = py + (ey - py) * f, n = (r() - 0.5) * 2, w = 3 + (1 - f) * 4 + r() * 3, l = v * (0.75 + f * 0.45 + r() * 0.2);
      c.strokeStyle = `rgb(${Math.min(255, l)},${Math.min(255, l * 1.02)},${Math.min(255, l * 0.95)})`; c.lineWidth = 1 + r() * 0.8; c.beginPath(); c.moveTo(qx, qy); c.lineTo(qx + Math.cos(a + 1.3 * n + 0.6) * w, qy + Math.sin(a + 1.3 * n + 0.6) * w + 2); c.stroke(); } };
  if (kind < 2) {
    c.fillStyle = 'rgb(70,58,46)'; c.fillRect(cx - 3, top + 40, 6, foot - top - 40); // the trunk shows between the tiers low down
    const tiers = 11 + kind * 2; for (let t = 0; t < tiers; t++) { const f = t / (tiers - 1), py = top + 6 + f * (foot - top - 22) + (r() - 0.5) * 4, reach = 6 + f * 54 + (r() - 0.5) * 8, v = 120 + (1 - f) * 40 + r() * 30;
      for (const side of [-1, 1]) for (let k = 0; k < 3 + Math.floor(f * 3); k++) { const a = (side < 0 ? Math.PI : 0) + side * (0.35 + f * 0.25 + r() * 0.35) + (r() - 0.5) * 0.2; spray(cx + side * (r() * 3), py + k * 2, reach * (0.55 + r() * 0.5), a, v * (0.8 + k * 0.08)); }
      for (let k = 0; k < 2; k++) spray(cx + (r() - 0.5) * reach * 0.6, py, reach * 0.4, Math.PI / 2 + (r() - 0.5) * 1.2, v * 0.6); } // the dark inside of the tier
    spray(cx, top + 14, 12, -Math.PI / 2, 190); // the leader
  } else {
    for (let i = 0; i < 520; i++) { const f = r(), py = top + f * (foot - top - 12), half = 7 + 24 * Math.sin(Math.min(1, f * 1.25) * Math.PI * 0.62) * (0.85 + r() * 0.3), px = cx + (r() - 0.5) * 2 * half, v = 80 + r() * 70 + (Math.abs(px - cx) / half) * 40;
      spray(px, py, 5 + r() * 7, -Math.PI / 2 + (px - cx) / half * 0.5 + (r() - 0.5) * 0.6, v); } }
  c.restore();
};
/** A tuft of verge grass, 128 x 192 with the blades in the lower half: long curving blades in mixed greys, a few seed heads. */
const tuft = (c: CanvasRenderingContext2D, x: number, y: number, r: Rnd): void => {
  c.save(); c.beginPath(); c.rect(x + 1, y + 1, 126, 190); c.clip(); const foot = y + 190;
  for (let i = 0; i < 160; i++) { const bx = x + 16 + r() * 96, h = 30 + r() * 62, lean = (r() - 0.5) * 50, v = 90 + r() * 120;
    c.strokeStyle = `rgb(${v},${v * 1.02},${v * 0.9})`; c.lineWidth = 1.2 + r() * 1.6; c.beginPath(); c.moveTo(bx, foot); c.quadraticCurveTo(bx + lean * 0.3, foot - h * 0.6, bx + lean, foot - h); c.stroke();
    if (r() < 0.06) { c.fillStyle = `rgb(${v * 1.1},${v},${v * 0.75})`; c.beginPath(); c.ellipse(bx + lean, foot - h - 3, 2, 5, lean * 0.01, 0, 7); c.fill(); } }
  c.restore();
};

let veg: THREE.CanvasTexture | undefined;
/** The vegetation cards: two firs, a cypress and a tuft of grass, 128 x 192 each, drawn once. */
export const vegAtlas = (): THREE.CanvasTexture => veg ??= (() => { const r = seeded(4242), t = new THREE.CanvasTexture(canvas(512, 192, c => { conifer(c, 0, 0, r, 0); conifer(c, 128, 0, r, 1); conifer(c, 256, 0, r, 2); tuft(c, 384, 0, r); }));
  t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t; })();

/** One wide board with the district's own name, for the gates and bridges over its road (a free strip under the shop rooms). */
export const DISTRICT = cell(1536, 416, 512, 64);
export const district = (c: CanvasRenderingContext2D, name: string): void => { c.save(); c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = '#14263a'; c.fillRect(1536, 416, 512, 64); c.strokeStyle = '#f0e6cc90'; c.lineWidth = 2; c.strokeRect(1543, 423, 498, 50); c.fillStyle = '#f4ead2'; c.font = '700 52px "Avenir Next Condensed","Saira Condensed","Arial Narrow",sans-serif'; c.letterSpacing = '6px'; c.fillText(name, 1792, 451, 470); c.restore(); };
export const dressAtlas = (): THREE.CanvasTexture => {
  const r = seeded(91), cv = canvas(AW, AH, c => {
    c.textAlign = 'center'; c.textBaseline = 'middle';
    SHOPS.forEach(([name, bg, fg, caps], i) => { const x = (i % 2) * 512, y = Math.floor(i / 2) * 64; c.fillStyle = bg; c.fillRect(x, y, 512, 64); c.strokeStyle = fg + '70'; c.lineWidth = 2; c.strokeRect(x + 7, y + 7, 498, 50); c.fillStyle = fg; c.font = caps ? '700 36px "Avenir Next Condensed","Saira Condensed","Arial Narrow",sans-serif' : 'italic 700 38px Georgia,"Times New Roman",serif'; c.shadowColor = fg; c.shadowBlur = 5; c.fillText(name, x + 256, y + 34, 450); c.shadowBlur = 0; });
    BLADES.forEach(([name, bg, fg], i) => { const x = 1024 + i * 64; c.fillStyle = bg; c.fillRect(x, 0, 64, 192); c.strokeStyle = fg; c.lineWidth = 3; c.strokeRect(x + 5, 5, 54, 182); c.fillStyle = fg; const n = [...name], h = Math.min(40, 168 / n.length); c.font = `800 ${h * 0.92}px "Arial Narrow",Arial,sans-serif`; c.shadowColor = fg; c.shadowBlur = 6; n.forEach((l, k) => c.fillText(l, x + 32, 96 + (k - (n.length - 1) / 2) * h + 2)); c.shadowBlur = 0; });
    c.fillStyle = '#b01018'; c.fillRect(1024, 192, 256, 128); c.fillStyle = '#efece4'; for (let k = 0; k < 3; k++) { const x = 1040 + k * 84; c.beginPath(); c.moveTo(x, 200); c.lineTo(x + 34, 200); c.lineTo(x + 68, 256); c.lineTo(x + 34, 312); c.lineTo(x, 312); c.lineTo(x + 34, 256); c.fill(); }
    for (const [x, a, b] of [[1280, '#e8dfcc', '#8a1f24'], [1408, '#e6dcc6', '#1f4a3c']] as const) for (let k = 0; k < 8; k++) { c.fillStyle = k % 2 ? a : b; c.fillRect(x + k * 16, 192, 16, 64); }
    // Roller shutter: curved slats, side rails, bottom bar with a lock, rust, pasted bills; plane bark: flakes of cream, olive and grey
    for (let k = 0; k < 21; k++) { const y = 896 + k * 5.6, g = c.createLinearGradient(0, y, 0, y + 5.6); g.addColorStop(0, hr.sun ? '#75787c' : '#4d5054'); g.addColorStop(0.35, hr.sun ? '#8f9294' : '#a3a6a8'); g.addColorStop(1, hr.sun ? '#7a7d80' : '#55585c'); /* by sun hard slats read as ink lines */ c.fillStyle = g; c.fillRect(256, y, 256, 5.7); } c.fillStyle = '#3c3f43'; c.fillRect(256, 1010, 256, 14); c.fillRect(256, 896, 7, 128); c.fillRect(505, 896, 7, 128); c.fillStyle = '#b8a060'; c.fillRect(378, 1012, 12, 8); for (let k = 0; k < 22; k++) { const x = 262 + r() * 240, y = 896 + r() * 70, g = c.createLinearGradient(0, y, 0, y + 60); g.addColorStop(0, '#5a321a60'); g.addColorStop(1, '#5a321a00'); c.fillStyle = g; c.fillRect(x, y, 2 + r() * 7, 60); }
    for (const [x, y, w, h, col] of [[282, 930, 26, 36, '#d8d0b8'], [312, 936, 24, 34, '#c8a050'], [452, 926, 28, 38, '#cfd6d4']] as const) { c.fillStyle = col; c.fillRect(x, y, w, h); c.fillStyle = '#3a2a24'; for (let q = 0; q < 4; q++) c.fillRect(x + 4, y + 5 + q * 7, (w - 8) * (0.5 + r() * 0.5), 2.5); }
    // Plane bark: many small flakes, each with a shaded lower lip. The cell is stretched three times along the trunk, so they are drawn wide and flat
    c.save(); c.beginPath(); c.rect(384, 768, 128, 128); c.clip(); c.fillStyle = '#948d78'; c.fillRect(384, 768, 128, 128); for (let k = 0; k < 420; k++) { const x = 384 + r() * 128, y = 768 + r() * 128, s = 2.5 + r() ** 2 * 9, flake = (dy: number, fill: string): void => { c.fillStyle = fill; c.beginPath(); for (let q = 0; q < 8; q++) { const a = (q / 8) * 6.283, z = s * (0.7 + ((q * 37 + k) % 5) * 0.14); c.lineTo(x + Math.cos(a) * z, y + dy + Math.sin(a) * z * 0.34); } c.fill(); }; flake(1.2, '#3f3c3060'); flake(0, ['#b7b096', '#a39d84', '#827e68', '#6f6b58', '#999076', '#c6bfa4'][Math.floor(r() * 6)]); } for (let k = 0; k < 60; k++) { c.fillStyle = '#35322880'; c.fillRect(384 + r() * 128, 768 + r() * 128, 1, 3 + r() * 9); } c.restore();
    c.fillStyle = '#1a1c1a'; c.fillRect(1408, 256, 128, 64); c.strokeStyle = '#8a6a40'; c.lineWidth = 5; c.strokeRect(1410, 258, 124, 60); c.fillStyle = '#e8e2d0'; c.font = '700 15px Georgia,serif'; c.fillText('GÜNÜN MENÜSÜ', 1472, 274, 104); for (let k = 0; k < 3; k++) c.fillRect(1428, 288 + k * 8, 50 + r() * 34, 2.5);
    ROOMS.forEach(([x, y, w, h], i) => room(c, x, y, w, h, i, r)); for (let i = 0; i < 4; i++) figure(c, 448 + i * 112, 512, i); leaves(c, 896, 512, r); leaves(c, 1152, 512, r);
    // Wrought-iron rail
    c.strokeStyle = '#24262a'; c.lineWidth = 9; c.beginPath(); c.moveTo(1410, 520); c.lineTo(1918, 520); c.moveTo(1410, 630); c.lineTo(1918, 630); c.stroke(); c.lineWidth = 6; for (let k = 0; k <= 16; k++) { const x = 1414 + k * 31.2; c.beginPath(); c.moveTo(x, 520); c.lineTo(x, 632); c.stroke(); if (k < 16) { c.beginPath(); c.arc(x + 15.6, 556, 10, 0, 7); c.stroke(); c.beginPath(); c.arc(x + 15.6, 598, 13, Math.PI, 0); c.stroke(); } }
    c.fillStyle = '#a9a59c'; c.fillRect(1408, 640, 512, 128); speckle(c, r, 1408, 640, 512, 128, 420, 0.12, 22); for (let k = 0; k < 26; k++) { const x = 1408 + r() * 512, g = c.createLinearGradient(0, 640, 0, 768); g.addColorStop(0, '#0000'); g.addColorStop(1, '#15110c50'); c.fillStyle = g; c.fillRect(x, 640, 4 + r() * 16, 128); } c.fillStyle = '#17131050'; c.fillRect(1408, 760, 512, 8); c.strokeStyle = '#120f0c'; c.lineWidth = 4; c.beginPath(); c.moveTo(1410, 640); c.lineTo(1410, 768); c.stroke(); c.strokeStyle = '#1a1a1a70'; c.lineWidth = 7; c.beginPath(); c.moveTo(1500, 690); c.lineTo(1780, 712); c.stroke(); // scrape
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const v = 0.55 + r() * 0.45; c.fillStyle = `rgb(${150 * v},${74 * v},${50 * v})`; c.fillRect(x * 16, 768 + y * 16, 15, 16); c.fillStyle = '#0006'; c.fillRect(x * 16, 768 + y * 16 + 12, 16, 4); c.fillStyle = '#ffffff18'; c.fillRect(x * 16 + 4, 768 + y * 16, 4, 12); }
    c.fillStyle = '#6a4a2c'; c.fillRect(256, 768, 128, 128); for (let k = 0; k < 4; k++) { c.fillStyle = '#8a6238'; c.fillRect(258, 772 + k * 32, 124, 24); }
    // Eight-pointed star of light dots for the street garlands
    for (const [R, col] of [[104, '#fff0c8'], [66, '#ffd68a'], [30, '#fff4dc']] as const) for (const t of [0, Math.PI / 4]) for (let e = 0; e < 4; e++) for (let k = 0; k < 8; k++) { const a = t + (e * Math.PI) / 2, b = a + Math.PI / 2, f = k / 8, x = 640 + R * (Math.cos(a) * (1 - f) + Math.cos(b) * f), y = 896 + R * (Math.sin(a) * (1 - f) + Math.sin(b) * f); c.fillStyle = col; c.beginPath(); c.arc(x, y, 6, 0, 7); c.fill(); }
    for (let i = 0; i < 240; i++) { const x = 776 + r() * 240, y = 886 - Math.pow(r(), 1.5) * 92 * (0.6 + 0.4 * Math.sin(x * 0.05)), v = 0.5 + r() * 0.5, fl = r() < 0.16; c.fillStyle = fl ? ['#d84a5a', '#f0b0c0', '#f0d060'][Math.floor(r() * 3)] : `rgb(${60 * v},${100 * v},${46 * v})`; c.beginPath(); c.ellipse(x, y, fl ? 6 : 8, fl ? 6 : 4, r() * 6, 0, 7); c.fill(); } c.fillStyle = '#6a3a26'; c.fillRect(772, 878, 248, 18);
    // Weathered clapboard, and two sash windows: a lit room behind curtains, a dark one with the sky in it
    for (let y = 0; y < 16; y++) { const v = 188 + r() * 50; c.fillStyle = `rgb(${v},${v * 0.99},${v * 0.96})`; c.fillRect(1536, 768 + y * 16, 256, 16); c.fillStyle = '#0006'; c.fillRect(1536, 768 + y * 16 + 14, 256, 2); c.fillStyle = '#fff3'; c.fillRect(1536, 768 + y * 16, 256, 1.5); if (y % 3 === 1) { c.fillStyle = '#0003'; c.fillRect(1536 + r() * 250, 768 + y * 16, 1, 14); } } speckle(c, r, 1536, 768, 256, 256, 260, 0.07, 14); for (let k = 0; k < 6; k++) { const x = 1536 + r() * 256, y = 768 + r() * 120, g = c.createLinearGradient(0, y, 0, y + 130); g.addColorStop(0, '#0002'); g.addColorStop(1, '#0000'); c.fillStyle = g; c.fillRect(x, y, 4 + r() * 12, 130); }
    for (const [x, lit] of [[1792, 1], [1888, 0]]) { const g = lit ? c.createRadialGradient(x + 54, 850, 6, x + 48, 860, 120) : c.createLinearGradient(0, 768, 0, 960); if (lit) { g.addColorStop(0, '#ffe2a8'); g.addColorStop(0.35, '#d98a3c'); g.addColorStop(1, '#4a2210'); } else { g.addColorStop(0, '#2c3448'); g.addColorStop(0.5, '#10141e'); g.addColorStop(1, '#0a0b10'); } c.fillStyle = g; c.fillRect(x, 768, 96, 192); if (lit) { c.fillStyle = '#6a3a1c'; c.fillRect(x + 30, 900, 40, 60); c.fillStyle = '#ffeec8'; c.beginPath(); c.moveTo(x + 44, 838); c.lineTo(x + 62, 838); c.lineTo(x + 70, 862); c.lineTo(x + 36, 862); c.fill(); for (const o of [0, 74]) for (let k = 0; k < 6; k++) { c.fillStyle = k % 2 ? '#e8b878d0' : '#b47c40d0'; c.fillRect(x + o + k * 3.7, 768, 3.8, 192); } }
      c.fillStyle = lit ? '#8f7a5c' : '#6a6458'; c.fillRect(x + 45, 768, 6, 192); c.fillRect(x, 860, 96, 7); for (const o of [22, 71]) c.fillRect(x + o, 768, 2.5, 192); }
    [['KUMPİR', '#7a1418'], ['WAFFLE', '#4a1c4a'], ['MİDYE', '#0e2a44'], ['DONDURMA', '#0c4a3c'], ['BALIK EKMEK', '#5a2a08'], ['ÇAY BAHÇESİ', '#14281a']].forEach(([n, bg], i) => { const x = 768 + (i % 2) * 128, y = 896 + Math.floor(i / 2) * 32; c.fillStyle = bg; c.fillRect(x, y, 128, 32); c.strokeStyle = '#ffd27a'; c.lineWidth = 1.5; c.strokeRect(x + 2.5, y + 2.5, 123, 27); c.fillStyle = '#fff2d0'; c.font = '800 21px "Avenir Next Condensed","Arial Narrow",Arial,sans-serif'; c.fillText(n, x + 64, y + 17, 116); });
    c.fillStyle = '#c4101c'; c.fillRect(1024, 768, 192, 128); c.fillStyle = '#f4f2ec'; c.beginPath(); c.arc(1024 + 78, 832, 32, 0, 7); c.fill(); c.fillStyle = '#c4101c'; c.beginPath(); c.arc(1024 + 86, 832, 25.6, 0, 7); c.fill(); c.fillStyle = '#f4f2ec'; c.beginPath(); for (let k = 0; k < 10; k++) { const a = Math.PI + (k * Math.PI) / 5, q = k % 2 ? 6.2 : 16; c.lineTo(1024 + 121 + Math.cos(a) * q, 832 + Math.sin(a) * q); } c.fill();
    // Fallen plane leaves, a ticket, a paper cup lid
    for (let i = 0; i < 46; i++) { const x = 1036 + r() * 232, y = 906 + r() * 108, s = 6 + r() * 7, v = 0.6 + r() * 0.4; c.fillStyle = `rgb(${150 * v},${(84 + r() * 40) * v},${36 * v})`; c.beginPath(); const o = r() * 6; for (let k = 0; k < 10; k++) { const a = o + (k / 10) * 6.283, l = s * (k % 2 ? 0.5 : 1); c.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); } c.fill(); } c.fillStyle = '#c9c6bd'; c.fillRect(1100, 950, 13, 7); c.beginPath(); c.arc(1200, 930, 6, 0, 7); c.fill();
    c.fillStyle = '#5a2c10'; c.fillRect(1280, 768, 128, 128); for (let y = 0; y < 5; y++) for (let x = 0; x < 6; x++) { c.strokeStyle = r() < 0.5 ? '#d08a3a' : '#b8702a'; c.lineWidth = 6; c.beginPath(); c.ellipse(1292 + x * 21, 782 + y * 25, 9, 8, 0, 0, 7); c.stroke(); }
    c.fillStyle = '#a5161c'; c.fillRect(1280, 896, 256, 64); c.strokeStyle = '#f0c860'; c.lineWidth = 3; c.strokeRect(1285, 901, 246, 54); c.fillStyle = '#ffe9b0'; c.font = 'italic 700 34px Georgia,serif'; c.fillText('Taze Simit · Çay', 1408, 929, 230);
    // Old brick, laid in courses with pale lime joints, each brick a shade apart and a few burnt dark; a louvred wooden shutter leaf, grey so it takes any paint
    c.fillStyle = '#d8cfc0'; c.fillRect(1920, 512, 128, 256); for (let y = 0; y < 32; y++) for (let x = -1; x < 6; x++) { const v = 0.62 + r() * 0.38, burnt = r() < 0.08 ? 0.55 : 1, bx = 1920 + x * 24 + (y % 2) * 12; c.fillStyle = `rgb(${Math.round(168 * v * burnt)},${Math.round(70 * v * burnt)},${Math.round(48 * v * burnt)})`; c.fillRect(Math.max(1920, bx + 1), 512 + y * 8 + 1, Math.min(22, 2047 - bx), 6); }
    speckle(c, r, 1920, 512, 128, 256, 260, 0.1, 18);
    c.fillStyle = '#9a968e'; c.fillRect(1984, 768, 64, 192); c.fillStyle = '#5c5a56'; c.fillRect(1986, 770, 60, 188); c.fillStyle = '#a6a29a'; c.fillRect(1990, 774, 52, 180);
    for (let y = 0; y < 30; y++) { const g = c.createLinearGradient(0, 776 + y * 6, 0, 782 + y * 6); g.addColorStop(0, '#d2cec6'); g.addColorStop(0.55, '#a29e96'); g.addColorStop(1, '#4e4c48'); c.fillStyle = g; c.fillRect(1991, 776 + y * 6, 50, 6); }
    c.fillStyle = '#6a6862'; c.fillRect(1990, 862, 52, 5);
    c.fillStyle = '#fff'; c.fillRect(2020, 1000, 24, 20);
  });
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
};

const tile = (cv: HTMLCanvasElement, srgb: boolean, an: number): THREE.CanvasTexture => { const t = new THREE.CanvasTexture(cv); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = an; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
/** 15 m across, about 60 m along (lane paint is drawn by the road shader, sharp at any distance). R: albedo (half is bare asphalt), G: roughness, B: height, low places fill with water. */
export const roadMask = (): THREE.CanvasTexture => {
  const W = 512, L = 2048, X = W / 15, Y = L / 60, r = seeded(23), mx = (d: number): number => (d + 7.5) * X;
  return tile(canvas(W, L, c => {
    const wrap = (y: number, h: number, f: (y: number) => void): void => { f(y); if (y + h > L) f(y - L); if (y < 0) f(y + L); };
    c.fillStyle = 'rgb(128,128,140)'; c.fillRect(0, 0, W, L);
    // Paving lanes were laid at different times: a slightly different grey each, with a tar joint between them
    [['124', '130'], ['136', '120'], ['118', '136']].forEach(([a, g], i) => { c.fillStyle = `rgb(${a},${g},140)`; c.fillRect(i * (W / 3), 0, W / 3, L); });
    for (let i = 0; i < 900; i++) { const s = 6 + r() * 40, q = r() < 0.5 ? 0 : 255; c.fillStyle = `rgba(${q},${q},${q},${0.035 * r()})`; const x = r() * W, y = r() * L; wrap(y - s, s * 2, o => { c.beginPath(); c.ellipse(x, o + s, s * 0.6, s * 1.6, 0, 0, 7); c.fill(); }); }
    // Wheel tracks: polished, darker, a few millimetres low, so they hold water
    softly(c, 9, c => { c.fillStyle = 'rgba(84,70,84,.34)'; for (const lane of [-5, 0, 5]) for (const w of [-0.82, 0.82]) c.fillRect(mx(lane + w) - 10, 0, 20, L); });
    // Racing line: rubber from many passes
    c.globalAlpha = 0.16; c.strokeStyle = 'rgb(48,92,120)'; for (let i = 0; i < 16; i++) { c.lineWidth = 6 + r() * 6; const a = r() * 6, b = r() * 1.6 - 0.8; c.beginPath(); for (let y = -20; y <= L + 20; y += 32) c.lineTo(mx(b + Math.sin((y / L) * Math.PI * 2 + a * 0.3) * 1.7 + (i % 2 ? 0.8 : -0.8)), y); c.stroke(); } c.globalAlpha = 1;
    // Trench repairs with sealed edges
    for (const [d, y, w, h, v] of [[-6.4, 90, 2.1, 9, 92], [1.1, 420, 3.2, 4.2, 104], [-3.2, 760, 1.1, 16, 96], [3.4, 1010, 2.4, 6, 158], [-6.9, 1330, 4.6, 3.1, 100], [0.4, 1560, 1.4, 11, 90], [4.6, 1790, 2, 5, 150]]) { const x = mx(d), wd = w * X, ht = h * Y; c.fillStyle = `rgb(${v},${v > 128 ? 158 : 112},${v > 128 ? 158 : 118})`; c.fillRect(x, y, wd, ht); speckleBox(c, r, x, y, wd, ht); c.strokeStyle = 'rgb(44,60,150)'; c.lineWidth = 3; c.strokeRect(x, y, wd, ht); }
    // Joints, cracks and tar snakes
    c.strokeStyle = 'rgb(56,70,120)'; c.lineWidth = 2.5; for (const d of [-2.5, 2.5]) { c.beginPath(); for (let y = 0; y <= L; y += 16) c.lineTo(mx(d) + 5 + r() * 1.6, y); c.stroke(); }
    for (let i = 0; i < 26; i++) { let x = r() * W, y = r() * L; const tar = r() < 0.4; c.strokeStyle = tar ? 'rgb(36,46,150)' : 'rgba(40,150,96,.85)'; c.lineWidth = tar ? 4 : 1.4; const flat = r() < 0.4; c.beginPath(); c.moveTo(x, y); for (let k = 0; k < 14; k++) { x += (r() - 0.5) * (flat ? 34 : 14); y += (flat ? r() - 0.5 : r()) * 26; c.lineTo(x, y); } c.stroke(); }
    // Oil under the lane centres, dark drips
    for (let i = 0; i < 70; i++) { const x = mx([-5, 0, 5][i % 3]) + (r() - 0.5) * 22, y = r() * L, s = 2 + r() * 8; c.fillStyle = `rgba(58,60,128,${0.12 + r() * 0.3})`; c.beginPath(); c.ellipse(x, y, s, s * 1.7, 0, 0, 7); c.fill(); }
    // Manholes and gutter grates
    for (const [d, y] of [[-1.4, 250], [4.2, 700], [-4.6, 1180], [1.8, 1700], [-0.6, 1930]]) { const x = mx(d), R = 0.36 * X; c.fillStyle = 'rgb(76,120,96)'; c.beginPath(); c.arc(x, y, R * 1.45, 0, 7); c.fill(); c.fillStyle = 'rgb(92,64,150)'; c.beginPath(); c.arc(x, y, R, 0, 7); c.fill(); c.strokeStyle = 'rgb(38,120,90)'; c.lineWidth = 2; c.beginPath(); c.arc(x, y, R, 0, 7); c.stroke(); for (let k = -2; k <= 2; k++) { c.beginPath(); c.moveTo(x - R * 0.7, y + k * 4); c.lineTo(x + R * 0.7, y + k * 4); c.stroke(); } }
    for (let k = 0; k < 4; k++) for (const d of [-7.42, 7.0]) { const x = mx(d), y = 130 + k * 512 + (d > 0 ? 256 : 0); c.fillStyle = 'rgb(60,90,60)'; c.fillRect(x - 1, y - 2, 0.42 * X + 2, 28); c.fillStyle = 'rgb(14,200,40)'; for (let q = 0; q < 5; q++) c.fillRect(x + 1, y + q * 5, 0.42 * X - 2, 2.4); }
    // Gutters lie lower than the crown
    for (const s of [0, 1]) { const g = c.createLinearGradient(s ? W : 0, 0, s ? W - 44 : 44, 0); g.addColorStop(0, 'rgba(90,96,60,.75)'); g.addColorStop(1, 'rgba(110,120,120,0)'); c.fillStyle = g; c.fillRect(s ? W - 44 : 0, 0, 44, L); }
  }), false, 12);
};
const speckleBox = (c: CanvasRenderingContext2D, r: Rnd, x: number, y: number, w: number, h: number): void => { for (let i = 0; i < 90; i++) { const q = r() < 0.5 ? 30 : 220; c.fillStyle = `rgba(${q},${q},${q},.07)`; const s = 2 + r() * 9; c.beginPath(); c.ellipse(x + r() * w, y + r() * h, s, s, 0, 0, 7); c.fill(); } };

/** Pavement: 5.8 m from the road edge to the wall, about 11.4 m along. Granite kerb, setts, a yellow tactile line, slabs, a drain slot. Alpha is not used. */
export const paveMap = (tactile = true): THREE.CanvasTexture => {
  const W = 512, L = 1024, X = W / 5.8, r = seeded(51);
  return tile(canvas(W, L, c => {
    c.fillStyle = '#4b4844'; c.fillRect(0, 0, W, L);
    // Kerb: grey granite, one-metre blocks, chipped
    for (let k = 0; k < 11; k++) { const y = (k * L) / 11, v = 118 + r() * 34; c.fillStyle = `rgb(${v},${v * 0.985},${v * 0.95})`; c.fillRect(0, y + 1.5, 0.45 * X, L / 11 - 3); c.fillStyle = '#0003'; c.fillRect(0, y + 1.5, 0.13 * X, L / 11 - 3); for (let q = 0; q < 5; q++) { c.fillStyle = '#2c2a2890'; c.beginPath(); c.arc(0.15 * X + r() * 3, y + r() * 90, 1 + r() * 4, 0, 7); c.fill(); } }
    const sett = (x0: number, x1: number, sx: number, sy: number, base: number, warm: number): void => { const n = Math.round(L / sy), h = L / n; for (let j = 0; j < n; j++) for (let x = x0 - (j % 2 ? sx / 2 : 0); x < x1; x += sx) { const v = base + (r() - 0.5) * 34, a = Math.max(x, x0), b = Math.min(x + sx, x1); if (b - a < 2) continue; c.fillStyle = `rgb(${v},${v * (0.985 - warm * 0.03)},${v * (0.96 - warm * 0.1)})`; c.fillRect(a + 0.9, j * h + 0.9, b - a - 1.8, h - 1.8); c.fillStyle = '#ffffff12'; c.fillRect(a + 1, j * h + 1, b - a - 2, 1.5); } };
    sett(0.47 * X, 1.5 * X, 11, 11, 84, 0.3); sett(1.5 * X, 4.7 * X, 35, 35.3, 122, 1); sett(4.7 * X, W, 11, 11, 78, 0.2);
    if (tactile) c.fillStyle = '#9a7420', c.fillRect(2.6 * X, 0, 35, L); if (tactile) for (let y = 0; y < L; y += 8.8) for (let k = 0; k < 4; k++) { c.fillStyle = '#c0953a'; c.beginPath(); c.arc(2.6 * X + 5 + k * 8.4, y + 4.4, 2.5, 0, 7); c.fill(); }
    c.fillStyle = '#1a1a1a'; c.fillRect(4.55 * X, 0, 9, L); c.fillStyle = '#6c6a66'; for (let y = 0; y < L; y += 6) c.fillRect(4.55 * X + 1, y, 7, 2.6);
    for (let i = 0; i < 260; i++) { const s = 8 + r() * 44, q = r() < 0.72 ? 0 : 255; c.fillStyle = `rgba(${q},${q},${q},${0.09 * r()})`; c.beginPath(); c.ellipse(40 + r() * W, r() * L, s, s * 0.8, 0, 0, 7); c.fill(); }
    for (let i = 0; i < 80; i++) { c.fillStyle = '#1b1a18a0'; c.beginPath(); c.arc(60 + r() * (W - 60), r() * L, 1.5 + r() * 1.6, 0, 7); c.fill(); }
    c.fillStyle = '#35322e'; c.fillRect(3.5 * X, 300, 0.7 * X, 0.7 * X); c.strokeStyle = '#8a857c'; c.lineWidth = 3; c.strokeRect(3.5 * X + 5, 305, 0.7 * X - 10, 0.7 * X - 10); c.fillStyle = '#5c5144'; c.fillRect(3.1 * X, 760, 1.3 * X, 1.5 * X);
  }), true, 8);
};
/** Painted markings that appear once: zebra crossing (left half), YAVAŞ and the start grid (right half). */
export const decalMap = (slow = 'YAVAŞ'): THREE.CanvasTexture => { const r = seeded(77), t = new THREE.CanvasTexture(canvas(1024, 512, c => {
  c.fillStyle = '#d8d4c8'; for (let i = 0; i < 15; i++) c.fillRect(6 + i * 34, 0, 18, 512);
  c.save(); c.translate(768, 128); c.scale(1, 1.15); c.font = '800 118px "Arial Narrow",Arial,sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(slow, 0, 0, 470); c.restore();
  for (let i = 0; i < 32; i++) for (let j = 0; j < 4; j++) { c.fillStyle = (i + j) % 2 ? '#dcd9d0' : '#101114'; c.fillRect(512 + i * 16, 256 + j * 32, 16, 32); }
  c.globalCompositeOperation = 'destination-out'; // Worn paint: fine cracks and a few thinned spots, never holes
  c.strokeStyle = '#000'; c.lineWidth = 1; for (let i = 0; i < 420; i++) { let x = r() * 1024, y = r() * 512; c.beginPath(); c.moveTo(x, y); for (let k = 0; k < 4; k++) c.lineTo((x += (r() - 0.5) * 16), (y += (r() - 0.5) * 16)); c.stroke(); } for (let i = 0; i < 60; i++) { c.fillStyle = 'rgba(0,0,0,.12)'; c.fillRect(r() * 1024, 0, 8 + r() * 22, 512); }
})); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
