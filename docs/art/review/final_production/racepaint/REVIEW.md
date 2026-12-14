# Independent review: race paint (final/racepaint, 00c02ba90)

Verdict: accept.

- Diff vs merge-base 95197dfb: only owned files (car_paint.gdshader, car_materials.gd race args, time_of_day.gd new field, race_scene.gd layer_paint call, one new test file + uid, racepaint docs). No existing test or pin edited. New uniforms and layer_paint args default to 0 (= old behaviour of the mirror); the only production caller of layer_paint / car_paint.gdshader is race_scene.gd, so garage, showroom, thumbnails and licensed cars are not touched.
- Cost: no new texture sample, pass or light. Added: one custom light() (written-out engine lobes, `if` on a uniform, uniform-coherent branch) and two varyings. Not measured on a phone; light() replaces the built-in light function for all lights on the paint, including at night (sun_glare 0) where it should equal the engine's within noise (author's numbers). Risk to watch on iPhone.
- Tests (author's --only list, 18 files): 112 tests, 0 failed, rc 0 (reproduced).
- Fresh capture ortakoy_benchmark --tod=day --car=bosfor_yildirim: car34 matches the committed "after" (mean abs diff 0.05/255; bonnet patch 255/159/144 vs HEAD 255/251/246).
- Visual: day bonnet is red with a highlight core and falloff, emblem visible, flanks still mirror the street, still glossy (not matte). Sunset unchanged-to-better. Night: bonnet copper-red instead of beige, light strips, fender highlights, rain beads still present; slightly darker overall. Garage pair identical.
- Not verified by me: Maslak day (tod_tracks --only=maslak:day gives a ground-level road shot with no car, useless for paint); showroom not rendered; other paint colours (white/silver/matte) with the knee not rendered.
