# Ten-day plan to 90 (started 2026-12-08, head 1ac4d939)

Score 67/100 (`evidence/final_premium/QUALITY_SCORECARD_2026-12-08.md`). The reviewer estimated 8-14 working days to 90,
with a ceiling of about 82-85 unless new kinds of work land: hand-modelled tram and landmarks, an animated crowd and
car lighting. This plan puts those new kinds of work in from day 1. The owner asked (2026-12-08) for it to be split
into sessions that start today. Each lane below is one session in its own worktree, branched from `day/premium-push`.

## Rules for every lane

- Only the files the lane owns. `game/project.godot`, `game/tests/run_tests.gd`, `ASSET_MANIFEST.json` merges and
  `day/premium-push` are lead-owned. The lead merges. Lanes never push to `day/premium-push`.
- GPU: at most 3 Godot processes machine-wide. Before a capture, count `Godot_v4.7.2-stable_win64.exe` and wait
  if 3 are running. Wrap every capture in `timeout 1800`. Use `--audio-driver Dummy`.
- Work in batches: change, then one capture batch per round, then look at the frames. No per-tweak screenshots.
- Logic tests: run only your own files with `--only`. The full suite runs in CI on the lead's snapshot branch.
- Budgets (RTX 5060 Ti desktop, never reported as iPhone): High worst with AI cars beside at `--at=1` <= 420k
  prims / 500 draws. Low phone <= 230k / 250.
- Clean-room. CC0 or CC BY 4.0 only, recorded in `ASSET_MANIFEST.json` and `THIRD_PARTY_LICENSES.md`, credits
  shown in the game. No real brands, no logos.
- Car names are never Turkish words and never real models.
- Report to the lead session (`local_b6f540d8-a6a1-4fe6-9ba0-ad52a1e5dddf`) after each round: the SHA, the sheet
  path, the budgets and what is still wrong.

## Lanes (scorecard gap in brackets)

| Lane | Days 1-3 | Days 4-7 | Days 8-10 |
|---|---|---|---|
| A Gameplay (race start, feel) [gap 5: 3 pts] | Bogaz top 3 at 10 s, speed FOV frame pair at 200+ km/h | camera shake/speed lines and hit feel on Low, a career chapter run by the bot | tune from the owner's play notes |
| B Hero cars + garage [gap 3: 3 pts] | bosfor_sahil/moda proportions, Strike intake and mirror | garage re-capture on the phone profile, 5 golden garage candidates | car lighting: headlight lens and beams, night tail glow |
| C Taksim [gap 2] | lit tram interior, rails on Low, flags, 2-3 facade tones | hand-modelled tram LOD0 (bevels, frames, bogies) | near crowd density, polish |
| D Nisantasi + Dolapdere + Yildirim [gap 2] | Nisantasi canopy and marble pavement; Dolapdere stair-stepped walls | Yildirim street bends and depth, boutique interiors | concept side-by-sides |
| E Landmarks + crowd animation [gaps 2 and 8] | Ortakoy mosque and bridge day detail, Galata tower | CC0 animated walkers (idle/walk) on the near crowd layer | budget pass |
| F Release + perf [gaps 1 and 4] | green-head TestFlight build ready (upload only with the owner's yes), perf card check | apply the iPhone findings (thermal, memory, frame pacing) | store frames, release checklist |
| Lead | merges, snapshot CI, review of every sheet | mid-plan independent re-score (day 5) | final re-score (day 10), PROGRESS.md |

## Owner-only (critical path)

1. Install the TestFlight build and play 10 minutes on Low. Photograph the perf card (gap 1, 4 pts).
2. Re-download `super-saloon.glb` and `super-suv.glb` for Sovereign and Titan.
3. Play one career chapter and write notes.
4. Trademark check of the car names (B18). Choose a bundle id (B7). Add the garage reference images (B19).

## Done

The independent score is >= 90 on a green CI head, with iPhone numbers in `GRAPHICS_BENCHMARK.md`.
