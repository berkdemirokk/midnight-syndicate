/**
 * One browser for every tool. On Windows it draws with the real graphics card; elsewhere with the CPU renderer. SE_GPU=0 forces the CPU.
 * Only one tool holds the graphics card at a time, across all worktrees: this PC has shut down under parallel GPU load.
 */
import { closeSync, existsSync, openSync, readFileSync, readdirSync, unlinkSync, writeSync } from 'node:fs';
import { constants, homedir, setPriority, tmpdir } from 'node:os';
import { join } from 'node:path';
import { chromium } from 'playwright-core';

export const gpu = process.platform === 'win32' && process.env.SE_GPU !== '0';
// The newest full Chromium that is already installed on Windows, so nothing is downloaded. Undefined: Playwright's own choice.
const installed = () => { const cloud = '/opt/pw-browsers/chromium'; if (existsSync(cloud)) return cloud; const dir = join(homedir(), 'AppData/Local/ms-playwright'); if (!existsSync(dir)) return undefined; return readdirSync(dir).filter(d => /^chromium-\d+$/.test(d)).sort((a, b) => Number(b.slice(9)) - Number(a.slice(9))).map(d => join(dir, d, 'chrome-win64/chrome.exe')).find(f => existsSync(f)); };
const LOCK = join(tmpdir(), 'street_empire_gpu.lock'), alive = pid => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };
const lock = async () => {
  for (;;) {
    try { const f = openSync(LOCK, 'wx'); writeSync(f, String(process.pid)); closeSync(f); break; }
    catch (e) {
      if (!['EEXIST', 'EPERM', 'EBUSY'].includes(e.code)) throw e;
      let pid = 0; try { pid = Number(readFileSync(LOCK, 'utf8')); } catch { /* released just now */ }
      if (pid && !alive(pid)) { try { unlinkSync(LOCK); } catch { /* another tool cleared it */ } } else await new Promise(r => setTimeout(r, 300));
    }
  }
  process.on('exit', () => { try { unlinkSync(LOCK); } catch { /* gone */ } }); for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => process.exit(1));
};
export const launch = async (args = []) => {
  setPriority(constants.priority.PRIORITY_LOW); // the browser inherits it: the owner works on this PC meanwhile
  if (gpu) await lock();
  return chromium.launch({ channel: 'chromium', executablePath: installed() ?? process.env.CHROME, args: [...(gpu ? ['--use-angle=d3d11', '--enable-gpu'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader']), '--ignore-gpu-blocklist', '--mute-audio', ...args] });
};
/** Runs the jobs: all at once on the CPU renderer, one by one on the graphics card (two at a time ended in driver errors, nvlddmkm 153, and black frames). */
export const each = async (list, job, width = gpu ? 1 : list.length) => { const todo = [...list.entries()]; await Promise.all(Array.from({ length: Math.min(width, todo.length) }, async () => { for (let n; (n = todo.shift());) await job(n[1], n[0]); })); };
