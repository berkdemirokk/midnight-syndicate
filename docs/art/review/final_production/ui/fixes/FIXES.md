# UI fixes, branch final/uiaudit, 2026-12-14

Before frames are the audit frames (`scratchpad/ui/...`, raw PNGs stay out of git); after frames are fresh serial-runner captures of the same frame
(`ui_audit --lang=<l> --sizes=1334x750,2556x1179`, desktop GPU RTX 5060 Ti, not an iPhone). Sheet = left before, right after.
Defect numbers are the ones of the fix task (the numbering of UI_AUDIT.md differs).

| # | Wrong | Changed | Sheet |
|---|---|---|---|
| 1 | `GarageText.DICT` had "ca" for 1 of 26 keys, so the Catalan garage was English | Catalan for every key (es was already complete) | d01_ca_garage |
| 2 | `cities/istanbul/city.json` had only tr/en for the tagline and the 8 track names | es and ca added (also `country_names` es/ca for dubai, milano, monaco, paris, tokyo, and `languages`) | d02_city_es_text |
| 3 | Phone page area is a fixed 4-row height (524 px); the paint page (3 swatch rows + FINISH) is taller, so FINISH was cut and faded | `GarageHud._fit_page_scroll`: the page area takes the height of the page it shows, up to the room below the panel head; it scrolls only beyond that | d03_paint_finish |
| 4 | Part name label was clipped with an ellipsis (NEUMATI...) and also shared its row with the marker | `_fit_part_name`: the name shrinks (to 60 %) to the width its row gives it; the marker moved out of that row's right end | d04_tyres_label_es |
| 5 | The "\" was a skewed (-0.35) pearl `Panel` on purpose: the first-upgrade marker beside the price, and the class tick before HY. Not a font glyph | both are now Acid Lime bars: the class tick leans like the brand blade (+0.22), the row marker is an upright bar left of the name, aligned with it | d05_stray_slash, d05_stray_slash_row |
| 6 | Career detail: the stat rows ran into the START row with no room | hero art 150 -> 118 (phone) gives two more rows; `ScrollFade` is now opaque at the edge (3 stops, 64 px) so a row cut by the scroll edge vanishes; the area still scrolls | d06_career_detail |
| 7 | District map detail: scroll area content did not fit; the closing note was cut by RACES | phone: smaller district name and rep/qualifier values (heading -> body) so every stat block is whole; the note starts above RACES and scrolls with the same fade | d07_map_detail |
| 8 | Header title was `clip_text` beside the level chip | `FitLabel` (`ui/theme/fit_label.gd`, `MSTheme.make_label(..., fit=true)`): `screen_header` titles shrink to their width (never below the phone reading floor) | d08_map_title_es |
| 9 | Name and meta labels of a pursuit card set the row's min width, pushing the multiplier under the scrollbar | name is a `FitLabel`, meta clips with an ellipsis, so the multiplier keeps its place | d09_pursuit_tr |
| 10 | Featured card: two-line name and two-line meta grew up over the car; the long nav entry ran on over the car at 2556 | name is one fitted line (ellipsis last), meta max 2 lines; the four nav entries share one size, stepped down until the longest fits its row | d10_main_card_es, d10_main_nav_es_2556 |
| 11 | City cards were cut by the row edge (PROXIMAMEN); the hero name (177 px) ate the track list | `_fit_cards`: whole cards only (3 at 1334); phone name is a fitted label at display size | d11_city_cards_es (track list: d02_city_es_text) |
| 12 | DERRAPE overflowed its pad; the nitro gauge sat on the drift pad | label shrinks into the pad (`touch_controls.gd`); `RaceHUD.GAUGE_GAP` 12 -> 28 | d12_touch_es |
| 13 | Dropdown arrow was the engine's 8 px default; the credits label ran under its own scroll bar | theme icon: the back chevron rotated, 24 px; credits label has a right inset | d13_settings_arrow, d13_settings_credits |
| 14 | tests | see below | - |

## Tests
- `test_ui.gd::test_i18n_keys_complete_and_used`: tr, en, es, ca (was tr, en).
- `test_l10n_coverage.gd`: `test_garage_text_has_all_four_languages` (every GarageText key, same format specifiers, Catalan not the English text) and `test_city_texts_have_all_four_languages`.
- `test_garage_screens.gd`: paint FINISH row inside the viewport and the page area on the phone; part names fit and the marker is an upright Acid Lime bar (es, ca, tr).
- `test_ui_fit.gd`: `FitLabel` shrinks, dropdown arrow is drawn.
- Changed on purpose: `test_ui_main_menu.gd::test_featured_name_whole_and_districts_clear_of_nav` pinned "the featured name is never trimmed, two lines". Task item 10 asks for the opposite (one line, shrink, ellipsis last), so it now asserts one line, shrunk to the column, ellipsis only as the last resort.

## Files outside `game/ui` touched (the defect lives there)
`game/race/pursuit/pursuit_select.gd` (9), `game/vehicles/touch/touch_controls.gd` (12), `game/cities/*/city.json` (2).

## Not fixed / notes
- Career and map detail panels still scroll (they hold more rows than 1334x750 has room for); the cut row now fades out under the scroll edge instead of showing half a line.
- District map label crowding (YILDIRIM/GALATA/NISANTASI, CORONA DE LA CIUDAD at the map edge) is audit item 16 and was not touched.
- Desktop (non-phone) paint page and the 1920/2048 garage sizes were not re-captured: the paint fix only changes the phone page area.
