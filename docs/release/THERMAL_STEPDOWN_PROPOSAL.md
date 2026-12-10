# Thermal step-down: proposal (2026-12-08, lane F). Not implemented; waits for the lead's yes.

Why: public player reports say flagship phones overheat in Asphalt at max settings (about 41 °C after 4 races,
research addendum ef41d559). The usual failure is heat, then iOS throttles the GPU, then frame pacing breaks.

## What Godot 4.7.2 exposes

Checked in the engine on 2026-12-08: a headless script walked `ClassDB` (every class, method and integer constant)
and `Engine.get_singleton_list()`.

- No thermal API. `OS.get_thermal_state` does not exist. The only "thermal" hit is
  `OpenXRInterface::PERF_SETTINGS_SUB_DOMAIN_THERMAL` (OpenXR headsets only). No temperature reading.
- Usable today: frame delta, `RenderingServer.viewport_get_measured_render_time_gpu/cpu` (already used by the
  dynamic-resolution controller, `Settings.pressure_ms`), and `NOTIFICATION_OS_MEMORY_WARNING`.
- Reading `ProcessInfo.thermalState` would need a native iOS plugin (Objective-C, built in CI like the StoreKit
  plugin). That means more CI time and a new failure point. It stays deferred (option B below).

## Proposal A: sustained-fps fallback (pure GDScript, no plugin)

The heat signal is the frame rate the phone holds over time: a hot phone throttles, so the median frame time climbs.

1. **Monitor.** A small always-on node during races only, from GO to the finish. No loading, countdown or menus.
   It keeps one fps value per second (frames counted in that second) in a 30-slot ring. Cost: one add per frame.
2. **Trigger.** Over the last **20 s**, the median fps is below the target:
   - **52** fps with the 60 cap (p50 above about 19 ms),
   - **27** fps with the 30 cap.

   Dynamic resolution must already sit at its floor (`min_scaling_3d_scale`), or be off on that preset, so
   resolution always gives way before the tier. One spike cannot trigger it: a median over 20 s ignores spikes.
3. **Step ladder**, one step per trigger, then a **60 s cooldown** (a new 20 s window starts after it):
   1. Quality to Balanced: MSAA off, render scale and glow live on the viewport. The rest of the tier applies at the
      next race load, because LOD distances and event dressing are built at load and a live rebuild would hitch.
   2. Balanced to Performance: the same, live part first, the rest at the next race.
   3. Performance at 60 fps to the 30 fps cap: `set_fps_cap(30)`, the existing "quality" frame mode. Last step.
   4. Car paint reflections never step down. They are in the paint pass on every tier (race_scene `layer_paint`).
4. **Session only, never saved.** The player's chosen tier stays in the settings file, and the step-down is an
   in-memory override. The next app launch starts at the chosen tier again; the phone has cooled by then. The game
   never steps back up within a session (no oscillation).
5. **Tell the player once.** A short toast at the first step: "Cihaz ısındı: grafik modu Dengeli'ye indi" (TR/EN/ES/CA,
   i18n). The settings row shows the active tier with a "(ısı)" mark while the override holds.
6. **Off switch.** Settings > PERFORMANS > "Isınınca grafiği düşür" (on by default). Players who want full quality keep it.
7. **Perf card.** One more field, `step N` (0 to 3), and the race time of each step, so the owner's photo shows it.
8. **Tests.** The decision is a pure static function, `thermal_step(fps_ring, cap, dyn_at_floor, last_step_s, now_s)`,
   to the next step or none. Unit tests: no step on one bad second; a step after 20 s below target; no step during
   cooldown; resolution floor first; never above step 3; nothing saved to the settings file.

Size: one new script (`core/thermal_guard.gd`, about 80 lines), one hook in race_scene (GO and finish), the toast,
one settings row, the perf-card field and one test file. About half a day.

Thresholds are guesses until the iPhone 10-race session (IPHONE_TEST_SHEET.md section 5b). That data sets the 20 s,
52/27 fps and 60 s values, and shows whether Low on the owner's phone needs it at all.

## Option B (later, only if A is not enough)

A native plugin built in CI exposes `ProcessInfo.thermalState` (nominal, fair, serious, critical) and its change
notification. Step down at serious, add the 30 fps cap at critical. It needs the plugin build step (like `with_iap`)
and a real-device check. Decide after the iPhone data.

## Questions for the lead

1. Accept A with the values above (20 s window, 52/27 fps, 60 s cooldown, session-only, toggle on by default)?
2. Should the off switch exist in 1.0, or keep it automatic only?
