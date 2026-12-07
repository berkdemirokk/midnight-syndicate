# District quality scorecard, 2026-12-07 (city lead: city_01, Galata, Bogaz/Ortakoy, Maslak)

Frames: `evidence/screens/city_quality/final` (High) and `final_low` (Low, `--phone-profile`). Before: `before` (High, 76c1bcb6) and `low_before`.
Side-by-sides: `before_after/`. Rows and numbers: `capture_matrix.csv`. Golden compare: `evidence/tmp/gc_before`, `evidence/tmp/gc_final`.

Render block, every High frame: adapter NVIDIA GeForce RTX 5060 Ti (discrete), rendering_method mobile, preset high,
msaa_3d 2, scaling_3d_scale 1.0, viewport 1920x1061, anisotropic 16, phone_profile false, lighting_valid true.
Render block, every Low frame: same adapter, mobile, preset low, msaa_3d 0, screen_space_aa off, scaling_3d_scale 1.0,
viewport 1920x1061, anisotropic 4, phone_profile true, lighting_valid true.
Desktop GPU numbers only. No number here is an iPhone number.

## Ortakoy / Bogaz night against the owner's reference (mood only)

| # | Point | Before | After (High r5, Low r5) |
|---|---|---|---|
| 1 | Dark rippled water with long coloured light streaks | weak | weak, unchanged. The start camera shows almost no water. The streaks lie across the view, not toward it. |
| 2 | Thin deck with a row of bright lamps, red-lit towers, cables with small red lights | towers red, cables violet, deck lamps hidden behind the parapet | met: white lamp row on the deck fascia, red cable lights, red towers |
| 3 | Floodlit mosque: warm gold, two slender minarets, dome, readable relief | pale cream, minarets dim above the roof | mostly met: gold hall, dome and minarets. The far mosque is unshaded, so its relief reads only from the baked key light. |
| 4 | Far-shore city lights on the hills | met (night photo band) | met, unchanged |
| 5 | Quay: warm lamps, warm reflections on the paving, people, trees, flags, boats | lamps and reflections present; no people, flags or boats on the quay | partly met: one flag on the land side; still no people or boats on the quay |
| 6 | Sky deep blue, not black | near black and purple | met: deep blue zenith with a lighter band |

Budget: Bogaz night High 260 draws, 358k prims (one frame; High limit 500 / 450k). Low 206 draws, 202k prims (Low limit 230 / 230k).

## Galata against the owner bar (historic stone, wet reflective paving, warm amber, lit tower)
- Wet paving: met at night. The setts now use the wet road shader at 0.45 of the asphalt mirror. The first try (full mirror) blew the right lane into a white sheet (r3), and r4 fixed that.
- Party walls dressed with windows and courses (r1). The tower is lit amber and closes the view.
- Still weak: the golden compare says the `city` region is brighter than the 12-04 golden, and `road_near` is darker (wet setts versus the dry golden).

## Maslak against the owner bar (glass curtain walls reflecting the sky)
- The upper floors of the tower row reflect the sky by day. The first try (r3) mirrored the shop floor as warped chrome; r4 limits the glass to above 7-10 m and drops the photo relief there.
- Still weak: the night road wash, the blue-hour mood and the light trails are not done.

## city_01 (Arden Bay)
- Dressed brick party walls (r1) and the damp-road light gate (r1). Tower glass as in Maslak (r4).

## Golden compare
All 6 tod frames (Bogaz and Galata, High) are RANGE_BROKEN both before and after. The car region is out of range in every frame, a known effect of the 12-04 camera framing.
Bogaz night: the `sky` mean is now 0.149 (was 0.123, range up to 0.098), lifted on purpose to make the sky deep blue for the owner reference. The goldens are not changed; changing a golden is the owner's call.
