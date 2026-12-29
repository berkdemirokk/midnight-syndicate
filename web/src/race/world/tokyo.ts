/** Tokyo: narrow buildings of many tenants with a lit sign for every floor, a crossing under giant screens, a railway over the road, and a
 *  lattice tower above the roofs. Every sign is an ordinary word for a trade (noodles, chemist, karaoke), nobody's name. */
import type { Glow } from './dress';
import type { House } from './houses';
import { CONCRETE, PANE, ROOM, SHUTTER } from './atlas';
import { aerial, plates } from './detail';
import { H, KERB, canvas, hex, mul, seeded, type Bag, type Cell, type Look, type RGB } from './kit';
import { hr } from './hour';

const cell = (x: number, y: number, w: number, h: number): Cell => [(x + 2) / 2048, 1 - (y + h - 2) / 1024, (x + w - 2) / 2048, 1 - (y + 2) / 1024];
/** Word, ground, letters. Hanging signs read downwards. */
const TALL: [string, string, string][] = [['居酒屋', '#c01818', '#fff6e0'], ['ラーメン', '#f6c81e', '#b0101a'], ['カラオケ', '#1a2be0', '#ffffff'], ['薬局', '#0a8a3c', '#ffffff'], ['焼肉', '#14100e', '#ff4a30'], ['喫茶室', '#f2ead8', '#5a2c14'],
  ['ホテル', '#5a1a8a', '#ffd0ff'], ['寿司', '#f4f4f0', '#142a5a'], ['麻雀', '#0c6a5a', '#ffe27a'], ['占いの館', '#e0207a', '#ffffff'], ['質屋', '#ffffff', '#d01020'], ['酒場', '#0c1c4a', '#7fe6ff'], ['ゲーム', '#e8380a', '#fff36a'], ['古本', '#2a6ad0', '#ffffff']];
const WIDE: [string, string, string][] = [['ラーメン', '#c8141c', '#fff4d8'], ['くすり', '#ffffff', '#d8102a'], ['居酒屋', '#1a120e', '#ffb648'], ['お好み焼き', '#f6b81a', '#5a100c'], ['コーヒー', '#3a2014', '#ffe6c0'], ['カラオケ', '#e01a78', '#ffffff'], ['時計・めがね', '#f0f4f8', '#1a3a9a'], ['うどん・そば', '#142c5e', '#ffffff'],
  ['花屋', '#eaf6e4', '#1c7a3c'], ['電器', '#ffe21e', '#d0141c'], ['定食', '#f8f0e0', '#a01818'], ['美容室', '#101014', '#ff8ad8'], ['英会話', '#1a9ad8', '#ffffff'], ['焼鳥', '#a80e14', '#ffe08a'], ['文房具', '#1c6a4a', '#ffffff'], ['銭湯', '#2050c0', '#e8f4ff']];
const HANG = TALL.map((_, i) => cell(i * 64, 0, 64, 256)), BOARD = WIDE.map((_, i) => cell((i % 4) * 256, 256 + (i >> 2) * 64, 256, 64)), VEND = [cell(896, 0, 64, 128), cell(896, 128, 64, 128)], LANTERN = cell(960, 0, 64, 128);
const SCREEN = [cell(1024, 0, 256, 192), cell(1280, 0, 256, 192), cell(1024, 320, 256, 192), cell(1280, 320, 256, 192)];
const FONT = '"Hiragino Sans","Hiragino Kaku Gothic ProN","Yu Gothic","Meiryo","Noto Sans JP",sans-serif';
/** A pale sign needs less light than a dark one with bright letters. */
const burn = ([, bg]: [string, string, string]): number => { const n = parseInt(bg.slice(1), 16), l = ((n >> 16) * 0.3 + ((n >> 8) & 255) * 0.59 + (n & 255) * 0.11) / 255; return l > 0.6 ? 0.62 : l > 0.25 ? 1.05 : 1.45; };

/** Three rooms in place of Istanbul's tailors and booksellers: a late shop under cold tubes, a noodle counter in warm wood, an office or a bar upstairs. */
const rooms = (c: CanvasRenderingContext2D): void => {
  const r = seeded(63), at = (x: number, y: number, w: number, h: number, back: string, floor: string, draw: () => void): void => { c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); c.fillStyle = back; c.fillRect(x, y, w, h); c.fillStyle = floor; c.fillRect(x, y + h * 0.82, w, h * 0.18); draw();
    // drawn hard, then softened and shaded: dim towards the floor and into the corners, or the room is a poster
    const small = canvas(w / 2, h / 2, o => o.drawImage(c.canvas, x, y, w, h, 0, 0, w / 2, h / 2)); c.globalAlpha = 0.6; c.drawImage(small, x, y, w, h); c.globalAlpha = 1;
    const v = c.createLinearGradient(0, y, 0, y + h); v.addColorStop(0, '#0a0c1200'); v.addColorStop(0.45, '#0a0c1230'); v.addColorStop(1, '#0a0c12a8'); c.fillStyle = v; c.fillRect(x, y, w, h); for (const e of [0, 1]) { const q = c.createLinearGradient(e ? x + w : x, 0, e ? x + w * 0.8 : x + w * 0.2, 0); q.addColorStop(0, '#0a0c12b0'); q.addColorStop(1, '#0a0c1200'); c.fillStyle = q; c.fillRect(x, y, w, h); } c.restore(); }, box = (col: string, x: number, y: number, w: number, h: number): void => { c.fillStyle = col; c.fillRect(x, y, w, h); };
  const PACK = ['#d8302a', '#f2c428', '#2a6ad8', '#2a9a4a', '#f4f4f0', '#e87a1a', '#8a3aa0', '#f0a0b8', '#3a2a20'], person = (x: number, y: number, k: number, col: string): void => { c.fillStyle = col; c.beginPath(); c.ellipse(x, y, 15 * k, 21 * k, 0, Math.PI, 0); c.fill(); c.fillRect(x - 15 * k, y, 30 * k, 22 * k); c.fillStyle = '#1a1210'; c.beginPath(); c.arc(x, y - 29 * k, 9.5 * k, 0, 7); c.fill(); };
  at(1536, 0, 512, 208, '#dfe9ec', '#b9c2c4', () => { for (let k = 0; k < 4; k++) box('#ffffff', 1546 + k * 128, 6, 108, 8); // tubes in the ceiling
    for (let k = 0; k < 7; k++) { box('#7fc4d8', 1542 + k * 40, 34, 36, 134); for (let j = 0; j < 5; j++) for (let q = 0; q < 5; q++) box(PACK[Math.floor(r() * 9)], 1545 + k * 40 + q * 6.4, 40 + j * 25, 5, 17); } // cooled drinks along the back
    for (const [x, w] of [[1836, 96], [1946, 94]]) { box('#8a9498', x, 62, w, 118); for (let j = 0; j < 4; j++) { box('#f4f8f8', x + 2, 66 + j * 28, w - 4, 25); for (let q = 0; q < w - 10; q += 9) box(PACK[Math.floor(r() * 9)], x + 4 + q, 70 + j * 28 + r() * 5, 8, 19 - r() * 4); } }
    person(1880, 178, 1, '#2a3a5a'); });
  at(1536, 208, 512, 208, '#a8703c', '#4a2c18', () => { for (let k = 0; k < 9; k++) { box('#f6ecd0', 1546 + k * 56, 226, 20, 62); c.fillStyle = '#8a1410'; for (let j = 0; j < 4; j++) c.fillRect(1551 + k * 56, 231 + j * 14, 10, 8); } // the menu on paper strips
    box('#5a3418', 1536, 296, 512, 8); for (let k = 0; k < 26; k++) box(['#2a4a3a', '#6a3a1a', '#d8d0b8', '#1a2a4a'][k % 4], 1540 + k * 19.6, 268 + (k % 3) * 4, 9, 28 - (k % 3) * 4); person(1690, 330, 0.95, '#f2f2ee'); person(1900, 330, 0.95, '#f2f2ee');
    box('#c88a48', 1536, 340, 512, 12); box('#6a3c1c', 1536, 352, 512, 44); for (const [x, col] of [[1590, '#23304a'], [1650, '#5a2420'], [1770, '#2a2a30'], [1836, '#3a4a38'], [1980, '#4a3a5a']] as const) person(x, 368, 1, col); for (let k = 0; k < 5; k++) { const x = 1584 + k * 104, g = c.createRadialGradient(x, 252, 2, x, 252, 60); g.addColorStop(0, '#fff0c0ff'); g.addColorStop(1, '#ffc87000'); c.fillStyle = g; c.fillRect(x - 60, 208, 120, 120); } });
  at(0, 512, 448, 256, '#c9d2d6', '#6a7076', () => { for (let k = 0; k < 4; k++) box('#ffffff', 10 + k * 112, 522, 92, 9); box('#a9b4ba', 0, 540, 448, 6); for (let k = 0; k < 5; k++) { const x = 8 + k * 90; if (k % 2) { box('#8a949a', x, 580, 70, 142); for (let j = 0; j < 5; j++) box(['#d8dcdc', '#5a7a9a', '#c8b890'][(j + k) % 3], x + 4, 585 + j * 27, 62, 21); } else { box('#f4f6f4', x + 4, 566, 66, 46); box('#c83a3a', x + 10, 574, 34, 4); box('#3a6ac8', x + 10, 584, 46, 4); person(x + 36, 690, 1.2, ['#2a2e3a', '#e8e8ea', '#4a5a72'][k >> 1]); } box('#5c4a3a', x - 4, 712, 84, 8); } });
};

/** Draws the city's signs over the Turkish ones in the dressing atlas. */
export const tokyoSigns = (c: CanvasRenderingContext2D): void => {
  plates(c, 'jp');
  c.save(); c.textAlign = 'center'; c.textBaseline = 'middle';
  TALL.forEach(([t, bg, fg], i) => { const x = i * 64, n = [...t], h = Math.min(56, 236 / n.length); c.fillStyle = bg; c.fillRect(x, 0, 64, 256); c.strokeStyle = fg; c.lineWidth = 2; c.strokeRect(x + 4, 4, 56, 248); c.fillStyle = fg; c.font = `800 ${h * 0.86}px ${FONT}`; n.forEach((l, k) => { const y = 129 + (k - (n.length - 1) / 2) * h; if (l === 'ー') { c.save(); c.translate(x + 32, y); c.rotate(Math.PI / 2); c.fillText(l, 0, 0); c.restore(); } else c.fillText(l, x + 32, y); }); });
  WIDE.forEach(([t, bg, fg], i) => { const x = (i % 4) * 256, y = 256 + (i >> 2) * 64; c.fillStyle = bg; c.fillRect(x, y, 256, 64); c.fillStyle = fg; c.fillRect(x, y + 56, 256, 4); c.font = `800 42px ${FONT}`; c.fillText(t, x + 128, y + 31, 236); });
  // Two drinks machines: rows of cans behind a lit window, buttons, a slot; a red paper lantern
  ['#c8202a', '#e8ecf0'].forEach((col, i) => { const x = 896, y = i * 128; c.fillStyle = col; c.fillRect(x, y, 64, 128); c.fillStyle = '#f4fbff'; c.fillRect(x + 5, y + 7, 54, 66); for (let r = 0; r < 3; r++) for (let k = 0; k < 7; k++) { c.fillStyle = ['#d02a2a', '#2a62c8', '#2c8a48', '#e8a818', '#3a2418', '#f0f0f0', '#7a2a90'][(k * 3 + r * 2 + i) % 7]; c.fillRect(x + 8 + k * 7, y + 10 + r * 21, 5, 13); c.fillStyle = '#e02020'; c.fillRect(x + 8 + k * 7, y + 26 + r * 21, 5, 2); } c.fillStyle = '#16181c'; c.fillRect(x + 8, y + 104, 48, 14); c.fillRect(x + 42, y + 80, 12, 14); });
  { const g = c.createLinearGradient(960, 0, 1024, 0); g.addColorStop(0, '#7a0a0a'); g.addColorStop(0.5, '#ff4a2a'); g.addColorStop(1, '#7a0a0a'); c.fillStyle = g; c.fillRect(960, 0, 64, 128); c.strokeStyle = '#5a060640'; c.lineWidth = 2; for (let y = 8; y < 128; y += 9) { c.beginPath(); c.moveTo(960, y); c.lineTo(1024, y); c.stroke(); } c.fillStyle = '#14100e'; c.fillRect(960, 0, 64, 9); c.fillRect(960, 119, 64, 9); c.font = `800 38px ${FONT}`; c.fillText('酒', 992, 44); c.fillText('場', 992, 86); }
  // Four moving-picture walls, stills of them: this game's own name, a bowl of noodles, a wave under a red sun, a car at speed
  const at = (i: number): [number, number] => [[1024, 0], [1280, 0], [1024, 320], [1280, 320]][i] as [number, number], frame = (i: number, a: string, b: string, draw: (x: number, y: number) => void): void => { const [x, y] = at(i); c.save(); c.beginPath(); c.rect(x, y, 256, 192); c.clip(); const g = c.createLinearGradient(x, y, x + 256, y + 192); g.addColorStop(0, a); g.addColorStop(1, b); c.fillStyle = g; c.fillRect(x, y, 256, 192); draw(x, y); c.restore(); };
  frame(0, '#ff1a6a', '#3a0aa8', (x, y) => { c.fillStyle = '#ffffff20'; for (let k = 0; k < 7; k++) { c.beginPath(); c.moveTo(x + k * 50 - 60, y + 192); c.lineTo(x + k * 50 - 30, y + 192); c.lineTo(x + k * 50 + 60, y); c.lineTo(x + k * 50 + 30, y); c.fill(); } c.fillStyle = '#fff'; c.font = 'italic 800 62px "Saira Condensed","Arial Narrow",sans-serif'; c.fillText('STREET', x + 128, y + 68, 230); c.fillText('EMPIRE', x + 128, y + 128, 230); });
  frame(1, '#ffb01a', '#e0380a', (x, y) => { c.fillStyle = '#fff4d8'; c.beginPath(); c.arc(x + 128, y + 96, 74, 0, Math.PI); c.fill(); c.fillStyle = '#8a1410'; c.fillRect(x + 54, y + 104, 148, 10); c.fillStyle = '#c8701a'; c.beginPath(); c.ellipse(x + 128, y + 96, 74, 17, 0, 0, 7); c.fill(); c.strokeStyle = '#ffe89a'; c.lineWidth = 4; for (let k = 0; k < 6; k++) { c.beginPath(); c.ellipse(x + 104 + k * 9, y + 96, 26, 8, 0, 0, 7); c.stroke(); } c.fillStyle = '#fff'; c.beginPath(); c.ellipse(x + 92, y + 92, 15, 9, 0, 0, 7); c.fill(); c.fillStyle = '#ff9a1a'; c.beginPath(); c.arc(x + 92, y + 92, 5, 0, 7); c.fill(); c.font = `800 40px ${FONT}`; c.fillStyle = '#fff'; c.fillText('ラーメン', x + 128, y + 42, 220); });
  frame(2, '#08204a', '#0aa0c8', (x, y) => { c.fillStyle = '#ff3a2a'; c.beginPath(); c.arc(x + 184, y + 62, 38, 0, 7); c.fill(); for (let k = 0; k < 4; k++) { c.fillStyle = ['#e8f6ff', '#5ac0e8', '#1a70b8', '#0c3a78'][k]; c.beginPath(); c.moveTo(x, y + 192); for (let q = 0; q <= 256; q += 8) c.lineTo(x + q, y + 100 + k * 20 + Math.sin(q / 26 + k * 1.3) * (16 - k * 2)); c.lineTo(x + 256, y + 192); c.fill(); } });
  frame(3, '#101418', '#26409a', (x, y) => { c.strokeStyle = '#38e8ff'; for (let k = 0; k < 16; k++) { c.lineWidth = 1 + (k % 3); c.beginPath(); c.moveTo(x + ((k * 53) % 90), y + 20 + k * 10); c.lineTo(x + 120 + ((k * 71) % 130), y + 20 + k * 10); c.stroke(); } c.fillStyle = '#ff2a3a'; c.beginPath(); c.moveTo(x + 34, y + 132); c.quadraticCurveTo(x + 40, y + 106, x + 86, y + 100); c.quadraticCurveTo(x + 124, y + 70, x + 170, y + 92); c.quadraticCurveTo(x + 220, y + 100, x + 226, y + 132); c.fill(); c.fillStyle = '#0a0c10'; for (const q of [78, 184]) { c.beginPath(); c.arc(x + q, y + 132, 18, 0, 7); c.fill(); } c.fillStyle = '#bfe8ff'; c.beginPath(); c.moveTo(x + 98, y + 100); c.quadraticCurveTo(x + 126, y + 80, x + 160, y + 96); c.fill(); });
  rooms(c);
  // The street cart sells octopus dumplings here
  c.fillStyle = '#5a2c10'; c.fillRect(1280, 768, 128, 128); for (let y = 0; y < 6; y++) for (let x = 0; x < 6; x++) { c.fillStyle = '#c87a2c'; c.beginPath(); c.arc(1291 + x * 21, 779 + y * 21, 9, 0, 7); c.fill(); c.fillStyle = '#5a200c'; c.fillRect(1284 + x * 21, 775 + y * 21, 13, 3); c.fillStyle = '#5a9a3a'; c.fillRect(1288 + x * 21, 780 + y * 21, 3, 3); }
  c.fillStyle = '#a5161c'; c.fillRect(1280, 896, 256, 64); c.fillStyle = '#ffe9b0'; c.font = `800 40px ${FONT}`; c.fillText('たこ焼き', 1408, 929, 230);
  // The board on the pavement: today's dishes in chalk
  c.fillStyle = '#1a1c1a'; c.fillRect(1408, 256, 128, 64); c.strokeStyle = '#8a6a40'; c.lineWidth = 5; c.strokeRect(1410, 258, 124, 60); c.fillStyle = '#f0ead8'; c.font = `700 17px ${FONT}`; c.fillText('本日の定食', 1472, 275, 108); c.font = `600 12px ${FONT}`; c.fillText('焼魚 ・ 天ぷら', 1472, 294, 108); c.fillText('みそ汁つき', 1472, 309, 108);
  c.restore();
};

const TILE = [0xb8b2a6, 0x8f9298, 0x6a5a50, 0xd4cec0, 0x4a4e56, 0xa08a74, 0x7c868c, 0xc0b8b0].map(hex), DARK = hex(0x16181c), STEEL = hex(0x8a9096);
/** Tube colours, linear. */
const NEON: RGB[] = [[1, 0.06, 0.32], [0.05, 0.75, 1], [1, 0.32, 0.03], [0.45, 0.12, 1], [0.1, 1, 0.45], [1, 0.75, 0.2]];
const lit = (): boolean => hr.lamp > 0;

/** One building. b: walls, thinned out far off; n: whatever carries letters or burns, kept whole at every distance and in the wet road's mirror. */
export const tenants = (b: Bag, n: Bag, h: House): void => {
  const r = seeded(31 + h.i * 97); r(); const w = h.w / 2 - 0.04, D = 10.8, g = KERB + 3.7, fl = 2.95 + r() * 0.35, floors = Math.max(3, h.floors + Math.floor(r() * 2)), top = g + floors * fl, style = Math.floor(r() * 4), tile = TILE[(h.i * 3 + Math.floor(r() * 3)) % TILE.length], tube = NEON[Math.floor(r() * NEON.length)], on = lit();
  for (const q of [b, n]) q.stand(h.x, h.z, h.turn, h.s, h.d);
  // The signs' own colour lies on the wall round them and fades upwards; the plain part is the street's light
  const wash = (f: number): Look => { const k = 0.3 * Math.exp(-f * 0.22) + 0.07; return { c: [tile[0] * (0.7 + tube[0] * 0.6), tile[1] * (0.7 + tube[1] * 0.6), tile[2] * (0.75 + tube[2] * 0.6)], cell: CONCRETE, glow: k }; };
  const F = (q: Bag, x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => q.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k);
  // Which edge the column of signs hangs from; an open stair takes the other
  const e = r() < 0.5 ? -1 : 1, stair = style === 2 && h.w > 6.5, x0 = -w + (stair && e > 0 ? 2.1 : 0), x1 = w - (stair && e < 0 ? 2.1 : 0);
  for (let f = 0; f < floors; f++) { const y = g + f * fl, W = wash(f); F(b, x0, x1, y, y + fl, 0, W);
    const wy0 = y + (style === 0 ? 0.25 : 0.85), wy1 = y + fl - 0.35, a = x0 + 0.3, c = x1 - 0.3, open = r();
    if (style === 1) { // small windows in tile, one by one
      const k = Math.max(2, Math.round((c - a) / 1.6)); for (let i = 0; i < k; i++) { const m = a + ((i + 0.5) * (c - a)) / k, s = on && r() < 0.55; F(b, m - 0.58, m + 0.58, wy0 - 0.07, wy1 + 0.07, 0.02, { c: DARK, glow: 0.12 }); F(b, m - 0.5, m + 0.5, wy0, wy1, 0.035, s ? { c: r() < 0.5 ? [0.95, 0.98, 1] : [1, 0.82, 0.58], cell: PANE[0], glow: 0.45 + r() * 0.6 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.2, gloss: 0.9 }); if (r() < 0.25) b.box(0.72, 0.5, 0.3, m, y + 0.32, 0.17, { c: hex(0xc4c6c4), glow: 0.16 }, 'lrtf'); } }
    else { // a band of glass across the floor: the tenant's room behind it, blinds, or dark
      F(b, a - 0.06, c + 0.06, wy0 - 0.06, wy1 + 0.06, 0.02, { c: DARK, glow: 0.1 }); const room = ROOM[Math.floor(r() * 3)], tint: RGB = open < 0.3 ? [1, 0.98, 1] : open < 0.6 ? [1, 0.84, 0.6] : [0.6 + tube[0] * 0.6, 0.5 + tube[1] * 0.6, 0.6 + tube[2] * 0.6];
      const bright = on && open < 0.75, glow = 0.35 + (bright ? r() : 0) * 0.45, k = Math.max(2, Math.round((c - a) / 1.5)), W = (c - a) / k, v = seeded(7 + h.i * 53 + f * 11), du = (room[2] - room[0]) / k;
      for (let i = 0; i < k; i++) { const x = a + i * W, on1 = bright && v() < 0.85, q = on1 ? n : b;
        F(q, x, x + W, wy0, wy1, 0.035, on1 ? { c: tint, cell: [room[0] + i * du, room[1] + (room[3] - room[1]) * 0.3, room[0] + (i + 1) * du, room[3]], glow: glow * (0.75 + v() * 0.5) } : { c: mul(hex(0x1a2638), 0.7 + v() * 0.6), glow: 0.35, gloss: 0.95 });
        if (v() < 0.45) F(q, x + 0.05, x + W - 0.05, wy1 - (wy1 - wy0) * (0.2 + v() * 0.55), wy1, 0.042, { c: on1 ? mul(tint, 0.9) : mul([0.75, 0.72, 0.64], 0.5 + v() * 0.5), cell: SHUTTER, glow: on1 ? glow * 0.6 : 0.16 });
        if (i) F(b, x - 0.035, x + 0.035, wy0, wy1, 0.05, { c: STEEL, glow: 0.12 }); }
      F(b, a, c, wy1 - 0.38, wy1 - 0.33, 0.052, { c: STEEL, glow: 0.12 }); }
    b.box(x1 - x0, 0.14, 0.16, (x0 + x1) / 2, y, 0.07, { ...W, glow: W.glow! * 1.3 }, 'tfb'); }
  // The stair: a landing and a flight for each floor in a steel frame, cold tube light over every landing
  if (stair) { const s0 = e > 0 ? -w : w - 2, s1 = s0 + 2, steel: Look = { c: STEEL, glow: 0.2 }; F(b, s0, s1, g, top, -2.2, { c: hex(0x9aa4a0), glow: 0.22 }); for (const x of [s0 + 0.05, s1 - 0.05]) b.box(0.1, top - KERB, 0.1, x, (top + KERB) / 2, -0.05, steel, 'lrf');
    for (let f = 0; f < floors; f++) { const y = g + f * fl; b.box(2, 0.12, 2.2, s0 + 1, y, -1.1, steel, 'tfb'); b.quad([s0 + 0.1, y + 0.05, -0.35], [s1 - 0.1, y + fl * 0.9, -0.35], [s1 - 0.1, y + fl * 0.9 + 0.3, -0.35], [s0 + 0.1, y + 0.35, -0.35], { c: hex(0x5a6066), glow: 0.3 }); b.box(1.9, 0.05, 0.05, s0 + 1, y + 1, -0.04, steel, 'f'); if (on) F(n, s0 + 0.5, s1 - 0.5, y + fl - 0.32, y + fl - 0.24, -0.3, { c: [0.8, 1, 0.94], glow: 2.6 }); } }
  // Sides, roof, and what stands on it: a tank on legs, a lift house, a billboard on a frame
  const flank: Look = { c: mul(tile, 0.8), cell: CONCRETE, glow: 0.08 }; b.quad([w, KERB, 0], [w, KERB, -D], [w, top + 0.6, -D], [w, top + 0.6, 0], flank); b.quad([-w, KERB, -D], [-w, KERB, 0], [-w, top + 0.6, 0], [-w, top + 0.6, -D], flank);
  // nobody leaves a whole flank bare here: a duct up the wall, small windows, an iron stair platform at every floor
  for (const e of [-1, 1]) { const x = e * (w + 0.03); b.box(0.3, top - KERB - 0.6, 0.5, e * (w + 0.15), (top + KERB) / 2, -1.3, { c: hex(0x8a9096), glow: 0.14 }, 'lrfk');
    for (let y = g + 0.6, f = 0; y < top - 1.4; y += 3.1, f++) { for (const z of [-3.1, -7.4]) { const lit = on && (f * 7 + h.i + Math.round(-z)) % 3 === 0; b.quad([x, y, z + e * 0.55], [x, y, z - e * 0.55], [x, y + 1.2, z - e * 0.55], [x, y + 1.2, z + e * 0.55], lit ? { c: [0.9, 0.95, 1], cell: PANE[0], glow: 0.7 } : { c: [1, 1, 1], cell: PANE[1], glow: 0.16, gloss: 0.9 }); }
      b.box(0.7, 0.07, 2.2, e * (w + 0.35), y - 0.25, -5.2, { c: STEEL, glow: 0.14 }, 'lrtbfk'); b.box(0.05, 0.05, 2.2, e * (w + 0.68), y + 0.75, -5.2, { c: STEEL, glow: 0.2 }, 'lrtfk'); b.quad([e * (w + 0.5), y - 0.25, -4.2], [e * (w + 0.5), y + 2.85, -6.2], [e * (w + 0.5), y + 3.05, -6.2], [e * (w + 0.5), y - 0.05, -4.2], { c: STEEL, glow: 0.14 }); } }
  F(b, x0, x1, top, top + 0.6, 0.02, wash(floors)); b.quad([-w, top + 0.1, 0], [w, top + 0.1, 0], [w, top + 0.1, -D], [-w, top + 0.1, -D], { c: hex(0x24262a) });
  const crown = r(); if (crown < 0.3) { b.lathe([[0.95, 0.9], [1, 2.6], [0, 2.95]], 7, { c: hex(0x8a9098), glow: 0.08 }, w * 0.3, top, -3.2); for (const q of [-0.6, 0.6]) b.box(0.1, 1.2, 0.1, w * 0.3 + q, top + 0.5, -2.7, { c: DARK }, 'lrf'); }
  else if (crown < 0.6) { const bw = w * 1.7, bh = bw * 0.52, s = SCREEN[(h.i + 1) % 4]; b.box(bw + 0.3, bh + 0.3, 0.3, 0, top + 1.1 + bh / 2, -0.7, { c: DARK, glow: 0.2 }, 'lrtf'); for (const x of [-bw * 0.4, 0, bw * 0.4]) b.box(0.12, 1.3, 0.12, x, top + 0.6, -0.7, { c: STEEL, glow: 0.15 }, 'lrf'); F(n, -bw / 2, bw / 2, top + 1.1, top + 1.1 + bh, -0.53, { c: [1, 1, 1], cell: s, glow: on ? 0.95 : 0.6 }); }
  else b.box(2.6, 2.2, 2.4, -w * 0.3, top + 1.1, -3, { ...flank, glow: 0.1 }, 'lrtf');
  { const v = seeded(3 + h.i * 19); for (let i = 0; i < 3; i++) if (v() < 0.55) aerial(b, (v() - 0.5) * 1.8 * w, top + 0.6, -0.3 - v() * 2, v); }
  // A tube of light round the roof line or down the edge of the front
  if (on && r() < 0.4) { const k: Look = { c: tube, glow: 3.2 }; n.box(x1 - x0, 0.07, 0.07, (x0 + x1) / 2, top + 0.45, 0.1, k, 'fb'); if (r() < 0.6) n.box(0.07, top - g, 0.07, e > 0 ? x0 + 0.1 : x1 - 0.1, (top + g) / 2, 0.1, k, 'lrf'); }
  // The column of signs, one to a floor or one tall one, standing out from the wall so it faces the traffic
  const X = e * (w - 0.12), z0 = 0.25, z1 = 1.45, blade = (y0: number, y1: number, c: Cell, k: number): void => { const q: Look = { c: [1, 1, 1], cell: c, glow: k }; n.quad([X + 0.11, y0, z1], [X + 0.11, y0, z0], [X + 0.11, y1, z0], [X + 0.11, y1, z1], q); n.quad([X - 0.11, y0, z0], [X - 0.11, y0, z1], [X - 0.11, y1, z1], [X - 0.11, y1, z0], q); b.quad([X - 0.11, y0, z1], [X + 0.11, y0, z1], [X + 0.11, y1, z1], [X - 0.11, y1, z1], { c: DARK, glow: 0.3 }); };
  const say = on ? 1 : 0.5; if (r() < 0.45) { const i = Math.floor(r() * TALL.length), len = Math.min(4.8, (floors - 1) * fl); blade(g + 0.5, g + 0.5 + len, HANG[i], burn(TALL[i]) * say); if (floors * fl > len + 5) { const j = (i + 5) % TALL.length; blade(g + 0.8 + len, g + 0.8 + len * 2 > top ? top : g + 0.8 + len * 2, HANG[j], burn(TALL[j]) * say); } }
  else for (let f = 0; f < floors; f++) { if (r() < 0.12) continue; const i = Math.floor(r() * WIDE.length), y = g + f * fl + 0.2; blade(y, y + 0.62, BOARD[i], burn(WIDE[i]) * say); const j = Math.floor(r() * WIDE.length); blade(y + 0.72, y + 1.34, BOARD[j], burn(WIDE[j]) * say); const k = Math.floor(r() * WIDE.length); if (r() < 0.7) blade(y + 1.44, y + 2.06, BOARD[k], burn(WIDE[k]) * say); }
  // Street floor: one or two open, bright shops under their boards, lanterns, a drinks machine at the corner
  const units = h.w > 8.6 ? 2 : 1, U = (2 * w) / units, base: Look = { c: mul(tile, 0.55), cell: CONCRETE, glow: 0.22 }; F(b, -w, w, KERB + 2.65, g, 0, base); for (let k = 0; k <= units; k++) F(b, Math.max(-w, -w + k * U - 0.25), Math.min(w, -w + k * U + 0.25), KERB, KERB + 2.65, 0, base);
  for (let k = 0; k < units; k++) { const a = -w + k * U + 0.25, c = a + U - 0.5, m = (a + c) / 2, i = (h.i * 5 + k * 7 + Math.floor(r() * 3)) % WIDE.length, y1 = KERB + 2.65, shut = r() < 0.07;
    const warm = r() < 0.5; const Z = shut ? 0.02 : -1.1, wall: Look = { c: warm ? hex(0x9a6a3a) : hex(0xa8b4ba), glow: 0.42 }; if (!shut) { n.quad([a, KERB, 0], [a, KERB, Z], [a, y1, Z], [a, y1, 0], wall); n.quad([c, KERB, Z], [c, KERB, 0], [c, y1, 0], [c, y1, Z], wall); n.quad([a, KERB + 0.05, 0], [c, KERB + 0.05, 0], [c, KERB + 0.05, Z], [a, KERB + 0.05, Z], { ...wall, glow: 0.3 }); n.quad([a, y1, Z], [c, y1, Z], [c, y1, 0], [a, y1, 0], { ...wall, glow: 0.8 }); }
    F(n, a, c, KERB + 0.05, y1, Z, shut ? { c: STEEL, glow: 0.3 } : { c: warm ? [1.1, 0.95, 0.8] : [0.96, 1.02, 1.1], cell: ROOM[warm ? 1 : r() < 0.8 ? 0 : 2], glow: on ? (warm ? 1.25 : 0.95) : 0.6 });
    for (let q = 1; q < 4; q++) F(b, a + (q * (c - a)) / 4 - 0.03, a + (q * (c - a)) / 4 + 0.03, KERB, y1, 0.04, { c: DARK });
    b.box(c - a + 0.3, 0.86, 0.3, m, y1 + 0.5, 0.15, { c: DARK, glow: 0.25 }, 'lrtb'); F(n, a - 0.12, c + 0.12, y1 + 0.1, y1 + 0.9, 0.31, { c: [1, 1, 1], cell: BOARD[i], glow: burn(WIDE[i]) * (shut ? 0.2 : say) });
    if (!shut && warm) { // a short split curtain over the door, paper lanterns either side
      for (let q = 0; q < 4; q++) b.quad([m - 0.95 + q * 0.48, y1 - 0.62, 0.3], [m - 0.51 + q * 0.48, y1 - 0.62, 0.3], [m - 0.51 + q * 0.48, y1, 0.22], [m - 0.95 + q * 0.48, y1, 0.22], { c: hex([0x1c2c5a, 0x8a1a1c, 0x2a4a3a][h.i % 3]), glow: 0.5, sway: 0.05, hang: 'v' });
      for (const x of [a + 0.3, c - 0.3]) n.lathe([[0.1, 0], [0.24, 0.14], [0.26, 0.42], [0.1, 0.62]], 6, { c: [1, 1, 1], cell: LANTERN, glow: 1.5 * say }, x, y1 - 0.72, 0.55); }
    if (on && !shut) b.extra.push({ p: b.point(m, KERB + 1.5, 1.2), i: 3, c: warm ? [1, 0.7, 0.42] : [0.85, 0.95, 1] }); }
  if (r() < 0.3) { b.home = n.home = undefined; /* it stands on the pavement, not on the level house */ const x = -e * (w - 0.6), v = VEND[h.i % 2]; b.box(1, 1.83, 0.68, x, KERB + 0.92, 0.4, { c: h.i % 2 ? hex(0xd8dcdf) : hex(0xa01a20), gloss: 0.3 }, 'lrt'); F(n, x - 0.5, x + 0.5, KERB, KERB + 1.83, 0.745, { c: [1, 1, 1], cell: v, glow: on ? 0.55 : 0.6 }); }
  b.extra.length = 0;
};

/** The crossing: a paved corner in front of three towers that carry the giant screens. Origin at the towers' feet, +z to the street, set metres away. */
export const screens = (b: Bag, half: number, set: number, glow: Glow[], r: () => number): void => {
  const on = lit(), F = (x0: number, x1: number, y0: number, y1: number, z: number, k: Look): void => b.quad([x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z], k);
  for (let i = 0; i < 12; i++) for (let j = 0; j < 5; j++) { const x0 = -half + (i * half) / 6, z0 = set - (j * set) / 5; b.quad([x0, KERB, z0], [x0 + half / 6, KERB, z0], [x0 + half / 6, KERB, z0 - set / 5], [x0, KERB, z0 - set / 5], { c: mul(hex(0x8a8a8c), (i + j) % 2 ? 1 : 0.82), cell: CONCRETE, soft: true, gloss: 0.35 }); }
  /** A tower: glass floors behind, a lit base of shops, its screen, a frame of light round it. */
  const tower = (x: number, w: number, ht: number, z: number, s: number, tube: RGB, sy: number, sh: number): void => {
    const body: Look = { c: hex(0x2a2e36), cell: CONCRETE, glow: 0.2 }; b.box(w, ht, 12, x, ht / 2, z - 6, body, 'lrtf');
    for (let y = 6; y < ht - 1.5; y += 3.1) { if (y + 2 > sy && y < sy + sh) continue; const k = r(); F(x - w / 2 + 0.4, x + w / 2 - 0.4, y, y + 1.9, z + 0.03, on && k < 0.8 ? { c: k < 0.4 ? [1, 0.9, 0.72] : [0.75, 0.9, 1], cell: ROOM[Math.floor(r() * 3)], glow: 0.35 + r() * 0.4 } : { c: hex(0x18202c), glow: 0.3, gloss: 0.95 }); for (let q = -w / 2 + 1.6; q < w / 2 - 0.5; q += 1.6) F(x + q - 0.05, x + q + 0.05, y, y + 1.9, z + 0.05, { c: DARK }); }
    const sw = w - 1.4; b.box(sw + 0.5, sh + 0.5, 0.5, x, sy + sh / 2, z + 0.25, { c: DARK, glow: 0.2 }, 'lrtbf'); F(x - sw / 2, x + sw / 2, sy, sy + sh, z + 0.52, { c: [1, 1, 1], cell: SCREEN[s], glow: on ? 1.35 : 0.9 });
    if (on) { const k: Look = { c: tube, glow: 3 }; for (const [bw, bh, bx, by] of [[sw + 0.6, 0.12, x, sy - 0.3], [sw + 0.6, 0.12, x, sy + sh + 0.3], [0.12, sh + 0.6, x - sw / 2 - 0.3, sy + sh / 2], [0.12, sh + 0.6, x + sw / 2 + 0.3, sy + sh / 2]] as const) b.box(bw, bh, 0.12, bx, by, z + 0.55, k, 'lrtbf'); glow.push({ p: b.point(x, sy + sh / 2, z + 1), c: mul(tube, 0.5) as RGB, size: sh * 1.3 }); }
    const n = Math.max(2, Math.round(w / 4.5)); for (let i = 0; i < n; i++) { const a = x - w / 2 + (i * w) / n + 0.2, c = a + w / n - 0.4, j = Math.floor(r() * WIDE.length); F(a, c, KERB + 0.1, KERB + 3.2, z + 0.04, { c: [1, 0.98, 0.95], cell: ROOM[i % 2], glow: on ? 1 : 0.6 }); F(a, c, KERB + 3.5, KERB + 4.6, z + 0.3, { c: [1, 1, 1], cell: BOARD[j], glow: burn(WIDE[j]) * (on ? 1 : 0.5) }); b.box(c - a, 1.2, 0.28, (a + c) / 2, KERB + 4.05, z + 0.15, { c: DARK }, 'lrtb'); } };
  tower(-half + 9.5, 18, 31, 1.5, 3, NEON[1], 11, 12.5); tower(0.5, 20, 42, -2, 0, NEON[0], 13, 14); tower(half - 8.5, 17, 27, 1.5, 1, NEON[2], 9.5, 11.7);
  // The tall ones carry a hanging sign down the corner, turned to the street
  for (const [x, z, i] of [[-half + 18.8, 1.7, 2], [half - 17.2, 1.7, 11]] as const) for (const [p, q] of [[0.14, 1], [-0.14, -1]] as const) { const a: RGB = [x + p, 9, z + (q > 0 ? 2.4 : 0.2)], c: RGB = [x + p, 9, z + (q > 0 ? 0.2 : 2.4)]; b.quad(a, c, [c[0], 18.4, c[2]], [a[0], 18.4, a[2]], { c: [1, 1, 1], cell: HANG[i], glow: burn(TALL[i]) }); }
  for (const x of [-18, -6, 6, 18]) { b.lathe([[0.16, 0], [0.09, 0.4], [0.07, 6.2]], 6, { c: STEEL, gloss: 0.5 }, x, KERB, set - 5); b.box(1.5, 0.1, 0.36, x, KERB + 6.25, set - 5, { c: [0.95, 0.98, 1], glow: 3.4 }, 'lrfb'); glow.push({ p: b.point(x, KERB + 6.2, set - 5), c: [1.2, 1.4, 1.7], size: 2.6 }); }
};

/** Half of the railway bridge over the road (the other side draws the other half): plate girders on steel legs, a lit train standing on it. Origin at the back of the pavement. */
export const railway = (b: Bag, side: number, walk: number, glow: Glow[]): void => {
  const mid = H + walk, back = -58, y = 6.3, len = mid - back, zc = (mid + back) / 2, on = lit(), paint: Look = { c: hex(0x3a6a5c), glow: 0.16 }, dark: Look = { c: hex(0x202624), glow: 0.14 };
  b.box(8.6, 0.4, len, 0, y, zc, dark, 'lrtb'); for (const x of [-4.3, 4.3]) { b.box(0.35, 1.9, len, x, y + 0.55, zc, paint, 'lrtb'); for (let z = back + 1; z < mid; z += 2.2) b.box(0.55, 1.8, 0.14, x, y + 0.55, z, { ...paint, glow: 0.24 }, 'lrfk'); }
  for (const z of [-0.4, -14, -30, -46]) for (const x of [-3.6, 3.6]) { b.box(0.7, y, 0.7, x, y / 2, z, { ...paint, glow: 0.2 }, 'lrfk'); if (z > -1) b.box(0.9, 1.3, 0.9, x, 0.65, z, { c: hex(0xc89a1c), glow: 0.35 }, 'lrtfk'); }
  // Tube lights under the deck, a warning band with the clearance over the lanes
  if (on) for (const z of [3, 9]) { b.box(5.5, 0.07, 0.14, 0, y - 0.24, z, { c: [0.85, 1, 0.96], glow: 0.8 }, 'lrfkb'); }
  for (const e of [-1, 1]) for (let z = walk + 0.4; z < mid - 0.2; z += 0.9) { const k: Look = { c: Math.round(z / 0.9) % 2 ? hex(0xe0b01c) : hex(0x18181a), glow: 0.55 }, x = e * 4.5; if (e > 0) b.quad([x, y - 0.38, z + 0.9], [x, y - 0.38, z], [x, y + 0.06, z], [x, y + 0.06, z + 0.9], k); else b.quad([x, y - 0.38, z], [x, y - 0.38, z + 0.9], [x, y + 0.06, z + 0.9], [x, y + 0.06, z], k); }
  // The train: steel cars with a coloured band, windows lit white, doors between them
  const car = 19, tint = hex(0x5ab832); for (let z1 = mid - (side > 0 ? 0 : 0.25); z1 > back + 4; z1 -= car) { const z0 = Math.max(back, z1 - car + 0.5), L = z1 - z0, m = (z0 + z1) / 2, Y = y + 1.1; b.box(2.9, 2.9, L, 0, Y + 1.6, m, { c: hex(0xb8bec2), glow: 0.3, gloss: 0.6 }, 'lrtfk'); b.box(2.2, 0.35, L - 1, 0, Y + 3.2, m, { c: hex(0x70767a), glow: 0.2 }, 'lrt'); b.box(2.94, 0.3, L, 0, Y + 0.75, m, { c: tint, glow: 0.7 }, 'lr');
    for (let z = z0 + 0.6; z + 1.7 < z1; z += 2.25) for (const e of [-1, 1]) { const x = e * 1.48, k: Look = { c: [0.95, 1, 1], cell: PANE[on ? 0 : 1], glow: on ? 1.5 : 0.3 }, g: Look = { ...k, cell: undefined, glow: on ? 0.62 : 0.2 }; if (e > 0) b.quad([x, Y + 1.25, z + 1.7], [x, Y + 1.25, z], [x, Y + 2.35, z], [x, Y + 2.35, z + 1.7], g); else b.quad([x, Y + 1.25, z], [x, Y + 1.25, z + 1.7], [x, Y + 2.35, z + 1.7], [x, Y + 2.35, z], g); } }
};

/** The city's tower of red and white lattice on the horizon, floodlit, two decks and a mast with warning lights. Drawn from everywhere. */
export const beacon = (b: Bag, x: number, z: number, glow: Glow[]): void => {
  b.origin(0, 0); const on = lit(), T = 168, R = (y: number): number => 1.6 + 30 * (1 - y / T) ** 2.4, S = 12, col = (i: number, k = 1): Look => ({ c: Math.floor(i / 2) % 3 === 2 ? hex(0xfff0e0) : hex(0xff5a1c), glow: (on ? 4.5 : 0.5) * k });
  const P = (q: number, y: number): RGB => { const a = Math.PI / 4 + (q * Math.PI) / 2, d = R(y) * Math.SQRT2; return [x + Math.cos(a) * d, y, z + Math.sin(a) * d]; };
  for (let i = 0; i < S; i++) { const y0 = T * (i / S) ** 0.9, y1 = T * ((i + 1) / S) ** 0.9, t = Math.max(0.6, 1.9 * (1 - y0 / T)); for (let q = 0; q < 4; q++) { b.tube([P(q, y0), P(q, y1)], t, 4, col(i)); b.tube([P(q, y0), P(q + 1, y1)], t * 0.5, 3, col(i, 0.7)); b.tube([P(q + 1, y0), P(q, y1)], t * 0.5, 3, col(i, 0.7)); b.tube([P(q, y1), P(q + 1, y1)], t * 0.55, 3, col(i, 0.85)); } }
  for (const [y, w, h] of [[74, 21, 7], [128, 10, 5]] as const) { b.box(w, h, w, x, y, z, { c: hex(0xf4f0ea), glow: on ? 0.55 : 0.4 }, 'lrtbfk'); b.box(w + 0.3, h * 0.4, w + 0.3, x, y + h * 0.1, z, { c: [0.75, 0.92, 1], glow: on ? 2 : 0.4 }, 'lrfk'); }
  b.tube([[x, T, z], [x, T + 34, z]], [1, 0.3], 4, col(0)); if (on) for (const y of [T + 34, 131, 78]) glow.push({ p: b.point(x, y, z), c: [3, 0.25, 0.12], size: 9, fx: [2.2, 0] });
};
