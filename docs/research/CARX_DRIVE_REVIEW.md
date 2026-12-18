# Galata driving review · 15 December 2026

Replica Recon · One public reference, one driving screen and two observed states. [S] identifies direct evidence. [E] identifies an inference or a proposed change. Only public presentation and local game evidence were examined.

## Evidence

| Source | Verified observation | Limit |
| --- | --- | --- |
| [CarX Technologies on Google Play](https://play.google.com/store/apps/details?gl=us&hl=en&id=com.carxtech.sr) | [S] At 2.45 s of the 6.2 s inline preview a chase camera follows a car toward a fork. Visible cues include centre lines, blocked branches and a marker at the turn. At about 4.17 s a yellow line, repeated directional chevrons and a striped outside barrier describe a right bend. A local street map, gear, rev dial and speed remain visible. | The listing overlays part of this clip. It does not establish steering response or the complete mobile button layout. |
| [CarX Street on the App Store](https://apps.apple.com/us/app/carx-street/id1458863319) | [S] The publisher describes open-world driving, car setup and changing light. | The reference clip and our closed circuit represent different driving situations. |
| [App Store player report](https://apps.apple.com/pk/app/carx-street/id1458863319?platform=iphone&see-all=reviews) | [S] A player describes using touch steering, pedals, handbrake and gears concurrently. | Historical player testimony only. Current control options and any input faults remain unverified. |

## Driving observations and priorities

1. **Make the next direction visible before turn-in.** [S] In [Galata at 64 km/h](../../evidence/screens/galata_gate/galata_day_gameplay.png) the street opens ahead of two opponents. The route panel names the district and distance. The upper-right map fits the whole circuit to one grey outline. At [69 km/h](../../evidence/screens/tod_tracks/galata_day_medium_tr.png) a passing alert draws attention while the road bends. [E] Highlight the next 3 seconds of road on the existing map, clamped to 60 to 120 m. Keep the player and rival dots above the line. Verify lap wrap and reversed courses. Avoid adding another central panel.
2. **Guide the eye through the street.** [S] The [cobble section](../../evidence/screens/galata_gate/galata_day_cobble_bends.png) has repeated bollards and dense storefronts. On [market return](../../evidence/screens/galata_gate/galata_day_market_return.png) the red and white kerbs already describe the curve. The first view has fewer direction cues. Galata already has [chevron props](../../game/world/istanbul_galata/galata_props.gd) on the climb. [E] Reuse them only at ambiguous outside edges where a bend hides the exit. Preserve the cobbles, shopfronts and tower. Check for occlusion behind rivals from the actual chase camera.
3. **Check simultaneous inputs on a phone.** [S] [Settings](../../game/core/settings.gd) provides buttons, tilt, assist and optional automatic acceleration. [Touch controls](../../game/vehicles/touch/touch_controls.gd) map steering to the left and brake, drift and nitro to the right. The reviewed Galata stills do not show touch zones. [E] Hold steering while braking into the first corner, engage drift, then release brake and apply nitro. Repeat with manual acceleration, verify the other finger stays active on each release, and confirm the speed and next turn remain legible.

The comparison covers visible cues and documented inputs. No on-device latency, steering feel, frame pacing or overall parity claim follows from these stills. No reference assets were included.
