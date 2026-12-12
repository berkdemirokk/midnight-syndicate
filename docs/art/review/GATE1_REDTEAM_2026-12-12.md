# GATE 1 red-team review, STREET EMPIRE (2026-12-12)

Reviewer: independent, built nothing. Default REJECT. Target concept (AI art, NOT a game render): aaa-ui/docs/art/OWNER_TARGET_GARAGE_2026-12-12.png.
Bar doc: ai-wide-line/docs/research/COMPETITOR_BAR_2026-12-12.md (thin competitor evidence; its [U] items are hypothesis).
Competitor descriptions below are **from my own recollection** of CSR Racing 2, CarX Street, Asphalt Legends and NFS No Limits gameplay, not from fetched evidence.

Frames judged (all real GPU captures except the concept):
- M = aaa-camera/docs/art/review/aaa_camera/merged_sheet.jpg and merged_car_change_strip.jpg (workshop + new UI + camera merged)
- U = aaa-ui/.../aaa_ui/garage_screens_1334_tr.jpg, garage_screens_2556_tr.jpg (sub-screens, OLD room), before_tr_1334.jpg (before)
- C = aaa-cars/.../aaa_cars/aurelion_before_after.jpg
- G = aaa-garage/.../aaa_garage/workshop_phone_sheet.jpg, workshop_desktop_sheet.jpg (new room, OLD UI)
- N = aaa-int/evidence/screens/ui_aaa_review/menu_1334x750_tr.png (captured by me, merged tree HEAD 42442bad, 1 capture, untracked file)

Global note: no merged frame of any sub-screen (upgrades, visual, paint, rims, purchase, collection) in the new room exists. U was captured before the merge. That is unproven integration. The merged sheet M also shows a DIFFERENT UI from U (English labels, a "SELECT" box, a plain "UPGRADES / VISUAL / CAR COLLECTION" row, and RACE as gold slab), so I cannot tell whether U's screens exist in the merged build in the same form.

---

## 1. Garage space

**Competitor equivalent:** CSR2 showroom: a lit studio or loft with a clean floor, strong rim/key lights, car as the only bright object. CarX garage: dark real garage with gloss floor, readable props, car well lit. Concept target: arched concrete tunnel, Galata view through glass, car lift tower, warm uplights, wet marble plinth with lit ring.

**Before:** C (left column, studio frames) and aaa-ui before_tr_1334.jpg: black void, neon pillars, yellow ring. **New:** M, G.

**Differences:** The void is gone. There is now a room: concrete/dark wall, brown planked floor, red 2-post lift with a red car on it, hazard-striped columns, a lit Galata night photo, shop signs ("OTO SERVIS", "CAY OCAGI", "ARAC GIRIS"), a plinth with hazard rim. It reads as an Istanbul oto servis. That is a real step.

**Defects:**
1. It reads as a low-poly kit-bash, not a cinematic space. Walls are flat brown/dark planes, no visible concrete detail, no wet-floor reflection except on the plinth (M, all tiles; G desktop, noctra_sable side, wall region x 200-600, y 100-250 of that tile).
2. The Galata picture is a flat billboard sitting on the wall (M tile 1, upper left). It is not a window with depth, no parallax or light spill. Concept has an arched window with city depth.
3. The lift car (red) is the second most saturated object and sits directly behind/above the hero car's roof line in front and overview shots (M row 2 col 2: red lift arms cross the Aurelion's roofline). It competes with the car and clutters the silhouette.
4. Text clutter: "LASTIK", "CAY OCAGI", "YOKUSBASI OTO SERVIS" signs are cut/overlapped by the UI (back button, top bar, "LASTIK" has an overlapping glyph in M tile 1 at x 60-110, y 40-60). Looks like a bug.
5. Side and rear shots show a blank dark green/grey wall (M col 3, G desktop noctra_sable side). Camera sees dead wall; "Istanbul street details" vanish from 2 of 4 presets.
6. Hazard-yellow plinth ring is thick and busy; the concept uses a thin warm light ring. Reflection on the plinth is a flat blue-grey, no car reflection visible in M frames (car shadow/contact is faint under Kagero front shot, M row 3 col 2).
7. Lighting is flat: little tonal separation between key and shadow side, no volumetric or light shafts, no warm/cool contrast like concept.
8. Lumessa white car blows out against the grey plinth (M row 5), Kagero blue is a dark blob in the dark room (M row 3). Car-vs-background contrast is lighting-dependent, not designed per car.

**Score 54/100.** A proper room now exists, but it is a mid-poly set with billboard window, signage collisions and dead walls; nowhere near the concept or CarX-level garage.
**REJECT**

---

## 2. Camera / framing

**Competitor equivalent:** CSR2: car fills ~70-80 % of width at overview, never under UI; presets snap with smooth ease. CarX: car centered, UI thin at the edges.

**Before:** before_tr_1334.jpg (car small, left, under stat panel at 50 % of width). **New:** M, merged_car_change_strip.jpg.

**Differences:** Car is much bigger. In the 1334-class overview the car spans about 60-70 % of frame width, and 55-65 % of height. Strip shows 6 Aurelion angles consistently framed, no cropping.

**Defects:**
1. Owner asked 80-85 % of the free area. Overview tiles: car width about 60-65 % of screen (M tile 1, 4), only front view (M tile 2) fills ~35 % of width because the car is narrow from the front. Free-area math (excluding left stats column) is better, but front and rear views are small relative to the plinth: M tile 2 shows a lot of empty plinth, car approx 35-40 % of width.
2. Cars are **under UI**: the left stat block overlaps the nose of Kagero in overview (M row 3 col 1: nose at x 190-230 sits against "TOP SPEED" column) and Aurelion nose tucks beneath the stat block in M tile 1 (x 170-250). Requirement "never under UI" is violated in the overview shots; the Aurelion front splitter touches the stat bars (M tile 4, x 175-215, y 480-540).
3. The strip (car change) shows car clipping top/bottom: wheels cut at the bottom for the lower row (strip tiles 4-6, wheels touch bottom edge around y 620-640 of tile, near the RACE button), roof near the nav row.
4. Front-view cars sit in the upper-middle, with big dead space under; bottom third of the plinth is empty (M col 2). Vertical balance poor.
5. Different angles of the same car show inconsistent scale (strip: tile 3 vs tile 6 differ about 15 %).
6. UI overlaps the camera tab row ("FRONT SIDE REAR 3/4 OVERVIEW") with the wall signs (M row 1: "FRONT" sits over "OTO SERVIS" sign).

**Score 62/100.** Clear improvement and mostly clean in side views, but overview/front still tuck under the stats column and fill is short of 80-85 %.
**REJECT** (fails "never under UI")

---

## 3. Garage UI root

**Competitor equivalent:** CSR2/CarX main garage: thin left identity block (name, class, 3-4 stats), one big primary CTA bottom-right, category entry points as thin icons or pills; car dominates. Concept: left nav rail, car name in large serif tracked caps top right, 3 thin stat lines, one gold "Modifiye Et" button, 4 collection cards at bottom with hero crops.

**Before:** before_tr_1334.jpg (left stat box, right box panel with red accent tiles, strip bottom, red RACE). **New:** M, U top-left (TR labels).

**Differences:** Right upgrade panel gone, red replaced by gold, RACE is a single slab bottom-right, stat bars are thin lines, no boxes around stats. Clear improvement in density.

**Defects:**
1. Still stat labels at small size. "TOP SPEED / ACCEL / HANDLING / NITRO" at about 10-11 pt on the 1334 frame (M tile 1 and U top-left, x 14-125). Bar thin and low contrast on mid-grey wall; fails G2 (>=14 pt body, never under 10).
2. Secondary text ("HY OWNED", tiny subtitle in the desktop frame "Italy · Speed, made by hand. 1150 HP · 0-100 2.3 s") is about 8-9 pt (M row 2, left; G desktop kagero). Small text violation, directly against the owner's "no small text".
3. Bottom row "UPGRADES / VISUAL / CAR COLLECTION" are three tiny plain text links with icons, no button affordance, around 11 pt (M tile 1, y 250); weak hit targets, and poor hierarchy versus RACE. In U the same row exists. This is an admin menu look compared to the concept's single "MODIFIYE ET" plus collection cards.
4. "SELECT" renders as a boxed outline button (M row 3, x 10-100, y 865-890), a box-style element the owner explicitly rejected, and it appears in the middle of the stat column.
5. Brand block is inconsistent: "STREET/EMPIRE" logo on the top-left in some frames (M row 2, 4, 6) but absent in others, and the same logo is ALSO placed as a floating sign over the car (U tiles 1-3 at x 200-300, y 60-90, "STREET/EMPIRE" label overlapping car roof/wing). Floating sign over the car in U is a clear defect.
6. Top-center camera tabs have almost no contrast against the signage behind them.
7. No left nav rail, no collection strip with hero crops on the root; the car collection is hidden behind a text link. Concept has the strip visible.
8. Everything is TR/EN mixed across frames (M English, U Turkish); not a defect of design but evidence the sheets do not show one build state.

**Score 58/100.** Right panel and red are gone and it is calmer, but small text, boxed SELECT and a text-link action row keep it at "tidy admin menu", not premium.
**REJECT**

---

## 4. Sub-screens (upgrades, visual, paint, rims, collection, purchase)

**Competitor equivalent:** CSR2: per-part stage dots with one big cost button and stat delta. CarX: category tabs and swatches with live repaint. Concept: not shown for sub-screens.

**Before:** before_tr_1334.jpg (red-boxed upgrade tiles with "BURADAN BASLA" badge and SATIN AL in red). **New:** U (6 tiles: root, collection strip, upgrades list, visual menu, paint, locked car).

**Differences:** Sub-screens are separate, open from the right as thin lists, the car stays visible, the red is gone. Paint is 12 round swatches plus slider; upgrades are a 4-row list with price and "SATIN AL"; collection is a bottom strip of icons.

**Defects:**
1. All captured in the **old room** (U), before the merge. No merged evidence at all (see global note). Cannot accept unproven.
2. Upgrades list rows (U tile 3, x 1740-1900, y 130-290): the rows are about 9-10 pt, level pips are tiny grey dashes "0/5", price in small gold, "SATIN AL" is a micro caption. Not a 56 pt row with a big action; bar U1 not met. No stat delta preview, no stat change on selection.
3. Paint (U tile 5): swatches are decent size, but the finish slider pair "TON / PARLAKLIK" is tiny and free-slider (the CarX criticism in the bar doc). No metallic/matte grouping, 12 swatches only, no names.
4. Visual menu (U tile 4) is two bare text rows with icons; empty space above and below, no previews of rims.
5. No rims screen frame (only the menu item "JANT" exists). No purchase screen frame at all. Collection strip (U tile 2): car thumbnails are tiny (about 55 px wide) with 8 pt prices and the "KILITLI" text; a strip lacking hero crops. Car is partly covered by the strip.
6. Locked car (U tile 6, Vantaro): the red car is cropped by the right edge, nose behind the stat block "MAKS. HIZ" bars overlap the car (x 1480-1500). Header text "KILITLI · 3200 ITIBAR GEREKLI" runs into the sign and is cut.
7. The camera does not re-frame to the part being edited (paint view shows the same 3/4 as the root).
8. Header labels ("YUKSELTME", "BOYA") are fine in size, which is the one good thing; body text is not.

**Score 48/100.** Structurally on the right track but un-merged, un-verified, tiny row text, missing rims and purchase frames.
**REJECT**

---

## 5. Aurelion car

**Competitor equivalent:** CSR2/Asphalt hero cars: glossy clearcoat with a visible environment reflection, clean panel lines, lit headlamp units with depth, visible brake caliper behind the spokes, rubber tyre with sidewall detail. Concept: sculpted bodywork, LED lamp signature, gold calipers, dark rims.

**Before:** C left column (red, plus the white "stripe" artefact across the hood). **New:** C right column, M (gray), N.

**Differences:** The nose is redone, a white emissive stripe is gone, yellow calipers are visible, the five-spoke... wheels look good (best part), a rear light bar and plate exist in the rear studio shot, paint is silver-grey/blue. Lamp slits exist.

**Defects:**
1. Paint reads as grey flat/plastic in the garage (M tiles 1-3): the clearcoat shoulder highlight is a smeared stripe at best, large areas of bland mid-grey; no sharp environment reflection. In C "studio" frames it shows banded/distorted reflections (C side, "studio side" right: wavy wrinkled reflection along the body, looks like crumpled foil, x 760-1100, y 560-620).
2. Body surface wobble/dents: C right "wheel close-up" and "hood/nose close-up" show uneven facets around the front fascia and door line; the front arch and bumper have mismatched surfaces (C hood/nose right, x 640-1100, y 1560-1840). Panel gaps are not visible as gaps.
3. Front lamps are tiny dark slits plus a white LED line; no lens/projector depth (C hood close-up, x 780-810, y 1745-1770; M front view tile 2: no readable headlamps). Concept lamps are a major feature.
4. Glass is a dark mass with no reflection; cabin interior hardly readable in M side views (M col 3).
5. In N (main menu) the body silhouette has a visible polygonal cut at the nose/lower edge and a hard grey rear-wheel fender; the wing posts are thin and plain. Roof has odd dark cavity.
6. Rear wing/spoiler looks flat black box (M tile 6 x 1500-1620, y 420-480).
7. LOD claim: the "race LOD1 close" before frame is nearly black (C bottom-left: car is a few pixels; not a usable before). After frame (bottom right) looks acceptable at that distance but there is no close LOD1 versus LOD0 comparison, so "LODs not faceted" is **unproven**. The silhouette in N shows visible flat facets on the hood-to-door transition.
8. Compared to the concept or to CSR2/CarX hero cars, this is clearly a lower tier: good wheels, mediocre body.

**Score 55/100.** Wheels and calipers earn credit; the body surface, lamps and glass do not meet "clean reflections, real lamps, glass".
**REJECT**

---

## 6. Main menu

**Competitor equivalent:** CSR2/Asphalt hero car left-centre, large single Play CTA right, event strip; CarX: lighter map. Bar M1-M5: hero car >= 45 % height, one filled CTA + secondary tiles, header single row, no popup.

**Before:** before_tr_1334.jpg bottom-left (2x2 photo tiles, red OYNA, car lower left, "SURUM 1.0" overlapping CTA). **New:** N.

**Differences:** The tile grid is now a plain 4-row list, gold OYNA button, car larger (about 45-50 % of height), reflection on floor, header one row, red mostly gone. Cleaner.

**Defects:**
1. The 3D room is not present; the menu background is near-black with the left Istanbul window slice and two vertical lines (N). It does not link to the new workshop; a black void again behind the car.
2. Car is clipped by nothing but the front wheels sit in a dark reflection with smeared, blurry floor reflection (N, x 150-750, y 430-560): reads as a streaky smear, not a polished floor.
3. The list panel (KARIYER / HIZLI YARIS / GARAJ / POLIS TAKIBI) is a translucent box column occupying the right 36 % of the screen, full height; that is the box-based UI the owner rejected and four equal-weight items. Icons are tiny and generic.
4. Event info text (ORTAKOY · GECE · 2 TUR · 5 RAKIP, stars, rewards) is about 12-13 pt, grey on near-black; the star outline row at 12 pt is poor.
5. "SURUM 1.0" sits near the bottom centre, low contrast, odd place.
6. Header: ITIBAR bar and the stat column are fine but not aligned; the SEHIRLER / AYARLAR links look like web nav.
7. "AEROVANE" brand icon is a red blob (N, x 62-82, y 548-566), the only red left, looks like an error dot.

**Score 63/100.** Clearly cleaner and the OYNA is strong, but it is still a boxed list over a black void; not premium and not connected to the new garage.
**REJECT**

---

## Overall Gate 1 verdict: REJECT (about 57/100 average)

What earned credit: the void is replaced by an Istanbul workshop, the right panel and most red are gone, cars are larger, calipers and wheels on Aurelion are good, gold is a calmer accent.
Why it fails: (1) cars still sit under the stat column; (2) the room is a flat kit-bash with a billboard window, dead walls on side/rear, and a competing red lift car; (3) small text everywhere (8-11 pt) against an explicit owner rule; (4) boxed items (SELECT, main menu list) remain; (5) sub-screens are un-merged and rims/purchase have no frames; (6) Aurelion body surfaces, lamps and glass are below hero grade, LOD claim not evidenced; (7) the main menu does not use the new room. The concept is far away (no window with depth, no lamp signature, no lit ring, no collection cards with crops).

This is a C+ / B- first revision, not a Gate. Expect 2 more cycles.

## Top 8 fixes, ranked by visual impact

1. **Car-over-UI in garage camera** (aaa-camera framing solver, garage camera script): reserve the left stat column as a hard exclusion rect (and the top tab row) in the fit; shift the car centre right and up by that margin and enlarge so width = 80-85 % of the free rect. Add the test "no hull pixel inside UI rects" on all 7 screens. Evidence: M row 3 col 1, M tile 4.
2. **Room lighting and set dressing** (aaa-garage workshop scene): replace the billboard Galata with a framed arch window with a lit interior reveal and some depth/parallax; add key and rim light with warm/cool split, a wet-concrete floor with real reflections extending beyond the plinth; drop wall dead zones on side and rear views by adding props (shelving, tyre racks, tool cabinets, street door) at those camera angles. Evidence: M col 3, G desktop noctra_sable side.
3. **Remove clutter behind the car**: move the red lifted car out of the overview/front sightline (or desaturate and lower it), delete the floating "STREET/EMPIRE" sign over the car (U tiles 1-3), fix the sign glyph overlap ("LASTIK", "OTO SERVIS") under the UI.
4. **Type size pass** (UI theme / garage stat block): body >= 14 pt, secondary >= 11 pt, remove the 8-9 pt subtitle line or move it to a detail sheet; the stat lines get 14 pt labels and 18 pt values. Evidence: M row 2 left block, U tile 3 list rows.
5. **Aurelion body and lamps** (aaa-cars Aurelion model/material): fix the wobbly reflection (smooth normals/tangents across the front fascia and doors, check the clearcoat normal map), model real headlamp units with a lens and inner projector plus DRL, add a glass reflection and tint with visible interior. Evidence: C right "studio side", "hood/nose close-up", M tile 2.
6. **Sub-screens in the merged build**: capture upgrades, visual, paint, rims, collection and purchase in the new room at 1334 and 2556; make upgrade rows >= 56 pt tall with a large buy target, stat delta preview and level pips at readable size; add rims tiles with real previews; replace the paint sliders with a finish toggle (gloss / metallic / matte) and name the swatches. Camera re-frames to the part edited.
7. **Replace boxes**: turn "SELECT" into a gold pill/primary CTA in the bottom-right slot (never inside the stat column); make the bottom row (UPGRADES / VISUAL / CAR COLLECTION) one prominent "MODIFIYE ET" button plus a visible collection strip with hero crops as in the concept.
8. **Main menu in the new world**: render the menu over the workshop (or a dimmed version of it) instead of near-black; shrink the right list into a lighter stack of 3-4 items with no panel background; fix the floor reflection smear; swap the red brand blob for a proper Aerovane mark; move "SURUM" to a corner.

Not verified: LOD0 vs LOD1 comparison; any phone-size (2556) merged frame; any live transition timing. Only one capture run (N); the sheets were reviewed at reduced size, so pixel numbers are +/- 10 %.
