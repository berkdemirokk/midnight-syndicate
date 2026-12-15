# App Review reply: Guideline 2.1 Information Needed (2026-12-15)

App Review wrote at 10:14 TRT on 2026-12-15 about STREET EMPIRE 1.0 (build 54, code b7ab853bc): "Guideline 2.1 -
Information Needed - New App Submission". They ask for a screen recording from a physical device on the latest iOS
and seven answers, in a reply in App Store Connect and in the Notes field of App Review Information.

The owner sends the reply and the video himself (Claude does not log in to App Store Connect). Every fact in the
text below was checked against build 54's code; the sources are listed at the end.

## Reply text (paste into the App Review reply and into App Review Information > Notes)

```
Hello,

Thank you for the message. Here is the information for STREET EMPIRE 1.0 (build 54).

1. Screen recording
The attached video was recorded on a physical iPhone 16 running the latest iOS, with build 1.0 (54) installed from TestFlight. It starts on the Home Screen, launches the app and shows the typical flow: the main menu, a career race, the race result, the garage, a police pursuit run and the settings. The app has no account registration or login (so no account deletion), no user-generated content, and no paid content or In-App Purchases.

2. Purpose and target audience
STREET EMPIRE is an offline arcade street racing game for iPhone. Players race invented cars on day, sunset and night street circuits set in districts of Istanbul. Races earn in-game cash, reputation and stars; the cash buys cars and upgrades in the garage, and paint and rims can be changed for free. It is made for teens and adults who like racing games and want short races on their phone. Its value: a complete single-player racing game that needs no account, no internet connection, no ads and no purchases.

3. Setup and access
No setup, account, demo login or sample files are needed. On first launch the player picks a language (preselected from the device language when it is one of the four supported), sees the touch controls, picks a difficulty and taps START FIRST RACE, which begins the first career race with hints during the race. The game is played in landscape. The car accelerates by itself: the player steers with the pads on the left and brakes, uses nitro and drifts with the buttons on the right. Tilt steering can be chosen in Settings > Controls. The main menu then offers Career (events across the districts), Quick Race, Garage, Police Pursuit (escape from police cars), the player profile with records, and Settings (Graphics; Controls, with difficulty and how to play; Audio; Language; About, with support, privacy policy and credits).

4. External services
None. The game runs entirely on the device: there are no game servers, no authentication, no payment processing, no analytics, no advertising and no AI services. Progress is saved only on the device. The game is built with the open-source Godot Engine (MIT licence). Only when tapped, the Support and Privacy Policy buttons in Settings open our web pages on GitHub Pages (berkdemirokk.github.io/midnight-syndicate) in the browser.

5. Regional differences
None. The app works the same and has the same content in every region. The text is available in English, Turkish, Spanish and Catalan; the language follows the device language on first launch (English for any other language) and can be changed in Settings.

6. Regulated industry or third-party material
The app is not in a regulated industry. All car makes, models and brands are invented; no real car manufacturer names or logos are used. Third-party 3D models, textures, photographs, sounds and fonts are used under CC0, CC BY 4.0 and the SIL Open Font License, and the CC BY credits are shown in Settings > Credits. The city is a 3D depiction of Istanbul streets and public landmarks. One shop sign shows the developer's own restaurant.

7. In-App Purchase
Not implemented. The app is free, with no In-App Purchases, subscriptions or ads. The in-game cash is earned only by playing and cannot be bought.

Best regards
```

## The screen recording (owner, on the iPhone)

1. Settings > General > Software Update: install any pending iOS update (Apple asks for the latest OS).
2. The game's main menu must show version 1.0 (54). Otherwise: TestFlight > STREET EMPIRE > Previous Builds > 54 > Install.
3. Close the game fully (swipe it away). Control Center > Screen Recording.
4. From the Home Screen, open the game. Show, in about 2 to 4 minutes: main menu > Career > one race to the finish
   > result > Garage (pick a car, paint, rims, an upgrade) > Police Pursuit (a short run) > Settings (scroll through,
   open Credits).
5. Stop the recording (red bar). The video is in Photos. Attach it to the reply in App Store Connect.

## Sources in build 54 (b7ab853bc)

| Claim | Source |
|---|---|
| No online play | `game/net/net_config.gd:8` `ENABLED = false`; the ONLINE button only with a desktop command-line flag (`game/ui/menus/main_menu.gd:363`) |
| No In-App Purchase, no shop | `game/store/iap_service.gd:16` `PURCHASES_ENABLED = false`; `_ready` stops before StoreKit; shop link only when `store_visible()` (`main_menu.gd:365`) |
| No account, no analytics, ads, Game Center | none in `game/` outside dev tools (grep) |
| First launch: language, difficulty, controls, first career race with hints | `game/ui/menus/onboarding.gd:3-5`, `:37` |
| The car always accelerates by itself on iPhone (the auto-accelerate row is desktop-only), button steering by default, tilt in Settings | `game/core/settings.gd:59-60`; `settings_menu.gd:219`; `player_driver.gd:348` |
| Main menu entries; records through the profile card on phones | `main_menu.gd:6`, `:360-361`, `:463-466` |
| Settings sections, Support and Privacy links (Rate is hidden: no App Store id yet) | `settings_menu.gd:23-37`, `:272-299`; `game/store/review_prompt.gd:15` |
| Languages en, tr, es, ca | `game/core/settings.gd:13` |
| iPhone only, iOS 16+ | `game/export_presets.cfg:79-80` |
| Asset licences CC BY 4.0, CC0, OFL (MIT only for the engine; the StoreKit plugin is not in build 54) | `ASSET_MANIFEST.json`; `THIRD_PARTY_LICENSES.md`; credits `game/ui/credits_third_party.txt` |
| Paint and rims free, cars and upgrades cost cash | `game_state.gd:228-268`; `car_catalog.gd:129` |
| Developer's own restaurant sign | `game/assets/world/kits/props/prop_sign_shato.glb`, placed on the Yildirim track |

## Checked by an independent reviewer (2026-12-15)

A second agent tried to refute every sentence against b7ab853bc. Three claims were false in the first draft and are
fixed above: manual throttle on iPhone (it is always automatic there), paint and rims bought with cash (they are
free), and MIT listed as an asset licence (it is the engine's). The reviewer also reported that the credits lack the
Godot Engine licence; that was wrong: the Credits panel appends `Engine.get_license_text()` and the engine's bundled
library notices at run time (`game/ui/menus/credits_panel.gd:19-30` at b7ab853bc).
