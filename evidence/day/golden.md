# Golden compare: bogaz_night and galata_night road_near (2026-12-07)

Command: golden_compare.gd --manifest=evidence/golden/manifest.json --candidate=<frames>. Before and after frames come from
one tod_tracks --tracks=maslak,bogaz,galata --tods=night --preset=high run each (RTX 5060 Ti, lighting_valid true on all).
Reports: evidence/day/maslak_wet/golden_before/golden_report.json and golden_after/golden_report.json.

| frame | golden road_near luma_mean | range | before | after |
|---|---|---|---|---|
| bogaz_night | 0.0585 | [0.0085, 0.1085] | 0.1383 BROKEN | 0.1445 BROKEN |
| galata_night | 0.4617 | [0.4117, 0.5117] | 0.3904 BROKEN | 0.4040 BROKEN |

Also broken before and after: bogaz car, city and sky; galata car and city (not road). The only code change is Maslak-scoped
(TRACK_HOURS istanbul_maslak night), and the Bogaz and Galata sidecar render blocks are identical before and after.

## Why the range is broken: a stale golden, not one tone regression
1. The goldens were captured 2026-12-02 from e467d438 and 9bf7657e, before the desktop detail profile (dd3d99ea). Their
   known_weak field says building and prop LOD distances are the old phone values. The candidate uses desktop LOD.
   Bogaz: the candidate road is brighter because the wet mirror now reads the lit facades; the golden road is dark.
2. Framing differs. The chase shot is 10 s after GO on an autopilot race, so car and city regions land on other pixels
   (bogaz car luma 0.33 candidate vs 0.20 golden; galata car 0.48 vs 0.24). road_near samples a different part of the lane.
3. Run-to-run drift: the Maslak-only change moved bogaz road_near by 0.006 and galata by 0.014 between the runs, with
   identical render blocks. The bogaz gap (0.14 vs max 0.1085) is far larger than that drift.

Verdict: the bogaz_night and galata_night goldens do not describe this build (old LOD profile and old framing). The
ranges are not widened: that would hide real look changes. A re-baseline needs GPU frames from the owner's machine and
the owner's approval (docs/quality/GOLDEN_FRAMES.md, Re-baseline). Left open.

## Maslak change: time_of_day.gd TRACK_HOURS istanbul_maslak night, road_damp_reflect 0.55 -> 0.42
Before (evidence/day/maslak_wet/before.png): the damp right lane carried a warm mirror sheet across the lane. Patch
(1380,640)-(1560,760): mean 73.8, p10 48.6, p90 106.6. After (after.png): mean 56.8, p10 24.2, p90 93.7. Far lane
(1000,500)-(1180,560): 28.1 -> 23.1, dark, not milky. Puddle reflections stay defined on the left lane.
Limits: the after frame is at 00:09.90 and the before frame at 00:10.03, so car position differs slightly. The left-lane
streaks are still soft. This is a first step, not final premium.
