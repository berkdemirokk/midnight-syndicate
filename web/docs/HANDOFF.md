# Handoff, 2026-12-25 (evening)

**Start here.** The lead branch `claude/lucid-einstein-zyecrc` (draft PR #35, never merge it without the owner) builds and passes 67 tests. The plan and who owns what: `web/docs/GAPS_2026-12-25.md`, "Wave 3".

- The owner played build 95 on an iPhone 16: no heat, no stutter, picture and content not yet at the level of other games. His direction since: night and rain first (daylight not needed), Ortakoy with the lit bridge, small details, Apple-style controls, an online waiting room, a world ranking, no needless tests.
- Merged since build 95: sharper picture (2044x943 on an iPhone 16) with speed blur, haptics, heat steps, settings, three cameras, finish shot; six race modes with skill rewards, daily race and ghost; styling; rebuilt car rears; traffic, knock-outs, police chase; main menu; online racing over Game Center.
- Not judged yet: traffic and police on screen, the new Swift on a device, online racing between two phones, memory of the sharper picture on a phone.
- Game Center is switched on for the App ID. The archive gets its entitlement from a throwaway signature in `build-ios.yml`; the export signs for real. Leaderboards to create in App Store Connect: `se.best.coast`, `se.best.beyoglu`, `se.best.nisantasi` (elapsed time to 1/100 s, lower is better).
- Wave 3 runs on the branches `web/night`, `web/ui`, `web/play`, `web/nightcars`. A branch that is not on GitHub or not merged into the lead branch is unfinished: check `git log claude/lucid-einstein-zyecrc..origin/web/night` and so on.
- iOS builds: always pass `-f game=web`; the workflow's default is the old Godot game. A push that touches `web/ios` starts a build and cancels one that is running on the same branch.
- Uploads to TestFlight are approved; App Store submission is not.

---

# Earlier the same day

Read this, then `web/PLAN.md`, `web/README.md`, `web/docs/FLEET_BRIEF.md`. All work is on branch `claude/lucid-einstein-zyecrc`, draft PR #35. `game/` (Godot) is untouched.

## What the owner asked for
- The game in Three.js, cars rebuilt from scratch, run like a studio with the right skills and subagents, without stopping.
- Cars in the style of Porsche, Ferrari, Lamborghini, BMW, Mercedes, Audi and a Vespa-type scooter. Style only: no real names, logos or signature parts copied one to one (project rule).
- The city and everything in it realistic, as if you were there. **This is the top priority.**
- Commit everything. When the whole game is finished, upload it to TestFlight (owner approved, 2026-12-24). Not before it is finished.
- Replies in short, plain Turkish.

## State on 2026-12-25
Checked: type check, 42 tests, build, `tools/flow.mjs 852x393` (real taps through garage, race, prize, tuning, buying, settings, pause) on the real GPU, phone budget at all three places by night, sunset and day. Every merged round was looked at in pictures.
Not checked: any iPhone, any human play or listening, notch insets on a device.

| Area | State | Weakest points |
|---|---|---|
| Garage and career screens `src/garage*`, `src/screens/**` | Done | Device look |
| City `src/race/world*`, `src/race/place.ts` | Three places: coast, Beyoglu, Nisantasi. Three hours: night, sunset, day (`world/hour.ts`). `?place=` and `?time=` choose for review | Far shore by day still a little toy-like, sea glints, vans |
| Race feel `view.ts fx.ts hud.ts`, `sim.ts` | Done | Human play |
| Audio `src/audio*` | Done by measurement | Nobody has listened yet |
| Cars | All nine drivable; Serce scooters stand on the pavements | Vantaro mirrors and lower front, Halcyon and Kante tails |
| Career `src/career.ts` | 20 races. The stars needed equal the race number, so a podium always opens the next race. Rivals eased on 2026-12-25 | Balance by human play |
| iOS shell `web/ios` | Builds and starts in the simulator | A real iPhone |

QA gate: `web/docs/QA_2026-12-25.md`.

Two traps found on 2026-12-25:
- Never set `ctx.filter` on a canvas and then draw many shapes: each one becomes a blur pass on the graphics card, which reset the driver (coast by day, black screen). Safari ignores it anyway. Use `softly()` in `world/kit.ts`.
- What a race creates must be freed in `RaceView.leave()` or `dispose()`. Check with `node tools/qa_leak.mjs`.

## How the work is organised
- Lead owns `main.ts`, `ctx.ts`, `car/fleet.ts`, `car/design.ts`, merges and judges pictures. One specialist per area in its own git worktree, disjoint files, acceptance criteria in the task, independent review after.
- Budgets, phone tier: race frame at most 450k triangles and 250 draws including the mirror; car hero 210k, race 90k, far 32k triangles; garage 350k and 150 draws.
- Too many specialists at once hit the account's 5-hour limit and all stop together. Three or four at a time is safer; resume the stopped ones.
- Look at every render before calling it done. Desktop speed is never reported as iPhone speed.

## Running it
In `web/`: `npm ci`, `npm run dev`; `npm test`; `npm run build`; `npx tsx tools/bake.ts <car>`; `node tools/shots.mjs --car=<id> side front`; `node tools/play.mjs "name:race&auto&test&skip=9:960x540"`; `node tools/flow.mjs 844x390`.
The browser tools go through `tools/browser.mjs`: real graphics card on Windows, CPU renderer elsewhere (`SE_GPU=0` forces it). A lock file lets one tool use the card at a time, across worktrees.
Design sheets: `assets_src/ai_generated/chatgpt/car_design/*.png` and `docs/art/OWNER_TARGET_GARAGE_2026-12-12.png`, both on `codex/se-recovery-20`.

## TestFlight, when the game is finished
Same bundle ID, signing key and build counter as the Godot game (last upload 88), version 1.2.0 in `web/ios/project.yml`:
`gh workflow run build-ios.yml --ref claude/lucid-einstein-zyecrc -f game=web -f upload=false`, look at the simulator screenshot artifact, then the same with `upload=true`.
Pushing a change under `web/ios` also builds, and never uploads. Testers who update get this in place of the Godot game; its saves, cars and purchases do not carry over.

## Private playable page
https://claude.ai/artifact/5kdGW2gmjT52C1jRLFLX7V still holds the first version. Update it after the QA gate.
