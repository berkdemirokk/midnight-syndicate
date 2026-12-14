# Independent review: final/pursuit (base de0cae95)

Verdict: accept_with_fixes (no blocker). Machine: owner's Windows 11 desktop, headless Godot 4.7.2, --fixed-fps 60 (desktop numbers).

## Checked
- Diff: only game/ai/ai_driver.gd, game/devtools/career_bot.gd, one new test (+ .uid) and docs. All inside the lane. No constant changed; stuck_time / stuck_progress_m untouched; no test edited; no asset, no secret.
- ai_driver.gd: the fix replaces "hold own offset" (`out = _lat_me`) by a real target when two traffic limits cross, treats traffic in front of the nose as "ahead", and widens the _side_free window for traffic closing within obstacle_look_s. It addresses the stated cause, it is not a threshold or counter change. The change is not pursuit-specific: it runs on every track and mode with traffic (general 12-race sample and no-traffic identity check by the author cover this only partly).
- career_bot.gd: instrumentation only (stuck_police, boxed_by_police, --chasetrace). boxed_by_police is counted inside `stuck`, never subtracted. It needs bust clock > 0 and a police car ahead within BUST_DISTANCE_M and 2.5 m lateral, so a wedge far from police or with the chase over cannot be classified as a police stop. Value is 0 in all 100 + 6 runs.
- Test: test_ai_two_way_traffic.gd, 5 tests, all assertions new (stricter than nothing; nothing weakened).
- reps/ and reps_before/ parsed with py -3.10: 25 + 25 pursuit rows each, 4 result rows each. Fixed: stuck 0, teleports 0 in all 50. Unfixed: harbour 5/25 runs with stuck or teleport (6 stuck, 2 teleports), wharf 14/25 (22 stuck, 9 teleports). Matches the author's numbers.
- Tests: all 32 files matching ai_|pursuit|traffic|race|career in one run: 177 tests, 0 failed.
- 6 fresh bot runs, own empty APPDATA each, settings not in the author's matrix (cars kestrel_vanta, noctra_sable, kestrel_marten; skills 0.955, 0.935, 0.985): see table.

| run | event | car | skill | upgrades | pos | time (frames/60) | stuck | teleports | traffic hits | boxed | results rows |
|---|---|---|---|---|---|---|---|---|---|---|---|
| h1 | harbour | kestrel_vanta | 0.955 | max | 1/4 | ~164 s | 0 | 0 | 8 | 0 | 4 |
| h2 | harbour | noctra_sable | 0.935 | stock | 1/4 | ~171 s | 0 | 0 | 61 | 0 | 4 |
| h3 | harbour | kestrel_marten | 0.985 | max | 2/4 | ~175 s | 0 | 0 | 12 | 0 | 4 |
| w1 | wharf | kestrel_vanta | 0.955 | max | 2/4 | ~164 s | 0 | 0 | 7 | 0 | 4 |
| w2 | wharf | noctra_sable | 0.935 | stock | 1/4 | ~163 s | 0 | 0 | 6 | 0 | 4 |
| w3 | wharf | kestrel_marten | 0.985 | max | 1/4 | ~163 s | 0 | 0 | 8 | 0 | 4 |

All finished, script_errors 0, no CAREER_BOT_STALL.

## Findings
1. (major, open) Cause 2 is not fixed: after the chase ends as ESCAPED at 8 s the driverless police car coasts to rest on the 10 m stretch and stays there. 0/56 stalls is a bound of roughly 5 % per race, not zero, and a real player could hit that wreck. Needs the lead's decision (cull after the chase ends, or keep the driver pulling over). Not a merge blocker because the task forbids removing a police car.
2. (major, gameplay) pursuit_wharf_survive (survive_s 150) ends as escaped at 8 s; heat never exceeds 1, so boxing and roadblocks never occur in any run. The event does not exercise pursuit gameplay in the bot. Owner decision.
3. (minor) h2 (stock noctra_sable, harbour) had 61 traffic hits with stuck 0; the author's h_v11 had 78. Contact with traffic on this stretch is lower than before (author: 40 to 14 mean) but not gone, and stock slow cars still bounce through traffic.
4. (minor) Career-condition acceptance asked for 8 distinct runs; only 8 (harbour) and 7 (wharf) are distinct races. Disclosed in REPS.md.
5. (minor) test_no_pass_toward_oncoming_traffic_seconds_away last check message says "blocks the pass side" for an assertion that the side is free; wording only.
6. (minor) The CI harbour row (Wildfire sideways at s 1142) was not reproduced to the row; the fix is proven for the same stall class only.
7. (minor) Bot is not fully deterministic (author: 3 of 17 repeated configs differed), so 0/50 plus my 0/6 is evidence, not proof.

NOT run by me: CI, GPU capture, device. No game code edited by the reviewer.
