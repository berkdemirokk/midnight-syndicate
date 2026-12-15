# Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-26 | Licensed CC0 / CC BY 4.0 models preferred over crude procedural ones; credits shown in game | Berk |
| 2026-11-28 | Name STREET EMPIRE | Berk |
| 2026-12-07 | 1.0 free with no IAP; cosmetic IAP in 1.1, no ads | Berk |
| 2026-12-07 | Realism over stylised; car model names are never Turkish words or real models | Berk |
| 2026-12-07 | No App Store release below an independent quality score of 90 | Berk |
| 2026-12-08 | No "Arden" visible to players; internal ids unchanged | Berk |
| 2026-12-12 | rc/v1.0 frozen at 89d60096 (CI, Windows, iOS build and career-bot green). Visual work moves to visual/aaa-overhaul | Berk |
| 2026-12-12 | Garage art direction: a hidden Istanbul underground workshop (concrete, steel, lift, tools, ÇAY OCAĞI, OTO SERVİS). Luxury loft and arched windows rejected | Berk |
| 2026-12-12 | Garage framing: the car fills 80-85 % of the free rect (max axis), solved from the real mesh silhouette, safe-area aware, regression-tested over 30 cars × 7 screens × 4 sizes | Berk / Claude |
| 2026-12-12 | Garage UI split into separate screens: root, modify hub, upgrades, paint, rims, collection, purchase. The right upgrade panel is removed from the root | Berk |
| 2026-12-12 | Accent changes from red to warm gold. Owner concept image docs/art/OWNER_TARGET_GARAGE_2026-12-12.png is a style reference, never shown as a game render | Berk |
| 2026-12-12 | Quality gates 1→5 are sequential. A failed gate blocks the next | Berk |
| 2026-12-12 | Board guard: wall boards that clash with HUD text fade out per view (measured) instead of being moved | Claude, open for review |
| 2026-12-12 | ChatGPT is creative/technical director and auditor. Claude does not invent its directives | Berk |
| 2026-12-14 | Long test suites are not repeated during development; the look of the game comes first; delivery the same evening | Berk |
| 2026-12-14 | Delivery at 23:00 instead of 21:00 (written by Berk in the ChatGPT chat) | Berk |
| 2026-12-14 | Upload to TestFlight ordered (21:47); 1.0 shall go to App Review (21:22) although the independent score is below 90 | Berk |
| 2026-12-14 | 1.0 goes to App Review with the build of this evening (23:45, replaces "not before my own test"); the public release stays a manual step of his | Berk |
| 2026-12-14 | The driver view must be a real seat: upper half of the wheel and working speed and rev display in view, road open (#047 and the answer of 23:25) | Berk, ChatGPT |
| 2026-12-14 | Camera: the whole car in the frame, about a sixth to a fifth of the width, the road ahead visible; judged in the iPhone's shape, not in 16:9 | Berk, ChatGPT #046 |
| 2026-12-14 | Release builds list Istanbul only; Barcelona stays a debug feature (directive #030) | ChatGPT, open for Berk |
| 2026-12-14 | Police heat 2 to 5, roadblocks and special units, the remodelling of the other cars and a premium menu pass move to 1.0.1 (directives #027 to #029, #040, #044) | ChatGPT, open for Berk |
| 2026-12-15 | Game feel first (#054): sound, race tension, contact, sense of speed and the first three cars before single visual defects; new overall weighting (performance 25, driving 25, graphics 15, race excitement 15, sound and contact 10, garage and UI 10) | ChatGPT #054 |
| 2026-12-15 | Starter Kagero 286 to 240 km/h top speed, 0-100 in 4.5-5.0 s, nitro top 260; bounded leader easing (at most 5 %, over 60 m ahead, off under 25 m and in the last 200 m); first three cars Kagero, Hotaru D, Flux R; a 100 ms tap at 200 km/h moves the car 1-1.5 m; collision camera shake and FOV punch removed | ChatGPT #055 |
| 2026-12-15 | AAA quality recovery: an independent player-eye review in 12 areas (physics, handling, camera, sound, rivals, pursuit and traffic, cars, Istanbul, effects, garage and UI, career, iPhone performance), then fixes biggest first in independent lanes, every finished job its own commit and push, failing changes not merged. Targets: driving and physics 90, camera 90, race excitement 85, sound 85, car graphics 85, Istanbul graphics 85, garage and UI 90, career 85, performance and stability 95, overall at least 85. Device acceptance on the iPhone 16: average at least 58 fps, no crash in 30 minutes, no uncontrolled memory growth over 10 races, app start and race load at most 5 s, menus at most 300 ms, a camera that does not tire the eyes, real competition in the first three races, premium first three cars. No fake scores, no desktop number as an iPhone number; the release decision stays with the owner | Berk |
| 2026-12-15 | Capacity split of #056: driving, physics and race fun 35 %, mobile performance 25 %, cars and city 20 %, sound and effects 10 %, garage, UI and career 10 % | ChatGPT #056 |
| 2026-12-15 | Sound lane merged over its second reviewer's one objection (tyre-slide row +2.6 dB against a -4..+1 target; base +2.0 dB, row noise about 5 dB, every mix guard passes); a deterministic slide window goes to the next sound lane | Lead (Claude) |
| 2026-12-15 | Directive #059: one professional reference race first (Kagero on Ortakoy), targeted tests only, a review per finished system, no running quality scores or long reports; priority performance, driving and camera, races and police, sound and contact, cars, garage and UI | Owner via ChatGPT #059 |
| 2026-12-15 | 1.0 must earn money: prices go in ("para kazanmalıyız unutma fiyatlandırma koymalıyız"). Replaces "1.0 free with no IAP" of 2026-12-07; the rules of that day stay (one-time packs, nothing random, no currency, no ads). The amounts still need his yes | Berk |
| 2026-12-15 | The new version goes to TestFlight and App Store Connect is worked on by Claude in his open session ("connect açık düzeltip yolla yeni sürümü yüklediğinden emin ol") | Berk |
| 2026-12-15 | No tests for now, only development ("artık test hiç yapma sadece geliştir şuan"): no local suites, probes, captures or GPU runs; only a compile check. CI still starts by itself on every push | Berk |
| 2026-12-15 | Slower race cash (multiplier to the power 0.6, 40 % for a three-star replay, 2.5 % per owned district), dearer cars at the top, stronger upgrades; the economy band moves from 1.5-2.0 to 3.0-4.0 careers for everything | Lead (Claude), open for Berk |
| 2026-12-15 | The Titan keeps 290 km/h (262 before) against its lane reader: at 262 a 48,000 supercar was slower than every GT at 32,000 | Lead (Claude) |
