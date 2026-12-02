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
