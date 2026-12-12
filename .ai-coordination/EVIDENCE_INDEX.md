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
