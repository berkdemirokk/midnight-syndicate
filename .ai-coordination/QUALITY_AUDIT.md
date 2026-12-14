# Quality audit

Independent reviewers only. A team never scores its own work. Scores are visual quality, not test pass rates.

## 14 December 2026 · Scores of the final production line

No source has scored the whole game. The scopes differ, so the rows must not be averaged.

| Source | What was judged | Average |
|---|---|---|
| Red team round 2, reviewer / verifier | desktop frames of 3d73a46b1 | 64.7 / 62.5 |
| Red team round 3, reviewer / verifier | desktop frames of 5be37f7d8, six fields | 66.7 / 64.2 |
| ChatGPT, 20:53 | film of the first 127 seconds of 5be37f7d8, no sound | 83 |
| ChatGPT, 22:26 | film of 34 seconds with the new camera (3d92955ea) | no score, no blocker |
| Six reviewers and a ranker, 23:15 to 23:35 | the whole game on 88bafc9a8: code, headless races, mix, phone-shaped frames | about 48 |

Details: `docs/art/review/final_production/RED_TEAM_REPORT.md` and `redteam/`.


## Gate 1 — garage + Aurelion + UI

| Area | R1 | R2 | Verdict |
|---|---|---|---|
| Garage space | 54 | 68 | REJECT |
| Camera / framing | 62 | 72 | REJECT |
| Garage UI root | 58 | 70 | REJECT |
| Sub-screens | 48 | 62 | REJECT |
| Aurelion | 55 | 60 | REJECT |
| Main menu | 63 | 66 | REJECT |
| **Overall** | **57** | **66** | **REJECT** |

Full reports, not yet committed (worktree aaa-int):
- docs/art/review/GATE1_REDTEAM_2026-12-12.md
- docs/art/review/GATE1_REDTEAM_R2_2026-12-12.md

Caveat: the competitor comparisons are the reviewer's recollection of CSR2, CarX, Asphalt and NFS No Limits, not measured frames (BLOCKERS B4).

R2 open defects, top 6:
1. Aurelion: white shards on the nose and splitter; dull grey paint that does not separate from the plinth.
2. Width fill: phone overview 0.57, front view 0.28-0.40. On sub-screens the car is pushed to the left edge.
3. Purchase is not a real screen; paint still uses sliders.
4. Upgrade rows and rims lack affordance.
5. Room: ceiling bars cross the tab text, the side view is a blank wall, the window reads as a flat photo.
6. Desktop text is ~10 pt and SELECT is still a box. The menu is a black void with a box list over the car.

## RC final QA (rc/v1.0, 2026-12-12)
44 real captures: 14 OK, 29 MINOR, 1 DEFECT. The DEFECT was a dev-PC saved camera view, not a game bug. See evidence/rc_final_qa/QA.md.

## 2026-12-12: Secret scan for DIRECTIVE #005 (Claude, local, whole git history, all branches)
- File names: no matches for .p8/.p12/.pem/.key/.mobileprovision/.keystore/.jks/.cer/.env, "secret", "credential", "token" or "AuthKey" in any commit.
- Contents (`git log -p --all -G`, excluding .glb/.png): no matches for GitHub tokens (ghp_, github_pat_), PRIVATE KEY blocks, AWS AKIA keys or sk- keys.
- Not checked: other token formats, and secrets inside binary files. This is a pattern scan, not a full security audit. The visibility decision belongs to Berk.
