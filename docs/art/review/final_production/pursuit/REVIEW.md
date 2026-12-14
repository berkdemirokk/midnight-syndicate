# Independent review of final/pursuit (2026-12-14)

Verdict: accept_with_fixes. No blocker for the AI change; the open police-car issue is a known, honestly reported gap.

Checked:
- Diff de0cae95..HEAD: ai_driver.gd (+56/-20) and career_bot.gd are the only game files; no constant changed; stuck_time and
  stuck_progress_m untouched; counters not filtered. Only new test added, no test edited. No new assets.
- reps/ and reps_before/ parsed: 25 + 25 runs per event on each side. Fixed: stuck 0, teleports 0, finished, 4 result rows, errors 0,
  boxed 0, 7 cars, 14 skill values. Unfixed: harbour 5/25 runs with stuck/teleport (6 stuck, 2 teleports), wharf 14/25 (22, 9). Matches REPS.md.
- 32 AI/pursuit/traffic/race/career test files: 177 tests, 0 failed. 20 more files that touch AIDriver (tracks, cities, wave11): 111 tests, 0 failed.
- 6 fresh bot runs (own APPDATA, not in author matrix): all stuck 0, teleports 0, finished, 4 result rows, no CAREER_BOT_STALL, errors 0.
  harbour: kestrel_apex max 0.955 pos1 165.3 s; kestrel_strike max 0.985 pos1 155.6 s; noctra_titan stock 0.935 pos1 172.9 s (24 traffic hits).
  wharf: kestrel_apex max 0.955 pos1 159.3 s; kestrel_strike max 0.985 pos1 147.1 s; noctra_titan stock 0.935 pos2 159.5 s.

Findings:
1. Minor: the police car left driverless on the 10 m stretch after the chase ends is unfixed; 0/50 is not proof of 0 percent.
2. Minor: both events end as ESCAPED at 8 s in the bot, so the pursuit part of "survive 150 s" is barely exercised. The
   fix is real for traffic, but the events do not test boxing/roadblocks.
3. Minor: boxed_by_police needs bust clock running and a police car within 2.5 m laterally ahead of the PLAYER only. It cannot hide an AI-rival
   wedge, and stays inside stuck. Low misclassification risk; all 100 runs read 0.
4. Minor: the 8 career-condition runs are only 7-8 distinct races (bot repeats identical races); the 12 varied are real.
