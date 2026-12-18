# GPU check: near-car speed references (RoadsideNear), 2026-12-10

Branch `claude/project-thread-dkgepx`. Written in a cloud session without a GPU: no frame of this change has been
looked at yet. It is not "done" until the frames below are reviewed against the golden frames
(docs/quality/GOLDEN_FRAMES.md).

## What changed
- `game/world/roadside/roadside_near.gd` (new): painted kerb blocks on both kerbs of every CityBuilder track (red/white
  on bends tighter than 140 m and 12 m either side, weathered black/white on the straights, jittered 0.9-1.3 m / 1.7-2.8 m
  block lengths so the pattern cannot strobe), the same paint on the road face of the edge barrier where the ray finds
  the road model's `structure_NN` barrier 0.18-0.45 m behind the kerb, road studs on both edge lines every 8 m (amber left,
  white right) and in the gaps of the dashed lane lines. Stud reflectors glow at night (2.2), a little at sunset (0.7),
  not by day.
- `game/world/roadside/roadside_paint.gdshader` (new): instance-colour paint weathered by the shipped CC0
  `dirty_concrete` texture (world-space, per face plane). No new asset.
- `game/world/city_01/city_builder.gd`: `roadside_near_enabled`, `lane_lines_m` exports; builds RoadsideNear a physics frame
  after the track (it measures the kerb step and the barrier with ray casts).
- Track scenes: `lane_lines_m` from each build_road config (12 scenes).

## Cost (headless, Linux container CPU; not a device number)
- One MultiMesh (unit box, one surface) per 48 m of lap: at most 6-9 in view range on Medium (test metric
  `roadside_near_*_draws_in_range_max`), before frustum culling. No shadows, no colliders, no lights.
- Per track 1,700-3,000 kerb blocks, 0-1,500 barrier panels, 300-650 edge studs, 170-935 lane studs (12 triangles each).

## What to look at
1. Taksim night, Medium, phone profile: chase camera at speed. Do the painted kerbs streak past and read as paint (not
   floating boxes)? Any z-fighting on the kerb top or barrier face? Do the studs read as small reflectors, not dots of
   light?
2. Galata or Yildirim day: barrier panels flush on the barrier face, no paint inside a tunnel or trench.
3. City 01 night, High: red/white on the bends is not too loud against the golden frame; black/white on the straights.
4. A/B the cost: same capture with `-- --no-roadside-near`.

## Command (owner PC)
```
py -3.10 tools/gpu_verify.py --tracks taksim,galata,city --presets low --look-presets medium,high --skip-garage --skip-launch
```
Open `look_medium/` and `golden_medium/` of that run.
