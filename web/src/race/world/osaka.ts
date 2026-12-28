/** Osaka: narrow buildings over food counters under split curtains, paper lanterns and lit menu boards, with huge modelled signs of our own (a crab, a
 *  blowfish lantern, an octopus, a bowl of noodles); a canal with a wall of lit billboards on its far bank, footbridges and yellow tour boats; an old
 *  steel lookout tower on legs. Every word is an ordinary word for a dish or a trade, every picture our own. */
import * as THREE from 'three';
import { CART, CONCRETE, LEAF, MENU, PANE, SHUTTER } from './atlas';
import type { City, Shore } from './cities';
import { plates } from './detail';
import type { Glow } from './dress';
import type { House } from './houses';
import { H, KERB, hex, mul, seeded, Bag, type Cell, type Layout, type Look, type RGB } from './kit';
import type { Shine } from './quay';
import { FERRY } from './landmarks';
import { hr } from './hour';

const FONT = '"Hiragino Sans","Hiragino Kaku Gothic ProN","Yu Gothic","Meiryo","Noto Sans JP",sans-serif';
const cell = (x: number, y: number, w: number, h: number): Cell => [(x + 2) / 2048, 1 - (y + h - 2) / 1024, (x + w - 2) / 2048, 1 - (y + 2) / 1024];
/** The shared frames: 16 shop boards, 6 hanging signs and 2 paper lanterns, the counter seen from the street, and ten billboard pictures. */
const BOARDS = Array.from({ length: 16 }, (_, i) => cell((i % 2) * 512, (i >> 1) * 64, 512, 64)), HANG = Array.from({ length: 6 }, (_, i) => cell(1024 + i * 64, 0, 64, 192));
const RED = cell(1024 + 384, 0, 64, 192), WHITE_LANTERN = cell(1024 + 448, 0, 64, 192), COUNTER = [cell(1536, 0, 256, 208), cell(1792, 0, 256, 208), cell(1664, 0, 256, 208)];
const BILL = [0, 1, 2, 3].map(i => cell(1536 + i * 128, 208, 128, 208)).concat([0, 1, 2, 3, 4, 5].map(i => cell(Math.round((i * 896) / 6), 512, 149, 256)));
/** Each picture's main colour, for its light on the water. */
const BILL_C: RGB[] = [[1, 0.3, 0.12], [0.1, 0.5, 1], [1, 0.75, 0.15], [1, 0.12, 0.4], [0.1, 0.9, 0.55], [0.55, 0.2, 1], [1, 0.4, 0.08], [1, 0.2, 0.18], [0.15, 0.7, 1], [1, 0.85, 0.45]];

const SHOPS: [string, string, string][] = [['たこ焼き', '#b8140f', '#fff2c8'], ['串かつ', '#f2b01a', '#5a0c06'], ['お好み焼き', '#5a1c0c', '#ffd070'], ['ラーメン', '#101010', '#ff4a2a'], ['手打ちうどん', '#f4eedc', '#14285a'], ['寿司', '#0e2e56', '#ffffff'], ['焼肉', '#14100e', '#ffb020'], ['居酒屋', '#8a1010', '#ffe6b0'],
  ['ふぐ料理', '#f4f4ee', '#c01818'], ['かに料理', '#d0240e', '#ffffff'], ['餃子', '#ffd21e', '#b8100c'], ['どて焼き', '#3a1e10', '#ffc868'], ['たい焼き', '#1c5a34', '#fff0c0'], ['立ち呑み', '#101828', '#8fe0ff'], ['くすり', '#ffffff', '#0a8a3c'], ['喫茶', '#4a2a18', '#ffe0b8']];
const VERT: [string, string, string][] = [['串かつ', '#e8b416', '#6a0c06'], ['てっちり', '#f4f2ea', '#b81414'], ['たこ焼', '#c4160e', '#ffffff'], ['うどん', '#12306a', '#ffffff'], ['かに', '#d83a0c', '#fff4d0'], ['酒処', '#14100e', '#ffcf6a']];

const signs = (c: CanvasRenderingContext2D): void => {
  plates(c, 'jp');
  c.save(); c.textAlign = 'center'; c.textBaseline = 'middle'; const r = seeded(77), box = (col: string, x: number, y: number, w: number, h: number): void => { c.fillStyle = col; c.fillRect(x, y, w, h); }, dot = (col: string, x: number, y: number, rx: number, ry = rx): void => { c.fillStyle = col; c.beginPath(); c.ellipse(x, y, rx, ry, 0, 0, 7); c.fill(); }, word = (t: string, col: string, x: number, y: number, px: number, max?: number): void => { c.fillStyle = col; c.font = `900 ${px}px ${FONT}`; c.fillText(t, x, y, max); };
  SHOPS.forEach(([t, bg, fg], i) => { const x = (i % 2) * 512, y = (i >> 1) * 64; box(bg, x, y, 512, 64); box(fg, x, y + 3, 512, 3); box(fg, x, y + 58, 512, 3); word(t, fg, x + 256, y + 33, 46, 420); for (const e of [42, 470]) { dot(fg, x + e, y + 32, 18); dot(bg, x + e, y + 32, 14); dot(fg, x + e, y + 32, 8); } });
  VERT.forEach(([t, bg, fg], i) => { const x = 1024 + i * 64, n = [...t], h = Math.min(58, 172 / n.length); box(bg, x, 0, 64, 192); c.strokeStyle = fg; c.lineWidth = 3; c.strokeRect(x + 5, 5, 54, 182); n.forEach((l, k) => word(l, fg, x + 32, 97 + (k - (n.length - 1) / 2) * h, h * 0.86)); });
  // Two paper lanterns: ribs, black rims, a word down the front
  for (const [x, a, b, ink] of [[1408, '#6a0806', '#ff5a32', '#14100e'], [1472, '#8a7a5a', '#fff2cc', '#a81410']] as const) { const g = c.createLinearGradient(x, 0, x + 64, 0); g.addColorStop(0, a); g.addColorStop(0.5, b); g.addColorStop(1, a); box('#000', x, 0, 64, 192); c.fillStyle = g; c.fillRect(x, 0, 64, 192); for (let y = 16; y < 180; y += 11) box('#00000030', x, y, 64, 2); box('#100c0a', x, 0, 64, 14); box('#100c0a', x, 178, 64, 14); [...'めし処'].forEach((l, k) => word(l, ink, x + 32, 52 + k * 44, 36)); }
  // The counter seen from the pavement: menu strips, cooks over the griddle, lamps, stools
  { const x0 = 1536, g = c.createLinearGradient(0, 0, 0, 208); g.addColorStop(0, '#3a2010'); g.addColorStop(0.35, '#c8843c'); g.addColorStop(1, '#4a2a14'); c.fillStyle = g; c.fillRect(x0, 0, 512, 208);
    for (let k = 0; k < 17; k++) { const x = x0 + 8 + k * 30; box(k % 6 === 3 ? '#e8402a' : '#f6ecd0', x, 14, 22, 62); for (let j = 0; j < 4; j++) box('#4a1a10', x + 6, 20 + j * 13, 10, 8 - (j + k) % 3); }
    box('#2a1608', x0, 84, 512, 6); for (let k = 0; k < 30; k++) box(['#2a4a3a', '#7a2a1a', '#d8d0b8', '#1a2a4a', '#8a6a2a'][k % 5], x0 + 6 + k * 17, 92 + (k % 3) * 3, 9, 22 - (k % 3) * 3);
    for (const x of [x0 + 90, x0 + 250, x0 + 420]) { dot('#f4f2ea', x, 168, 26, 40); dot('#d8a878', x, 116, 13, 15); box('#f4f2ea', x - 14, 96, 28, 9); box('#c01c14', x - 14, 105, 28, 4); c.strokeStyle = '#f4f2ea'; c.lineWidth = 8; c.beginPath(); c.moveTo(x - 20, 140); c.lineTo(x - 36, 172); c.moveTo(x + 20, 140); c.lineTo(x + 34, 172); c.stroke(); }
    box('#3a3c40', x0, 170, 512, 12); for (let k = 0; k < 44; k++) dot(k % 4 ? '#d89038' : '#a85a18', x0 + 8 + k * 11.6, 172 + (k % 2) * 4, 5); box('#8a5a2c', x0, 182, 512, 6); box('#5a3418', x0, 188, 512, 20);
    for (let k = 0; k < 5; k++) { const x = x0 + 40 + k * 108, q = c.createRadialGradient(x, 8, 2, x, 8, 66); q.addColorStop(0, '#fff6d0e0'); q.addColorStop(1, '#ffc87000'); c.fillStyle = q; c.fillRect(x - 66, 0, 132, 90); } }
  // Ten billboard pictures: sun over waves, a big fish, a rice ball, rings, a mountain, a night town, noodles, a fan, a ship, the moon
  const frame = (x: number, y: number, w: number, h: number, a: string, b: string, t: string, draw: (cx: number, cy: number) => void): void => { c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); const g = c.createLinearGradient(x, y, x, y + h); g.addColorStop(0, a); g.addColorStop(1, b); c.fillStyle = g; c.fillRect(x, y, w, h); draw(x + w / 2, y + h * 0.42); box('#00000080', x, y + h - 46, w, 46); word(t, '#fff', x + w / 2, y + h - 22, 30, w - 14); c.strokeStyle = '#ffffffb0'; c.lineWidth = 4; c.strokeRect(x + 4, y + 4, w - 8, h - 8); c.restore(); };
  frame(1536, 208, 128, 208, '#ff8a1a', '#c0100c', '観光', (x, y) => { dot('#fff2c0', x, y - 10, 38); for (let k = 0; k < 4; k++) for (let q = -64; q <= 64; q += 32) { c.strokeStyle = k % 2 ? '#fff' : '#ffd24a'; c.lineWidth = 5; c.beginPath(); c.arc(x + q + (k % 2) * 16, y + 40 + k * 16, 15, Math.PI, 0); c.stroke(); } });
  frame(1664, 208, 128, 208, '#0a2a7a', '#0a90c8', '鮮魚', (x, y) => { c.save(); c.translate(x, y); c.rotate(-0.9); dot('#f4f8ff', 0, 0, 62, 28); c.fillStyle = '#ff5a3a'; c.beginPath(); c.moveTo(-54, 0); c.lineTo(-90, -30); c.lineTo(-90, 30); c.fill(); dot('#ff5a3a', -6, -6, 24, 14); dot('#14100e', 36, -6, 6); c.restore(); for (let k = 0; k < 7; k++) dot('#bfe8ff', x - 40 + r() * 80, y - 70 + r() * 30, 3 + r() * 4); });
  frame(1792, 208, 128, 208, '#ffe24a', '#f09a0a', '弁当', (x, y) => { c.fillStyle = '#fffaf0'; c.beginPath(); c.moveTo(x, y - 52); c.quadraticCurveTo(x + 66, y + 44, x + 40, y + 48); c.lineTo(x - 40, y + 48); c.quadraticCurveTo(x - 66, y + 44, x, y - 52); c.fill(); box('#14241c', x - 22, y + 14, 44, 36); dot('#c01c14', x, y - 6, 9); });
  frame(1920, 208, 128, 208, '#e0147a', '#3a0a8a', '美酒', (x, y) => { for (let k = 6; k > 0; k--) dot(k % 2 ? '#ff5ab0' : '#3a0a8a', x, y, k * 14); dot('#fff', x, y, 24); word('酒', '#c0100c', x, y + 2, 32); });
  frame(0, 512, 149, 256, '#06343a', '#12a87a', '温泉旅行', (x, y) => { dot('#ffd24a', x + 50, y - 46, 26); c.fillStyle = '#e8fff4'; c.beginPath(); c.moveTo(x - 110, y + 90); c.lineTo(x - 14, y - 40); c.lineTo(x + 90, y + 90); c.fill(); c.fillStyle = '#0a5a4a'; c.beginPath(); c.moveTo(x - 110, y + 90); c.lineTo(x - 40, y + 4); c.lineTo(x - 14, y + 30); c.lineTo(x + 14, y); c.lineTo(x + 90, y + 90); c.fill(); });
  frame(149, 512, 149, 256, '#100a2a', '#5a2aa8', '夜の街', (x, y) => { for (let k = 0; k < 9; k++) { const h = 40 + r() * 100, q = x - 112 + k * 25; box('#14102a', q, y + 90 - h, 22, h); for (let j = 0; j < h - 10; j += 11) for (let i = 0; i < 2; i++) if (r() < 0.6) box(['#ffe27a', '#7fe6ff', '#ff8ad8'][k % 3], q + 4 + i * 9, y + 96 - h + j, 5, 6); } dot('#fff4d8', x - 60, y - 60, 16); });
  frame(299, 512, 149, 256, '#f6ead0', '#e8701a', '麺処', (x, y) => { c.fillStyle = '#b81c14'; c.beginPath(); c.arc(x, y + 16, 58, 0, Math.PI); c.fill(); dot('#e8a838', x, y + 16, 58, 16); c.strokeStyle = '#fff0b0'; c.lineWidth = 4; for (let k = -36; k <= 36; k += 12) { c.beginPath(); c.moveTo(x + k, y + 14); c.bezierCurveTo(x + k - 12, y - 16, x + k + 12, y - 36, x + k, y - 66); c.stroke(); } dot('#fff', x - 24, y + 14, 14, 9); dot('#f0a010', x - 24, y + 14, 5); });
  frame(448, 512, 149, 256, '#12122a', '#8a1420', '夏祭り', (x, y) => { for (let k = 0; k < 11; k++) { const a = Math.PI + (k * Math.PI) / 11; c.fillStyle = k % 2 ? '#f4ead0' : '#e8382a'; c.beginPath(); c.moveTo(x, y + 44); c.arc(x, y + 44, 68, a, a + Math.PI / 11); c.fill(); } dot('#ffd24a', x, y + 44, 9); for (let k = 0; k < 20; k++) dot(['#ffd24a', '#7fe6ff', '#ff8ad8'][k % 3], x - 66 + r() * 132, y - 80 + r() * 46, 2 + r() * 3); });
  frame(597, 512, 149, 256, '#bfe8ff', '#1a6ab0', '船の旅', (x, y) => { dot('#fff', x - 36, y - 50, 28, 12); dot('#fff', x - 14, y - 58, 24, 14); c.fillStyle = '#c01c14'; c.beginPath(); c.moveTo(x - 60, y + 18); c.lineTo(x + 62, y + 18); c.lineTo(x + 40, y + 50); c.lineTo(x - 46, y + 50); c.fill(); box('#fff', x - 30, y - 6, 58, 24); box('#14285a', x - 6, y - 26, 16, 20); for (let k = -20; k <= 16; k += 12) dot('#14285a', x + k, y + 6, 4); box('#0a3a7a', x - 75, y + 52, 150, 60); });
  frame(747, 512, 149, 256, '#0a1440', '#3a4aa0', '月見茶屋', (x, y) => { dot('#fff2c0', x + 8, y - 22, 46); dot('#e8d890', x - 8, y - 32, 10); dot('#e8d890', x + 26, y - 6, 7); for (const [q, z, s] of [[-30, 56, 1], [30, 62, 0.8]]) { dot('#fff', x + q, y + z, 18 * s, 13 * s); dot('#fff', x + q + 12 * s, y + z - 12 * s, 10 * s); dot('#fff', x + q + 9 * s, y + z - 29 * s, 3.5 * s, 12 * s); dot('#fff', x + q + 17 * s, y + z - 28 * s, 3.5 * s, 12 * s); } });
  // Stall boards, the cart's board, today's dishes
  ['たこ焼', '焼きそば', 'いか焼き', 'ソフト', '焼きとうもろこし', 'お茶'].forEach((t, i) => { const x = 768 + (i % 2) * 128, y = 896 + (i >> 1) * 32; box(['#a8140e', '#4a1c4a', '#0e2a44'][i % 3], x, y, 128, 32); word(t, '#fff2d0', x + 64, y + 17, 20, 116); });
  box('#a5161c', 1280, 896, 256, 64); word('たこ焼き', '#ffe9b0', 1408, 929, 40, 230);
  box('#fff6e0', 1408, 256, 128, 64); box('#c01c14', 1408, 256, 128, 17); word('お品書き', '#fff', 1472, 265, 13); c.font = `700 11px ${FONT}`; c.fillStyle = '#2a1408'; ['たこ焼 八個 五百円', '串かつ 一本 百円', '生ビール 四百円'].forEach((t, k) => c.fillText(t, 1472, 281 + k * 14, 120));
  c.restore();
};

/** Pale tile and plaster for the blocks of flats. */
const FLATS = [0xe8e2d2, 0xb8ccc4, 0xd8c0a8, 0xc8ccd4, 0xe0d4a8].map(hex), BLIND = [0xe8e4d8, 0x8aa8b8, 0xc8a860, 0x9a4a3a].map(hex);
const WALLS = [0xd8ccb0, 0x9a5a44, 0x5a8a88, 0xc89a3c, 0x9aa0a6, 0xc88a8a, 0xe4e0d4, 0x6a5648, 0x7a8ab0].map(hex), TRIM = hex(0xd8d4ca), DARK: Look = { c: hex(0x14120f), glow: 0.14 }, STEEL: Look = { c: hex(0x8a9096), gloss: 0.3 }, WOOD = hex(0x8a5a30);
const NOREN = [0x1c2c5a, 0x9a1a14, 0x1a4a3a, 0xd8a020, 0x2a2024].map(hex);
const RIGHT: readonly [number, number, number, number] = [0, 0, 1, 1];
const front = (b: Bag) => (x0: number, x1: number, y0: number, y1: number, z: number, k: Look, uv = RIGHT): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k, uv);
/** A paper lantern hung at (x, y, z), its top at y. */
const lantern = (b: Bag, x: number, y: number, z: number, c: Cell, k = 1): void => b.lathe([[0.1, -0.56 * k], [0.21 * k, -0.46 * k], [0.24 * k, -0.28 * k], [0.21 * k, -0.1 * k], [0.1, 0]], 6, { c: [1, 1, 1], cell: c, glow: hr.lamp > 0 ? 1.35 : 0.5 }, x, y, z);

/** The huge modelled signs. Origin on the wall under them, about 3 m wide; lit by lamps of their own, so they keep their round form at night. */
const giants: ((b: Bag) => void)[] = [
  b => { // a red crab: shell, eight jointed legs, two claws, eyes on stalks
    const red: Look = { c: hex(0xd8341c), gloss: 0.6 }, pale: Look = { c: hex(0xf0a060), gloss: 0.4 }, u = b.part(0, 1.1, 0.5, 0, 0, 1.15); b.lathe([[0, -0.3], [0.55, -0.22], [0.95, 0], [0.8, 0.3], [0.4, 0.46], [0, 0.5]], 10, j => (j < 2 ? pale : red)); u();
    for (const e of [-1, 1]) { for (let k = 0; k < 4; k++) { const y = 1.35 - k * 0.34; b.tube([[e * 0.7, y, 0.45], [e * (1.45 - k * 0.04), y + 0.42 - k * 0.2, 0.75], [e * (1.8 - k * 0.12), y - 0.25 - k * 0.16, 0.5]], [0.13, 0.1, 0.03], 5, red); }
      b.tube([[e * 0.6, 1.55, 0.6], [e * 1.25, 2.05, 0.85], [e * 1.2, 2.45, 0.9]], [0.15, 0.17, 0.18], 5, red); b.lathe([[0, -0.1], [0.34, 0.12], [0.36, 0.4], [0.2, 0.62], [0, 0.66]], 7, red, e * 1.2, 2.35, 0.9); b.tri([e * 1.0, 2.8, 1], [e * 0.82, 3.42, 1], [e * 1.2, 2.95, 1], red); b.tri([e * 1.35, 2.85, 1], [e * 1.25, 3.3, 1], [e * 1.52, 2.8, 1], pale);
      b.tube([[e * 0.22, 1.7, 0.75], [e * 0.3, 2.05, 0.95]], 0.05, 4, red); b.lathe([[0, -0.11], [0.11, 0], [0, 0.11]], 6, { c: hex(0x14100e), gloss: 1 }, e * 0.3, 2.1, 0.96); } },
  b => { // a blowfish lantern on a bracket
    const u = b.part(0, 0.3, 1.05); b.lathe([[0, 0], [0.55, 0.12], [0.92, 0.5], [1, 0.95], [0.86, 1.45], [0.5, 1.8], [0, 1.92]], 12, j => ({ c: j < 3 ? hex(0xf6ecd2) : j === 3 ? hex(0xd8b878) : hex(0x46545e), gloss: 0.3 }));
    for (const e of [-1, 1]) { b.tri([e * 0.95, 1, 0], [e * 1.55, 1.45, 0.1], [e * 1.45, 0.75, 0.1], { c: hex(0xd89a40) }); b.lathe([[0, -0.19], [0.19, 0], [0, 0.19]], 8, { c: [0.95, 0.95, 0.9] }, e * 0.45, 1.35, 0.82); b.lathe([[0, -0.09], [0.09, 0], [0, 0.09]], 6, { c: hex(0x0c0a08), gloss: 1 }, e * 0.46, 1.36, 0.99); }
    b.lathe([[0.2, -0.04], [0.14, 0.14], [0, 0.18]], 8, { c: hex(0xc84a3a) }, 0, 0.82, 0.96); b.tri([0, 1.9, -0.2], [0.05, 2.35, -0.7], [-0.05, 1.7, -0.8], { c: hex(0xd89a40) }); for (let k = 0; k < 22; k++) { const a = k * 2.4, y = 0.55 + (k % 5) * 0.27, q = k % 5 === 0 || k % 5 === 4 ? 0.8 : 0.98, x = Math.sin(a) * q, z = Math.cos(a) * q; b.tri([x - 0.05, y, z], [x + 0.05, y, z], [x * 1.18, y + 0.04, z * 1.18], { c: hex(0xc8b890) }); }
    u(); b.box(0.08, 0.08, 1.2, 0, 2.6, 0.55, DARK, 'lrtb'); b.box(0.04, 0.4, 0.04, 0, 2.4, 1.05, DARK, 'lrf'); },
  b => { // an octopus astride its sign: a domed head with a headband, eight curling arms
    const skin: Look = { c: hex(0xc83428), gloss: 0.6 }; b.lathe([[0.55, 0.9], [0.66, 1.15], [0.95, 1.65], [0.9, 2.2], [0.6, 2.6], [0, 2.76]], 12, skin, 0, 0, 0.75); b.lathe([[0.93, 1.98], [0.9, 2.2]], 12, { c: [0.9, 0.9, 0.95] }, 0, 0.02, 0.76);
    for (const e of [-1, 1]) { b.lathe([[0, -0.2], [0.2, 0], [0, 0.2]], 8, { c: [0.95, 0.95, 0.9] }, e * 0.36, 1.68, 1.58); b.lathe([[0, -0.09], [0.09, 0], [0, 0.09]], 6, { c: hex(0x0c0a08), gloss: 1 }, e * 0.34, 1.68, 1.77);
      for (let k = 0; k < 4; k++) { const x = e * (0.25 + k * 0.36), z = 0.95 - k * 0.14, end = e * (0.5 + k * 0.45), y = -0.1 + (k % 2) * 0.35; b.tube([[e * 0.3, 1.1, 0.8], [x, 0.75, z + 0.35], [end, y, z + 0.2], [end + e * 0.3, y - 0.05, z + 0.3], [end + e * 0.33, y + 0.3, z + 0.35]], [0.2, 0.17, 0.12, 0.08, 0.04], 5, skin); } }
    b.lathe([[0.12, -0.05], [0.2, 0.12], [0.16, 0.14]], 8, { c: hex(0x7a140c) }, 0, 1.28, 1.6); },
  b => { // a bowl of noodles, chopsticks lifting a mouthful
    const u = b.part(0, 0.5, 1); b.lathe([[0.5, 0], [0.55, 0.18], [0.95, 0.5], [1.3, 1.05], [1.42, 1.35]], 14, j => ({ c: j === 3 ? [0.9, 0.88, 0.8] : hex(0xb81c14), gloss: 0.7 })); b.lathe([[1.36, 1.3], [0.9, 1.42], [0, 1.46]], 14, { c: hex(0xd89438), gloss: 0.8 });
    for (let k = 0; k < 7; k++) { const x = -0.85 + k * 0.26; b.tube([[x, 1.45, -0.55], [x + 0.18, 1.52, -0.1], [x - 0.1, 1.55, 0.3], [x + 0.1, 1.45, 0.7]], 0.05, 3, { c: hex(0xf6e2a0) }); }
    b.lathe([[0, 0], [0.3, 0.06], [0, 0.14]], 8, j => ({ c: j === 2 ? hex(0xf0a010) : [0.95, 0.94, 0.88] }), -0.6, 1.46, 0.35); b.box(0.5, 0.45, 0.05, 0.75, 1.65, -0.45, { c: hex(0x14301c) }, 'lrtfk');
    for (let k = 0; k < 5; k++) { const x = 0.12 + k * 0.09; b.tube([[x, 1.4, 0.45], [x + 0.06, 2.0, 0.55], [x, 2.62, 0.5]], 0.035, 3, { c: hex(0xf6e2a0) }); }
    for (const z of [0.42, 0.62]) b.tube([[-0.5, 2.45, z], [1.6, 2.9, z + 0.25]], 0.06, 4, { c: hex(0xc88a4a) }); u(); },
];

/** One narrow building over its food counter. b: walls; n: what carries letters or burns, kept whole at every distance. */
const house = (b: Bag, n: Bag, h: House): void => {
  const r = seeded(53 + h.i * 89); r(); r();
  const w = h.w / 2 - 0.02, D = 10.8, g = KERB + 3.5, fl = 2.75 + r() * 0.35, floors = Math.max(3, Math.min(8, h.floors + Math.floor(r() * 3) - 1)), up = floors - 1, top = g + up * fl, on = hr.lamp > 0, flats = h.i % 3 === 0, paint = flats ? FLATS[(h.i / 3 + Math.floor(r() * 2)) % FLATS.length] : WALLS[(h.i * 4 + Math.floor(r() * 3)) % WALLS.length], style = flats ? 0 : Math.floor(r() * 4);
  h.top = top; h.eave = 0.5; for (const q of [b, n]) q.stand(h.x, h.z, h.turn, h.s, h.d);
  const F = front(b), N = front(n), wall = (k = 1): Look => ({ c: mul(paint, k) });
  /** A window set back in the wall: sill, head, jambs, frame bar, lit or dark. */
  const win = (x0: number, x1: number, y0: number, y1: number, deep = 0.16): void => { const z = -deep, lit = on && r() < 0.42, t: Look = { c: mul(TRIM, 0.8) }, q = r();
    const panes = Math.round((x1 - x0) / 1.2);
    if (panes > 2) { const W = (x1 - x0) / panes; for (let i = 0; i < panes; i++) { const x = x0 + i * W, on1 = lit && r() < 0.8; F(x, x + W, y0, y1, z, on1 ? { c: q < 0.6 ? [1, 0.84, 0.58] : [0.88, 0.95, 1], cell: PANE[0], glow: 0.4 + r() * 0.5 } : { c: mul(hex(0x1c283a), 0.7 + r() * 0.6), glow: 0.3, gloss: 0.95 }); if (r() < 0.4) F(x + 0.04, x + W - 0.04, y1 - (y1 - y0) * (0.2 + r() * 0.5), y1, z + 0.012, { c: mul(BLIND[h.i % 4], on1 ? 1 : 0.6), cell: SHUTTER, glow: on1 ? 0.3 : 0.16 }); if (i) F(x - 0.035, x + 0.035, y0, y1, z + 0.02, DARK); } }
    else F(x0, x1, y0, y1, z, lit ? { c: q < 0.6 ? [1, 0.84, 0.58] : q < 0.9 ? [0.88, 0.95, 1] : [0.6, 1, 0.8], cell: PANE[0], glow: 0.45 + r() * 0.55 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.18, gloss: 0.9 });
    b.quad([x0, y0, z], [x0, y0, 0], [x0, y1, 0], [x0, y1, z], t); b.quad([x1, y0, 0], [x1, y0, z], [x1, y1, z], [x1, y1, 0], t); b.quad([x0, y1, z], [x0, y1, 0], [x1, y1, 0], [x1, y1, z], t); b.quad([x0, y0, 0], [x0, y0, z], [x1, y0, z], [x1, y0, 0], t);
    F((x0 + x1) / 2 - 0.03, (x0 + x1) / 2 + 0.03, y0, y1, z + 0.02, DARK);
    if (flats && r() < 0.45) { const c = BLIND[Math.floor(r() * 4)], low = y1 - (y1 - y0) * (0.25 + r() * 0.55); F(x0, x1, low, y1, z + 0.04, { c, glow: lit ? 0.5 : undefined }); } };
  // An outside stair takes one end of most wide blocks of flats; their balconies stop short of it
  const stair = flats && h.w > 7.5 && r() < 0.75;
  // Upper floors: the wall is built round its openings, so every window has a real reveal
  const edge = r() < 0.5 ? -1 : 1, bx0 = stair && edge > 0 ? -w + 2.3 : -w, bx1 = stair && edge < 0 ? w - 2.3 : w, bm = (bx0 + bx1) / 2, bl = bx1 - bx0, bays = style === 2 ? 1 : Math.max(2, Math.round(h.w / (style === 0 ? 3.2 : 2.6))), U = (2 * w) / bays, billboard = style === 3;
  for (let f = 0; f < up; f++) { const y = g + f * fl, y0 = y + (style === 0 ? 0.12 : style === 2 ? 0.8 : 0.95), y1 = y + (style === 0 ? 2.25 : 2.3), k = wall(0.95 + r() * 0.1);
    F(-w, w, y, y0, 0, k); F(-w, w, y1, y + fl, 0, k); let x = -w;
    for (let i = 0; i < bays; i++) { const m = -w + (i + 0.5) * U, hw = style === 0 ? Math.min(1.25, U / 2 - 0.2) : style === 2 ? w - 0.3 : billboard ? 0.34 : Math.min(0.8, U / 2 - 0.3), mm = billboard ? m - edge * 0.2 : m;
      F(x, mm - hw, y0, y1, 0, k); win(mm - hw, mm + hw, y0, y1, style === 0 ? 0.35 : 0.16); x = mm + hw;
      if (style === 2) for (let q = -hw + 1.2; q < hw - 0.3; q += 1.2) F(m + q - 0.04, m + q + 0.04, y0, y1, -0.1, { c: mul(TRIM, 0.55) });
      else if (style === 1) { b.box(hw * 2 + 0.24, 0.1, 0.34, mm, y1 + 0.07, 0.17, { c: TRIM }, 'lrtfb'); b.box(hw * 2 + 0.14, 0.07, 0.14, mm, y0 - 0.04, 0.07, { c: TRIM }, 'tfb'); }
      if (!billboard && style !== 2 && r() < 0.28) { const ax = mm + hw - 0.3; b.box(0.66, 0.46, 0.26, ax, y + 0.5, style === 0 ? 0.74 : 0.14, { c: hex(0xc4c6c0) }, 'lrtfb'); b.box(0.3, 0.3, 0.02, ax - 0.1, y + 0.5, style === 0 ? 0.88 : 0.28, { c: hex(0x2a2e30) }, 'f'); } }
    F(x, w, y0, y1, 0, k);
    if (style === 0) { b.box(bl, 0.14, 0.62, bm, y + 0.02, 0.31, { c: TRIM }, 'tfb'); b.veil(bx0, bx1, y - 0.05, 0.37, 0.75); if (r() < 0.55) b.box(bl - 0.1, 0.62, 0.05, bm, y + 0.6, 0.6, { c: mul(paint, 0.75) }, 'fk'); else { b.box(bl - 0.1, 0.06, 0.06, bm, y + 0.98, 0.6, STEEL, 'tfbk'); for (let q = bx0 + 0.3; q < bx1; q += 1.35) F(q - 0.02, q + 0.02, y + 0.09, y + 0.96, 0.6, STEEL); } if (flats) F(-w, w, y + fl - 0.06, y + fl, 0.012, { c: mul(paint, 0.6) }); }
    else if (style === 2) b.box(2 * w, 0.22, 0.2, 0, y + 0.3, 0.1, { c: mul(paint, 1.35) }, 'tfb'); }
  // The big lit sheet on a house of blank wall
  if (billboard && up > 1) { const bw = w * 1.15, bh = Math.min(bw * 1.7, up * fl - 0.7), k = (h.i * 3) % 10, x = edge * (w - bw / 2 - 0.4); b.box(bw + 0.2, bh + 0.2, 0.14, x, g + 0.4 + bh / 2, 0.07, DARK, 'lrtb'); N(x - bw / 2, x + bw / 2, g + 0.4, g + 0.4 + bh, 0.15, { c: [1, 1, 1], cell: BILL[k], glow: on ? 1 : 0.6 }); }
  // Sides with a drain pipe and a few windows, a parapet, what stands on the roof
  for (const e of [-1, 1]) { b.quad([e * w, KERB, e > 0 ? 0 : -D], [e * w, KERB, e > 0 ? -D : 0], [e * w, top + 0.7, e > 0 ? -D : 0], [e * w, top + 0.7, e > 0 ? 0 : -D], wall(0.78));
    const x = e * (w + 0.03); for (let f = 0; f < up; f += 1) { const y = g + f * fl + 1, z = -3 - (f % 2) * 0.4; b.quad([x, y, z + e * 0.45], [x, y, z - e * 0.45], [x, y + 1.1, z - e * 0.45], [x, y + 1.1, z + e * 0.45], { c: [1, 1, 1], cell: PANE[on && r() < 0.35 ? 0 : 1], glow: 0.3 }); } }
  b.box(0.1, top - KERB, 0.1, -edge * (w - 0.1), (top + KERB) / 2, 0.06, STEEL, 'lrf');
  b.box(2 * w, 0.7, 0.24, 0, top + 0.35, -0.06, wall(0.85), 'tfbk'); b.box(2 * w + 0.02, 0.1, 0.34, 0, top + 0.74, -0.06, { c: TRIM }, 'tfb'); b.quad([-w, top + 0.05, 0], [w, top + 0.05, 0], [w, top + 0.05, -D], [-w, top + 0.05, -D], { c: hex(0x2a2a2c) });
  const crown = r();
  if (crown < 0.3) { b.lathe([[0.9, 0.9], [0.95, 2.3], [0, 2.7]], 8, { c: hex(0x9aa2a8), gloss: 0.3 }, edge * w * 0.4, top, -3); for (const q of [-0.6, 0.6]) b.box(0.1, 1, 0.1, edge * w * 0.4 + q, top + 0.5, -2.6, DARK, 'lrf'); }
  else if (crown < 0.55) { const bw = w * 1.6, s = (h.i * 7 + 4) % 10, bh = Math.min(3.4, bw * 0.55); b.box(bw + 0.2, bh + 0.2, 0.2, 0, top + 1.3 + bh / 2, -0.5, DARK, 'lrtbk'); for (const x of [-bw * 0.4, bw * 0.4]) b.box(0.12, 1.3, 0.12, x, top + 0.65, -0.5, STEEL, 'lrf'); N(-bw / 2, bw / 2, top + 1.3, top + 1.3 + bh, -0.38, { c: [1, 1, 1], cell: BILL[s], glow: on ? 0.95 : 0.6 }); }
  else b.box(2.4, 2, 2.4, -edge * w * 0.35, top + 1, -3.4, wall(0.8), 'lrtfk');
  // Hanging signs stacked down one edge, turned to the traffic
  const X = edge * (w - 0.16); for (let y = g + 0.25, k = 0; y + 2.3 < top + 0.6 && k < 3; y += 2.5, k++) { if (r() < 0.22) continue; const i = (h.i * 3 + k * 5 + Math.floor(r() * 2)) % 6, q: Look = { c: [1, 1, 1], cell: HANG[i], glow: on ? (i === 1 ? 0.7 : 1.2) : 0.5 }, z0 = 0.55, z1 = 1.35;
    n.quad([X + 0.09, y, z1], [X + 0.09, y, z0], [X + 0.09, y + 2.3, z0], [X + 0.09, y + 2.3, z1], q); n.quad([X - 0.09, y, z0], [X - 0.09, y, z1], [X - 0.09, y + 2.3, z1], [X - 0.09, y + 2.3, z0], q); b.box(0.18, 2.34, 0.05, X, y + 1.15, z1 + 0.02, DARK, 'lrtfb'); b.box(0.06, 0.06, z0, X, y + 2, z0 / 2, DARK, 'lrt'); }
  // The outside stair: posts, landings, flights zigzagging between them with their treads and hand rails
  if (stair) { const x0 = edge > 0 ? -w + 0.1 : w - 2.2, x1 = x0 + 2.1, iron: Look = { c: hex(0x5a6a70), glow: on ? 0.34 : undefined };
    for (const x of [x0, x1]) b.box(0.08, top - g, 0.08, x, (top + g) / 2, 0.98, iron, 'lrf');
    for (let f = 0; f < up; f++) { const y = g + f * fl, [a, c] = f % 2 ? [x1 - 0.35, x0 + 0.35] : [x0 + 0.35, x1 - 0.35]; b.box(2.1, 0.1, 1, x0 + 1.05, y, 0.5, iron, 'tfb');
      for (let i = 1; i < 6; i++) b.box(0.28, 0.05, 0.85, a + ((c - a) * i) / 6, y + (fl * i) / 6, 0.55, STEEL, 'tf');
      const lo = Math.min(a, c), hi = Math.max(a, c), yl = a < c ? y : y + fl, yr = a < c ? y + fl : y; for (const [off, t] of [[-0.1, 0.16], [0.85, 0.05]]) b.quad([lo, yl + off, 0.99], [hi, yr + off, 0.99], [hi, yr + off + t, 0.99], [lo, yl + off + t, 0.99], iron);
      if (on) F(x0 + 0.6, x1 - 0.6, y + fl - 0.28, y + fl - 0.22, 0.06, { c: [0.8, 1, 0.94], glow: 2.2 }); } }
  // The street floor: a counter open to the pavement, or a shutter
  const shut = r() < 0.08, a = -w + 0.3, c = w - 0.3, y1 = KERB + 2.6, j = (h.i * 7 + Math.floor(r() * 3)) % 16, Z = shut ? -0.1 : -1.2, tile: Look = { c: mul(paint, 0.5), cell: CONCRETE };
  F(-w, a, KERB, g, 0, tile); F(c, w, KERB, g, 0, tile); F(a, c, y1, g, 0, tile); b.box(2 * w, 0.2, 0.3, 0, g, 0.15, { c: TRIM }, 'tfb');
  const inner: Look = { c: WOOD, glow: on && !shut ? 0.55 : 0.25 }; b.quad([a, KERB, 0], [a, KERB, Z], [a, y1, Z], [a, y1, 0], inner); b.quad([c, KERB, Z], [c, KERB, 0], [c, y1, 0], [c, y1, Z], inner); b.quad([a, y1, Z], [c, y1, Z], [c, y1, 0], [a, y1, 0], inner);
  b.box(c - a + 0.5, 0.82, 0.16, 0, y1 + 0.52, 0.12, DARK, 'lrtb'); N(a - 0.2, c + 0.2, y1 + 0.16, y1 + 0.9, 0.21, { c: [1, 1, 1], cell: BOARDS[j], glow: on ? (j === 4 || j === 8 || j === 14 ? 0.7 : 1.15) * (shut ? 0.25 : 1) : 0.5 });
  if (shut) F(a, c, KERB, y1, Z, { c: [1, 1, 1], cell: SHUTTER });
  else { N(a, c, KERB + 0.8, y1, Z, { c: [1, 0.96, 0.9], cell: COUNTER[h.i % 3], glow: on ? 1.1 : 0.65 });
    // The counter itself, its worn top and the goods on it
    F(a, c, KERB, KERB + 0.95, -0.14, { c: mul(WOOD, 0.8), glow: on ? 0.5 : 0.3 }); for (let x = a + 0.4; x < c; x += 0.5) F(x - 0.02, x + 0.02, KERB + 0.1, KERB + 0.85, -0.12, DARK); b.box(c - a, 0.07, 0.44, 0, KERB + 0.98, -0.2, { c: hex(0xc89a5a), glow: on ? 0.7 : 0.4 }, 'tf');
    for (let x = a + 0.5; x < c - 0.3; x += 0.85) b.box(0.34, 0.16, 0.24, x, KERB + 1.09, -0.16, { c: hex([0xd8a040, 0xe8e4d8, 0x8a2a18][Math.floor(r() * 3)]), glow: on ? 0.75 : 0.45 }, 'lrtf');
    const cloth: Look = { c: NOREN[(h.i * 2 + Math.floor(r() * 2)) % NOREN.length], glow: on ? 0.55 : 0.4, sway: 0.05, hang: 'v' }, m = Math.max(3, Math.round((c - a) / 0.75)), V = (c - a) / m; for (let i = 0; i < m; i++) { const x = a + i * V; N(x + 0.03, x + V - 0.03, y1 - 0.56, y1, 0.04, cloth); F(x + V / 2 - 0.09, x + V / 2 + 0.09, y1 - 0.4, y1 - 0.22, 0.05, { c: [0.95, 0.92, 0.82], glow: on ? 0.7 : 0.5, sway: 0.03 }); }
    for (let x = a + 0.35, i = 0; x < c; x += Math.max(1.3, (c - a - 0.7) / 3), i++) lantern(b, x, y1 - 0.06, 0.45, h.i % 3 === 2 && i % 2 ? WHITE_LANTERN : RED);
    if (on) b.extra.push({ p: b.point(0, KERB + 1.8, 1.1), i: 5, c: [1, 0.68, 0.36] }); }
  // A menu board lit from inside, standing by the door
  if (r() < 0.5) { const x = -edge * (w - 0.75); b.box(1.06, 0.62, 0.12, x, KERB + 0.72, 0.5, DARK, 'lrtfk'); N(x - 0.5, x + 0.5, KERB + 0.45, KERB + 0.99, 0.565, { c: [1, 0.97, 0.9], cell: MENU, glow: on ? 0.95 : 0.6 }); for (const q of [-0.4, 0.4]) b.box(0.06, 0.45, 0.06, x + q, KERB + 0.22, 0.5, DARK, 'lrf'); }
  // Now and then a giant over the shop
  if (h.i % 6 === 1 && h.w > 6) { const kind = ((h.i / 6) | 0) % giants.length, x = -edge * Math.max(0, w - 2.2);
    n.extra = on ? [{ p: n.point(x, g + 0.2, 3), i: 13, c: [1, 0.82, 0.6] }, { p: n.point(x + 2.5, g + 3.6, 2.4), i: 6, c: [0.8, 0.9, 1] }] : [];
    const u = n.part(x, g + 0.25, 0.1); giants[kind](n); u(); n.extra = []; }
  b.extra.length = 0;
};

/** The lookout tower: four splayed lattice legs, a glazed deck, a waisted shaft and a lit crown, about 40 m; a paved plaza before it. */
const lot: City['lot'] = (b, l, _n, glow) => {
  const on = hr.lamp > 0, half = l.len / 2, Z = -8, iron: Look = { c: hex(0x9aa6b4), glow: on ? 0.5 : undefined }, dim: Look = { c: hex(0x5a6674), glow: on ? 0.4 : undefined };
  for (let i = 0; i < 12; i++) for (let j = 0; j < 8; j++) { const x = -half + (i * half) / 6, q = l.set - (j * (l.set + 26)) / 8, p = (l.set + 26) / 8; b.quad([x, KERB, q], [x + half / 6, KERB, q], [x + half / 6, KERB, q - p], [x, KERB, q - p], { c: mul(hex(0x8a847c), ((i + j) % 2 ? 1 : 0.8) * (0.93 + ((i * 7 + j * 3) % 5) * 0.035)), soft: true, gloss: 0.3 }); }
  const P = (sx: number, sz: number, y: number): RGB => { const d = 3.6 + 7 * Math.max(0, 1 - y / 17) ** 2; return [sx * d, y, Z + sz * d]; }, C = [[-1, 1], [1, 1], [1, -1], [-1, -1]] as const, ys = [0, 3.5, 7, 10.5, 14, 17];
  for (let q = 0; q < 4; q++) { const [ax, az] = C[q], [cx, cz] = C[(q + 1) % 4]; b.tube(ys.map(y => P(ax, az, y)), [0.55, 0.48, 0.42, 0.36, 0.34, 0.34], 6, iron); b.box(2, 0.7, 2, P(ax, az, 0)[0], 0.5, P(ax, az, 0)[2], { c: hex(0x6a6258), cell: CONCRETE }, 'lrtfk');
    for (let i = 1; i < ys.length - 1; i++) { b.tube([P(ax, az, ys[i]), P(cx, cz, ys[i + 1])], 0.09, 4, dim); b.tube([P(cx, cz, ys[i]), P(ax, az, ys[i + 1])], 0.09, 4, dim); b.tube([P(ax, az, ys[i + 1]), P(cx, cz, ys[i + 1])], 0.14, 4, iron); }
    b.tube([P(ax, az, 0), [(ax + cx) * 2.6, 6.2, Z + (az + cz) * 2.6], P(cx, cz, 0)], 0.18, 5, iron); }
  const deck = (y: number, R: number, h: number, warm: RGB): void => { b.lathe([[R - 1, y - 0.8], [R, y], [R + 0.3, y + 0.2]], 8, iron, 0, 0, Z); b.lathe([[R, y + 0.2], [R, y + h]], 8, { c: mul(warm, 0.8), glow: on ? 0.42 : 0.4 }, 0, 0, Z); b.lathe([[R + 0.08, y + h * 0.42], [R + 0.08, y + h * 0.52]], 8, iron, 0, 0, Z); for (let i = 0; i < 16; i++) { const a = (i / 16) * Math.PI * 2; b.box(0.14, h, 0.18, Math.cos(a) * R * (i % 2 ? 0.93 : 1.02), y + h / 2, Z + Math.sin(a) * R * (i % 2 ? 0.93 : 1.02), iron, 'lrfk'); } b.lathe([[R + 0.4, y + h], [R + 0.4, y + h + 0.35], [R - 1.2, y + h + 1.1]], 8, iron, 0, 0, Z); if (on) b.lathe([[R + 0.46, y + h + 0.06], [R + 0.46, y + h + 0.24]], 8, { c: [0.15, 0.9, 1], glow: 1.5 }, 0, 0, Z); };
  deck(17, 6, 2.6, [1, 0.85, 0.6]);
  const S = (sx: number, sz: number, y: number): RGB => { const d = 1.5 + 2 * ((y - 26) / 9) ** 2; return [sx * d, y, Z + sz * d]; };
  for (let q = 0; q < 4; q++) { const [ax, az] = C[q], [cx, cz] = C[(q + 1) % 4], h = [20, 23, 26, 29, 32]; b.tube(h.map(y => S(ax, az, y)), 0.24, 5, iron); for (let i = 0; i < 4; i++) { b.tube([S(ax, az, h[i]), S(cx, cz, h[i + 1])], 0.07, 4, dim); b.tube([S(ax, az, h[i + 1]), S(cx, cz, h[i + 1])], 0.09, 4, iron); } }
  deck(31.5, 4.4, 2.4, [1, 0.62, 0.3]); b.lathe([[1.6, 34.9], [1.2, 37], [1.7, 37.4], [1.3, 38.6], [0, 39.4]], 8, { c: [1, 0.3, 0.2], glow: on ? 1.3 : 0.5 }, 0, 0, Z); b.tube([[0, 39, Z], [0, 46, Z]], [0.18, 0.06], 5, iron);
  if (on) { glow.push({ p: b.point(0, 46, Z), c: [3, 0.3, 0.2], size: 2.4, fx: [2, 0] }, { p: b.point(0, 19, Z + 6.5), c: [0.16, 0.12, 0.07], size: 9 }, { p: b.point(0, 33, Z + 4.8), c: [0.14, 0.09, 0.05], size: 7 }); for (const [sx, sz] of C) glow.push({ p: b.point(sx * 10, 1.4, Z + sz * 10 + 1.4), c: [1.6, 1.2, 0.7], size: 3 }); }
  for (const x of [-half + 3, -half * 0.45, half * 0.45, half - 3]) { b.lathe([[0.16, 0], [0.08, 0.5], [0.06, 3.6]], 6, DARK, x, KERB, l.set - 3); lantern(b, x, KERB + 4.3, l.set - 3, RED, 1.3); if (on) glow.push({ p: b.point(x, KERB + 3.9, l.set - 3), c: [1.8, 0.6, 0.3], size: 2.2 }); }
  // Strings of paper lanterns from the posts up to the tower's legs, and clipped beds between them
  for (const [x, sx] of [[-half + 3, -1], [-half * 0.45, -1], [half * 0.45, 1], [half - 3, 1]]) { const A: RGB = [x, KERB + 4.5, l.set - 3], C = P(sx, 1, 9.5), n = 9, at = (t: number): RGB => [A[0] + (C[0] - A[0]) * t, A[1] + (C[1] - A[1]) * t - 1.6 * Math.sin(Math.PI * t), A[2] + (C[2] - A[2]) * t];
    b.tube(Array.from({ length: 7 }, (_, i) => at(i / 6)), 0.02, 3, DARK); for (let i = 1; i < n; i++) { const p = at(i / n), warm = i % 3 ? [1, 0.36, 0.2] as RGB : [1, 0.82, 0.55] as RGB; b.lathe([[0.07, -0.42], [0.17, -0.32], [0.17, -0.1], [0.07, 0]], 5, { c: warm, glow: on ? 1.7 : 0.4 }, ...p); if (on) glow.push({ p: b.point(p[0], p[1] - 0.2, p[2]), c: mul(warm, 1.1), size: 1.1 }); } }
  for (const [x, z, w] of [[-half * 0.72, 17, 7], [half * 0.72, 17, 7], [-half * 0.3, 21, 5], [half * 0.3, 21, 5]]) { b.box(w, 0.5, 2, x, KERB + 0.25, z, { c: hex(0x6a645a), cell: CONCRETE }, 'lrtf'); b.box(w - 0.4, 0.55, 1.5, x, KERB + 0.75, z, { c: hex(0x2c4a2a), cell: LEAF[0], glow: on ? 0.12 : undefined }, 'lrtf'); for (const e of [-1, 1]) b.box(w * 0.4, 0.08, 0.5, x + e * w * 0.24, KERB + 0.5, z + 1.3, { c: hex(0x9a6a3c), glow: on ? 0.15 : undefined }, 'lrtf'); }
  for (const [x, z, turn] of [[-half + 4.5, 6, 0.5], [half - 4.5, 6, -0.5], [-half + 5, 12.5, 0.9], [half - 5, 12.5, -0.9], [-half + 8, -1, 0.3], [half - 8, -1, -0.3]]) { const u = b.part(x, KERB, z, turn); b.box(3, 0.9, 1.4, 0, 0.55, 0, { c: hex(0x8a2028) }, 'lrtf'); b.box(3, 1.2, 0.08, 0, 1.75, -0.65, { c: [1, 0.66, 0.34], glow: on ? 0.8 : 0.3 }, 'f'); for (const e of [-1.45, 1.45]) b.box(0.08, 2.6, 0.08, e, 1.3, 0.6, DARK, 'lrf'); b.box(3.4, 0.14, 1.9, 0, 2.65, 0, { c: hex(0xb8281c) }, 'lrtfb'); front(b)(-1.4, 1.4, 2.72, 3.42, 0.95, { c: [1, 1, 1], cell: CART, glow: on ? 1.1 : 0.5 }); u(); }
};

/** The canal: near quay face, a far bank 38 m off packed with tall buildings under lit pictures, two footbridges, tour boats, a skyline behind. */
const shore = (lay: Layout, glow: Glow[]): Shore => {
  const on = hr.lamp > 0, bridge = new Bag(lay), mosque = new Bag(lay), shore = new Bag(lay), shine: Shine[] = [], r = seeded(91), edge = H + lay.walk, X = -(edge + 38);
  // The first straight runs towards -z at x = 0, so the far bank is laid out in world coordinates and simply runs on where the road turns away
  bridge.origin(0, -38);
  const F = (z0: number, z1: number, y0: number, y1: number, x: number, k: Look): void => bridge.quad([x, y0, z0], [x, y0, z1], [x, y1, z1], [x, y1, z0], k); // faces +x; z0, the larger, is its left edge
  for (let z = 440, i = 0; z > -520; i++) { const w = 8 + r() * 8, z0 = z, z1 = z - w + 0.3, m = (z0 + z1) / 2, high = 11 + r() * 17 + (r() < 0.12 ? 9 : 0), paint = WALLS[Math.floor(r() * WALLS.length)], x = X - r() * 1.2, k: Look = { c: mul(paint, 0.55), glow: on ? 0.14 + r() * 0.12 : undefined }; z -= w;
    F(z0, z1, KERB, high, x, k); bridge.quad([x - 9, KERB, z0], [x, KERB, z0], [x, high, z0], [x - 9, high, z0], k); bridge.quad([x, KERB, z1], [x - 9, KERB, z1], [x - 9, high, z1], [x, high, z1], k); bridge.box(0.4, 0.4, w - 0.3, x + 0.1, high + 0.1, m, { c: TRIM, glow: on ? 0.14 : undefined }, 'rtb'); if (r() < 0.5) bridge.box(3, 2.2, 3.4, x - 3, high + 1.1, m + r() * 2 - 1, { c: mul(paint, 0.45), glow: on ? 0.14 : undefined }, 'rtfk');
    // Boards cover the block from edge to edge, each taller than wide, their heights and feet all different: one wall of light, as on Dotonbori
    const count = w > 10 ? 2 : 1, bw = (w - 0.45) / count, ads = Array.from({ length: count }, (_, j) => { const bh = Math.min(bw * (1.3 + r() * 0.6), high - 5), by = 4.2 + r() * Math.max(0, Math.min(3, high - bh - 4.4)); return { bh, by, pick: (i * 3 + j * 7 + Math.floor(r() * 2)) % 10, zz: z0 - bw * (j + 0.5) - 0.07 }; });
    const low = Math.max(...ads.map(a => a.by)), roof = Math.min(...ads.map(a => a.by + a.bh));
    for (let y = 4.4; y < high - 2; y += 3) { if (y + 1.8 > low && y < roof) continue; /* behind the boards */ const lit = on && r() < 0.5; F(z0 - 0.5, z1 + 0.5, y, y + 1.7, x + 0.05, lit ? { c: r() < 0.6 ? [1, 0.82, 0.55] : [0.7, 0.88, 1], cell: PANE[0], glow: 0.35 + r() * 0.45 } : { c: hex(0x1c2634), glow: on ? 0.3 : undefined, gloss: 0.9 }); for (let q = z0 - 3; q > z1 + 1.5; q -= 3.6) F(q + 0.09, q - 0.09, y, y + 1.7, x + 0.09, k); }
    for (const [j, a] of ads.entries()) { bridge.box(0.25, a.bh + 0.16, bw - 0.06, x + 0.25, a.by + a.bh / 2, a.zz, DARK, 'rt'); F(a.zz + bw / 2 - 0.09, a.zz - bw / 2 + 0.09, a.by, a.by + a.bh, x + 0.4, { c: [1, 1, 1], cell: BILL[a.pick], glow: on ? 1.15 : 0.8 });
      if (on && !j) { const col = BILL_C[a.pick]; glow.push({ p: new THREE.Vector3(x + 1.2, a.by + a.bh / 2, a.zz), c: mul(col, 0.32), size: a.bh * 1.3 }); shine.push({ p: new THREE.Vector3(x + 0.6, 3 + a.bh * 0.5, a.zz), c: mul(col, 1.15), k: 3.2 }); } }
    // The street floor over there: a lit row under an awning, a board, lanterns
    F(z0 - 0.4, z1 + 0.4, KERB + 0.2, 2.8, x + 0.08, { c: [1, 0.86, 0.66], cell: COUNTER[i % 3], glow: on ? 0.95 : 0.6 }); bridge.box(1.1, 0.14, w - 0.8, x + 0.55, 3, m, { c: NOREN[i % NOREN.length], glow: on ? 0.3 : undefined }, 'rtbfk');
    const word = BOARDS[(i * 3) % 16], half = Math.min(3.6, w / 2 - 0.5); F(m + half, m - half, 3.15, 4.05, x + 0.3, { c: [1, 1, 1], cell: word, glow: on ? 0.95 : 0.6 });
    if (on) { for (let q = z0 - 1; q > z1 + 0.8; q -= 2.2) glow.push({ p: new THREE.Vector3(x + 1.2, 2.6, q), c: [2.2, 0.8, 0.35], size: 0.8 }); if (i % 2) shine.push({ p: new THREE.Vector3(x + 3, 2.4, m), c: [0.75, 0.4, 0.18], k: 1.8 }); } }
  // Their promenade and quay wall, railed
  const Q = X + 3.6, stone: Look = { c: hex(0x4a463e), glow: on ? 0.16 : undefined };
  for (let z = 440; z > -520; z -= 12) { bridge.quad([X - 1.2, KERB, z], [Q, KERB, z], [Q, KERB, z - 12], [X - 1.2, KERB, z - 12], { ...stone, glow: on ? 0.22 : undefined }); F(z, z - 12, -2.2, KERB, Q, stone); bridge.box(0.08, 0.08, 12, Q - 0.1, KERB + 1, z - 6, { c: TRIM, glow: on ? 0.3 : undefined }, 'rtb'); for (let q = 0; q < 12; q += 3) bridge.box(0.08, 1, 0.08, Q - 0.1, KERB + 0.5, z - q, DARK, 'rfk'); }
  // Footbridges: an arched deck on two piers, lamps along both rails
  for (const s of [215, 395]) { const n = 16, at = (i: number, ds: number): RGB => { const f = i / n, p = lay.t.at(s + ds, -(edge + 0.2)), y = KERB + 2.3 * Math.sin(Math.PI * f); return [p.x + (Q - p.x) * f, y, p.z]; }; mosque.origin(s, -20);
    for (let i = 0; i < n; i++) { const a = at(i, 0), c = at(i + 1, 0), deck: Look = { c: hex(0x8a5a3a), cell: CONCRETE, glow: on ? 0.3 : undefined }, W = 1.7, P = (p: RGB, dz: number, dy = 0): RGB => [p[0], p[1] + dy, p[2] + dz];
      mosque.quad(P(a, W), P(a, -W), P(c, -W), P(c, W), deck); for (const e of [-1, 1]) { const A = e > 0 ? c : a, C = e > 0 ? a : c, skin: Look = { c: hex(0xb8281c), glow: on ? 0.55 : undefined };
        mosque.quad(P(A, e * W, -0.45), P(C, e * W, -0.45), P(C, e * W, 0.12), P(A, e * W, 0.12), skin); mosque.quad(P(A, e * W, 0.95), P(C, e * W, 0.95), P(C, e * W, 1.07), P(A, e * W, 1.07), skin); mosque.box(0.1, 1, 0.1, a[0], a[1] + 0.5, a[2] + e * W, skin, 'lrfk');
        if (on) mosque.quad(P(A, e * (W + 0.02), -0.3), P(C, e * (W + 0.02), -0.3), P(C, e * (W + 0.02), -0.2), P(A, e * (W + 0.02), -0.2), { c: [1, 0.75, 0.35], glow: 2.4 });
        if (on && i % 3 === 1) { mosque.box(0.12, 0.3, 0.12, a[0], a[1] + 1.25, a[2] + e * W, { c: [1, 0.8, 0.45], glow: 3 }, 'lrtfk'); glow.push({ p: new THREE.Vector3(a[0], a[1] + 1.35, a[2] + e * W), c: [1.8, 1.1, 0.5], size: 1.3 }); } } }
    for (const f of [0.28, 0.72]) { const p = at(f * n, 0); mosque.box(1, p[1] + 1.8, 2.6, p[0], (p[1] - 2.6) / 2, p[2], stone, 'lrfk'); }
    if (on) for (let i = 2; i < n; i += 3) shine.push({ p: new THREE.Vector3(at(i, 0)[0], 3, at(i, 0)[2]), c: [0.7, 0.3, 0.12], k: 1.6 }); }
  // The near quay: a face of dressed stone with a timber rubbing strip
  for (let s = 0; s < lay.sea; s += 8) { const a = lay.t.at(s, -(edge + 0.45)), c = lay.t.at(s + 8, -(edge + 0.45)); shore.origin(s, -edge); for (const [y0, y1, k] of [[-2.2, -0.4, stone], [-0.4, -0.15, { c: hex(0x4a3422) }], [-0.15, KERB, stone]] as const) shore.quad([c.x, y0, c.z], [a.x, y0, a.z], [a.x, y1, a.z], [c.x, y1, c.z], k); }
  // Flat yellow tour boats with lamps under their awnings, two of them under way
  const boat = (b: Bag, x: number, z: number, way?: THREE.Vector3): void => { b.origin(0, x); const u = b.part(x, -1.7, z), hull: Look = { c: hex(0xf0b414), glow: on ? 0.42 : undefined, gloss: 0.5 }, W = 1.6, L = 5;
    b.box(2 * W, 0.7, 2 * L, 0, 0.45, 0, hull, 'lr'); for (const e of [-1, 1]) { b.tri([e * W, 0.1, e * L], [0, 0.1, e * (L + 1.6)], [0, 0.95, e * (L + 1.6)], hull); b.tri([e * W, 0.1, e * L], [0, 0.95, e * (L + 1.6)], [e * W, 0.8, e * L], hull); b.tri([0, 0.1, e * (L + 1.6)], [-e * W, 0.1, e * L], [-e * W, 0.8, e * L], hull); b.tri([0, 0.1, e * (L + 1.6)], [-e * W, 0.8, e * L], [0, 0.95, e * (L + 1.6)], hull); b.tri([-e * W, 0.8, e * L], [e * W, 0.8, e * L], [0, 0.95, e * (L + 1.6)], { c: hex(0x8a6238), glow: on ? 0.3 : undefined }); }
    b.quad([-W, 0.55, L], [W, 0.55, L], [W, 0.55, -L], [-W, 0.55, -L], { c: hex(0x8a6238), glow: on ? 0.3 : undefined }); for (let q = -L + 1.4; q < L - 1.6; q += 0.9) b.box(2.4, 0.3, 0.3, 0, 0.95, q, { c: hex(0x2a5a8a), glow: on ? 0.3 : undefined }, 'lrtfk');
    b.box(2 * W + 0.04, 0.12, 2 * L, 0, 0.82, 0, { c: hex(0xb8281c), glow: on ? 0.5 : undefined }, 'lr'); for (const q of [-L + 0.3, 0, L - 0.3]) for (const e of [-1, 1]) b.box(0.07, 1.5, 0.07, e * (W - 0.1), 1.55, q, DARK, 'lrfk'); b.box(2 * W, 0.1, 2 * L - 0.4, 0, 2.35, 0, { c: hex(0xf4f0e0), glow: on ? 0.4 : undefined }, 'lrtb');
    for (let q = -L + 0.5; q <= L - 0.4; q += 1.5) for (const e of [-1, 1]) { b.box(0.2, 0.26, 0.2, e * (W - 0.05), 2.12, q, { c: [1, 0.72, 0.38], glow: on ? 2.4 : 0.5 }, 'lrtfkb'); if (on) glow.push({ p: new THREE.Vector3(x + e * W, 0.42, z + q), c: [1.6, 0.9, 0.4], size: 0.6, mv: way ? [0, 0, way.z, -FERRY] : undefined }); }
    u(); };
  for (const [x, z] of [[X + 8, 250], [X + 8.5, 60], [-(edge + 9), -150], [X + 9, -300]] as const) { boat(bridge, x, z); if (on) shine.push({ p: new THREE.Vector3(x, 2.4, z), c: [0.8, 0.55, 0.15], k: 2.2 }); }
  const ferries = [[-(edge + 14), 170, 80], [-(edge + 25), -60, -110]].map(([x, z, reach]) => { const b = new Bag(lay), way = new THREE.Vector3(0, 0, reach); boat(b, x, z, way); return { b, at: new THREE.Vector3(), way }; });
  // The town behind: two ranks of dark blocks a few hundred metres off, a few windows lit
  const far = { p: [] as number[], c: [] as number[] }, col = new THREE.Color(), q = seeded(92);
  for (const [x, high, tone] of [[-340, 55, 0], [-210, 34, 1]] as const) { col.setHex(hr.time === 'night' ? [0x141828, 0x0d101c][tone] : hr.time === 'sunset' ? [0x6a4450, 0x432e3c][tone] : [0x8a9cb0, 0x64748a][tone]);
    for (let z = 700; z > -900;) { const w = 14 + q() * 30, h = 12 + q() ** 2 * high, X0 = x - q() * 40; for (const [y, zz] of [[-2, z], [-2, z - w], [h, z - w], [-2, z], [h, z - w], [h, z]]) { far.p.push(X0, y, zz); far.c.push(col.r, col.g, col.b); } if (on) for (let i = 0; i < 3; i++) glow.push({ p: new THREE.Vector3(X0 + 1, 3 + q() * (h - 4), z - q() * w), c: q() < 0.7 ? [1.5, 0.9, 0.45] : [0.7, 1, 1.6], size: 1.8 }); z -= w * (0.8 + q() * 0.5); } }
  const mesh = new THREE.Mesh(new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(far.p, 3)).setAttribute('color', new THREE.Float32BufferAttribute(far.c, 3)), new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, fog: false }));
  return { bridge, mosque, shore, shine, far: mesh, ferries };
};
export const osaka: City = { house, signs, lot, shore, slow: '徐行' };
