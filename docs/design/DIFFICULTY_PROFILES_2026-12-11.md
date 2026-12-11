# Difficulty with human-like drivers, 2026-12-11

This is a measurement only. No shipped behaviour changed. Base: 89bbd8d6 (production/visual-reconstruction). All races ran headless and deterministic: a rerun of the same arguments is bit-identical. Machine: owner's Windows 11 PC (RTX 5060 Ti), CPU only, under the shared cpu.lock.

## Method

`game/devtools/race_start_probe.gd` gained four switches. Each is probe-only.

- `--event=<id>` builds the race from `EventCatalog.config_for(id)`: track, time of day, rivals and their skills, rubber band and laps. The player car is the starter `noctra_sable`.
- `--full` runs to the finish instead of the 40 s start window, and writes the finish data to the summary: `finished`, `final_place`, `time_s`, `gap_to_first_s`, `seconds_in_first`, `field`, `event`.
- `--pai=name=value,...` sets exports on the player autopilot (AIDriver).
- `--pmistake=x` sets the autopilot's mistake rate. Lapses then arrive more often as x rises.

A probe that cannot start the race, or cannot write its JSON, already exits non-zero (`quit(1)`). Two intermittent silent exits (rc=1 after CityBuilder) did not reproduce on a rerun.

Player profiles. The autopilot drives, with settings that make it human-like:

| Profile | Skill | Mistakes | Brake noise | Corner derate | Launch reaction max | Racecraft |
|---|---|---|---|---|---|---|
| beginner | 0.78 | 1.0 | 0.08 | 0.4 | 0.6 s | none: no nitro, does not hold a pass |
| mid | 0.88 | 0.5 | 0.04 | 0.3 | 0.4 s | career-bot racecraft |
| advanced | 0.96 | 0.0 | 0.0 | 0.15 | 0.2 s | career-bot racecraft |
| advanced (adv2) | 0.96 | 0.0 | 0.0 | 0.3 (default) | 0.2 s | career-bot racecraft |

The career-bot racecraft is `lane_slack_lag_s=0.8, pass_held=1.0, shift_stop_curvature=0.05, corner_hold_curvature=1.0`, as in `career_bot.gd` PLAYER_AI.

Events are the first golden-path career events: ortakoy_night (Bogaz), wharf_sprint (traffic), neon_strip_circuit (2 laps, 5 rivals), galata_sprint and yildirim_simit (3 laps). Each event ran from two grid slots: the default slot and the last slot (`--lastslot`). That makes 10 races per profile.

## Results (defaults)

Columns: place/field, gap to 1st, overtakes made-lost, seconds in 1st, race time, wall hits, stuck+resets. The two grid slots are shown as default | last.

```
beg ortakoy_night       P2/4 gap+0.8s ov+2-1 1st0s t66s wall0 stk0 | P2/4 gap+0.8s ov+2-0 1st0s t66s wall0 stk0
beg wharf_sprint        P1/4 gap+0.0s ov+2-0 1st31s t71s wall2 stk0 | P2/4 gap+0.5s ov+2-0 1st0s t69s wall0 stk0
beg neon_strip_circuit  P3/6 gap+3.9s ov+3-2 1st0s t145s wall0 stk0 | P6/6 gap+19.5s ov+1-1 1st0s t148s wall0 stk0
beg galata_sprint       P3/4 gap+4.4s ov+1-1 1st0s t62s wall0 stk0 | P2/4 gap+1.6s ov+2-0 1st0s t58s wall0 stk0
beg yildirim_simit      P2/4 gap+1.9s ov+1-0 1st0s t202s wall0 stk0 | P3/4 gap+3.2s ov+1-0 1st0s t206s wall0 stk0
mid ortakoy_night       P1/4 gap+0.0s ov+2-0 1st47s t57s wall0 stk0 | P1/4 gap+0.0s ov+3-0 1st46s t57s wall0 stk0
mid wharf_sprint        P3/4 gap+5.7s ov+2-2 1st0s t75s wall1 stk0 | P1/4 gap+0.0s ov+3-0 1st37s t77s wall0 stk0
mid neon_strip_circuit  P1/6 gap+0.0s ov+7-4 1st51s t142s wall3 stk0 | P2/6 gap+0.4s ov+7-3 1st0s t134s wall3 stk0
mid galata_sprint       P4/4 gap+2.7s ov+0-1 1st0s t59s wall0 stk0 | P1/4 gap+0.0s ov+3-0 1st20s t52s wall0 stk0
mid yildirim_simit      P1/4 gap+0.0s ov+2-0 1st156s t176s wall1 stk0 | P1/4 gap+0.0s ov+4-1 1st138s t179s wall0 stk0
adv ortakoy_night       P1/4 gap+0.0s ov+2-0 1st40s t52s wall2 stk0 | P1/4 gap+0.0s ov+3-0 1st42s t52s wall0 stk0
adv wharf_sprint        DNF (stuck at 0 km/h from 65 s, never reset) | P4/4 gap+19.0s ov+1-1 1st0s t88s wall4 stk2
adv neon_strip_circuit  P1/6 gap+0.0s ov+5-2 1st3s t130s wall0 stk0 | P5/6 gap+2.3s ov+7-6 1st58s t141s wall9 stk0
adv galata_sprint       P3/4 gap+1.4s ov+3-3 1st0s t57s wall2 stk0 | P1/4 gap+0.0s ov+3-0 1st42s t47s wall0 stk0
adv yildirim_simit      P1/4 gap+0.0s ov+5-3 1st99s t177s wall0 stk0 | P1/4 gap+0.0s ov+3-0 1st144s t165s wall0 stk0
adv2 ortakoy_night      P1/4 gap+0.0s ov+2-0 1st44s t53s wall0 stk0 | P1/4 gap+0.0s ov+3-0 1st43s t54s wall0 stk0
adv2 wharf_sprint       P3/4 gap+1.1s ov+1-1 1st0s t71s wall0 stk0 | P4/4 gap+8.1s ov+2-2 1st0s t86s wall2 stk3
adv2 neon_strip_circuit P2/6 gap+10.9s ov+6-4 1st0s t143s wall5 stk0 | P2/6 gap+0.5s ov+6-2 1st0s t139s wall4 stk0
adv2 galata_sprint      P3/4 gap+1.7s ov+3-3 1st0s t58s wall1 stk0 | P1/4 gap+0.0s ov+3-0 1st42s t48s wall0 stk0
adv2 yildirim_simit     P1/4 gap+0.0s ov+5-3 1st113s t176s wall0 stk0 | P1/4 gap+0.0s ov+3-0 1st145s t165s wall0 stk0
```

| Profile | Mean place | Wins | Podiums | Mean gap to 1st | Wall hits | Stuck |
|---|---|---|---|---|---|---|
| beginner | 2.60 of 4.4 | 1/10 | 9/10 | 3.6 s | 2 | 0 |
| mid | 1.60 | 7/10 | 9/10 | 0.9 s | 8 | 0 |
| advanced | 2.20 of 4.0 | 6/10 | 7/10 | 2.3 s | 22 | 3 (1 DNF) |
| adv2 | 1.90 | 5/10 | 9/10 | 2.2 s | 12 | 3 |

## Diagnostic: rubber band off

Rivals ran with `rubber_band_max=0.0` (`--ai-rivals --ai=rubber_band_max=0.0`). The value is set once at spawn (race_scene.gd), so the override holds for the whole race.

| Profile | Rubber band | Mean place | Wins | Mean gap | Walls | Stuck |
|---|---|---|---|---|---|---|
| mid | event default | 1.60 | 7/10 | 0.9 s | 8 | 0 |
| mid | off | 1.60 | 8/10 | 2.0 s | 8 | 1 |
| adv2 | event default | 1.90 | 5/10 | 2.2 s | 12 | 3 |
| adv2 | off | 1.70 | 7/10 | 0.7 s | 6 | 0 |

Turning the rubber band off moves the results by one or two wins in ten. It is not what keeps the advanced player level with the mid player.

## Judgement

1. **Can a beginner finish mid-pack? Yes.** In 4-car fields the beginner finishes P2-P3, 1-4 s behind. In the 6-car neon_strip_circuit it finishes P3 and P6. The 9/10 podium rate reflects the 4-car fields: P3 of 4 is mid-pack, not a strong result.
2. **Can a mid player win with effort? They win without effort. Too easy.** The mid player wins 7 of 10 races. On yildirim_simit it leads 156 of 176 s. On ortakoy_night it leads 46-47 of 57 s from either grid slot. Only galata_sprint (default slot) and wharf_sprint (traffic) push the mid player down the order.
3. **Does an advanced player win without the rivals giving up? The rivals do not give up, but skill is not rewarded.**
   - The advanced driver is quicker. On yildirim_simit it finishes in 165 s against the mid player's 176-179 s.
   - It still wins no more often than mid (5-6 of 10 against 7).
   - Its losses come from contact and traffic: wharf_sprint stuck and resets, the neon_strip_circuit last-slot race with 9 wall hits and 6 places lost.
   - It does not lose to faster rivals.
   - The ceiling is the field, not the rubber band: rivals at skill 0.74-0.84 cannot hold a 0.88 driver, so mid and advanced both sit at the top.

The tuning is too easy from the mid level up on the first career events. The beginner end is right.

## Tuning A/B (2026-12-11): both levers fail, difficulty stays as it is for v1.0

Both A/Bs ran on ortakoy_night and yildirim_simit, 4 profiles x 2 grid slots, full races. The base runs are the 89bbd8d6 rows above. Nothing merged since changes these tracks' AI.

**Rival skill +0.06** (rivals 0.78/0.76/0.74 to 0.84/0.82/0.80):

| Profile | Base places | +0.06 places | Gate |
|---|---|---|---|
| beginner | P2, P2, P2, P3 | P4, P4, P3, P3 (last on ortakoy_night from both slots) | fail: no longer mid-pack |
| mid | 4/4 wins | 3/4 wins; still leads ortakoy_night 44-45 of 57 s | fail: more than half |
| advanced | 4/4 wins | 4/4 wins | pass |

**Stronger in-race rubber band** (rivals `rubber_band_max` 0.20, `rubber_band_gap` 20 m, set through the probe's `--ai-rivals --ai=`):

| Profile | Base places | Rubber 0.20 / 20 m places | Gate |
|---|---|---|---|
| beginner | P2, P2, P2, P3 | P2, P2, P1, P3 | pass |
| mid | 4/4 wins | 4/4 wins | fail |
| advanced | 4/4 wins | 4/4 wins | pass |

- Stuck, resets and wall hits did not rise in either A/B. They were 0, apart from 2 mid wall hits.
- The rival speed stayed believable. The probe now logs `peak_kmh`, `top_kmh` and `peak_band` per car. The highest rival peak was 211.6 km/h against a 262 km/h spec top (0.81). The band reached its 1.20 cap. No rival teleported.

Neither lever slows a mid player who leads from about 10 s:

- The band acts only past its gap.
- `configure_rival` caps the band at 0.98 of the planned speed by design.
- Rivals strong enough to hold the mid player put the beginner last.

Decision (lead, 2026-12-11): difficulty stays as it is for v1.0. It is a design question for a later version, for example a faster rival car class on these events, not a tuning bug.

## Side findings

- **Autopilot stuck with no reset.** In wharf_sprint the advanced autopilot sat at 0 km/h from 65 s to the end of the race, and the stuck recovery never reset it. That gave a DNF. It is the same family of failure as the career bot's stuck counts, so it is worth a look with the taksim_reverse work.
- **Intermittent probe exits.** galata o4 once, and wharf_sprint beginner last slot once, exited with rc=1 after CityBuilder. Neither reproduced on a rerun. Both already exit non-zero, so a missing JSON is visible to any wrapper that checks the exit code.
