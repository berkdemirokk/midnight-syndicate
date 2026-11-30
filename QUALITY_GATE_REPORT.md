# Quality gate report

**Date:** 2026-11-30, session 19 (final delivery sprint). **Build:** `22f19dc6` and the evidence commit after it.
**Machine:** Windows 11, RTX 5060 Ti 8 GB (desktop). No iPhone numbers exist.

The scale is the owner's 100-point quality gate. The first gate is 80/100 and the internal target is 90/100.

**Result: 83/100. First gate PASS. Desktop evidence only.** Each score is backed by the evidence named in its row, and nothing is scored above what was measured or looked at. No claim is made that the game beats any named competitor: no comparable evidence exists.

| Area | Max | S18 | S19 | Evidence | What holds it back |
|---|---|---|---|---|---|
| Vehicles and garage | 25 | 22 | 24 | 30-car `car_audit` re-run on the final build (`evidence/screens/car_audit/`). Audit metric (worst of 4 angles minus empty stage): 30/30 at 20 draws or fewer; worst cars are 20, titan and regent 19. All 4 angles of each car looked at; no holes, missing wheels, black materials or wrong LOD. LOD3 on all 30. Phone garage car width 55.4 % (`evidence/screens/garage_premium/s19/`). | The owner's garage reference images are not in the repo (B19). The phone garage reviewer saw the car nose partly under the stat column. |
| City and atmosphere | 20 | 13 | 17 | `docs/design/CITY_TOD_AUDIT.md` after table: Bogaz 4/4, Maslak 3/3, City day/sunset/night and Galata day/sunset/night PASS (High). Blade signs lettered on both faces (no floating slab), sunset road normal scaled, night sky lifted, Galata cobbles textured, facade and window variety, far towers no longer pure black. | City night Low FAIL (dark foreground road, no planar mirror on Low); Galata night Low and Maslak Low not re-captured. Besiktas and Levent are not built and are not shipped. |
| Driving physics and AI | 25 | 18 | 18 | 80-race protocol on the final build, fresh profile, `--skill=0.97`, 84 races (`evidence/playthrough/career_bot_s19.json`). 0 script errors. Stuck 4.26 → 0.56 per race (−86.9 %). 6 m teleports 1.76 → 0.131 per race (−92.6 %). `wharf_endurance`, `drift_harbour` and `maslak_duel` now pass. Boss skills kept at the owner values (0.92/0.93/0.94). Player physics (`arcade_car.gd`) untouched. | Stuck −95 % not met: 24 of 47 stucks are in 6 `drift_bogaz` tries. Teleports fell short of −95 % in this run (−95.2 % in S18). Blocked: `drift_bogaz` (best 699 points) and `maslak_elite` (4th place 6 times, new in this run). |
| UI/UX | 15 | 13 | 14 | Phone garage width closed (55.4 %). Store screenshots: 28 of 32 files regenerated from the final build (TR and EN, 6.9 and 6.1 inch), sample frames looked at. Multiplayer hidden in release (`NetConfig.ENABLED = false`). Galata on the city map and in the career. | 4 EN store frames (`02_ortakoy_night`, `07_career`) are from the previous build: the EN retake put the camera under the car, and the EN career capture selects a locked tab. |
| Performance and stability | 15 | 9 | 10 | `RaceWarmup` before GO: post-GO specialisation compiles on Bogaz 861–868 → 337–354 (−60 to −61 %), City 770 → 289 (−62 %), fresh folder −61 % and −80 % (`docs/design/HITCHES.md`). Countdown start +1.4 to +1.6 s. CI full suite green on `22f19dc6`. 80 races with 0 script errors. | The −95 % compile target is not met. Main sources: moving car lights, 37 reflection probes and street lamps (pipeline per light/probe count). iPhone FPS, thermal, memory and input latency: NOT RUN (no device). |

## Next to reach 90

1. City night Low foreground (no planar mirror on Low): a cheap road sheen; re-capture the Low frames.
2. Drift technique on `drift_bogaz` and the `maslak_elite` pace, then re-run the protocol.
3. Warm the remaining light/probe classes, or cap per-mesh light counts, toward −95 % compiles.
4. Fix the two EN store captures.
5. Run the iPhone device session (owner).
