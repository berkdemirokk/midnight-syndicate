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
