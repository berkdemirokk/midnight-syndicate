# UI pass, session 18 (screen by screen)

Method: every screen captured with the real harness (desktop 1920x1080 and phone 2796x1290, TR and EN where the scenario supports it),
looked at, defects listed, fixed in code, recaptured. Before/after JPGs (max 1280 px wide): `evidence/screens/ui_pass/before/` and
`evidence/screens/ui_pass/after/`, named `<scenario>__<shot>.jpg`. Race HUD frames: `evidence/screens/ui_pass/after_hud_phone.jpg`,
`after_hud_desktop.jpg` (real race, 10 s after GO, Bogaz night; no before frame: the baseline pass used the mock HUD only).
The `ui_*` scenarios now use 2796x1290 as the phone size (was 2532x1170 / 2556x1179). Desktop numbers only: these are not iPhone renders.

## Main menu (ui_main_menu)
- Nav entries were bare text with no plate (read as a floating list) -> fixed: graphite plate with a hairline left edge, 6 px gap.
- Text under 14 px at 1080p (REP caption 12, car class 13, "drag to rotate" 12, version 12, district labels 14-17) -> fixed: all 14-19 px.
- Phone: car sat under the featured-event card, car name plate overlapped the car -> fixed: phone camera lifted, pushed back (x1.16) and shifted so the car sits clear between the nav column and the card; nav column 500 px.
- Open: QUIT sits close to the bottom edge on a phone-layout desktop preview (QUIT is hidden on iOS, so no shipped impact).
Before/after: `ui_main_menu__desktop_1920x1080`, `__iphone_2796x1290`.

## Career / event select (ui_event_select)
- Row sub-captions 15 px, locked-row hints and detail description text small -> fixed: info 16, notes 18, captions 17, rows 68 px.
- Phone detail panel clipped the second description paragraph under the footer -> fixed: the track thumbnail is half height on a phone, both paragraphs show, the rest scrolls with a visible bar. After: `after_ui_event_select__iphone_arden_2796x1290`.
Before/after: `ui_event_select__desktop_arden_1920x1080`, `__iphone_arden_2796x1290`.

## City map (ui_district_map)
- Map was a flat dark block with a hard-cut water polygon -> fixed: graphite panel with street grid, deeper water band with shoreline stroke, red top rule, node halos, 19 px district names.
- Milestone captions 13 px -> 15 px.
- Desktop detail panel had empty space under the notes -> fixed: row spacing 28 px on desktop (rows share the height). BOSPHORUS SHORE label crossed the route line -> fixed: that name sits right of its ring. After: `after_ui_district_map__desktop_1920x1080_en`.
Before/after: `ui_district_map__desktop_1920x1080_en`, `__iphone_2796x1290_tr`.

## Upgrades tab (ui_garage_touch, garage files untouched)
- Checked at 1920x1080 and 2796x1290 TR/EN: no truncation, BUY buttons are 44 pt on the phone.
- Upgrade pips were small and low-contrast grey -> fixed: 24 px (was 16), 2 px STEEL outline on a graphite fill when empty, theme red with a pearl edge when owned. After: `after_ui_garage_touch__upgrades_en_*`.
- Garage car width (fraction of frame width, measured by projecting every vertex of the drawn car meshes through the camera, `garage_premium` scenario, prints CARWIDTH): desktop 1920x1080 52 % hidden under the panels before (first measure 53.3 % with the car cut by the right panel) -> 55.8 % with the right edge at 1352 px, clear of the panel (1357 px); phone 2796x1290 33.3 % before -> 48.7 %. The phone target of 55 % is not reached: the stat grid and the collection strip sit on both sides and a larger car runs under the strip. Changes: stat column 350 px on desktop, right panel 460 px plus its 64 px padding counted in the fit, free band stretched 12 % (x1.17 phone; FIT_MARGIN stays 1.0, the test bound), car aimed 3 % right. After: `evidence/screens/garage_premium/after_*.jpg`.
Frames: `ui_garage_touch__upgrades_*`.

## Race HUD (ui_hud_mock for layout; tod_tracks for a real mid-race frame)
- Phone: standings plate and lap block sat flush against the screen edge (plates stick out 14 px beyond the frame) -> fixed: frame margin now includes the plate overhang (+16 px on phone).
- Real mid-race frame checked on desktop and phone: gauge, nitro, minimap and standings are inside the margins, no overlap with the car.
Frames: `after_hud_phone.jpg`, `after_hud_desktop.jpg`, `ui_hud_mock__*`.

## Results (ui_results_mock, ui_results_cash)
- Turkish finishing place showed "2" with a lone 32 px dot as ordinal -> fixed: the dot is set in the 88 px hero face ("2.").
- Reward panel gap between the REP block and the stars on desktop -> fixed: spare height is shared between the block gaps and the stars follow the text. After: `after_ui_results_mock__desktop_1920x1080`.
Before/after: `ui_results_mock__desktop_1920x1080`, `__iphone_2796x1290`.

## Settings (ui_settings)
- Short tabs (Graphics: 3 rows) left about 60 % of the screen empty -> fixed: every tab sits in one graphite card that fills the frame, with a top edge line.
Before/after: `ui_settings__desktop_1920x1080*`, `ui_settings__iphone_2796x1290*`.

## Multiplayer lobby (ui_lobby, `game/net/net_lobby_menu.gd` layout only)
- Unstyled default controls, 14-16 px text, 520 px column floating in black -> fixed: graphite card with red top rule, 18-22 px text, themed 56 px fields with red focus border, equal-width 64 px buttons.
Before/after: `ui_lobby__host_en`, `__host_tr`, `__join_*`, `__internet_*`.

## Loading screens (ui_loading, ui_loading_card)
- Race loading card had an empty top half and no brand -> fixed: wordmark top-left.
- Router card (ui_loading_card) unchanged, checked at both sizes.
Before/after: `ui_loading__loading_1920x1080`, `ui_loading__loading_iphone_2796x1290`.

## Other screens looked at, no change
Pause (ui_pause), records (ui_records, TR/EN), free race panel (ui_free_race): no defects found at either size; records GERI bar on a phone is full width by design.

## App Store sets
`docs/release/screenshots/iphone_6_9{,_en}` (2868x1320) and `iphone_6_1{,_en}` (2556x1179), nine frames each, regenerated from fresh
harness runs of `tod_tracks` (--phone --size=2868x1320, TR and EN), `garage`, `ui_event_select`, `ui_district_map`, `evidence_career --only=results`.
Frames inspected as contact sheets (TR and EN); no truncation, no placeholder text. Build step: `store.py`-style resize and centre crop of the harness PNGs (not committed).
Known: garage frame shows the paint tab; the results frame is the first-win frame from the career bot.

## Tests
Full suite: see PROGRESS.md / the commit message for the final line. `evidence/test_results.json` and `evidence/handling/*.json` restored after the run.
