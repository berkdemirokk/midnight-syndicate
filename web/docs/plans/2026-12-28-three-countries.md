# Three countries, three cities each

**Owner's order (2026-12-28):** at least three cities in every country, more detail, one car with the plate 34 ALI 17, landscape only, everything better and broader; look at the installed agents, skills and interface first, use 30 skills. No TestFlight upload.

**Goal:** Turkey (Istanbul's seven quarters, Izmir, Ankara), Japan (Tokyo, Osaka, Kyoto), Italy (Naples, Como, Rome).

## What the scan found
- 79 agents installed. Used here: Senior Developer (cities, detail), UI Designer (screens), coder (career, words, sound), Code Reviewer and Reality Checker (independent checks at the end).
- Interface, seen on the ten landscape screens: road names run off the edge of the lobby and the leaderboard now there are ten of them; season tabs are squeezed into one line; upright layouts exist only to confuse. Fifteen roads need country, then road.

## Pieces
| # | Piece | Files | Who |
|---|---|---|---|
| 1 | Landscape only: iPhone locks it, a browser held upright asks to be turned; the upright styles go | `ios/project.yml`, `index.html`, `screens.css`, `garage.ts`, `view.ts` | lead, UI |
| 2 | Plate 34 ALI 17 on the Kagero | `src/car/car.ts` | lead |
| 3 | Roads, `country`, the city registry | `src/race/place.ts`, `src/race/world/cities.ts`, one line each in `houses/landmarks/world/road/dress.ts` | lead |
| 4 | Osaka, Kyoto | `src/race/world/{osaka,kyoto}.ts` | Senior Developer A |
| 5 | Rome | `src/race/world/roma.ts` | Senior Developer B |
| 6 | Izmir, Ankara | `src/race/world/{izmir,ankara}.ts` | Senior Developer C |
| 7 | 25 career races, words in six languages, sound, boards, targets | `career.ts`, `lang/*`, `audio/city.ts`, `GameCenter.swift`, `targets` | coder |
| 8 | Road picker by country, season tabs, landscape polish | `menu.ts`, `screens/*` | UI Designer |
| 9 | Street and car detail everywhere | `dress.ts`, `props.ts`, `car/detail.ts` | Senior Developer, after 4 to 6 |
| 10 | Budget, pictures looked at, full tests, independent review, handoff, commit | | lead, reviewers |

## Skills (30) and where each is used
Plan and method: writing-plans, brainstorming, dispatching-parallel-agents, subagent-driven-development, verification-before-completion, requesting-code-review, ponytail.
Cities: threejs-aaa-graphics-builder, threejs-geometry, threejs-materials, threejs-textures, threejs-lighting, threejs-performance, threejs-fundamentals, threejs-shaders.
Play and sound: mobile-gamedev, threejs-gameplay-systems, threejs-audio, threejs-aaa-vfx-builder, threejs-debug-profiler.
Interface: threejs-game-ui-designer, apple-design, impeccable, unslop, ui-ux-pro-max, design:design-critique, design:ux-copy, design:accessibility-review.
Release: threejs-qa-release, humanizer.

## Limits
450k triangles and 250 draws a frame on the phone tier, wet and dry. No real brands. Old saves stay valid: events only join at the end. Laps 1800 to 3200 m. Desktop measurements are never called iPhone results.

## Done means
Type check, all tests, budget in the rain for the five new roads, pictures at iPhone size looked at, menu pictures, handoff, pushed to `se/picture`. No upload.
