# Final release report: STREET EMPIRE 1.0 RC (2026-12-12)

**Verdict: NOT READY for App Store release.**
- One CI test fails on the integration SHA (garage camera view, CI only).
- There has been no real iPhone test.
- The owner rule is "no App Store release below an independent score of 90".

`rc/v1.0-final` is created only when every check is green.

## Integrated in this RC (2501869e)
- Save failure is no longer silent: signal, one notice in TR/EN/ES/CA, last good save kept, retry (d7487498, 6c37545e).
- Garage camera framing: the test runner no longer inherits the player's settings; wide-lens fallback; root pitch +2 deg (653aa19b).
- Garage room: bay, columns, jack and creeper moved out of the preset views (5e7cba18).
- Cars: Kagero and Lumessa hero bodies (947a7306, 98ef9493).
- UI: BUY pill and upgrade rows fit at 1334x750; an audit of 11 screens x 4 sizes x TR/EN/ES/CA found 122 violations, all fixed (426c507a, 9f3bc920).
- Memory: per-track material, tree and rail caches are released when a different track loads (2501869e).
- Purchase flow regression test (cb8f92dd).
- Licence rule: credited OFL-1.1 fonts allowed (owner decision).

## Checks
| Check | Status |
|---|---|
| Local logic tests, 4 shards | **1409 / 0 failed** |
| CI logic tests | shard 0 pass, shard 3 one failure; shards 1 and 2 in progress |
| Asset validation | pass |
| City matrix | pass (5 of 6 done at writing) |
| iOS build (no upload) | pass |
| Windows build, career-bot | running at writing |
| Memory, 8 tracks day+night | 16/16 races, 0 errors, peak 4.5 to 5.5 GB desktop; ten tracks in one process still hits 6.0 GB (open risk) |
| Mobile UI audit | 0 violations (test) |
| Purchase and economy | headless tests pass |
| Save failure and retry | tests pass |
| Red team | no P0; P1s closed or by owner rule |
| Real iPhone | **NOT RUN** |

## Reports
MEMORY_REPORT.md, PERFORMANCE_REPORT.md, TEST_RESULTS.md, RED_TEAM_REPORT.md, KNOWN_ISSUES.md, BUILD_EVIDENCE.md, INDEX.md.

## Next
1. Fix the CI-only garage view test.
2. Re-run CI once; create `rc/v1.0-final` when it is green.
3. TestFlight upload only with the owner's yes.
4. Real iPhone test.
5. Visual quality pass (open highway and bridge vista, golden hour, wet roads), which the owner asked for after this RC.
