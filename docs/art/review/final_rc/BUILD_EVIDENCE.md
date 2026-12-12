# Build evidence: final RC (2026-12-12)

**`rc/v1.0-final` = b0a3134a.** CI run 49018056519 on b0a3134a: **success** (logic tests shards 0 to 3, asset-validation, city-matrix x6). Builds dispatched on rc/v1.0-final: build-ios 49021813364 (upload=false), build-windows 49021816635, career-bot 49021819871.

## Earlier SHA 2501869e

Integration SHA **2501869e** on `visual/aaa-overhaul`. Every run below is a GitHub Actions run on the public repo (standard runners, no cost).

| Workflow | Run | Result |
|---|---|---|
| build-ios (compile/export only, upload=false) | 49014358776 | **success** |
| build-windows | 49014355637 | see FINAL_RELEASE_REPORT.md (was running when this file was written) |
| career-bot | 49014322789 | see FINAL_RELEASE_REPORT.md |
| ci: asset-validation | 49014323096 | success |
| ci: city-matrix (entitlement, career-bot-rules, barcelona-eixample, istanbul-districts, city-catalog) | 49014323096 | success |
| ci: logic-tests shard 0/4 | 49014323096 | success |
| ci: logic-tests shard 3/4 | 49014323096 | **failure: 1 of 313**, `test_garage_view_clear::test_no_room_geometry_between_camera_and_car` (18 preset poses: LiftPosts 201, RollCart 27, Locker 7, TrolleyJack 6). Passes locally (1409/0 on all four shards); a CI-only environment difference, under investigation. |

## Earlier builds
- TestFlight build 28: run 48997139452 on frozen `rc/v1.0` 89d60096, upload approved by the owner. The log shows "EXPORT SUCCEEDED" and "Uploaded StreetEmpire". App Store Connect processing was not checked independently.
- a9326ab2: build-windows 49004232227 success, build-ios 49004235465 success, career-bot 49000489573 success, blender-assets 49000489656 success, ci 49000489560 failure (4 garage tests; the language cause was fixed in 653aa19b).

## Not done
- No TestFlight upload of this RC: it needs the owner's approval.
- No real iPhone run: **NOT RUN**.
