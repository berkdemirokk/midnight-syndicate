# City time-of-day audit (day, sunset, night per track)

Scope: the four race tracks (City 01 "Arden Bay", Maslak, Bogaz "Ortakoy Sahil", Galata "Karakoy - Galata").
Capture: `tod_tracks` scenario, real race scene, autopilot player, 5 rivals, chase view 10 s after GO,
1920x1080, Forward Mobile renderer, desktop only (Windows 11, RTX 5060 Ti 8 GB). These are desktop
frames, not iPhone frames.

Frames: `evidence/screens/city_tod/high/*.jpg` and `evidence/screens/city_tod/low/*.jpg` (1280 px JPG),
before copies in `evidence/screens/city_tod/before/` (High, from the committed run before this audit).

Not done in this pass: the close facade angle (no scenario written), a Low frame review of every
district, and a fix pass. No code or preset was changed, so "after" equals "before" within capture noise.

## Per-district PASS/FAIL (chase view)

Verdict rule: FAIL when a frame shows one of the listed defect classes in the main view. PASS with note when the
frame reads correctly and only a minor point is seen.

| Track | Day (High) | Sunset (High) | Night (High) | Night (Low) | Notes |
|---|---|---|---|---|---|
| City 01 (Arden Bay) | FAIL: dark flat panels float above the roofline (top-left, mid-frame) | PASS with note: same floating panels, warm sky reads well | FAIL: sky near black, dark panels float above roofs; tower silhouettes flat | FAIL: road and car nearly black, no reflections (expected on Low), panels still floating | Floating panels unverified: could be sign or billboard boxes from the street-front dressing |
| Maslak | PASS with note: flat grey canyon sky, no sky visible | PASS: warm glass facades, wet road reads | PASS: lit glass fronts and wet reflections, no defect seen | not reviewed | Night glass reads well |
| Bogaz (Ortakoy Sahil) | PASS: bridge, sea and blossom trees read | PASS: pink sky, bridge tower and wet road read | PASS with note: bridge cables show dotted line artefacts (likely aliasing or stray lights) | PASS with note: same dotted cables, sea is black, otherwise readable | Sun is off at night (by design) |
| Galata (Karakoy) | PASS with note: a dark flat sign panel floats beside the first shopfront (left) | PASS: cobbles and facades read, warm light | PASS with note: cobble moire in the distance, dark panel floats at left | PASS with note: cobble noise at distance, otherwise readable | Cobble aliasing is the main visual issue |

Sun is off at night on every track (`sun=false` in the log, by design of the night preset). `shadow=false` on
all Low frames (by design of the Low preset).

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

- Facade close-up angle at any hour (no scenario written in this pass).
- Low frames for Maslak and Galata sunset, Bogaz day, City day (captured, not viewed).
- Logic tests were not run: no code changed.
- Numbers are desktop only. No iPhone performance claim.
