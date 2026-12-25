/** Pictures drawn in code: shop signs, people, foliage, ironwork, walls, plus the road, pavement and decal maps. */
import * as THREE from 'three';
import { hr } from './hour';
import { canvas, seeded, type Cell, type Rnd } from './kit';

const AW = 2048, AH = 1024;
const cell = (x: number, y: number, w: number, h: number, pad = 2): Cell => [(x + pad) / AW, 1 - (y + h - pad) / AH, (x + w - pad) / AW, 1 - (y + pad) / AH];
// All names are invented for this game; the words are ordinary Turkish trades
const SHOPS: [string, string, string, 0 | 1][] = [['Yakamoz Balık', '#0d2b3e', '#ffe6b8', 0], ['Çınaraltı Kahvesi', '#2b1a10', '#ffd890', 0], ['MERCAN PASTANESİ', '#5a1020', '#ffe9d0', 1], ['Poyraz Kitabevi', '#123326', '#f6e7c0', 0], ['LODOS LOKANTASI', '#101318', '#ffcf7a', 1], ['Nar Çiçek Evi', '#3d1230', '#ffd9e4', 0], ['Martı Çay Bahçesi', '#5b1414', '#fff0d0', 0], ['SEDEF KUYUMCU', '#0c1c18', '#ffe08a', 1],
  ['İskele Fırını', '#4a2a10', '#ffe6bc', 0], ['DALGA SAAT', '#14161c', '#d8ecff', 1], ['Erguvan Terzi', '#32204a', '#f4dcff', 0], ['KANDİLLİ EV YEMEKLERİ', '#1c2a14', '#ffeab0', 1], ['Fener Antika', '#1d2230', '#ffd080', 0], ['MANOLYA BUTİK', '#e9dfcc', '#3a1a14', 1], ['Simitçi Rıza', '#7a2a10', '#fff2d8', 0], ['BOĞAZ ECZANESİ', '#f0f2ee', '#0a7a3a', 1]];
const BLADES: [string, string, string][] = [['OTEL', '#101624', '#ff5a48'], ['KAHVE', '#24130a', '#ffc660'], ['ECZANE', '#e8f4ea', '#0c8a3c'], ['BALIK', '#0b2436', '#8fe0ff'], ['ÇAY', '#5b0f12', '#ffe9c0'], ['KİTAP', '#12281c', '#ffe08a'], ['PANSİYON', '#1a1230', '#ff9ad0'], ['MEYHANE', '#200d10', '#ffb45a']];
/** Pale signs need less light than dark ones with bright letters. */
export const BLADE_GLOW = BLADES.map(b => (parseInt(b[1].slice(1, 3), 16) > 128 ? 0.42 : 1.15));
export const SIGN = SHOPS.map((_, i) => cell((i % 2) * 512, Math.floor(i / 2) * 64, 512, 64)), BLADE = BLADES.map((_, i) => cell(1024 + i * 64, 0, 64, 192));
export const CHEVRON = cell(1024, 192, 256, 128), STRIPE = [cell(1280, 192, 128, 64), cell(1408, 192, 128, 64)], SHUTTER = cell(256, 896, 256, 128), BARK = cell(384, 768, 128, 128), MENU = cell(1408, 256, 128, 64);
export const SIDE = cell(1536, 0, 512, 512), PERSON = Array.from({ length: 8 }, (_, i) => cell(i * 112, 512, 112, 256)), LEAF = [cell(896, 512, 256, 256), cell(1152, 512, 256, 256)];
export const RAIL = cell(1408, 512, 512, 128), CONCRETE = cell(1408, 640, 512, 128), TILES = cell(0, 768, 256, 256), CRATE = cell(256, 768, 128, 128), STAR = cell(512, 768, 256, 256), PLANT = cell(768, 768, 256, 128), FLAG = cell(1024, 768, 192, 128), LITTER = cell(1024, 896, 256, 128), SIMIT = cell(1280, 768, 128, 128), CART = cell(1280, 896, 256, 64), BOARD = cell(1536, 768, 256, 256), PANE = [cell(1792, 768, 96, 192, 1), cell(1888, 768, 96, 192, 1)];

const speckle = (c: CanvasRenderingContext2D, r: Rnd, x: number, y: number, w: number, h: number, n: number, a: number, max = 26): void => { c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); for (let i = 0; i < n; i++) { const q = r() < 0.6 ? 0 : 255, s = 2 + r() * max; c.fillStyle = `rgba(${q},${q},${q},${a * r()})`; c.beginPath(); c.ellipse(x + r() * w, y + r() * h, s, s * (0.4 + r()), r() * 3, 0, 7); c.fill(); } c.restore(); };

/** One pedestrian, 220 px tall, lit warm from the shop side so the shape reads against a dark street. */
const person = (c: CanvasRenderingContext2D, x: number, y: number, i: number, r: Rnd): void => {
  const coat = ['#3a3d47', '#6a3028', '#7d6a4e', '#26343c', '#8a8578', '#4a2838', '#2c4436', '#55504a'][i], leg = ['#1c1e26', '#22262f', '#2a2420', '#3a4658'][i % 4], long = i % 3 === 1, woman = i % 2 === 1, cx = x + 56, foot = y + 250;
  const g = c.createLinearGradient(cx - 26, 0, cx + 26, 0); g.addColorStop(0, '#0009'); g.addColorStop(0.45, '#0000'); g.addColorStop(0.8, '#ffcf9022'); g.addColorStop(1, '#ffcf90aa');
  const step = 8 + r() * 12, body = (): void => { c.beginPath(); c.moveTo(cx - 9, y + 66); c.quadraticCurveTo(cx - 25, y + 68, cx - 26, y + 86); c.lineTo(cx - 25, y + 118); c.quadraticCurveTo(cx - (woman ? 16 : 22), y + 132, cx - (long ? 27 : 22), y + (long ? 196 : 162)); c.lineTo(cx + (long ? 27 : 22), y + (long ? 196 : 162)); c.quadraticCurveTo(cx + (woman ? 16 : 22), y + 132, cx + 25, y + 118); c.lineTo(cx + 26, y + 86); c.quadraticCurveTo(cx + 25, y + 68, cx + 9, y + 66); c.closePath(); };
  c.lineCap = 'round'; c.lineJoin = 'round'; c.strokeStyle = leg; c.lineWidth = woman ? 13 : 16;
  c.beginPath(); c.moveTo(cx - 8, y + 156); c.lineTo(cx - 7 - step * 0.35, y + 200); c.lineTo(cx - 6 - step, foot - 6); c.stroke(); c.beginPath(); c.moveTo(cx + 8, y + 156); c.lineTo(cx + 9 + step * 0.25, y + 200); c.lineTo(cx + 5 + step * 0.4, foot - 6); c.stroke();
  c.strokeStyle = '#0c0c0e'; c.lineWidth = 9; for (const k of [-6 - step, 5 + step * 0.4]) { c.beginPath(); c.moveTo(cx + k - 2, foot - 3); c.lineTo(cx + k + 7, foot - 3); c.stroke(); }
  c.fillStyle = coat; body(); c.fill(); c.fillStyle = g; body(); c.fill();
  c.strokeStyle = coat; c.lineWidth = 12; const hand = i === 2 || i === 5 ? 98 : 146; for (const s of [-1, 1]) { const up = s > 0 && hand === 98; c.beginPath(); c.moveTo(cx + s * 21, y + 80); c.lineTo(cx + s * 27, y + 112); c.lineTo(cx + s * (up ? 14 : 25), y + (up ? 98 : 144)); c.stroke(); c.fillStyle = '#b98564'; c.beginPath(); c.arc(cx + s * (up ? 12 : 25), y + (up ? 95 : 150), 5, 0, 7); c.fill(); }
  c.strokeStyle = '#0004'; c.lineWidth = 2; c.beginPath(); c.moveTo(cx, y + 74); c.lineTo(cx, y + (long ? 194 : 160)); c.stroke();
  const hair = ['#17120f', '#3a2416', '#0f0f12', '#6a5a4c'][(i >> 1) % 4]; if (woman) { c.fillStyle = hair; c.beginPath(); c.ellipse(cx - 1, y + 48, 15, 21, 0, 0, 7); c.fill(); }
  c.fillStyle = ['#c8946e', '#d8a884', '#a87450', '#d0a080'][i % 4]; c.fillRect(cx - 5, y + 54, 10, 14); c.beginPath(); c.ellipse(cx, y + 43, 11, 14, 0, 0, 7); c.fill();
  c.fillStyle = hair; c.beginPath(); c.ellipse(cx, y + 38, 13, 12, 0, Math.PI, 0); c.fill();
  c.fillStyle = ['#a02a20', '#c8b080', '#2c5a78', '#d8d2c4'][i % 4]; c.beginPath(); c.roundRect(cx - 13, y + 62, 26, 9, 4); c.fill();
  if (i % 4 === 3) { c.fillStyle = '#d8c8a0'; c.fillRect(cx - 40, y + 156, 26, 32); c.strokeStyle = '#d8c8a0'; c.lineWidth = 2; c.strokeRect(cx - 33, y + 146, 12, 12); }
  if (i === 2 || i === 5) { c.strokeStyle = '#22252c'; c.lineWidth = 3; c.beginPath(); c.moveTo(cx + 12, y + 98); c.lineTo(cx + 10, y + 6); c.stroke(); c.fillStyle = i === 2 ? '#7a1c22' : '#24384e'; c.beginPath(); c.moveTo(cx - 44, y + 32); c.quadraticCurveTo(cx - 34, y + 3, cx + 8, y + 3); c.quadraticCurveTo(cx + 48, y + 3, cx + 55, y + 32); for (let k = 4; k >= 1; k--) c.quadraticCurveTo(cx - 44 + (k - 0.5) * 24.7, y + 22, cx - 44 + (k - 1) * 24.7, y + 32); c.fill(); }
};
/** A spray of plane leaves: dark ones behind, lit ones in front, thinning out to single leaves at the rim so no outline shows. */
const leaves = (c: CanvasRenderingContext2D, x: number, y: number, r: Rnd): void => {
  c.strokeStyle = '#4a3e2c'; for (let i = 0; i < 7; i++) { const a = (i / 7) * 6.283 + r(); c.lineWidth = 2.5; c.beginPath(); c.moveTo(x + 128, y + 150); c.quadraticCurveTo(x + 128 + Math.cos(a) * 30, y + 128 + Math.sin(a) * 30, x + 128 + Math.cos(a) * 82, y + 128 + Math.sin(a) * 76); c.stroke(); }
  const lobes = Array.from({ length: 7 }, (_, i) => ({ a: (i / 7) * 6.283 + r(), d: 34 + r() * 34, s: 30 + r() * 20 }));
  for (let i = 0; i < 430; i++) { const f = i / 430, l = lobes[Math.floor(r() * 7)], a = r() * 6.283, g = Math.sqrt(-2 * Math.log(1 - r() * 0.93)) * l.s * 0.52, px = x + 128 + Math.cos(l.a) * l.d + Math.cos(a) * g, py = y + 128 + Math.sin(l.a) * l.d * 0.9 + Math.sin(a) * g, s = 5 + r() * 6; if (Math.hypot(px - x - 128, py - y - 128) > 114) continue;
    const v = 0.38 + f * 0.5 + r() * 0.22, dry = r() < 0.12; c.fillStyle = dry ? `rgb(${160 * v},${120 * v},${64 * v})` : `rgb(${(112 + r() * 30) * v},${130 * v},${72 * v})`; c.save(); c.translate(px, py); c.rotate(r() * 6.3); c.scale(1, 0.55 + r() * 0.45); c.beginPath(); for (let k = 0; k < 10; k++) { const q = (k / 10) * 6.283, z = s * (k % 2 ? 0.52 : 1); c.lineTo(Math.cos(q) * z, Math.sin(q) * z); } c.fill(); c.strokeStyle = '#0003'; c.lineWidth = 0.8; c.beginPath(); c.moveTo(-s * 0.8, 0); c.lineTo(s * 0.8, 0); c.stroke(); c.restore(); }
};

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
    // Gable wall: old plaster, damp, patched render, a few small windows and a drainpipe
    c.fillStyle = '#a79d8e'; c.fillRect(1536, 0, 512, 512); speckle(c, r, 1536, 0, 512, 512, 520, 0.09, 60); for (let k = 0; k < 7; k++) { c.fillStyle = `rgba(${90 + r() * 60},${70 + r() * 40},55,.35)`; c.beginPath(); const x = 1536 + r() * 460, y = r() * 470; for (let q = 0; q < 9; q++) c.lineTo(x + Math.cos(q * 0.7) * (18 + r() * 34), y + Math.sin(q * 0.7) * (14 + r() * 26)); c.fill(); }
    for (let k = 0; k < 40; k++) { const x = 1536 + r() * 512, y = r() * 300, g = c.createLinearGradient(0, y, 0, y + 200); g.addColorStop(0, '#1a140e55'); g.addColorStop(1, '#1a140e00'); c.fillStyle = g; c.fillRect(x, y, 3 + r() * 9, 200); }
    const damp = c.createLinearGradient(0, 340, 0, 512); damp.addColorStop(0, '#0000'); damp.addColorStop(1, '#14100cb0'); c.fillStyle = damp; c.fillRect(1536, 340, 512, 172);
    for (const [x, y] of [[1620, 70], [1840, 70], [1620, 220], [1840, 230]]) { c.fillStyle = '#6d6458'; c.fillRect(x - 6, y - 6, 62, 90); c.fillStyle = '#0c0f16'; c.fillRect(x, y, 50, 76); c.fillStyle = '#7d766a'; c.fillRect(x + 23, y, 4, 76); c.fillRect(x, y + 30, 50, 3); } c.fillStyle = '#5a534a'; c.fillRect(1990, 0, 9, 512);
    for (let i = 0; i < 8; i++) person(c, i * 112, 512, i, r); leaves(c, 896, 512, r); leaves(c, 1152, 512, r);
    // Wrought-iron rail
    c.strokeStyle = '#24262a'; c.lineWidth = 9; c.beginPath(); c.moveTo(1410, 520); c.lineTo(1918, 520); c.moveTo(1410, 630); c.lineTo(1918, 630); c.stroke(); c.lineWidth = 6; for (let k = 0; k <= 16; k++) { const x = 1414 + k * 31.2; c.beginPath(); c.moveTo(x, 520); c.lineTo(x, 632); c.stroke(); if (k < 16) { c.beginPath(); c.arc(x + 15.6, 556, 10, 0, 7); c.stroke(); c.beginPath(); c.arc(x + 15.6, 598, 13, Math.PI, 0); c.stroke(); } }
    c.fillStyle = '#a9a59c'; c.fillRect(1408, 640, 512, 128); speckle(c, r, 1408, 640, 512, 128, 420, 0.12, 22); for (let k = 0; k < 26; k++) { const x = 1408 + r() * 512, g = c.createLinearGradient(0, 640, 0, 768); g.addColorStop(0, '#0000'); g.addColorStop(1, '#15110c50'); c.fillStyle = g; c.fillRect(x, 640, 4 + r() * 16, 128); } c.fillStyle = '#17131050'; c.fillRect(1408, 760, 512, 8); c.strokeStyle = '#120f0c'; c.lineWidth = 4; c.beginPath(); c.moveTo(1410, 640); c.lineTo(1410, 768); c.stroke(); c.strokeStyle = '#1a1a1a70'; c.lineWidth = 7; c.beginPath(); c.moveTo(1500, 690); c.lineTo(1780, 712); c.stroke(); // scrape
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const v = 0.55 + r() * 0.45; c.fillStyle = `rgb(${150 * v},${74 * v},${50 * v})`; c.fillRect(x * 16, 768 + y * 16, 15, 16); c.fillStyle = '#0006'; c.fillRect(x * 16, 768 + y * 16 + 12, 16, 4); c.fillStyle = '#ffffff18'; c.fillRect(x * 16 + 4, 768 + y * 16, 4, 12); }
    c.fillStyle = '#6a4a2c'; c.fillRect(256, 768, 128, 128); for (let k = 0; k < 4; k++) { c.fillStyle = '#8a6238'; c.fillRect(258, 772 + k * 32, 124, 24); }
    // Eight-pointed star of light dots for the street garlands
    for (const [R, col] of [[104, '#fff0c8'], [66, '#ffd68a'], [30, '#fff4dc']] as const) for (const t of [0, Math.PI / 4]) for (let e = 0; e < 4; e++) for (let k = 0; k < 8; k++) { const a = t + (e * Math.PI) / 2, b = a + Math.PI / 2, f = k / 8, x = 640 + R * (Math.cos(a) * (1 - f) + Math.cos(b) * f), y = 896 + R * (Math.sin(a) * (1 - f) + Math.sin(b) * f); c.fillStyle = col; c.beginPath(); c.arc(x, y, 6, 0, 7); c.fill(); }
    for (let i = 0; i < 240; i++) { const x = 776 + r() * 240, y = 886 - Math.pow(r(), 1.5) * 92 * (0.6 + 0.4 * Math.sin(x * 0.05)), v = 0.5 + r() * 0.5, fl = r() < 0.16; c.fillStyle = fl ? ['#d84a5a', '#f0b0c0', '#f0d060'][Math.floor(r() * 3)] : `rgb(${60 * v},${100 * v},${46 * v})`; c.beginPath(); c.ellipse(x, y, fl ? 6 : 8, fl ? 6 : 4, r() * 6, 0, 7); c.fill(); } c.fillStyle = '#6a3a26'; c.fillRect(772, 878, 248, 18);
    // Weathered clapboard, and two sash windows: a lit room behind curtains, a dark one with the sky in it
    for (let y = 0; y < 16; y++) { const v = 188 + r() * 50; c.fillStyle = `rgb(${v},${v * 0.99},${v * 0.96})`; c.fillRect(1536, 768 + y * 16, 256, 16); c.fillStyle = '#0006'; c.fillRect(1536, 768 + y * 16 + 14, 256, 2); c.fillStyle = '#fff3'; c.fillRect(1536, 768 + y * 16, 256, 1.5); if (y % 3 === 1) { c.fillStyle = '#0003'; c.fillRect(1536 + r() * 250, 768 + y * 16, 1, 14); } } speckle(c, r, 1536, 768, 256, 256, 260, 0.16, 18); for (let k = 0; k < 16; k++) { const x = 1536 + r() * 256, y = 768 + r() * 120, g = c.createLinearGradient(0, y, 0, y + 130); g.addColorStop(0, '#0005'); g.addColorStop(1, '#0000'); c.fillStyle = g; c.fillRect(x, y, 4 + r() * 12, 130); }
    for (const [x, lit] of [[1792, 1], [1888, 0]]) { const g = lit ? c.createRadialGradient(x + 54, 850, 6, x + 48, 860, 120) : c.createLinearGradient(0, 768, 0, 960); if (lit) { g.addColorStop(0, '#ffe2a8'); g.addColorStop(0.35, '#d98a3c'); g.addColorStop(1, '#4a2210'); } else { g.addColorStop(0, '#2c3448'); g.addColorStop(0.5, '#10141e'); g.addColorStop(1, '#0a0b10'); } c.fillStyle = g; c.fillRect(x, 768, 96, 192); if (lit) { c.fillStyle = '#6a3a1c'; c.fillRect(x + 30, 900, 40, 60); c.fillStyle = '#ffeec8'; c.beginPath(); c.moveTo(x + 44, 838); c.lineTo(x + 62, 838); c.lineTo(x + 70, 862); c.lineTo(x + 36, 862); c.fill(); for (const o of [0, 74]) for (let k = 0; k < 6; k++) { c.fillStyle = k % 2 ? '#e8b878d0' : '#b47c40d0'; c.fillRect(x + o + k * 3.7, 768, 3.8, 192); } }
      c.fillStyle = lit ? '#8f7a5c' : '#6a6458'; c.fillRect(x + 45, 768, 6, 192); c.fillRect(x, 860, 96, 7); for (const o of [22, 71]) c.fillRect(x + o, 768, 2.5, 192); }
    c.fillStyle = '#c4101c'; c.fillRect(1024, 768, 192, 128); c.fillStyle = '#f4f2ec'; c.beginPath(); c.arc(1024 + 78, 832, 32, 0, 7); c.fill(); c.fillStyle = '#c4101c'; c.beginPath(); c.arc(1024 + 86, 832, 25.6, 0, 7); c.fill(); c.fillStyle = '#f4f2ec'; c.beginPath(); for (let k = 0; k < 10; k++) { const a = Math.PI + (k * Math.PI) / 5, q = k % 2 ? 6.2 : 16; c.lineTo(1024 + 121 + Math.cos(a) * q, 832 + Math.sin(a) * q); } c.fill();
    // Fallen plane leaves, a ticket, a paper cup lid
    for (let i = 0; i < 46; i++) { const x = 1036 + r() * 232, y = 906 + r() * 108, s = 6 + r() * 7, v = 0.6 + r() * 0.4; c.fillStyle = `rgb(${150 * v},${(84 + r() * 40) * v},${36 * v})`; c.beginPath(); const o = r() * 6; for (let k = 0; k < 10; k++) { const a = o + (k / 10) * 6.283, l = s * (k % 2 ? 0.5 : 1); c.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); } c.fill(); } c.fillStyle = '#c9c6bd'; c.fillRect(1100, 950, 13, 7); c.beginPath(); c.arc(1200, 930, 6, 0, 7); c.fill();
    c.fillStyle = '#5a2c10'; c.fillRect(1280, 768, 128, 128); for (let y = 0; y < 5; y++) for (let x = 0; x < 6; x++) { c.strokeStyle = r() < 0.5 ? '#d08a3a' : '#b8702a'; c.lineWidth = 6; c.beginPath(); c.ellipse(1292 + x * 21, 782 + y * 25, 9, 8, 0, 0, 7); c.stroke(); }
    c.fillStyle = '#a5161c'; c.fillRect(1280, 896, 256, 64); c.strokeStyle = '#f0c860'; c.lineWidth = 3; c.strokeRect(1285, 901, 246, 54); c.fillStyle = '#ffe9b0'; c.font = 'italic 700 34px Georgia,serif'; c.fillText('Taze Simit · Çay', 1408, 929, 230);
    c.fillStyle = '#fff'; c.fillRect(2020, 1000, 24, 20);
  });
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
};

const tile = (cv: HTMLCanvasElement, srgb: boolean, an: number): THREE.CanvasTexture => { const t = new THREE.CanvasTexture(cv); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = an; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
/** 15 m across, about 60 m along. R: albedo (half is bare asphalt, above 0.8 is paint), G: roughness, B: height, low places fill with water. */
export const roadMask = (): THREE.CanvasTexture => {
  const W = 512, L = 2048, X = W / 15, Y = L / 60, r = seeded(23), mx = (d: number): number => (d + 7.5) * X;
  return tile(canvas(W, L, c => {
    const wrap = (y: number, h: number, f: (y: number) => void): void => { f(y); if (y + h > L) f(y - L); if (y < 0) f(y + L); };
    c.fillStyle = 'rgb(128,128,140)'; c.fillRect(0, 0, W, L);
    // Paving lanes were laid at different times: a slightly different grey each, with a tar joint between them
    [['124', '130'], ['136', '120'], ['118', '136']].forEach(([a, g], i) => { c.fillStyle = `rgb(${a},${g},140)`; c.fillRect(i * (W / 3), 0, W / 3, L); });
    for (let i = 0; i < 900; i++) { const s = 6 + r() * 40, q = r() < 0.5 ? 0 : 255; c.fillStyle = `rgba(${q},${q},${q},${0.035 * r()})`; const x = r() * W, y = r() * L; wrap(y - s, s * 2, o => { c.beginPath(); c.ellipse(x, o + s, s * 0.6, s * 1.6, 0, 0, 7); c.fill(); }); }
    // Wheel tracks: polished, darker, a few millimetres low, so they hold water
    c.filter = 'blur(7px)'; for (const lane of [-5, 0, 5]) for (const w of [-0.82, 0.82]) { c.fillStyle = 'rgba(84,70,84,.34)'; c.fillRect(mx(lane + w) - 10, -40, 20, L + 80); } c.filter = 'none';
    // Racing line: rubber from many passes
    c.globalAlpha = 0.16; c.strokeStyle = 'rgb(48,92,120)'; for (let i = 0; i < 16; i++) { c.lineWidth = 6 + r() * 6; const a = r() * 6, b = r() * 1.6 - 0.8; c.beginPath(); for (let y = -20; y <= L + 20; y += 32) c.lineTo(mx(b + Math.sin((y / L) * Math.PI * 2 + a * 0.3) * 1.7 + (i % 2 ? 0.8 : -0.8)), y); c.stroke(); } c.globalAlpha = 1;
    // Trench repairs with sealed edges
    for (const [d, y, w, h, v] of [[-6.4, 90, 2.1, 9, 92], [1.1, 420, 3.2, 4.2, 104], [-3.2, 760, 1.1, 16, 96], [3.4, 1010, 2.4, 6, 158], [-6.9, 1330, 4.6, 3.1, 100], [0.4, 1560, 1.4, 11, 90], [4.6, 1790, 2, 5, 150]]) { const x = mx(d), wd = w * X, ht = h * Y; c.fillStyle = `rgb(${v},${v > 128 ? 158 : 112},${v > 128 ? 158 : 118})`; c.fillRect(x, y, wd, ht); speckleBox(c, r, x, y, wd, ht); c.strokeStyle = 'rgb(44,60,150)'; c.lineWidth = 3; c.strokeRect(x, y, wd, ht); }
    // Joints, cracks and tar snakes
    c.strokeStyle = 'rgb(56,70,120)'; c.lineWidth = 2.5; for (const d of [-2.5, 2.5]) { c.beginPath(); for (let y = 0; y <= L; y += 16) c.lineTo(mx(d) + 5 + r() * 1.6, y); c.stroke(); }
    for (let i = 0; i < 26; i++) { let x = r() * W, y = r() * L; const tar = r() < 0.4; c.strokeStyle = tar ? 'rgb(36,46,150)' : 'rgba(40,150,96,.85)'; c.lineWidth = tar ? 4 : 1.4; const flat = r() < 0.4; c.beginPath(); c.moveTo(x, y); for (let k = 0; k < 14; k++) { x += (r() - 0.5) * (flat ? 34 : 14); y += (flat ? r() - 0.5 : r()) * 26; c.lineTo(x, y); } c.stroke(); }
    // Oil under the lane centres, dark drips
    for (let i = 0; i < 70; i++) { const x = mx([-5, 0, 5][i % 3]) + (r() - 0.5) * 22, y = r() * L, s = 2 + r() * 8; c.fillStyle = `rgba(58,60,128,${0.12 + r() * 0.3})`; c.beginPath(); c.ellipse(x, y, s, s * 1.7, 0, 0, 7); c.fill(); }
    // Paint: worn edge lines and lane dashes, six to the tile
    c.fillStyle = 'rgb(250,110,150)'; for (const d of [-7.0, 6.86]) c.fillRect(mx(d), 0, 0.15 * X, L); for (let k = 0; k < 6; k++) for (const d of [-2.5, 2.5]) c.fillRect(mx(d) - 2.6, k * (L / 6) + 20, 5.2, 4 * Y);
    c.globalCompositeOperation = 'source-over'; for (let i = 0; i < 1300; i++) { const e = Math.floor(r() * 4), x = mx([-6.93, 6.93, -2.5, 2.5][e]) + (r() - 0.5) * 7, y = r() * L; c.fillStyle = 'rgba(126,130,138,.8)'; c.fillRect(x, y, 1 + r() * 2.4, 1 + r() * 7); }
    // Manholes and gutter grates
    for (const [d, y] of [[-1.4, 250], [4.2, 700], [-4.6, 1180], [1.8, 1700], [-0.6, 1930]]) { const x = mx(d), R = 0.36 * X; c.fillStyle = 'rgb(76,120,96)'; c.beginPath(); c.arc(x, y, R * 1.45, 0, 7); c.fill(); c.fillStyle = 'rgb(92,64,150)'; c.beginPath(); c.arc(x, y, R, 0, 7); c.fill(); c.strokeStyle = 'rgb(38,120,90)'; c.lineWidth = 2; c.beginPath(); c.arc(x, y, R, 0, 7); c.stroke(); for (let k = -2; k <= 2; k++) { c.beginPath(); c.moveTo(x - R * 0.7, y + k * 4); c.lineTo(x + R * 0.7, y + k * 4); c.stroke(); } }
    for (let k = 0; k < 4; k++) for (const d of [-7.42, 7.0]) { const x = mx(d), y = 130 + k * 512 + (d > 0 ? 256 : 0); c.fillStyle = 'rgb(60,90,60)'; c.fillRect(x - 1, y - 2, 0.42 * X + 2, 28); c.fillStyle = 'rgb(14,200,40)'; for (let q = 0; q < 5; q++) c.fillRect(x + 1, y + q * 5, 0.42 * X - 2, 2.4); }
    // Gutters lie lower than the crown
    for (const s of [0, 1]) { const g = c.createLinearGradient(s ? W : 0, 0, s ? W - 44 : 44, 0); g.addColorStop(0, 'rgba(90,96,60,.75)'); g.addColorStop(1, 'rgba(110,120,120,0)'); c.fillStyle = g; c.fillRect(s ? W - 44 : 0, 0, 44, L); }
  }), false, 12);
};
const speckleBox = (c: CanvasRenderingContext2D, r: Rnd, x: number, y: number, w: number, h: number): void => { for (let i = 0; i < 90; i++) { const q = r() < 0.5 ? 30 : 220; c.fillStyle = `rgba(${q},${q},${q},.07)`; const s = 2 + r() * 9; c.beginPath(); c.ellipse(x + r() * w, y + r() * h, s, s, 0, 0, 7); c.fill(); } };

/** Pavement: 5.8 m from the road edge to the wall, about 11.4 m along. Granite kerb, setts, a yellow tactile line, slabs, a drain slot. Alpha is not used. */
export const paveMap = (): THREE.CanvasTexture => {
  const W = 512, L = 1024, X = W / 5.8, r = seeded(51);
  return tile(canvas(W, L, c => {
    c.fillStyle = '#4b4844'; c.fillRect(0, 0, W, L);
    // Kerb: grey granite, one-metre blocks, chipped
    for (let k = 0; k < 11; k++) { const y = (k * L) / 11, v = 118 + r() * 34; c.fillStyle = `rgb(${v},${v * 0.985},${v * 0.95})`; c.fillRect(0, y + 1.5, 0.45 * X, L / 11 - 3); c.fillStyle = '#0003'; c.fillRect(0, y + 1.5, 0.13 * X, L / 11 - 3); for (let q = 0; q < 5; q++) { c.fillStyle = '#2c2a2890'; c.beginPath(); c.arc(0.15 * X + r() * 3, y + r() * 90, 1 + r() * 4, 0, 7); c.fill(); } }
    const sett = (x0: number, x1: number, sx: number, sy: number, base: number, warm: number): void => { const n = Math.round(L / sy), h = L / n; for (let j = 0; j < n; j++) for (let x = x0 - (j % 2 ? sx / 2 : 0); x < x1; x += sx) { const v = base + (r() - 0.5) * 34, a = Math.max(x, x0), b = Math.min(x + sx, x1); if (b - a < 2) continue; c.fillStyle = `rgb(${v},${v * (0.985 - warm * 0.03)},${v * (0.96 - warm * 0.1)})`; c.fillRect(a + 0.9, j * h + 0.9, b - a - 1.8, h - 1.8); c.fillStyle = '#ffffff12'; c.fillRect(a + 1, j * h + 1, b - a - 2, 1.5); } };
    sett(0.47 * X, 1.5 * X, 11, 11, 84, 0.3); sett(1.5 * X, 4.7 * X, 35, 35.3, 122, 1); sett(4.7 * X, W, 11, 11, 78, 0.2);
    c.fillStyle = '#9a7420'; c.fillRect(2.6 * X, 0, 35, L); for (let y = 0; y < L; y += 8.8) for (let k = 0; k < 4; k++) { c.fillStyle = '#c0953a'; c.beginPath(); c.arc(2.6 * X + 5 + k * 8.4, y + 4.4, 2.5, 0, 7); c.fill(); }
    c.fillStyle = '#1a1a1a'; c.fillRect(4.55 * X, 0, 9, L); c.fillStyle = '#6c6a66'; for (let y = 0; y < L; y += 6) c.fillRect(4.55 * X + 1, y, 7, 2.6);
    for (let i = 0; i < 260; i++) { const s = 8 + r() * 44, q = r() < 0.72 ? 0 : 255; c.fillStyle = `rgba(${q},${q},${q},${0.09 * r()})`; c.beginPath(); c.ellipse(40 + r() * W, r() * L, s, s * 0.8, 0, 0, 7); c.fill(); }
    for (let i = 0; i < 80; i++) { c.fillStyle = '#1b1a18a0'; c.beginPath(); c.arc(60 + r() * (W - 60), r() * L, 1.5 + r() * 1.6, 0, 7); c.fill(); }
    c.fillStyle = '#35322e'; c.fillRect(3.5 * X, 300, 0.7 * X, 0.7 * X); c.strokeStyle = '#8a857c'; c.lineWidth = 3; c.strokeRect(3.5 * X + 5, 305, 0.7 * X - 10, 0.7 * X - 10); c.fillStyle = '#5c5144'; c.fillRect(3.1 * X, 760, 1.3 * X, 1.5 * X);
  }), true, 8);
};
/** Painted markings that appear once: zebra crossing (left half), YAVAŞ and the start grid (right half). */
export const decalMap = (): THREE.CanvasTexture => { const r = seeded(77), t = new THREE.CanvasTexture(canvas(1024, 512, c => {
  c.fillStyle = '#d8d4c8'; for (let i = 0; i < 15; i++) c.fillRect(6 + i * 34, 0, 18, 512);
  c.save(); c.translate(768, 128); c.scale(1, 1.15); c.font = '800 118px "Arial Narrow",Arial,sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('YAVAŞ', 0, 0, 470); c.restore();
  for (let i = 0; i < 32; i++) for (let j = 0; j < 4; j++) { c.fillStyle = (i + j) % 2 ? '#dcd9d0' : '#101114'; c.fillRect(512 + i * 16, 256 + j * 32, 16, 32); }
  c.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 4200; i++) { c.fillStyle = `rgba(0,0,0,${0.25 + r() * 0.6})`; c.fillRect(r() * 1024, r() * 512, 1 + r() * 3, 1 + r() * 9); } for (let i = 0; i < 60; i++) { c.fillStyle = 'rgba(0,0,0,.12)'; c.fillRect(r() * 1024, 0, 8 + r() * 22, 512); }
})); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t; };
