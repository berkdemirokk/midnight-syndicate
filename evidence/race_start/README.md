# Race start (first 15 s) on Bogaz

## Wave 5: car-car contacts in the first 20 s (mid-grid start, per-rival launch variance)

The probe now counts every `ArcadeCar.hit` (impulse >= the spec's `hit_min_impulse` 1500) of every car, attributes it to
the car whose centre is within 3.4 m of the contact point (else the wall), merges signals of one pair closer than 0.25 s, and
writes `contacts` / `summary.contacts` (plus a looser box-overlap proxy, `summary.touches`). Files:
`evidence/race_start/w5/contacts_<skill>.json`. Bogaz, night, 5 rivals, default grid seed, autopilot player (noctra_sable), 20 s after GO:

| autopilot skill | player car-car hits (peak impulse) | rival-rival hits (peak) | player wall hits | rival wall hits | player place at 20 s |
|---|---|---|---|---|---|
| 0.97 | 1 (2010, Aras at 5.8 s) | 1 (3131, Baran + Deniz at 3.0 s) | 0 | 0 | 1st |
| 0.92 | 1 (2010, Aras at 5.8 s) | 1 (3131, same pair) | 0 | 1 (1517 at 18.6 s) | 1st |
| 0.85 | 0 | 1 (3131, same pair) | 0 | 1 (2847 at 18.9 s) | 2nd |

Result: the player is never hit hard. The one player contact is 2010 impulse (limit for action: about 6000, the worst hit in
the field is 3131), a light side touch that costs no places. The 0.85 stand-in is not touched at all. Grid spacing and launch
stagger are left as they are; no change to `ai_driver.gd`, so the competitive numbers of wave 4 stand.

Found on the way: the `hit` signal's world position was wrong (`to_global` on an already global point), see
`evidence/handling/classes_wave5.md`; fixed in `arcade_car.gd`. The probe's attribution works with the corrected position.

---
## Wave 4 (wave4/racestart): honest start instead of the pack effect

The early-race pack effect of wave/race-start (rivals more than 12 m ahead lose up to 10 % target speed and 50 % throttle for 15-30 s, rivals behind gain 4 %) kept 2-3 rivals inside the LOD1 range of the camera for seconds, and that put Bogaz Low over the primitive budget (257k, see `evidence/perf_budget/README.md`). The owner also asked not to make the game easier by slowing rivals. It is replaced by:

| | what | where |
|---|---|---|
| Grid slot | the player starts mid-grid (4th of 6 with 5 rivals: 3 rivals ahead, 2 behind), not last. `RaceConfig.player_grid_slot` (-2 = mid-grid, -1 = last, n = slot); only plain races, drift / elimination / online keep the last slot | `race_manager.gd` `grid_slots`, `race_config.gd`, `race_scene.gd` |
| Launch variance | every rival waits 0-0.30 s after GO and loses up to 12 % of its throttle to wheelspin for 2 s; both come from its grid seed, so a race is repeatable. The autopilot stand-in launches clean | `ai_driver.gd` `launch_*`, `launch_throttle()` |
| Skill spread | unchanged (0.93 ... 0.81 by seat) | `race_config.gd` |
| Pack effect | kept only as a bound: leader trim at most 3 % (was 10 %), no throttle cut (was 50 %), chase gain at most 2 % (was 4 %), free gap 20 m (was 12), full until 6 s, gone at 14 s (was 15 / 30 s). Speed only, nothing moves | `ai_driver.gd` `pack_*` |
| Slipstream | not done: it needs a drag term in `arcade_car.gd`, which this wave may not touch (an AI-only speed bonus would help rivals only) | - |

Camera push at GO is unchanged (below).

### Measure (same headless probe, `evidence/race_start/w4/*.json`)

```
godot --headless --fixed-fps 60 --path game res://devtools/race_start_boot.tscn -- --out=evidence/race_start/w4/new.json --seconds=20 --skill=0.97
# the build before this wave (old pack effect, player last, no launch variance):
... --oldpack --lastslot
```
New probe flags: `--lastslot` (player on the last slot), `--oldpack` (pack values of 2da1e91b, no launch variance). `--oldpack --lastslot` reproduces `before` of 2da1e91b (24 swaps, 6.0 s last, same as `w4_base.json`).

First 20 s, autopilot skill 0.97 / 0.85 (0.85 is nearer a person than 0.97):

| | 2da1e91b 0.97 | now 0.97 | 2da1e91b 0.85 | now 0.85 |
|---|---|---|---|---|
| player place at 5 / 10 / 15 s | 4 / 5 / 3 | 3 / 1 / 1 | 4 / 5 / 4 | 3 / 2 / 2 |
| seconds in last place (first 15 s) | 6.0 | 0 | 6.5 | 0 |
| place changes of the player in 20 s (gains / losses) | 9 (6 / 3) | 3 (3 / 0) | 6 (4 / 2) | 7 (4 / 3) |
| place swaps in the whole field | 24 | 8 | 18 | 14 |
| leader ahead of the player at 10 s | 28 m | 0 (player leads) | 37 m | 14 m |
| worst gap to the car ahead, 0-15 s | 1.14 s | 1.01 s | 1.14 s | 1.01 s |
| gap to the car ahead at 5 / 10 / 15 s | 0.40 / 0.00 / 0.31 s | 0.03 / - / - | 0.40 / 0.17 / 0.13 s | 0.03 / 0.27 / 0.43 s |
| worst field spread 0-15 s | 60 m | 79 m | 53 m | 55 m |

Reading: the fight for places is still there (gaps within 1.0 s all through the first 15 s, 4th at GO, 2-3 place changes for a strong stand-in, 7 for a human-like one), but it comes from the grid and the launch, not from slowed rivals. A 0.97 autopilot (stronger than every rival, 0.81-0.93) wins the opening cleanly; that is the stand-in, not a person. Whole-field swaps fall from 24 to 8 for that strong stand-in because rivals are no longer held in a ball.

Long race (100 s, `*_100s.json`), gap to the leader / lead over 2nd at 100 s:

| autopilot skill | 2da1e91b | now |
|---|---|---|
| 0.97 | 1st, +264 m | 1st, +256 m (unchanged: it is the autopilot, as the notes below say) |
| 0.92 | 1st, +149 m | 1st, +171 m |
| 0.88 | 1st, +30 m | 2nd, 48 m behind the leader (not won) |
| 0.85 | 5th, 6 m behind 4th | 3rd, 3 m behind 2nd |

So a human-like stand-in (0.85-0.88) is no longer carried to the front by the pack effect, and is in the fight at the end; a 0.97 bot still wins by about the same margin as before. Rival skills were not raised (the career bot and the boss races are tuned to them).

### Not measured / limits

Headless only for the race numbers (no GPU); contacts in the tighter mid-grid start were not counted (stuck / reset tests pass: `test_ai_race`, `test_career_stuck`, `test_ai_churn`). The first-15-s test (`test_race_start`) now asserts leader <= 70 m, spread <= 90 m (was 75: 79 m measured), >= 2 place changes, start 4th, plus the bounded pack values, launch variance and grid slots.

---

# Wave 3 notes (kept: the camera push and the probe design are unchanged)
Owner problem: racing is not exciting; a Bogaz night race recording (autopilot player) had the player 6th of 6 for the first 12+ s and the start had no punch.

## Measure (headless, deterministic)

```
godot --headless --fixed-fps 60 --path game res://devtools/race_start_boot.tscn -- --out=evidence/race_start/after.json --label=after
# the old behaviour:
godot --headless --fixed-fps 60 --path game res://devtools/race_start_boot.tscn -- --out=evidence/race_start/before.json --label=before --legacy --nopack --nolaunch
```

`game/devtools/race_start_probe.gd` runs the real `RaceScene` (bogaz, night, noctra_sable autopilot 0.97, 5 mixed rivals, 2 laps) and samples every 0.5 s after GO: place, speeds, gaps ahead/behind (m and s), leader gap, field spread, all cars; plus the camera FOV / push-back every 0.1 s for 3 s and every player place change. Flags: `--seconds=20 --skill=0.97 --track= --tod= --opponents= --legacy (old autopilot) --nopack (no pack effect) --nolaunch (no GO camera push)`. Same inputs give the same numbers (no GPU, no audio, about 25 s).

## Why the player stayed last

1. The player is the last grid slot (45 m behind the pole, rivals 8 m apart), by design.
2. Rivals out-accelerate and spread: field spread 40 m at GO, **100 m at 10 s**. Leader 98 m clear. The existing rubber band starts at 150 m, so it never acted.
3. Quick-launching rivals are power-limited, so a target-speed cut alone does nothing; nitro also fired at the grid.
4. The autopilot is a cautious follower: it keeps its grid lane for 150 m and never passes a car that is held to a pace (`pass_held` false). It sat 0.5 s behind 5th place for 14 s without ever trying. (This is a stand-in artifact; a person would not wait.)

## What changed

- `ai_driver.gd`: early-race pack effect (speed only, no car is moved, no teleport). A rival more than 12 m ahead of the player loses up to 10 % target speed and up to 50 % throttle and keeps its nitro; a rival more than 12 m behind gains up to 4 % target speed. Full strength until 15 s after GO, faded to nothing at 30 s. Every value is an export (`pack_*`). Player autopilot and boss rubber band untouched.
- `race_scene.gd`: the autopilot now holds its grid lane 30 m (was 150) and passes held cars (`pass_held`, the career bot already does). `camera.launch()` at GO.
- `chase_camera.gd`: launch push: FOV +4 deg and camera 0.9 m back, a fast rise (about 0.15 s) and 2 s settle, small shake. No blur, no lines. Scaled by the reduced-motion level like the nitro kick.
- `tests/test_race_start.gd` (new): pack maths, launch envelope, and a Bogaz race (leader gap, spread, player place changes in 15 s).

## Before / after (autopilot 0.97, first 15 s)

| | before | after |
|---|---|---|
| player place at 5 / 10 / 15 s | 6 / 6 / 6 | 5 / 4 / 3 |
| seconds in last place (of 15.5) | 15.5 | 6.0 |
| place changes of the player in 20 s (both ways) | 1 (at 15.2 s) | 8 (6 gains, 2 losses) |
| place swaps in the whole field | 3 | 24 |
| leader ahead of player at 10 s | 98 m | 25 m |
| worst field spread 0-15 s | 100 m | 50 m |
| gap to car ahead at 5 / 10 / 15 s | 0.52 / 0.49 / 0.02 s | 0.02 / 0.05 / 0.29 s |
| gap to car behind at 10 s | none (last) | 0.01 s |
| player speed at 2 / 10 s | 36 / 211 km/h | 58 / 210 km/h |

Weaker stand-in (skill 0.85): before 6th all 15 s, 0 overtakes; after 4th at 20 s, 3 gains, 1 loss (`variant_*_skill085.json`).

Which part does what (`variant_*.json`): pack effect alone with the old autopilot: field stays bunched (gap to the car ahead up to 2.1 s, 13 swaps in the field) but the autopilot still stays 6th, so the autopilot change is what moves the player up; autopilot change alone: 4 overtakes but a field spread of 73 m and only 6 swaps in the field. Both together give the table above.

Later race (100 s, `long_*.json`): the new autopilot wins from about 40 s (before: 2nd at 100 s). That comes from the autopilot change, not the pack effect (new autopilot with `--nopack`: 1st, 439 m spread; with the pack effect: 1st, 421 m). A 0.97 autopilot is stronger than rivals at 0.81-0.93, so a long autopilot recording is less contested after the opening; a person is not affected by the autopilot change.

## Camera (JSON in `camera_curve`)

FOV 62.0 (rest) -> 65.9 at 0.1 s after GO, back to 63.5 at 1 s; camera back-push 0.88 m at 0.1 s, 0.16 m at 1 s. (Before: no change at GO; the first before sample is taken one frame after the push already started because the flag is applied after GO.)

## Engine audio on the grid (report, not changed)

It does **not** rev during the countdown. `ArcadeCar._update_gearbox` shows `launch_rpm` only when `input.throttle > 0 and not _frozen`; the car is frozen on the grid, so `rpm_norm` stays at idle and `CarAudio` (which reads `rpm_norm`) idles. Fix (not my files): in `arcade_car.gd` line 584 allow the rev while frozen, and have the race scene feed `input.throttle` to the player car for the last countdown second. Needs the vehicle/audio owner.

## Tests (headless)

`--only=` 21 files, 121 tests, all pass: test_race_start, test_ai_race, test_ai_churn, test_ai_defence, test_ai_traffic, test_ai_muscle, test_career_stuck, test_career_bot, test_first_race, test_race_scene, test_event_race, test_driver_camera, test_reduced_motion, test_feel_pass, test_galata_start, test_bogaz_stay_on_road, test_drift_harbour_autopilot, test_city_race, test_replay, test_domination, test_modes.

## Not verified

No rendered recording (headless only, GPU belongs to another agent): the launch push look and the contacts in the tighter pack are not seen with eyes. Gaps of 0.0-0.1 s mean cars nose to tail or side by side; contact counts were not measured, only stuck/reset tests.
