# Guideline 2.1 · working draft for Street Empire Racing 1.0

Do not send until the new build and products are selected, the recorded device and OS are verified, and the video is attached. Use the same answers in the message and App Review Notes. Existing build 54 was rejected. Build 64 predates the latest fixes.

## Draft for both fields

```
Hello App Review,

Thank you for reviewing Street Empire Racing. Here are our answers for version 1.0, build [BUILD].

1. Screen recording
[ATTACH A PHYSICAL DEVICE RECORDING. Identify the actual model, iOS version and demonstrated flows here after checking the recording.]

2. Purpose and target audience
Street Empire Racing is an arcade racing game for iPhone. Career races work offline. Players race invented cars on day, sunset and night street circuits set in districts of Istanbul. Races earn in-game cash, reputation and stars; the cash buys cars and upgrades in the garage, and the standard paints and rim colours are free. It is made for teens and adults who like racing games and want short races on their phone. Its value: a complete single-player racing game that needs no account and no internet connection, has no ads, and can be played from the first race to the last without paying.

3. Setup and access
No login or files are needed. In landscape choose a language and difficulty, then start the first race. The car accelerates automatically. Steer on the left and brake, drift or use nitro on the right. The menu includes Career, Quick Race, Garage, Police Pursuit, Store and Settings.

4. External services
Apple's In-App Purchase (StoreKit) is the only external service. The game runs entirely on the device: there are no game servers, no authentication, no other payment processing, no analytics, no advertising and no AI services. Progress is saved only on the device. The game is built with the open-source Godot Engine (MIT licence). Only when tapped, the Support, Privacy Policy and Terms links open web pages in the browser: our pages on GitHub Pages (berkdemirokk.github.io/midnight-syndicate) and Apple's standard EULA.

5. Regional differences
Gameplay is the same across regions. StoreKit displays local prices where products are available. The text is available in English, Turkish, Spanish and Catalan; the language follows the device language on first launch (English for any other language) and can be changed in Settings.

6. Regulated industry or third-party material
The app is not in a regulated industry. All car makes, models and brands are invented; no real car manufacturer names or logos are used. Third-party 3D models, textures, photographs, sounds and fonts are used under CC0, CC BY 4.0 and the SIL Open Font License, and the CC BY credits are shown in Settings > Credits. The city is a 3D depiction of Istanbul streets and public landmarks. One shop sign shows the developer's own restaurant.

7. In-App Purchase
The app is free to download and offers five optional one-time purchases (non-consumable):
- Starter Pack includes Wildfire and two exclusive paints.
- Premium Car Collection unlocks Windmere and Cassira.
- Legendary Collection includes Vantaro and three exclusive paints.
- Exclusive Paint Pack: eight extra paint colours (looks only).
- VIP Collection: a VIP badge and four metallic paints (looks only).
To find them: main menu > STORE, the gold link under the cash display on the right. The contents are unlocked as soon as the purchase is confirmed, and RESTORE PURCHASES is at the bottom of the same screen. Every car in the packs can also be earned by racing. There are no subscriptions, no consumables, no purchasable currency and no random items.

Best regards
```

## Sources for release verification

| Claim | Source |
|---|---|
| Optional friend races | The Online menu offers a private Wi-Fi race or a direct internet invite. Career remains offline. |
| In-App Purchases and the STORE link | `game/store/iap_service.gd` `PURCHASES_ENABLED = true`; `game/store/iap_catalog.gd` (five products and contents); `game/ui/menus/main_menu.gd` `store_visible()`; `game/ui/menus/store_menu.gd` (restore, terms, privacy) |
| Every pack car can be earned | `game/vehicles/car_catalog.gd`: each of the four cars has an in-game price and a reputation gate |
| No account, no analytics, ads, Game Center | none in `game/` outside dev tools (grep) |
| First launch: language, difficulty, controls, first career race with hints | `game/ui/menus/onboarding.gd` |
| The car always accelerates by itself on iPhone (the auto-accelerate row is desktop-only), button steering by default, tilt in Settings | `game/core/settings.gd:60`; `settings_menu.gd:227` |
| Settings sections, Support and Privacy links (Rate is hidden: no App Store id yet) | `settings_menu.gd:24-38`, `:315-329`; `game/store/review_prompt.gd` |
| Languages en, tr, es, ca | `game/core/settings.gd:13` |
| iPhone only, iOS 16+ | `game/export_presets.cfg:79-80` |
| Asset licences CC BY 4.0, CC0, OFL; MIT for the engine and for the StoreKit plugin | `ASSET_MANIFEST.json`; `THIRD_PARTY_LICENSES.md`; credits `game/ui/credits_third_party.txt` |
| Standard paints and rims free, cars and upgrades cost cash | `game_state.gd` `set_paint`, `set_rim`; `car_catalog.gd` |
| Developer's own restaurant sign | `game/assets/world/kits/props/prop_sign_shato.glb`, placed on the Yildirim track |

Physical purchase and restore verification remains pending. Keep this draft local until the device recording is available.
