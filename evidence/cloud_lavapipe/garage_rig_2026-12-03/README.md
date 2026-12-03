# Garage light rig, before / after (2026-12-03)

Real frames of the garage scene from the capture harness, 1920x1080, `--preset=high`, desktop detail profile, Tenko R
(noctra_sable). Rendered on the CPU in the cloud (Mesa llvmpipe, LLVM 20.1.2, `GALLIVM_PERF=nopt`); the run printed
`[CAPTURE] run preset=high profile=desktop adapter_type=cpu lighting_valid=true`. They show the look, not the speed:
no frame time here is a GPU or iPhone number. The owner's GPU run is still to do
(docs/release/HARDWARE_VALIDATION_CHECKLIST.md).

| file | what |
|---|---|
| `before_after_red.jpg`, `before_after_white.jpg` | same camera, four views; left = commit `dd3d99ea`, right = this commit |
| `before_after_blue.jpg` | overview, blue |
| `colours_after.jpg` | this commit: white, red, blue, black, yellow, silver, and the Arden Bruiser |
| `golden_1129_left_vs_after_right.jpg` | golden frame `evidence/screens/garage/overview.png` (RTX, 2026-11-29) next to this commit (CPU) |

Before: the fill (3.0, from the front) was stronger than the key (2.4), so white clipped to a flat sheet and the door
beside the lens mirrored a black void. After: key 1.2 from the top back, a shadowless fill of 0.4 that follows the
camera, and a reflection probe that sees its own lit floor and three feathered light strips instead of the room's
hard-edged light grid. The front view is framed at 0.72 of the free rect (the nose bulged at 1.0).

Golden comparison (`game/devtools/golden_compare.gd`, the three red frames as candidates): all three report
RANGE_BROKEN. The car rects of the manifest were measured on the 11-29 layout (other UI, other framing, livery with
orange stripes), and the new rig is darker on the hood on purpose (front view, hood rect: luma mean 0.27, below the
manifest's lower bound of 0.47). The side-by-side is the evidence: the golden's door carries a grey mirror band with the panel ripple in it, the new frame has an even
red flank. The garage goldens need a new baseline from the owner's GPU once this look is approved.

Known limits, not changed here: the thin white glint across the hood stripes in the front view is a crease in the
Tenko R hood mesh (the 11-29 golden has it too), and the bumper highlights show the panel ripple of the source model.
Both need the body remodel.
