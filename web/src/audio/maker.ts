/** Hands synthesis to a worker, one job at a time, lowest rank first, and gives the results back one per frame.
 *  Without a worker (it cannot start, or dies) the same jobs run here, one per slice. */
import { render, type Job, type Made } from './jobs';

type Task = { job: Job; rank: number; done: (m: Made) => void };
const nextFrame = (f: () => void): void => { if (typeof requestAnimationFrame === 'function') requestAnimationFrame(() => f()); else setTimeout(f, 16); };

export class Maker {
  private queue: Task[] = []; private busy?: Task; private ready: [Task, Made][] = []; private worker?: Worker; private delivering = false;
  constructor(spawn: () => Worker) {
    try {
      const w = spawn();
      w.onmessage = (e: MessageEvent<Made>) => this.made(e.data);
      w.onerror = () => { w.terminate(); this.worker = undefined; if (this.busy) { this.queue.unshift(this.busy); this.busy = undefined; } this.pump(); };
      this.worker = w;
    } catch (e) { console.warn('synth worker', e); }
  }
  want(job: Job, rank = 1): Promise<Made> {
    return new Promise(done => { const at = this.queue.findIndex(t => t.rank > rank); this.queue.splice(at < 0 ? this.queue.length : at, 0, { job, rank, done }); this.pump(); });
  }
  private pump(): void {
    if (this.busy || !this.queue.length) return;
    const t = (this.busy = this.queue.shift()!);
    if (this.worker) this.worker.postMessage(t.job); else setTimeout(() => this.made(render(t.job)));
  }
  private made(m: Made): void { if (!this.busy) return; this.ready.push([this.busy, m]); this.busy = undefined; this.deliver(); this.pump(); }
  private deliver(): void {
    if (this.delivering || !this.ready.length) return; this.delivering = true;
    nextFrame(() => { this.delivering = false; const [t, m] = this.ready.shift()!; t.done(m); this.deliver(); });
  }
}
