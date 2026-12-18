# Street Empire: one-page iPhone TestFlight test (owner)

Status: procedure only. No iPhone result exists yet. Desktop numbers are never iPhone numbers.
Needs: a TestFlight build installed from a new `ios-release-N` tag (owner pushes the tag), one iPhone, a Mac with Xcode for the memory and thermal readings (optional but best), a charger, a stopwatch.
The store build has no FPS counter and no devtools. Use the Metal HUD (below) for FPS.

Write the result for each section into GRAPHICS_BENCHMARK.md with the device name, iOS version and build number.

## 0. Before you start (2 min)
1. Note: iPhone model, iOS version, free storage, battery level, build number (TestFlight shows it).
2. Turn on Settings > Developer > Graphics HUD (iOS shows it after the device is paired with Xcode once) or run the app from Xcode with the Metal HUD on. This gives FPS.
3. Unplug the charger. Screen on, Low Power Mode off, room temperature, device cool at the start.
4. Confirm the app shows Turkish or English as you expect, and no network is needed (switch Airplane Mode on once to check).

## 1. FPS and frame pacing (15 min)
1. Settings > Quality: start on LOW, then repeat on MEDIUM, then HIGH. Dynamic resolution on (default).
2. Per preset: one full race on the Bogaz night event and one on the Maslak day event. Watch the HUD FPS.
3. Record: typical FPS, lowest FPS you saw, and where it dipped (start grid, bridge, dense street, rain, pursuit).
4. Pass: stays at the target frame rate on the preset you plan to ship as default; no repeated multi-second stalls. Anything that stutters: note the place and the time.

## 2. Heat (20 min, once, on MEDIUM or the default preset)
1. Race back to back for 20 minutes, unplugged, no case, screen on.
2. At minutes 0, 10 and 20 note the case warmth (cool, warm, hot) and the battery percent drop.
3. In Xcode (Debug > attach, Energy/Thermal gauge) read the thermal state if you can: nominal, fair, serious, critical, with the minute it changed.
4. Fail signs: thermal state serious or critical before minute 20, FPS falling over time, the app being closed by the system.

## 3. Memory (same 20 min)
1. In Xcode's memory gauge, note memory at the menu, at race start, after 5 races, and at minute 20.
2. Pass: no steady growth race after race, no memory-warning kill. Note the peak in MB.
3. Also open Garage, Career, City Map and back to the race three times and watch for growth.

## 4. Touch (5 min)
1. Steering (try each steering mode in Settings), throttle, brake, nitro with two thumbs at once.
2. Check: no dropped touch while steering and nitro are both held; buttons are comfortable with thumbs; nothing hides under the notch, the Dynamic Island or the home indicator; menus and the garage are tappable with targets that do not feel small.
3. Rotate: the game is landscape only. Lock and unlock the phone during a race, then pull down the notification shade: the game should pause cleanly.

## 5. One full career race (5 min)
1. New profile: Career > Ortakoy Night > START. Watch the grid intro, GO, a full race, the finish.
2. Check: results screen shows the right place, stars and cash; the goal toast appears on the first win; replay opens and closes; return to the menu works.
3. Note any crash, freeze, wrong text (TR or EN), missing sound or missing music.

## 6. Save and restore (5 min)
1. After the race, note cash and stars. Kill the app from the app switcher (swipe up) and open it again: cash, stars and the garage must be the same.
2. During a race, press the Home button, wait 1 minute, return: the race is paused or resumes cleanly.
3. Take a call or an alarm during a race (or simulate with Siri): audio resumes afterwards.
4. Delete the app and reinstall: progress starts again from zero (the game has no cloud save). This is expected; note it.

## 7. Release switches (owner checks once)
1. Check Online on two devices running this build. Host on Wi-Fi, join by code, ready both, verify both finishes and the same order. Deny local network permission on a separate run and verify Back and offline racing still work.
2. No store, no price, no real-money button anywhere (the game has no in-app purchases; see docs/release/IAP_AUDIT.md).

## Report back
A short list: device, iOS, build, FPS per preset, thermal result, peak memory, touch problems, race result, save result, and any crash with the minute it happened. A crash report from TestFlight (Feedback) or Xcode Organizer is the best evidence.
