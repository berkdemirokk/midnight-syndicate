# UI defect list, 2026-12-07 (Track D1)

Source: harness captures `evidence/screens/ui_d1_sweep/` (scenario `devtools/scenarios/ui_d1_sweep.gd`), 72 frames:
18 screens x TR/EN x 2556x1179 and 2868x1320, phone UI layout (`MSTheme.set_phone(true)`) with the iPhone sensor
housing and home bar previewed as safe-area insets (177/186 px sides, 63 px bottom, window pixels).
Render block of every frame: `preset=high, profile=desktop, adapter=NVIDIA GeForce RTX 5060 Ti (discrete),
lighting_valid=true, rendering_method=mobile`. These are UI layout frames on the dev PC, not iPhone frames.
Reviewed by eye on contact sheets (each frame scaled to 1400 px wide).

Severity: **S1** blocks a flow or breaks a store rule, **S2** visible on a normal path, **S3** polish.
Status: **fixed** (this branch, with a test), **open** (triage), **owner** (needs an owner decision).

| # | Screen | Defect | Sev | Status |
|---|---|---|---|---|
| 1 | Onboarding step 2 (controls) | The text column was bottom-aligned: START FIRST RACE ran under the steering pads (and into their touch zones; the `<` `>` pads drawn over the button). TR and EN, both sizes. | S1 | fixed: column stays top-left; `test_onboarding::test_controls_step_text_clears_the_touch_pads` checks title, text and START against every pad, pause and camera rect on the three layout sizes |
| 2 | Main menu (phone) | "DÜNYAYA HÜKMET / RULE THE WORLD" line under the logo overlapped the CAREER row (seven 44 pt rows start right under the logo); it also repeated the logo's own tagline. | S2 | fixed: hidden on the phone layout |
| 3 | Settings > About / Store | Privacy text said "no in-app purchases", but device builds showed the StoreKit store button. Contradiction; App Review risk. | S1 | fixed by owner decision 2026-12-07 ("Ücretsiz, buton kalksın"): 1.0 ships free, `IAPService.PURCHASES_ENABLED = false` hides the shop on every build and refuses purchases; the approved privacy text is true again and unchanged; `test_free_build` |
| 4 | Garage top bar (phone) | The settings gear plate ran under the right panel (bar content wider than the space before the panel: BACK + logo + 4 camera tabs + gear). | S2 | fixed: phone bar drops the small logo (the wall sign carries the brand); `test_ui_fit::test_phone_garage_pages_fit` now checks the gear too |
| 5 | Settings > About | No Rate row (ROADMAP step 8). | S2 | fixed: RATE row (hidden until `ReviewPrompt.APP_STORE_ID` is set) |
| 6 | First ten minutes | No guided upgrade (ROADMAP step 7); the results screen led to NEXT EVENT only. | S2 | fixed: until the first upgrade, results lead with UPGRADE and the garage opens on parts with the cheapest affordable BUY lit; `test_guided_upgrade` |
| 7 | City map | District markers 7, 8, 2 and 9 overlap each other and their labels (GALATA cut by 7, TAKSİM under 2, NİŞANTAŞI under 8). | S2 | fixed: schematic three-row layout, names placed right/above/below by `DistrictMap.label_rect`; `test_ui_district_map::test_markers_and_names_do_not_overlap` checks rings, names and touch targets on phone and desktop, TR and EN, three sizes |
| 8 | City map | Sea and strait labels were English in Turkish ("BLACK SEA", "MARMARA SEA", "BOSPHORUS", hard-coded in `ui/menus/city_backdrop.gd`). | S2 | fixed: I18n keys `place.bogaz`, `map.marmara`, `map.black_sea` |
| 9 | City map side panel | Last row of the district card ("₺3.000 · Blackridge") is cut mid-line by the scroll edge. | S3 | fixed: `ScrollFade` at the scroll edge while more rows sit below (map card, career card, settings, records, garage parts page) |
| 10 | Store (not shipped in 1.0) | Card list is cut through a heading ("PREMIUM ARABA KOLEKSİYONU") by the legal footer; no fade at the scroll edge. GERİ and TEKRAR DENE stack on the right. | S3 | open |
| 11 | Settings (all tabs) | Scroll panels cut the last row mid-height with no fade (KONTROLLER > TİTREŞİM, SES > MOTOR). | S3 | fixed: `ScrollFade`; `test_ui_settings::test_long_tab_fades_its_cut_edge_until_scrolled_to_the_end` |
| 12 | Settings > Language | One row in a full-height panel: large empty plate. | S3 | fixed: the card is as tall as its page and the page says what the language changes; `test_ui_settings::test_short_tab_card_hugs_its_content` |
| 13 | Results | GAP column uses "+3.200" (3 decimals with a dot) next to times with 2 decimals ("04:04.80"); in English "+3.200" reads as three thousand two hundred. | S3 | fixed: "+3.20 s" under a minute, "+1:05.48" above, column 184 px; `test_ui_results_polish::test_gap_column_reads_as_seconds_and_fits` |
| 14 | Results | The finish-line checker sits alone at the end of the title row when no toast is showing; reads as a stray mark. | S3 | fixed: the checker follows the title; `test_ui_results_polish::test_checker_follows_the_title` |
| 15 | Career list | Row subtitles end in "…" on both sizes ("YARIŞ · GECE · 1 TUR · 3 RAKİP · …"). | S3 | fixed: rows show the whole " · " parts that fit, the detail card has the rest; `test_ui_career_districts::test_row_info_shows_whole_parts_that_fit` |
| 16 | Loading card | Plain wordmark and "YÜKLENİYOR" on an empty gradient; no tip, no event name, no progress. | S3 | fixed: the card names the event the goto leads to, carries one of the six driving tips (picked again each time it shows) and a bar with the real load progress (Router loads the next scene on a worker thread while the card is up); `test_loading_card` |
| 17 | Logotype | The "RULE THE CITY" tagline under the wordmark is English in every language. | S3 | owner (brand line: keep English or translate) |
| 18 | Typography | Display face Anton (OFL) is already in `game/assets/branding/fonts/` with OFL.txt; BLOCKERS B4 ("no licensed display font") looks stale. | S3 | owner: confirm B4 can close; no download needed |

Not defects of the game (harness notes):
- Garage frames show no car: the sweep's mock backdrop (a CanvasLayer) covers the 3D view. Garage car frames come from
  `ui_garage_touch` / `garage_q85`, which use no backdrop.
- HUD frames show no touch pads: the HUD capture runs without a touchscreen; the pads are checked in `test_touch_layout`
  and seen on the onboarding frames.
- Store says "Mağazaya ulaşılamadı" on the dev PC: there is no StoreKit there.

Checked and fine on both sizes and both languages: safe-area margins on every screen (nothing under the housing or the
home bar), pause menu, records, HUD clusters, garage paint/upgrade pages, settings tab row, results table.
