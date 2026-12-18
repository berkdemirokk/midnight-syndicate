# UI AUDIT 2026-12-14 (branch final/uiaudit)

Method: real GPU captures from the serial runner (desktop GPU, RTX 5060 Ti), every frame looked at as a contact sheet and suspicious ones at full size. These are desktop renders at iPhone/iPad sizes, not iPhone captures. Raw PNGs are outside git; contact sheets are in `sheets/`.
Runs used: 14 (ui_audit x4 languages at 1334x750+2556x1179, ui_audit x4 at 2556x1179 alone, ui_garage_sweep x4 languages x 4 sizes, ui_aaa_review tr/en, ui_hud_race tr/en).
Scenario changes (only under game/devtools/scenarios): ui_audit gets `--sizes=`, an HUD-with-touch-controls shot, a save-notice shot, and frees the loading card between passes; ui_garage_sweep gets `--sizes=` and `--views` (front/side/rear34).
Harness note: the first two-size ui_audit runs showed a leaked loading card over the second pass (garage..pause). That is a harness artefact (cap.load_scene does not free a Router-loaded scene), fixed, and the 2556 frames were re-captured alone (`a2556_*`). Not a game defect.
Onboarding always opens in Turkish by design (it applies the default language), so tr text in the en/es/ca onboarding frames is not a defect.

## Matrix (pass / defect / not run)

| Screen | 1334x750 | 2556x1179 | 1920x1080 | 2048x1536 | Languages |
|---|---|---|---|---|---|
| Onboarding | pass | pass | not run | not run | tr/en/es/ca (always tr) |
| Main menu | defect (es/ca/en text over car, tr wrap) | defect (es/ca nav item touches car) | pass | pass (car small, big empty area) | tr en es ca all looked at |
| Garage overview | defect (stray "\", NEUMATI cut, ca untranslated) | defect (same) | defect (panel over lift props) | defect (car small, silver nose) | tr en es ca |
| Garage front/side/rear 3/4 | defect (rear: red pipe, front: silver paint) | defect (front: car under left panel edge) | defect (rear pipe, floating car) | defect (side: blue floor patch) | en only (views are language independent) |
| Garage paint | defect (finish row clipped) | defect (finish row dim/cut) | not run | not run | tr en es ca |
| Garage rims | defect (panel over lift car, title vs chevron) | defect (labels over lift car) | not run | not run | tr en es ca |
| Garage upgrades/modify | defect (stray "\", truncated labels) | defect | pass | pass | tr en es ca |
| Garage collection / purchase / select | defect (CASH over lift car) | pass | not run | not run | en looked at; tr from aaa not inspected |
| City select | defect (list clipped, SOON cut, en text in es/ca) | defect (Dubai "SO" cut) | not run | not run | tr en es ca |
| Career/event select | defect (detail text under BASLA button) | pass | not run | not run | tr en es ca |
| District map | defect (title clipped es/ca, text under button) | not fully inspected (es/ca) | not run | not run | tr en es ca |
| Pursuit select | defect (multiplier clipped) | pass | not run | not run | tr en es ca |
| Loading | pass | pass | not run | not run | tr en es ca |
| Race HUD (mock) | pass | pass | not run | not run | tr en es ca |
| Touch controls (mock layer) | defect (low contrast labels, DRIFT label clipped es/ca) | pass | not run | not run | tr en es ca |
| Race HUD real race | defect (no player car in frame, dev label) | defect | not run | not run | tr en |
| Pause / pause over settings | pass | pass | not run | not run | tr en es ca |
| Results intro / final | pass | pass | not run | not run | tr en es ca |
| Settings (5 tabs) | defect (dropdown arrow tiny, credits line cut) | pass | not run | not run | tr en es ca |
| Store | defect (offline state, cards cut) | defect | not run | not run | tr en es ca |
| Records | pass | pass | not run | not run | tr en es ca |
| Save-failure notice | pass | pass | not run | not run | tr en es ca |
| Safe area / notch (ui_audit --notch) | NOT RUN | NOT RUN | - | - | - |
| iPhone 2868x1320 / 2796x1290 menus | NOT RUN | - | - | - | - |

2556 es/ca frames of city, career, map, store, pursuit and settings were only sampled (es main/garage seen); 1334 es/ca were seen one by one.

## Defects (critical first)

Critical: none (every action stays readable and pressable). The most serious are the major ones below.

### Major
1. Paint FINISH selector clipped and dimmed (GLOSS / METALLIC / MATTE half hidden and faded by the panel bottom): `ui_garage_paint_en_1334x750_en.png` bottom right panel x 925-1305, y 560-620; also `garage_paint_1334x750_en_en.png`, all languages; still dim at 2556. Fix: shorten the swatch grid or let the panel scroll to the finish row.
2. Garage rear 3/4: a large red pipe/cylinder prop crosses the lower right of the frame and the car looks like it floats: `garage_rear34_1920x1080_en_en.png` (pipe x 1340-1600, y 360-545 of the 933 px sheet cell), `garage_rear34_1334x750_en_en.png` lower right. Fix: move or hide the prop from the rear34 camera, or ground the car shadow.
3. Garage front view paints the car silver/white (overexposed reflection) while other views are navy: `garage_front_2556x1179_en_en.png` whole car; also 1334, 1920, 2048 front frames and the nose of the car in `garage_2048x1536_*` overview. Fix: clamp the front-view reflection or probe.
4. Truncated label "NEUMATI" (tyres) in es and ca, clipped by the stray marker: `ui_garage_es_1334x750_es.png` row TYRES at x 720-830, y 840-870; also 2556 and 2048 es/ca. Fix: shrink or wrap the label, allow the price column to move.
5. Catalan garage left in English: stat names "TOP SPEED / ACCEL", finish "FINISH / GLOSS / METALLIC / MATTE", class "HYPERCAR": `ui_garage_ca_1334x750_ca.png` left panel, `ui_garage_paint_ca_1334x750_ca.png`, `ui_main_ca_1334x750_ca.png` bottom left. Cause: `game/ui/garage/garage_text.gd` has no "ca" entries. Fix: add ca strings.
6. English left in es/ca: Istanbul tagline "The free career: eight tracks from the Bosphorus to Nisantasi" and the track list ("Neon Wharf Loop, Bosphorus Shore, Maslak...") in `ui_city_es_1334x750_es.png` and `ui_city_ca_1334x750_ca.png` (x 35-470, y 290-400). Cause: `cities/istanbul/city.json` has only tr/en for tagline and track names. Fix: add es/ca.
7. Map title clipped in es and ca ("MAPA DE LA CIUDA", "MAPA DE LA CIUT") under "NIVEL 2": `ui_map_es_1334x750_es.png` and `ui_map_ca_1334x750_ca.png` top centre x 155-585, y 25-70. Fix: let the title shrink or move the level chip.
8. Career detail panel: the MODE / chapter rows and a third row are cut under the START button: `ui_career_*_1334x750_*.png` right panel x 1400-1870, y 395-455 (all languages). Fix: make the description scroll area end above the button row.
9. District map right panel: description text cut by the RACES button ("Eleme yarislarinda podyuma cik ve", "Reach the podium in the qualification"): `ui_map_en_1334x750_en.png` x 605-900, y 985-1000. Fix: same as 8.
10. Store: only text is visible, offline notice and cards cut mid-line with no scroll cue, no prices or BUY buttons are visible (store unreachable in the capture): `ui_store_en_1334x750_en.png` cards x 985-1880, y 760-960. Purchases UI is therefore NOT verified. Fix: make the capture show the loaded state and add a scroll cue.
11. Real race HUD frames contain no player car (road only): all six `hud_race_*` frames, e.g. `hud_race_2556x1179_24s_en.png`; the touch pads are also not drawn in the real race at this scale. Not confirmed whether the camera is a hood camera; needs a check on device. Also the HUD shows the dev label "City 01 | 2.2 km" in tr/en: `hud_race_1334x750_tr.png` top centre.

### Minor
12. Main menu: the mission card text overlaps the car body at 1334 in es/ca (`ui_main_es_1334x750_es.png` x 1560-1880, y 305-360) and "PERSECUCION POLICIAL" touches the car nose at 2556 (`menu_2556x1179_es_es.png`, `ui_main_es_2556x1179_es.png`, x 1280). The 2556 line "RIVALS" also wraps to a second line over the star row in en/tr/es/ca. Fix: cap the card width and shorten or ellipsis the title.
13. Stray "\" glyph beside the TYRES/LASTIK row (all languages and sizes): `ui_garage_en_1334x750_en.png` x 1150-1170, y 365-390; also the "\HY" status chip reads as noise next to SELECTED. Fix: remove the highlight marker or make it the Acid Lime bar.
14. City select: "Tokyo COMING SOON" / "Dubai COMING SOON" / "PROXIMAMEN" cut at the card edge (`ui_city_en_1334x750_en.png` x 530-650, y 470-485; `ui_city_en_2556x1179_en.png` Dubai) and the track list shows one line only in en/es/ca at 1334 (bottom row hidden).
15. Pursuit select: the multiplier "x1.75" / "x2.00" is cut by the scrollbar in tr/es/ca at 1334 (`ui_pursuit_tr_1334x750_tr.png` x 1385-1437, y 1415-1630 of the sheet).
16. District map: labels YILDIRIM / GALATA / NISANTASI touch each other; "CORONA DE LA CIUDAD" touches the map edge (es).
17. Garage rims panel sits over the lift with the hanging car and the orange post, labels ("GUNMETAL", "GRAPHITE", "METAL OSCURO") lose contrast: `ui_garage_rims_es_1334x750_es.png` x 560-780. REP/CASH sit over the same hanging car in `garage_collection_1334x750_en_en.png` top right. Signs on that board are hidden behind the right panel at 1334 and 1920.
18. Rims title "LLANTAS" overlaps the back chevron and a ceiling light line in es/ca: `ui_garage_rims_es_1334x750_es.png` x 560-740, y 1265-1295. Top tab row is crossed by ceiling light bars at 1334 and 2048 (`garage_rear34_2048x1536_en_en.png` OVERVIEW/UPGRADES).
19. iPad 2048x1536 garage and menu: the car fills about a quarter of the frame, the bottom half is empty floor (`garage_2048x1536_en_en.png`, `menu_2048x1536_en_en.png`); the side view has a blue-white floor patch at the bottom (`garage_side_2048x1536_en_en.png`).
20. Touch controls (mock layer): FREN/BRAKE/NITRO/DRIFT labels are small and low contrast, DERRAPE/DERRAP clip the button edge in es/ca, the DRIFT pad touches the nitro gauge: `ui_hud_touch_es_1334x750_es.png` x 875-950, y 930-1005 of the sheet. Buttons themselves are large enough (about 64 pt at 1334). Notch/safe area NOT RUN.
21. Settings: dropdown arrow glyph is almost invisible (all tabs/sizes, right end of each dropdown), credits line with URL is cut at the right edge in the About tab.
22. Language leftovers: HUD drift label reads "DRIFT" in tr while the touch pad says "DRIFT" with tr dotted I; the ES ordinal "2o" is a tiny ring far from the digit (`ui_results_intro_es_1334x750_es.png`).
23. Desktop 1920 garage: left tagline "Italia - Velocidad hecha a mano." and bottom hint text sit on the dark floor at 11 px, hard to read.

## Not run
Notch/safe-area frames, 2796x1290 and 2868x1320 menus, 1920/2048 for every non-garage screen, es/ca 2556 city/career/map/store/pursuit/settings individually, a loaded store with prices, a real iPhone.
