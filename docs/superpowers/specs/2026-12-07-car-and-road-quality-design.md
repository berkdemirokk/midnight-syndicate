# Car surface and wet road: AAA-bar quality round (design)

Date: 2026-12-07. Owner direction: "quality first", "the visuals", "car and road", "this game must beat Asphalt and
Need for Speed; plan and do it accordingly".

## Intent

A player looks at their own car and the road in front of it every second of every race and in the garage. Those two
surfaces decide whether STREET EMPIRE reads as a premium racer or a cheap one. The owner wants them at or above the
level of the two market leaders, frame for frame.

What "beat" can mean here: volume cannot be beaten (hundreds of licensed cars, film budgets). Per-frame quality on our
own scope can: one car and one road at chase and garage distance, judged side by side.

## Goals

1. Car paint reflects like a real car: reflection lines flow continuously across hood, doors, fenders and bumper, with
   no blotches, blocks, triangles or dents, in the garage (close) and in the race (chase).
2. The wet road reads as water on asphalt: smooth roughness-blurred reflections, vertical light streaks only from light
   sources, puddles with soft edges, no stair-step or comb artefacts, no painted-looking glow under the car.
3. A measured verdict against the bar (below), from reviewers who did not do the work.

## Non-goals

- New cars, tracks, landmarks or city detail (the mosque, trees and facades are a later round).
- Gameplay, audio or UI changes.
- iPhone performance claims: phone cost stays "NOT MEASURED" until a device test.

## Anti-goals (a failure even if it "works")

- A plastic or matte look that hides the dents by blurring every reflection.
- Raising the Low budget (230,000 triangles / 230 draws at the Bogaz launch) or the High budget (450,000).
- Changing car ids, handling, collision, bounding boxes, save data or licences.
- Any comparison image or reference that copies another game's art into this repository. Reference shots are looked
  at, never committed or traced (clean-room rule).
- A "done" without real harness captures that were looked at.

## The bar (how "at least Asphalt / NFS level" is checked)

Objective, per car (Cycles zebra render, `tools/zebra_check.py`, front and side views):
- paint normal disagreement at one welded vertex, p99 at or below 12 degrees, and paint normal noise (angle to the
  mean of its panel neighbours) p99 at or below 9 degrees, both read from the shipped LOD0 by
  `game/tests/test_car_paint_surface.gd` (baseline 2026-12-07: noise 3.0-26.0, noctra_sable 18.5, kestrel_apex 7.9;
  the zebra renders confirmed sable broken and apex flowing);
- zebra stripes continuous on every paint panel, judged by a reviewer from the image (no broken blocks).

Objective, road (harness captures, Bogaz and Taksim night, High and Low):
- no visible tap stepping: reflection blur made of a mip/roughness lookup, not a few fixed offsets;
- the glow under the car must not tint the asphalt colour outside the car's footprint.

Subjective, final gate: three independent reviewers plus one skeptic look at our garage and race frames next to public
store and press screenshots of the two leaders (viewed in the browser, not saved) and score car paint and wet road
0-10 each. Pass: both at 8 or more, the skeptic agreeing. The score and its reasons go to QUALITY_GATE_REPORT.md.

## Constraints

- Godot 4.7.2 Mobile renderer, Blender 5.3 headless, zero cost, CC0/CC BY sources only.
- Captures only through the capture harness; one capture at a time on the owner's PC (RTX 5060 Ti).
- Max three heavy agents in parallel; shared-worktree workers never run git writes.

## Approaches

- A. Fix at the source for all 30 cars and every wet track at once. Highest ceiling, but a wrong method gets spread to
  30 cars before anyone sees it.
- B. Shader cover-up only (more paint blur, retuned smear). Cheap, but the root cause stays and the cars go plastic:
  an anti-goal.
- C. Source fix proven on a vitrine first (six hero cars in the garage, Bogaz and Taksim road), measured and scored,
  then rolled out to the other 24 cars and the other tracks.

Owner pick: the full-quality goal (A). Lead's call on the order: run it as C's sequence (prove on six cars and two
tracks, then roll out to all), because the owner's goal is the result, and the sequence only removes the risk of
spreading a wrong method. Every car and track is in scope.

## How (decided)

Car surface, per car:
1. Diagnose with the zebra tool: normals (smooth_paint corner disagreement), topology (slivers), or real geometry
   undulation (source surface waves). The cause decides the fix.
2. Fixes available in the pipeline: `retopo_body.py` (even paint triangles, already used on noctra_sable), welded paint
   normals with one shared normal per smooth panel, and, for real undulation, a fairing pass that projects paint
   vertices onto a smoothed copy within a 1.5 mm limit.
3. Re-export LOD0-LOD3 with `rebuild_vehicles.py`; check triangle counts, bbox and the manifest.

Paint shader (`car_paint.gdshader`, `car_reflection.gdshader`): clear coat with a sharp top reflection over a softer
base, reflection sharpness tied to the clear coat, not raised blur; metallic flake stays off unless it passes the
garage-distance check.

Wet road (`wet_asphalt.gdshader`, `PlanarReflection`): replace the fixed-tap smear with a roughness-driven mip lookup of
the mirror texture, keep a vertical stretch only on bright pixels (light streaks), soft puddle masks from a world-space
noise, and limit the under-car glow to the car footprint.

## Left to the builder

Exact tap counts, mip levels, noise scales, the fairing tolerance per car and the choice between retopology and fairing
for each car, all decided from the zebra images and the captures.
