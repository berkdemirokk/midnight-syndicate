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

## Addendum 2026-12-08 (agent-reach: YouTube, Reddit)

Run through `agent-reach.cmd`. Summaries only, no copied art/audio/UI. Tags: [R] Reddit post/comment read in search output (player opinion,
not fact), [Y] YouTube metadata only, [U] unverified.

### A. Channel status

- `channels` ran first. YouTube `search`: worked (5 queries, 3 returned useful hits, 2 returned junk). YouTube `subtitle`: first video
  returned NOT_FOUND (no captions), second returned RATE_LIMITED (HTTP 429). Per the rules YouTube was dropped right after that.
  Result: **zero subtitle transcripts were pulled**, so none of the requested FOV, camera distance/height, nitro seconds, race length,
  iPhone fps target or wet-road technique numbers could be taken from video speech. Do not treat them as found. [U]
- Reddit `search` (public-web backend): worked, 6 searches, no login, no block. Post text and top comments only; "completeness_verified" was false.

### B. YouTube: what exists (metadata only, nothing watched or transcribed)

- Official "Asphalt 9: Legends - Redefining Mobile Racing", 101 s, 680k views; description says real-time graphics on Gameloft's own
  "Jet Engine" at constant 60 FPS (device text cut off in snippet). [Y] https://www.youtube.com/watch?v=4_2EIOvFNtY . No captions available.
- Gameloft engineer talk "A Walk Through the Contemporary Graphical Pipeline" (GDS Bulgaria), 51 min. Not Asphalt-specific by title.
  Subtitles not pulled (rate limit). [Y] https://www.youtube.com/watch?v=9G1b7O8NKCM . Worth reading later by hand, status unknown.
- A Reddit user points to a video that deep-dives whether Asphalt's speed sense is real; not opened (YouTube dropped). [R] link inside
  https://www.reddit.com/r/Asphalt9/comments/1osgy8g/is_asphalt_legends_sense_of_speed_accurate/ (video: https://youtu.be/T9Nwy3YJ2A0)
- Searches for GDC racing camera/FOV talks, NFS Heat Frostbite wet-road tech and Asphalt dev interviews found nothing relevant (empty or
  unrelated results). That is itself a finding: no public GDC-style talk on these titles surfaced via yt-dlp search. [U] (search recall is limited)

### C. Reddit: visuals (what players praise or hate)

- Praise, NFS Heat: night plus rain reflections called "stunning"; players say it is screen-space reflections, not ray tracing, and the
  reflections vanish when the camera looks away from them (a known SSR limit). [R]
  https://www.reddit.com/r/needforspeed/comments/q429as/my_first_time_playing_need_for_speed_heat_after_i/
- Praise, Heat: rain effect "impressive"; criticism in the same thread that film grain is exaggerated. [R]
  https://www.reddit.com/r/needforspeed/comments/es9w0v/the_raining_effect_of_nfs_heat_is_impressive_near/
- Heat colour use praised ("colours and the use of them"). [R] https://www.reddit.com/r/needforspeed/comments/cz5q8g/this_looks_awesome_nfsheat/
  Complaint: it is almost always raining/wet, which gets repetitive. [R] https://www.reddit.com/r/NFSHeat/comments/1ihcxnp/for_a_game_entirely_about_racing_its_surprisingly/
- Unbound at night "looks gorgeous", lighting a leap over Heat, light trails praised; players want more traffic. [R]
  https://www.reddit.com/r/needforspeed/comments/z12htn/need_for_speed_unbound_speed_race_gameplay/
  Split on the cel-shaded effects and characters; some say the car effects can be disabled. [R]
  https://www.reddit.com/r/needforspeed/comments/1hicwap/nfs_unbound_worth_it/
- Asphalt: heavy complaints that the 2024-2026 client looks like a downgrade vs Asphalt 9: colours too bright/washed or too saturated, warm
  lights changed to cool, "A9 was glowy with a lot of contrast", baked lighting looked better than the new naturalistic lighting. [R]
  https://www.reddit.com/r/Asphalt9/comments/1r6olvp/a9_vs_al_graphics/ ,
  https://www.reddit.com/r/Asphalt9/comments/1hb5tz7/the_new_graphics_upgrades_are_actually_downgrades/ ,
  https://www.reddit.com/r/Asphalt9/comments/1wvkzsq/1st_pic_asphalt_9_legends_2018_vs_2nd_pic_asphalt/
  Lesson: players notice colour grade and contrast more than polygon counts; a style swap can cost goodwill.
- Phone vs PC gap: players say phones do not get the highest graphics tier, PC does; mid/low phones lost motion blur and look staircase-aliased. [R]
  https://www.reddit.com/r/Asphalt9/comments/1wvkzsq/1st_pic_asphalt_9_legends_2018_vs_2nd_pic_asphalt/ ,
  https://www.reddit.com/r/Asphalt9/comments/a0ki6w/what_happened_to_asphalt_9_graphics_on_mid_range/
- Higher settings sometimes show no visible gain in play; one player prefers the lowest setting as cleaner. [R]
  https://www.reddit.com/r/Asphalt9/comments/1rei38v/graphics_comparison/
- Asphalt "headlights actually work" in the new engine, one of the few praised changes. [R] a9_vs_al_graphics link above.

### D. Reddit: race feel and camera

- Asphalt has four camera modes (Close, Steady, Action, Fixed); Close/Action zoom in or out on nitro and drift, Steady keeps the car at a fixed
  spot. Players split: Steady "feels fast", Close/Action more controllable, FOV change on nitro nauseating for some, Fixed "like an acid trip"
  for one. A player claims switching to Action cut about 0.5 s on a roughly 18 s sprint (17.9 s best), self-reported. [R]
  https://www.reddit.com/r/Asphalt9/comments/fk3pfw/does_anyone_know_the_difference_between_the_close/ ,
  https://www.reddit.com/r/Asphalt9/comments/1w2voi0/me_a_player_since_2016_just_discovered_the_magic/ ,
  https://www.reddit.com/r/Asphalt9/comments/dfftgs/is_it_just_me_or_the_cars_feels_slow/
  No FOV degrees or camera metres in any thread. [U]
- Sense of speed is described as "fake": 20 km/h in game looks slower than walking; blur and depth of field do the work. A player
  advises that nitro/shockwave is acceleration, not top speed. [R]
  https://www.reddit.com/r/Asphalt9/comments/1osgy8g/is_asphalt_legends_sense_of_speed_accurate/ ,
  https://www.reddit.com/r/Asphalt9/comments/1s0kgjl/whats_one_asphalt_legends_tip_that_completely/
- Unbound handling: praised as deep/arcade, nitro "burst" mechanic liked; complaints of cars bouncing on bumps and losing grip, and some cars
  oversteering on nitro. "Speed feeling is very good." [R]
  https://www.reddit.com/r/needforspeed/comments/1cnoucb/can_we_all_agree_that_unbound_is_a_solid_nfs/ ,
  https://www.reddit.com/r/needforspeed/comments/1b6h0aw/how_is_handling_in_unbound/ ,
  https://www.reddit.com/r/needforspeed/comments/14oxqb0/am_i_the_only_one_who_really_like_the_arcadey/
- Heat/Unbound police: cops spawn in bad spots or too often, hard to leave a hideout. [R]
  https://www.reddit.com/r/needforspeed/comments/1m2iiix/finally_finished_nfs_unbound_heres_my_review/

### E. Reddit: UI

- Asphalt Legends Unite UI widely disliked: small unreadable text/buttons on a 6.8 in 1080p phone, odd colour choices, hard-to-read card
  collections, "childish" fonts versus the older classy look. [R]
  https://www.reddit.com/r/Asphalt9/comments/1e6gmki/the_impressively_bad_game_interface_of_asphalt/ ,
  https://www.reddit.com/r/Asphalt9/comments/1g9gc84/the_new_ui_fonts_and_literally_everything_else/ ,
  https://www.reddit.com/r/Asphalt9/comments/1e5k8f8/your_honest_review_of_asphalt_legends_unite_im/
- Menu screens crowded with event banners that are really ads for offers (Asphalt 8 thread). [R]
  https://www.reddit.com/r/Asphalt8/comments/1gckw72/holy_cow_the_menu_screen_with_the_current_events/
- Grind and ad fatigue: so many events/tickets that play stops being fun, ads to refill tickets. [R]
  https://www.reddit.com/r/Asphalt9/comments/1lswnf8/tired_of_this_game/ ,
  https://www.reddit.com/r/Asphalt9/comments/1k3k8oa/the_state_of_asphalt_legends_unite_is_becoming/

### F. Reddit: heat and battery

- Phones get hot and drain fast, even flagships: S23 Ultra, iPhone 15 Pro "gets hot like fire", one iPhone 15 Pro Max owner says it ran hotter
  than in direct sunlight while playing Pokemon Go. Overheating after more than 5 races (Asphalt 9) or in the first race (Unite) on a
  Galaxy S23 FE, user-reported. [R]
  https://www.reddit.com/r/Asphalt9/comments/1e664yv/unite_legends/ ,
  https://www.reddit.com/r/Asphalt9/comments/1ej663o/updates_experience_in_a_galaxy_s23_fe/ ,
  https://www.reddit.com/r/Asphalt9/comments/1e6ccv7/heating_mobile/
- One user logged 41 C after 4 races at max graphics and 60 fps, versus 40 C for a Warzone Mobile match on low (Android, own thermometer, anecdotal). [R]
  https://www.reddit.com/r/Asphalt9/comments/1fbphoy/would_you_believe_me_if_i_say_au_heats_as_much_as/
- Advice players give: default settings, performance mode, bloom off, or lowest setting at 60 fps "doesn't create any heat". [R]
  https://www.reddit.com/r/Asphalt9/comments/1ii7g6b/graphics_settings_asphalt_legends_unite_on_samsung/
- Low-end gap: Galaxy S20 5G at 60 fps, Galaxy A14 at 20-30 fps in Asphalt 9 (user-reported). [R]
  https://www.reddit.com/r/Asphalt9/comments/1isdzrw/they_should_add_a_option_where_we_can_switch_to/
  A pixelated look on a mid-high tablet at "high" settings also reported. [R]
  https://www.reddit.com/r/Asphalt9/comments/1g2np7w/pixelated_graphics_on_a_midhigh_end_device/

### G. New actions (original implementations)

| # | Action | Lane | Effort |
|---|---|---|---|
| a1 | Offer 2 camera modes (Steady: fixed car position, minimal FOV kick; Dynamic: nitro pull-back) and persist the choice; players are split and some get nauseous from FOV change. Default Steady-like with a small kick, keep a "reduce motion" switch | A | S |
| a2 | Keep nitro effects readable and short, test one 2-min session for "tiring" (Asphalt colour/bloom complaints, Heat film-grain complaint); expose bloom and grain intensity in options | A | S |
| a3 | Lock one colour grade per district (warm vs cool lights, contrast), compare before/after captures; players punished Asphalt for changing warm to cool/bright | D | M |
| a4 | Wet road: SSR is accepted by players but vanishes off-screen; for the phone use baked/planar fake reflections plus authored neon streaks, vary wet vs dry so it is not always raining | C, D | M |
| a5 | Perf: add Performance/Balanced/Quality plus a thermal step-down, test a 10-race session on the owner's iPhone logging temperature and fps; flagship phones still overheat in competitor reviews | F | L |

### H. Not verified

Camera distance/height, FOV degrees, nitro seconds, official race length, iPhone fps targets of Asphalt or NFS, how Asphalt does wet
roads or speed effects internally, anything said in a GDC talk. All Reddit items are opinion, not measurement.
