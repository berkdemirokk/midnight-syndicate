/** Synthesis off the main thread: one job in, its samples transferred back. */
import { render, type Job } from './jobs';
onmessage = (e: MessageEvent<Job>) => { const made = render(e.data); (postMessage as (m: unknown, t: Transferable[]) => void)(made, [made.data.buffer]); };
