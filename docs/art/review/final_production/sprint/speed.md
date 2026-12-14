# Lane: camera and speed feel (2026-12-14)

What the player sees now
- The near chase follows real km/h. Between 45 and 230 km/h the lens opens from 62 to 76 degrees and the camera sinks 0.35 m.
  From 82 to 173 km/h the lens moves 9.4 degrees. It was about 2 before.
- Nitro adds 4 degrees straight to the lens. Before, its 3 degrees crept in over about a second.
- Each up-shift gives a short nudge back. Hard braking pulls the car closer and dips the view a little.
- Above 100 km/h grit, leaves and dust lie over the road and rush past. The rear tyres drag dust by day and grey spray at
  sunset and night. No white lines, no new blur.
- The car is never larger in the frame than before: the same at 60 km/h, about 12 % narrower at 200 km/h.

Sheet: speed_before_after.jpg, the same spot in Ortakoy, HUD off.
Repeat it: --capture=speed_ladder --tod=day --speeds=60,120,200 --camview=near

Numbers (lens / height / distance)
- 60 km/h: before 63.9 / 1.85 / 4.75, now 61.5 / 1.89 / 4.88
- 120 km/h: before 64.9 / 1.79 / 4.85, now 66.1 / 1.77 / 4.93
- 200 km/h: before 66.8 / 1.72 / 5.02, now 74.0 / 1.57 / 5.07
- 200 km/h and nitro: before 71.0 / 1.78 / 5.82, now 78.1 / 1.65 / 5.57

Cost: one draw for the player's car only (184 small cards, 368 triangles, one unshaded material without a texture), hidden
below 100 km/h. Its parameters are written only when the amount changes. No light, no screen pass. Not measured on a phone.

Gentle settings: the Steady style and reduced motion "off" keep 60 % of the lens and of the sinking, without the flecks.

Still weak: the asphalt itself stays pin sharp at speed without nitro (that is the city lane's streak), so in a still the
step from 60 to 120 km/h is readable but small. The sky takes more of the frame at 200 km/h than before.
