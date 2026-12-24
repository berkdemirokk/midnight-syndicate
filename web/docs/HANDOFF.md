# Handoff, 2026-12-24 (cloud session to the owner's PC)

Read this, then `web/PLAN.md`, `web/README.md`, `web/docs/FLEET_BRIEF.md`. All work is on branch `claude/lucid-einstein-zyecrc`, draft PR #35. `game/` (Godot) is untouched.

## What the owner asked for
- The game in Three.js, cars rebuilt from scratch, run like a studio with the right skills and subagents, without stopping.
- Cars in the style of Porsche, Ferrari, Lamborghini, BMW, Mercedes, Audi and a Vespa-type scooter. Style only: no real names, logos or signature parts copied one to one (project rule).
- The city and everything in it realistic, as if you were there. **This is the top priority.**
- Commit everything. When the whole game is finished, upload it to TestFlight (owner approved, 2026-12-24). Not before it is finished.
- Replies in short, plain Turkish.

## State after merging every specialist's work
Checked: type check, 35 tests, build, and a real-input run (garage, start, steer) at 667x375 and 844x390. Two frames looked at: garage and coast road.
Not checked: real GPU, any iPhone, any human play or listening, the total budget on the phone tier.

| Area | State | Next |
|---|---|---|
| Garage `src/garage*` | Very close to the owner's picture. Was being finished: notch safe areas, touch strip for nine cars | Look at 1672x941, 844x390, 390x844; career screens (below) |
| City `src/race/world*` | Timber waterfront houses, plane trees, walkers, cafes, ferries, lit bridge | Was mid-round: people up close, dark gaps between buildings, moon smear, motion check, phone budget |
| Race feel `view.ts fx.ts hud.ts fittings.ts demo.ts` | New camera, smoke, spray, HUD, results | Was mid-round: exhaust and lamp positions for every car; review |
| Audio `src/audio*` | Engines for all nine cars, city sound and street echo in `city.ts`, `space.ts` | Stopped mid-round: check wiring, record, listen |
| Kagero, Aurelion, Lumessa | Selectable (`ready: true`) | Final look at Aurelion and Lumessa from all views |
| Falke RS, Vantaro | First models baked, `ready: false` | Finish and review, then `ready: true` |
| Furore, Funke S, Halcyon, Kante GT, Serçe scooter | Not started | See FLEET_BRIEF.md |
| Driving `sim.ts` | Two rounds measured. Drift: turn in, then tap brake | Cars still touch about 6 times a lap |
| Career `src/career.ts` | Rules, money, tuning, save, 7 tests, measured curve (`tools/career_curve.ts`) | **No screens yet; main.ts does not use it.** Starter is Funke, which has no model yet |
| Other districts, day and sunset | Not started | |
| iOS shell `web/ios` | Written; `build-ios.yml` has a `web` job | See below |

Order: city and unfinished rounds, remaining cars, career screens, districts and daylight, independent-game-qa gate, TestFlight.

## How the work is organised
- Lead owns `main.ts`, `ctx.ts`, `car/fleet.ts`, `car/design.ts`, merges and judges pictures. One specialist per area in its own git worktree, disjoint files, acceptance criteria in the task, independent review after.
- Budgets, phone tier: race frame at most 450k triangles and 250 draws including the mirror; car hero 210k, race 90k, far 32k triangles; garage 350k and 150 draws.
- Too many specialists at once hit the account's 5-hour limit and all stop together. Three or four at a time is safer; resume the stopped ones.
- Look at every render before calling it done. Desktop speed is never reported as iPhone speed.

## Running it
In `web/`: `npm ci`, `npm run dev`; `npm test`; `npm run build`; `npx tsx tools/bake.ts <car>`; `node tools/shots.mjs --car=<id> side front`; `node tools/play.mjs "name:race&auto&test&skip=9:960x540"`; `node tools/flow.mjs 844x390`.
The browser tools load Playwright from the cloud path `/opt/node22/lib/node_modules/` and force a CPU renderer (`--use-angle=swiftshader`). On the PC change both, so frames come from the real GPU and speed can be measured.
Design sheets: `assets_src/ai_generated/chatgpt/car_design/*.png` and `docs/art/OWNER_TARGET_GARAGE_2026-12-12.png`, both on `codex/se-recovery-20`.

## TestFlight, when the game is finished
Same bundle ID, signing key and build counter as the Godot game (last upload 88), version 1.2.0 in `web/ios/project.yml`:
`gh workflow run build-ios.yml --ref claude/lucid-einstein-zyecrc -f game=web -f upload=false`, look at the simulator screenshot artifact, then the same with `upload=true`.
Pushing a change under `web/ios` also builds, and never uploads. Testers who update get this in place of the Godot game; its saves, cars and purchases do not carry over.

## Private playable page
https://claude.ai/artifact/5kdGW2gmjT52C1jRLFLX7V still holds the first version. Update it after the QA gate.
