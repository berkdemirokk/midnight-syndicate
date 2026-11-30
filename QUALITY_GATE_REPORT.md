# Quality gate report

**Date:** 2026-11-30, session 18. **Machine:** Windows 11, RTX 5060 Ti 8 GB (desktop). No iPhone numbers.

The scale is the owner's 100-point quality gate. The first gate is 80/100 and the internal target is 90/100.

**Result: 65/100. First gate FAIL.** Each score is backed by the evidence named in its row. Nothing is scored above what was measured or looked at. No claim is made that the game beats Need for Speed or Asphalt: there is no comparable evidence, and no side-by-side capture on the same device exists.

| Area | Max | Score | Evidence | What holds it back |
|---|---|---|---|---|
| Vehicles and garage | 25 | 17 | `docs/design/CAR_AUDIT.md` (30 cars × 4 engine angles, 29 PASS); `evidence/screens/garage_premium/after/`; `docs/design/brands/all_brands.png`; `evidence/screens/brand_ui/` | 0/30 cars meet 20 draws at LOD0 (34–35, shadow pass included). `kestrel_revenant` (Ardore Vortice) has a roof hole. The garage car fills about 52 % of the width, against a 55–60 % target. The owner's garage reference image is not in the repo. There is no LOD3. |
| City and atmosphere | 20 | 13 | `evidence/screens/tod_tracks/`, `galata_gate/`, `galata_low/`, `ortakoy_benchmark/` | There was no new close-range facade audit this session. Besiktas and Levent are not built. Day, sunset and night were not re-checked per district after this session's changes. |
| Driving physics and AI | 25 | 16 | `docs/design/CAREER_PLAYTHROUGH.md` defect 1. Bogaz rush/final and the Istanbul championship: 67 → 4 resets over six races (−94 %). Maslak rush: 16 → 0. | The 80-race protocol has not been re-run, so the 95 % target is unproven over the full set. Maslak Master still has 12 resets per race. Boss balance after the AI fix is unchecked. |
| UI/UX | 15 | 10 | Brand integration (garage header, cards, buy dialog, menu, loading). Results and city map captures. The phone garage layout is fixed. | There was no screen-by-screen premium pass for the career, settings, multiplayer, upgrade or HUD screens. The race HUD capture was dropped (loading-card overlay). |
| Performance and stability | 15 | 9 | Full suite 752 tests, 0 failed (fresh profile). The career bot ran 80 races with 0 script errors. Desktop frame numbers are in `GRAPHICS_BENCHMARK.md`. | iPhone FPS, thermal, memory and input latency: NOT RUN (no device). Post-GO hitches are open: about 600 shader specialisation compiles in the first 30 s, and a warm-up did not help. |

## How to reach 80

1. Merge LOD0 meshes per material to bring the draws to 20 or fewer, and fix the Revenant roof.
2. Re-run the 80-race protocol after the AI fixes, then fix Maslak Master.
3. Do the screen-by-screen UI pass: career, upgrades, settings, multiplayer, HUD.
4. Find and fix the source of the post-GO specialisation compiles.
5. Run the iPhone device session. This one is owner-only.
