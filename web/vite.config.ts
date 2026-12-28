import { readdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { defineConfig, type ResolvedConfig } from 'vite';
let cfg: ResolvedConfig;
/** The finest car models are only for lab.html on the dev server: at garage distance nobody can tell them from the race models, and they weigh 74 MB. */
const lean = { name: 'no-hero-cars', apply: 'build' as const, configResolved(c: ResolvedConfig) { cfg = c; }, closeBundle() { const d = join(cfg.root, cfg.build.outDir, 'cars'); for (const f of readdirSync(d)) if (f.endsWith('_hero.bin')) rmSync(join(d, f)); } };
export default defineConfig({ base: './', plugins: [lean], build: { target: 'es2022', chunkSizeWarningLimit: 1200, assetsInlineLimit: 0 } });
