# Known issues: final RC (2026-12-12)

The feature freeze is active. These issues are documented, not fixed in this RC. The severity uses the red-team scale: P0 blocks the release, P1 must be fixed before release, P2 is cosmetic or can be documented.

## Not verified (outside our reach)
- **Real iPhone test: NOT RUN.** It needs the owner to install a TestFlight build on a device. Until then the game is **not App Store ready**, and no iPhone FPS or memory figure exists.
- App Store Connect processing of build 28 was not independently checked. The upload step printed "EXPORT SUCCEEDED".

## P2: visual
- On the garage sub-screens (modify, upgrades, paint, rims), ceiling fixtures and some wall boards still sit behind the HUD panels. The counts are printed in `test_garage_boards`, not asserted. The garage root and collection screens are asserted at 0.
- Kagero: the door detail is a single seam, and pale slivers show at the rocker and rear edge in the side view.
- Lumessa: the body has no shoulder crease and still reads a little toy-like; the rear lamps are two rings.
- Aurelion: the splitter top is still pale. The front shot in the garage renders silver while the other views show navy (lighting).
- Many cars share one red paint in the 30-car audit.
- Garage free orbit: 37 poses at 7 m and 10.5 m still look through the mezzanine and pillars. The preset views are asserted clear (`test_garage_view_clear`).

## P2: evidence and tooling
- `ortakoy_benchmark`: 5 of 10 frames are loading cards. The scenario's settle time (40 frames) is too short and it has no wait argument, so those rows are invalid; the valid rows are in PERFORMANCE_REPORT.md.
- The modify purchase has no GPU capture. The purchase is covered by the headless `test_modify_purchase_flow` (price, stats, persistence, insufficient cash, max level).
- In some `tod_tracks` frames the player car is out of shot, because the capture used this PC's saved camera style (bumper view).

## P2: code and repo
- About 416 MB of shared texture memory stays resident after the first race. The resource count drifts by about +40 per race (see MEMORY_REPORT.md).
- Pursuit escape cash is paid at the escape moment; replays pay again (by design).
- Local Windows paths appear in some tracked docs. Actions are pinned to major tags.
- `nitro_bar.gd` reads the accent colour once, so a runtime preset switch only applies after a restart. Lime is the shipped default.
- The race HUD is mostly custom-drawn, so the UI fit audit covers it only partly.
