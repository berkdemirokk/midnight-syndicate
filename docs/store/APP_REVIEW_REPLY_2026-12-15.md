# App Review reply: Guideline 2.1 Information Needed (2026-12-15, for build 63)

App Review wrote at 10:14 TRT on 2026-12-15 about STREET EMPIRE 1.0 (build 54, code b7ab853bc): "Guideline 2.1 -
Information Needed - New App Submission". They ask for a screen recording from a physical device on the latest iOS,
including access to paid content, and seven answers, in a reply in App Store Connect and in the Notes field of App
Review Information.

The same day the owner ordered a new version and prices ("yeni sürümü yüklediğinden emin ol", "fiyatlandırma
koymalıyız"). The reply below is therefore for build 63 (code 6a1aa1a68), which has the shop. The first version, for
build 54 without purchases, is in the git history of this file. The owner records the video and approves the text
before it is sent.

## Reply text (App Review reply, 4279 characters)

```
Hello,

Thank you for the message. We have uploaded a newer build, 1.0 (63), and attached it to this version together with five In-App Purchases. Here is the information you asked for.

1. Screen recording
The attached video was recorded on a physical iPhone 16 running the latest iOS, with build 1.0 (63) installed from TestFlight. It starts on the Home Screen, launches the app and shows the typical flow: the main menu, a career race, the race result, the garage, a police pursuit run, the STORE with a purchase and Restore Purchases, and the settings. The app has no account registration or login (so no account deletion) and no user-generated content.

2. Purpose and target audience
STREET EMPIRE is an offline arcade street racing game for iPhone. Players race invented cars on day, sunset and night street circuits set in districts of Istanbul. Races earn in-game cash, reputation and stars; the cash buys cars and upgrades in the garage, and the standard paints and rim colours are free. It is made for teens and adults who like racing games and want short races on their phone. Its value: a complete single-player racing game that needs no account and no internet connection, has no ads, and can be played from the first race to the last without paying.

3. Setup and access
No setup, account, demo login or sample files are needed. On first launch the player picks a language (preselected from the device language when it is one of the four supported), sees the touch controls, picks a difficulty and taps START FIRST RACE, which begins the first career race with hints during the race. The game is played in landscape. The car accelerates by itself: the player steers with the pads on the left and brakes, uses nitro and drifts with the buttons on the right. Tilt steering can be chosen in Settings > Controls. The main menu then offers Career (events across the districts), Quick Race, Garage, Police Pursuit (escape from police cars), Store, the player profile with records, and Settings (Graphics; Controls, with difficulty and how to play; Audio; Language; About, with support, privacy policy and credits).

4. External services
Apple's In-App Purchase (StoreKit) is the only external service. The game runs entirely on the device: there are no game servers, no authentication, no other payment processing, no analytics, no advertising and no AI services. Progress is saved only on the device. The game is built with the open-source Godot Engine (MIT licence). Only when tapped, the Support, Privacy Policy and Terms links open web pages in the browser: our pages on GitHub Pages (berkdemirokk.github.io/midnight-syndicate) and Apple's standard EULA.

5. Regional differences
None. The app works the same and has the same content in every region; only the currency of the In-App Purchase prices differs. The text is available in English, Turkish, Spanish and Catalan; the language follows the device language on first launch (English for any other language) and can be changed in Settings.

6. Regulated industry or third-party material
The app is not in a regulated industry. All car makes, models and brands are invented; no real car manufacturer names or logos are used. Third-party 3D models, textures, photographs, sounds and fonts are used under CC0, CC BY 4.0 and the SIL Open Font License, and the CC BY credits are shown in Settings > Credits. The city is a 3D depiction of Istanbul streets and public landmarks. One shop sign shows the developer's own restaurant.

7. In-App Purchase
The app is free to download and offers five optional one-time purchases (non-consumable):
- Starter Pack: the cars Kumo, Hardline and Ironclad.
- Premium Car Collection: the cars Falke RS, Kante GT and Windmere.
- Legendary Collection: the cars Furore, Lumessa and Cassira.
- Exclusive Paint Pack: eight extra paint colours (looks only).
- VIP Collection: a VIP badge and four metallic paints (looks only).
To find them: main menu > STORE, the gold link under the cash display on the right. The contents are unlocked as soon as the purchase is confirmed, and RESTORE PURCHASES is at the bottom of the same screen. Every car in the packs can also be earned by racing. There are no subscriptions, no consumables, no purchasable currency and no random items.

Best regards
```

## Short text for App Review Information > Notes (2605 characters, the field holds 4000)

```
STREET EMPIRE 1.0 (63). Answers to your questions of 15 December 2026 (Guideline 2.1). The screen recording is attached to our reply in App Review.

1. Recording: a physical iPhone 16 with the latest iOS, build from TestFlight. App launch, main menu, a career race, the result, the garage, a police pursuit, the STORE with a purchase and Restore Purchases, the settings. There is no account, no login and no user-generated content.

2. Purpose and audience: an offline arcade street racing game for iPhone, for teens and adults who like racing games and want short races. Players race invented cars on day, sunset and night street circuits in districts of Istanbul. Races earn in-game cash, reputation and stars; the cash buys cars and upgrades. The whole game can be played without paying.

3. Setup and access: none needed, no demo login. On first launch pick a language and a difficulty, then tap START FIRST RACE. The game runs in landscape. The car accelerates by itself; steer with the pads on the left, and use brake, nitro and drift on the right. Tilt steering is in Settings > Controls. Main menu: Career, Quick Race, Garage, Police Pursuit, Store, profile, Settings.

4. External services: only Apple's In-App Purchase (StoreKit). No game servers, authentication, other payment processing, analytics, advertising or AI services. Progress is saved only on the device. Built with the open-source Godot Engine (MIT). The Support, Privacy Policy and Terms links open web pages in the browser when tapped.

5. Regional differences: none, except the currency of the prices. Languages: English, Turkish, Spanish, Catalan.

6. Regulated industry or third-party material: not a regulated industry. All car makes, models and brands are invented. Third-party models, textures, photographs, sounds and fonts are used under CC0, CC BY 4.0 and the SIL Open Font License; the credits are in Settings > Credits. One shop sign shows the developer's own restaurant.

7. In-App Purchases: the download is free. Five optional one-time purchases (non-consumable):
- Starter Pack: the cars Kumo, Hardline, Ironclad
- Premium Car Collection: the cars Falke RS, Kante GT, Windmere
- Legendary Collection: the cars Furore, Lumessa, Cassira
- Exclusive Paint Pack: eight extra paint colours (looks only)
- VIP Collection: a VIP badge and four metallic paints (looks only)
Where: main menu > STORE, the gold link under the cash display on the right. RESTORE PURCHASES is at the bottom of that screen. Every car in the packs can also be earned by racing. No subscriptions, consumables, purchasable currency or random items.
```

## The screen recording (owner, on the iPhone)

1. Settings > General > Software Update: install any pending iOS update (Apple asks for the latest OS).
2. TestFlight > STREET EMPIRE > Update. The game's main menu must show version 1.0 (63).
3. Close the game fully (swipe it away). Control Center > Screen Recording.
4. From the Home Screen, open the game. Show, in about 3 to 5 minutes: main menu > Career > one race to the finish
   > result > Garage (pick a car, paint, rims, an upgrade) > Police Pursuit (a short run) > STORE (the five prices, buy
   one pack: in TestFlight nothing is charged; then RESTORE PURCHASES; then the bought cars in the Garage) > Settings
   (scroll through, open Credits).
5. Stop the recording (red bar). The video is in Photos. Attach it to the reply in App Store Connect.
6. Take one screenshot of the STORE screen with the prices: Apple wants it for each In-App Purchase.

The shop shows prices only after the five products have a price in App Store Connect, and Apple needs up to one hour to
pass a change on to test builds (developer.apple.com, "Testing In-App Purchases with sandbox").

## Sources (code 6a1aa1a68)

| Claim | Source |
|---|---|
| No online play | `game/net/net_config.gd:8` `ENABLED = false`; the ONLINE button only with a desktop command-line flag |
| In-App Purchases and the STORE link | `game/store/iap_service.gd` `PURCHASES_ENABLED = true`; `game/store/iap_catalog.gd` (five products and contents); `game/ui/menus/main_menu.gd` `store_visible()`; `game/ui/menus/store_menu.gd` (restore, terms, privacy) |
| Every pack car can be earned | `game/vehicles/car_catalog.gd`: each of the nine cars has an in-game price and a reputation gate |
| No account, no analytics, ads, Game Center | none in `game/` outside dev tools (grep) |
| First launch: language, difficulty, controls, first career race with hints | `game/ui/menus/onboarding.gd` |
| The car always accelerates by itself on iPhone (the auto-accelerate row is desktop-only), button steering by default, tilt in Settings | `game/core/settings.gd:60`; `settings_menu.gd:227` |
| Settings sections, Support and Privacy links (Rate is hidden: no App Store id yet) | `settings_menu.gd:24-38`, `:315-329`; `game/store/review_prompt.gd` |
| Languages en, tr, es, ca | `game/core/settings.gd:13` |
| iPhone only, iOS 16+ | `game/export_presets.cfg:79-80` |
| Asset licences CC BY 4.0, CC0, OFL; MIT for the engine and for the StoreKit plugin | `ASSET_MANIFEST.json`; `THIRD_PARTY_LICENSES.md`; credits `game/ui/credits_third_party.txt` |
| Standard paints and rims free, cars and upgrades cost cash | `game_state.gd` `set_paint`, `set_rim`; `car_catalog.gd` |
| Developer's own restaurant sign | `game/assets/world/kits/props/prop_sign_shato.glb`, placed on the Yildirim track |

A second agent checked the first version of this text against build 54 sentence by sentence. The parts that changed for
build 63 (points 1, 2, 4, 5 and 7, the STORE in point 3) were checked against the code by the lead only. No purchase
has been made on a device yet: **NOT RUN**.
