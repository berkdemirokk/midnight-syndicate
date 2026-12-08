# NFS / Asphalt study for STREET EMPIRE, 2026-12-08

Public sources only; summaries, no copied art/audio/UI/code. Builds on COMPETITOR_ANALYSIS.md, REA_ANALYSIS.md, docs/research/01-07
and QUALITY_SCORECARD_2026-12-08.md (67/100); does not repeat them.

Method note: the `agent-reach` CLI could not run. Windows App Control blocked `C:\Users\berk\.local\bin\agent-reach.exe`
("Uygulama Denetimi ilkesi bu dosyayi engelledi"). No workaround was tried (no python-module launch). All research used the
built-in WebSearch and WebFetch (public pages). YouTube subtitles and Reddit search were therefore NOT done. The only Reddit
mirror reached returned HTTP 403. Tags: [V] page opened and read, [S] search-result excerpt only, [U] unverified/inference.

## 0. What is public and what is not

Not found anywhere public: Asphalt or NFS camera distance/height, FOV values, nitro seconds (except guides), polygon budgets for
phone LODs, texture budgets, post-FX parameters, a Gameloft GDC talk on Asphalt rendering, Digital Foundry's Asphalt article
text (only secondhand). Treat every number we pick for those as our own tuning, not a benchmark.

## 1. What makes them look premium, ranked by impact on a phone screen

1. **Wet/glossy reflections on the car and ground that match the scene.** Asphalt shows nearby scenery on bodies, puddles and
   ice; reflections on the car are the first thing dropped in its battery mode. [V] https://www.gsmarena.com/asphalt_9_legends_game_review_for_ios_and_android-news-32552.php ;
   [V] https://developer.android.com/stories/games/gameloft-gamemode . Heat reviews single out wet pavement reflecting city
   lights as its best look. [S] https://www.pcworld.com/article/3452604/need-for-speed-heat-review.html
2. **Cars get the budget.** Gameloft states cars are the stars and most processing goes to them (reactive spoilers, interiors,
   moving suspension). [V] https://apps.apple.com/hr/story/id1466718044 . Some cars exceed 90,000 triangles. [V, via DF
   secondhand] https://gamermatters.com/mobile-racer-asphalt-9-legends-sure-has-some-impressive-graphics/ . Brake discs glow
   hot, dirt/snow/water build on the body, drifts throw smoke, spray, sparks. [V] gsmarena link above.
3. **HDR + bloom + god rays + lens flare, one clear mood per track** (sunny, overcast, night city). [V] gsmarena link above.
4. **Screen-edge motion blur on everything except the car, with a light vignette.** The reviewer calls the speed sensation a clear
   step up. [V] gsmarena link above. Caution: one reviewer found the purple nitro trail overdone. [V]
   https://www.thedailystar.net/shout/game-review/news/improved-visuals-what-cost-1639225
5. **Neon blur in the periphery at night** (Heat): "blurry collage of neon lights" praised. [S] https://www.trustedreviews.com/reviews/need-speed-heat
6. **Stylised, readable effects.** Unbound's graffiti-style drift/boost effects were praised, the cel-shaded characters split opinion.
   [S] web search summary of https://www.pcgamer.com/need-for-speed-unbound-review and https://www.pcgamer.com/need-for-speed-unbounds-wild-visual-effects-are-actually-the-best-part (article body not read). Clash with realism noted by some. Our owner decision (realism) means: reuse the idea (readable, short-lived), not the cel look.
7. **Anti-aliasing is a weak point even for Asphalt.** Aliasing was "noticeable" and the reviewer asked for FXAA/TAA. [V] gsmarena link above.
   Implication: clean edges (MSAA 2x/3x) can beat them.

## 2. Race feel and speed sensation

- Asphalt: blur grows with speed, nitro intensifies it and pulls the camera back (camera distance change); depth-of-field at the start
  grid. [V] gsmarena link above. No FOV number published. [U]
- Forum/analysis claim: wider FOV raises felt speed; too wide makes the world "small", too narrow claustrophobic; peripheral
  objects, camera shake on impact, a simplified HUD (Heat), distinct engine/tyre audio all support speed; overdoing it tires players.
  [V] https://www.operationsports.com/why-is-speed-so-hard-to-capture-in-racing-games/ (qualitative, no degrees).
- Asphalt design intent: arcade, "cinematic control", players should feel capable of the impossible. [V] https://apps.apple.com/hr/story/id1466718044
- Nitro: four colour tiers (yellow, blue, orange, purple), filled by drifting, bar at top; perfect nitro about 5 s in guides (guide is
  4+ years old). [V] https://gamingonphone.com/guides/asphalt-legends-unite-beginners-guide-and-tips ; [S] https://mobilematters.gg/asphalt-9/asphalt-9-legends-guide-to-nitro .
  Shockwave duration: not found. [U]
- NFS No Limits: tap to steer, swipe up nitro, swipe down drift, auto accel/brake; races "less than a minute"; rain-slicked roads and
  streaking world praised. [V] https://www.pocketgamer.com/need-for-speed-no-limits/review/
- Heat: night racing draws a task force; heat level multiplies earned rep when you reach a safehouse; busted ends the session,
  keeps rep. [V] https://en.wikipedia.org/wiki/Need_for_Speed_Heat . Critics: police could be more prominent. [V] same.
- Criticisms: Asphalt 9 steering felt like "press nitro, pick a path" [S] gsmarena comment summary; NFSNL too accommodating [S]
  https://expertbeacon.com/is-nfs-no-limits-worth-it/ ; NFSNL and Heat both cite monetisation/ads/grind (EA forum threads, not opened) [S] https://forums.ea.com/discussions/-/-/9507290 .
- Race length: NFSNL under 1 min [V]. Asphalt not found; the "90 s" figure we had is unverified. [U]

## 3. Car presentation and garage

- Gameloft treats cars as stars; interiors and animated parts (spoilers, convertible tops) are a stated priority. [V] Apple story link.
- Garage filtering: brand, owned, stars, rank; five tiers D-S; "Star Up" upgrades. [V] gamingonphone link. No garage lighting/camera
  details are public. [U] UI described as "nightmare" without touch on Switch. [S] https://www.nintendolife.com/reviews/switch-eshop/asphalt_9_legends
- CSR2 (NaturalMotion) car shading talk covers PBR, static IBL, paint sim, hybrid specular reflections. Already in REA_ANALYSIS. [S]
  https://gdcvault.com/play/1022998/Delivering-Console-Car-Visuals-on

## 4. UI and the first 10 minutes

- Asphalt opens with a TouchDrive tutorial (tap to drift/nitro, swipe at junctions), gives a starter car and 15,000 credits, then flags
  (career objectives) that pay blueprints and credits. [V] https://racinggames.gg/article/asphalt-9-legends-a-beginners-guide-first-races-career-mode-mobile-switch-touchdrive
  Tutorial step count not found. [U]
- Gameloft says: easy to start driving at once, depth for experts; UI went through many iterations keeping the previous game's core
  loop. [V] Apple story link.
- Apple's own onboarding guidance: teach in stages, offer replayable "How to play". [S] https://developer.apple.com/app-store/onboarding-for-games/
- Gameloft claims sub-second loading via compression. [V] Apple story link (claim by developer).

## 5. Performance on iPhone

- 2018 launch review: locked 30 fps iOS and Android, no graphics options on iOS, Metal on iOS, iPhone 8 Plus ran steadily with
  occasional frame-pacing hitches. [V] gsmarena link. Dec 2018 update: 60 fps on iPhone XS/XS Max/XR. [S] https://www.gsmarena.com/asphalt_9_legends_adds_support_for_60fps_on_iphones_xs_and_xr-news-34689.php
- Frame pacing hitches noted on both platforms in DF's summary. [V, secondhand] gamermatters link.
- Heat and battery are real: "most demanding mobile game", overheating and battery drain make long sessions hard. [V] Daily Star link.
- Scaling: three user options (performance/quality/balanced), auto-picked by device. Battery mode (30 fps) strips car reflections,
  prop depth-of-field, simplifies motion blur and weather; up to 70% less power, 35% longer play on some devices (Android). [V]
  https://developer.android.com/stories/games/gameloft-gamemode (Android figures, not iPhone).
- Unbound console DF figures (dynamic 4K/60 PS5/XSX, dips to high 40s in night/weather) show night+weather is the worst case even
  for them. [S] https://wccftech.com/need-for-speed-unbound-xbox-series-x-ps5-comparison/

## 6. STREET EMPIRE gap list

Scorecard gap numbers (#) refer to QUALITY_SCORECARD_2026-12-08.md. Effort: S under half a day, M 1-2 days, L 3+ days. All actions
are original implementations.

| # | Finding | Lane | Scorecard gap | Concrete original action | Effort |
|---|---|---|---|---|---|
| 1 | Car reflections are the top premium cue and the first thing Asphalt drops on low | B | #3 | Per-car reflection probe/baked cubemap of the night street on the phone profile; fake planar roll-off on wet ground under the car; compare 1 car before/after in garage | M |
| 2 | Cars are the budget centre; moving parts sell quality | B | #3 | Moving parts pass on hero cars: brake disc heat glow with speed, suspension-linked wheels, rear wing angle on brake/nitro; 1 car first | M |
| 3 | Wet pavement reflecting neon is Heat's signature | C, D | #2 | Taksim: wet setts with authored red/white neon streak decals and rails (already named in #2); reuse as district kit | M-L |
| 4 | Edge motion blur, car excluded, plus vignette | A | #5 | Cheap radial blur shader on the phone profile masked by car depth/stencil; strength tied to speed; test against desktop first, then Low | M |
| 5 | Nitro pulls camera back, adds FOV/blur | A | #5 | Camera spring: +distance and +FOV kick on nitro, release 0.6 s; log 200 km/h pair frames (done criterion in #5) | S |
| 6 | Over-strong trails/blur annoy players | A | #5 | Cap blur and nitro trail opacity; one setting "effects intensity"; owner play note | S |
| 7 | Drift builds nitro; colour tiers read at a glance | A | #5 | Show nitro tiers as colour states on the HUD; drift charge feedback with smoke+sparks; already in REA decisions, verify in game | S |
| 8 | Races are short (under 1 min NFSNL) | A | #5 | Keep our 60-120 s plan; do not go longer than the owner's 1-minute-feel test; log race time in tests | S |
| 9 | Night mood: neon periphery blur, god rays, bloom | D, E | #2 | Per-district colour mood sheet (one dominant light colour each); bloom threshold tune on Low; light shafts only at Taksim and Galata hero views | M |
| 10 | Anti-aliasing weak even in Asphalt | F | #4/#8 | Enable MSAA 2x on Mobile profile if budget holds; measure on iPhone, not desktop | S |
| 11 | Frame pacing hitches and heat are the failures | F | #1 | iPhone TestFlight run: log frame time p99, thermal state; implement 30/60 cap and thermal step-down (already planned in REA) | L (owner-dependent) |
| 12 | Tiered quality with auto-pick and a visible option | F | #1/#8 | Graphics option: Performance/Balanced/Quality plus auto by device; document what each drops (car reflections last to go) | M |
| 13 | Simplified HUD helps speed | A, UI | #7 | Hide secondary HUD above 150 km/h and during nitro; compare capture | S |
| 14 | Onboarding: tutorial then starter car then first flags | UI | #7 | First-10-minutes script: 3 guided taps (drift, nitro, junction), starter car, 1 reward; "How to play" replay in menu (Apple guidance) | M |
| 15 | Crowd/props as peripheral speed cues | E | #2 | Roadside poles/lamps spacing tuned so passes read at 100+ km/h; animated crowd only near Taksim hero | M |
| 16 | Police weak in NFSNL; Heat uses scaling heat levels | A | #5 | Optional later: heat multiplier on rewards; not for 1.0 | L (defer) |
| 17 | Monetisation complaints dominate reviews | UI/release | none | Keep 1.0 free with no IAP (owner decision); no ads | none |
| 18 | Stylised effects praised in Unbound | A | #5 | Optional readable drift/boost marks (sparks, ribbons), kept realistic in style | S |

## 7. Not verified

Camera distance/height and FOV values of any title; Asphalt iPhone fps today (2018 data only); nitro/shockwave seconds; garage lighting
design; polygon budgets other than "some cars over 90k" (secondhand); Reddit sentiment (no thread read); YouTube/GDC talk
content (not available; CSR2 talk summary only). Do not quote these as benchmarks.
