# Quality gate report

**Date:** 2026-11-30, session 18. **Machine:** Windows 11, RTX 5060 Ti 8 GB (desktop). No iPhone numbers.

The scale is the owner's 100-point quality gate. The first gate is 80/100 and the internal target is 90/100.

**Result: 70/100. First gate FAIL.** Each score is backed by the evidence named in its row. Nothing is scored above what was measured or looked at. No claim is made that the game beats Need for Speed or Asphalt: there is no comparable evidence, and no side-by-side capture on the same device exists.

| Area | Max | Score | Evidence | What holds it back |
|---|---|---|---|---|
| Vehicles and garage | 25 | 20 | `docs/design/CAR_AUDIT.md` (30 cars × 4 engine angles, 30 PASS; draw batching: main pass 17 → 10–11 on the 5 measured cars); `evidence/screens/garage_premium/after/`; `docs/design/brands/all_brands.png`; `evidence/screens/brand_ui/` | Draws are measured on 5 of 30 cars only; the audit metric with the studio mirror is still 20–22. The garage car fills about 52 % of the width, against a 55–60 % target. The owner's garage reference image is not in the repo. There is no LOD3. |
| City and atmosphere | 20 | 13 | `evidence/screens/tod_tracks/`, `galata_gate/`, `galata_low/`, `ortakoy_benchmark/` | There was no new close-range facade audit this session. Besiktas and Levent are not built. Day, sunset and night were not re-checked per district after this session's changes. |
| Driving physics and AI | 25 | 16 | `docs/design/CAREER_PLAYTHROUGH.md` defect 1. Bogaz rush/final and the Istanbul championship: 67 → 4 resets over six races (−94 %). Maslak rush: 16 → 0. | The 80-race protocol has not been re-run, so the 95 % target is unproven over the full set. Maslak Master still has 12 resets per race. Boss balance after the AI fix is unchecked. |
| UI/UX | 15 | 12 | Brand integration (garage header, cards, buy dialog, menu, loading). Screen-by-screen pass with before/after captures (`docs/design/UI_PASS_S18.md`), including a real mid-race HUD frame. Store screenshots regenerated with the maker names. | Open items in `UI_PASS_S18.md`: small upgrade pips, results REP-to-stars gap, empty space in the city map panel, phone event detail clips under the footer. |
| Performance and stability | 15 | 9 | Full suite 752 tests, 0 failed (fresh profile). The career bot ran 80 races with 0 script errors. Desktop frame numbers are in `GRAPHICS_BENCHMARK.md`. | iPhone FPS, thermal, memory and input latency: NOT RUN (no device). Post-GO hitches are open: about 600 shader specialisation compiles in the first 30 s, and a warm-up did not help. |

## How to reach 80

1. Measure the batched draws on all 30 cars and cut distinct materials on the two-tyre-group cars (sable, bruiser).
2. Re-run the 80-race protocol after the AI fixes, then fix Maslak Master.
3. Close the UI pass open items (upgrade pips, results gap, map panel).
4. Find and fix the source of the post-GO specialisation compiles.
5. Run the iPhone device session. This one is owner-only.
