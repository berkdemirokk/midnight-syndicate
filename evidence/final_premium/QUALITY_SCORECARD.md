# Quality scorecard, 2026-12-07 (head 43772b1b)

Same rubric as QUALITY_GATE_REPORT.md (894969b9: 52.5/100 after the skeptic). Two Sonnet reviewers, read-only, on the
committed evidence (tod_tracks frames and sidecars, evidence/final_premium, evidence/car_surface). Neither ran the game.
The builder did not score.

| Area | Max | Independent | Adversarial |
|---|---|---|---|
| City and lighting | 25 | 13 | 13.5 |
| Vehicles, garage, UI | 40 | 22.5 | 22.5 |
| Physics/AI, performance | 35 | 18.5 | 19 |
| **Total** | 100 | **54** | **55** |

**Result: 54/100 (the lower of the two). Target 90: NOT MET.**

Points both reviewers took off:
- Paint: 24 of 30 cars fail the noise gate (p99 <= 9 deg), 5 of 6 heroes. The waviness is in the licensed source meshes
  (evidence/car_surface/diagnosis.md, source vs LOD0). Replacement sources wait for the owner's download.
- Side districts (Taksim, Nisantasi, Dolapdere, Yildirim) on Low: flat facades, blocky windows, shared kit.
- No iPhone measurement (NOT RUN). Every performance number is desktop RTX 5060 Ti.
- Race start: the player is 4th-5th at 10 s. The adversarial reviewer saw gear 1 at 89 km/h in yildirim_night_low.
- CI last green on f5ea1f3a, behind head.

Reviewer error noted by the lead: the adversarial reviewer judged garage framing from garage_premium_sheet.jpg (the
baseline before 8142a367); garage_framing_after_sheet.jpg is the current state. The score was not changed for it.

Biggest gains named by both: iPhone measurement +4 (owner device), new hero bodies +3 (owner download), district facade
relief on Low +3, Maslak wet wash and golden RANGE_BROKEN +2, race start / gear readout / green CI +1.5-2.
