# iPhone build 1.0 (22): why it looks and feels bad (2026-12-08, lane F)

Owner report: TestFlight 1.0 (22) on an iPhone 15/16 Pro is bad in four areas: image (blurry, low-res, rough),
smoothness (stutter, low fps), driving feel (controls, camera, touch) and car/menu presentation.

This is a code and build-config diagnosis only. No code was changed. Build 22 was exported from **a74052fc**
(ios-perf-1, run 48020603654), so every file:line below is read at a74052fc unless it says "head"
(origin/day/premium-push).

Build 22 does **not** contain three later changes:
- device auto-pick (e9682c5d)
- MSAA 2x on Balanced (e26d3685)
- the thermal guard (201caf41)

`git merge-base --is-ancestor` confirms all three are missing. No frame-time numbers from the device exist yet. Every
fps claim below is therefore marked as a code reading, not a measurement.

## Answers to the seven questions

1. **Preset at first launch.**
   - Build 22: every phone starts on **Low**. `default_preset_for` returns "low" when `mobile` is true
     (game/core/settings.gd:136-137), called from `_init` (settings.gd:77-78) with `OS.has_feature("mobile")`
     (settings.gd:142).
   - So a Pro phone got the weakest preset.
   - At head, iPhone16,x and newer get Medium (head settings.gd:145-160, `phone_preset_for_model`). That rule reads
     `OS.get_model_name()` (head settings.gd:164). The value an iPhone returns (expected "iPhone16,1") is **not
     verified on a device**.
   - iPhone 15 and 15 Plus (iPhone15,4 / 15,5, A16) still get Low at head. The 15 Pro (iPhone16,1) and all of the 16
     series (iPhone17,x) get Medium.

2. **3D render scale.**
   - On a phone, `scale_on` returns 1.0 whenever `scaling_confirmed_on_device` is false
     (game/core/graphics_preset.gd:81-82). That field defaults to false (graphics_preset.gd:11), and no preset sets it.
     So Low's 0.67 (graphics_preset.gd:45) is **not** applied: the 3D pass renders at scale 1.0 of the window.
   - No `scaling_3d_mode` is set anywhere, so the engine default (bilinear) is used, and at 1.0 nothing is upscaled.
   - Dynamic resolution stays off for the same reason (settings.gd:287).
   - The project's base size is 1920x1080 with `canvas_items` stretch (game/project.godot:33-36). That affects only the
     2D/UI layout, not the 3D pixel count.
   - Our code sets nothing that would put the 3D pass under native. Whether Godot's iOS view really draws at the full
     2556x1179 / 2796x1290 pixel size (UIScreen nativeScale) is **not verified**. A device screenshot's pixel size
     answers it.
   - Conclusion: "blurry" is unlikely to be a low render scale. It is more likely the Low content cuts in item B below.

3. **FPS cap, vsync, physics, ProMotion.**
   - `run/max_fps=60` (project.godot:15), and `Engine.max_fps = fps_cap` (settings.gd:84, 176). The caps offered are
     30 and 60 only (settings.gd:20).
   - Vsync is not set in project.godot, so the engine default (enabled) applies.
   - Physics: 60 ticks, interpolation on, at most 4 steps per frame (project.godot:50-52).
   - The iOS preset has no extra plist content: there is no `CADisableMinimumFrameDurationOnPhone`
     (game/export_presets.cfg:67-88). That key matters only for >60 Hz, and the game caps at 60. So ProMotion is not a
     cause today; it is only a future 120 Hz option.

4. **What perf_build / testflight add.**
   - The run used `export-release`, a non-debug build.
   - The "perf_build" feature does one thing only: it opens every free-race track (game/core/free_race.gd:19-20).
   - The "testflight" feature only makes the SHOW PERFORMANCE switch visible (settings.gd:398), and the perf card is
     off by default (settings.gd:55-57).
   - Nothing else reads either feature (git grep at a74052fc). No overlay, debug cost or forced setting comes from them.

5. **Thermal guard.**
   - Build 22 does not have it.
   - At head it can step down at the first safe point (results, pause, next race load) after one 20 s window with a
     median below 52 fps (head game/core/thermal_guard.gd:12-14). On a phone, dynamic resolution is off, and
     `dynamic_at_floor()` is true whenever dynamic resolution is off (head settings.gd:328-329). So the dyn-res gate
     does not delay it.
   - Example: a Pro phone on Medium that runs at 45 fps steps to Low at the first pause or race end, roughly 25 s in.
     It never changes mid-race at the 60 cap.

6. **Touch input.**
   - Touches are read in `_input` (game/vehicles/touch/touch_controls.gd:119-139) and stored with
     `set_touch_steer` (game/vehicles/player_driver.gd:104-105). The value is applied once per physics tick in
     `_physics_process` (player_driver.gd:78, 96).
   - The pad is binary (-1/0/+1). On top of that there are **two smoothing stages in series**:
     - The driver ramps the steer at 7/s at standstill and 3/s at 200 km/h and above (player_driver.gd:34-36,
       155-158). Full lock at speed takes 0.33 s.
     - The car then low-passes the wheel again: `lerpf(steer_angle_rad, target, steer_rate * delta)`
       (game/vehicles/arcade_car.gd:342-345). At speed the rate is `steer_speed` times 0.8 (arcade_car.gd:71); the
       car specs use 3.8-6.5/s, most of them 4.6-5.5.
   - Together, a held tap at speed reaches about 90 % of the wheel angle in roughly 0.6-0.7 s (my estimate from those
     constants, not measured). That reads as "the car does not answer".
   - There is no deadzone on touch. Tilt has a 5 % deadzone (player_driver.gd:41).

7. **Textures.**
   - The iOS export compresses ETC2/ASTC (project.godot:60). 975 textures are VRAM-compressed. At a74052fc:
     - **192 VRAM-compressed world textures have no mipmaps**. Mostly building impostor/emissive atlases: 132 in
       game/assets/world/kits/buildings/textures, 27 Barcelona, 12 Nisantasi, 7 Istanbul kit.
     - 128 building textures are capped at 512 px, 149 at 1024 px, and 9 Barcelona textures at 256 px
       (`process/size_limit`).
   - With no mipmaps, distant facades and window atlases sparkle and crawl when they move, and nothing smooths them
     (see item A). The 512 cap makes near facades soft.

## Ranked causes and the smallest fix for each

**A. No anti-aliasing anywhere on the phone, race or showroom (image "rough", car/menu presentation). High impact.**
- Low has `msaa_3d` disabled (graphics_preset.gd:12, not overridden for "low" at :44-54).
- `screen_space_aa` is disabled on every preset (graphics_preset.gd:23).
- The garage and menu showroom get MSAA 4x only on desktop: `_sharp()` requires `GraphicsPreset.is_desktop()`
  (settings.gd:245-246, used at :235). So the one static hero car in the garage and the main menu is drawn with no
  AA on an iPhone, while every reviewed capture was desktop with 4x.
- At about 460 ppi, thin geometry (trim, rails, poles, wires) shows stair-steps and shimmer. The no-mip atlases in
  item 7 add sparkle on top.
- Smallest fix:
  - (1) Let phones on Medium/High take the showroom profile. Drop the `is_desktop()` term in `_sharp` and keep native
    scale. One line; the cost is one static car, but the MSAA 4x cost on an A17 is unmeasured.
  - (2) Head already gives Medium MSAA 2x in races, and iPhone16,x+ starts on Medium. A new TestFlight build carries
    that. Its p99 check on the device is still open (docs/release/MSAA_HIGH_IPHONE.md).

**B. A Pro phone ran the weakest preset (image "blurry/low-res", presentation). High impact. Fixed at head, not
shipped.**
Low (graphics_preset.gd:44-54) cuts:
- reflection probes: off
- shadows: hard
- anisotropy: 4x instead of 16x, so the road goes soft a few metres ahead (graphics_preset.gd:34-37)
- race mesh LOD error: 4 px instead of 2
- glow: 0.35
- particles: 0.4
- rain: off

On the phone profile the **player's own car** also takes its lower mesh LODs sooner (`mesh_lod_bias` 0.3), and
rivals skip LOD0 (game/race/race_scene.gd:592-602).

Smallest fix: already on head (Medium for iPhone16,x+). It needs a new build, plus one device check that
`OS.get_model_name()` really returns "iPhone16,1"-style ids. If it does not, every phone stays on Low.

**C. Steering lag from two smoothing stages (driving feel, touch response). High impact.**
See question 6.

Smallest fix: one constant first. Raise `touch_turn_rate_high` from 3.0 to about 6.0 (player_driver.gd:35), so full
lock at speed takes 0.17 s, and re-test with the owner.

If that is not enough: skip the car-side lerp for the binary touch pad. Pass the ramped value straight through when
`touch_steer != 0`. That is a contract change in arcade_car.gd, so it is the lead's call.

The anti-spin reason for the slow ramp is in the comment at player_driver.gd:156. The fix must keep a tap at
120 km/h from spinning the car.

**D. Stutter / low fps: unmeasured. Medium-high impact, cause not proven.** Candidates from the code, in order:
- **GPU-bound at native.** 3D renders at scale 1.0 with dynamic resolution forced off on phones (question 2). If the
  A17/A18 cannot hold 16.7 ms at about 3.0-3.6 MP, nothing gives way and frames drop to 30-40.
  - The perf card in build 22 measures this: SHOW PERFORMANCE in Graphics gives p50/p95/p99 and GPU ms.
  - **First action: the owner turns it on and sends one photo of the card after a race.**
  - Fix if GPU-bound: confirm and enable `scaling_confirmed_on_device` for Medium with dynamic resolution
    (graphics_preset.gd:11, 28). Only on a measured number.
- **Frame limiter on top of vsync.** `Engine.max_fps = 60` (settings.gd:84) adds a sleep-based limiter on a 60 Hz
  vsynced display, which can pace frames unevenly. Unverified on iOS.
  - Smallest test: one device build with the cap at 0 (vsync only) at 60 Hz, then compare p99 on the perf card.
- **Camera tail check reads the non-interpolated car.** `_keep_tail_in_frame` uses `target.global_transform`
  (game/camera/chase_camera.gd:617-618). The rest of the rig uses `get_global_transform_interpolated()`
  (chase_camera.gd:254). Whenever render frames and physics ticks do not line up one to one, the pitch nudge jitters
  frame to frame.
  - Smallest fix: use the interpolated transform there too. One line, but it changes the framing rule (comment at
    :617), so the lead decides.

**E. Texture sparkle and softness. Medium impact.** See question 7.

Smallest fix: switch `mipmaps/generate` on for the 192 VRAM-compressed world textures (impostor and kit atlases). Raise
the 512 cap only where a facade is seen close.

Memory goes up by about a third for those textures. Check it against docs/release/MEMORY_TOP20.md.

**F. Not causes:** perf_build/testflight (question 4), ProMotion plist (question 3), and the thermal guard in build 22
(question 5).

## What to measure on the next device build (before more tuning)
1. Perf card photo after one race on the 15/16 Pro: preset shown, p50/p95/p99, GPU ms.
2. One screenshot's pixel size, to confirm native 3D resolution.
3. Same race with SHOW PERFORMANCE on at head: Medium + MSAA 2x, with the p99 ≤ 20 ms check from
   docs/release/MSAA_HIGH_IPHONE.md.
