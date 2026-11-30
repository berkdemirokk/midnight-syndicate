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
| 20 or fewer draws per car at LOD0 | PASS (main pass, 5 of 30 measured) | Main pass 17 → 10–11 after the wheel/tyre batching (`CAR_AUDIT.md`, draw batching section). The audit metric counts the studio mirror twice: 20–22. |
| LOD0 to LOD3 | FAIL | LOD0 to LOD2 only |

## Garage and UI
| Item | Status | Evidence |
|---|---|---|
| Real 3D garage: glass, city view, mezzanine, ceiling panels, red platform | PASS | `evidence/screens/garage_premium/after/` |
| Car at 55–60 % of the screen width | FAIL | about 52 % |
| Owner reference image comparison | BLOCKED | `Sokak İmparatorluğu: Noctra Cyclon Garajı.png` and `image(6).png` are not in the repo |
| Phone garage: no overlap | PASS | `evidence/screens/garage_premium/after/phone_overview.png` |
| Screen-by-screen premium pass (career, upgrades, settings, multiplayer, HUD, loading) | PASS (open items listed) | `docs/design/UI_PASS_S18.md`, `evidence/screens/ui_pass/before/` and `after/` |
| Results: defended and lost lines; city map under attack | PASS | `evidence/screens/results_defence/`, `city_under_attack/` |

## Driving and AI
| Item | Status | Evidence |
|---|---|---|
| Bogaz and championship resets −95 % | FAIL (−94 %) | `docs/design/CAREER_PLAYTHROUGH.md`, 67 → 4 over six races |
| Maslak Master resets | FAIL | 12 per race, open |
| 80-race protocol re-run after the fixes | NOT RUN | |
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
| Logic suite | PASS | 752 tests, 0 failed (fresh profile) |
| 80-race bot run, script errors | PASS | 0 errors (session 17) |
| Post-GO 30 s hitches | FAIL | about 600 specialisation compiles; the warm-up had no effect |
| iPhone FPS, p95/p99, thermal, memory, input latency | NOT RUN | no device |
| Garage draws (desktop) | PASS | High 256, Low 209 |

## Release
| Item | Status | Evidence |
|---|---|---|
| Windows package | PASS | `game/export/StreetEmpire_RC_2026-11-30_win64.zip` (before the brand pass) |
| iOS export (dry) | PASS | the Xcode project is written |
| iOS cloud build, signing, TestFlight | BLOCKED | owner tag and App Store Connect |
| Device test on iPhone | BLOCKED | owner |
| Privacy and licences | PASS | `THIRD_PARTY_LICENSES.md`, in-game credits |
