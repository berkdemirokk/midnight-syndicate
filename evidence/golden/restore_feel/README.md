# Restore lane: HUD identity, camera composition and car presence, sense of speed

Machine: Windows 11, RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2, Mobile renderer. Desktop frames, not iPhone evidence.
Triptychs: 5beffe7b (2026-11-29) | current fx/pr14-gpu ae5b60a1 | fx/restore-feel. Same command and scenario as
evidence/golden/README.md (tod_tracks, noctra_sable candy red, 5 rivals rival_mix, autopilot 0.97, camera B, 10.0 s
after GO, 1920x1080, --preset=high|low). The current column is the golden 815b4b2f frame: ae5b60a1 differs from it
only in game/tests/test_drift_harbour_autopilot.gd. Private APPDATA (the shared Vulkan pipeline cache is at 2^31).

## What was lost and why

| Theme | 5beffe7b | now | commit | restored? |
|---|---|---|---|---|
| Speed blur (post_grade radial blur, High 5 taps) | on | off on every preset | b473bc87 | No. Owner asked for it ("yanlarda hep bir bulaniklik") and the ship directive bans artificial motion blur; test_post_fx and test_reduced_motion hold it off. |
| Speed lines without nitro | 0.75 | 0 (nitro only) | b473bc87 | No, same owner decision (test_fx line 175). |
| Night/sunset underglow pool | saturated violet, pool 1.3, light 1.2 | muted violet, pool 0.35, light 0.15 | aeb9b877, 0e4b854e | Yes, the pool: violet 0.62/0.22/0.95 at 1.0. The light stays 0.15, because the A/B in 0e4b854e showed that the light caused the purple road wash. |
| Chase camera (presets, FOV 62-68, shake, nitro kick) | - | unchanged | none since 5beffe7b | Nothing to restore. Composition differences in the pairs come from the race state (nitro, drift, contact), not the rig. |
| Race HUD | - | same look, one triangle-array draw | eec31db9 (batching), safe margin + PLATE_PAD | Nothing to restore. The plates moved inwards on purpose so they stay inside the safe margin. |
| Garage panel | 500 px, tab icons | 340 px, no desktop tab icons | 6370fa56 and earlier | Not changed. The panel was narrowed on purpose so the car fills 55-60 % of the frame. Garage layout belongs to fx/visual. |

`sunset_city_maslak_high_current_vs_restore.jpg`: current (left) against this branch (right). There is no 5beffe7b
sunset column. It shows that the stronger pool does not bring back the sunset road wash.
