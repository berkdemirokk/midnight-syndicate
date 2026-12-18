# Garage: dark paint keeps a floor of its own colour (directive #036, P0)

ChatGPT's order: "The navy paint and the body lines of the Aurelion and the Kagero must read from every angle. The
white bonnet must not come back. Use controlled fill light and material separation instead of raising the global
exposure."

## Cause

The flagship paint is a metallic under clear coat (metallic 0.7): it keeps 30 % of its diffuse light, and the
Aurelion's navy is 0.04 linear at its brightest channel. Under the garage's lights its flank was black with a few
highlights (body median luma 0.03 to 0.06 in the fitted views). The studio the paint mirrors was already tuned twice
today; raising it lays a white panel in the lower door (variant E of the final tune) or a white sheet on the bonnet.
A real fill strong enough to show the hue would also turn the tyres, the trim and the rims grey: a light cannot be
told to light the paint alone (the paint is one surface of the body mesh, layers are per mesh).

## Change

`CarMaterials.paint_floor(colour)` and `set_paint_floor(car)`; the garage calls it when it spawns a car and while a
colour is previewed. The floor is an emission on the paint: the paint's own linear colour times a gain, capped so its
brightest channel ends at `PAINT_FLOOR` (0.035 linear), at most `PAINT_FLOOR_GAIN` (2) times the paint, and fading
out for a paint whose brightest linear channel is between 0.05 and 0.25. It is what a dome fill on the paint alone
would give. No glint, so nothing can flood a bonnet white; a black paint stays black; red, silver and white get none.
Only the garage sets it (the paint material is per car instance): races, the main menu and the thumbnails are not
touched. No global exposure change, no light added.

## Result (desktop layout, 1920x1080, RTX 5060 Ti, before = a670f264d)

| car | view | body median luma before | after |
|---|---|---|---|
| Aurelion | overview | 0.050 | 0.097 |
| Aurelion | front | 0.056 | 0.106 |
| Aurelion | side | 0.052 | 0.094 |
| Aurelion | rear 3/4 | 0.033 | 0.071 |
| Kagero | overview | 0.043 | 0.074 |
| Kagero | front | 0.070 | 0.101 |
| Kagero | side | 0.083 | 0.103 |
| Kagero | rear 3/4 | 0.124 | 0.153 |

- Pixels over 0.97 in the frame: unchanged in every view of both cars (Aurelion front 4877 -> 4873, Kagero overview
  3828 -> 3828): the white bonnet did not come back.
- Lumessa (pearl white) and Vantaro (red): mean absolute difference 0.0000 in all ten frames, under 0.02 % of the
  pixels differ by more than 0.02 (animated room details).
- Levels tried on the Aurelion: 0.03, 0.045 and 0.07 (`aurelion_levels_0_0.03_0.045_0.07.jpg`). At 0.07 the body reads
  as a flat blue with no fall of light; 0.035 keeps the deep navy and the shade under the shoulder.
- Tests: 80 tests, 0 failed (the garage set, `test_car_materials`, `test_car_asset`, `test_garage_camera_framing`);
  new `test_garage_look.gd::test_dark_paint_floor`.

## Still there

- An emission has no shape of its own: the fall of light across a panel comes from the lights and the studio only.
  Higher levels flatten the body, which is why the level is low.
- The pale panel in the lower door of a dark car from the low front corner (the close-up view) is the studio floor's
  mirror image and is unchanged.
- Not checked: the phone layouts, the Low preset, other dark paints a player can pick (the rule is general; black and
  dark red were checked by the unit test only).
