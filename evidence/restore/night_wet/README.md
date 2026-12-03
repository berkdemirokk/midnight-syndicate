# Restore lane: Bosphorus night lighting and wet asphalt reflections

Triptychs: LEFT 5beffe7b (2026-11-29), MIDDLE current fx/pr14-gpu (ae5b60a1; its only change since the 815b4b2f golden
render is a test file, so the middle frame is the golden `current_815b4b2f` render), RIGHT fx/restore-night_wet.
Same command as evidence/golden/README.md: tod_tracks --tracks=bogaz,maslak,city --tods=night, --preset=high|low,
noctra_sable candy red, 5 rivals, autopilot 0.97, chase camera B, shot 10.0 s after GO, 1920x1080, private APPDATA.
Machine: RTX 5060 Ti desktop, Windows 11, Godot 4.7.2 Mobile renderer. Desktop numbers, not iPhone numbers.

What was lost (commit) and what came back:
* Underglow pool and light muted to a faint accent: aeb9b877, 0e4b854e (colour 0.62/0.18/0.95 -> 0.56/0.4/0.78,
  pool 1.3 -> 0.35, light 1.2 -> 0.15). Night is back at the 5beffe7b values; sunset keeps 0.35 / 0.15.
* Wet-road mirror softened: 4fda15d7, 8523ff5f (reflection_strength 2.4 -> 1.8, damp_reflectivity 0.55 -> 0.42,
  reflection_smear 0.012 -> 0.007). TimeOfDay now sets these per hour: night 2.4 / 0.55 / 0.012, day and sunset the
  round-3 values. The modern 7-tap even kernel (no screen-anchored jitter) and road AO stay.
* Bosphorus night sky lifted and greyed: 0e1e1523, 8ae7dbcc, a37c1dd2 (Bogaz sky_mid 0.03/0.065/0.15 -> 0.07/0.12/0.27,
  shader zenith lifted, sky_saturation 0.45, glow_height 0.12 -> 0.24). Bogaz alone gets the 5beffe7b sky back through
  the new city_builder `night_sky` override; other tracks keep the shared shader defaults.

Budgets (night, primitives / draw calls, current -> restore): High Bogaz 467151 / 363 (was 467217 / 362), Maslak 296327 /
291, City 369516 / 391; Low Bogaz 214074 / 228, Maslak 150651 / 161, City 183406 / 188. No geometry added.
