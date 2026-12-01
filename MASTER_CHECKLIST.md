# Master checklist

**Status values:** PASS, FAIL, BLOCKED (needs the owner or outside access), NOT RUN.

**Last update:** 2026-12-01, build `d4020e71` (round 4 and the Ortakoy hillside fix merged). Desktop numbers come from Windows 11 with an RTX 5060 Ti and are never iPhone numbers.

## Quality gate
| Item | Status | Evidence |
|---|---|---|
| 90/100 independent score | FAIL (55/100) | `QUALITY_GATE_REPORT.md`: 3 reviewers 54, after skeptics 55 |

## Vehicles and brands
| Item | Status | Evidence |
|---|---|---|
| 30 catalog cars, licensed or own models | PASS | `THIRD_PARTY_LICENSES.md`, `ASSET_MANIFEST.json` (942 records, 0 failing) |
| 7 fictional makers, ids unchanged | PASS | `game/vehicles/car_brands.gd`, `test_car_brands` |
| Brand names cleared as trademarks | BLOCKED | owner search (B18) |
| 20 or fewer draws per car at LOD0 | PASS (30 of 30) | `evidence/screens/car_audit/`, max 20 |
| LOD0 to LOD3 | PASS | `test_car_lod3` |
| 30-car catalog image | PASS | `docs/release/car_catalog_30.jpg` |
| Distinct silhouettes and photoreal materials | FAIL | reviewer: 4 Gallatin cars share one body, 6 vintage Lodos cars, mobile-grade materials |

## Garage and UI
| Item | Status | Evidence |
|---|---|---|
| Phone garage: car 55-60 % of width, no nose overlap | PASS | round 2 lane `garage-shato`: 56.6 % at 16:9, no overlap at 19.5:9 |
| Garage hero store frame clean | PARTLY | sill sawtooth, clipped card, thumbnail and logo fixed in round 4; soft door patches and faint old livery on the repainted car remain |
| Owner reference image comparison | BLOCKED | images not in the repo (B19) |
| Store screenshots from the final build, TR and EN | PASS (36 of 36) | `docs/release/screenshots/` (01-04, 06 from `3230e15e`; 05, 07, 08, 09 from round 3) |
| EN percent format `12%` | PASS | `test_hud_percent_lang` |
| Store screenshots approved | BLOCKED | owner (RELEASE_CHECKLIST step 26) |
| Privacy and support pages | PASS | published 2026-12-01, About buttons (B22) |
| Multiplayer off in release | PASS | `NetConfig.ENABLED = false` |

## Driving and AI
| Item | Status | Evidence |
|---|---|---|
| Career completes on a fresh profile | PASS (bot) | `evidence/playthrough/career_bot_final.json`: 52 races, 4 districts, blocked [] |
| Stuck resets −95 % per race | PASS (bot) | 0 in 52 races (was 4.26 per race) |
| 6 m teleports −95 % per race | PASS (bot) | 0 in 52 races (was 1.76 per race) |
| Same run on the head build | PASS (bot) | `evidence/playthrough/career_bot_head.json` at `3dfbed50`: 65 races, 0 blocked, 2 stuck, 0 teleports, 0 errors |
| Galata start clean | PASS | traced: no crash, player braking in first gear for a bend (`test_galata_start`) |
| Boss balance | BLOCKED | owner decision (B20) |
| Human playtest | NOT RUN | owner |

## Audio
| Item | Status | Evidence |
|---|---|---|
| Music pumping, engine pitch | PASS (measured) | `docs/design/AUDIO_MEASURED.md` |
| Human listening test | NOT RUN | owner |

## City and lighting
| Item | Status | Evidence |
|---|---|---|
| 4 tracks x day/sunset/night captured High and Low on the head build | PASS (captured) | `evidence/screens/final_r3/` |
| City night Low road | PASS | patch and wedge gone (`evidence/screens/r4_sunset_low/sbs_city_low.jpg`) |
| Bogaz night Low road | FAIL | orange-brown sheet |
| City and Maslak sunset distinct from night | PASS | `sbs_maslak_high.jpg`, `sbs_city_low.jpg` |
| Kerbs and road edges free of folds | PASS | `test_kerb_geometry`; the bending was the rain-on-lens effect, removed from races |
| Ortakoy hillside grounded in store frame 01 | PASS | `evidence/screens/r5_hillside/`, frame 01 re-shot TR/EN |
| Galata tower, tram and Bogaz bridge visible in race | PASS | round 3 lane `landmarks`, `06_galata_sunset.png` |
| Neon Wharf reads as a port | FAIL | reviewer: no port read in the chase frame |

## Performance and stability
| Item | Status | Evidence |
|---|---|---|
| Logic suite | PASS | 828 tests, 0 failed on `d4020e71` (`evidence/test_results.json`) |
| Post-GO hitches −95 % | FAIL (−56 %) | `docs/design/HITCHES.md` round 3, same-commit cold runs |
| Draw and primitive budgets | PASS per frame / FAIL total peak | `GRAPHICS_BENCHMARK.md`, counter choice open |
| 60/30 FPS modes, dynamic resolution | PASS (desktop) | `test_perf_modes`, `GRAPHICS_BENCHMARK.md` |
| iPhone FPS, thermal, memory, input latency | NOT RUN | no device (B2) |

## Release
| Item | Status | Evidence |
|---|---|---|
| Windows package | PASS (built, pack smoke-tested) | `final_build/STREET_EMPIRE_FINAL_WIN64.zip`, 438 650 761 bytes, SHA256 `f35e92f43e03f7e647e369039a213a4a77055aec0d031b54320f7941427ec3c0`, from `d4020e71`. The exe itself is blocked by Smart App Control on the dev PC (B9) |
| iOS export (dry) | PASS | `final_build/ios/StreetEmpire.xcodeproj` (47 files), temporary Team ID reverted, nothing signed or uploaded |
| 60 s gameplay video | PASS (with limits) | `docs/release/STREET_EMPIRE_gameplay_60s.mp4` (1080p30, 60 s, no traffic, re-recorded on `3dfbed50` without lens drops, SHA256 `d05b34a2...d41b`), not in git |
| iOS cloud build, signing, TestFlight | BLOCKED | owner tag, Team ID (B7), App Store Connect |
| Device test on iPhone | NOT RUN | no device (B2) |
| Privacy and licences | PASS | `THIRD_PARTY_LICENSES.md`, in-game credits |
