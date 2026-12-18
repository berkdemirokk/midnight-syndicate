# Lamp regression in the other six districts (directive #035)

Question: the Bogaz / Ortakoy fine tune (`final/citylook`, tip 60d40f6b7) changed files that every district shares.
Did it change the day or night picture of the other districts, and is the night view distance shorter?

What is shared in that diff (4c84c4fa4..60d40f6b7): the head lamp sprite of every car (`lamp_glow.gdshader`: a smaller
quad, a tight core and a faint halo instead of a half-metre white blob), its gain by hour (`headlights.gd` gets
`lens_gain`: 0.45 at sunset, 1 by day and at night; `car_visual.gd` passes it on), two new uniforms that are off unless
a track sets them (`dry_micro` in `wet_asphalt.gdshader`, `bounce` in `landmark.gdshader`), and the Low road's lamp
streaks, which now take the track's `lamp_glint` share. The headlight beam and its pool on the road are not changed by
the diff.

Method: `tod_tracks` capture (the race as the player sees it, HUD on, frame taken 10 s after GO), day and night, on
Maslak, Galata, Yildirim, Dolapdere, Taksim and Nisantasi. Before = 4c84c4fa4 (the parent of the fine tune), after =
60d40f6b7. Same machine (RTX 5060 Ti, 1920x1080, High), same scenario, one run each. All four runs ended rc=0 with no
error lines.

Result: no visible difference in any of the twelve pairs (`lampreg_night.jpg`, `lampreg_day.jpg`: left before, right
after). At night the mean luma of the frame moves by at most 0.0005. The road brightness, in eight bands from far to
near, is the same within 0.001 in the six bands nearest the car; the two far bands, which is where a shorter view
distance would show, differ by at most 0.011 (Galata, brighter after). The count of clipped pixels moves by less than
0.4 %.

The two day pairs with a large mean absolute difference (Maslak 0.12, Dolapdere 0.09) are not a lighting change: the
frame was taken one or two physics ticks apart (race clock 10.05 against 10.06 s, 10.08 against 10.06 s), so the
asphalt grain sits about half a metre further on. The mean luma of those pairs moves by 0.005 and 0.003
(0.3600 -> 0.3651 and 0.2872 -> 0.2844).

Run-to-run noise: the "after" capture was repeated on the same SHA for Maslak, Galata and Yildirim. Two runs of the
same code differ as much as before and after do, or more (mean absolute difference, same code twice against before and
after: Maslak day 0.122 against 0.120, Yildirim day 0.021 against 0.021, Galata night 0.0014 against 0.0017, Maslak
night 0.0042 against 0.0002, Yildirim night 0.132 against 0.009). The frame is taken at a wall-clock moment, so the
race clock, the traffic and the animated street differ by a tick or two between runs. No difference between before
and after stands above that noise.

Not checked: sunset in these districts, the Low preset (the one path of the diff that High does not run), a phone.

```
== night ==
maslak     mean luma 0.1711 -> 0.1711 | px>=250  26208 ->  26210 | mean abs diff 0.0002 | first lit band 0 -> 0
           road bands far..near before 0.196 0.081 0.085 0.137 0.226 0.296 0.342 0.352
           road bands far..near after  0.196 0.081 0.085 0.137 0.226 0.296 0.342 0.352
galata     mean luma 0.1820 -> 0.1823 | px>=250  42680 ->  42514 | mean abs diff 0.0017 | first lit band 0 -> 0
           road bands far..near before 0.263 0.150 0.143 0.350 0.499 0.576 0.558 0.453
           road bands far..near after  0.274 0.155 0.143 0.350 0.499 0.576 0.558 0.453
yildirim   mean luma 0.3864 -> 0.3859 | px>=250 323337 -> 323130 | mean abs diff 0.0090 | first lit band 0 -> 0
           road bands far..near before 0.648 0.484 0.239 0.421 0.588 0.687 0.682 0.660
           road bands far..near after  0.649 0.483 0.239 0.421 0.588 0.687 0.682 0.660
dolapdere  mean luma 0.1767 -> 0.1767 | px>=250  17108 ->  17062 | mean abs diff 0.0010 | first lit band 0 -> 0
           road bands far..near before 0.213 0.185 0.162 0.273 0.409 0.519 0.566 0.585
           road bands far..near after  0.212 0.186 0.162 0.273 0.409 0.519 0.566 0.585
taksim     mean luma 0.3017 -> 0.3016 | px>=250  71962 ->  71897 | mean abs diff 0.0009 | first lit band 0 -> 0
           road bands far..near before 0.298 0.392 0.429 0.473 0.529 0.546 0.509 0.450
           road bands far..near after  0.296 0.392 0.429 0.473 0.529 0.546 0.508 0.450
nisantasi  mean luma 0.2359 -> 0.2361 | px>=250 124675 -> 124718 | mean abs diff 0.0015 | first lit band 0 -> 0
           road bands far..near before 0.293 0.276 0.180 0.190 0.241 0.271 0.294 0.298
           road bands far..near after  0.290 0.272 0.180 0.190 0.241 0.271 0.294 0.298
== day ==
maslak     mean luma 0.3600 -> 0.3651 | px>=250  14444 ->  14676 | mean abs diff 0.1203 | first lit band 0 -> 0
galata     mean luma 0.3977 -> 0.3978 | px>=250  61820 ->  61824 | mean abs diff 0.0003 | first lit band 0 -> 0
yildirim   mean luma 0.4450 -> 0.4459 | px>=250  77938 ->  79662 | mean abs diff 0.0211 | first lit band 0 -> 0
dolapdere  mean luma 0.2872 -> 0.2844 | px>=250  37806 ->  37383 | mean abs diff 0.0894 | first lit band 0 -> 0
taksim     mean luma 0.4597 -> 0.4591 | px>=250  54242 ->  54206 | mean abs diff 0.0011 | first lit band 0 -> 0
nisantasi  mean luma 0.2273 -> 0.2269 | px>=250  24468 ->  24463 | mean abs diff 0.0007 | first lit band 0 -> 0
```
