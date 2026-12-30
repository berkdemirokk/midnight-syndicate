/** A photo of the car: the 3D picture only (the buttons are not in it), with the game's name in a corner, handed to the iOS share sheet.
 *  The picture is read straight after a frame is drawn, so the renderer keeps no extra copy of its pixels (preserveDrawingBuffer stays off). */
let want: ((c: HTMLCanvasElement) => void) | undefined;
/** Called by the frame loop right after it draws; passes the canvas on once when a photo is waiting. */
let each: ((c: HTMLCanvasElement) => void) | undefined;
export const afterDraw = (c: HTMLCanvasElement): void => { const w = want; want = undefined; w?.(c); try { each?.(c); } catch (e) { console.error("clip frame", e); each = undefined; } };
/** A video being made (src/clip.ts) sees every frame; undefined stops it. */
export const everyDraw = (f?: (c: HTMLCanvasElement) => void): void => { each = f; };
/** The game's name and a line under it, low on the left, as on the photos. */
export const mark = (g: CanvasRenderingContext2D, W: number, H: number, line: string): void => {
  const u = H / 100, fade = g.createLinearGradient(0, H * 0.72, 0, H); fade.addColorStop(0, '#0000'); fade.addColorStop(1, '#000a'); g.fillStyle = fade; g.fillRect(0, H * 0.72, W, H * 0.28);
  g.fillStyle = '#f3ede2'; g.textBaseline = 'alphabetic'; g.font = `italic 700 ${Math.round(6 * u)}px Georgia, serif`; g.fillText('STREET EMPIRE', 4 * u, H - 7 * u);
  g.font = `600 ${Math.round(3 * u)}px system-ui, sans-serif`; g.fillStyle = '#f3ede2cc'; g.fillText(line, 4 * u, H - 3 * u);
};
/** The next frame as a JPEG with the name in a corner; at most 1920 wide. */
export const snap = (line: string): Promise<Blob | null> => new Promise(done => {
  const late = setTimeout(() => { want = undefined; done(null); }, 2000); // no frame drawn (paused, in the background): no photo
  want = src => { clearTimeout(late);
    const k = Math.min(1, 1920 / src.width), W = Math.round(src.width * k), H = Math.round(src.height * k), out = document.createElement('canvas'); out.width = W; out.height = H;
    const g = out.getContext('2d'); if (!g) return done(null);
    g.drawImage(src, 0, 0, W, H); mark(g, W, H, line);
    out.toBlob(b => done(b), 'image/jpeg', 0.9);
  };
});
type Shell = { postMessage(m: { n: 'share' | 'video'; d: string; t?: string }): void };
export const shell = (): Shell | undefined => (globalThis as { webkit?: { messageHandlers?: { se?: Shell } } }).webkit?.messageHandlers?.se;
export const base64 = (b: Blob): Promise<string> => new Promise(done => { const r = new FileReader(); r.onload = () => done(String(r.result).split(',')[1] ?? ''); r.readAsDataURL(b); });
/** Takes the photo and shares it: the app's share sheet on the phone, the browser's where it has one, else a download. */
export const sharePhoto = async (line: string, name = 'street-empire'): Promise<boolean> => {
  const b = await snap(line); if (!b) return false;
  const app = shell(); if (app) { app.postMessage({ n: 'share', d: await base64(b) }); return true; }
  const file = new File([b], `${name}.jpg`, { type: 'image/jpeg' });
  if (navigator.canShare?.({ files: [file] })) { try { await navigator.share({ files: [file] }); } catch { /* closed */ } return true; }
  const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = file.name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 4000); return true;
};
