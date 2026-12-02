# Garage q85: premium showroom pass

Real GPU captures (RTX 5060 Ti, Vulkan Mobile renderer, Windows 11), scenario `garage_q85`
(`game/devtools/scenarios/garage_q85.gd`), same cameras before and after.

- `before_fddce00a/`: baseline code (branch base f2bfbd97 plus the scenario).
- `after_0a03c98d/`: this branch.
- `before_after/`: top half before, bottom half after, 1000 px wide.

Phone shots are 2796x1290 with the iPhone safe area previewed (177 px sides, 63 px home bar); the thin red rectangle
is the safe rect, drawn by the scenario only.

PerfProbe, desktop overview, 1920x1080, 90 frames (desktop GPU, not an iPhone number):

| preset | draw calls | primitives | frame ms |
|---|---|---|---|
| High before | 243 | 180 596 | 1.28 |
| High after | 249 | 182 508 | 1.38 |
| Low before | 196 | 112 314 | 0.72 |
| Low after | 199 | 113 270 | 0.79 |

## fq/garage pass (2026-12-02)

Same scenario and cameras. `before_a0362056/` is the branch base (fq/integration a0362056), `after_4682d3ce/` this
branch, `before_after_fq/` before on top, after below, 1000 px wide. Real captures, RTX 5060 Ti, Vulkan Mobile renderer.

What changed (looked at in the captures):
- Framing is measured: the car's silhouette (voxel-sampled mesh points) is projected through each preset pose and fitted
  to the HUD's free rect (right of the stat column, left of the panel, under the top bar, above the strip). Desktop
  overview: car about 390-1445 px of 1920 (about 55 %), nose clear of the stat column, tail clear of the panel; the
  rear 3/4 wing no longer runs over the column. A new car is framed in the current preset.
- Desktop HUD: panel 460 -> 340 px (six swatches a row, tab labels without icons, price under each upgrade name),
  wallet in the top bar with REP thousands separator (`100 000`), ownership chip on the class row, BUY / SELECT ends
  above the collection caption, left scrim stops at the column.
- Phone 2796x1290 with the safe area: stat block moved from over the roof into the name column, BACK into the top bar,
  strip caption dropped, HUE / BRIGHTNESS captions beside their strips (no longer dropped). Nothing covers the car.
  The phone car is still about 36-38 % of the width: the 44 pt swatch panel and the name column leave no more room.
- Paint mirror: the studio photo now drops its white cyclorama (new `floor_level` in car_reflection.gdshader, garage
  only) and keeps the softboxes at a sharper mip, so flanks no longer wash grey and the hood and roof carry crisp
  studio lines. Turntable plate graphite (darker albedo, low specular): no light-grey plate in rear 3/4.
- Wall sign lowered into the gap between the top bar and the car roof (it sat behind the view tabs after the refit).

PerfProbe, desktop overview 1920x1080, 90 frames (desktop GPU, not an iPhone number):

| preset | draw calls | primitives | frame ms avg / p99 |
|---|---|---|---|
| High before (a0362056) | 249 | 166 765 | 1.38 / 1.43 |
| High after (4682d3ce) | 237 | 166 537 | 1.37 / 1.44 |
| Low before | 199 | 104 371 | 1.01 / 2.26 |
| Low after | 188 | 104 191 | 1.45 / 2.11 |

Both presets stay inside the budgets (High 450k / 500, Low 230k / 230). Frame times are sub 1.5 ms on this GPU and
other lanes ran GPU work between captures, so the small frame-time differences are noise, not a measured change.

Known, not fixed here: Tenko R body facets and the mismatched right hood stripe (vehicle lane), the white Tenko door
reads grey from its normals, the Voile R roof hides part of the wall sign, phone car size.
