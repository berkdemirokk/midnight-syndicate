# GATE 1 red-team RE-REVIEW (R2), STREET EMPIRE, 2026-12-12

Reviewer: independent, built nothing. Default REJECT. Build: visual/aaa-overhaul at 0b200e6e, worktree aaa-int.
R1 report: docs/art/review/GATE1_REDTEAM_2026-12-12.md (57/100, REJECT). Bar: ai-wide-line/docs/research/COMPETITOR_BAR_2026-12-12.md (thin evidence).
Competitor comparisons are **from my own recollection** of CSR Racing 2, CarX Street, Asphalt Legends, NFS No Limits; not fetched evidence.

## Evidence (all real GPU frames of the merged build, RTX 5060 Ti, 4 captures, errors=0)
Base dir E = C:\Users\berk\car race\.claude\worktrees\aaa-int\evidence\screens
- UI-1334: E\ui_aaa_review\garage_{garage,collection,upgrades,modify,paint,rims,purchase}_1334x750_tr_tr.png
- UI-2556: same names with 2556x1179 (viewed garage, upgrades, purchase)
- Menu: E\ui_aaa_review\menu_1334x750_tr_tr.png (and 2556)
- GA-desktop: E\garage_aaa\desktop_{bosfor_yildirim,kestrel_vanta,noctra_sable}_{overview,front,side,rear34,closeup}.png (viewed Aurelion x4, Kagero overview, Lumessa side)
- GA-phone: E\garage_aaa\phone_bosfor_yildirim_{overview,front,side,rear34,closeup}.png (viewed overview)
- Sheets: aaa-cars\...\aurelion_before_after.jpg, aaa-garage\...\workshop_r6_phone_sheet.png (pre-merge UI), aaa-ui\...\gate1_r2_garage_1334_tr.jpg
- Harness-measured framing (FRAME lines): car/free-area width overview 0.80 desktop (Aurelion), 0.74 Lumessa, 0.69 Kagero; phone Aurelion overview 0.57; front view 0.40 desktop / 0.28 phone; side 0.82 / 0.69; rear34 0.68 / 0.48. Height ~0.82 everywhere. All "inside=true".
- Not viewed: kestrel/sable front/rear/closeup, phone front/side/rear/closeup, 2556 collection/modify/paint/rims, EN language frames (TR only run for sub-screens; desktop garage_aaa is EN). No timing/transition evidence.

Merge verified: for the first time, all six sub-screens plus purchase exist in the new room at both sizes. That closes R1's "unproven integration".

---

## 1. Garage space
R1 54.
**Frames:** UI-1334 garage/upgrades/paint/rims; GA-desktop overview/front/side/rear34; sheets.
**Changed since R1:** Large step. Real set dressing now: ceiling light bars and rafters, concrete columns, shelving with tyres, tool wall, "OKUSBASI OTO SERVIS"/"CAY OCAGI" signs, hazard columns, framed Galata window with a lintel and sill, wet-looking floor with reflections beyond the plinth, thin warm gold ring (no longer thick), front and rear views now show shelving, tyre stacks, a lifted car, and a street door. The red lift car is now dark and pushed right, no longer competes. Dead-wall is reduced (front/rear are populated). It reads as an Istanbul oto servis, not a loft, no arches.
**Defects:**
1. Side view is still a blank dark-green garage-door wall with three hazard pillars (GA-desktop side, region x 1100-1700, y 0-250; Lumessa side same). One of four presets is dead wall.
2. Galata window is still a flat photo plane; no depth or light spill on the floor (UI-1334 garage, x 265-550, y 115-205).
3. Floor reflections are noisy vertical smears (UI-1334 paint, y 600-740, and menu); reads as a streaky texture, not polished concrete. The brown floor is a bit muddy.
4. Ceiling light bars and rafters sweep through the camera tab row and strike through labels ("ON" in modify and rims, "ARKA 3/4" in paint; UI-1334 modify y 70-90). Looks like a bug.
5. Lighting is still low-contrast mid-brown everywhere: no strong key/rim split; the grey Aurelion does not separate from the plinth (see Aurelion).
6. Bare wall panel plus tool-board signage clips under the tab row in overview (GA-desktop overview, x 1040-1230, y 40-100).
**Score 68.** Genuine room now. Still a mid-poly kit with a billboard window and one dead preset.
**REJECT** (the CarX-class bar is a polished, directional-lit garage; this is not there)

## 2. Camera / framing
R1 62.
**Frames:** GA-desktop overview/front/side/rear34, GA-phone overview, UI-1334 all, UI-2556 garage/upgrades/purchase.
**Changed:** Measured, not eyeballed: overview fills 0.80 of free width desktop, ~0.82 height; the root screen car no longer touches the stat column (UI-1334 garage: nose x 430 vs stats right edge 265). Upgrades and purchase keep the car clear of the left block. Stat column exclusion works. Car no longer cut by the bottom strip.
**Defects:**
1. Front view is only 0.40 (desktop) / 0.28 (phone) of free width: narrow car on a huge plinth with a lot of empty floor (GA-desktop front, x 430-1900). It fails 80-85 % by a wide margin.
2. Phone overview is only 0.57 of free width (GA-phone overview): the free rect still carries the left stats column, the bottom strip and a wide right area, so the car is not at 80-85 %. The root screen on phone is the build the owner will use.
3. Sub-screen cars (modify/paint/rims) are shoved to the left: plinth is cropped by the screen edge and the nose is a few pixels from the edge (UI-1334 modify, x 0-140; paint/rims likewise). Composition is off-centre and lopsided.
4. Camera framing changes between screens with no consistent scale: root car ~700 px wide, upgrades ~560, modify ~700 but left-cropped, purchase cropped at right (Vantaro wheel at x 1230 of 1334; UI-2556 purchase car runs to y 950 and the plinth bottom is cut).
5. Paint/rims do not re-frame to the wheel or body being edited (rims screen shows the same 3/4 body view).
6. Hero car sits partly behind the strip's top edge in collection (UI-1334 collection, nose y 480 vs strip y 570): tight but acceptable.
**Score 72.** Real improvement; "never under UI" now met in the frames viewed. The fill target and consistency are still missed on phone and front view.
**REJECT**

## 3. Garage UI root
R1 58.
**Frames:** UI-1334 garage, UI-2556 garage, GA-desktop overview.
**Changed:** SELECT is no longer boxed inside the middle of the stat column on the root for the owned car (still appears in the desktop frames for non-selected cars, see below). One gold RACE slab bottom-right (>=56 pt, strong). MODIFY is now a labelled action beside it with a brush icon. Stats are 4 thin bars with 14+ pt labels at 1334 (UI-1334 garage: label cap height ~17 px, values ~22 px). Left subtitle and "1150 HP . 0-100" line are gone from the phone profile. Collection strip is visible with real thumbnails and prices; classics divider. Car name is large. Floating STREET/EMPIRE sign over the car is gone.
**Defects:**
1. Desktop layout (GA-desktop) still carries the 8-9 px-equivalent subtitle "Italy . Speed, made by hand." and "1150 HP . 0-100 2.3 s . 1600 kg . V8" at ~15 px on 1920 wide (about 10 pt at 1334-equivalent): fails the owner's small-text rule. The phone profile fixed it; the desktop profile did not.
2. Desktop frame for non-selected cars (Kagero overview, Lumessa side) still shows a boxed gold SELECT slab in the stat column crowding the strip header (Kagero: x 40-360, y 652-740). Same box the owner rejected. Also the R6 phone sheet shows "SELEC" overlapped by a car thumbnail (aaa-garage sheet) if that build state persists in the merged phone profile: unverified.
3. Stray "\" glyph before the class code and next to "LASTIK" ("\ HY SECILI", "LASTIK \"): reads as a rendering artefact; class badge shape is ambiguous (UI-1334 garage x 25-45, y 270-290; upgrades y 365-385).
4. Collection strip text: prices/locked labels ~17-20 px, fine; but the thumbnails are ~80 px wide and tiny, no hero crops. Strip is a plain list, not cards. Concept shows cards.
5. Top row: REP/CASH values are strong; but the tab row (ON/YAN/ARKA/GENEL) has no contrast plate and runs into room signage and lights.
6. Brand is inconsistent: STREET/EMPIRE logo appears in desktop frames and is absent in phone frames. Acceptable as profile difference, but mixed EN labels ("OVERVIEW") versus TR ("GENEL") shows the tab names differ in meaning.
7. The "Modify" action is a tiny text link left of RACE, with ~110 px hit box on 1334; secondary but low affordance. Press target likely under 44 pt on its label width alone (unverified).
**Score 70.** Clean, gold-restrained, readable on phone. Desktop text sizes and the SELECT box remain.
**REJECT** (marginal; desktop profile small-text and boxed SELECT)

## 4. Sub-screens (collection, upgrades, visual/modify, paint, rims, purchase)
R1 48.
**Frames:** UI-1334 and UI-2556 (collection, upgrades, modify, paint, rims, purchase).
**Changed:** All six exist as separate screens, in the new room, at both sizes. Upgrades now show a stat-delta preview on the left (green arrow "->356", "->12,7", "->72") with bars showing the delta segment: this is the U3 item from the bar. Modify is a clean 3-item list (UPGRADES / PAINT / RIMS). Rims screen has 6 tiles with names and rim previews. Paint has 12 big round swatches. Purchase is a separate state (locked car), the rep-locked pill is dimmed gold. Header text is large. Car stays in view in all.
**Defects:**
1. Upgrades rows are ~90 px apart, OK, but pips "0/5" are ~14 px and "SATIN AL" is only a text label with no button shape (UI-1334 upgrades x 1200-1300, y 300-320): the target is not an obvious 56-pt tap area, price and action are small relative to the name. No stage dots filled and no selected row detail. Still a list, not a CSR2-style per-part card.
2. Purchase screen is not a purchase screen: for a locked car it shows a dimmed pill "3200 ITIBAR GEREKLI" inside the left stat column (UI-1334 purchase, x 30-320, y 540-625), dark text on muddy gold, low contrast, bottom-left not bottom-right, no price, no confirm, no cash vs cost line. The scenario also shows no affordable-purchase state at all. The primary CTA rule is not met.
3. Paint still uses free HUE/BRIGHTNESS sliders (TON / PARLAKLIK) with 2 tiny knobs (UI-1334 paint y 540-610): the exact CarX criticism from the bar doc (and the owner asked paint separate). No finish toggle (gloss/metallic/matte), no grouping, no swatch names, no selected ring visible on any swatch.
4. Rims: only 6 designs (bar: 8+), tiles ~60 px, dim, no selected state, no price, and tile labels on the right column look like text links (UI-1334 rims). The car's wheels are not visibly previewed on selection (unverified: no after frame).
5. Camera does not move to the wheel or the body for rims/paint (same body 3/4 shot).
6. The Modify list is bare: three text rows with large empty space below (UI-1334 modify y 520-740); no previews or state.
7. The collection screen is just the strip: no filter, no class badges, no car stats compare, and "KLASIKLER" divider is small. Locked cars use a lock icon with no rep requirement shown until selected.
8. Panels have no background plate: the right panel text sits directly on a busy room (lift car, shelving) with only a faint gradient (UI-1334 upgrades x 940-1300, y 100-300: "YUKSELTME" over the lifted car).
9. Not seen: the actual buy/upgrade interaction, count-up, and the paint-apply animation; frames are static states only.
**Score 62.** Structure is now right and merged, with real separation. Weak primary actions, sliders, thin rims, a non-functional-looking purchase screen.
**REJECT**

## 5. Aurelion
R1 55.
**Frames:** aurelion_before_after.jpg, GA-desktop overview/front/side/rear34, GA-phone overview, UI-2556 upgrades, menu.
**Changed:** Gains confirmed: front fascia has real headlamp units, hood vents and a badge; calipers are red and visible in the spokes; five-spoke wheels with discs read well; rear shot is the strongest (lamp bar, plate, twin exhausts, carbon wing) (GA-desktop rear34). Side view is clean with a carbon sill and side intake. In the menu the silver paint finally reads glossy with a visible reflection band (menu).
**Defects:**
1. In the garage, the paint is a dull mid-grey with a smeared white streak patch over the left front fender; no controlled shoulder highlight and low contrast with the grey plinth (GA-desktop overview, x 520-900, y 340-600; UI-1334 garage x 430-640). The menu silver looks much better than the garage grey: the garage lighting hurts it.
2. Front splitter and lower nose are a jumble of white flat shards and shaded fins that look like geometry errors or blown-out planes (UI-1334 collection x 230-520, y 400-490; GA-desktop overview x 520-900, y 440-590). This is the single ugliest region of the hero car and is visible in every 3/4 shot.
3. Surface waviness remains on the side (GA-desktop side, along the door and rear fender, x 1000-1650, y 290-470): wobbly reflection, no panel-gap lines.
4. Glass is a black mass; interior barely readable in 3/4 (UI-2556 upgrades x 1000-1400, y 450-520).
5. Front view: hood vents are three black scratches and the fender "gills" look like dark cut-outs; lights in front view are tiny (GA-desktop front, x 850-1400, y 280-460).
6. Rear wing is still a flat sheet with two thin posts; no end plates (GA-desktop side, x 500-750, y 200-280).
7. LOD claim still not evidenced (the sheet "race LOD1 close" is a distant, tiny frame).
8. Other cars in the garage are weaker: Kagero (blue) is a flat low-poly dark blob with hard white splitter planes; Lumessa (white) blows out and the wheel spokes are flat fans. These are not Gate 1 scope, but the garage shows them if the player scrolls.
**Score 60.** Credible hero wheels, rear and lamps; nose/splitter and body reflections remain below CSR2/CarX hero quality.
**REJECT**

## 6. Main menu
R1 63.
**Frame:** E\ui_aaa_review\menu_1334x750_tr_tr.png (and 2556).
**Changed:** The menu now shows the Galata window slice and a lit floor; car is bigger (~50 % of height) and silver reads better; STREET/EMPIRE logo present; header is one row; one gold OYNA; the red brand blob is now a proper roundel. Event text is now ~17 px, readable.
**Defects:**
1. Still not the new garage: the background is near-black with a strip of city photo at the top; no workshop (menu, x 0-1334, y 200-750).
2. The right-hand 4-item list is still a translucent full-height panel and it overlaps the car's rear wing and quarter (menu x 820-900, y 215-330): fails M1 (<5 % overlap) and the owner's "never under UI".
3. Floor reflection is a blurry smear that includes a hot bright streak right of the car (menu x 650-950, y 420-620), looks like a rendering error.
4. SURUM 1.0 floating in the centre bottom (x 600-730, y 685-700); SEHIRLER / AYARLAR float without affordance.
5. Equal-weight list items, tiny generic icons; four options plus event text plus OYNA is still crowded.
**Score 66.** Cleaner, but the same structural problems as R1; slight gain only.
**REJECT**

---

## Summary table
| Area | R1 | R2 | Verdict |
|---|---|---|---|
| Garage space | 54 | 68 | REJECT |
| Camera / framing | 62 | 72 | REJECT |
| Garage UI root | 58 | 70 | REJECT (marginal) |
| Sub-screens | 48 | 62 | REJECT |
| Aurelion | 55 | 60 | REJECT |
| Main menu | 63 | 66 | REJECT |
| **Average** | **57** | **66.3** | **REJECT** |

## Overall verdict: REJECT, 66/100 (B-/C+, up 9 points)
What earned credit: real, merged workshop; all six sub-screens separately exist in it (R1's integration gap closed); car now measured at 0.80 free-width on desktop overview and not under UI; gold-only accent; stat-delta preview on upgrades; Aurelion rear, wheels, calipers and lamps; thin ring and plinth.
Why it still fails Gate 1: (1) the Aurelion nose/splitter shows geometry-error shards on every 3/4 frame and its garage paint is a dull grey that does not separate from the room; (2) the phone root fill is 0.57 and front view 0.28-0.40, short of 80-85 %; sub-screen cars are cropped left; (3) the purchase screen is a dim label, not a CTA; paint is still free sliders; rims have 6 tiles; (4) ceiling lights strike through the tab text, side view is a dead wall, the window is a billboard; (5) desktop profile still has ~10 pt text and a boxed SELECT; (6) menu is a black void with a box list over the car.
Expect 1-2 more cycles. Not ready for owner sign-off.

## Top 6 remaining fixes (by visual impact)
1. **Aurelion nose/splitter and paint** (aaa-cars Aurelion mesh + material, game/devtools/scenarios/aaa_aurelion.gd): rebuild the front lip/splitter and the lower fascia as clean surfaces (merge or smooth the white shard planes, fix normals), kill the smeared white patch on the left fender, give the garage paint a darker, more saturated clearcoat with a controlled shoulder highlight so the car separates from the grey plinth. Visible in every 3/4 frame.
2. **Fit the car to 80-85 % of the free rect on phone and front view** (garage camera/framing solver, car_screen_rect and per-view distance): raise the phone overview from 0.57 and front from 0.28/0.40; re-centre the car on the plinth in modify/paint/rims so it is not cropped at the screen edge; add a test that fails below 0.78 on overview/side and below 0.6 on front.
3. **Make purchase a real screen and replace paint sliders** (garage HUD purchase/paint screens): bottom-right >=56 pt gold CTA with price and cash-after line, plus a confirm; dimmed "needs rep" shown as a disabled pill with the requirement, not dark-on-mud text in the stat column. Paint: replace TON/PARLAKLIK with a gloss/metallic/matte toggle, group the swatches, add a selected ring and names.
4. **Upgrade rows and rims tiles** (upgrades and rims screens): make each upgrade row a tappable card (>=56 pt) with a visible BUY button shape, 16+ px pips and the stat delta line; add 2+ more rims (8 total), selected state, price, and a wheel close-up camera when the rims screen opens.
5. **Room polish** (workshop scene): move or hide ceiling bars that cross the tab row (UI-1334 modify, rims) or add a subtle top gradient plate behind the tabs; give the side camera a real backdrop (shelving, tyre wall, open door) instead of the green door; make the Galata window a real recessed opening with light spill; reduce floor-reflection noise.
6. **Desktop profile text and SELECT box, then the menu** (garage_stats.gd/theme desktop profile, main_menu.tscn): drop or enlarge the 10 pt subtitle and spec line on desktop (>=14 pt or remove), turn SELECT into a gold pill outside the stat column; menu: render over the workshop (dimmed), drop the translucent panel so the list cannot overlap the car wing, fix the floor smear, move SURUM to a corner.

Not verified: LOD0 vs LOD1; the actual buy/paint/rim apply interaction and animation; timings; EN sub-screens; 2556 collection/modify/paint/rims; kestrel/sable front/rear/closeup; phone front/side/rear/closeup. Pixel estimates are +/-10 % (frames viewed downscaled).
