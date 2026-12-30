/** A video of the replay for the share sheet: the 3D picture (the buttons are not in it) with the game's name in a corner, and the game's sound.
 *  Each frame is copied straight after it is drawn into a 2D canvas at most 1280 wide, which the browser's recorder turns into a video file.
 *  Not yet built and tried on an iPhone: WKWebView records MP4 from iOS 14.5, and the app's share sheet takes it as a file (ios/App.swift). */
import { base64, everyDraw, mark, shell } from './photo';

/** at most this many seconds: short enough for a story or a message */
export const CLIP_MOST = (typeof location !== 'undefined' && Number(new URLSearchParams(location.search).get('clipmost'))) || 30; // ?clipmost= for slow review machines
// MP4 with AAC sound first: what the iPhone records and what Photos can keep. A browser without AAC records WebM, because there
// MP4 with Opus sound lost its picture (seen in Chromium). In the app MP4 of any kind comes before WebM, which Photos cannot save.
const AAC = ['video/mp4;codecs="avc1.42E01E,mp4a.40.2"', 'video/mp4;codecs=avc1,mp4a.40.2'], WEBM = ['video/webm;codecs=vp9,opus', 'video/webm;codecs=vp8,opus', 'video/webm'];
const type = (): string | undefined => {
  if (typeof MediaRecorder === 'undefined') return undefined;
  const list = shell() ? [...AAC, 'video/mp4', ...WEBM] : [...AAC, ...WEBM, 'video/mp4'];
  return list.find(t => MediaRecorder.isTypeSupported(t));
};
/** Whether this browser can make a video of a canvas at all. */
export const canRecord = (): boolean => !!type() && typeof HTMLCanvasElement !== 'undefined' && typeof HTMLCanvasElement.prototype.captureStream === 'function';

export class Clip {
  private readonly out = document.createElement('canvas'); private readonly g = this.out.getContext('2d')!; private rec?: MediaRecorder;
  private readonly parts: Blob[] = []; private began = 0; private readonly ended: Promise<Blob | null>; private close?: (b: Blob | null) => void;
  /** seconds recorded so far */
  get seconds(): number { return this.began ? (performance.now() - this.began) / 1000 : 0; }
  constructor(private readonly line: string, private readonly sound?: MediaStream) {
    this.ended = new Promise(done => { this.close = done; });
    everyDraw(src => this.frame(src));
  }
  private frame(src: HTMLCanvasElement): void {
    if (!this.rec) {
      // the first frame sets the size: the screen's shape, at most 1280 wide, even sides as encoders want them
      const k = Math.min(1, 1280 / src.width); this.out.width = Math.round((src.width * k) / 2) * 2; this.out.height = Math.round((src.height * k) / 2) * 2;
      const stream = this.out.captureStream(30); for (const t of this.sound?.getAudioTracks() ?? []) stream.addTrack(t);
      const mimeType = (new URLSearchParams(location.search).get('cliptype') ?? type())!; this.rec = new MediaRecorder(stream, { mimeType, videoBitsPerSecond: 4_000_000, audioBitsPerSecond: 128_000 });
      this.rec.ondataavailable = e => { if (e.data.size) this.parts.push(e.data); };
      this.rec.onstop = () => this.close!(this.parts.length ? new Blob(this.parts, { type: mimeType.split(';')[0] }) : null);
      this.rec.start(1000); this.began = performance.now();
      Object.assign(window, { __clip: { mimeType, tracks: stream.getTracks().map(t => `${t.kind}:${t.readyState}`), size: [this.out.width, this.out.height] } });
    }
    const { width: W, height: H } = this.out; this.g.drawImage(src, 0, 0, W, H); mark(this.g, W, H, this.line); (window as unknown as { __clipFrames: number }).__clipFrames = ((window as unknown as { __clipFrames?: number }).__clipFrames ?? 0) + 1;
  }
  /** Ends the video: the file, or nothing if no frame was drawn. */
  stop(): Promise<Blob | null> {
    everyDraw(undefined);
    if (!this.rec) this.close!(null); else if (this.rec.state !== 'inactive') this.rec.stop();
    return this.ended;
  }
}

/** The video to the app's share sheet on the phone, the browser's where it has one, else a download. */
export const shareClip = async (b: Blob, name = 'street-empire-replay'): Promise<void> => {
  const app = shell(); if (app) { app.postMessage({ n: 'video', d: await base64(b), t: b.type }); return; }
  const file = new File([b], `${name}.${b.type.includes('mp4') ? 'mp4' : 'webm'}`, { type: b.type });
  // a browser shares only from a tap: a video that ended by itself is downloaded instead
  if (navigator.canShare?.({ files: [file] })) { try { await navigator.share({ files: [file] }); return; } catch (e) { if ((e as Error).name !== 'NotAllowedError') return; } }
  const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = file.name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 8000);
};
