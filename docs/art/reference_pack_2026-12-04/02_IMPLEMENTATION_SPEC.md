# Implementation specification / art direction

Use the actual screenshots and concept in `01_VISUAL_REFERENCES` as a design brief. File numbers below match the image names. No image is a game asset. The target concept is a direction, not literal ground truth.

| Workstream | Visual reference / evidence | Implementation intent | Reject if |
|---|---|---|---|
| Night race | 01, 05, 06, 10 | Warm shop light, cool night environment, bridge recognizable, controlled wet reflection, car silhouette readable; profile local lights and reflection passes | Orange wash, excessive bloom, road mirror everywhere, crushed blacks, lost car/road edges |
| Day race | 02, 07, 10 | Natural asphalt tone, varied grain, muted markings, correct sun/sky and distinct building material | Grey wash, repetitive seam cracks, glowing lane arrows, oversaturation |
| Environment | 01, 02, 06 | Model real visible depth around doors, windows, balconies, storefronts; use instancing, material atlases and layered LOD where appropriate | Flat wallpaper streets, repeated landmark silhouettes, texture swimming or visible LOD popping |
| Vehicle | 04, 05, 08 | Continuous highlight flow across body curvature; layered paint, correct normals, roughness, glass, brake/rim details and contact shadow; fix geometry where shading alone fails | Foil blotches, plastic finish, black lower doors, floating wheels, lost body identity |
| Garage | 03, 04, 09, 11 | Concrete and glass room, layered mezzanine, large window with single credible skyline, softbox key/fill/rim, satin stage, restrained black/red branding | Black void, tiny car, busy cyan/magenta overlays, repeated skyline landmark, UI obscures vehicle |
| Camera | 01, 10 | Start from current medium lens; car fully visible with road/turn readable; speed-related FOV, inertia and nitro response | Cropped rear, telephoto flattening, distracting shake, constant speed lines, excessive blur |
| Mobile HUD | 03, 04 (hierarchy only) | Clear speed/gear, position, lap, route and touch controls; safe areas, large touch targets and unobstructed racing view | Tiny text, overlap at 19.5:9, multiple competing meters, fake mockup data |

## Driving
Use measured baselines rather than global retuning. Latest known direction: drift steering authority improved; high-speed lane-change response restored after over-damping. Investigate actual turn-in, braking, handbrake initiation, counter-steering, exit, wall glances and touch controls. The earlier tests on a flat harness cannot prove enjoyment on Boğaz. Verify changes on representative drivetrains and leave the rest of the roster unchanged until the comparison is accepted. Keep AI competitive without manipulating race outcomes solely to pass tests.

## Audio
The last known wave4/v3 system includes 48 generated loops, reference spectral shaping, turbo boost/whistle, gear clunks, overrun pops, tyre/road layers and environment reverb. Verify actual current state. Existing measured spectra are not human listening evidence. A/B each engine family with identical RPM, gear, load and volume; verify sustained acceleration, lift-off, shift, drift, wind, rival pass and collision. Do not use music to conceal weak engine sound. Avoid clipping, pitch artifacts, audible loop seams, and excessive voices. Use real recorded gameplay audio; check speaker and headphones, device load, pause/resume and audio interruption.

## Performance
Earlier Boğaz launch measurement from a dirty working tree: Low 262,703 vs 230,000 primitives; High 515,897 vs 450,000. Reproduce on clean current code; do not treat as current fact. Existing project budgets are Low 230k primitives/230 draws, High 450k/500, on desktop GPU with phone detail profile. Keep the distinction between desktop and real iPhone. New visual changes must be tested at both profile settings with identical camera/time/weather. Check shader hitches, peaks, memory and thermal behavior separately.

## Evidence
Each change should have source commit, candidate commit, actual screenshot/audio/video path, scenario, car ID, exact preset, profile, device/renderer, resolution, weather, time of day, input method, speed or race timestamp and known limitations. Store visual references unchanged. Use golden comparisons as a diagnostic, not an automatic certificate of art quality. A single hero car/track benchmark is an approval gate before rolling out changes to all tracks/vehicles.
