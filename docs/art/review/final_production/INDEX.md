# Final production candidate: evidence index (2026-12-14)

Candidate code 3d73a46b1 on `production/final-2026-12-14`. Every picture comes from the capture harness on the development
PC (Windows 11, RTX 5060 Ti, desktop). None is from an iPhone.

| Document | What it answers |
|---|---|
| FINAL_RELEASE_REPORT.md | Is the candidate ready, what is in it, what blocks the release |
| TEST_RESULTS.md | Every test run on the candidate, with numbers and what was not run |
| PERFORMANCE_REPORT.md | Frame time, load time, cost of a frame |
| MEMORY_REPORT.md | Working set and resource trend over 20 race loads |
| RED_TEAM_REPORT.md | Independent audit in twelve categories, with scores; full findings in `redteam/` |
| KNOWN_ISSUES.md | Everything we know is wrong or unproven |
| BUILD_EVIDENCE.md | Workflow runs and artifacts for the exact commit |

| Folder | Content |
|---|---|
| `final_frames/` | Contact sheets of the candidate: cars, garage, city by day, sunset and night, seven districts, menus, HUD |
| `flagships/` | The four flagship cars before and after; `flagships/directive_036/` is the last round |
| `aurgeo/`, `cargeo/`, `lumfix/` | Body revisions of the Aurelion, the Kagero and the Lumessa, with reviews |
| `cars/`, `garage_final/`, `garage_dark_paint/`, `matfix/`, `racepaint/` | Garage light, paint, rims, carbon, exhaust; notes, measurements, reviews |
| `city/`, `lamp_regression/` | Bosphorus and Ortakoy look, Low preset tone, lamp check in the other districts |
| `pursuit/` | Root cause of the pursuit stalls, 100 headless repetitions before and after, review |
| `photo_fronts/` | The warning at photo_fronts.gd:357 |
| `loop/` | Audit of the whole game loop, 21 points |
| `ui/` | Audit of the screens in four languages, fixes and review |
| `probes/` | Engine probes: the seven texture RIDs at exit, the timer of hidden windows |
