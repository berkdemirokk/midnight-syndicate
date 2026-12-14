# Final production candidate: evidence index (2026-12-14)

Candidate code b7ab853bc, release branch `rc/v1.0-final-production`. It differs from 5be37f7d8 in the camera (all views, the countdown shot, a new driver view with wheel and live speed display), in driving, race
tension, sound, phone performance settings and street look (the last two hours, list "What changed last" in FINAL_RELEASE_REPORT.md).
In `final_frames/`, `phone_*` are from the last two commits, `new_camera_*` and `store_page` show the same chase camera on 3d92955ea and f21b33e90; the other sheets are from 5be37f7d8 and show the old one. Every picture comes from the capture harness on the development
PC (Windows 11, RTX 5060 Ti, desktop). None is from an iPhone.

| Document | What it answers |
|---|---|
| FINAL_RELEASE_REPORT.md | Is the candidate ready, what is in it, what blocks the release |
| TEST_RESULTS.md | What ran on the final code, what ran only on earlier code, what did not run |
| BUILD_EVIDENCE.md | Workflow runs for the exact commit |
| KNOWN_ISSUES.md | Everything we know is wrong or unproven |
| RED_TEAM_REPORT.md | Independent scores in three rounds; full findings in `redteam/` |
| MEMORY_REPORT.md, PERFORMANCE_REPORT.md | Working set and frame time: eight races in a row on 5be37f7d8, 20 race loads on the code of the morning |

| Folder | Content |
|---|---|
| `final_frames/` | The last code in the iPhone's shape: driver view on the final code, Galata by day and the police chase one commit before it. The final camera: old and new side by side, the four views, the countdown, the store screenshots. From 5be37f7d8: the film of the first two minutes, the speed film, first race, starter car, garage, city by day, sunset and night, menus, HUD |
| `pack_check/` | What the exported package of the final code contains and starts, with the script that checks it |
| `sprint/` | One note and one before and after sheet for each work package of the evening |
| `redteam/` | The findings of the independent reviewers |
| `pursuit/` | Root cause of the pursuit stalls, 100 headless repetitions before and after, review |
| `photo_fronts/` | The warning at photo_fronts.gd:357 (not reproduced) |
| `probes/` | Engine probes: the seven texture RIDs at exit, the timer of hidden windows |
| `loop/`, `ui/` | Audits of the game loop and of the screens in four languages (morning of 14 December) |
| `flagships/`, `aurgeo/`, `cargeo/`, `lumfix/`, `cars/`, `garage_final/`, `garage_dark_paint/`, `matfix/`, `racepaint/`, `city/`, `lamp_regression/` | Work and reviews of the morning. The Kagero pictures in them show the old body |
