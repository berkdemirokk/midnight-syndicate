# Independent review of final/citylook (3adb6b157), 2026-12-14

Verdict: accept_with_fixes. Core claim holds. No blockers in code. Fixes are follow-ups listed below.

## What I ran
- Diff base a0d0a2bfb..HEAD: 24 files, 13 game files. No file outside the lane list (street_fronts/*.gdshader are in the WHERE list; no street_fronts/*.gd, vehicles, ui, race, project.godot, run_tests.gd touched). No test file edited, no assertion changed, no timeout or cap changed, no new asset, no secret.
- Tests (headless, 19 files incl. all author-named plus photo_fronts, water, fx, post_fx): "== 97 tests, 0 failed ==".
- GPU runner, this worktree, tod_tracks bogaz sunset,night: sunset COUNTS 184/362154 (baseline 184/359292, +0.8 % prims), night 187/362546 (baseline 187/362546). Both within +3 %. Frames look as the committed "after" frames.
- Taksim night --at=4, this tree vs aaa-int: mean abs pixel difference 41.9 (0-255). Not a fault: the frames are wall-clock, car and camera offset differ, and the author changed the Taksim and Galata headlight beam on purpose (disc gone, road dimmer left and bottom). Scene otherwise identical; counters 276/283407 vs 276/283387.
- Runner: the first branch run (sunset+night in one process) was killed at 6.32 GB, the first Taksim branch run at 6.15 GB (rc=91). Reruns singly passed at 3.1 and 2.8 GB. The cap counts every Godot on the PC, so cause is unproven; the High Bogaz track alone sits at 4 to 5 GB.

## Targets as I see them
1. Sunset: real gain over baseline (blue-violet sky, visible disc in gameplay and street views, neutral road with one warm streak). Still weak: the whole frame now leans cold blue-teal, the sky reads dusk rather than golden hour, the left red house in the tod_tracks frame is a near-black shaded face with black windows, and clouds are not clearly lit.
2. Night road: no black mirror, aggregate and lane paint visible. In tod_tracks the road is a large flat dark-grey field with a faint fan-shaped reflection streak; correct but dull. Small clipped lamp cores remain.
3. Headlight pool: soft and much weaker, still a visible oval in the low view. Met.
4. Night buildings: mosque and left hall now warm white, good. The right-hand restaurant row is still strongly orange-amber; the "not uniformly orange" target is only partly met.
5. Day asphalt: neutral grey, met (author numbers 131,130,103 to 103,102,102). The richer day sky was not done.

## Findings
- minor, game/world/istanbul_bogaz/bogaz_waterfront.gd: sets PostFx split tone and street-front emit_* uniforms from outside their owners. If another lane renames them the Bogaz tuning silently stops. Fix: re-capture bogaz night after merging the photo_fronts lane.
- minor, game/shaders/post_grade.gdshader: Bogaz split tone is lost on the Low preset (post pass hidden). Performance-mode phones get a different look. Fix in game/fx/post_fx.gd (not this lane).
- minor, sunset left house too dark: raise shade fill on Ortakoy facade at sunset.
- minor: no test pins TimeOfDay.track_headlights or the neutral shader defaults. Add pins (scratch checks exist).
- process: 8 look passes plus extras exceeded the budget; Low and Medium sunset/night have no baseline frames; no iPhone numbers. Author reports this honestly.
- Other tracks: Galata, Taksim, Maslak fronts still orange; Galata/Taksim headlight and road changed intentionally.
