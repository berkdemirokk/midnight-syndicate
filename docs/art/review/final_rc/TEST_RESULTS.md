# Test results: final RC (2026-12-12)

The integration SHA is **2501869e** (branch `visual/aaa-overhaul`, local `int-tmp`).

## Local, headless (Windows dev PC), English defaults
| Run | Tests | Failed |
|---|---|---|
| shard 0/4 on 4cc551a1+ (before the last memory fix) | 354 | 0 |
| shard 1/4, same | 394 | 0 |
| shard 2/4, same | 348 | 0 |
| shard 3/4, same | 312 | **3** (exit-time cache clear: test_flow_e2e null material, test_time_of_day night restore, test_track_release rail_panels). Fixed in 2501869e. |
| shard 3/4 on 2501869e (memory agent) | 313 | 0 |
| **all 4 shards on 2501869e (lead)** | **354 / 394 / 348 / 313 = 1409** | **0** |
| camera agent, 4 shards on 653aa19b | 379 / 375 / 343 / 300 | 0 |
| asset validate (77c24e86) | 1779 records | 0 failing |

## New tests in this RC
`test_save_failure` (signal, notice, silence on success, last good save kept, retry), `test_modify_purchase_flow` (price, level, tuned spec, persistence, insufficient cash, max level), `test_track_release` (cross-track caches, same-track reuse), `test_garage_view_clear`, `test_ui_fit::test_audit_every_critical_screen` (11 screens x 4 sizes x TR/EN/ES/CA; text clip, safe rect, 44 pt touch), BUY pill and upgrade-row fit at 4 sizes x 4 languages.

## CI on 2501869e
See BUILD_EVIDENCE.md for the run ids and conclusions.

## Not run
- Real iPhone test: **NOT RUN**.
- `test_flow_e2e` alone fails locally ("loading card did not hand over to the race"), both before and after the memory fix; it passes inside its shard and in CI.
