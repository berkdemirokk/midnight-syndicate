# Master checklist

**Status values:** PASS, FAIL, BLOCKED (needs the owner or outside access), NOT RUN.

**Last update:** 2026-11-30, session 18. Desktop numbers come from Windows 11 with an RTX 5060 Ti and are never iPhone numbers.

## Vehicles and brands
| Item | Status | Evidence |
|---|---|---|
| 30 catalog cars, licensed or own models | PASS | `THIRD_PARTY_LICENSES.md`, `ASSET_MANIFEST.json` (797 records, 0 failing) |
| 7 fictional makers, all 30 cars renamed, ids unchanged | PASS | `game/vehicles/car_brands.gd`, `test_car_brands`, `docs/design/VEHICLE_BRANDS.md` |
| Brand names cleared as trademarks | BLOCKED | Web check only; the owner needs a TURKPATENT/EUIPO/USPTO search |
| Vector emblems and wordmarks per maker | PASS | `game/assets/branding/brands/*.svg`, `docs/design/brands/all_brands.png` |
| 3D emblem decals on every car | PASS | `CarBadge`, `evidence/screens/brand_ui/badge_*_closeup.png` |
| Brand names in garage, cards, buy dialog, menu, loading | PASS | `evidence/screens/brand_ui/`, `evidence/screens/garage_premium/after/` |
| Store screenshots with the new names | PASS | `docs/release/screenshots/iphone_6_1*`, `iphone_6_9*` regenerated with the harness (TR and EN) |
| 4-angle engine renders per car | PASS | `evidence/screens/car_audit/`, `docs/design/CAR_AUDIT.md` |
| Visual quality per car | PASS | 30/30 (`CAR_AUDIT.md`). The `kestrel_revenant` roof hole is fixed: LOD0 glass budget 12000 for this car. |
| 20 or fewer draws per car at LOD0 | FAIL (28 of 30) | All 30 measured on the audit metric (`CAR_AUDIT.md`): 28 at 20 or fewer after the shared front/rear tyre MultiMesh; `noctra_titan` and `noctra_regent` stay at 21. |
| LOD0 to LOD3 | PASS | LOD3 (~2.3k tris, 3 materials) for all 30 cars from 140 m, +4.3 MB; distance captures at 130/150 m, `test_car_lod3` |

## Garage and UI
| Item | Status | Evidence |
|---|---|---|
| Real 3D garage: glass, city view, mezzanine, ceiling panels, red platform | PASS | `evidence/screens/garage_premium/after/` |
| Car at 55–60 % of the screen width | FAIL (desktop PASS, phone FAIL) | Desktop 55.8 %, phone 48.8 % (projected mesh extent, `garage_premium` CARWIDTH); phone limited by the stat grid and collection strip |
| Owner reference image comparison | BLOCKED | `Sokak İmparatorluğu: Noctra Cyclon Garajı.png` and `image(6).png` are not in the repo |
| Phone garage: no overlap | PASS | `evidence/screens/garage_premium/after/phone_overview.png` |
| Screen-by-screen premium pass (career, upgrades, settings, multiplayer, HUD, loading) | PASS (open items closed except phone garage width) | `docs/design/UI_PASS_S18.md`, `evidence/screens/ui_pass/before/` and `after/` |
| Results: defended and lost lines; city map under attack | PASS | `evidence/screens/results_defence/`, `city_under_attack/` |

## Driving and AI
| Item | Status | Evidence |
|---|---|---|
| 80-race protocol: stuck resets −95 % per race | FAIL (−86.2 %) | `evidence/playthrough/career_bot_s18c.json`: 4.26 → 0.59 per race (49 in 83 races). 30 of the 49 are in the 7 drift races; without them −94.1 %. |
| 80-race protocol: teleports −95 % per race | PASS (6 m metric, −95.2 %) | 1.76 → 0.084 per race (7 in 83). A new direct reset count gives 23 (0.28 per race); it has no baseline. |
| Career ladder completes | FAIL | `wharf_endurance` and `drift_bogaz` stay blocked for the bot; `maslak_duel` now passes (boss 0.92) |
| 80-race protocol re-run after the fixes | PASS (run) | 83 races, fresh profile, `--skill=0.97`, same rules as the baseline (6 tries per event) |
| Player handling unchanged by the AI fix | PASS | `arcade_car.gd` untouched; handling tests pass |

## Audio
| Item | Status | Evidence |
|---|---|---|
| Music pumping | PASS (measured) | `docs/design/AUDIO_MEASURED.md`: deepest dip 12.1 → 5.1 dB |
| Engine pitch against rpm | PASS (measured) | median 6.9–8.8 cents, 99 % within 60 cents |
| Human listening test | NOT RUN | owner |

## Performance and stability
| Item | Status | Evidence |
|---|---|---|
| Logic suite | PASS | 756 tests, 0 failed (car branch, local fresh profile); merged head: see PROGRESS.md / CI |
| City day/sunset/night per track | FAIL | `docs/design/CITY_TOD_AUDIT.md`: City 4/4 FAIL, Galata 4/4 FAIL, Bogaz 3 FAIL, Maslak sunset FAIL. Sign plates fixed, sunset road partly. |
| Post-GO hitches fixed | FAIL | `docs/design/HITCHES.md`: 851 compiles in 30 s after GO measured; cause not attributed; warm-up work stopped unmeasured |
| 80-race bot run, script errors | PASS | 0 errors (session 17) |
| Post-GO 30 s hitches | FAIL | about 600 specialisation compiles; the warm-up had no effect |
| iPhone FPS, p95/p99, thermal, memory, input latency | NOT RUN | no device |
| Garage draws (desktop) | PASS | High 256, Low 209 |

## Release
| Item | Status | Evidence |
|---|---|---|
| Windows package | PASS (built, not launched) | `game/export/StreetEmpire_RC_2026-11-30b_win64.zip` (420 MB, after the brand, UI, LOD3 and city merges, commit 614296ea). Not launched: Smart App Control blocks unsigned exes on the dev PC (B9). |
| iOS export (dry) | PASS | the Xcode project is written |
| iOS cloud build, signing, TestFlight | BLOCKED | owner tag and App Store Connect |
| Device test on iPhone | BLOCKED | owner |
| Privacy and licences | PASS | `THIRD_PARTY_LICENSES.md`, in-game credits |
