# Independent red team report (2026-12-14)

Reviewers who wrote none of the code or art scored the game. Each reviewer was followed by a second one whose job was to refute
the first and to give an own score. Rules for both: look at the real frames and logs, name the file for every finding, compare
with commercial mobile arcade racers, do not round up, cap a category at 60 when its key quality cannot be judged from the evidence.

**The target of 90 is not met.** Round 3 gave 66.7 (reviewer) and 64.2 (verifier) on average for pictures; a weighing of the whole game gave about 48 later in the evening; the final code was not scored again.

## Two evaluations with different scope

Directive #038 asks to name the scope of both. They must not be averaged.

| | ChatGPT | Red team |
|---|---|---|
| Looked at | selected pictures sent to it | every capture folder, the code, the race logs, the mix report, the workflow results |
| Question | how do these pictures look | what is wrong, and would it stand next to a commercial racer |
| Own words | "subjective, not the overall game score" | defects first, score second |

ChatGPT: 79.25 (60473fdeb), 83.3 (3d73a46b1), 72 (5f674eac1, with other games as the yardstick: "on these selected frames; the
general gameplay may not be equal to it"), 81.75 (eb672fc9f: Istanbul 87, lighting 83, cars 79, visual sense of speed 78; "a film is
needed for the real sense of speed; I did not verify commits, tests or iPhone performance in this round"), 83 (5be37f7d8, from the film
of the first 127 seconds, one frame every three seconds, sound not heard: "I found no new release-blocking visual fault in the recording";
"I cannot say yet that we have passed the competitors").

| Category (reviewer / verifier) | Round 1, 60473fdeb | Round 2, 3d73a46b1 | Round 3, 5be37f7d8 |
|---|---|---|---|
| Car graphics | 56 / 54 | 63 / 60 | 65 / 62 |
| Garage | 66 / 62 | 72 / 71 | 73 / 66 |
| City graphics | 64 / 62 | 62 / 60 | 66 / 64 |
| Lighting | 66 / 62 | 66 / 62 | 67 / 65 |
| UI/UX | 67 / 64 | 65 / 62 | 69 / 68 |
| Camera and speed | 60 / 60 (stills only, capped) | 60 / 60 (stills only, capped) | 60 / 60 (stills only, capped) |
| Driving | 60 / 57 (autopilot data only, capped) | not repeated | not repeated (see the weighing below) |
| Audio | 58 / 50 (nobody listened) | not repeated | not repeated; engine, nitro and hit sounds were rebuilt in the evening and nobody has judged them |
| Content | 72 / 70 | not repeated | not repeated, no content changed |
| Performance, stability, release readiness | not scored | not scored | not scored; measurements in TEST_RESULTS.md |

## The weighing of 23:15 to 23:35 (88bafc9a8)

The owner asked: "weigh all the problems, the game is weak against other games". Six reviewers looked at one side each, a seventh tried to
refute them with own race runs and ranked what was left. They used the code, headless races, the measured mix and frames in the iPhone's
shape; the other games were judged from general knowledge, not from side-by-side recordings.

| Side | Score |
|---|---|
| Driving | 45 |
| Race and rivals | 38 |
| Sound | 46 |
| Phone (frame rate safety, touch, sizes) | 52 |
| First ten minutes | 47 |
| Look | 52 |
| **Whole game** | **about 48** |

Heaviest first: races are won without braking and nearly without steering; nobody comes back at a leader; drifting is punished; seven early races
run on one street; risk pays nothing; streets in shade are black; nothing protects 60 frames per second on a phone; wrong hints; stretched
cobbles; the start asks for a pedal that does not exist; rivals look broken up close; a weak mix on phone speakers; the first boss is a wall.
All were worked on in b804ad1aa; the game was **not scored again**, and the first two are only softened (KNOWN_ISSUES.md).

## What the rounds found

- Round 1: 91 findings. After the second reviewer: 23 P1, 66 P2, one below P2, one refuted. `redteam/round1_60473fdeb.md`.
- Round 2: 36 findings, all confirmed (9 P1, 27 P2), and 18 more from the second reviewer (1 P1, 17 P2). Of the fixes claimed
  after round 1 it found 22 fixed, 8 partly, 1 not fixed. `redteam/round2.md`.
- Between round 2 and round 3 three reviewers read the changed code and the changed screens; three more tried to refute them:
  13 findings, all real (3 P1, 10 P2), all fixed. At 20:05 one more pair read the code changed after 19:09 (loading screen, HUD,
  results, sound, shaders): 2 findings (P2), both real, both fixed (c6d34d831).
- Round 3: 31 new findings (20 from the reviewers, 11 more from the verifiers; 4 P1 entries for three different faults, 27 P2), all confirmed. Of the 59 older
  findings it looked at again 18 are fixed, 32 partly, 3 not, 6 cannot be judged. Fixed since: rails and lane lines that stood above the road, white
  rivals burned out at night, road studs, the countdown shot, the nitro light. Open: the tail of the Tenryu R (P1) and most P2. `redteam/round3.md`.

## What nobody could judge

- Anything on an iPhone: frame rate, heat, memory, touch, notch, speakers. **NOT RUN.**
- How the car feels in a person's hands; every race in this report was driven by the autopilot or by a test driver that presses the pads.
- Sound by ear; the audio score rests on a measuring tool.
