# Restore lane 2: night and wet road on the new base (fx/restore2-night)

Triptychs: LEFT 5beffe7b (2026-11-29), MIDDLE base origin/fx/pr14-gpu 014cc1f3, RIGHT fx/restore2-night.
Command (all three builds, identical): `capture_boot.tscn -- --capture=tod_tracks --preset=<high|low> --tracks=bogaz,maslak,city
--tods=sunset,night`, 1920x1080, `--audio-driver Dummy --position 20000,0`, private APPDATA (pipeline-cache crash workaround),
noctra_sable candy red, 5 rivals, autopilot 0.97, chase camera B, shot 10.0 s after GO, HUD on.
Night LEFT frames are the golden pairs (fx-golden/evidence/golden/2026-11-29_5beffe7b); sunset LEFT frames were rendered for
this lane from a detached 5beffe7b worktree (City and Bogaz only, so the Maslak sunset triptychs have an empty left panel).
Machine: Windows 11, RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2 Mobile renderer. Desktop frames, not iPhone evidence.

What changed against 014cc1f3:
* Night and wet-road parts of 29912cbb ported: TimeOfDay sets the wet-road mirror per hour (night 2.4 / 0.55 / 0.012, the
  5beffe7b values; day and sunset keep 1.8 / 0.42 / 0.007); Bogaz gets the darker 5beffe7b night sky through the new
  city_builder `night_sky` override.
* Underglow, resolved with fx/restore-feel: night uses the 5beffe7b pool 1.3 and light 1.2 with feel's violet 0.62/0.22/0.95;
  sunset uses the muted 0.56/0.4/0.78, pool 0.35, light 0.15 of the final pass. Rival grid-slot colours are not overwritten.
  Sunset purple wash under the car (mean RGB of the road strip 450..1450 x 900..1060, High): City base 36,7,42 (b-g 35) ->
  30,8,19 (b-g 11); Maslak 45,25,52 (b-g 27) -> 39,25,34 (b-g 9). Bogaz sunset unchanged (no wash in either).
* Low night road: the grey sheet over the City and Maslak lanes was the baked "cool" lamp pools (city_builder
  _build_lamp_pools, additive, neutral tint 0.78/0.76/0.74, Low and Medium only). Found by hiding node groups in a
  diagnostic capture: asphalt albedo, asphalt specular and the sheen were each tried first and did not move it. The cool pool
  tint is now a dim blue 0.34/0.41/0.56: City left lane 65,63,64 -> 20,26,42, Maslak 96,93,93 -> 53,56,68. Warm (sodium)
  pools, Bogaz included, are unchanged.

Budgets (primitives / draw calls, base -> this branch): High Bogaz night 367300/259 -> 367300/259, Maslak 231606/182 ->
231638/182, City 275971/245 -> 275829/245; Low Bogaz night 205310/197 -> 203130/196, Maslak 129566/143 -> 129598/143,
City 152398/166 -> 152398/166. Within High 450k/500 and Low 230k/230. No geometry added.
