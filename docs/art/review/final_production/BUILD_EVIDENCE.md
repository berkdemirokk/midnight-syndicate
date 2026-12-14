# Build evidence: final production candidate (2026-12-14)

Candidate code: **b7ab853bcc61c62c9e8c66884a3c1043869a9f26**. All runs are GitHub Actions on the public repository, standard runners, no cost. Every run in the
first table was started on exactly this commit.

| Workflow | Run | Commit | Jobs passed | Result | Started (TRT) | Duration |
|---|---|---|---|---|---|---|
| ci | [49390755395](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390755395) | b7ab853bc | 11 of 11 | **success** | 23:56 | 28 min |
| career-bot | [49390966235](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390966235) | b7ab853bc | 1 of 1 | **success** | 23:57 | 65 min |
| build-windows | [49390972227](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390972227) | b7ab853bc | 1 of 1 | **success** | 23:57 | 35 min |
| build-ios (manual, macOS) | [49390755243](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49390755243) | b7ab853bc | 1 of 1 | **success** | 23:56 | 22 min |

| Workflow | Artifact | Size | Kept until | SHA-256 of the ZIP (GitHub) |
|---|---|---|---|---|
| career-bot 49390966235 | `career-bot-b7ab853bcc61c62c9e8c66884a3c1043869a9f26` | 193 KB | 2026-12-19 | 35c5c6a50b2d0f79 |
| build-windows 49390972227 | `windows-build-b7ab853bcc61c62c9e8c66884a3c1043869a9f26` | 667 MB | 2026-12-19 | f9764435ef08cdf6 |

Release branch: `rc/v1.0-final-production` (at b7ab853bc, moved there without force after the career bot and the Windows build had passed)

`production/final-2026-12-14` holds the same commit; what follows it there changes documents only (`docs/`, `.ai-coordination/`,
`PROGRESS.md`, `HANDOVER.md`, `BLOCKERS.md`, `RELEASE_CHECKLIST.md`): no game code and no asset.

## TestFlight builds of the evening

The owner ordered the upload at 21:47 ("yolla testflighta"). The build number is the number of the GitHub run; the game's menu shows it too.

| Build | Commit | Uploaded (TRT) | What it was |
|---|---|---|---|
| 46 | 13e106e76 | never started | no step ran, GitHub gave it no Mac |
| 47 | 13e106e76 | 22:07 | first upload of the evening, old camera |
| 48 | 5f7d15014 | 22:22 | new chase camera, steering help |
| 49 | 3d92955ea | cancelled | replaced before it ran to the end |
| 50 | f21b33e90 | 22:58 | countdown shot clear of the buttons |
| 51 | f21b33e90 | cancelled | replaced at once |
| 52 | 88bafc9a8 | 23:36 | first driver view from the seat |
| 53 | b804ad1aa | 23:58 | driving, races, police, sound, phone rules, street look |
| **54** | **b7ab853bc** | **00:18** | driver view with an open road; **this one is in App Review** |
| 55 | b7ab853bc | cancelled | spare run in case 54 hung |

## Earlier candidates of the day

| Workflow | 5be37f7d8 (20:46, before the one-text fix) | eb672fc9f (19:09, the fallback) | 8decac7bb (16:00) |
|---|---|---|---|
| ci | 49351798120 success | 49330985132 success | 49293136791 success |
| career-bot | 49351845551 cancelled by the next push | 49330985029 success | 49293240120 success |
| build-windows | 49351824382 success | 49331004690 success | 49293135195 success |
| build-ios (no upload) | 49351830441 success | 49331011107 success, second attempt (*) | 49293141349 success |
| blender-assets | 49351838092 success | 49330985024 success | 49293146284 success |

(*) The first attempt never started: GitHub had no free macOS runner ("The job was not acquired by Runner of type hosted even after
multiple attempts").

## What these builds do not prove

- The team has not installed the app on a phone: physical iPhone test **NOT RUN**.
- An upload that Apple has processed proves a valid, signed archive. It does not prove frame rate, heat or touch.
- The Windows program was started once, in a window off the screen: it answers and closes with code 0. Nobody drove it by hand.
