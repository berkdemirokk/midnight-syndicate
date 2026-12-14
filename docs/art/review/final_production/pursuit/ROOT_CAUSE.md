# Pursuit stalls on the Bosphorus street: root cause and fix

Events: `pursuit_harbour_chase` and `pursuit_wharf_survive` (track Bogaz, 3 laps, traffic and police on).
Branch `final/pursuit`, base commit `de0cae954`. Date 2026-12-14.
All numbers below were measured on the owner's Windows 11 desktop with headless Godot 4.7.2 at `--fixed-fps 60`. They are desktop
numbers. Nothing here was run on a phone.

## Summary

Two things on one stretch of road stall cars in these events.

1. **Fixed.** From s 890 to s 1535 m the street is 10 m wide and carries traffic both ways. The racing AI's clearances from the two
   traffic lanes overlap there above 48 km/h, and its answer to that was to aim at the car's own current offset. A car with no lane target
   drifts to the outside of the long right-hand bend, into the oncoming lane: head-on hits at 64 to 135 km/h, cars spun across the road,
   cars crawling nose to nose with traffic beside the guard rail until the stuck rule moves them. The AI now keeps a real target there.
2. **Measured, not fixed.** In both events the chase is over 8 s after GO: the bot's car leaves the one police car 90 m behind within 3 s,
   and 8 s of cooldown end the chase as escaped. The police car's driver is switched off, the car coasts for 600 to 950 m and comes to rest
   on that same 10 m stretch, where it stays for the rest of the race. No race car and no traffic car is told about it. Its fix is a
   gameplay decision that is not mine to take (section 9).

Result of fix 1 alone: 19 of 50 runs with a stuck event or teleport before, 0 of 50 after (25 runs per event, section 8).

## 1. What CI reported

Career bot on `de0cae95`, `--skill=0.97`, 94 races, errors 0:

| event | race | pos | time s | stuck | teleports | stuck_at |
|---|---|---|---|---|---|---|
| pursuit_harbour_chase | 37 | 1/4 | 201.77 | 1 | 1 | `['Blackridge Wildfire', 1142, 1, 39.6, -91, 293, 92.0, 0.19, 285, '', '', '']` |
| pursuit_wharf_survive | 73 | 4/4 | 217.28 | 1 | 0 | `['Aerovane Aurelion', 1007, 16, 36.8, 39, 331, 1.1, 4.52, 252, 'GuardRails', '', '']` |

`stuck_at` = car, s m, km/h, race time s, x, z, heading error deg, forward m/s, track sample, collider within 3 m left, right, ahead.
So: a rival standing across the road in the harbour chase, and the player's car crawling beside the left guard rail in the wharf race.

## 2. Reproduction on the unfixed code

50 runs, 25 per event (all of them in `REPS.md`, files in `reps_before/`):

| event | runs | runs with a stuck event or teleport | stuck events | teleports | traffic hits per race | race time s |
|---|---|---|---|---|---|---|
| pursuit_harbour_chase | 25 | 5 (20 %) | 6 | 2 | 40.4 | 204.8 |
| pursuit_wharf_survive | 25 | 14 (56 %) | 22 | 9 | 35.9 | 209.0 |

The wharf stall of CI was reproduced as it is. `--skill=0.97 --car=bosfor_yildirim --maxup --events=maslak_time_trial,pursuit_wharf_survive`
gives `stuck_at ['Aerovane Aurelion', 1006, 15, 36.8, 39, 331, 2.5, 4.04, 251, 'GuardRails', '', '']`: the same car, the same second, the
same place to 1 m, the same guard rail. Three runs of it gave this row three times.

The harbour row of CI (the Wildfire across the road at s 1142, t 39.6 s) was not reproduced to the row. The same thing was: the same car
across the road 250 m earlier (s 896, t 20.7 s, heading 164 deg, then teleported: run `h_v03`), and other cars left across the road at
heading +90, +91 and +110 deg (`w_v09`, `w_v02`, `w_v07`). All harbour stalls came from the varied runs; the 13 career-condition harbour runs
on the unfixed code had none (they were slow, 190 to 229 s, with 22 to 44 traffic hits each).

## 3. The road where it happens

Every stuck event of the 50 unfixed runs is between s 727 and s 1380, 27 of the 28 on one stretch. Bogaz is 2205 m long and its nominal width is 14 m, but from s 890 to
s 1535 the road is 10 m wide (kerb lines at -5.4 and +4.6 m from the driving line) and bends gently to the right for its whole length
(curvature 0.002 to 0.005 1/m). The traffic system runs two lanes there, each 1.5 m inside a kerb: oncoming traffic at -3.9 m, traffic going
our way at +3.1 m, at 32 to 54 km/h (cruise 9 to 15 m/s). Race cars arrive at 140 to 200 km/h.

The racing AI keeps a clearance from every car it steers around (`AIDriver._clamp_lane`): centre to centre `1.9 + 0.8 + 0.015 v` m from a
rival alongside and 0.6 m more from a traffic car (`car_width`, `side_clearance`, `obstacle_side_extra`). With a traffic car within the
look time (`obstacle_look_s`, 4 s) in each lane, the two limits are

    left limit  (right of the oncoming car):  -3.9 + (3.3 + 0.015 v)
    right limit (left of the car going our way): +3.1 - (3.3 + 0.015 v)

and the left limit is above the right limit as soon as `0.03 v > 0.4`, that is above 13 m/s (48 km/h). The same happens with a traffic car on
one side and a rival alongside on the other. On a 14 m road the lanes are at +-5.0 m and there is room; on these 645 m there is none at racing
speed. The old code answered that case with one line:

    if lo > hi:
        out = _lat_me  # cars on both sides: hold the current offset

"Hold the current offset" is not a lane target. The steering aims at where the car already is, so whatever sideways speed the car has is
never steered out. On a right-hand bend a car that is not steered in runs to the outside, which here is the oncoming lane. The speed
controller meanwhile sees the oncoming car in its band only when it is close (`_traffic_cap`), brakes fully, and the car arrives in the
oncoming lane slow or stopped.

## 4. What physically happens (telemetry, unfixed code)

`--telemetry` logs every car at 30 Hz for the 6.7 s before a stuck reset and the 3 s before every impact (a one-frame speed drop of
25 km/h or more). The player's lane was logged at 10 Hz with `--laneprobe`. Sections 4.1 to 4.5 are the first cause, 4.6 the second. In the tables `lat` is the car's offset from the driving line (+ = right) and `lane cmd` is the offset the steering aims for. Equal values row after row are the "hold" answer: no other path of
`_clamp_lane` returns the car's own offset. The four extracts below are in `telemetry/*.json` with all rows.

### 4.1 pursuit_wharf_survive: the CI stall (player's car, s 1006, t 36.8 s)

Player's lane from the start of the 10 m stretch to the stuck reset (`telemetry/wharf_ci_stall.json`):

| t s | s m | lat m | lane cmd m | km/h | steer | throttle | brake |
|---|---|---|---|---|---|---|---|
| 15.6 | 881 | -2.8 | -2.8 | 124 | +0.03 | 0.00 | 1.00 |
| 16.6 | 906 | -2.8 | -2.8 | 63 | +0.04 | 0.00 | 1.00 |
| 17.6 | 916 | -2.7 | -2.7 | 19 | -0.01 | 0.00 | 1.00 |
| 18.1 | 923 | -3.5 | -3.3 | 71 | +0.88 | 0.00 | 1.00 |
| 18.6 | 931 | -4.6 | -4.5 | 49 | +0.00 | 0.00 | 1.00 |
| 19.6 | 937 | -4.4 | -4.4 | 17 | -0.07 | 0.02 | 0.00 |
| 20.6 | 942 | -4.2 | -4.2 | 17 | -0.06 | 0.12 | 0.00 |
| 21.6 | 947 | -4.1 | -4.1 | 17 | -0.05 | 0.13 | 0.00 |
| 22.6 | 951 | -3.9 | -3.9 | 17 | -0.08 | 0.13 | 0.00 |
| 23.6 | 956 | -3.7 | -3.7 | 17 | -0.09 | 0.13 | 0.00 |
| 24.6 | 961 | -3.5 | -3.5 | 17 | -0.07 | 0.12 | 0.00 |
| 25.6 | 965 | -3.4 | -3.4 | 14 | -0.01 | 0.58 | 0.00 |
| 26.6 | 969 | -3.3 | -3.3 | 17 | +0.02 | 0.13 | 0.00 |
| 27.6 | 974 | -3.3 | -3.3 | 17 | +0.03 | 0.13 | 0.00 |
| 28.6 | 979 | -3.5 | -3.5 | 17 | +0.01 | 0.19 | 0.00 |
| 29.6 | 984 | -3.4 | -3.4 | 24 | -0.03 | 0.00 | 0.37 |
| 30.6 | 989 | -3.3 | -2.6 | 18 | +0.12 | 0.01 | 0.00 |
| 31.6 | 994 | -3.0 | -0.1 | 10 | +0.58 | 1.00 | 0.00 |
| 32.6 | 997 | -2.9 | +0.3 | 14 | +0.29 | 0.58 | 0.00 |
| 33.6 | 1000 | -3.0 | +2.3 | 11 | +0.39 | 0.99 | 0.00 |
| 34.6 | 1003 | -2.8 | +2.5 | 7 | +1.00 | 1.00 | 0.00 |
| 35.6 | 1004 | -2.7 | +2.5 | 4 | +1.00 | 1.00 | 0.00 |
| 36.6 | 1005 | -2.6 | +2.5 | 4 | +1.00 | 1.00 | 0.00 |
| 36.8 | 1006 | -2.6 | +2.5 | 12 | +0.85 | 0.90 | 0.00 |

- 15.6 to 17.6 s: the car is 2.8 m left of the line, 1.1 m from the centre of the oncoming lane. The lane command is its own offset, so it
  does not move out of the way; the speed controller brakes it from 124 to 19 km/h for the oncoming car.
- 17.8 s: the Kairova Kagero behind runs into it (impact row: Kagero 137 to 73 km/h, the player 4.6 m ahead). The hit throws the player to
  -4.6 m, the far side of the oncoming lane.
- 18.6 to 30.1 s: 11.5 s at 17 km/h in the oncoming lane with the lane command equal to the car's offset. From 15.6 to 30.1 s the command
  equals the offset (to 0.1 m) in 134 of 146 probe rows.
- 30.6 s: the command is released and goes to +2.5 m, but an oncoming traffic car now stands nose to nose with the player (4.3 m centre
  to centre, at -4.5 m). From 34.1 s full throttle and full right lock move the car 0.3 m sideways in 2.7 s.
- 36.8 s: the stuck rule fires (less than 6 m in 3 s). The left ray reads `GuardRails`. Nearest police car: 11.2 m behind, standing
  (the driverless car of section 4.6, which has just come to rest there).

The last 6.6 s at 30 Hz (same file) show the traffic car in front of the nose and what the car commands against it:

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 30.2 | 987 | -3.4 | 18 | -1 | -0.02 | 0.00 | 0.27 | -3.4 | 3.9 / +2.3 / -1 |
| 30.7 | 990 | -3.3 | 18 | -2 | +0.15 | 0.01 | 0.00 | -2.3 | 3.9 / +2.7 / -1 |
| 31.2 | 992 | -3.1 | 18 | -4 | +0.26 | 0.02 | 0.00 | -1.1 | 3.2 / +2.9 / -1 |
| 31.7 | 994 | -3.0 | 11 | +0 | +0.63 | 1.00 | 0.00 | +0.2 | 2.7 / +3.1 / -1 |
| 32.2 | 995 | -2.9 | 13 | +3 | +0.23 | 0.75 | 0.00 | +0.3 | 1.1 / +3.1 / -1 |
| 32.7 | 997 | -2.9 | 14 | +4 | +0.32 | 0.59 | 0.00 | +0.3 | -0.8 / +3.1 / -1 |
| 33.2 | 999 | -3.0 | 12 | +5 | +0.37 | 0.81 | 0.00 | +1.3 | 4.4 / -4.6 / -1 |
| 33.7 | 1001 | -3.0 | 11 | +4 | +1.00 | 1.00 | 0.00 | +2.5 | 4.3 / -4.6 / -1 |
| 34.2 | 1002 | -2.9 | 9 | +3 | +1.00 | 1.00 | 0.00 | +2.5 | 4.4 / -4.6 / -1 |
| 34.7 | 1003 | -2.8 | 7 | +4 | +1.00 | 1.00 | 0.00 | +2.5 | 4.3 / -4.5 / -1 |
| 35.2 | 1004 | -2.7 | 5 | +4 | +1.00 | 1.00 | 0.00 | +2.5 | 4.3 / -4.5 / -1 |
| 35.7 | 1004 | -2.7 | 4 | +5 | +1.00 | 1.00 | 0.00 | +2.5 | 4.3 / -4.5 / -1 |
| 36.2 | 1005 | -2.6 | 3 | +5 | +1.00 | 1.00 | 0.00 | +2.5 | 4.3 / -4.5 / -1 |
| 36.7 | 1005 | -2.6 | 8 | +5 | +1.00 | 1.00 | 0.00 | +2.5 | 8.6 / -4.5 / -1 |

### 4.2 pursuit_wharf_survive: player spun by a head-on (run `w_v05`, s 982, t 89.7 s)

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 83.1 | 939 | -2.5 | 18 | -4 | -0.05 | 0.00 | 0.44 | -2.0 | 5.2 / -4.8 / -1 |
| 83.5 | 941 | -2.4 | 19 | -4 | -0.02 | 0.00 | 0.48 | -2.0 | 3.6 / -4.7 / -1 |
| 83.9 | 943 | -2.3 | 19 | -2 | -0.09 | 0.00 | 0.54 | -2.3 | 1.4 / -4.7 / -1 |
| 84.3 | 945 | -2.3 | 18 | -2 | +0.04 | 0.00 | 0.60 | -2.1 | -0.9 / -4.6 / -1 |
| 84.7 | 948 | -2.3 | 76 | -2 | +0.06 | 0.00 | 1.00 | -1.7 | 15.7 / +3.1 / +1 |
| 85.1 | 955 | -2.2 | 56 | -2 | -0.07 | 0.00 | 1.00 | -2.2 | 13.2 / +3.2 / +1 |
| 85.5 | 960 | -2.1 | 45 | -1 | +0.06 | 0.00 | 1.00 | -2.1 | 12.8 / +3.2 / +1 |
| 85.9 | 965 | -2.1 | 47 | +0 | +0.04 | 1.00 | 0.00 | -2.1 | 13.1 / +3.2 / +1 |
| 86.3 | 971 | -2.1 | 64 | +0 | +0.06 | 1.00 | 0.00 | -2.1 | 9.1 / -3.7 / -1 |
| 86.7 | 976 | -2.0 | 16 | +37 | +0.79 | 0.00 | 1.00 | -2.0 | 4.4 / -3.5 / -1 |
| 87.1 | 977 | -2.1 | 10 | +74 | +1.00 | 0.00 | 0.91 | -2.1 | 5.2 / -3.1 / -1 |
| 87.5 | 981 | -2.7 | 28 | +143 | +1.00 | 1.00 | 0.00 | -2.8 | 3.5 / -2.7 / -1 |
| 87.9 | 983 | -2.3 | 16 | +177 | +0.92 | 1.00 | 0.00 | -3.8 | 3.5 / -2.3 / -1 |
| 88.3 | 984 | -2.0 | 1 | -173 | -0.07 | 1.00 | 0.00 | -2.9 | 6.0 / -2.3 / -1 |
| 88.7 | 984 | -1.9 | 3 | -171 | -0.61 | 1.00 | 0.00 | -1.9 | 9.3 / -2.4 / -1 |
| 89.1 | 983 | -1.8 | 6 | -171 | -0.63 | 1.00 | 0.00 | -1.8 | 12.0 / -2.4 / -1 |
| 89.5 | 982 | -1.6 | 7 | -168 | -0.78 | 1.00 | 0.00 | -1.6 | 14.3 / -2.5 / -1 |

The player crawls at 18 km/h past an oncoming car (lane command near its own offset), is hit from behind by the Wildfire at 84.6 s
(114 to 58 km/h), and from 85.1 s holds -2.1 m between a car going its way at +3.2 and an oncoming car at -3.7: command equal to offset,
full throttle from 85.9 s, head-on at 64 km/h at 86.4 s. The car spins through 177 deg and the stuck rule fires at 89.7 s. The Ironclad
then stops twice in the same pile (s 977 and 983). That is the three stuck events of that race.

### 4.3 pursuit_harbour_chase: rival held into a head-on, then pinned at the rail (run `h_v05`, Blackridge Ironclad, s 1199, t 114.7 s)

The 3 s before the head-on (`telemetry/harbour_ironclad_stall.json`):

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 104.9 | 1061 | +1.3 | 100 | +2 | +0.03 | 0.00 | 0.32 | +1.3 | 90.7 / -2.5 / -1 |
| 105.2 | 1069 | +0.8 | 101 | -1 | +0.02 | 1.00 | 0.00 | +0.8 | 87.8 / -2.5 / -1 |
| 105.5 | 1078 | +0.6 | 112 | +0 | +0.06 | 1.00 | 0.00 | +0.6 | 83.4 / -2.7 / -1 |
| 105.8 | 1088 | +0.3 | 122 | +0 | +0.05 | 1.00 | 0.00 | +0.3 | 77.4 / -2.8 / -1 |
| 106.1 | 1099 | +0.0 | 132 | +1 | +0.09 | 1.00 | 0.00 | +0.0 | 69.9 / -2.9 / -1 |
| 106.4 | 1110 | -0.4 | 142 | +1 | +0.12 | 1.00 | 0.00 | -0.4 | 60.1 / -2.9 / -1 |
| 106.7 | 1122 | -1.0 | 150 | +2 | +0.14 | 1.00 | 0.00 | -1.0 | 48.1 / -2.8 / -1 |
| 107.0 | 1135 | -1.7 | 156 | +2 | +0.15 | 1.00 | 0.00 | -1.7 | 35.6 / -2.5 / -1 |
| 107.3 | 1148 | -2.5 | 145 | +2 | +0.11 | 0.00 | 1.00 | -2.4 | 23.9 / -2.7 / -1 |
| 107.6 | 1159 | -3.2 | 131 | +1 | +0.10 | 0.00 | 1.00 | -3.1 | 13.2 / -3.1 / -1 |
| 107.9 | 1168 | -3.6 | 119 | +1 | +0.09 | 0.00 | 1.00 | -3.6 | 5.0 / -3.3 / -1 |

The lane command equals the car's offset in every row while the car moves 4.9 m to the left, from +1.3 to -3.6 m, into the oncoming lane.
The oncoming car is in view 90 m ahead the whole time. The car accelerates at full throttle from 100 to 156 km/h, brakes for the last
0.9 s, and hits the traffic car head-on at 119 km/h. Then:

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 108.1 | 1170 | -3.8 | 53 | -2 | -0.25 | 0.00 | 0.62 | -3.9 | 4.7 / -3.3 / -1 |
| 108.6 | 1177 | -4.1 | 38 | +0 | +0.03 | 0.00 | 0.53 | -4.3 | 4.8 / -3.4 / -1 |
| 109.1 | 1181 | -4.2 | 26 | +0 | +0.02 | 0.00 | 0.41 | -4.3 | 5.1 / -3.6 / -1 |
| 109.6 | 1184 | -4.2 | 19 | +1 | +0.03 | 0.00 | 0.31 | -4.3 | 5.6 / -3.8 / -1 |
| 110.1 | 1186 | -4.2 | 18 | +0 | +0.03 | 0.00 | 0.33 | -4.4 | 5.7 / -3.9 / -1 |
| 110.6 | 1189 | -4.2 | 18 | +0 | +0.07 | 0.02 | 0.00 | -4.2 | 5.1 / -4.0 / -1 |
| 111.1 | 1191 | -4.2 | 15 | +1 | +0.11 | 0.43 | 0.00 | -4.2 | 4.7 / -4.1 / -1 |
| 111.6 | 1193 | -4.2 | 10 | +2 | +0.11 | 0.00 | 0.59 | -4.3 | 4.7 / -4.2 / -1 |
| 112.1 | 1194 | -4.2 | 8 | +2 | +0.29 | 1.00 | 0.00 | -3.9 | 4.7 / -4.2 / -1 |
| 112.6 | 1195 | -4.1 | 8 | +2 | +0.72 | 1.00 | 0.00 | -2.6 | 4.7 / -4.3 / -1 |
| 113.1 | 1196 | -4.0 | 7 | +0 | +1.00 | 1.00 | 0.00 | -1.4 | 4.6 / -4.3 / -1 |
| 113.6 | 1197 | -3.7 | 6 | -4 | +1.00 | 1.00 | 0.00 | -0.1 | 4.7 / -4.3 / -1 |
| 114.1 | 1198 | -3.5 | 6 | -7 | +1.00 | 1.00 | 0.00 | +1.1 | 4.8 / -4.3 / -1 |
| 114.6 | 1199 | -3.1 | 6 | -11 | +1.00 | 1.00 | 0.00 | +2.4 | 9.2 / -4.7 / -1 |

It stands nose to nose with the traffic car (4.7 m centre to centre) at -4.2 m, 1.2 m from the left kerb. The lane command is -4.3 m, on
the rail side of the traffic car: a traffic car that close was read as a car alongside, and the rule for a car alongside is "stay on your
side of it". The car creeps at 18, then 8 km/h for 4 s. At 112 s the traffic car's centre has moved left of the Ironclad's, the command
swings to the right, and at 114.7 s the stuck rule fires with the car still at the rail (left ray `GuardRails`). This is the same picture
as the CI wharf row: a car crawling beside the left guard rail.

### 4.4 pursuit_harbour_chase: rival spun across the road and teleported (run `h_v03`, Blackridge Wildfire, s 896, t 20.7 s)

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 14.1 | 803 | -1.4 | 113 | +0 | +0.14 | 0.52 | 0.00 | -0.5 | 33.7 / +5.0 / +1 |
| 14.6 | 819 | -1.7 | 117 | -1 | +0.11 | 0.98 | 0.00 | -0.5 | 23.7 / +5.1 / +1 |
| 15.1 | 836 | -1.9 | 130 | +0 | +0.11 | 0.61 | 0.00 | -1.7 | 12.4 / +5.1 / +1 |
| 15.6 | 854 | -2.4 | 121 | +0 | +0.09 | 0.00 | 1.00 | -2.4 | 0.5 / +5.1 / +1 |
| 16.1 | 869 | -3.2 | 80 | +39 | +1.09 | 0.00 | 1.00 | -3.2 | 3.7 / -6.2 / -1 |
| 16.6 | 878 | -3.5 | 50 | +54 | +1.81 | 0.00 | 1.00 | -3.5 | 3.8 / -6.0 / -1 |
| 17.1 | 884 | -3.8 | 46 | +67 | +1.89 | 0.00 | 1.00 | -3.8 | 4.4 / -5.5 / -1 |
| 17.6 | 890 | -3.6 | 45 | +95 | +1.00 | 1.00 | 0.00 | -3.7 | 3.7 / -5.2 / -1 |
| 18.1 | 896 | -3.3 | 32 | +114 | +1.00 | 1.00 | 0.00 | -3.3 | 2.9 / -5.0 / -1 |
| 18.6 | 899 | -3.1 | 16 | +132 | +1.00 | 1.00 | 0.00 | -3.1 | 3.3 / -4.9 / -1 |
| 19.1 | 900 | -2.3 | 2 | +142 | +1.00 | 1.00 | 0.00 | -2.0 | 4.9 / -4.8 / -1 |
| 19.6 | 899 | -2.8 | 12 | +139 | +0.91 | 1.00 | 0.00 | -1.9 | 1.6 / +3.9 / +1 |
| 20.1 | 898 | -3.7 | 9 | +145 | +1.00 | 0.98 | 0.01 | -1.8 | 6.9 / -4.7 / -1 |
| 20.6 | 896 | -4.2 | 18 | +160 | -0.32 | 1.00 | 0.00 | -0.6 | 7.7 / -4.6 / -1 |

Where the road narrows, the Wildfire is 1.4 m left of the line and drifting left; the command follows the drift (-0.5, -1.7, then equal to
the offset from 15.6 s). It hits the oncoming traffic car at 135 km/h at 15.8 s (impact row: 135 to 60 km/h, `TrafficCar1` 3.2 m ahead),
spins to +164 deg and is stuck at 20.7 s, then moved by the reset (teleport at 24.1 s). The player, 4.6 m behind it, hits it in the same
frame (136 to 83 km/h). A rival standing across the road after a head-on is what the CI harbour row shows 250 m further on.

### 4.5 All impacts

18 telemetry runs on the unfixed code (19 pursuit races, some configurations repeated): 382 impacts, 43 spins (more than 35 deg off the
line above 70 km/h), 8 stuck events, 43 traffic hits per race.

| the other party | impacts | lane command equal to the offset for the whole last second |
|---|---|---|
| an oncoming traffic car within 6 m | 260 | 105 |
| a traffic car going our way within 6 m | 12 | 3 |
| a rival within 6.5 m | 89 | 52 |
| none of these | 21 | 3 |
| all | 382 | 163 (43 %) |

Seven telemetry runs on the fixed code: 13 impacts (1.9 per race, all with an oncoming traffic car), none of them in the hold state, 5 spins,
0 stuck events, 7.7 traffic hits per race.

### 4.6 The driverless police car on the same stretch (measured, not fixed)

`--chasetrace` prints the chase state and every police car once a second (files `telemetry/chase_trace_*.txt`; the two unfixed traces
were printed by the same lines in a scratch copy of the unfixed bot):

**unfixed, pursuit_wharf_survive after midnight_time_trial (run `w_c1`)**

| race time s | chase running | phase | heat | bust clock s | police car: s m, km/h, driver on |
|---|---|---|---|---|---|
| 0 | yes | CHASE | 1 | 0.0 | 159, 6, yes |
| 3 | yes | COOLDOWN | 1 | 0.0 | 192, 71, yes |
| 7 | yes | COOLDOWN | 1 | 0.0 | 315, 150, yes |
| 8 | no | ESCAPED | 1 | 0.0 | 357, 149, no |
| 19 | no | ESCAPED | 1 | 0.0 | 741, 107, no |
| 39 | no | ESCAPED | 1 | 0.0 | 983, 0, no |
| 59 | no | ESCAPED | 1 | 0.0 | 983, 0, no |
| 79 | no | ESCAPED | 1 | 0.0 | 1016, 62, no |
| 85 | no | ESCAPED | 1 | 0.0 | 1090, 1, no |
| 91 | no | ESCAPED | 1 | 0.0 | 1080, 17, no |
| 95 | no | ESCAPED | 1 | 0.0 | 1096, 0, no |
| 96 | no | ESCAPED | 1 | 0.0 | 1096, 0, no |
| 119 | no | ESCAPED | 1 | 0.0 | 1088, 0, no |
| 179 | no | ESCAPED | 1 | 0.0 | 1058, 0, no |

**unfixed, pursuit_harbour_chase**

| race time s | chase running | phase | heat | bust clock s | police car: s m, km/h, driver on |
|---|---|---|---|---|---|
| 0 | yes | CHASE | 1 | 0.0 | 159, 6, yes |
| 3 | yes | COOLDOWN | 1 | 0.0 | 192, 71, yes |
| 7 | yes | COOLDOWN | 1 | 0.0 | 315, 150, yes |
| 8 | no | ESCAPED | 1 | 0.0 | 359, 160, no |
| 23 | no | ESCAPED | 1 | 0.0 | 891, 102, no |
| 35 | no | ESCAPED | 1 | 0.0 | 1103, 30, no |
| 47 | no | ESCAPED | 1 | 0.0 | 1138, 0, no |
| 71 | no | ESCAPED | 1 | 0.0 | 1138, 0, no |
| 95 | no | ESCAPED | 1 | 0.0 | 1017, 37, no |
| 119 | no | ESCAPED | 1 | 0.0 | 941, 0, no |
| 155 | no | ESCAPED | 1 | 0.0 | 859, 4, no |
| 179 | no | ESCAPED | 1 | 0.0 | 858, 0, no |

**fixed, pursuit_harbour_chase**

| race time s | chase running | phase | heat | bust clock s | police car: s m, km/h, driver on |
|---|---|---|---|---|---|
| 0 | yes | CHASE | 1 | 0.0 | 159, 6, yes |
| 3 | yes | COOLDOWN | 1 | 0.0 | 192, 71, yes |
| 7 | yes | COOLDOWN | 1 | 0.0 | 315, 150, yes |
| 8 | no | ESCAPED | 1 | 0.0 | 358, 161, no |
| 29 | no | ESCAPED | 1 | 0.0 | 1043, 80, no |
| 44 | no | ESCAPED | 1 | 0.0 | 1263, 31, no |
| 59 | no | ESCAPED | 1 | 0.0 | 1317, 0, no |
| 89 | no | ESCAPED | 1 | 0.0 | 1286, 0, no |
| 119 | no | ESCAPED | 1 | 0.0 | 1286, 0, no |
| 149 | no | ESCAPED | 1 | 0.0 | 1286, 0, no |

**fixed, pursuit_wharf_survive**

| race time s | chase running | phase | heat | bust clock s | police car: s m, km/h, driver on |
|---|---|---|---|---|---|
| 0 | yes | CHASE | 1 | 0.0 | 159, 6, yes |
| 3 | yes | COOLDOWN | 1 | 0.0 | 192, 71, yes |
| 7 | yes | COOLDOWN | 1 | 0.0 | 315, 150, yes |
| 8 | no | ESCAPED | 1 | 0.0 | 356, 147, no |
| 29 | no | ESCAPED | 1 | 0.0 | 974, 70, no |
| 44 | no | ESCAPED | 1 | 0.0 | 1151, 17, no |
| 59 | no | ESCAPED | 1 | 0.0 | 1164, 0, no |
| 89 | no | ESCAPED | 1 | 0.0 | 1070, 0, no |
| 119 | no | ESCAPED | 1 | 0.0 | 1070, 0, no |
| 134 | no | ESCAPED | 1 | 0.0 | 1070, 0, no |

On both code versions and in both events the chase lasts 8 s. `PursuitState` ends a chase as escaped after 8 s further than 90 m from
every police car, also in a survive event (`pursuit_wharf_survive` asks for 150 s). `PursuitMode._stop_chase` then switches the police
driver off, and `cull`, which removes police cars 250 m from the player, only runs while the chase is on. The car coasts from 150 km/h
with no driver and stops 600 to 950 m further on, between s 983 and s 1317: on the 10 m stretch in all four traces. From then on it is hit
and pushed about by race cars and by traffic (in the unfixed harbour trace oncoming traffic pushes it back from s 1138 to s 858).
Race cars are given the other race cars and the traffic cars to steer around, not the police cars, and the traffic system follows race
cars and traffic cars only.

What it does to the stalls, on the unfixed code: 13 of the 28 stuck events happen within 15 m of that car, 4 of them with it 0.6 to 0.7 m
from the stuck car's centre (three of those four are one race that was run three times). Run `w_c1` (the trace above) is that race:

| t s | s m | lat m | km/h | heading deg | steer | throttle | brake | lane cmd m | nearest traffic ahead: along m / lat m / dir |
|---|---|---|---|---|---|---|---|---|---|
| 89.4 | 980 | -2.1 | 95 | +1 | +0.11 | 0.98 | 0.00 | -0.9 | 112.7 / -3.8 / -1 |
| 89.9 | 997 | -2.2 | 154 | -1 | +0.12 | 0.99 | 0.00 | +0.3 | 94.0 / -3.8 / -1 |
| 90.4 | 1021 | -2.1 | 176 | -2 | +0.07 | 0.93 | 0.00 | -0.2 | 68.7 / -3.8 / -1 |
| 90.9 | 1046 | -2.0 | 182 | -1 | +0.07 | 0.00 | 0.01 | -1.5 | 41.8 / -3.8 / -1 |
| 91.4 | 1069 | -2.2 | 156 | -1 | +0.02 | 0.00 | 1.00 | -2.2 | 16.1 / -3.8 / -1 |
| 91.9 | 1079 | -2.6 | 39 | +8 | +0.19 | 0.00 | 1.00 | -1.4 | 9.4 / -4.0 / -1 |
| 92.4 | 1084 | -3.1 | 32 | +8 | +0.22 | 0.00 | 0.49 | -0.1 | 7.9 / -4.2 / -1 |
| 92.9 | 1088 | -3.7 | 28 | +7 | +0.16 | 0.00 | 0.55 | +1.1 | 6.3 / -4.4 / -1 |
| 93.4 | 1092 | -4.3 | 25 | +6 | +0.08 | 0.00 | 0.39 | +2.4 | 4.7 / -4.5 / -1 |
| 93.9 | 1094 | -4.5 | 12 | +0 | +0.26 | 0.76 | 0.00 | +2.5 | 4.5 / -4.6 / -1 |
| 94.4 | 1095 | -4.4 | 7 | +3 | +1.00 | 1.00 | 0.00 | +2.5 | 4.4 / -4.6 / -1 |
| 94.9 | 1096 | -4.3 | 3 | +3 | +1.00 | 1.00 | 0.00 | +2.5 | 4.4 / -4.6 / -1 |
| 95.4 | 1096 | -4.2 | 1 | +4 | +1.00 | 1.00 | 0.00 | +2.5 | 4.4 / -4.6 / -1 |
| 95.9 | 1096 | -4.2 | 0 | +3 | +1.00 | 1.00 | 0.00 | +2.5 | 4.5 / -4.5 / -1 |

The player comes out of an earlier stop, accelerates to 182 km/h 2 m left of its lane command, and at 91.5 s runs into the back of the
police car (impact rows: 148 to 74 to 44 km/h, police car 4.7 m straight ahead). Both come to rest at s 1096 by the left rail with an
oncoming traffic car nose to nose (4.4 m), the police car on the player's car (0.6 m between the two origins). Full throttle and full
lock do nothing; the stuck rule fires at 96.0 s and moves the car.

With fix 1 the car is still there (fixed traces above: at rest at s 1286 and s 1070 for the rest of the race), and none of the 50
fixed-code races had a stuck event. The remaining impacts of the fixed code at s 1310 to 1350 are beside it (section 9).

## 5. Not a police stop

The task allows a stall to stay if telemetry proves it is the police boxing the player in. The bot now records the police at every stuck
event of a pursuit race (`stuck_police`: nearest police car, its speed, its place in the stuck car's frame, heat, bust clock) and counts
`boxed_by_police`: a stuck event of the player while the bust clock runs (`PursuitState`: a police car within 8 m and the player at 10 km/h
or less) and a police car stands in its way (ahead within 8 m, no more than 2.5 m to the side). The counter is reported beside `stuck` and
is counted inside it, never instead of it.

In the 50 unfixed runs there are 28 stuck events (21 of the player's car, 7 of rivals). `boxed_by_police` is 0 for every one:

- heat is 1 at all 28. Boxing starts at heat 4 (`PursuitMode.BOXERS_HEAT`), roadblocks at heat 3;
- the bust clock is 0.0 s at all 28;
- the chase is over 8 s after GO in all four traced races (4.6), and the earliest stuck event of the 50 runs is at 15.4 s: no bust was
  in progress at any of them;
- the nearest police car is more than 30 m away at 15 of them. At the other 13 it is within 15 m, standing or being pushed, 11 times
  behind the stuck car and 2 times ahead of it. It is the driverless car of 4.6: a wreck on the road, not a police tactic.

So none of the stalls is pursuit gameplay, and nothing was kept as one. On the fixed code `boxed_by_police` is 0 as well (there is no
stuck event to classify). The counter stays in the bot for the day a chase lasts long enough to box the player in.

## 6. The fix

`game/ai/ai_driver.gd`, three changes, all about traffic on a road with no spare width:

1. `_clamp_lane` keeps two intervals: the limits from rivals alongside and the limits from traffic. When the traffic limits cross, the car
   gets a real target instead of its own offset: the oncoming car keeps its full clearance and the car going our way is the one we may end
   up behind (`_traffic_cap` already follows it); two cars of the same kind share the shortfall. Where a rival's clearance and a traffic
   car's cannot both be kept, the traffic limit stands and the rival ahead is given the place (the existing squeeze rule, now also when the
   missing room is a traffic car's and not only the kerb's). Rivals on both sides still hold the offset, as before.
2. A traffic car in front of the nose is a car ahead however close it is (inside the alongside window, ahead, less than a car width to the
   side). It gets the rule for traffic ahead, "go by on the side that has road", not "stay on your side of its centre". Nose to nose by
   the left rail the target is now 0.0 m instead of -4.4 m.
3. `_side_free`: a traffic car that reaches us within `obstacle_look_s` blocks a pass side however far ahead it is. The fixed 27 m window
   is 0.5 s at 140 + 45 km/h, so passes pulled out toward oncoming cars that were seconds away.

56 lines added, 20 removed. No constant was changed.

### Why this is not a symptom patch

- `stuck_time`, `stuck_progress_m` and the crawl rule are untouched (the diff has no line with them). The stuck and teleport counters of the
  bot are untouched; the bot change only adds columns and a trace flag.
- Traffic and police are untouched: no file under `game/traffic` or `game/race/pursuit` changed, the events are the same catalogue rows on
  the same track at the same time of day with the same traffic count, lanes and speeds.
- The change is at the first link of the measured chain (no lane target between two-way traffic), and every later link moves with it:
  impacts in the hold state 163 of 382 to 0 of 13; impacts per race 20 to 1.9; traffic hits per race 40.4 and 35.9 to 14.4 and 6.3;
  runs with a stall 19 of 50 to 0 of 50; race time 204.8 and 209.0 s to 161.6 and 151.9 s. The cars are not reset less often; they stop
  hitting what stalled them.
- Where no traffic is sensed the lane clamp returns the same value as before. Two 6-car races without traffic (`bogaz_circuit`,
  `harbour_run`, same arguments, fresh profile) give the same finishing times to 0.01 s for all six cars and the same lane RMS on both
  code versions.

## 7. Regression checks

Unit level, deterministic: `game/tests/test_ai_two_way_traffic.gd`, five tests on a bare `AIDriver` over a 10 m road (kerbs at -5.4 and
+4.6 m), with the sensed cars fed in as the sensing code does it.

| test | unfixed code | fixed code |
|---|---|---|
| traffic on both sides gets a target, not the current offset | FAIL: targets [-2.5, -1.0, 1.0] for offsets -2.5, -1.0, +1.0; the target is 1.40 m from the oncoming car, 3.90 asked | pass: targets [0.0, 0.0, 0.0] |
| two of a kind share the gap | FAIL: got [-1.5, 1.5] for the middle of the gap 0.25 | pass |
| oncoming traffic outranks a rival alongside | FAIL: target -1.00, no squeeze on the rival ahead | pass |
| traffic nose to nose by the rail sends us to the road side | FAIL: target -4.40 with the car at -3.90 | pass: target 0.0 |
| no pass toward oncoming traffic seconds away | FAIL: the left side reads free with an oncoming car 2.8 s away | pass |

Unfixed code: 5 tests, 5 failed. Fixed code: 5 tests, 0 failed.

A sixth, physics-level test (a car with a sideways drift between two moving traffic cars on a test track) was written and removed: it
passed on both code versions in three tunings, so it proved nothing. The whole-race check is the bot matrix in `REPS.md`.

Existing tests on the fixed code, the 32 files of `ls game/tests | grep -iE "ai_|pursuit|traffic|race|career"`: 177 tests, 0 failed
(27 + 32 + 62 + 56 in four runs). No existing test was edited.

## 8. Result on the fixed code

50 runs, 25 per event, all in `REPS.md`, files in `reps/`: 13 at the career condition (9 at exactly skill 0.97, fresh and after eight
different warm-up races, which give 4 different races per event, and 4 with the skill moved in the fourth decimal, which give 4 more
for the harbour chase and 3 more for the wharf race) and 12 varied (skills 0.90 to 0.99, 7 cars, stock and fully upgraded). The bot
repeats a race when nothing differs, so 13 career-condition runs are 8 and 7 different races, not 13.

| event | runs | runs with a stuck event or teleport | stuck events | teleports | not finished | CAREER_BOT_STALL | traffic hits per race | race time s |
|---|---|---|---|---|---|---|---|---|
| pursuit_harbour_chase | 25 | 0 | 0 | 0 | 0 | 0 | 14.4 | 161.6 |
| pursuit_wharf_survive | 25 | 0 | 0 | 0 | 0 | 0 | 6.3 | 151.9 |

General sample, `--skill=0.97 --max-races=12` from a fresh profile: 12 races, errors 0, stuck 0, teleports 0 on both code versions.

## 9. What is left, and what was not checked

- **The driverless police car (4.6) is still there.** It lies on the 10 m stretch for most of every race of both events, unseen by race
  cars and traffic. 0 of 50 fixed-code races had a stuck event, which by the rule of three bounds the stall rate at about 6 % per race, not
  at zero. Ways to end it, all of them gameplay decisions for the lead: let `cull` run after the chase has ended (two lines in
  `PursuitMode.step`; the car goes when it is 250 m from the player, as it does during a chase), or keep its driver on and have it pull
  over, or tell the race cars' drivers about police cars. The first one removes a police car, which the task forbids me to do on my own.
  Separately, a survive event that ends as "escaped" after 8 s is not the event its card describes (`survive_s` 150); that is a rule of
  `PursuitState` and was not touched.
- Contact with oncoming traffic is rarer, not gone: 1.9 impacts and 0.7 spins per race in the seven fixed telemetry runs. Two patterns
  were seen: a rival that brakes late into the bend at s 516 to 706 (14 m road) and slides wide onto the oncoming lane under full brake with
  a correct lane command, and contacts at s 1310 to 1350 beside the driverless police car (standing or creeping at 0 to 12 km/h, 3 to
  45 m away). Neither produced a stuck event in 50 races, but neither is fixed.
- One fixed-code run (`h_v11`, kestrel_gtr) counted 78 traffic hits without a stuck event. Its replay with telemetry gave another race
  (15 hits), so that run could not be examined.
- The bot is not fully deterministic. Of 17 configurations that were run more than once on the same code, 14 repeated to 0.01 s and 3 did
  not (unfixed harbour at skill 0.99, unfixed wharf after `maslak_time_trial` after its stall, fixed harbour with kestrel_gtr). In each
  of the 3 one run had `--telemetry` and the other did not, as in 12 of the 14 that did repeat, so the flag is not cleared of them.
- The steering holds a steady error of 1.3 to 2.5 m to the outside of this bend (player lane probe: 2713 ticks more than 1 m outside the
  lane command, 293 inside, unfixed harbour race). It feeds the drift of section 3. It was not changed.
- `TrafficSystem` narrows its lanes and its count only when the nominal track width is under 11 m. Bogaz is nominally 14 m, so its 10 m
  stretch carries two full lanes of traffic. This was left as it is: the task forbids taking traffic out of these events.
- Which of the two causes started each of the 28 unfixed stuck events was traced for five of them (4.1 to 4.4 and 4.6), not for all. Of
  all 28, 14 have the guard rail on a side ray with the car within 20 deg of the road direction, 5 have the car more than 60 deg across
  the road, and 6 are a second reset of the same car within 6 s of its first (the groups overlap).
- The harbour row of CI was not reproduced to the row (section 2). The driverless police car reaches s 1103 to 1138 at 35 to 47 s in
  the unfixed harbour trace, and the CI row is a rival across the road at s 1142 at 39.6 s; that fits, but it is not proof.
- Not run: the full test suite (only the 32 files named above), any windowed or GPU run (no visual file changed), any phone.
- The bot change is diagnostic only: the `stuck_police` and `boxed_by_police` columns, a police column on impact rows, and `--chasetrace`.
  The two fixed-code runs with `--chasetrace` repeated the plain runs to 0.01 s (152.83 and 147.38 s). For `--telemetry` see the point on determinism above.
