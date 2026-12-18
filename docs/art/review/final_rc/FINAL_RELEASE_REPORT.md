# Final release report: STREET EMPIRE 1.0 RC (2026-12-12)

**Verdict: release candidate `rc/v1.0-final` = b0a3134a, all CI green. NOT approved for the App Store.**
- There has been no real iPhone test (NOT RUN).
- The owner rule is "no App Store release below an independent score of 90".
- A TestFlight upload of this RC needs the owner's yes.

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
| CI on b0a3134a (run 49018056519) | **all green**: 4 logic-test shards, asset validation, 6 city-matrix jobs |
| Asset validation | pass |
| City matrix | pass, 6 of 6 |
| iOS build (no upload) | pass |
| Windows build, career-bot | pass on 2501869e (49014355637, 49014322789); re-run on rc/v1.0-final: 49021816635, 49021819871 |
| Memory, 8 tracks day+night | 16/16 races, 0 errors, peak 4.5 to 5.5 GB desktop; ten tracks in one process still hits 6.0 GB (open risk) |
| Mobile UI audit | 0 violations (test) |
| Purchase and economy | headless tests pass |
| Save failure and retry | tests pass |
| Red team | no P0; P1s closed or by owner rule |
| Real iPhone | **NOT RUN** |

## Reports
MEMORY_REPORT.md, PERFORMANCE_REPORT.md, TEST_RESULTS.md, RED_TEAM_REPORT.md, KNOWN_ISSUES.md, BUILD_EVIDENCE.md, INDEX.md.

## Next
1. CI-only garage failures fixed in d0f3897d (rear 3/4 max distance 7.5 m; the cause was the empty CI profile).
2. `rc/v1.0-final` created at b0a3134a.
3. TestFlight upload only with the owner's yes.
4. Real iPhone test.
5. Visual quality pass (open highway and bridge vista, golden hour, wet roads), which the owner asked for after this RC.
