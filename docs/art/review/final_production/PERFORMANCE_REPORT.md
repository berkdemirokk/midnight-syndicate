# Performance report: final production candidate (2026-12-14)

Machine: the development PC (Windows 11, 6 cores / 12 threads, RTX 5060 Ti 8 GB, 1920x1080, 60 fps limit), Godot 4.7.2,
Mobile renderer on Vulkan, preset High. **Desktop numbers are not iPhone numbers. The iPhone frame rate, heat and battery
results are NOT RUN.**

## Frame time on the candidate, 60473fdeb (visible window, on top)

| Load | track | fps | p95 ms | p99 ms | median ms | longest frame ms | frames over 40 ms |
|---|---|---|---|---|---|---|---|
| same 1 | city:day | 60.02 | 17.253 | 18.112 | 16.652 | 39.740 | 0 |
| same 2 | city:day | 60.05 | 17.217 | 17.500 | 16.659 | 17.960 | 0 |
| same 3 | city:day | 60.04 | 17.131 | 17.448 | 16.658 | 17.680 | 0 |
| same 4 | city:day | 60.04 | 17.239 | 17.522 | 16.654 | 17.877 | 0 |
| same 5 | city:day | 60.04 | 17.325 | 17.635 | 16.656 | 18.000 | 0 |
| same 6 | city:day | 60.05 | 17.223 | 17.595 | 16.656 | 17.797 | 0 |
| same 7 | city:day | 60.04 | 17.261 | 17.580 | 16.640 | 17.682 | 0 |
| same 8 | city:day | 60.03 | 17.441 | 17.835 | 16.646 | 18.041 | 0 |
| same 9 | city:day | 60.04 | 17.228 | 17.518 | 16.649 | 17.842 | 0 |
| same 10 | city:day | 60.02 | 17.239 | 17.524 | 16.657 | 18.055 | 0 |
| mixed 1 | city:day | 60.04 | 17.160 | 17.669 | 16.657 | 23.173 | 0 |
| mixed 2 | bogaz:day | 60.04 | 17.143 | 17.379 | 16.668 | 17.561 | 0 |
| mixed 3 | maslak:day | 60.03 | 17.179 | 17.393 | 16.663 | 17.860 | 0 |
| mixed 4 | galata:day | 60.03 | 17.172 | 17.382 | 16.650 | 17.566 | 0 |
| mixed 5 | yildirim:day | 60.05 | 17.137 | 17.366 | 16.649 | 17.485 | 0 |
| mixed 6 | dolapdere:day | 60.03 | 17.157 | 17.473 | 16.655 | 17.631 | 0 |
| mixed 7 | taksim:day | 60.05 | 17.223 | 17.420 | 16.645 | 17.700 | 0 |
| mixed 8 | nisantasi:day | 60.05 | 17.085 | 17.238 | 16.662 | 17.695 | 0 |
| mixed 9 | city:day | 60.04 | 17.132 | 17.408 | 16.670 | 17.603 | 0 |
| mixed 10 | bogaz:day | 60.03 | 17.107 | 17.431 | 16.670 | 17.543 | 0 |

Target from Issue #33: p99 below 20 ms. **Met: the worst p99 of the 20 loads is 18.11 ms** (worst p95 17.44 ms, 0 of 6020 frames over 40 ms).

How it is measured: 300 wall-clock frame intervals per load, starting at GO, `Time.get_ticks_usec()`, with the 60 fps
limiter on (a perfect frame is 16.67 ms). Percentiles from hidden-window runs are not used anywhere in this pack
(`probes/README.md`, section 2).

## Race loads

| Run | load time s, each load | total s |
|---|---|---|
| same track (city, day) x10 | 15.4, 11.5, 11.2, 11.4, 11.5, 11.3, 11.6, 11.3, 11.6, 11.4 | 118.2 |
| eight tracks, ten loads, day | 14.5, 14.0, 11.9, 12.2, 12.8, 13.2, 16.1, 11.4, 12.8, 14.0 | 132.9 |

The time runs from the start of the scene change to GO, so it contains the grid intro and the countdown, about 4.5 s of
game time. The wait for the player is the rest, roughly 7 to 12 s on this PC. Time on a phone was not measured.

## Cost of a frame (what the phone will have to draw)

Draw calls, triangles and video memory do not depend on the machine's speed, so they are the only figures here that say
something about the phone. Taken 10 s after GO, 1920x1080.

| Place and hour | preset | draw calls | triangles | video memory MB |
|---|---|---|---|---|
| bogaz, day | High | 222 | 263,581 | 766 |
| bogaz, night | High | 273 | 306,192 | 754 |
| bogaz, sunset | High | 247 | 281,540 | 766 |
| city, day | High | 317 | 162,833 | 736 |
| city, night | High | 267 | 154,213 | 727 |
| dolapdere, day | High | 351 | 284,943 | 728 |
| dolapdere, night | High | 411 | 320,300 | 718 |
| galata, day | High | 308 | 176,172 | 782 |
| galata, night | High | 318 | 183,379 | 772 |
| maslak, day | High | 232 | 175,615 | 727 |
| maslak, night | High | 246 | 226,784 | 718 |
| nisantasi, day | High | 299 | 287,105 | 762 |
| nisantasi, night | High | 386 | 320,218 | 755 |
| taksim, day | High | 332 | 323,094 | 759 |
| taksim, night | High | 399 | 325,759 | 748 |
| yildirim, day | High | 386 | 289,828 | 744 |
| yildirim, night | High | 415 | 324,165 | 736 |
| bogaz, day | Low | 145 | 171,642 | 365 |
| bogaz, night | Low | 155 | 172,368 | 359 |
| bogaz, sunset | Low | 151 | 170,798 | 364 |

## What is not known

- Frame rate, heat, throttling and battery on any iPhone.
- The cost of the new race paint (its own light function), of the garage's floor shell and of the wet road mirror on a
  phone GPU. Each was measured on the desktop only.
- The Low preset exists for weak phones; which phones need it was not established on hardware.
