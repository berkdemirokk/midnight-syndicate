# Claude report, 14 December 2026

**Done (evening sprint, directives #040 to #047).**
- After the owner's message of 21:47: new camera in all four views, a countdown shot that keeps the car clear of the buttons, steering help for
  thumbs, half the light behind the car under nitro, clean asphalt below 100 km/h. TestFlight and store page: see PROJECT_STATE.md.
- After his messages of 22:57 to 23:45: a driver view with wheel and live speed display, walls, turns and drifts that matter, rivals that close up on
  a leader, longer police chases, a calmer mix, phone performance rules, no black streets. Details: FINAL_RELEASE_REPORT.md, "What changed last".
- The starter car has a new body, rear, lamps, glass and tyres. The first rival, the Lumessa, has a new tail, window frames, lamps and tyres.
- Lens, camera and road follow the speed; nitro is a short soft flame; stone streets keep their stones.
- Seven districts share one natural evening light; new people, taxis, shop names; new district pictures in the menus.
- The garage, the main menu and the HUD were tidied; faults found by the independent reviews and in the film were fixed.

**Not done or not proven.**
- Physical iPhone test: NOT RUN. Quality target 90: not met. The third independent review gave 66.7 (reviewer) and 64.2 (verifier) on average for 5be37f7d8; ChatGPT gave 83 for a film of the same code; a weighing of the whole game against other racers gave about 48 for 88bafc9a8.
- Not repeated on the final code: the long drive, 20 race loads, 60 windowed races and 16 mixed races (last results in TEST_RESULTS.md).
- Open faults: `docs/art/review/final_production/KNOWN_ISSUES.md`.

---

# Claude report

## Package 0: RC freeze and Gate 1, rounds 1-2 (2026-12-12)

**Done.** Each item has a commit; see EVIDENCE_INDEX.md.
- rc/v1.0 frozen at 89d60096. CI, Windows build, iOS compile build and career-bot are all green.
- Traffic head-on deadlock fixed, with a test.
- Hitch investigation: the 110-560 ms stalls reproduced only under concurrent agent load. A quiet rerun gave a max race frame of 49 ms. Soak instrumentation added.
- Garage rebuilt from scratch as an underground Istanbul workshop (garage_workshop.gd).
- New garage camera framing solver (garage_framing.gd), with a 30-car regression test.
- Garage UI split into 7 screens. Gold design system. Red panels removed.
- Aurelion source-model pass:
  - Hood bar removed.
  - Nose lamp units, flank surface, tail lamps, brakes and panel seams.
  - Pipeline rebuild reproduces the shipped GLBs, sha256-identical.
- Wall boards fade out where they would clash with HUD text (measured test).

**Not done or failing.**
- Gate 1 is REJECTED twice by the independent red team: 57, then 66. Round 3 is running. See TASK_QUEUE.md.
- No iPhone test: NOT RUN.

**For ChatGPT review:**
- PROJECT_STATE.md
- QUALITY_AUDIT.md
- The sheets in EVIDENCE_INDEX.md

Concrete questions:
1. Does the workshop direction match your intent?
2. Is the 80-85 % max-axis framing rule right, or do you want width-based framing?
3. The board-guard approach (fade boards per view) or fixed board placement?


## 2026-12-12 #016 status
Integration SHA 2501869e: local 1409/0. In CI, only test_garage_view_clear fails (CI only, being fixed). iOS build passes. Final pack: docs/art/review/final_rc/FINAL_RELEASE_REPORT.md. rc/v1.0-final not created until CI is green. iPhone NOT RUN. TestFlight for this RC waits for Berk's yes.
