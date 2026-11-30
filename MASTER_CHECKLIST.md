# Master checklist

**Status values:** PASS, FAIL, BLOCKED (needs the owner or outside access), NOT RUN.

**Last update:** 2026-11-30, session 19, final build `22f19dc6`. Desktop numbers come from Windows 11 with an RTX 5060 Ti and are never iPhone numbers.

## Vehicles and brands
| Item | Status | Evidence |
|---|---|---|
| 30 catalog cars, licensed or own models | PASS | `THIRD_PARTY_LICENSES.md`, `ASSET_MANIFEST.json` (827 records, 0 failing) |
| 7 fictional makers, all 30 cars renamed, ids unchanged | PASS | `game/vehicles/car_brands.gd`, `test_car_brands`, `docs/design/VEHICLE_BRANDS.md` |
| Brand names cleared as trademarks | BLOCKED | Web check only; the owner needs a TURKPATENT/EUIPO/USPTO search (B18) |
| Vector emblems and wordmarks per maker | PASS | `game/assets/branding/brands/*.svg`, `docs/design/brands/all_brands.png` |
| 3D emblem decals on every car | PASS | `CarBadge`, `evidence/screens/brand_ui/badge_*_closeup.png` |
| Brand names in garage, cards, buy dialog, menu, loading | PASS | `evidence/screens/brand_ui/`, `evidence/screens/garage_premium/after/` |
| 4-angle engine renders per car, final build | PASS | `evidence/screens/car_audit/` re-run on `22f19dc6`; all 30 cars, 4 angles looked at |
| 20 or fewer draws per car at LOD0 | PASS (30 of 30) | Audit metric (worst of 4 angles minus empty stage) on the final build: max 20, `noctra_titan` and `noctra_regent` 19 |
| LOD0 to LOD3 | PASS | LOD3 (~2.3k tris) for all 30 cars from 140 m, `test_car_lod3` |

## Garage and UI
| Item | Status | Evidence |
|---|---|---|
| Real 3D garage: glass, city view, mezzanine, ceiling panels, red platform | PASS | `evidence/screens/garage_premium/after/`, `s19/` |
| Car at 55–60 % of the screen width | PASS | Desktop 55.8 %, phone 55.4 % (`evidence/screens/garage_premium/s19/phone_overview.jpg`) |
| Owner reference image comparison | BLOCKED | The reference images were not attached and are not in the repo (B19) |
| Screen-by-screen premium pass | PASS | `docs/design/UI_PASS_S18.md` |
| Store screenshots from the final build | FAIL (28 of 32) | `docs/release/screenshots/iphone_6_9{,_en}`, `iphone_6_1{,_en}`: 28 regenerated; EN `02_ortakoy_night` and `07_career` (both sizes) are from the previous build |
| Multiplayer off in release | PASS | `game/net/net_config.gd` `ENABLED = false`; the Online button only shows with `--experimental-online` |
| Galata in the career and on the map | PASS | `district_map.gd` node 5, 5 Galata events; bot raced `galata_sprint`, `galata_circuit`, `galata_night` |

## Driving and AI
| Item | Status | Evidence |
|---|---|---|
| 80-race protocol run on the final build | PASS (run) | `evidence/playthrough/career_bot_s19.json`: 84 races, fresh profile, `--skill=0.97`, 0 script errors |
| Stuck resets −95 % per race | FAIL (−86.9 %) | 4.26 → 0.56 per race (47 in 84); 24 of them in 6 `drift_bogaz` tries |
| 6 m teleports −95 % per race | FAIL (−92.6 %) | 1.76 → 0.131 per race (11 in 84); direct reset count 16 |
| Career ladder completes | FAIL | `wharf_endurance`, `drift_harbour`, `maslak_duel` now pass; `drift_bogaz` (best 699) and `maslak_elite` (4th ×6) blocked |
| Boss skills fair and unchanged | PASS | 0.92/0.93/0.94 kept (owner values); the bot won all three in single runs |
| Player handling unchanged by the AI work | PASS | `arcade_car.gd` untouched; the lane-slack lag is bot-only (`career_bot.gd` `PLAYER_AI`) |

## Audio
| Item | Status | Evidence |
|---|---|---|
| Music pumping | PASS (measured) | `docs/design/AUDIO_MEASURED.md` |
| Engine pitch against rpm | PASS (measured) | `docs/design/AUDIO_MEASURED.md` |
| Human listening test | NOT RUN | owner |

## Performance and stability
| Item | Status | Evidence |
|---|---|---|
| Logic suite | PASS | CI full suite green on `22f19dc6` (runs 46468084475, 46468069220) |
| City day/sunset/night per track | FAIL (City night Low only) | `docs/design/CITY_TOD_AUDIT.md`: Bogaz 4/4, Maslak 3/3, City 3/4, Galata 3/3 (High) PASS after the blade-sign back fix; City night Low FAIL, Galata night Low not re-captured |
| Post-GO hitches −95 % | FAIL (−60 to −62 %) | `docs/design/HITCHES.md`: Bogaz 861–868 → 337–354, City 770 → 289 |
| 80-race bot run, script errors | PASS | 0 errors in 84 races |
| iPhone FPS, p95/p99, thermal, memory, input latency | NOT RUN | no device |

## Release
| Item | Status | Evidence |
|---|---|---|
| Windows package | PASS (built, not launched) | `game/export/StreetEmpire_RC_2026-11-30c_win64.zip` (401 MB, `22f19dc6`, not in git). Not launched: Smart App Control blocks unsigned exes on the dev PC (B9) |
| iOS export (dry) | PASS | `build/ios/StreetEmpire.xcodeproj`, `.pck`, `PrivacyInfo.xcprivacy` with a temporary Team ID (reverted); no `.ipa` without macOS |
| 60 s gameplay recording | PASS | `docs/release/gameplay_60s_city_night.mp4` (58 s, 1080p30, harness capture, not in git), sheet in git |
| iOS cloud build, signing, TestFlight | BLOCKED | owner tag and App Store Connect |
| Device test on iPhone | NOT RUN | no device |
| Privacy and licences | PASS | `THIRD_PARTY_LICENSES.md`, in-game credits |
