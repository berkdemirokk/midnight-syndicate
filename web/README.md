# STREET EMPIRE, Three.js

A playable slice of the game in the browser: garage with car and paint choice, then a two-lap wet night race on the Bosphorus
against three rivals, with drift and nitro. Three cars: Kairova Kagero, Aerovane Aurelion and Aerovane Lumessa. The Godot game in `game/` is untouched.

```
npm install
npm run dev      # http://localhost:5173 (lab.html is the car review page)
npm run bake -- kagero   # rebuild public/cars/*.bin after changing a car file (no id: every ready car)
npm run build    # type check and build to dist/
npm test         # race rules, driving model, rivals
node tools/play.mjs "town:auto&skip=36:960x540"   # screenshot of the build, autopilot driving
node tools/flow.mjs                               # taps Start, steers with the touch button
```

Keys: arrows or WASD, space for nitro. Hold brake and steer in a bend to drift; drifting fills the nitro.

## Layout
- `src/car/`: the car, modelled in code. `kagero.ts` is one car (measurements read from its design sheet), `design.ts` the contract such a file fills, `fleet.ts` the list the game reads, `surface.ts` is
  the B-spline body, `cutter.ts` cuts lamps, glass and intakes out of it, `build.ts` assembles it, `car.ts` holds materials.
- `src/race/sim.ts`: rules and physics at 120 Hz, no rendering. `src/race/world.ts`: road, street, sea, lamps, mirror.
- `src/garage.ts`, `src/race/view.ts` (cars, camera, effects), `src/race/hud.ts`, `src/audio.ts` with `src/audio/` (every sound but the music is synthesised in code); `src/ctx.ts` is the renderer and quality tiers, `src/main.ts` the glue.

## Adding a car
1. Take its original design sheet (Aurelion and Lumessa have one in `assets_src/ai_generated/chatgpt/car_design/` on
   `codex/se-recovery-20`). Real makes, logos and badge shapes are not allowed.
2. Write `src/car/<id>.ts` against `design.ts`, fill its `fleet.ts` entry, bake.
3. Compare in `lab.html` with `tools/shots.mjs` and `tools/compare.py` from the same cameras as the sheet.

The method (measure, loft, compare at fixed cameras) follows img2threejs v2.5.0, commit d4a67955 (Apache-2.0). None of
its code is included, and its gated spec/generator pipeline was not run.

## Not verified
Frame rate on a real GPU, and anything on an iPhone. Screenshots come from a CPU renderer. Measured on 2026-12-24 at
960x540 with the mirror pass included: 210-345 thousand triangles and 110-155 draw calls on the street, about 510
thousand and 310 calls on the coast road with three rivals close (was 600-980 thousand and 140-310 calls). Houses and
lamps are now drawn in ground cells that the renderer can skip, the mirror draws them over a shorter distance, and rivals
use the light model past 12 m. The phone target (450 thousand, 250 calls) is met except on that coast view, and none of
this is a frame rate: it still has to be measured on a device.
