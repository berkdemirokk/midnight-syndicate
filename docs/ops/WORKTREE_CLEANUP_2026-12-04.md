# Worktree cleanup, 2026-12-04

The disk was full (14 GB free of about 930 GB): 56 old local worktrees held 266 GB, each with its own copy of the
project and render evidence. Every worktree's work was saved to GitHub before it was removed.

- Code and text changes: committed on the worktree's own branch and pushed. Worktrees on a detached HEAD got a
  branch `rescue/<worktree>`.
- Uncommitted render files (PNG, JPG, MP4): one zip per worktree, uploaded to the GitHub release
  [`worktree-archive-2026-12-04`](https://github.com/berkdemirokk/midnight-syndicate/releases/tag/worktree-archive-2026-12-04)
  (18 zips, 6.4 GB). Paths inside each zip are relative to the repository root. They are kept out of the git
  history so clones stay small.
- A worktree was removed only after its push and upload had succeeded. Failures: 0.
- Also removed: `%LOCALAPPDATA%\Temp\claude` (the `pages` worktree, branch already on origin) and 24 old
  `*_appdata` scratch save folders from earlier capture runs.
- Kept: the main checkout `C:\Users\berk\car race` (branch `feature/vertical-slice`, with 38 untracked
  `assets_src/vehicles` files that were not touched), `prod-slice` and the running agent worktree.

Free space: 14 GB before, 294 GB after.

To restore a worktree: `git worktree add <dir> <branch>`, then unzip `<worktree>.zip` from the release into it.

## Log
```
17:03:12 codex-street-player-experience done: branch rescue/codex-street-player-experience, text files 32, renders 16 (17 MB zip), free GB 19,2
17:03:16 wave-race-start done: branch wave/race-start, text files 0, renders 0, free GB 26
17:03:20 fable-graphics-visual-quality-105c41 done: branch rescue/fable-graphics-visual-quality-105c41, text files 0, renders 0, free GB 29,3
17:04:56 fq-base done: branch fq/base-gpu, text files 185, renders 182 (245 MB zip), free GB 34,2
17:05:01 fq-career done: branch fq/career, text files 1, renders 0, free GB 39
17:07:17 fq-city done: branch fq/city-defects, text files 77, renders 281 (349 MB zip), free GB 51,1
17:07:43 fq-garage done: branch fq/garage, text files 28, renders 37 (61 MB zip), free GB 55,9
17:07:48 fq-hud done: branch fq/hud-draws, text files 1, renders 0, free GB 60,6
17:07:53 fq-int done: branch fq/integration, text files 1, renders 0, free GB 65,4
17:07:59 fq-l10n done: branch fq/l10n, text files 1, renders 0, free GB 70,1
17:11:01 fq-perf done: branch fq/perf-wip, text files 298, renders 366 (503 MB zip), free GB 75,3
17:12:13 fq-registry done: branch fq/registry, text files 88, renders 86 (173 MB zip), free GB 80,2
17:12:18 fq-vehicles done: branch fq/vehicles, text files 2, renders 0, free GB 85
17:12:24 fx-boglow done: branch fx/bogaz-low, text files 1, renders 0, free GB 89,9
17:12:27 fx-ctl done: branch fx/drift-ctl, text files 0, renders 0, free GB 94,8
17:12:30 fx-drift done: branch fx/drift-order, text files 0, renders 0, free GB 99,7
17:12:33 fx-golden done: branch fx/golden, text files 0, renders 0, free GB 104,7
17:13:15 fx-perf done: branch fx/perf, text files 41, renders 41 (94 MB zip), free GB 109,6
17:13:18 fx-r-cars done: branch fx/restore-cars, text files 0, renders 0, free GB 114,6
17:13:21 fx-r-city_depth done: branch fx/restore-city_depth, text files 0, renders 0, free GB 119,5
17:13:23 fx-r-feel done: branch fx/restore-feel, text files 0, renders 0, free GB 124,4
17:13:26 fx-r-night_wet done: branch fx/restore-night_wet, text files 0, renders 0, free GB 129,3
17:13:29 fx-r-road done: branch fx/restore-road, text files 0, renders 0, free GB 134,2
17:13:34 fx-r2-night done: branch fx/restore2-night, text files 1, renders 0, free GB 139,1
17:13:37 fx-r2-road done: branch fx/restore2-road, text files 0, renders 0, free GB 144,1
17:13:42 fx-r2-speed done: branch fx/restore2-speed, text files 1, renders 0, free GB 149
17:13:45 fx-r3-facades done: branch fx/r3-facades, text files 0, renders 0, free GB 154
17:14:26 fx-r3-layout done: branch fx/r3-layout, text files 74, renders 66 (104 MB zip), free GB 159,1
17:18:15 fx-r3-lownight done: branch fx/r3-lownight, text files 245, renders 434 (672 MB zip), free GB 164,7
17:18:18 fx-r3-roster done: branch fx/r3-roster, text files 0, renders 0, free GB 169,8
17:20:27 fx-r3-speed done: branch fx/r3-speed, text files 68, renders 178 (379 MB zip), free GB 175,1
17:20:30 fx-r3-start done: branch fx/r3-start, text files 0, renders 0, free GB 180,1
17:20:33 fx-r4-blobs done: branch fx/r4-blobs, text files 0, renders 0, free GB 185,2
17:20:36 fx-r4-body done: branch fx/r4-body, text files 0, renders 0, free GB 190,3
17:20:41 fx-r4-glass done: branch fx/r4-glass, text files 0, renders 0, free GB 195,5
17:22:35 fx-r4-lowdist done: branch fx/r4-lowdist, text files 80, renders 160 (299 MB zip), free GB 200,9
17:23:35 fx-r4-pack done: branch fx/r4-pack, text files 244, renders 81 (155 MB zip), free GB 205,9
17:23:37 fx-r4-paint done: branch fx/r4-paint, text files 0, renders 0, free GB 211
17:23:40 fx-r4-showroom done: branch fx/r4-showroom, text files 0, renders 0, free GB 216,1
17:27:28 fx-regr done: branch fx/regressions, text files 173, renders 385 (633 MB zip), free GB 221,5
17:27:31 fx-robust done: branch fx/drift-robust, text files 0, renders 0, free GB 226,4
17:27:34 fx-visual done: branch fx/visual, text files 0, renders 0, free GB 231,3
17:27:39 fx-visual2 done: branch fx/visual2, text files 1, renders 0, free GB 236,2
17:27:44 golden-5beffe7b done: branch rescue/golden-5beffe7b, text files 0, renders 0, free GB 239,1
17:35:19 pr14 done: branch fx/pr14-gpu, text files 403, renders 680 (1324 MB zip), free GB 247,1
17:35:21 preview-smoke done: branch preview/smoke, text files 0, renders 0, free GB 252
17:45:18 street-empire-final-completion-2cf624 done: branch claude/street-empire-final-completion-2cf624, text files 25, renders 3515 (1374 MB zip), free GB 266,9
17:45:52 street-empire-ui-overhaul-55fa2f done: branch feature/street-empire-ui-overhaul, text files 1, renders 63 (80 MB zip), free GB 269,6
17:45:54 triposg-model-experiments-67c980 done: branch rescue/triposg-model-experiments-67c980, text files 0, renders 0, free GB 269,6
17:45:59 wf_2d828490-ef1-1 done: branch wip/probe-tests-ef1, text files 655, renders 0, free GB 273
17:46:03 wf_2d828490-ef1-2 done: branch wip/probe-layout-ef1, text files 660, renders 0, free GB 276,4
17:46:47 wf_4e188953-78d-10 done: branch r3-reel-store-fix, text files 723, renders 1 (122 MB zip), free GB 280,6
17:46:56 wf_81138d8f-152-2 done: branch e-fix-copy, text files 16, renders 14 (11 MB zip), free GB 285
17:47:01 wf_81138d8f-152-3 done: branch c-fix-gates, text files 1, renders 0, free GB 289,4
17:47:05 wf_f50176d7-feb-2 done: branch c-fix-night, text files 1, renders 0, free GB 293,9
17:47:05 ALL DONE, free GB 293.9
```
