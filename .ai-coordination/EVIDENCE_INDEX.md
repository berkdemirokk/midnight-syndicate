## 14 December 2026 · Final production candidate b7ab853bc

Everything is listed in `docs/art/review/final_production/INDEX.md`. All pictures and films are real captures from the development PC
(RTX 5060 Ti, desktop). None is from an iPhone.

| Workflow | Run | Commit | Jobs passed | Result | Started (TRT) | Duration |
|---|---|---|---|---|---|---|
| ci | [49390755395](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390755395) | b7ab853bc | 11 of 11 | **success** | 23:56 | 28 min |
| career-bot | [49390966235](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390966235) | b7ab853bc | 1 of 1 | **success** | 23:57 | 65 min |
| build-windows | [49390972227](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390972227) | b7ab853bc | 1 of 1 | **success** | 23:57 | 35 min |
| build-ios (manual, macOS) | [49390755243](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390755243) | b7ab853bc | 1 of 1 | **success** | 23:56 | 22 min |

| Workflow | Artifact | Size | Kept until | SHA-256 of the ZIP (GitHub) |
|---|---|---|---|---|
| career-bot 49390966235 | `career-bot-b7ab853bcc61c62c9e8c66884a3c1043869a9f26` | 193 KB | 2026-12-19 | 35c5c6a50b2d0f79 |
| build-windows 49390972227 | `windows-build-b7ab853bcc61c62c9e8c66884a3c1043869a9f26` | 667 MB | 2026-12-19 | f9764435ef08cdf6 |

---

## 13 December 2026 · Production update through 8aa02f5d

Branch production/asta3-2026-12-13 from 96e98e38. This entry supersedes earlier status below. No main or RC changes. No TestFlight upload.

See docs/art/review/asta3/Cars-Comparison.jpg and Coast-Comparison.jpg, previous 23f206e5 on left and revised captures on right. Earlier GPU CSV files in that directory are historical. Current local delivery uses outputs/QA-Verified.zip, GPU-final.csv, Drive.csv and Bogaz-final.mp4. Check outputs/Handoff.md for completed runs and exact SHA.

---

## 13 December 2026 · ASTA 3 follow-up

- [career-bot](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089171449) in_progress
- [build-windows](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089169085) in_progress
- [ci](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089167696) in_progress
- [build-ios (manual, macOS)](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089166842) success

Local QA-Final.zip contains verbose logs and original frames. See docs/art/review/asta3/GPU-5s.csv.

<!-- prior checkpoint -->
## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

- garage_fixed — == 14 tests, 0 failed ==
- pregarage — [CAPTURE] scenario=garage_aaa shots=15 errors=0 exit=0
- postgarage — [CAPTURE] scenario=garage_aaa shots=15 errors=0 exit=0
- precoast — [CAPTURE] scenario=ortakoy_benchmark shots=5 errors=0 exit=0
- postcoast — [CAPTURE] scenario=ortakoy_benchmark shots=5 errors=0 exit=0
- reel — CityBuilder: roadside { "bollard": 687, "delineator": 24 }
- [build-windows](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032100648) in_progress
- [ci](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032098058) in_progress
- [blender-assets](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097948) in_progress
- [build-ios (manual, macOS)](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097643) in_progress
- [career-bot](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097945) in_progress

<!-- earlier -->
# Evidence index

Every image listed is a real in-game GPU capture from the capture harness, taken on the dev PC (RTX 5060 Ti, desktop). None is from an iPhone.

The exception is the owner concept image docs/art/OWNER_TARGET_GARAGE_2026-12-12.png. It is AI concept art, a style reference only, and not a render.

## CI / builds
| What | Run | Commit | Result |
|---|---|---|---|
| ci | 48980037122 | 89d60096 (rc/v1.0) | success |
| build-windows | 48980048802 | 89d60096 | success (artifact: Windows ZIP) |
| build-ios (compile, no upload) | 48980051714 | 89d60096 | success |
| career-bot | 48976798792 | 09973bb8 | success |

## Gate 1 evidence (branch visual/aaa-overhaul)
| Item | Path | Commit |
|---|---|---|
| Competitor acceptance bar | docs/research/COMPETITOR_BAR_2026-12-12.md | this commit |
| Red team R1 / R2 | docs/art/review/GATE1_REDTEAM_2026-12-12.md, GATE1_REDTEAM_R2_2026-12-12.md | this commit |
| Camera framing sheet + car-change strip | docs/art/review/aaa_camera/merged_sheet.jpg, merged_car_change_strip.jpg | 82487f00 |
| Workshop garage, rounds 5-6 | docs/art/review/aaa_garage/workshop_r5_phone_sheet.jpg, workshop_r6_phone_sheet.png | 1e1e00f3, 4d198f85 |
| Aurelion before/after | docs/art/review/aaa_cars/aurelion_before_after.jpg | 68ae6b1b |
| UI screens round 2 | docs/art/review/aaa_ui/gate1_r2_garage_1334_tr.jpg, gate1_r2_garage_2556_tr.jpg | e0151111 |

## Tests at the last integration (0b200e6e, local headless)
- Garage, UI and shop set: 40 tests, 0 failed.
- Car set (wave12_heroes, car_lod3, car_paint_surface, car_licensed, car_validation): 0 failed.
- Garage camera framing test: 30 cars × 7 screens × 4 sizes, ~32k checks, all inside the free rect.
- Board-vs-HUD test: 0 overlaps.
- ASSET_MANIFEST validate: 1779 records, 0 failing.

## Performance (desktop proxy, NOT iPhone)
- Garage, phone profile: max 300 draws, 182k primitives, min 215 fps.
- RC race, Low preset, 7 districts: p50 16.0-16.6 ms, p99 31.1-31.5 ms. Load 3.5-8.0 s; Taksim is slowest at 8.0 s.
Local review assets in docs/art/review/asta3 include GPU.csv and Before-After.jpg (left baseline, right integration). Static coast views captured the loading overlay and are excluded from visual acceptance.
