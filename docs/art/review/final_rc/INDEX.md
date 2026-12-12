# Final RC evidence index

Build a9326ab2 (aaa-int). Desktop RTX 5060 Ti, Windows. Not iPhone numbers. Captures via gpu_run.sh, one Godot at a time.

| # | Item | Result | Evidence | Defects |
|---|---|---|---|---|
| 1 | Main menu 1920x1080, 1334x750, TR/EN | PASS | menu 5 PNG; garage_sweep TR and EN 8 PNG+JSON each | 1334x750: "SATIN AL" clipped at right edge; desktop_orbit rear quarter looks hollow with dark patch |
| 2 | Flagships: Aurelion (bosfor_yildirim) overview/side/front/rear34; Kagero (noctra_sable); Lumessa (kestrel_vanta) | PASS (re-run) | item2_flagships/aurelion_bosfor_yildirim 5 PNG+JSON, rc=0, shots=5 errors=0; Kagero and Lumessa from item2_garage_flagships 15 PNG+JSON | Aurelion views verified as Aurelion. Front shot renders silver, others navy (lighting or paint, unverified). Old arden_ramjet files are Hardline (BLACKRIDGE), wrong car, not used for Aurelion |
| 3 | Access audit, 30 cars | PASS | 150 PNG+JSON (30 ids x 5 views), rc=0 first try | Most cars share one red paint. Lock state not visible in these shots |
| 4 | Paint or upgrade purchase | NOT RUN | garage_shop 4 PNG | Scenario shows confirm modal (demo_hatch, 8.000 TL) then cancels. No purchase applied |
| 5 | Longest continuous race | PASS (length) | 330.01 s, 2641 frames at 8 fps, bogaz track. JPG frames stay in evidence/screens/gameplay_reel | End card is loading screen. Frames not reviewed |
| 6 | 7 districts, day and night | FAIL | city_districts rc=93 twice (10 PNG); bogaz_districts PASS (11 PNG); tod_tracks rc=91 twice (10 PNG, 9 required present) | None seen in frames |
| 7 | Career start to reward | PASS | evidence_career 4 PNG, shots=4 errors=0 | None seen |
| 8 | Performance | PASS run, 5 of 10 frames invalid | ortakoy_benchmark rc=0, 10 PNG+JSON | Valid: street day fps 406.251 p99 4.987; gameplay day 331.263 / 4.449; mosque day 596.789 / 2.635. Day hero, day car34, night hero, night car34, night street captured loading card, so those rows are invalid. Likely timing: shots fire 40 frames after load, before the race is ready. No wait arg exists (only --tod, --car; fixed SETTLE_FRAMES=40), so not re-run. Recorded as scenario defect. JSON has no memory field; runner peak working set 3,210,460 KB |

Review method: every PNG was viewed except item 3 (30 car contact sheets) and the bogaz and waterfront frames (contact sheets). Interrupted only on double failures as instructed.
