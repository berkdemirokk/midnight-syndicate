# Handoff: Three.js slice (2026-12-24)

## Where the work stands
- Branch `claude/lucid-einstein-zyecrc` on GitHub holds the stalled session's pushed work, last commit 85ae1069 (13:19 UTC):
  Kagero car modelled in code, garage, Bosphorus night race, driving model (load transfer, drift, slipstream, rivals),
  synthesised V6/V8/V12 engines, fleet brief for six more cars and a scooter.
- That session ran on until about 13:50 UTC with eight agents (Aurelion, Vantaro, Lumessa and Falke cars, garage/menu,
  sound, race feel, street realism). Nothing after 13:19 reached GitHub, so those results are only in that session.
  Only Kagero is `ready` in `src/car/fleet.ts`; every other car is a catalogue entry without a model.
- This branch, `se/threejs-continue`, starts from 85ae1069.

## Baseline measured here (CPU renderer, 960x540, not a phone)
- Garage: 50 draw calls, 200k triangles. Race at 20 s: 183 calls, 712k triangles. Over the 450k / 250-call phone target.
- Seen in the race frame: rivals drive through the player's car (no car-to-car contact), a large flat red block in the sky.

## Milestones, in order (one at a time, at most two agents, screenshot and report after each)
1. Race feel: camera (steady chase, speed FOV, no shake at cruise), car-to-car contact, speed and nitro effects, HUD
   readability, start countdown and finish. Owner: `src/race/view.ts`, `src/race/fx.ts`, `src/race/hud.ts`, `src/race/sim.ts` (contact only).
2. Two hero cars: Aurelion and Vantaro to `ready`, baked, compared in `lab.html` at the five cameras.
3. Light and street: wet night Istanbul look, dress only what the race line sees, get the race frame under the phone target.
4. Sound: check the three engines per car, gear change, rival pass; balance against music.

## Commands
`npm ci`, `npm test`, `npm run build`, then screenshots:
`CHROME=<chromium path> node tools/play.mjs "race:auto&skip=20:960x540"` (CHROME is optional; it points Playwright at a
Chromium when its own download is not installed).
