# iOS export time: where it goes, and what changed (2026-12-08, lane F)

Status: A and B applied in build-ios.yml with `timeout-minutes: 120` (lead's yes, 2026-12-08). Cold and warm
`ios-check` runs not measured yet; the results section at the end gets their numbers.

## Numbers from the run logs

The "Export the Xcode project from Godot" step runs `godot --import`, then `godot --export-release "iOS"`.
Timestamps come from the GitHub Actions log (macos-latest runner). Each `reimport | <file>` progress line is counted
once.

| | run 21 (ios-release-2, 2026-12-07) | run 22 (ios-perf-1, 2026-12-08) |
|---|---|---|
| Import pass (first to last `reimport` line) | 32.7 min | 44.8 min |
| `reimport` lines | 5,314 | 6,402 |
| of which `.png` | 1,552 | 2,459 (+907) |
| of which `.jpg` | 927 | 914 |
| of which `.glb` | 808 | 908 |
| Export proper + PCK (`--export-release`, run 22) | | 23 s (09:20:24 to 09:20:47) |

Run 22, the time between `reimport` lines, by file type: `.png` 32.1 min, `.jpg` 10.8 min, `.hdr` 0.5 min, `.svg`,
`.ttf`, `.ogg` and `.glb` under 0.3 min each. The PCK and the Xcode project are not the problem.

**The cost is texture import (VRAM compression), on every run from zero.** Nothing is cached: each run starts with an
empty `game/.godot`. The import grows by about 0.8 s per new texture. The job limit is 90 min. At today's rate (+907
textures in one day of district work), the step passes 60 min within one or two more asset days.

Two things make it slower than it needs to be:
1. `project.godot` sets `textures/vram_compression/import_etc2_astc=true` and leaves `import_s3tc_bptc` at its default
   (true). So the iOS job also compresses every texture to the desktop formats (S3TC/BPTC), which iOS never ships.
2. Every run imports everything again.

## Proposal

**A. Mobile formats only in the iOS job.** One line in build-ios.yml before `--import`. It is a runner-side edit,
like the Team ID and version edits already there, and `project.godot` in the repo is not touched:

```
perl -0pi -e 's/(textures\/vram_compression\/import_etc2_astc=true)/$1\ntextures\/vram_compression\/import_s3tc_bptc=false/' game/project.godot
grep -q 'import_s3tc_bptc=false' game/project.godot || { echo "::error::s3tc not switched off"; exit 1; }
```

Expected: a large share of the texture time goes away. Godot no longer runs the BPTC/S3TC compressors, and BPTC is
the slow one. How much is **unverified** and must be measured. Risk for iOS: none, because the iOS export reads only
the ETC2/ASTC files. Desktop and CI builds keep their own settings.

**B. Cache the import between runs.**

```
- uses: actions/cache/restore@v4   # before the export step; actions/cache/save@v4 right after it
  with:
    path: game/.godot/imported
    key: godot-import-ios-v1-${{ runner.os }}-${{ env.GODOT_TAG }}-<asset hash>
    restore-keys: godot-import-ios-v1-${{ runner.os }}-${{ env.GODOT_TAG }}-
```

As applied: the asset hash is a SHA-256 of the git blob ids of every `game/**/*.import` file and its source asset, so
commits that change only code hit the cache exactly. Restore and save are separate steps, so a failed archive or
upload still saves the import. The export step writes the import time, the matched cache key and the number of
`reimport |` lines to the job summary.

Placed before the import step. Every run restores the newest earlier import, and the import then redoes only the
assets whose source or `.import` settings changed. A fresh checkout has new file times, so Godot falls back to the
stored source MD5 (`.godot/imported/*.md5`) and skips unchanged files. **This must be checked on the first warm run**:
the reimport count in the log should be small. Size: about 830 MB (632 MB of iOS texture ctex plus 199 MB of meshes,
docs/release/MEMORY_TOP20.md; less once A is in). Restoring that on a macOS runner takes about 1-2 min (estimate).
GitHub's 10 GB cache limit per repository holds several generations and evicts the oldest. Cost: free while the repo
is public.

**C. Skip what iOS does not ship.** The import pass imports everything under `game/`, whatever the export filter
says; only a `.gdignore` file stops it. Today the iOS preset excludes only `tests/*`, `devtools/*` and
`garage_room.glb`, which is little texture weight. So C saves little now. It matters only if a pack (for example the
Barcelona tracks) is left out of 1.0. That is a lead/owner content decision.

## Plan

1. Apply A and B together in build-ios.yml (lane F owns it).
2. Measure with one `ios-check-N` tag. It builds without uploading, but agents never push tags, so the owner pushes
   it. The first (cold) run shows A alone: the import pass time against 44.8 min. A second `ios-check` on the next
   commit shows A+B warm: the reimport count and the restore time.
3. Write both numbers here and in RELEASE_CHECKLIST.md.

Fallback if the cache proves unreliable: A alone, plus `timeout-minutes: 120` on the job. That is still free on public
macOS runners.

## Results (cold and warm ios-check runs, 2026-12-08)

Both runs built 7a548d68 on macos-latest, build only (no upload), and both are green. Times are read from the run
logs: the "import" span runs from the first to the last `reimport` line. The job-summary count read 0 in both runs,
because Godot colours its output; the count is fixed in build-ios.yml and now reads distinct file names.

| | run 22 (before) | ios-check-9 (48031652066) | ios-check-10 (48041354027) |
|---|---|---|---|
| S3TC/BPTC import | on | off (A) | off (A) |
| Import cache | none | miss (cold), then saved 843 MiB in 14 s | **miss**, then saved again |
| Distinct files reimported | 1,763 | 1,763 | 1,763 |
| Import pass | 44.8 min | 44.1 min | 35.0 min |
| of which `.png` / `.jpg` | 32.1 / 10.8 min | 31.5 / 11.4 min | 22.6 / 11.5 min |
| Export step (import + export + PCK) | about 44 min | 44.7 min | 35.6 min |
| Whole job | | 49.7 min | 41.9 min |

**A (S3TC/BPTC off) saves almost nothing.** 44.8 against 44.1 min on the same asset set. The cost is the mobile
ETC2/ASTC compression, not the desktop formats. The 9-minute gap between ios-check-9 and ios-check-10 is runner speed
(the same 1,763 files were reimported, `.png` alone moved by 9 min). A stays because it is free and correct for iOS.

**B (cache) did not hit, because of GitHub's cache scope, not because of Godot.** A run can restore only caches
saved on its own ref or on the default branch. ios-check-9 saved under `refs/tags/ios-check-9`, which ios-check-10
(`refs/tags/ios-check-10`) cannot see (`gh cache list`: two 842 MB entries with the same key, one per tag). The
editor and template caches hit in both runs because they were saved on `refs/heads/main` (2026-12-06).

So whether Godot skips unchanged files on a warm cache is still unmeasured.

### Fix (proposal, needs the lead)

Save the import cache from `main` once, so every tag run can restore it:
1. Merge the current build-ios.yml to `main`.
2. Dispatch build-ios on `main` with upload off. It imports, exports, and saves the cache under `refs/heads/main`.
3. The next `ios-check`/`ios-perf` tag restores it: an exact hit when the assets match, else the prefix
   `restore-keys` match, and Godot reimports only the changed assets (source MD5 in `.godot/imported/*.md5`).
4. Repeat step 2 after a large asset day. Cost: one macOS run, free while the repository is public.

Cache size 843 MiB per entry against GitHub's 10 GB repository limit. The two tag-scoped entries are useless and can
be deleted (the owner's or lead's call: deleting is theirs to approve).

Until then, tag builds take about 40-50 min. `timeout-minutes: 120` covers that with room for about 1,000 more
textures at today's rate.
