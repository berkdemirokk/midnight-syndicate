# City time-of-day audit (day, sunset, night per track)

Scope: the four race tracks (City 01 "Arden Bay", Maslak, Bogaz "Ortakoy Sahil", Galata "Karakoy - Galata").
Capture: `tod_tracks` scenario, real race scene, autopilot player, 5 rivals, chase view 10 s after GO,
1920x1080, Forward Mobile renderer, desktop only (Windows 11, RTX 5060 Ti 8 GB). These are desktop
frames, not iPhone frames.

Frames: `evidence/screens/city_tod/high/*.jpg` and `evidence/screens/city_tod/low/*.jpg` (1280 px JPG),
before copies in `evidence/screens/city_tod/before/` (High, from the committed run before this audit).

Revision 2 (correction): the first table marked frames "PASS with note" although the note named a defect class from the
rule below. Under the rule those are FAIL. Table redone. Facade close-up frames (`--facade` flag added to `tod_tracks`) are in
`evidence/screens/city_tod/before_facade/` (High, before any fix; City, Maslak and Bogaz all hours, Galata not captured
because the capture run was stopped on the owner's request).

**No preset or material fix is kept in this branch.** Four candidate fixes were written (below) but none was recaptured
after the change, so none is claimed and all were reverted. The "after" column is therefore "not done".

## Per-district PASS/FAIL (chase view, High unless noted), before = after

Rule: FAIL when a frame shows one of the listed defect classes (blown sky, black facade, missing street light, flat colour,
fog banding, unreadable road, floating props, aliasing) in the main view. A note that names such a class is a FAIL.

| Track | Day | Sunset | Night | Night Low | Reason for each FAIL |
|---|---|---|---|---|---|
| City 01 (Arden Bay) | FAIL | FAIL | FAIL | FAIL | Day: flat black rectangles (sign plates) float over the street. Sunset: same, and the road reads as an orange water surface. Night: same plates, sky near black. Low: road and car nearly black. |
| Maslak | PASS (sky barely visible, glass reads) | FAIL | PASS | not reviewed | Sunset: road is a rippled orange sheet, unreadable as asphalt. |
| Bogaz (Ortakoy Sahil) | PASS | FAIL | FAIL | FAIL | Sunset: rippled orange road. Night: dotted cable artefacts, near-black sky. Low: same cables, black sea. |
| Galata (Karakoy) | FAIL | FAIL | FAIL | FAIL | Day: navy saturated cobbles read as flat colour, dark panel floats at left. Sunset: panel plus cobble moire. Night: cobble glitter and moire, panel. Low: cobble noise. |

Facade close-up (before): City day, sunset and night read well (textured brick, lit shopfronts, neon); the back of blade signs is a
flat grey or black slab. Maslak day: glass and shop interiors read, side walls flat. Bogaz night: lit facades read, the far
sky is near black. Galata: not captured.

## Root causes found (not fixed in this branch)

1. Black floating plates (City, Galata): `--red` diagnostic on City day pixel hits `prop_sign_blade_*` MultiMesh with
   `M_SignBox` (albedo 0.3 grey) and `vertex_color_use_as_albedo = true`; the kit mesh vertex colour is near black, so the
   plates draw black. Candidate fix: exclude `M_SignBox` from vertex colour in `game/world/materials/material_library.gd`
   (`_standard`). Written, not recaptured, reverted.
2. Sunset road reads as orange water (City, Maslak, Bogaz): `TimeOfDay._make_sunset` `road_wetness 0.6`, `road_puddles 0.5`.
   Candidate: 0.25 and 0.15. Not recaptured, reverted.
3. Near-black night sky: `game/world/materials/night_sky.gdshader` defaults (`mid_colour`, `glow_height`). Candidate: lift both.
   Affects every night track, so it needs a four-track recapture. Reverted.
4. Galata cobbles: `M_Cobble` is a textured StandardMaterial3D (navy albedo, strong normal map, no anisotropic filter).
   Candidate: warm albedo, `normal_scale 0.55`, anisotropic filter. Reverted.

## Defect list

Each defect is listed once with its class from the audit brief and a file hint. Only defects in light and
environment presets are in scope for a fix in this pass. The rest are hints for the owner.

1. Floating dark panels above the roofline and beside shopfronts (City 01 day, sunset, night; Galata day).
   Class: floating props. Hint: street-front or dressing kits, `game/world/street_fronts/street_fronts.gd`,
   `game/world/street_fronts/photo_fronts.gd`, `game/world/event_dressing/event_dressing.gd`. Not confirmed
   which kit they come from. Needs a closer capture (facade angle) before a fix.
2. Blown or near-black night sky on City 01 (sky is near black, tower silhouettes are flat).
   Class: black facades / flat sky. Hint: `game/world/time_of_day/time_of_day.gd` (`preset()` at line 105 and the night branch of the environment
   code; `_make_day` at line 144, `_make_sunset` at line 213). Not changed in this pass.
3. Cobble moire and aliasing in the distance on Galata (day and night).
   Class: aliasing. Hint: paving shader `game/shaders/paving.gdshader` (mip or detail fade). Not in the
   time-of-day presets, so not changed here.
4. Dotted bridge cables on Bogaz at night.
   Class: stray light or aliasing. Hint: bridge cable mesh or its lights in `game/world/istanbul_bogaz/`. Not
   confirmed.
5. Low preset on night City 01: road and car read almost black, no reflection cues.
   Class: missing lights on Low. Hint: the Low branch of `time_of_day.gd` (`apply_lights`). Expected by
   preset design, so it is recorded, not treated as a regression.

## Evidence

- High chase frames (12): `evidence/screens/city_tod/high/`
- Low chase frames (12): `evidence/screens/city_tod/low/`
- High before (12): `evidence/screens/city_tod/before/`
- Raw runs: `tod_tracks` with `--preset=high` and `--preset=low`, exit code 0 on both.

## Not checked

- Galata facade close-up (capture stopped); Low facade frames for every track; all after-fix recaptures.
- Low frames for Maslak and Galata sunset, Bogaz day, City day (captured, not viewed).
- Logic tests: only a diagnostic scenario flag changed (see report).
- Numbers are desktop only. No iPhone performance claim.

## Lead fixes after the audit (2026-11-30)
- Black floating plates: `M_SignBox` no longer uses the kit vertex colour (`material_library.gd`). City sunset after: the blade signs show their faces (HOTEL, ARDEN, KOI) instead of black rectangles. Fixed on City sunset; other tracks/TODs not recaptured.
- Sunset road as orange water: `road_wetness` 0.6 -> 0.25, `road_puddles` 0.5 -> 0.15 (`time_of_day.gd`). City sunset after: less orange, but the road still reads wavy and wet (the normal ripple is not scaled by wetness). Partly fixed; still FAIL.
- Evidence: `evidence/screens/city_tod/after/city_sunset_before.jpg`, `city_sunset_after.jpg` (desktop, High).
- Not done: night sky lift, Galata cobbles, recaptures of the other tracks.
