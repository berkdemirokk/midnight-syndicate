# Quality scorecard, 2026-12-07b (head 204209d4, branch pr16-finish)

Independent re-score with the same rubric, areas and weights as `evidence/final_premium/QUALITY_SCORECARD.md`
(54/100, head 43772b1b) and `QUALITY_GATE_REPORT.md`. The reviewer did not build any of this work, did not run Godot,
Blender, captures or tests, and judged committed files plus harness PNGs on disk (several only in the merged branches'
worktrees, untracked). Builder claims in commit messages were not taken as evidence.

## Result: 57/100. Target 90: NOT MET. Release bar (90): NOT MET.

| Area | Max | Old (12-07) | New | One-line evidence |
|---|---|---|---|---|
| City and lighting | 25 | 13 | **14** | Damp-road light gate removes the orange shop-band sheet on Low night (`.claude/worktrees/city-quality-09fa64/evidence/screens/city_quality/final_low/maslak_night_low.png`, render: preset low, phone_profile true, lighting_valid true, RTX 5060 Ti); golden compare still exit 1, Bogaz/Galata range_broken x6 (`city-quality-09fa64/evidence/tmp/gc_final/golden_report.json`); side districts unchanged on Low (`evidence/screens/tod_tracks/*_low.png`). |
| Vehicles, garage, UI | 40 | 22.5 | **24** | Kestrel Strike passes the paint gate and looks cleaner (`evidence/screens/hero_car/kestrel_strike/before_after_studio.jpg`) but shows a torn front-fender/door seam (`after/white_front34.png`); paint gate 8 of 30 cars (`game/tests/car_paint_metrics.gd` CARS_FIXED); two S1 UI defects fixed with tests, 9 open (`docs/quality/UI_DEFECTS_2026-12-07.md`). |
| Physics/AI, performance | 35 | 18.5 | **19** | Perf card and memory diet are infrastructure plus estimates, not measurements (`game/ui/hud/perf_card.gd`, commit 34ef20b2 "Estimate ... phone 73.6 MB"); no iPhone number (BLOCKERS.md B2 open); player 4th-5th at 10 s in every Low district frame; gameplay-race branch not merged; ear-check verdicts empty (BLOCKERS.md "Audio ear check"). |
| **Total** | 100 | **54** | **57** | |

## Frames relied on (render blocks)

- `evidence/screens/hero_car/kestrel_strike/after/white_front34.png` (and the 19 sibling shots):
  `{"adapter": "NVIDIA GeForce RTX 5060 Ti", "adapter_type": "discrete", "anisotropic_filtering": 16, "lighting_valid": true, "msaa_3d": 2, "phone_profile": false, "preset": "high", "rendering_method": "mobile", "scaling_3d_scale": 1.0, "software_renderer": false, "viewport_size": [1920, 1061]}`.
  Studio, High, desktop profile: this is not what a phone player sees.
- `city-quality-09fa64/evidence/screens/city_quality/final_low/{bogaz,city,galata,maslak}_{day,sunset,night}_low.png` (12):
  `{"adapter": "NVIDIA GeForce RTX 5060 Ti", "lighting_valid": true, "msaa_3d": 0, "phone_profile": true, "preset": "low", "rendering_method": "mobile", "scaling_3d_scale": 1.0, "viewport_size": [1920, 1061]}`.
- `evidence/screens/tod_tracks/{taksim,nisantasi,dolapdere,yildirim}_{day,sunset,night}_low.png` (12, captured 10:28-10:46,
  BEFORE the Taksim commits 160f6ef4 / 4433cbd0): same render block as above (low, phone_profile true, lighting_valid true).
- `district-taksim-7963cb/evidence/screens/tod_tracks/taksim_{day,sunset,night}*.png` (after the Taksim work):
  `preset high, phone_profile false, lighting_valid true` on all but `taksim_night_spot_1.png`, which has no sidecar
  and does not count. No Low / phone-profile frame of the new Taksim exists.
- `ui-polish-77be74/evidence/screens/ui_d1_sweep/*_2556x1179.png`: `preset high, profile desktop, lighting_valid true`
  (UI layout frames; the committed tree holds only the 72 JSON sidecars, the PNGs are untracked in that worktree).

## What changed, judged on the picture

City and lighting (+1)
- Low night roads in Arden Bay, Maslak, Bogaz now mirror lights only; the wet look reads as wet without the blown
  shop-band sheet. This is the "Maslak wet wash" lever, partly closed (+1).
- Galata and Arden Bay rows read as real streets on Low. The Bogaz bridge and Ortakoy mosque are still flat,
  low-detail silhouettes (`final_low/bogaz_day_low.png`).
- Taksim after the new blocks and festoons (High frames only): still a uniform mustard canyon, flat window reveals, the
  festoon strings read as a few dots. Not scorable for the phone because there is no Low frame. No points.
- Nisantasi, Dolapdere, Yildirim: their branches are not merged; Low frames unchanged. Flat glowing shopfront boxes,
  blocky windows; `yildirim_night_low.png` still shows white unlit squares at the left kerb.
- Golden compare: `exit 1`, garage golden candidates missing (5), Bogaz and Galata day/sunset/night all range_broken.

Vehicles, garage, UI (+1.5)
- Kestrel Strike (+1): the redesign gives a real front light blade, rear light bar, slatted engine cover and proper
  wheels; paint reads smooth on bonnet and flank; noise p99 5.0 is in CARS_FIXED. Defects visible in
  `after/white_front34.png`: a jagged panel break on the front fender behind the wheel arch, a gap at the door
  front, flat black boxes for the grille openings, stubby floating mirror. Not hero-grade yet.
- Kestrel Revenant was already on main before this branch point but after the 54 scorecard; counted here with Strike.
- Fleet: 8 of 30 pass the paint gate (was 6). 22 still fail, CARS_NEXT 4 (bosfor_yildirim, arden_bruiser,
  noctra_meridian, noctra_sable) not started on this branch.
- UI (+0.5): onboarding START button clear of the touch pads, store contradiction removed (free 1.0,
  `test_free_build`), guided first upgrade (`test_guided_upgrade`), Turkish map labels. UI frames are clean and
  consistent. Open: map markers 7/8/2/9 overlap (visible in `district_map_tr_2556x1179.png`), empty loading card
  (`loadcard_tr_2556x1179.png`), scroll cuts, GAP format.
- Garage not re-captured with the new heroes; the garage golden candidates are missing.

Physics/AI, performance (+0.5)
- Perf card (p99, slow-frame share, memory, pass line) is the right tool for B2, but it has produced no device number.
- Memory diet: reflection atlas and shadow atlas sizes are reasoned from one RenderDoc desktop capture; the phone
  figures are estimates. 230 textures were switched to VRAM compression with "the look check follows": no frame
  shows that check. Risk of visible block artefacts on signs and facades until a frame is looked at.
- Audio: ear kit built, owner verdict table empty. Mute on interruption added (test). No points until a person listens.
- Race start: every Low district frame at 00:10.03 shows the player 4th or 5th of 6. Unchanged.
- CI: last confirmed green not on this head; the local full run is still in progress (not counted either way).

## Gaps to 90 (33 points missing), ten largest, ordered by points

| # | Pts | What is missing | Evidence | Fix and done criterion |
|---|---|---|---|---|
| 1 | 4 | Any iPhone measurement (frame time, memory, heat, load time) | BLOCKERS.md B2 open; every perf number names the RTX 5060 Ti | Owner installs a TestFlight build from this head, runs bogaz_night, maslak_night, dolapdere_day on Low for 10 min each, photographs the perf card. Done: numbers with device model and iOS version in GRAPHICS_BENCHMARK.md; p99 and memory under the card's pass line or a fix list opened. |
| 2 | 4 | Paint on 22 of 30 cars still fails the gate (p99 <= 9 deg, disagreement <= 12) | `game/tests/car_paint_metrics.gd` CARS_FIXED 8; `evidence/car_surface/baseline.json` | Apply the Revenant/Strike recipe to CARS_NEXT (bosfor_yildirim, arden_bruiser, noctra_meridian, noctra_sable), then kestrel_gtr, noctra_volta, bosfor_serce, noctra_regent and the starter cars. Done: CARS_FIXED >= 20, studio before/after sidecars per car under `evidence/screens/hero_car/<id>/`, LOD0 <= 90k tris. |
| 3 | 3.5 | Side districts on Low read as flat boxes: glowing flat shopfronts, blocky windows; Yildirim night white quads | `evidence/screens/tod_tracks/{nisantasi,dolapdere,yildirim}_*_low.png` | Merge district-nisantasi, district-dolapdere, district-yildirim only after each passes: Low phone-profile day/sunset/night frames with visible facade relief at 35-110 m, shop interiors with depth instead of flat orange planes, no unlit white quad. Done: 9 new Low frames with sidecars, lead side-by-side against the owner reference photo, tris/draws <= 230k/230. |
| 4 | 2.5 | Race start and feel: player 4th-5th at 10 s; gameplay-race branch unmerged; no human play test | all `tod_tracks/*_low.png` at 00:10.03; `evidence/final_premium/PHYSICS_REPORT.md` | Merge gameplay-race with `test_race_start_order` (player top 3 at 10 s from mid-grid on default difficulty) and a launch gear test; owner plays one career chapter and logs notes in BLOCKERS. Done: tests green, career bot 85/85, owner notes recorded. |
| 5 | 2 | Golden compare fails: Bogaz and Galata day/sunset/night range_broken, garage candidates missing | `city-quality-09fa64/evidence/tmp/gc_final/golden_report.json` (exit 1) | Open each side-by-side; fix the regression or re-baseline with owner approval per `docs/quality/GOLDEN_FRAMES.md`; capture the five garage_*_1129 candidates. Done: `golden_compare.gd` exit 0 on the head. |
| 6 | 2 | Landmarks thin: Bogaz bridge and Ortakoy mosque flat silhouettes; Galata tower plain | `city_quality/final_low/bogaz_day_low.png`, `galata_day_low.png` | One own-built Blender landmark per week: Ortakoy mosque with domes/minaret relief and lit windows at night, bridge with cable and tower depth. Done: Low and High frames, tris inside budget, golden range updated. |
| 7 | 2 | Taksim rework not verified on the phone preset; reads monotone mustard; festoons barely visible | `district-taksim-7963cb/evidence/screens/tod_tracks/taksim_*.png` (High only); no `taksim_*_low.png` after 160f6ef4 | Capture taksim day/sunset/night on Low phone profile; vary facade colour/material per block (stone, render, tile), make festoon bulbs read at 20-60 m at night. Done: 3 Low frames with sidecars, festoon visible at night in the race camera, perf under 230k/230. |
| 8 | 1.5 | Hero Kestrel Strike geometry defects | `evidence/screens/hero_car/kestrel_strike/after/white_front34.png` (fender tear behind front arch, door-front gap, flat grille boxes, floating mirror) | Close the fender/door panel break in `assets_src/vehicles/redesign_firestorm/redesign.py`, give grille openings depth and mesh, seat the mirror on a stalk. Done: same 20 studio shots re-captured, defects gone by eye, paint gate still <= 9 / 12. |
| 9 | 1.5 | Audio never judged by a person | BLOCKERS.md "Audio ear check" table empty; `evidence/audio/ear_check/README.md` | Owner plays `ear_check.m3u`, marks keep/fix; Track E2 fixes the fix items. Done: every row filled, fixes merged, audio tests green, owner approval line in PROGRESS.md. |
| 10 | 1.5 | Open UI defects on the normal path | `docs/quality/UI_DEFECTS_2026-12-07.md` #7, #9, #11, #13, #16; `ui_d1_sweep/district_map_tr_2556x1179.png`, `loadcard_tr_2556x1179.png` | Place district markers without overlap (#7), add event name, tip and progress to the loading card (#16), fade scroll edges (#9, #11), format GAP as seconds (#13). Done: re-run `ui_d1_sweep` 72 frames, defects closed by eye, `test_ui_fit` green. |

Smaller items not in the ten: CI green on this head (+1), compressed-texture look check after texture_diet (+0.5 risk),
garage re-capture with the new heroes (+1), sense of speed at 200+ km/h (+1.5). The ten above sum to 24.5; even if all
land, the score is about 81. Another round of reviewer complaints is needed to find the last 9 points.

Not checked: the full local test run (in progress), CI status of 204209d4, the engine sounds themselves, the
compressed textures in a frame, any phone.
