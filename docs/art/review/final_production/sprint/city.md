# City lane: road surface and sunset colour (14 December 2026)

Sheet: city_before_after.jpg (same spots, Godot capture harness, RTX 5060 Ti desktop).

- Speed: the asphalt streaks along the road, nothing up to 60 km/h, full at 200 km/h (wet_asphalt `speed_streak`). The second
  read of the scan, which breaks up the tiling at rest, becomes a read in road space stretched 60 times along the lap. The
  first read takes a softer mip. Cracks and fine grain fade out. Lane paint and arrows stay sharp. Screen edges are not blurred.
- Why not textureGrad: the project filters at most 4x anisotropic, so a 0.9 m gradient blurs across the road too (flat grey).
- Feed: RaceScene writes the one or two shared road materials in 2 % steps, only on a change. A global uniform would have to
  exist before the shader baker of the export runs, and project.godot is locked. 0 in menus, in pause, after the finish, in the
  replay and with reduced motion off.
- At rest or slow, by day: grain contrast about 40 % lower within 20 m of the camera, and the closed 1.6 m crack polygons are
  now broken hairlines. ROAD_TONE by day is unchanged.
- Sunset in Yildirim, Dolapdere and Nisantasi (STREET_SUNSET) and Taksim (TAKSIM_SUNSET): soft gold sun, blue-grey fill, sky
  from cream to soft blue, neutral asphalt, no added saturation. The Yildirim / Dolapdere grade row follows the Bogaz row.
- Yildirim trees: olive green instead of lime, by day too (same method as Bogaz and Nisantasi).
- Taksim night: the lamps' highlight is a soft gold pool; the blue-white zebra disc was the moon (new `moon_glint`, 1.0 elsewhere).
  The setts keep 80 % of their tone under the wet film, so the stone shows between the reflections.

Cost: no new texture, light, draw, pass or texture read. The shader gained two value-noise calls (one only near tired asphalt).
GPU time was not measured; no iPhone test.

Still weak: Galata and Maslak sunsets keep their old colours. Low Yildirim sunset is calm but reads more like late afternoon
than golden hour. The stills cannot show shimmer in motion. Cobbles streak only lightly at 120-130 km/h.
