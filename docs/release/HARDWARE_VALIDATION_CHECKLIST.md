# Hardware validation checklist (PC GPU + iPhone)

Quick-start for the next owner session. Full detail per change: `docs/release/GPU_VALIDATION_PACKAGE_2026-12-02.md`;
device steps: `docs/release/TESTFLIGHT_CANDIDATE_CHECKLIST.md`. Nothing below was measured on a GPU or a phone yet:
the cloud had neither. Test against the head of PR #14 (`git log -1` on `claude/street-empire-cloud-sprint-sqk47w`).

## 1. PC, one run (~60 min)
```
godot --headless --path game --import
py -3.10 tools/gpu_verify.py --compare=20261202_090324
```
Budgets: High 450k primitives / 500 draws, Low 230k / 230.

| look at | pass if |
|---|---|
| Asphalt on all 12 tracks (world-space road AO) | no checkerboard, no black patches; soft darkening at kerbs only |
| Taksim start/finish square (monument, tram) | reads as a square day and night; draws near s 1950 within budget on Low |
| Galata bankalar / kule / kaldirim | stone apartments read well at LOD1/LOD2; signs lit and legible |
| Dolapdere workshops, metalworks, retaining walls | signs on the new anchors, walls sit on the terrain |
| Nisantasi landmark (s 435) | limestone hue right, dome visible from the race camera |
| Garraf massif, Sitges marina, Barcelona plaques | massif above the roofs, boats coloured and on the water, plaques legible near |
| Far building impostors (now VRAM-compressed, 512 px) | no visible blockiness or shimmer at distance |
| Car paint reflections (panoramas, tail lights, tyres back to lossless 2026-12-03) | garage car as sharp as the Nov 29 frames |
| Graphics preset after the first start (Settings: desktop default is High on a discrete GPU, an old `medium` settings.cfg moves once) | Options shows High; garage and menu car edges clean (native scale, MSAA 4x); garage frame time recorded |
| Road texture ahead of the chase camera (anisotropy 16x on Medium/High) | asphalt grain holds to about 25 m, no shimmer; frame time vs 20261202_095647 recorded |
| Garage: Revenant, Lynx, Azure, Strike paint | reflections continuous over hood and doors |
| Garage light rig of 2026-12-03 (white, red, blue, black; overview, front, rear 3/4, side; cloud frames: evidence/cloud_lavapipe/garage_rig_2026-12-03) | white is not a clipped flat sheet, red is not a slab; lower doors are not black; dark paints mirror three soft light strips on hood and roof; the plate is dark grey with a shadow under the car; no haze round the roof. Known and not a fail: a thin glint across the hood stripes in the front view (hood crease of the model). If the look is approved, re-capture `garage` on High for the new golden frames |
| Garage front view (framed smaller on purpose, 0.72 of the free rect) | the car is about the size of the other views, nose not bulging |
| Dry day asphalt, all 8 Istanbul tracks, High and Low (Bogaz Low checked in the cloud: evidence/cloud_lavapipe/asphalt_2026-12-03; High could not be rendered there) | dark grey, not pale concrete; no straight crack line every 3 m; lane markings brighter than the road; the kerb is not the brightest surface |
| Taksim / Nisantasi / Dolapdere / Yildirim on High (desktop detail: window frames, shutters and AC units to 45 m, 80 parked cars, rivals on LOD1 to 50 m) | facades next to the car carry their detail; primitives and draws still inside the High budget; frame time recorded |
| Same four tracks with `-- --phone-profile` (gpu_verify passes it on the budget runs) | counts equal to run 20261202_095647: this is what the phone builds |
| Far building pictures back at 1024 px (86 atlases, VRAM-compressed, mipmaps) | back-row blocks through junctions are not soft; video memory recorded on Dolapdere |
| Race-start peaks Bogaz / Galata / Yildirim High | record the launch attribution (`car_launch`) if still over 450k |
| Retry a race 3 times (warm-up skipped on retry) | no hitch in the first 5 s after GO |

## 2. iPhone (TestFlight build from `ios-release-2` on the PR head)
| check | pass if |
|---|---|
| Memory (Xcode gauge) on a 4 GB and a 6 GB phone, heaviest tracks Dolapdere / Taksim | no memory warning, no termination (the 1024 px far-building pictures add about 10 to 13 MiB per track, computed, and about 43 MiB to the install size) |
| 10 min race, thermal | no throttle-induced stutter |
| Touch: steer + nitro + brake together, pause button | all register; nothing under the home indicator |
| Background mid-race, return | race paused, audio silent, save intact |
| Kill mid-race, relaunch | profile and settings intact |
| Barcelona | still not for sale |

## 3. Owner decisions waiting
Defence queue (B34) and Barcelona cash scale (B32): `docs/design/BALANCE_PROPOSAL_2026-12-02.md`.
Hero car body (noctra_sable door/hood wobble is in the source panels): hand remodel or a cleaner source.
