# Independent review of the UI audit fix batch (11f1dd10c)

Reviewer: separate pass, fresh captures (ui_audit en and ca at 1334x750 and 2556x1179; ui_garage_sweep es at 1334, 1920, 2048, 2556). Raw frames are outside git.

Verdict: accept_with_fixes. No blocker. Items 6, 7 and 10 are only partly fixed.

## Diff review
- Files outside game/ui: pursuit_select.gd (defect 9) and touch_controls.gd (defect 12). Both are where the defects live. Nothing under showroom, world, vehicles car code or garage_framing was touched.
- Tests: test_ui_main_menu changed three assertions (old: name never trimmed, two lines). New ones assert one line, ellipsis, shrunk to the column. This is a deliberate layout change and the new set is stricter on fit; counted as equal. test_ui language list widened (stricter). New tests added, none removed or loosened.

## Per defect (fresh frames)
1 Catalan garage: fixed. All 26 keys have ca, text is correct Catalan. Small inconsistency: car_selected says TRIAT while the HY chip uses SELECCIONAT from I18n.
2 City es/ca text: fixed (tagline, track names, countries).
3 Paint FINISH row: fixed at 1334x750 and 2556x1179. 1920 and 2048 paint were not in the sweep.
4 TYRES label es/ca: fixed (NEUMATICOS, PNEUMATICS whole, price and BUY intact) at 1334, 2048, 2556.
5 Stray backslash: fixed. Acid Lime upright bar left of the row name, lime lean tick before the class chip.
6 Career detail: partly. CHAPTER and MODE are whole and the scroll area ends above FREE RACE / START. The LAPS row is still half faded at the bottom edge at 1334 (and RIVALS at 2556); it scrolls.
7 City map note: partly. The text area ends above RACES, but the note shows one and a half lines and the rest is below the fold (1334 en and ca, also 2556).
8 Map title es/ca: fixed (MAPA DE LA CIUTAT whole beside NIVELL 2).
9 Pursuit multipliers: fixed in ca at 1334 and 2556 (x3.00 to x1.75 whole, no scrollbar overlap).
10 Main menu: partly. No overlap with the star row any more and 2556 title is clear. At 1334 en and ca the first letters of the mission title ("Reverse:", "Invers:") still sit on the car's front wheel, and the meta line still wraps with "RIVALS" alone on line 2 (also seen at 2048 es: "3 / RIVALES").
11 City select: partly. PROXIMAMENT/PROXIMAMENT is whole and the track list shows several lines. But the ca card "EN DESENVOLUPAMENT" breaks mid-word ("DESENVOLUPAM / ENT") at 1334 and 2556, and the track bullets wrap with an orphan dot at line ends.
12 Touch es/ca: fixed. DERRAPADA sits inside its pad; the gauge clears the pad by a visible gap.
13 Settings: fixed. Dropdown arrows clear; About credits URL wraps inside the panel.
14 Tests: fixed (see below).

## Regression check at 2556x1179, 1920x1080, 2048x1536
No overlap or off-screen buttons found in garage (paint, upgrades), main, map, career, city, pursuit at 2556; garage and main at 1920 and 2048 in es. The 1920 es garage is dense (stat rows run under the upgrade panel edge), not compared against a pre-fix frame.

## Strings
Spanish and Catalan strings read correctly (Bosforo/Bosfor, Galata/Galata accents, country names). No Spanish left in Catalan, no spelling errors found.

## Tests run
- 55 test files (ui, garage, l10n, menu, hud, results, settings, pursuit, touch, city, guided, brand): 279 tests, 0 failed, exit 0.
- Mutation 1 (scratch, restored): removed the ca entry of garage.finish -> test_l10n_coverage::test_garage_text_has_all_four_languages FAILS ("GarageText garage.finish in ca").
- Mutation 2 (scratch, restored): removed ca of I18n menu.race -> test_ui::test_i18n_keys_complete_and_used FAILS.

## Fixes asked before ship (non-blocking)
1. Main menu 1334: cap the card meta so it does not wrap to one orphan word; move the mission card clear of the front wheel.
2. City select: stop mid-word breaks on card state text (shrink or allow smaller font for DESENVOLUPAMENT); no orphan bullets.
3. Career and map detail on phone: give the note more room or shorten text.
